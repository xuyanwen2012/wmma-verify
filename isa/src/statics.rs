//! Item 9 / 5: static checks of every distinct ISA by dataflow over its control-flow graph.
//!
//! (a) Barriers (paths.rs, path-sensitive under the specialization): for every wave, each
//!     barrier word (s_barrier sequence from entry to s_endpgm, each s_barrier named by the
//!     SPIR-V OpControlBarrier it executed as in the item-3 runs, `tv-compare/barrier-pairs*.txt`)
//!     and the work-group condition under which it is taken (over WorkgroupId, NumWorkgroups,
//!     push-constant and uniform-buffer symbols) equal the SPIR-V module's under the same
//!     specialization constants; this fixes the order, the repetition count (the K loop) and
//!     which work groups return early. Every path ends: a path that takes more than
//!     paths::MAXITER iterations of barrier-free loops fails (paths.rs header). The pack ISAs
//!     (no barrier) must have no reachable loop at all.
//!     Waits: on every path, no LDS operation is outstanding at an s_barrier (5.6 LGKM_CNT; 5.5),
//!     and no global load is outstanding when its destination is stored to LDS (a special case
//!     of (b), reported separately).
//! (b) Memory counters (all paths, branch conditions not evaluated): no register written by an
//!     outstanding load is read or overwritten before an s_waitcnt covering the load (5.6: VMcnt
//!     in order, LDS in order within LGKMcnt, scalar loads out of order: the same completion
//!     rule as the interpreter, machine.rs).
//! (c) WMMA: every WMMA is v_wmma_f32_16x16x16_f16 and the SPIR-V's
//!     OpCooperativeMatrixMulAddKHR types are A, B f16 16x16 and C, result f32 16x16 (module).
//!     Identity (paths.rs): per wave and per path end, each accumulator chain of WMMAs is
//!     matched step by step to one SPIR-V accumulator of that subgroup: every A and B operand
//!     slot holds, in every lane, the LDS half at the byte of the element the WMMA layout puts
//!     there; C is the reaching version of the chain; each part of the final version is stored
//!     exactly once on the path, in the barrier interval of the SPIR-V's coopMatStores, lane
//!     by lane at the byte of its coopMatStore element, and is
//!     still there after every later LDS store of the wave on the path and of the other waves.
//! (d) LDS bounds: an interval analysis of all integer registers (all paths; EXEC-aware: a VGPR
//!     written under a partial EXEC keeps its old values in the other lanes) bounds every LDS
//!     address; every access must lie in [0, shared size) (`abi.txt` shared_size = the declared
//!     `sh`). Shift counts are masked to 5 bits as the hardware does (and exec.rs). The one
//!     refinement by a branch-free EXEC mask (ACO's `v_cmpx` + `s_and_not1_b32 sA, sX, exec_lo`
//!     + `s_mov_b32 exec_lo, sA`: the active lanes fail the compare) is applied only when sX is
//!     a proven copy of the EXEC from right before the v_cmpx and neither sA nor the compared
//!     VGPR has been written since; otherwise EXEC enables lanes whose values are not narrowed.
//!     EXEC is also an exact lane mask when known (`exec_mask`), updated by every EXEC write
//!     (an explicit EXEC destination of any width, v_cmpx, s_and_saveexec exactly; the other
//!     saveexec forms, the wrexec forms and s_movreld make it unknown and widen the active-lane
//!     values to all lanes); a VGPR write under a known mask is merged lane by lane. An LDS
//!     access's bytes per address come from the DS forms listed in `ds_size`; any other DS
//!     operation is unbounded (and an LDS store with no address for (c)).
//!
//! (u) Every instruction of the program, on any path, must be one the interpreter has semantics
//!     for (exec.rs `CITE`), without a modifier the checks do not model (`unmodelled`): (a)-(d)
//!     know no other register, EXEC, LDS or control effects. Forms whose effect is undefined
//!     (`illegal`: WMMA D over A or B, VOPD halves writing one
//!     VGPR, VGPRs used after their deallocation) are rejected on every path too.
//!
//! Values: a small set of exact values, an interval, or (VGPRs) one exact value per lane of the
//! wave32 (lane l of wave w has v0 = 32 w + l; lane-wise operations stay exact, anything that
//! mixes lanes falls back to the set / interval of the lane values).
//!
//! What is learned from the item-3 runs (the barrier pairing, the A/B/store byte ranges per
//! accumulator) is tv's SPIR-V side; the static analysis then covers every path of the ISA.

use std::collections::{BTreeMap, BTreeSet, HashMap, HashSet};
use std::fmt::Write as _;

use crate::asm::*;
use crate::machine::{Reg, R};
use crate::run::*;

// ------------------------------------------------------------------ registers and CFG

fn rkey(r: Reg) -> u32 {
    match r {
        Reg::S(n) => n as u32,
        Reg::V(n, h) => 0x10000 | (n as u32) << 1 | h as u32,
    }
}

fn regs(o: &Opnd) -> Vec<Reg> {
    match o {
        Opnd::S(n, c) => (0..*c).map(|i| Reg::S(n + i)).filter(|r| *r != Reg::S(NULL)).collect(),
        Opnd::V(n, c, Half::Full) => (0..*c).flat_map(|i| [Reg::V(n + i, 0), Reg::V(n + i, 1)]).collect(),
        Opnd::V(n, _, Half::Lo) => vec![Reg::V(*n, 0)],
        Opnd::V(n, _, Half::Hi) => vec![Reg::V(*n, 1)],
        Opnd::VList(v) => v.iter().flat_map(|n| [Reg::V(*n, 0), Reg::V(*n, 1)]).collect(),
        _ => vec![],
    }
}

fn no_dest(mn: &str) -> bool {
    mn.starts_with("ds_store")
        || mn.starts_with("buffer_store")
        || mn == "image_store"
        || mn.starts_with("s_cmp")
        || mn.starts_with("v_cmpx")
        || mn.starts_with("s_cbranch")
        || mn == "s_branch"
}

/// Registers an operation writes and reads: its operands, and the one register read the text does
/// not show that a load may write, VCC_LO as the select of v_dual_cndmask_b32 (7.6). The other
/// implicit reads of `CITE`'s instructions are EXEC, M0 and SCC, which no load writes (`illegal`
/// rejects EXEC and M0 as destinations; SCC is not one); v_cndmask_b32_e32 prints its VCC.
pub fn defs_uses(op: &Op) -> (Vec<Reg>, Vec<Reg>) {
    let mn = op.mn.as_str();
    if op.ops.is_empty() {
        return (vec![], vec![]);
    }
    let all: Vec<Reg> = op.ops.iter().flat_map(|s| regs(&s.o)).collect();
    if no_dest(mn) {
        return (vec![], all);
    }
    let mut d = regs(&op.ops[0].o);
    // d16 loads write one half and keep the other (10.1.2; 12.x DS / MUBUF d16 forms)
    if let Opnd::V(n, 1, Half::Full) = op.ops[0].o {
        if matches!(mn, "ds_load_u16_d16" | "buffer_load_d16_b16") {
            d = vec![Reg::V(n, 0)];
        } else if matches!(mn, "ds_load_u16_d16_hi" | "buffer_load_d16_hi_b16") {
            d = vec![Reg::V(n, 1)];
        }
    }
    let mut u: Vec<Reg> = op.ops[1..].iter().flat_map(|s| regs(&s.o)).collect();
    if matches!(mn, "s_addk_i32" | "s_mulk_i32" | "s_bitset0_b32") {
        u.extend(d.iter().copied());
    }
    if mn == "v_dual_cndmask_b32" {
        u.push(Reg::S(VCC_LO));
    }
    (d, u)
}

pub(crate) fn ops_of(i: &Inst) -> Vec<&Op> {
    let mut v = vec![&i.x];
    if let Some(y) = &i.y {
        v.push(y);
    }
    v
}

pub(crate) fn label_of(op: &Op) -> Option<&str> {
    op.ops.iter().find_map(|s| if let Opnd::Label(l) = &s.o { Some(l.as_str()) } else { None })
}

/// Successors of each instruction (s_branch: target; s_cbranch_*: target and next; s_endpgm:
/// none).
pub fn cfg(p: &Prog) -> R<Vec<Vec<usize>>> {
    let n = p.insts.len();
    let mut succ = Vec::with_capacity(n);
    for (i, ins) in p.insts.iter().enumerate() {
        let mn = ins.x.mn.as_str();
        // control transfers this CFG does not model (indirect jumps and calls, traps, halts,
        // the other s_endpgm forms) would otherwise be taken as falling through
        if ["s_setpc", "s_swappc", "s_rfe", "s_call", "s_trap", "s_sethalt", "s_endpgm_", "s_cbranch_join"].iter().any(|x| mn.starts_with(x)) {
            return Err(format!("line {}: {mn}: control transfer not modelled", ins.line));
        }
        let s = if mn == "s_endpgm" {
            vec![]
        } else if mn == "s_branch" {
            vec![p.target(label_of(&ins.x).ok_or("s_branch without label")?)?]
        } else if mn.starts_with("s_cbranch") {
            vec![p.target(label_of(&ins.x).ok_or("s_cbranch without label")?)?, i + 1]
        } else {
            vec![i + 1]
        };
        if s.iter().any(|x| *x >= n) {
            return Err(format!("line {}: control leaves the program", ins.line));
        }
        succ.push(s);
    }
    Ok(succ)
}

/// Why the checks cannot take operation `op` at its word (None: they can). They know the effects
/// of the interpreter's instructions only (`exec::CITE`: none writes a register besides its first
/// operand, SCC and, as `step_value` models, EXEC). Any other mnemonic may write a second
/// register, EXEC, LDS or the PC unseen (v_add_co_u32 with EXEC as its carry-out, v_swap_b32,
/// s_subvector_loop_begin, ..). The modifiers rejected here change a result the checks read: the
/// interpreter rejects them too, but only on the paths its work groups take.
fn unmodelled(op: &Op) -> Option<String> {
    let mn = op.mn.as_str();
    if crate::exec::cite(mn).is_none() {
        return Some(format!("{mn}: no semantics (not an instruction of the interpreter)"));
    }
    if let Err(e) = crate::exec::check_mods(op) {
        return Some(e);
    }
    // input modifiers: float operations and v_cndmask only (undefined on the others, 7.2.2.1),
    // and not on a WMMA
    let float = mn.starts_with("v_") && !mn.starts_with("v_dual_") && !mn.starts_with("v_wmma") && (mn.contains("_f32") || mn.contains("_f16") || mn.starts_with("v_cndmask_b32"));
    if !float && op.ops.iter().any(|s| s.abs || s.neg) {
        return Some(format!("{mn}: input modifiers not modelled"));
    }
    if mn == "s_waitcnt_depctr" && !matches!(op.raw.trim(), "0xfff" | "0x0fff" | "0xfffd") {
        return Some(format!("{mn} {}: only 0x0fff and 0xfffd are modelled", op.raw.trim()));
    }
    None
}

/// The instructions of `p` whose effect is undefined, or that the interpreter rejects, whatever
/// the values are (line, why). The interpreter meets them only on the paths its work groups
/// take; here every instruction counts.
/// - s_sendmsg: MSG_DEALLOC_VGPRS gives the wave's VGPRs back (16.5), so s_endpgm must follow at
///   once; no other message is modelled.
/// - WMMA (7.9): D must not overlap A or B, and must be C's registers or miss them. (The
///   interpreter's third rule, no WMMA right after the one whose D it reads as A or B, needs no
///   check here: such an A or B is accumulator data, which (c) rejects.)
/// - VOPD (7.6): two v_dual_* halves that write different full VGPRs, in a wave32 only (a wave64
///   skips it).
/// - Scalar loads (8.1, 8.4): into aligned SGPRs or VCC, never EXEC, M0 or null.
fn illegal(p: &Prog, succ: &[Vec<usize>], wave: usize) -> Vec<(usize, String)> {
    let mut out = Vec::new();
    let range = |i: usize, k: usize| match p.insts[i].x.ops.get(k).map(|s| &s.o) {
        Some(Opnd::V(n, c, _)) => Some((*n, *c)),
        _ => None,
    };
    let overlap = |a: Option<(u16, u16)>, b: Option<(u16, u16)>| a.zip(b).is_some_and(|(a, b)| a.0 < b.0 + b.1 && b.0 < a.0 + a.1);
    for (i, ins) in p.insts.iter().enumerate() {
        if ins.x.mn == "s_sendmsg" {
            let m = ins.x.raw.trim();
            if m != "sendmsg(MSG_DEALLOC_VGPRS)" {
                out.push((ins.line, format!("s_sendmsg {m}: message not modelled")));
            } else if !succ[i].iter().all(|&t| p.insts[t].x.mn == "s_endpgm") {
                out.push((ins.line, "s_sendmsg MSG_DEALLOC_VGPRS is not followed by s_endpgm (the VGPRs are gone after it)".into()));
            }
        }
        if ins.x.mn.starts_with("v_wmma") {
            let (d, c) = (range(i, 0), range(i, 3));
            if overlap(d, range(i, 1)) || overlap(d, range(i, 2)) {
                out.push((ins.line, "WMMA D overlaps A or B (7.9)".into()));
            }
            if overlap(d, c) && d != c {
                out.push((ins.line, "WMMA D overlaps a part of C (not modelled)".into()));
            }
        }
        if load_kind(&ins.x.mn) == Some(2) && !ins.x.ops.first().is_some_and(|d| crate::exec::smem_dst_ok(&d.o)) {
            out.push((ins.line, "scalar load into something else than aligned SGPRs or VCC (8.1)".into()));
        }
        let dual = |o: &Op| o.mn.starts_with("v_dual_");
        if ins.y.is_some() && wave != 32 {
            out.push((ins.line, format!("VOPD in a wave{wave} (7.6: skipped)")));
        }
        match &ins.y {
            Some(y) => {
                let full = |o: &Op| match o.ops.first().map(|s| &s.o) {
                    Some(Opnd::V(n, 1, Half::Full)) => Some(*n),
                    _ => None,
                };
                let (dx, dy) = (full(&ins.x), full(y));
                if !dual(&ins.x) || !dual(y) || dx.is_none() || dy.is_none() || dx == dy {
                    out.push((ins.line, "VOPD halves must be v_dual_* writes of two different VGPRs (7.6)".into()));
                }
            }
            None if dual(&ins.x) => out.push((ins.line, "half of a VOPD on its own".into())),
            None => {}
        }
    }
    out
}

// ------------------------------------------------------------------ (a), (b): memory counters

#[derive(Clone, PartialEq, Eq, Hash, Debug)]
struct P {
    /// 0 VMcnt (in order), 1 LDS (LGKMcnt, in order), 2 SMEM (LGKMcnt, out of order)
    k: u8,
    line: u32,
    regs: Vec<u32>,
}

fn load_kind(mn: &str) -> Option<u8> {
    if mn.starts_with("s_load") || mn.starts_with("s_buffer_load") {
        Some(2)
    } else if mn.starts_with("ds_load") || mn.starts_with("ds_store") {
        Some(1)
    } else if mn.starts_with("buffer_load") || mn == "image_load" {
        Some(0)
    } else {
        None
    }
}

fn waitcnt(raw: &str) -> R<(Option<u32>, Option<u32>)> {
    let mut vm = None;
    let mut lgkm = None;
    for t in raw.split_whitespace() {
        let t = t.trim_end_matches(',');
        let num = |p: &str| t.strip_prefix(p).and_then(|x| x.strip_suffix(')')).and_then(|x| x.parse::<u32>().ok());
        if let Some(n) = num("vmcnt(") {
            vm = Some(n);
        } else if let Some(n) = num("lgkmcnt(") {
            lgkm = Some(n);
        } else if num("expcnt(").is_none() && t != "0" {
            return Err(format!("s_waitcnt operand {t}"));
        }
    }
    Ok((vm, lgkm))
}

fn wait(st: &mut Vec<P>, vm: Option<u32>, lgkm: Option<u32>) {
    if let Some(n) = vm {
        let total = st.iter().filter(|p| p.k == 0).count();
        let mut drop = total.saturating_sub(n as usize);
        st.retain(|p| {
            if p.k == 0 && drop > 0 {
                drop -= 1;
                false
            } else {
                true
            }
        });
    }
    if let Some(n) = lgkm {
        let total = st.iter().filter(|p| p.k != 0).count() as i64;
        let c = total - n as i64;
        if c > 0 {
            let unordered = st.iter().filter(|p| p.k == 2).count() as i64;
            let mut drop = (c - unordered).max(0);
            let all_smem = c >= total;
            st.retain(|p| {
                if p.k == 1 && drop > 0 {
                    drop -= 1;
                    false
                } else {
                    !(p.k == 2 && all_smem)
                }
            });
        }
    }
}

#[derive(Default)]
pub struct Waits {
    /// (a) LDS operations outstanding at an s_barrier: (barrier line, LDS op line)
    pub bar_lds: BTreeSet<(usize, usize)>,
    /// (a) a global load outstanding when its value is stored to LDS: (ds_store line, load line)
    pub lds_from_global: BTreeSet<(usize, usize)>,
    /// (b) a pending register read: (line, register, load line)
    pub read: BTreeSet<(usize, String, usize)>,
    /// (b) a pending register overwritten (not by a later load of the same in-order counter)
    pub overwrite: BTreeSet<(usize, String, usize)>,
    pub states: usize,
    pub max_outstanding: usize,
}

fn rname(k: u32) -> String {
    if k & 0x10000 != 0 {
        format!("v{}{}", (k & 0xffff) >> 1, if k & 1 == 1 { ".h" } else { ".l" })
    } else {
        format!("s{k}")
    }
}

pub fn check_waits(p: &Prog, succ: &[Vec<usize>]) -> R<Waits> {
    let mut w = Waits::default();
    let mut seen: HashSet<(usize, Vec<P>)> = HashSet::new();
    let mut work: Vec<(usize, Vec<P>)> = vec![(0, Vec::new())];
    while let Some((i, mut st)) = work.pop() {
        if !seen.insert((i, st.clone())) {
            continue;
        }
        if seen.len() > 3_000_000 {
            return Err("memory-counter analysis: too many states".into());
        }
        let ins = &p.insts[i];
        let line = ins.line;
        let mn = ins.x.mn.as_str();
        if mn == "s_waitcnt" {
            let (vm, lgkm) = waitcnt(&ins.x.raw)?;
            wait(&mut st, vm, lgkm);
        } else if mn == "s_barrier" {
            for q in st.iter().filter(|q| q.k == 1) {
                w.bar_lds.insert((line, q.line as usize));
            }
        } else {
            let ops = ops_of(ins);
            let du: Vec<(Vec<Reg>, Vec<Reg>)> = ops.iter().map(|o| defs_uses(o)).collect();
            // reads of all parts first (VOPD reads both before writing)
            for (op, (_, u)) in ops.iter().zip(&du) {
                for r in u {
                    let k = rkey(*r);
                    if let Some(q) = st.iter().find(|q| q.regs.contains(&k)) {
                        if op.mn.starts_with("ds_store") && q.k == 0 {
                            w.lds_from_global.insert((line, q.line as usize));
                        } else {
                            w.read.insert((line, rname(k), q.line as usize));
                        }
                    }
                }
            }
            for (op, (d, _)) in ops.iter().zip(&du) {
                let lk = load_kind(&op.mn);
                for r in d {
                    let k = rkey(*r);
                    if let Some(q) = st.iter().find(|q| q.regs.contains(&k)) {
                        // a later load of the same in-order counter completes later
                        let ok = lk.is_some_and(|x| x == q.k && x != 2);
                        if !ok {
                            w.overwrite.insert((line, rname(k), q.line as usize));
                        }
                    }
                }
                if let Some(kind) = lk {
                    let keys: Vec<u32> = if op.mn.starts_with("ds_store") { vec![] } else { d.iter().map(|r| rkey(*r)).collect() };
                    for q in st.iter_mut() {
                        q.regs.retain(|x| !keys.contains(x));
                    }
                    st.push(P { k: kind, line: line as u32, regs: keys });
                    if st.len() > 1024 {
                        return Err(format!("line {line}: more than 1024 memory operations outstanding"));
                    }
                }
            }
        }
        w.max_outstanding = w.max_outstanding.max(st.len());
        for s in &succ[i] {
            work.push((*s, st.clone()));
        }
    }
    w.states = seen.len();
    Ok(w)
}

// ------------------------------------------------------------------ (d) intervals, (c) roles

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub struct Iv(pub u64, pub u64);
const TOP: Iv = Iv(0, 0xffff_ffff);

impl Iv {
    fn k(v: u32) -> Iv {
        Iv(v as u64, v as u64)
    }
    fn single(&self) -> Option<u32> {
        (self.0 == self.1).then_some(self.0 as u32)
    }
    fn join(self, o: Iv) -> Iv {
        Iv(self.0.min(o.0), self.1.max(o.1))
    }
    fn mk(lo: u64, hi: u64) -> Iv {
        if hi > 0xffff_ffff || lo > hi { TOP } else { Iv(lo, hi) }
    }
}

/// Abstract value: a small set of values (exact), an interval, or (VGPRs only) one exact value
/// per lane of the wave32 (`L`, never all equal: that is `S` of one value).
#[derive(Clone, PartialEq, Debug)]
pub enum Val {
    S(Vec<u32>),
    I(Iv),
    L(std::rc::Rc<Vec<u32>>),
}
const MAXSET: usize = 16;
pub(crate) const LANES: usize = 32;

impl Val {
    fn k(x: u32) -> Val {
        Val::S(vec![x])
    }
    fn top() -> Val {
        Val::I(TOP)
    }
    fn iv(&self) -> Iv {
        match self {
            Val::S(v) => Iv(v[0] as u64, *v.last().unwrap() as u64),
            Val::I(i) => *i,
            Val::L(v) => Iv(*v.iter().min().unwrap() as u64, *v.iter().max().unwrap() as u64),
        }
    }
    /// lane l holds v[l]
    fn lanes(v: Vec<u32>) -> Val {
        if v.iter().all(|x| *x == v[0]) { Val::k(v[0]) } else { Val::L(std::rc::Rc::new(v)) }
    }
    /// the values over the lanes, as a set or interval
    fn forget_lanes(&self) -> Val {
        match self {
            Val::L(v) => Val::from_set(v.to_vec()),
            x => x.clone(),
        }
    }
    fn from_set(mut v: Vec<u32>) -> Val {
        v.sort();
        v.dedup();
        if v.len() <= MAXSET { Val::S(v) } else { Val::I(Iv(v[0] as u64, *v.last().unwrap() as u64)) }
    }
    pub(crate) fn single(&self) -> Option<u32> {
        match self {
            Val::S(v) if v.len() == 1 => Some(v[0]),
            _ => None,
        }
    }
    fn of_iv(i: Iv) -> Val {
        if i.1 - i.0 < MAXSET as u64 { Val::S((i.0..=i.1).map(|x| x as u32).collect()) } else { Val::I(i) }
    }
    fn join(&self, o: &Val) -> Val {
        match (self, o) {
            (Val::L(a), Val::L(b)) if a == b => self.clone(),
            (Val::L(_), _) | (_, Val::L(_)) => self.forget_lanes().join(&o.forget_lanes()),
            (Val::S(a), Val::S(b)) => Val::from_set(a.iter().chain(b).copied().collect()),
            _ => Val::I(self.iv().join(o.iv())),
        }
    }
    fn widen(&self, b: &Val) -> Val {
        if self == b {
            return self.clone();
        }
        let (sa, sb) = (self.forget_lanes(), b.forget_lanes());
        match (&sa, &sb) {
            (Val::S(_), Val::S(_)) => sa.join(&sb),
            _ => {
                // widen only the bound that moved: a lower bound to 0, an upper bound to the
                // next 2^k - 1 (terminates: at most 32 steps per register)
                let (a, b) = (sa.iv(), sa.join(&sb).iv());
                Val::I(Iv(if b.0 < a.0 { 0 } else { a.0 }, if b.1 > a.1 { bits_bound(b.1) } else { a.1 }))
            }
        }
    }
    fn filter(&self, f: impl Fn(u64) -> bool, lo: u64, hi: u64) -> Val {
        match self {
            Val::L(_) => self.forget_lanes().filter(f, lo, hi),
            Val::S(v) => {
                let w: Vec<u32> = v.iter().copied().filter(|x| f(*x as u64)).collect();
                if w.is_empty() { self.clone() } else { Val::S(w) }
            }
            Val::I(x) => {
                let r = Iv(x.0.max(lo), x.1.min(hi));
                if r.0 <= r.1 { Val::I(r) } else { self.clone() }
            }
        }
    }
}

/// The result of an operation on abstract values: exact on small sets, else intervals.
fn value(mn: &str, a: &[Val]) -> Val {
    if matches!(mn, "v_cndmask_b32" | "s_cselect_b32") {
        return match (a.first(), a.get(1)) {
            (Some(x), Some(y)) => x.join(y),
            _ => Val::top(),
        };
    }
    // lane by lane: per-lane VGPR values with uniform operands (scalar results never hold
    // lanes); v_mbcnt_lo_u32_b32 (ISA guide 16.12: popcount of the mask bits below the lane,
    // plus src1) is the one lane-dependent operation
    let lane_ok = !(mn.starts_with("s_") || mn == "v_readfirstlane_b32");
    if lane_ok && a.iter().all(|x| matches!(x, Val::L(_)) || x.single().is_some()) && (a.iter().any(|x| matches!(x, Val::L(_))) || mn == "v_mbcnt_lo_u32_b32") {
        let at = |x: &Val, l: usize| match x {
            Val::L(v) => v[l],
            _ => x.single().unwrap(),
        };
        let out: Option<Vec<u32>> = (0..LANES)
            .map(|l| {
                let args: Vec<u32> = a.iter().map(|x| at(x, l)).collect();
                if mn == "v_mbcnt_lo_u32_b32" {
                    Some((args.first()? & ((1u32 << l) - 1)).count_ones().wrapping_add(*args.get(1)?))
                } else {
                    exact(mn, &args)
                }
            })
            .collect();
        if let Some(o) = out {
            return Val::lanes(o);
        }
    }
    let a: Vec<Val> = a.iter().map(|x| x.forget_lanes()).collect();
    let a = &a[..];
    if a.iter().all(|x| matches!(x, Val::S(_))) {
        let sets: Vec<&Vec<u32>> = a.iter().map(|x| if let Val::S(v) = x { v } else { unreachable!() }).collect();
        let n: usize = sets.iter().map(|v| v.len()).product();
        if n <= 256 {
            let mut out = Vec::new();
            let mut idx = vec![0usize; sets.len()];
            let mut ok = true;
            'outer: loop {
                let args: Vec<u32> = idx.iter().zip(&sets).map(|(i, v)| v[*i]).collect();
                match exact(mn, &args) {
                    Some(r) => out.push(r),
                    None => {
                        ok = false;
                        break;
                    }
                }
                for k in 0..idx.len() {
                    idx[k] += 1;
                    if idx[k] < sets[k].len() {
                        continue 'outer;
                    }
                    idx[k] = 0;
                }
                break;
            }
            if ok {
                return Val::from_set(out);
            }
        }
    }
    let ivs: Vec<Iv> = a.iter().map(|x| x.iv()).collect();
    Val::of_iv(interval(mn, &ivs))
}

fn bits_bound(h: u64) -> u64 {
    if h == 0 { 0 } else { (1u64 << (64 - h.leading_zeros())) - 1 }
}

/// Origins of a register half (`VSt::org`): tag ids. Without a tag table (the (d) analysis)
/// only O_OTHER, O_ZERO and O_LDS are used; with one (paths.rs) ids index `TagTab`.
pub(crate) const O_OTHER: u32 = 0;
pub(crate) const O_ZERO: u32 = 1;
const O_LDS: u32 = 2;

/// What a VGPR half holds, for the identity checks of (c) (paths.rs).
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Tag {
    Other,
    Zero,
    /// the 16-bit half an LDS load of barrier interval `iv` returned; `a`: the byte address it
    /// was read from in each lane (`TagTab::addrs`), NOADDR if not known lane by lane
    Lds { iv: u32, a: u32 },
    /// VGPR `part` (0..8) of version `ver` (1 = after the first WMMA) of the accumulator chain
    /// started by the WMMA at instruction index `chain`
    Acc { chain: u32, ver: u32, part: u8 },
}

pub const NOADDR: u32 = u32::MAX;

#[derive(Clone, Debug)]
pub struct TagTab {
    pub tags: Vec<Tag>,
    ids: HashMap<Tag, u32>,
    /// per-lane byte addresses (LANES entries), interned
    pub addrs: Vec<std::rc::Rc<Vec<u32>>>,
    addr_ids: HashMap<std::rc::Rc<Vec<u32>>, u32>,
}

impl TagTab {
    pub fn addr_id(&mut self, a: Vec<u32>) -> u32 {
        let a = std::rc::Rc::new(a);
        if let Some(i) = self.addr_ids.get(&a) {
            return *i;
        }
        self.addrs.push(a.clone());
        self.addr_ids.insert(a, self.addrs.len() as u32 - 1);
        self.addrs.len() as u32 - 1
    }
    pub fn new() -> TagTab {
        let mut t = TagTab { tags: Vec::new(), ids: HashMap::new(), addrs: Vec::new(), addr_ids: HashMap::new() };
        assert_eq!(t.id(Tag::Other), O_OTHER);
        assert_eq!(t.id(Tag::Zero), O_ZERO);
        t
    }
    pub fn id(&mut self, t: Tag) -> u32 {
        if let Some(i) = self.ids.get(&t) {
            return *i;
        }
        self.tags.push(t);
        self.ids.insert(t, self.tags.len() as u32 - 1);
        self.tags.len() as u32 - 1
    }
}

#[derive(Clone, PartialEq, Debug)]
pub(crate) struct VSt {
    pub(crate) s: Vec<Val>,
    /// VGPR value over the lanes EXEC may enable now / over all lanes
    va: Vec<Val>,
    vall: Vec<Val>,
    /// origins per VGPR half (sorted sets)
    org: Vec<Vec<u32>>,
    pub(crate) exec_full: bool,
    /// SGPRs (below null) holding a copy of a full EXEC (s_mov_b32 sX, exec_lo /
    /// s_and_saveexec)
    saved_full: u128,
    /// SGPRs (below VCC) holding a copy of the current EXEC: set by `s_mov_b32 sX, exec_lo`,
    /// cleared by any write of EXEC or of the SGPR (`track_exec`)
    exec_copy: u128,
    /// EXEC = the lanes where the last v_cmpx held: (VGPR, compare, constant, SGPRs that hold
    /// the EXEC from right before the v_cmpx and have not been written since)
    cmpx: Option<(u16, String, u32, u128)>,
    /// SGPR = (a copy of EXEC) & ~(lanes where the v_cmpx held): its lanes fail that compare
    sref: Vec<(u16, (u16, String, u32))>,
}

fn union(a: &[u32], b: &[u32]) -> Vec<u32> {
    let mut v: Vec<u32> = a.iter().chain(b).copied().collect();
    v.sort();
    v.dedup();
    v
}

impl VSt {
    pub(crate) fn join(&self, o: &VSt) -> VSt {
        VSt {
            s: self.s.iter().zip(&o.s).map(|(a, b)| a.join(b)).collect(),
            va: self.va.iter().zip(&o.va).map(|(a, b)| a.join(b)).collect(),
            vall: self.vall.iter().zip(&o.vall).map(|(a, b)| a.join(b)).collect(),
            org: self.org.iter().zip(&o.org).map(|(a, b)| union(a, b)).collect(),
            exec_full: self.exec_full && o.exec_full,
            saved_full: self.saved_full & o.saved_full,
            exec_copy: self.exec_copy & o.exec_copy,
            cmpx: if self.cmpx == o.cmpx { self.cmpx.clone() } else { None },
            sref: self.sref.iter().filter(|x| o.sref.contains(x)).cloned().collect(),
        }
    }
    pub(crate) fn widen(&self, newer: &VSt) -> VSt {
        let w = |a: &Val, b: &Val| a.widen(b);
        VSt {
            s: self.s.iter().zip(&newer.s).map(|(a, b)| w(a, b)).collect(),
            va: self.va.iter().zip(&newer.va).map(|(a, b)| w(a, b)).collect(),
            vall: self.vall.iter().zip(&newer.vall).map(|(a, b)| w(a, b)).collect(),
            org: newer.org.clone(),
            exec_full: newer.exec_full,
            saved_full: newer.saved_full,
            exec_copy: newer.exec_copy,
            cmpx: newer.cmpx.clone(),
            sref: newer.sref.clone(),
        }
    }
}

/// What the value analysis records at the instructions the checks look at.
#[derive(Default, Clone, Debug)]
pub struct AtInst {
    /// LDS access: byte ranges [lo, hi) the access may touch (per address of the instruction)
    pub lds: Vec<(u64, u64)>,
    /// WMMA: origins of A, B, C (C: None = inline zero)
    pub wmma: Option<(Vec<u32>, Vec<u32>, Option<Vec<u32>>)>,
    /// with a tag table: the accumulator (chain, version) the WMMA's D holds, or why none
    pub dacc: Option<Result<(u32, u32), String>>,
    /// with a tag table, LDS store: per stored dword the origins of its low and high half and
    /// the per-lane byte address (`TagTab::addrs`; None if not known lane by lane)
    pub st: Option<Vec<(Vec<u32>, Vec<u32>, Option<u32>)>>,
    /// with a tag table, WMMA: origins per A and B operand slot (slot 2j + h = VGPR j, half h)
    pub wslots: Option<(Vec<Vec<u32>>, Vec<Vec<u32>>)>,
    /// EXEC all ones before the instruction (recorded for WMMAs and LDS stores)
    pub exec_full: bool,
    /// LDS access: some active lane's address may not be a multiple of the access size
    pub misaligned: bool,
}

/// Per-lane values of a VGPR or uniform operand, if known lane by lane.
pub(crate) fn lanes_of(v: &Val) -> Option<Vec<u32>> {
    match v {
        Val::L(x) => Some(x.to_vec()),
        _ => v.single().map(|x| vec![x; LANES]),
    }
}

pub(crate) fn src_val(st: &VSt, s: &Src) -> Val {
    if s.abs || s.neg {
        return Val::top();
    }
    match &s.o {
        Opnd::Imm(v) => Val::k(*v as u32),
        Opnd::S(n, 1) if (*n as usize) < 128 => st.s[*n as usize].clone(),
        Opnd::V(n, 1, Half::Full) => st.va[*n as usize].clone(),
        Opnd::V(_, 1, _) => Val::I(Iv(0, 0xffff)),
        _ => Val::top(),
    }
}

pub(crate) fn exact(mn: &str, a: &[u32]) -> Option<u32> {
    let g = |i: usize| a.get(i).copied();
    Some(match mn {
        "v_mov_b32" | "s_mov_b32" | "v_readfirstlane_b32" => g(0)?,
        "s_movk_i32" => g(0)? as u16 as i16 as i32 as u32,
        "v_add_nc_u32" | "s_add_u32" => g(0)?.wrapping_add(g(1)?),
        "s_addk_i32" => g(1)?.wrapping_add(g(0)? as u16 as i16 as i32 as u32),
        "s_mulk_i32" => g(1)?.wrapping_mul(g(0)? as u16 as i16 as i32 as u32),
        "v_add3_u32" => g(0)?.wrapping_add(g(1)?).wrapping_add(g(2)?),
        "v_sub_nc_u32" | "s_sub_i32" => g(0)?.wrapping_sub(g(1)?),
        "v_subrev_nc_u32" => g(1)?.wrapping_sub(g(0)?),
        "v_mul_lo_u32" | "s_mul_i32" => g(0)?.wrapping_mul(g(1)?),
        "v_mul_hi_u32" | "s_mul_hi_u32" => ((g(0)? as u64 * g(1)? as u64) >> 32) as u32,
        "v_mul_u32_u24" => (g(0)? & 0xff_ffff).wrapping_mul(g(1)? & 0xff_ffff),
        "v_mad_u32_u24" => (g(0)? & 0xff_ffff).wrapping_mul(g(1)? & 0xff_ffff).wrapping_add(g(2)?),
        "v_mad_i32_i24" => ((((g(0)? << 8) as i32) >> 8).wrapping_mul(((g(1)? << 8) as i32) >> 8) as u32).wrapping_add(g(2)?),
        "v_lshlrev_b32" => g(1)?.wrapping_shl(g(0)? & 31),
        "v_lshrrev_b32" => g(1)? >> (g(0)? & 31),
        "s_lshl_b32" => g(0)?.wrapping_shl(g(1)? & 31),
        "s_lshr_b32" => g(0)? >> (g(1)? & 31),
        "s_ashr_i32" => ((g(0)? as i32) >> (g(1)? & 31)) as u32,
        "v_lshl_add_u32" => g(0)?.wrapping_shl(g(1)? & 31).wrapping_add(g(2)?),
        "v_add_lshl_u32" => g(0)?.wrapping_add(g(1)?).wrapping_shl(g(2)? & 31),
        "v_lshl_or_b32" => g(0)?.wrapping_shl(g(1)? & 31) | g(2)?,
        "v_and_b32" | "s_and_b32" => g(0)? & g(1)?,
        "v_and_or_b32" => (g(0)? & g(1)?) | g(2)?,
        "s_or_b32" | "v_or_b32" => g(0)? | g(1)?,
        "s_xor_b32" | "v_xor_b32" => g(0)? ^ g(1)?,
        "s_nor_b32" => !(g(0)? | g(1)?),
        "s_and_not1_b32" => g(0)? & !g(1)?,
        "v_bfe_u32" => {
            let w = g(2)? & 31;
            (g(0)? >> (g(1)? & 31)) & if w == 0 { 0 } else { (1u32 << w).wrapping_sub(1) }
        }
        "s_bfe_u32" => {
            let (off, w) = (g(1)? & 31, (g(1)? >> 16) & 0x7f);
            if w == 0 { 0 } else if w >= 32 { g(0)? >> off } else { (g(0)? >> off) & ((1u32 << w) - 1) }
        }
        "s_bfm_b32" => (((1u64 << (g(0)? & 31)) - 1) as u32) << (g(1)? & 31),
        "s_brev_b32" => g(0)?.reverse_bits(),
        "s_bitset0_b32" => g(1)? & !(1u32 << (g(0)? & 31)),
        "s_abs_i32" => (g(0)? as i32).unsigned_abs(),
        "v_max_i32" => (g(0)? as i32).max(g(1)? as i32) as u32,
        "v_min_u32" => g(0)?.min(g(1)?),
        "v_cndmask_b32" | "s_cselect_b32" => return None,
        _ => return None,
    })
}

fn interval(mn: &str, a: &[Iv]) -> Iv {
    if let Some(v) = a.iter().map(|x| x.single()).collect::<Option<Vec<u32>>>() {
        if let Some(r) = exact(mn, &v) {
            return Iv::k(r);
        }
    }
    let g = |i: usize| a.get(i).copied().unwrap_or(TOP);
    let shl = |x: Iv, s: Iv| match s.single() {
        Some(k) => Iv::mk(x.0 << (k & 31), x.1 << (k & 31)),
        None => TOP,
    };
    // the hardware uses the count's low 5 bits (as `exact` does): over a count interval
    // within one block of 32 the masked counts are [lo & 31, hi & 31], otherwise any of 0..=31
    let shr = |x: Iv, s: Iv| {
        let (m0, m1) = if s.0 >> 5 == s.1 >> 5 { (s.0 & 31, s.1 & 31) } else { (0, 31) };
        Iv(x.0 >> m1, x.1 >> m0)
    };
    let add = |x: Iv, y: Iv| Iv::mk(x.0 + y.0, x.1 + y.1);
    let mul = |x: Iv, y: Iv| Iv::mk(x.0 * y.0, x.1.saturating_mul(y.1));
    let u24 = |x: Iv| if x.1 < 1 << 24 { x } else { Iv(0, (1 << 24) - 1) };
    let or = |x: Iv, y: Iv| Iv(x.0.max(y.0), bits_bound(x.1.max(y.1)));
    match mn {
        "v_mov_b32" | "s_mov_b32" | "v_readfirstlane_b32" => g(0),
        "v_add_nc_u32" | "s_add_u32" => add(g(0), g(1)),
        "v_add3_u32" => add(add(g(0), g(1)), g(2)),
        "v_sub_nc_u32" | "s_sub_i32" => {
            let (x, y) = (g(0), g(1));
            if x.0 >= y.1 { Iv(x.0 - y.1, x.1 - y.0) } else { TOP }
        }
        "v_subrev_nc_u32" => {
            let (x, y) = (g(1), g(0));
            if x.0 >= y.1 { Iv(x.0 - y.1, x.1 - y.0) } else { TOP }
        }
        "v_mul_lo_u32" | "s_mul_i32" => {
            let r = mul(g(0), g(1));
            if mn == "s_mul_i32" && (g(0).1 >= 1 << 31 || g(1).1 >= 1 << 31 || r.1 >= 1 << 31) { TOP } else { r }
        }
        "v_mul_u32_u24" => mul(u24(g(0)), u24(g(1))),
        "v_mad_u32_u24" => add(mul(u24(g(0)), u24(g(1))), g(2)),
        "v_mad_i32_i24" if g(0).1 < 1 << 23 && g(1).1 < 1 << 23 => add(mul(g(0), g(1)), g(2)),
        "v_mul_hi_u32" | "s_mul_hi_u32" => Iv(0, (g(0).1 * g(1).1) >> 32),
        "v_lshlrev_b32" => shl(g(1), g(0)),
        "v_lshrrev_b32" => shr(g(1), g(0)),
        "s_lshl_b32" => shl(g(0), g(1)),
        "s_lshr_b32" => shr(g(0), g(1)),
        "s_ashr_i32" if g(0).1 < 1 << 31 => shr(g(0), g(1)),
        "v_lshl_add_u32" => add(shl(g(0), g(1)), g(2)),
        "v_add_lshl_u32" => shl(add(g(0), g(1)), g(2)),
        "v_lshl_or_b32" => or(shl(g(0), g(1)), g(2)),
        "v_and_b32" | "s_and_b32" => Iv(0, g(0).1.min(g(1).1)),
        "v_and_or_b32" => or(Iv(0, g(0).1.min(g(1).1)), g(2)),
        "s_or_b32" | "v_or_b32" => or(g(0), g(1)),
        "s_and_not1_b32" => Iv(0, g(0).1),
        "s_bitset0_b32" => Iv(0, g(1).1),
        "v_bfe_u32" => match g(2).single() {
            Some(w) if w < 32 => Iv(0, (1u64 << w) - 1),
            _ => TOP,
        },
        "s_bfe_u32" => match g(1).single() {
            Some(c) if (c >> 16) & 0x7f < 32 => Iv(0, (1u64 << ((c >> 16) & 0x7f)) - 1),
            _ => TOP,
        },
        "v_min_u32" => Iv(g(0).0.min(g(1).0), g(0).1.min(g(1).1)),
        "v_max_i32" if g(0).1 < 1 << 31 && g(1).1 < 1 << 31 => Iv(g(0).0.max(g(1).0), g(0).1.max(g(1).1)),
        "v_mbcnt_lo_u32_b32" => Iv::mk(g(1).0, g(1).1 + 32),
        "s_addk_i32" if g(0).1 < 0x8000 => add(g(1), g(0)),
        _ => TOP,
    }
}

fn is_exec(o: &Opnd) -> bool {
    matches!(o, Opnd::S(EXEC_LO, _))
}

/// An SGPR destination that includes EXEC_LO (exec, exec_lo, or a range through it).
fn dst_exec(o: &Opnd) -> bool {
    matches!(o, Opnd::S(n, c) if *n <= EXEC_LO && EXEC_LO < n + c)
}

/// Instructions that write EXEC without naming it as their destination (ISA guide 16.3:
/// S_*_SAVEEXEC, S_AND_NOT*_WREXEC; S_MOVRELD writes SGPR[D + M0]). v_cmpx is handled on its
/// own.
fn implicit_exec_write(mn: &str) -> bool {
    mn.contains("saveexec") || mn.contains("wrexec") || mn.starts_with("s_movreld")
}

/// Bytes per address of the DS loads and stores the checks model (ISA guide 12: DS_LOAD_*,
/// DS_STORE_*; ds_store_2addr_stride64_b32 stores one dword at each of its two addresses).
/// None: any other DS operation.
fn ds_size(mn: &str) -> Option<u64> {
    Some(match mn {
        "ds_load_u8" | "ds_load_i8" | "ds_load_u8_d16" | "ds_load_u8_d16_hi" | "ds_load_i8_d16" | "ds_load_i8_d16_hi" | "ds_store_b8" | "ds_store_b8_d16_hi" => 1,
        "ds_load_u16" | "ds_load_i16" | "ds_load_u16_d16" | "ds_load_u16_d16_hi" | "ds_store_b16" | "ds_store_b16_d16_hi" => 2,
        "ds_load_b32" | "ds_store_b32" | "ds_store_2addr_stride64_b32" => 4,
        "ds_load_b64" | "ds_store_b64" => 8,
        "ds_load_b96" | "ds_store_b96" => 12,
        "ds_load_b128" | "ds_store_b128" => 16,
        _ => return None,
    })
}

/// A DS operation not modelled (`ds_size` None): its first operand, if a VGPR, may be written
/// (returning forms); the value is unknown.
fn ds_other(st: &mut VSt, op: &Op, pend_writes: &mut Vec<Wr>) {
    if let Some(Opnd::V(n, c, _)) = op.ops.first().map(|s| &s.o) {
        let (n, c) = (*n, *c);
        st.sref.retain(|x| (x.1).0 < n || (x.1).0 >= n + c);
        if st.cmpx.as_ref().is_some_and(|x| x.0 >= n && x.0 < n + c) {
            st.cmpx = None;
        }
        pend_writes.push((op.ops[0].o.clone(), Val::top(), vec![O_OTHER], None));
    }
}

/// One operation of the value analysis (intervals, origins, EXEC).
/// `tags`: the tag table and the current barrier interval (paths.rs), or None.
pub(crate) fn step_value(st: &mut VSt, op: &Op, i: usize, at: &mut AtInst, mut tags: Option<(&mut TagTab, u32)>, pend_writes: &mut Vec<Wr>) {
    let mn = op.mn.as_str();
    let base = mn.strip_suffix("_e32").or_else(|| mn.strip_suffix("_e64")).unwrap_or(mn);
    let base = base.strip_prefix("v_dual_").map(|b| format!("v_{b}")).unwrap_or(base.to_string());
    let base = base.as_str();
    // The EXEC facts die with the registers they are about, for every instruction and before
    // any of the early returns below: a fact `sA = lanes that failed the compare of v` when sA
    // or v is written, the pending v_cmpx when v is written or EXEC is written implicitly
    // (s_*_saveexec; an explicit EXEC destination clears it below, v_cmpx sets it anew).
    for r in defs_uses(op).0 {
        match r {
            Reg::S(k) => st.sref.retain(|x| x.0 != k),
            Reg::V(n, _) => {
                st.sref.retain(|x| (x.1).0 != n);
                if st.cmpx.as_ref().is_some_and(|x| x.0 == n) {
                    st.cmpx = None;
                }
            }
        }
    }
    if mn.contains("saveexec") {
        st.cmpx = None;
    }
    // implicit EXEC writes not modelled exactly: every saveexec form but s_and_saveexec (its
    // mask is computed below), the wrexec forms, and s_movreld (its destination is M0-relative,
    // EXEC included). EXEC may then enable any lane: its mask is unknown, it is not full, and
    // the active-lane values are the all-lane values (as for an explicit EXEC write below).
    if implicit_exec_write(mn) && !base.starts_with("s_and_saveexec") {
        st.cmpx = None;
        st.s[EXEC_LO as usize] = Val::top();
        st.exec_full = false;
        st.va = st.vall.clone();
        if mn.starts_with("s_movreld") {
            // any SGPR may be the destination
            st.s.iter_mut().for_each(|x| *x = Val::top());
            st.saved_full = 0;
            st.sref.clear();
        }
    }
    // LDS accesses (d)
    if mn.starts_with("ds_") {
        // bytes per address of the DS forms modelled here (address operand: ops[0] for a
        // store, ops[1] for a load). Any other DS operation (2addr forms but this one, atomics,
        // exchanges, append, ..) may write LDS anywhere: its range is unbounded, which (d)
        // reports, and on the tagged run it is an LDS store without addresses ((c) survival)
        let Some(size) = ds_size(mn) else {
            at.lds.push((0, 1 << 40));
            if tags.is_some() {
                at.exec_full = st.exec_full;
                at.st = Some(vec![(vec![O_OTHER], vec![O_OTHER], None)]);
            }
            return ds_other(st, op, pend_writes);
        };
        let addr_op = if mn.starts_with("ds_store") { &op.ops[0] } else { &op.ops[1] };
        let a = src_val(st, addr_op).iv();
        let offs: Vec<u64> = if mn == "ds_store_2addr_stride64_b32" {
            vec![op.mods.offset0.unwrap_or(0) as u64 * 256, op.mods.offset1.unwrap_or(0) as u64 * 256]
        } else {
            vec![op.mods.offset.unwrap_or(0) as u64]
        };
        for o in &offs {
            at.lds.push((a.0 + o, a.1 + o + size));
        }
        let lane_addr = lanes_of(&src_val(st, addr_op));
        // alignment, as the interpreter requires it: every active lane, or every possible value
        let odd = |x: u32| offs.iter().any(|o| !(x as u64 + o).is_multiple_of(size));
        at.misaligned = match (&src_val(st, addr_op), exec_mask(st)) {
            (Val::L(l), m) => (0..LANES).any(|k| m.is_none_or(|m| m >> k & 1 == 1) && odd(l[k])),
            (Val::S(s), m) => m != Some(0) && s.iter().any(|x| odd(*x)),
            (Val::I(_), m) => m != Some(0),
        };
        if let (true, Some((tab, _))) = (mn.starts_with("ds_store"), tags.as_mut()) {
            at.exec_full = st.exec_full;
            // stored dwords: (data VGPR, byte offset from the address)
            let off = op.mods.offset.unwrap_or(0) as u64;
            let first = |k: usize| match &op.ops[k].o {
                Opnd::V(n, _, Half::Full) => Some(*n),
                _ => None,
            };
            let dw: Vec<(Option<u16>, u64)> = match mn {
                "ds_store_2addr_stride64_b32" => vec![(first(1), op.mods.offset0.unwrap_or(0) as u64 * 256), (first(2), op.mods.offset1.unwrap_or(0) as u64 * 256)],
                "ds_store_b128" => (0..4).map(|j| (first(1).map(|n| n + j as u16), off + 4 * j)).collect(),
                _ => vec![(None, 0)],
            };
            let items = dw
                .into_iter()
                .map(|(r, o)| match r {
                    Some(n) => {
                        let a = lane_addr.as_ref().map(|a| tab.addr_id(a.iter().map(|x| x.wrapping_add(o as u32)).collect()));
                        (st.org[n as usize * 2].clone(), st.org[n as usize * 2 + 1].clone(), a)
                    }
                    None => (vec![O_OTHER], vec![O_OTHER], None),
                })
                .collect();
            at.st = Some(items);
        }
        // LDS loads with tags: each destination half gets the per-lane address it was read from
        if let (true, Some((tab, iv)), Opnd::V(n, _, Half::Full)) = (mn.starts_with("ds_load"), tags.as_mut(), &op.ops[0].o) {
            let off = op.mods.offset.unwrap_or(0) as u64;
            let halves: Vec<(u16, Half, u64)> = match mn {
                "ds_load_b64" | "ds_load_b128" | "ds_load_b32" => {
                    let nd = match mn {
                        "ds_load_b64" => 2,
                        "ds_load_b128" => 4,
                        _ => 1,
                    };
                    (0..nd).flat_map(|j| [(*n + j, Half::Lo, off + 4 * j as u64), (*n + j, Half::Hi, off + 4 * j as u64 + 2)]).collect()
                }
                "ds_load_u16_d16" => vec![(*n, Half::Lo, off)],
                "ds_load_u16_d16_hi" => vec![(*n, Half::Hi, off)],
                _ => vec![],
            };
            if !halves.is_empty() {
                // a redefined VGPR invalidates the compare facts about it (as below)
                for (r, _, _) in &halves {
                    st.sref.retain(|x| (x.1).0 != *r);
                    if st.cmpx.as_ref().is_some_and(|x| x.0 == *r) {
                        st.cmpx = None;
                    }
                }
                for (r, h, o) in halves {
                    let a = match &lane_addr {
                        Some(a) => tab.addr_id(a.iter().map(|x| x.wrapping_add(o as u32)).collect()),
                        None => NOADDR,
                    };
                    let t = tab.id(Tag::Lds { iv: *iv, a });
                    pend_writes.push((Opnd::V(r, 1, h), Val::top(), vec![t], None));
                }
                return;
            }
        }
    }
    if no_dest(mn) || op.ops.is_empty() {
        // EXEC writes of v_cmpx: EXEC = compare result (a subset of the active lanes)
        if mn.starts_with("v_cmpx") {
            // exact: EXEC = old EXEC & (lanes where src0 op src1 holds), when EXEC and both
            // operands are known lane by lane (16.9; inactive lanes become 0)
            let ty = base.rsplit('_').next().unwrap_or("");
            let cop = base.trim_start_matches("v_cmpx_").split('_').next().unwrap_or("");
            let lane = |k: usize| -> Option<Vec<u32>> {
                let o = op.ops.get(k)?;
                if o.abs || o.neg {
                    return None;
                }
                match &o.o {
                    Opnd::Imm(c) => Some(vec![*c as u32; LANES]),
                    Opnd::V(v, 1, Half::Full) => lanes_of(&st.vall[*v as usize]),
                    Opnd::S(n, 1) if *n < 128 => st.s[*n as usize].single().map(|x| vec![x; LANES]),
                    _ => None,
                }
            };
            let new = (|| {
                let (old, a, b) = (exec_mask(st)?, lane(0)?, lane(1)?);
                let mut m = 0u32;
                for l in 0..LANES {
                    if old >> l & 1 == 1 && cmp_u32(cop, ty, a[l], b[l])? {
                        m |= 1 << l;
                    }
                }
                Some(m)
            })();
            st.s[EXEC_LO as usize] = new.map(Val::k).unwrap_or_else(Val::top);
            st.s[EXEC_HI as usize] = Val::top();
            st.exec_full = false;
            // EXEC = lanes where (constant `c` <op> VGPR) holds
            st.cmpx = match (&op.ops[0].o, &op.ops[1].o) {
                (Opnd::Imm(c), Opnd::V(v, 1, Half::Full)) if !op.ops[0].neg && !op.ops[1].abs && !op.ops[1].neg => {
                    Some((*v, base.trim_start_matches("v_cmpx_").to_string(), *c as u32, st.exec_copy))
                }
                _ => None,
            };
        }
        return;
    }
    let dst = op.ops[0].o.clone();
    let mut srcs: Vec<Val> = op.ops[1..].iter().map(|s| src_val(st, s)).collect();
    if matches!(base, "s_addk_i32" | "s_mulk_i32" | "s_bitset0_b32") {
        // read-modify-write: the destination is the second source
        srcs.push(src_val(st, &op.ops[0]));
    }
    // under EXEC = 0 it reads lane 0, which is not an active lane (16.8; exec.rs)
    if base == "v_readfirstlane_b32" && !st.exec_full && exec_mask(st).is_none_or(|m| m == 0) {
        if let Opnd::V(n, 1, Half::Full) = op.ops[1].o {
            srcs[0] = st.vall[n as usize].clone();
        }
    }
    // exact 64-bit scalar constants (s_mov_b64 of an inline constant or SGPR pair, s_bfm_b64),
    // as exec.rs computes them; written as two 32-bit halves
    // (an EXEC destination goes to the EXEC branch below, never here)
    if let (Opnd::S(n, 2), "s_mov_b64" | "s_bfm_b64", false) = (&dst, base, dst_exec(&dst)) {
        let r64 = |o: &Opnd| -> Option<u64> {
            match o {
                Opnd::Imm(v) => Some(*v as u64),
                Opnd::S(k, 2) if (*k as usize) + 1 < 128 => Some(st.s[*k as usize].single()? as u64 | (st.s[*k as usize + 1].single()? as u64) << 32),
                _ => None,
            }
        };
        let r = match base {
            "s_mov_b64" => r64(&op.ops[1].o),
            _ => match (srcs[0].single(), srcs.get(1).and_then(|x| x.single())) {
                (Some(a), Some(b)) => Some(if a & 63 == 0 { 0 } else { u64::MAX >> (64 - (a & 63)) } << (b & 63)),
                _ => None,
            },
        };
        if let Some(r) = r {
            pend_writes.push((Opnd::S(*n, 1), Val::k(r as u32), vec![O_OTHER], None));
            pend_writes.push((Opnd::S(*n + 1, 1), Val::k((r >> 32) as u32), vec![O_OTHER], None));
            return;
        }
    }
    // EXEC (the exact forms need EXEC_LO as the destination's first dword; any other range
    // through EXEC_LO gets an unknown mask: `newx` below is only computed for those forms)
    if dst_exec(&dst) {
        // the low dword of the new EXEC (wave32: EXEC_HI is not used), exact if the operands'
        // low dwords are (bitwise 64-bit operations act on the low dwords independently)
        let lo = |s: &Src| -> Option<u32> {
            if s.abs || s.neg {
                return None;
            }
            match &s.o {
                Opnd::Imm(v) => Some(*v as u32),
                Opnd::S(k, _) if *k < 128 => st.s[*k as usize].single(),
                _ => None,
            }
        };
        let b32 = base.replace("_b64", "_b32");
        let newx: Option<u32> = match b32.as_str() {
            "s_mov_b32" | "s_and_b32" | "s_or_b32" | "s_xor_b32" | "s_nor_b32" | "s_and_not1_b32" => {
                op.ops[1..].iter().map(lo).collect::<Option<Vec<u32>>>().and_then(|a| exact(&b32, &a))
            }
            _ => None,
        };
        let shrink = matches!(base, "s_and_b32" | "s_and_b64") && op.ops[1..].iter().any(|s| is_exec(&s.o))
            || matches!(base, "s_and_not1_b32" | "s_and_not1_b64") && is_exec(&op.ops[1].o);
        let restore_full = match (base, &op.ops[1..]) {
            ("s_mov_b32" | "s_mov_b64", [s]) | ("s_or_b32" | "s_or_b64", [_, s]) => matches!(s.o, Opnd::S(n, _) if n < 128 && st.saved_full >> n & 1 == 1),
            _ => false,
        };
        // EXEC = sA where sA = (copy of EXEC) & ~(lanes where `c op v` held): every lane
        // now active fails the compare (if v is unchanged since)
        let refine = match (base, &op.ops[1..]) {
            ("s_mov_b32", [s1]) => match s1.o {
                Opnd::S(n, 1) => st.sref.iter().find(|x| x.0 == n).map(|x| x.1.clone()),
                _ => None,
            },
            _ => None,
        };
        st.cmpx = None;
        if restore_full {
            st.exec_full = true;
            st.va = st.vall.clone();
        } else if let Some((v, cmp, c)) = refine {
            st.exec_full = false;
            st.va = st.vall.clone();
            // lanes where !(c cmp v)
            let x = st.va[v as usize].clone();
            let c = c as u64;
            st.va[v as usize] = match cmp.as_str() {
                "le_u32" => x.filter(|y| y < c, 0, c.saturating_sub(1)), // !(c <= v): v < c
                "lt_u32" => x.filter(|y| y <= c, 0, c),                  // !(c < v): v <= c
                "ge_u32" => x.filter(|y| y > c, c + 1, u64::MAX),        // !(c >= v): v > c
                "gt_u32" => x.filter(|y| y >= c, c, u64::MAX),           // !(c > v): v >= c
                _ => x,
            };
        } else if !shrink {
            // EXEC may enable lanes whose values were not tracked as active
            st.exec_full = false;
            st.va = st.vall.clone();
        } else {
            st.exec_full = false;
        }
        // the exact mask (all lanes: a full EXEC, whatever the branch above concluded)
        let newx = if st.exec_full { Some(u32::MAX) } else { newx };
        if newx == Some(u32::MAX) && !st.exec_full {
            st.exec_full = true;
            st.va = st.vall.clone();
        }
        st.s[EXEC_LO as usize] = newx.map(Val::k).unwrap_or_else(Val::top);
        // a range through EXEC_LO also writes EXEC_HI (not tracked)
        if matches!(dst, Opnd::S(n, c) if n + c > EXEC_HI) {
            st.s[EXEC_HI as usize] = Val::top();
        }
        return;
    }
    if matches!(base, "s_and_saveexec_b32" | "s_and_saveexec_b64") {
        // 16.3: D = EXEC; EXEC = S0 & EXEC (low dwords; exact when both are known)
        let old = exec_mask(st);
        let s0 = match &op.ops[1].o {
            Opnd::Imm(v) => Some(*v as u32),
            Opnd::S(k, _) if *k < 128 => st.s[*k as usize].single(),
            _ => None,
        };
        st.s[EXEC_LO as usize] = old.zip(s0).map(|(o, x)| Val::k(o & x)).unwrap_or_else(Val::top);
        if base.ends_with("_b64") {
            st.s[EXEC_HI as usize] = Val::top();
        }
        if let Opnd::S(n, c) = dst {
            for k in n..n + c {
                if k < 128 && k != NULL {
                    st.s[k as usize] = if k == n { old.map(Val::k).unwrap_or_else(Val::top) } else { Val::top() };
                    // only the low dword is the wave32 EXEC; the high one holds EXEC_HI
                    if st.exec_full && k == n && k < NULL {
                        st.saved_full |= 1u128 << k;
                    } else {
                        st.saved_full &= !(1u128 << k);
                    }
                }
            }
        }
        st.exec_full = false;
        return;
    }
    // sA = sX & ~EXEC after a v_cmpx, where sX holds the EXEC from right before the v_cmpx
    // (unwritten since): the lanes of sA were active before the compare and fail it. Without
    // that provenance (e.g. sX = -1) sA may hold lanes nothing was compared in: no refinement.
    // sA must lie below VCC: VCC and above have implicit writes that would not end the fact.
    let new_ref = match (base, &dst, &op.ops[1..], &st.cmpx) {
        ("s_and_not1_b32", Opnd::S(a, 1), [x, e], Some((v, cmp, c, pre))) if is_exec(&e.o) && *a < 106 => match x.o {
            Opnd::S(k, 1) if k < 128 && pre >> k & 1 == 1 => Some((*a, (*v, cmp.clone(), *c))),
            _ => None,
        },
        _ => None,
    };
    if let Opnd::S(a, c) = dst {
        st.sref.retain(|x| x.0 < a || x.0 >= a + c);
    }
    if let Some(r) = new_ref {
        st.sref.push(r);
    }
    if let Opnd::V(n, c, _) = dst {
        // a redefined VGPR invalidates the compare facts about it
        st.sref.retain(|x| (x.1).0 < n || (x.1).0 >= n + c);
        if st.cmpx.as_ref().is_some_and(|x| x.0 >= n && x.0 < n + c) {
            st.cmpx = None;
        }
    }
    // value and origins of the result
    let lk = load_kind(mn);
    let mut v = if lk.is_some() || mn.starts_with("v_cmp") || mn.starts_with("v_wmma") { Val::top() } else { value(base, &srcs) };
    if op.mods.clamp && srcs.iter().map(|x| x.iv().1).sum::<u64>() > u32::MAX as u64 {
        // v_add_nc_u32 saturates (7.2.3.1): `value` wraps, the same only if the sum cannot
        // exceed 32 bits
        v = Val::top();
    }
    let org: Vec<u32> = if mn.starts_with("ds_load") {
        match tags.as_mut() {
            Some((tab, iv)) => vec![tab.id(Tag::Lds { iv: *iv, a: NOADDR })],
            None => vec![O_LDS],
        }
    } else if mn.starts_with("v_wmma") {
        vec![O_OTHER]
    } else if matches!(base, "v_mov_b32") && !op.ops[1].abs && !op.ops[1].neg {
        match &op.ops[1].o {
            // half by half (the high half's origins in org_hi below)
            Opnd::V(n, 1, Half::Full) => st.org[*n as usize * 2].clone(),
            Opnd::Imm(0) => vec![O_ZERO],
            _ => vec![O_OTHER],
        }
    } else {
        vec![O_OTHER]
    };
    let org_hi: Option<Vec<u32>> = match (&op.ops.get(1).map(|x| &x.o), base) {
        (Some(Opnd::V(n, 1, Half::Full)), "v_mov_b32") if !op.ops[1].abs && !op.ops[1].neg => Some(st.org[*n as usize * 2 + 1].clone()),
        _ => None,
    };
    if mn.starts_with("v_wmma") {
        at.exec_full = st.exec_full;
        // per operand slot (VGPR j, half h -> slot 2j + h) the origins, for the identity check
        let slots = |k: usize| -> Vec<Vec<u32>> {
            match &op.ops[k].o {
                Opnd::V(n, 8, Half::Full) => (0..16).map(|s| st.org[(*n as usize + s / 2) * 2 + s % 2].clone()).collect(),
                _ => vec![vec![O_OTHER]; 16],
            }
        };
        at.wslots = Some((slots(1), slots(2)));
        let o = |k: usize| -> Vec<u32> {
            let mut s = Vec::new();
            for r in regs(&op.ops[k].o) {
                if let Reg::V(n, h) = r {
                    s = union(&s, &st.org[(n as usize) * 2 + h as usize]);
                }
            }
            s
        };
        let c = if matches!(op.ops[3].o, Opnd::Imm(0)) { None } else { Some(o(3)) };
        at.wmma = Some((o(1), o(2), c));
        // with tags: D is the next version of the chain C holds (VGPR k of C = part k of one
        // (chain, version)), or a new chain started here (C = inline 0 or all halves zero)
        if let (Some((tab, _)), Opnd::V(d, 8, Half::Full)) = (tags.as_mut(), &op.ops[0].o) {
            let cur: Result<(u32, u32), String> = match &op.ops[3].o {
                Opnd::Imm(0) => Ok((i as u32, 0)),
                Opnd::V(c, 8, Half::Full) => {
                    let mut seen: BTreeSet<(u32, u32)> = BTreeSet::new();
                    let mut zero = true;
                    let mut bad = None;
                    for k in 0..8u16 {
                        for h in 0..2usize {
                            let os = &st.org[(*c + k) as usize * 2 + h];
                            if os.iter().any(|x| *x != O_ZERO) {
                                zero = false;
                            }
                            for x in os {
                                match tab.tags[*x as usize] {
                                    Tag::Acc { chain, ver, part } if part as u16 == k => {
                                        seen.insert((chain, ver));
                                    }
                                    Tag::Zero => {}
                                    t => bad = Some(format!("C VGPR {k} holds {t:?}")),
                                }
                            }
                        }
                    }
                    match (zero, bad, seen.len()) {
                        (true, _, _) => Ok((i as u32, 0)),
                        (false, Some(b), _) => Err(b),
                        (false, None, 1) if !st.org[*c as usize * 2..(*c as usize + 8) * 2].iter().any(|v| v.contains(&O_ZERO)) => Ok(seen.into_iter().next().unwrap()),
                        _ => Err(format!("C holds accumulator versions {seen:?} (and zero on some path: {})", !zero)),
                    }
                }
                x => Err(format!("C operand {x:?}")),
            };
            at.dacc = Some(cur.clone().map(|(c, v)| (c, v + 1)));
            if let Ok((chain, ver)) = cur {
                for k in 0..8u16 {
                    let t = tab.id(Tag::Acc { chain, ver: ver + 1, part: k as u8 });
                    pend_writes.push((Opnd::V(d + k, 1, Half::Full), Val::top(), vec![t], None));
                }
                return;
            }
        }
    }
    if matches!(op.ops[0].o, Opnd::V(_, _, Half::Lo | Half::Hi)) || mn.contains("_d16") {
        v = Val::top();
    }
    // 16-bit moves keep the data's origin half by half (v_pack_b32_f16: low half from src0,
    // high half from src1; v_mov_b16: the destination half from the source half)
    // An accumulator part's tag names its VGPR, not the half: a 16-bit move keeps it only from a
    // half to the same half (`to`), and an f16 operation or a source modifier never does.
    let half_org = |s: &Src, to: Option<Half>| -> Option<Vec<u32>> {
        let (n, h) = match &s.o {
            Opnd::V(n, 1, h @ (Half::Lo | Half::Hi)) if !s.abs && !s.neg => (*n as usize, *h),
            _ => return None,
        };
        let o = &st.org[n * 2 + (h == Half::Hi) as usize];
        let is_acc = |t: &u32| tags.as_ref().is_some_and(|(tab, _)| matches!(tab.tags[*t as usize], Tag::Acc { .. }));
        Some(if to != Some(h) && o.iter().any(is_acc) { vec![O_OTHER] } else { o.clone() })
    };
    if base == "v_pack_b32_f16" && op.mods.op_sel.is_none() {
        if let (Opnd::V(n, 1, Half::Full), Some(lo), Some(hi)) = (&dst, half_org(&op.ops[1], None), half_org(&op.ops[2], None)) {
            pend_writes.push((Opnd::V(*n, 1, Half::Lo), Val::top(), lo, None));
            pend_writes.push((Opnd::V(*n, 1, Half::Hi), Val::top(), hi, None));
            return;
        }
    }
    if base == "v_mov_b16" {
        let to = if let Opnd::V(_, 1, h) = &dst { Some(*h) } else { None };
        if let Some(o) = half_org(&op.ops[1], to) {
            pend_writes.push((dst, v, o, None));
            return;
        }
    }
    // D16 loads write one half and keep the other (ISA guide 16.15 DS_LOAD_U16_D16[_HI], 16.16
    // BUFFER_LOAD_D16[_HI]_B16: bits 15:0, or 31:16 for _hi, the other half unchanged), as
    // exec.rs executes them
    let dst = match dst {
        Opnd::V(n, 1, Half::Full) if lk.is_some() && mn.contains("_d16_hi") => Opnd::V(n, 1, Half::Hi),
        Opnd::V(n, 1, Half::Full) if lk.is_some() && mn.contains("_d16") => Opnd::V(n, 1, Half::Lo),
        d => d,
    };
    pend_writes.push((dst, v, org, org_hi));
}

/// A pending register write: destination, value, origins (of the high half too unless the
/// fourth element gives the high half's own origins).
pub(crate) type Wr = (Opnd, Val, Vec<u32>, Option<Vec<u32>>);

pub(crate) fn apply_writes(st: &mut VSt, w: Vec<Wr>, mn: &str) {
    for (dst, v, org, org_hi) in w {
        match dst {
            Opnd::S(n, c) => {
                for k in n..n + c {
                    // a write to null is discarded (it reads as 0)
                    if k < 128 && k != NULL {
                        st.s[k as usize] = if c == 1 { v.clone() } else { Val::top() };
                        st.saved_full &= !(1u128 << k);
                    }
                }
            }
            Opnd::V(..) => {
                let halves: Vec<(u16, u8)> = regs(&dst).into_iter().filter_map(|r| if let Reg::V(n, h) = r { Some((n, h)) } else { None }).collect();
                let regsn: BTreeSet<u16> = halves.iter().map(|x| x.0).collect();
                let single = regsn.len() == 1 && halves.len() == 2 && !mn.contains("_d16");
                for n in &regsn {
                    let nv = if single { v.clone() } else { Val::top() };
                    let n = *n as usize;
                    if st.exec_full {
                        st.va[n] = nv.clone();
                        st.vall[n] = nv;
                    } else {
                        // under an exact EXEC mask, lane by lane: the active lanes get the new
                        // value, the others keep theirs; otherwise the join over the lanes
                        let sel = exec_mask(st).and_then(|m| {
                            let (old, new) = (lanes_of(&st.vall[n])?, lanes_of(&nv)?);
                            Some(Val::lanes((0..LANES).map(|l| if m >> l & 1 == 1 { new[l] } else { old[l] }).collect()))
                        });
                        st.vall[n] = sel.unwrap_or_else(|| st.vall[n].join(&nv));
                        st.va[n] = nv;
                    }
                }
                for (n, h) in halves {
                    let k = n as usize * 2 + h as usize;
                    let o = if h == 1 { org_hi.as_ref().unwrap_or(&org) } else { &org };
                    st.org[k] = if st.exec_full { o.clone() } else { union(&st.org[k], o) };
                }
            }
            _ => {}
        }
    }
}

/// Forward value analysis to a fixpoint; returns the facts at each instruction.
/// The entry state of a wave: v0 (local ids) in `v0`, SGPR k = v for (k, v) in `sconst`, s2 the
/// descriptor set address, everything else unknown.
pub(crate) fn init_state(v0: Iv, sconst: &[(usize, u32)]) -> VSt {
    let mut init = VSt { s: vec![Val::top(); 128], va: vec![Val::top(); 256], vall: vec![Val::top(); 256], org: vec![vec![O_OTHER]; 512], exec_full: true, saved_full: 0, exec_copy: 0, cmpx: None, sref: vec![] };
    init.s[NULL as usize] = Val::k(0);
    init.s[2] = Val::k(crate::setup::SET_LO);
    for (k, v) in sconst {
        init.s[*k] = Val::k(*v);
    }
    // a wave32 of consecutive local ids: lane l has v0 = first + l
    let wave32 = v0.1 - v0.0 == LANES as u64 - 1;
    let v = if wave32 { Val::lanes((0..LANES as u32).map(|l| v0.0 as u32 + l).collect()) } else { Val::of_iv(v0) };
    init.va[0] = v.clone();
    init.vall[0] = v;
    // EXEC as an exact lane mask (`exec_mask`): all 32 lanes of the wave32 start active; for any
    // other wave model (the pack ISAs' v0 range) it stays unknown
    if wave32 {
        init.s[EXEC_LO as usize] = Val::k(u32::MAX);
    }
    init
}

/// EXEC as an exact lane mask, if known. Invariant: the EXEC_LO slot of `VSt::s` holds the
/// current EXEC or is unknown; every EXEC write (an EXEC destination, v_cmpx, s_and_saveexec)
/// updates it in `step_value`, exactly when its operands are exact, else to unknown.
pub(crate) fn exec_mask(st: &VSt) -> Option<u32> {
    st.s[EXEC_LO as usize].single()
}

/// `a op b` for the integer compares of v_cmpx (16.9: `src0 op src1`), as exec.rs's cmp_ord.
fn cmp_u32(op: &str, ty: &str, a: u32, b: u32) -> Option<bool> {
    let o = match ty {
        "u32" => a.cmp(&b),
        "i32" => (a as i32).cmp(&(b as i32)),
        _ => return None,
    };
    use std::cmp::Ordering::*;
    Some(match op {
        "lt" => o == Less,
        "le" => o != Greater,
        "gt" => o == Greater,
        "ge" => o != Less,
        "eq" => o == Equal,
        "ne" | "lg" => o != Equal,
        _ => return None,
    })
}

/// After the operations of instruction `ins` (writes applied): SGPRs holding a copy of a full
/// EXEC (`saved_full`) and of the current EXEC (`exec_copy`, also in the pending v_cmpx's
/// provenance mask). Any write of EXEC (an EXEC destination, v_cmpx, s_and_saveexec) clears
/// `exec_copy`; a write of an SGPR clears its bit; `s_mov_b32 sX, exec_lo` sets it, and
/// `s_mov_b32 exec_lo, sX` leaves only sX. VCC and above are never tracked (implicit writes).
pub(crate) fn note_exec_copy(st: &mut VSt, ins: &Inst, exec_full: bool) {
    const TRACKED: u16 = 106; // VCC_LO
    for op in ops_of(ins) {
        let mn = op.mn.as_str();
        let writes_exec = mn.starts_with("v_cmpx") || implicit_exec_write(mn) || op.ops.first().is_some_and(|d| !no_dest(mn) && dst_exec(&d.o));
        if mn.starts_with("s_movreld") {
            // any SGPR may be the destination
            st.exec_copy = 0;
            st.saved_full = 0;
            st.cmpx = None;
        }
        if writes_exec {
            st.exec_copy = 0;
        }
        for r in defs_uses(op).0 {
            if let Reg::S(k) = r {
                if k < 128 {
                    st.exec_copy &= !(1u128 << k);
                    if let Some(c) = st.cmpx.as_mut() {
                        c.3 &= !(1u128 << k);
                    }
                }
            }
        }
        if mn == "s_mov_b32" {
            match (&op.ops[0].o, &op.ops[1].o) {
                // sX = EXEC
                (Opnd::S(d, 1), Opnd::S(EXEC_LO, _)) if *d < TRACKED => st.exec_copy |= 1u128 << d,
                // EXEC = sX: sX now holds a copy of EXEC
                (Opnd::S(EXEC_LO, 1), Opnd::S(x, 1)) if *x < TRACKED => st.exec_copy = 1u128 << x,
                _ => {}
            }
        }
    }
    if matches!(ins.x.mn.as_str(), "s_mov_b32" | "s_mov_b64") {
        if let (Opnd::S(d, _), Opnd::S(EXEC_LO, _)) = (&ins.x.ops[0].o, &ins.x.ops[1].o) {
            // the low dword only: the high half of a 64-bit copy is EXEC_HI, which is not the
            // wave32 EXEC (review round 4: restoring EXEC from it was taken as a full EXEC)
            // not null, M0 or EXEC itself: EXEC's own writes do not clear `saved_full`
            if *d < NULL && exec_full {
                st.saved_full |= 1u128 << d;
            }
        }
    }
}

pub fn values(p: &Prog, succ: &[Vec<usize>], v0: Iv, sconst: &[(usize, u32)]) -> R<Vec<AtInst>> {
    let n = p.insts.len();
    let init = init_state(v0, sconst);
    let mut inp: Vec<Option<VSt>> = vec![None; n];
    let mut visits = vec![0u32; n];
    inp[0] = Some(init);
    let mut work: Vec<usize> = vec![0];
    let mut at = vec![AtInst::default(); n];
    let mut rounds = 0u64;
    while let Some(i) = work.pop() {
        rounds += 1;
        if rounds > 5_000_000 {
            return Err("value analysis does not converge".into());
        }
        let mut st = inp[i].clone().unwrap();
        let mut a = AtInst::default();
        let ins = &p.insts[i];
        let mut w = Vec::new();
        for op in ops_of(ins) {
            step_value(&mut st, op, i, &mut a, None, &mut w);
        }
        let exec_full = st.exec_full;
        apply_writes(&mut st, w, &ins.x.mn);
        note_exec_copy(&mut st, ins, exec_full);
        at[i] = a;
        for s in &succ[i] {
            let new = match &inp[*s] {
                None => st.clone(),
                Some(old) => {
                    let j = old.join(&st);
                    if &j == old {
                        continue;
                    }
                    visits[*s] += 1;
                    if visits[*s] > 4 { old.widen(&j) } else { j }
                }
            };
            inp[*s] = Some(new);
            work.push(*s);
        }
    }
    Ok(at)
}

/// (c) the SPIR-V side's types: every OpCooperativeMatrixMulAddKHR has A, B f16 16x16 with
/// uses MatrixA / MatrixB, C and result f32 16x16 accumulators.
pub fn muladd_types(m: &tv::spirv::Module) -> R<(usize, Vec<String>)> {
    use tv::spirv::op;
    let mut bad = Vec::new();
    let def = |id: u32| m.def.get(&id).map(|k| &m.insts[*k]);
    let cval = |id: u32| -> Option<u32> { def(id).filter(|i| i.op == op::CONSTANT).map(|i| i.w[2]) };
    let ty_of = |id: u32| def(id).and_then(|i| i.result_type());
    let desc = |t: u32| -> Option<(u32, u32, u32, u32)> {
        let ti = def(t)?;
        if ti.op != op::TYPE_COOPERATIVE_MATRIX_KHR {
            return None;
        }
        let comp = def(ti.w[1])?;
        let width = if comp.op == op::TYPE_FLOAT { comp.w[1] } else { 0 };
        Some((width, cval(ti.w[3])?, cval(ti.w[4])?, cval(ti.w[5])?))
    };
    let mut n = 0;
    for ins in &m.insts {
        if ins.op != op::COOPERATIVE_MATRIX_MUL_ADD_KHR {
            continue;
        }
        n += 1;
        let r = desc(ins.w[0]);
        let a = ty_of(ins.w[2]).and_then(desc);
        let b = ty_of(ins.w[3]).and_then(desc);
        let c = ty_of(ins.w[4]).and_then(desc);
        // use: 0 MatrixAKHR, 1 MatrixBKHR, 2 MatrixAccumulatorKHR
        let want = [(a, (16, 16, 16, 0)), (b, (16, 16, 16, 1)), (c, (32, 16, 16, 2)), (r, (32, 16, 16, 2))];
        for (k, (got, w)) in want.iter().enumerate() {
            if *got != Some(*w) {
                bad.push(format!("MulAdd word {}: operand {k} type {got:?}, expected {w:?}", ins.word));
            }
        }
    }
    Ok((n, bad))
}

// ------------------------------------------------------------------ driver

pub struct IsaReport {
    pub isa: String,
    pub lines: Vec<String>,
    pub fails: BTreeMap<char, Vec<String>>,
}

fn load_pairs(dir: &std::path::Path) -> R<HashMap<String, HashMap<usize, String>>> {
    let mut m: HashMap<String, HashMap<usize, String>> = HashMap::new();
    for f in ["barrier-pairs.txt", "barrier-pairs-kmatch.txt"] {
        let t = std::fs::read_to_string(dir.join(f)).map_err(|e| format!("{f}: {e}"))?;
        for l in t.lines().filter(|l| !l.starts_with('#')) {
            let v: Vec<&str> = l.split_whitespace().collect();
            m.entry(v[0].to_string()).or_default().insert(v[1].parse().map_err(|_| "barrier-pairs line")?, v[2].to_string());
        }
    }
    Ok(m)
}

fn load_facts(dir: &std::path::Path) -> R<HashMap<String, BTreeSet<String>>> {
    let mut m: HashMap<String, BTreeSet<String>> = HashMap::new();
    for f in ["isa-facts.txt", "isa-facts-kmatch.txt"] {
        let t = std::fs::read_to_string(dir.join(f)).map_err(|e| format!("{f}: {e}"))?;
        for l in t.lines().filter(|l| !l.starts_with('#')) {
            let (isa, rest) = l.split_once(' ').ok_or("facts line")?;
            m.entry(isa.to_string()).or_default().insert(rest.to_string());
        }
    }
    Ok(m)
}

pub struct Inputs {
    pub pairs: HashMap<String, HashMap<usize, String>>,
    pub facts: HashMap<String, BTreeSet<String>>,
    pub mods: HashMap<String, tv::spirv::Module>,
}

impl Inputs {
    pub fn load() -> R<Inputs> {
        let dir = results_dir().join("tv-compare");
        let mut mods = HashMap::new();
        for (n, f, sha) in tv::check::VARIANTS {
            mods.insert(n.to_string(), tv::check::load_module(f, sha)?.0);
        }
        Ok(Inputs { pairs: load_pairs(&dir)?, facts: load_facts(&dir)?, mods })
    }
}

/// All static checks of one ISA (text `p`), `c` = a case that compiled to it.
pub fn check_isa(inp: &Inputs, isa: &str, c: &CaseIsa, p: &Prog) -> R<IsaReport> {
    check_isa_pairs(inp, isa, c, p, &inp.pairs.get(isa).cloned().unwrap_or_default())
}

/// `check_isa` with the barrier pairing (s_barrier line -> SPIR-V barrier) given: a mutant that
/// inserts lines moves the later s_barrier lines.
pub fn check_isa_pairs(inp: &Inputs, isa: &str, c: &CaseIsa, p: &Prog, pairs: &HashMap<usize, String>) -> R<IsaReport> {
    let mut rep = IsaReport { isa: isa.to_string(), lines: Vec::new(), fails: BTreeMap::new() };
    macro_rules! fail {
        ($k:expr, $m:expr) => {
            rep.fails.entry($k).or_default().push($m)
        };
    }
    let succ = cfg(p)?;
    let is_pack = c.spv.starts_with("pack_");
    // every instruction, on any path, must be one the checks model
    for ins in &p.insts {
        for op in ops_of(ins) {
            if let Some(m) = unmodelled(op) {
                fail!('u', format!("line {}: {m}", ins.line));
            }
        }
    }
    for (l, m) in illegal(p, &succ, c.wave) {
        fail!('u', format!("line {l}: {m}"));
    }
    // (b) and the waits of (a)
    let w = check_waits(p, &succ)?;
    for (l, r, ld) in &w.read {
        fail!('b', format!("line {l}: reads {r} pending from the load at line {ld}"));
    }
    for (l, r, ld) in &w.overwrite {
        fail!('b', format!("line {l}: overwrites {r} pending from the load at line {ld}"));
    }
    for (l, ld) in &w.bar_lds {
        fail!('a', format!("s_barrier line {l}: LDS operation of line {ld} may be outstanding"));
    }
    for (l, ld) in &w.lds_from_global {
        fail!('a', format!("ds_store line {l}: stores data of the global load of line {ld} before it is waited for"));
    }
    let nbar = p.insts.iter().filter(|i| i.x.mn == "s_barrier").count();
    let nwmma = p.insts.iter().filter(|i| i.x.mn.starts_with("v_wmma")).count();
    let nlds = p.insts.iter().filter(|i| i.x.mn.starts_with("ds_")).count();
    rep.lines.push(format!("{} instructions, {nbar} s_barrier, {nwmma} WMMA, {nlds} LDS ops", p.insts.len()));
    rep.lines.push(format!(
        "(b) counter analysis over all paths: {} (instruction, outstanding-queue) states, at most {} operations outstanding; {} reads or overwrites of a register of an outstanding load",
        w.states,
        w.max_outstanding,
        w.read.len() + w.overwrite.len()
    ));
    if is_pack {
        if nbar + nwmma + nlds > 0 {
            fail!('a', "pack ISA with barriers, WMMA or LDS".into());
        }
        // every path ends: without a barrier, a path is endless only if it stays in a cycle, and
        // every reachable cycle has a backward edge (paths.rs `loop_edges`)
        let lp = crate::paths::loop_edges(p, &succ);
        for (i, t) in &lp {
            fail!('a', format!("line {}: branch back to line {} closes a loop (termination not proven)", p.insts[*i].line, p.insts[*t].line));
        }
        if lp.is_empty() {
            rep.lines.push("(a) no s_barrier, no loop: every path ends at s_endpgm".into());
        }
        // v0 = x | y << 10, x < 8, y < 8
        let _ = values(p, &succ, Iv(0, 7 + 7 * 1024), &[])?;
        return Ok(rep);
    }
    let facts = inp.facts.get(isa).ok_or("no SPIR-V facts for this ISA (not reached by the item-3 runs)")?;
    let fact = |k: &str| -> Vec<Vec<String>> { facts.iter().filter(|l| l.split(' ').next() == Some(k)).map(|l| l.split(' ').skip(1).map(|x| x.to_string()).collect()).collect() };
    let variant = if c.spv.contains("f32au_") { "vAmdU" } else { "vAmd" };
    let m = &inp.mods[variant];
    // one analysis per wave: v0 = its local ids, tg_size (the last SGPR argument) its constant
    // (setup.rs: first_wave << 31 | wave << 20 | waves); the other arguments are unknown
    let waves = c.wg[0] / 32;
    let wave_in = |wv: u32| (Iv(wv as u64 * 32, wv as u64 * 32 + 31), vec![(c.sgprs as usize - 1, (if wv == 0 { 1u32 << 31 } else { 0 }) | wv << 20 | waves)]);
    // (d) LDS bounds (flow-insensitive interval analysis, every path)
    let mut maxb = 0u64;
    let mut dfails: BTreeSet<String> = BTreeSet::new();
    for wv in 0..waves {
        let (v0, sc) = wave_in(wv);
        let a = values(p, &succ, v0, &sc)?;
        for (i, x) in a.iter().enumerate() {
            for (lo, hi) in &x.lds {
                maxb = maxb.max(*hi);
                if *hi > c.shared as u64 || *hi > 0xffff_ffff {
                    dfails.insert(format!("line {} ({}): LDS bytes [{lo}, {hi}) not proven inside [0, {})", p.insts[i].line, p.insts[i].x.mn, c.shared));
                }
            }
        }
    }
    for f in dfails {
        fail!('d', f);
    }
    rep.lines.push(format!("(d) {nlds} LDS accesses, highest byte bound {maxb} <= shared size {}", c.shared));
    // (c) types
    let (nmuladd, tbad) = muladd_types(m)?;
    for t in tbad {
        fail!('c', t);
    }
    for ins in &p.insts {
        if ins.x.mn.starts_with("v_wmma") && ins.x.mn != "v_wmma_f32_16x16x16_f16" {
            fail!('c', format!("line {}: {} (SPIR-V MulAdds are f16 x f16 + f32)", ins.line, ins.x.mn));
        }
    }
    // (a) barrier words of the specialized SPIR-V, with their work-group conditions
    let spec: tv::interp::Spec = c.spec.iter().enumerate().map(|(i, v)| (i as u32, *v)).collect();
    let sp = crate::paths::spv_paths(m, &spec, 1 << 16, 20_000_000)?;
    let maxlen = sp.dnf.keys().map(|w| w.len()).max().unwrap_or(0) as u32 + 1;
    rep.lines.push(format!("(a) SPIR-V under spec {:?}: barrier words {} ({} blocks explored)", c.spec, crate::paths::show_words(&sp.dnf), sp.blocks));
    for e in crate::paths::overlaps(&sp.dnf) {
        fail!('a', format!("SPIR-V: {e}"));
    }
    if sp.dropped > 0 {
        fail!('a', format!("SPIR-V: {} literals dropped (more than {} per path condition)", sp.dropped, crate::paths::MAXLIT));
    }
    // (c) the SPIR-V accumulators per subgroup (tv's log)
    let num = |x: &str| -> R<i64> { x.parse().map_err(|_| format!("facts: number {x:?}")) };
    let one_fact = |k: &str| -> R<Vec<String>> {
        let v = fact(k);
        match v.len() {
            1 => Ok(v.into_iter().next().unwrap()),
            n => Err(format!("{n} `{k}` facts for this ISA (one expected: the runs must agree)")),
        }
    };
    let l = one_fact("lay")?;
    let lay = crate::compare::Layout { base: num(&l[0])?, stride: num(&l[1])? };
    let push: Vec<u32> = one_fact("push")?.iter().map(|x| num(x).map(|v| v as u32)).collect::<R<_>>()?;
    if push.len() + 10 != c.sgprs as usize {
        return Err(format!("push fact {push:?} for {} SGPR arguments", c.sgprs));
    }
    let accword: Option<Vec<String>> = match fact("accword").as_slice() {
        [] => None,
        [w] if w[0] == "()" => Some(vec![]),
        [w] => Some(w[0].split(',').map(|x| x.to_string()).collect()),
        ws => return Err(format!("runs with accumulators took different barrier words: {ws:?}")),
    };
    let abi = crate::paths::Abi::conv(push);
    let mut accs: BTreeMap<u32, BTreeMap<u32, crate::paths::SpvAcc>> = BTreeMap::new();
    let mut steps: BTreeMap<(u32, u32), BTreeMap<u32, BTreeSet<crate::paths::Step>>> = BTreeMap::new();
    for v in fact("mul") {
        // sg acc step | A: iv at stride lo hi | B: iv at stride lo hi
        let n: Vec<i64> = v.iter().map(|x| num(x)).collect::<R<_>>()?;
        if n.len() != 13 {
            return Err(format!("mul fact {v:?}"));
        }
        let t = crate::paths::Step { aiv: n[3] as u32, aat: n[4], ast: n[5], biv: n[8] as u32, bat: n[9], bst: n[10] };
        steps.entry((n[0] as u32, n[1] as u32)).or_default().entry(n[2] as u32).or_default().insert(t);
    }
    for ((sg, k), st) in &steps {
        let n = st.len() as u32;
        if st.keys().copied().ne(1..=n) || st.values().any(|x| x.len() != 1) {
            fail!('c', format!("SPIR-V runs disagree on the MulAdds of accumulator {k} of subgroup {sg}: {st:?}"));
            continue;
        }
        accs.entry(*sg).or_default().entry(*k).or_default().steps = st.values().map(|x| x.iter().next().unwrap().clone()).collect();
    }
    let mut stf: BTreeMap<(u32, u32), BTreeSet<(i64, i64)>> = BTreeMap::new();
    for v in fact("accst") {
        stf.entry((num(&v[0])? as u32, num(&v[1])? as u32)).or_default().insert((num(&v[2])?, num(&v[3])?));
    }
    for ((sg, k), h) in stf {
        if h.len() != 1 {
            fail!('c', format!("SPIR-V runs disagree on the store of accumulator {k} of subgroup {sg}: {h:?}"));
            continue;
        }
        let (at, st) = h.into_iter().next().unwrap();
        let a = accs.entry(sg).or_default().entry(k).or_default();
        a.at = at;
        a.st = st;
    }
    // (a), (c) path exploration of every wave
    let line_of = |i: u32| p.insts.get(i as usize).map(|x| x.line).unwrap_or(0);
    let mut ctxt = Vec::new();
    let mut nblocks = 0;
    let mut nends = 0;
    // per wave: (dwords any store may write, dwords of accumulator data, unbounded intervals)
    #[allow(clippy::type_complexity)]
    let mut wstores: Vec<(BTreeMap<u32, BTreeSet<u32>>, BTreeMap<u32, BTreeSet<u32>>, BTreeSet<u32>)> = Vec::new();
    for wv in 0..waves {
        let (v0, sc) = wave_in(wv);
        let x = crate::paths::isa_paths(p, pairs, v0, &sc, &abi, maxlen, 20_000_000)?;
        wstores.push((x.st_dw.clone(), x.acc_dw.clone(), x.st_any.clone()));
        nblocks += x.blocks;
        for e in &x.errs {
            fail!('a', format!("wave {wv}: {e}"));
        }
        for e in &x.derrs {
            fail!('d', format!("wave {wv}: {e}"));
        }
        for e in &x.cerrs {
            fail!('c', format!("wave {wv}: {e}"));
        }
        if x.conjs.dropped > 0 {
            fail!('a', format!("wave {wv}: {} literals dropped (more than {} per path condition)", x.conjs.dropped, crate::paths::MAXLIT));
        }
        let dnf = x.dnf();
        for e in crate::paths::overlaps(&dnf) {
            fail!('a', format!("wave {wv}: {e}"));
        }
        if dnf != sp.dnf {
            fail!('a', format!("wave {wv}: ISA barrier words {} differ from the SPIR-V's {}", crate::paths::show_words(&dnf), crate::paths::show_words(&sp.dnf)));
        }
        // (c) per path end (word, log)
        let empty = BTreeMap::new();
        let wacc = accs.get(&wv).unwrap_or(&empty);
        let ends: BTreeSet<(u32, u32)> = x.ends.iter().map(|e| (e.0, e.2)).collect();
        nends += ends.len();
        let mut cf: BTreeSet<String> = BTreeSet::new();
        let mut sums: BTreeSet<String> = BTreeSet::new();
        for (w, log) in &ends {
            let word = x.words.word(*w);
            let obs = x.logs.list(*log);
            let sw = crate::paths::show_word(&word);
            match sp.coop.get(&word).map(|s| s.iter().map(|c| c.ran).collect::<BTreeSet<_>>().into_iter().collect::<Vec<bool>>()).as_deref() {
                None => {} // not a SPIR-V word: (a) fails
                Some([false]) => {
                    if let Some(o) = obs.first() {
                        let line = match o {
                            crate::paths::Obs::W { line, .. } | crate::paths::Obs::S { line, .. } => *line,
                        };
                        cf.insert(format!("word {sw}: the ISA runs a WMMA or stores an accumulator (line {line}), the SPIR-V runs no cooperative-matrix operation on this word"));
                    }
                }
                Some([true]) if accword.as_ref() == Some(&word) => {
                    // the one interval all coopMatStores of the word's SPIR-V paths are in
                    let ivs: BTreeSet<Option<(u32, u32)>> = sp.coop[&word].iter().map(|c| c.st).collect();
                    match ivs.iter().copied().collect::<Vec<_>>().as_slice() {
                        [Some((a, b))] if a == b => {
                            let (f, s) = crate::paths::identity(&x.tags, &obs, wacc, lay, *a, &line_of);
                            cf.extend(f.into_iter().map(|e| format!("word {sw}: {e}")));
                            sums.insert(s);
                        }
                        _ => {
                            cf.insert(format!("word {sw}: the SPIR-V's coopMatStores are not all in one barrier interval: {ivs:?}"));
                        }
                    }
                }
                Some([true]) => {
                    cf.insert(format!("word {sw}: the SPIR-V runs cooperative-matrix operations, but no item-3 run took this word (no accumulator facts)"));
                }
                Some(_) => {
                    cf.insert(format!("word {sw}: some SPIR-V paths run cooperative-matrix operations, some do not"));
                }
            }
        }
        for e in cf {
            fail!('c', format!("wave {wv}: {e}"));
        }
        ctxt.push(format!("wave {wv}: {} path ends ({} distinct logs), {}", ends.len(), ends.iter().map(|e| e.1).collect::<BTreeSet<_>>().len(), sums.into_iter().collect::<Vec<_>>().join(" / ")));
    }
    // (c) across waves: no other wave stores to a dword holding a wave's accumulator data in
    // the interval of that store or any later one (on any path)
    let mut xw: BTreeSet<String> = BTreeSet::new();
    for (w, (_, acc_dw, _)) in wstores.iter().enumerate() {
        for (iv, e) in acc_dw {
            for (w2, (st_dw, _, st_any)) in wstores.iter().enumerate() {
                if w2 == w {
                    continue;
                }
                if let Some(iv2) = st_any.iter().find(|i| *i >= iv) {
                    xw.insert(format!("wave {w2} has an LDS store with unbounded addresses in barrier interval {iv2}, after wave {w}'s accumulator stores (interval {iv})"));
                }
                for (iv2, d) in st_dw.range(iv..) {
                    if let Some(b) = d.intersection(e).next() {
                        xw.insert(format!("wave {w2} may store to LDS byte {} in barrier interval {iv2}, which holds accumulator data wave {w} stored in interval {iv}", b * 4));
                    }
                }
            }
        }
    }
    for e in xw {
        fail!('c', e);
    }
    let image: BTreeSet<String> = pairs.values().cloned().collect();
    rep.lines.push(format!("(a) {nbar} s_barrier paired with SPIR-V {image:?}; every wave's barrier words and their work-group conditions equal the SPIR-V's ({nblocks} blocks explored over {waves} waves, {nends} path ends); no LDS operation outstanding at any s_barrier"));
    rep.lines.push(format!("(c) {nwmma} WMMA v_wmma_f32_16x16x16_f16 (SPIR-V: {nmuladd} OpCooperativeMatrixMulAddKHR, f16 A/B, f32 C); per path end, every accumulator chain matched to one SPIR-V accumulator slot by slot and lane by lane (A/B elements, versions, final stores): {}", ctxt.join("; ")));
    Ok(rep)
}

pub fn statics(args: &[String]) -> R<()> {
    let cat = Catalog::load(&results_dir())?;
    let inp = Inputs::load()?;
    let only: Option<&String> = args.first();
    let mut out = String::new();
    let _ = writeln!(out, "# item 9 / 5: static checks of every distinct ISA (isa/src/statics.rs), all CFG paths");
    let mut nfail = 0;
    let mut table = Vec::new();
    for (isa, cases) in cat.isas() {
        if only.is_some_and(|o| o != &isa) {
            continue;
        }
        let c = cat.case(&cases[0])?;
        let p = cat.prog(&isa)?;
        let r = check_isa(&inp, &isa, c, &p).unwrap_or_else(|e| IsaReport { isa: isa.clone(), lines: vec![], fails: [('!', vec![e])].into_iter().collect() });
        let _ = writeln!(out, "\nISA {isa} (cases {})", cases.join(" "));
        for l in &r.lines {
            let _ = writeln!(out, "  {l}");
        }
        let st = |k: char| match r.fails.get(&k) {
            None => "ok".to_string(),
            Some(v) => format!("FAIL {}", v.len()),
        };
        let applies = |k: char| !(c.spv.starts_with("pack_") && matches!(k, 'c' | 'd'));
        let cols: Vec<String> = ['a', 'b', 'c', 'd'].iter().map(|k| if applies(*k) { st(*k) } else { "n/a".into() }).collect();
        table.push(format!("{isa} | {} | {}{}", cases[0], cols.join(" | "), if r.fails.contains_key(&'!') { " | ERROR" } else if r.fails.contains_key(&'u') { " | UNMODELLED" } else { "" }));
        for (k, v) in &r.fails {
            nfail += 1;
            for m in v.iter().take(10) {
                let _ = writeln!(out, "  FAIL ({k}) {m}");
            }
        }
    }
    let _ = writeln!(out, "\n# table: ISA | first case | (a) barriers | (b) counters | (c) WMMA | (d) LDS bounds");
    for t in &table {
        let _ = writeln!(out, "{t}");
    }
    let _ = writeln!(out, "# {} ISAs, failing checks: {nfail}", table.len());
    print!("{out}");
    if only.is_none() {
        std::fs::write(results_dir().join("static-checks.txt"), &out).map_err(|e| e.to_string())?;
    }
    if nfail > 0 {
        return Err(format!("{nfail} failing checks"));
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::machine::{Env, Group, Setup};
    use std::rc::Rc;

    struct NoEnv;
    impl Env for NoEnv {
        fn texel(&mut self, _: u32, _: &[i64]) -> R<([u16; 4], Option<[Rc<str>; 4]>)> {
            Err("no images".into())
        }
        fn store_texel(&mut self, _: u32, _: &[i64], _: [u16; 4]) -> R<()> {
            Err("no images".into())
        }
        fn buf_read16(&mut self, _: u32, _: u64) -> R<(u16, Option<Rc<str>>)> {
            Err("no buffers".into())
        }
        fn buf_write16(&mut self, _: u32, _: u64, _: u16) -> R<()> {
            Err("no buffers".into())
        }
        fn ubo(&self, _: u32) -> R<[u32; 4]> {
            Err("no buffers".into())
        }
        fn label_of(&self, _: u16) -> Rc<str> {
            "".into()
        }
        fn labelled(&self) -> bool {
            false
        }
    }

    /// Close-out, second review: v_dual_cndmask_b32 reads VCC_LO, which its text does not show,
    /// in either half; the other halves do not.
    #[test]
    fn dual_cndmask_reads_vcc() {
        let reads = |v: &str| {
            let p = parse(&format!("s_buffer_load_b64 vcc, s[28:31], 0\n{v}\ns_waitcnt lgkmcnt(0)\ns_endpgm")).unwrap();
            check_waits(&p, &cfg(&p).unwrap()).unwrap().read.into_iter().collect::<Vec<_>>()
        };
        let pending = vec![(2, "s106".to_string(), 1)];
        assert_eq!(reads("v_dual_cndmask_b32 v0, v1, v2 :: v_dual_mov_b32 v3, 0"), pending);
        assert_eq!(reads("v_dual_mov_b32 v3, 0 :: v_dual_cndmask_b32 v0, v1, v2"), pending);
        assert_eq!(reads("v_cndmask_b32_e32 v0, v1, v2, vcc_lo"), pending);
        assert_eq!(reads("v_dual_mov_b32 v3, 0 :: v_dual_mov_b32 v0, v1"), vec![]);
    }

    /// Close-out: forms that are undefined or that the interpreter rejects fail on every path.
    #[test]
    fn undefined_and_unmodelled_forms() {
        let bad_in = |wave: usize, t: &str| {
            let p = parse(t).unwrap();
            let n = p.insts.iter().filter(|i| unmodelled(&i.x).is_some()).count();
            n + illegal(&p, &cfg(&p).unwrap(), wave).len()
        };
        let bad = |t: &str| bad_in(32, t);
        assert_eq!(bad("s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)\ns_endpgm"), 0);
        assert_eq!(bad("s_sendmsg sendmsg(MSG_DEALLOC_VGPRS)\nv_mov_b32_e32 v0, v1\ns_endpgm"), 1);
        assert_eq!(bad("s_sendmsg sendmsg(MSG_INTERRUPT)\ns_endpgm"), 1);
        assert_eq!(bad("s_waitcnt_depctr 0xfff\ns_waitcnt_depctr 0xfffd\ns_endpgm"), 0);
        assert_eq!(bad("s_waitcnt_depctr 0xffe3\ns_endpgm"), 1);
        // WMMA D over A, over B, over a part of C; D = C and D apart are fine
        let w = |d: &str, c: &str| bad(&format!("v_wmma_f32_16x16x16_f16 {d}, v[8:15], v[24:31], {c}\ns_endpgm"));
        assert_eq!((w("v[88:95]", "0"), w("v[88:95]", "v[88:95]"), w("v[88:95]", "v[40:47]")), (0, 0, 0));
        assert_eq!((w("v[8:15]", "0"), w("v[1:8]", "0"), w("v[31:38]", "0"), w("v[88:95]", "v[89:96]")), (1, 1, 1, 1));
        // VOPD halves writing one VGPR
        assert_eq!(bad("v_dual_mov_b32 v1, v2 :: v_dual_mov_b32 v2, v1\ns_endpgm"), 0);
        assert_eq!(bad("v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v1, v1\ns_endpgm"), 1);
        // a VOPD in a wave64
        assert_eq!(bad_in(64, "v_dual_mov_b32 v1, v2 :: v_dual_mov_b32 v2, v1\ns_endpgm"), 1);
        // scalar loads: aligned SGPRs or VCC only
        let l = |d: &str| bad(&format!("s_buffer_load_b64 {d}, s[28:31], 0\ns_endpgm"));
        assert_eq!((l("s[8:9]"), l("s[104:105]"), l("vcc")), (0, 0, 0));
        assert_eq!((l("exec"), l("exec_lo"), l("m0"), l("null"), l("s[9:10]")), (1, 1, 1, 1, 1));
        assert_eq!((bad("s_load_b256 s[36:43], s[2:3], 0\ns_endpgm"), bad("s_load_b256 s[34:41], s[2:3], 0\ns_endpgm")), (0, 1));
        // modifiers nobody reads, in either half of a VOPD too, and missing ones
        let u = |t: &str| ops_of(&parse(t).unwrap().insts[0]).into_iter().filter(|o| unmodelled(o).is_some()).count();
        for t in [
            "s_buffer_load_b64 s[8:9], s[28:31], s8 offset:0x8",
            "s_load_b256 s[24:31], s[2:3], s24 offset:0x20",
            "image_load v[4:5], v[11:13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D d16",
            "image_store v[8:11], v[1:3], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D",
            "image_store v[8:9], v[1:3], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16",
            "buffer_load_b64 v[20:21], v34, s[24:27], 0 offset:8",
            "buffer_load_b64 v[20:21], v34, s[24:27], 0 offen idxen",
            "ds_load_b64 v[20:21], v34 offset0:1",
            "ds_store_2addr_stride64_b32 v61, v88, v89 offset:4",
            "v_mov_b32_e32 v1, v2 offset:4",
            "s_mov_b32 s1, s2 offset:4",
            "v_pack_b32_f16 v1, v2, v3 neg_lo:[1,0]",
            "v_fma_mix_f32 v1, v2, v3, v4 neg_hi:[1,0,0]",
            "v_wmma_f32_16x16x16_f16 v[88:95], v[8:15], v[24:31], 0 op_sel_hi:[0,1,1]",
            // list elements: the destination bit of a pack, a constant source of a packed operation,
            // elements beyond the sources, values other than 0 and 1
            "v_pack_b32_f16 v8, v2.l, v6.h op_sel:[0,1,1]",
            "v_pack_b32_f16 v8, v2.l, v6.h op_sel:[0]",
            "v_pk_max_f16 v10, v10, 0 op_sel:[0,1] op_sel_hi:[1,0]",
            "v_pk_max_f16 v10, v10, 0",
            "v_pk_max_f16 v10, v10, 0 op_sel_hi:[1]",
            "v_pk_max_f16 v10, v10, 0 op_sel:[0,0,1] op_sel_hi:[1,0,1]",
            "v_pk_max_f16 v10, v10, 0 op_sel_hi:[1,0] neg_lo:[0,0,1] neg_hi:[0,0,1]",
            "v_pk_mul_f16 v1, v2, v3 op_sel_hi:[1,2]",
            "v_fma_mix_f32 v1, s2, v3, neg(0) op_sel_hi:[0,1]",
            "v_dual_mov_b32 v1, 0 clamp :: v_dual_mov_b32 v2, 0",
            "v_dual_mov_b32 v1, 0 :: v_dual_mov_b32 v2, 0 clamp",
        ] {
            assert_eq!(u(t), 1, "{t}");
        }
        for t in [
            "s_buffer_load_b64 s[8:9], s[28:31], s8",
            "image_load v[4:5], v[11:13], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm d16",
            "image_store v[8:11], v[1:3], s[32:39] dmask:0xf dim:SQ_RSRC_IMG_3D unorm",
            "buffer_load_b64 v[20:21], v34, s[24:27], 0 offen offset:8",
            "ds_store_2addr_stride64_b32 v61, v88, v89 offset1:2",
            // the packed forms the shipped ISAs have (closeout/modifiers.txt)
            "v_pack_b32_f16 v8, v2.l, v6.h op_sel:[0,1,0]",
            "v_pack_b32_f16 v8, v2.l, v6.l",
            "v_pk_max_f16 v10, v10, 0 op_sel_hi:[1,0]",
            "v_pk_max_f16 v10, v10, v11 op_sel_hi:[1,0]",
            "v_pk_min_f16 v10, v10, v11 op_sel_hi:[1,0]",
            "v_pk_mul_f16 v10, v10, v11",
            "v_pk_mul_f16 v10, v10, v11 op_sel_hi:[1,0]",
            "v_pk_fma_f16 v1, v2, v3, v4 op_sel_hi:[0,1,1]",
            "v_pk_fma_f16 v1, v2, v3, v4 op_sel_hi:[0,1,1] neg_lo:[1,0,0] neg_hi:[1,0,0]",
            "v_fma_mix_f32 v1, s2, v3, neg(0) op_sel_hi:[0,1,0]",
            "v_fma_mix_f32 v1, s2, v3, neg(0) op_sel:[0,1,0] op_sel_hi:[0,1,0]",
        ] {
            assert_eq!(u(t), 0, "{t}");
        }
        // modifiers on operations that have none
        assert_eq!(bad("v_cmp_gt_f32_e64 vcc_lo, s4, |v4|\ns_endpgm"), 0);
        assert_eq!(bad("s_mov_b32 s20, |exec_lo|\nv_mov_b16_e32 v1.l, -v2.l\nv_add_nc_u32_e64 v1, -v2, v3\ns_endpgm"), 3);
        assert_eq!(bad("v_mov_b16_e32 v1.l, v2.l op_sel:[1,0]\ns_endpgm"), 1);
    }

    /// Close-out: the value analysis against the interpreter. Random straight-line programs of
    /// the EXEC, scalar and integer VALU instructions, with null, M0, VCC and EXEC among the
    /// operands: after each, every fact the analysis holds (register values, the EXEC mask, full
    /// EXEC, saved and copied EXEC, SCC) must hold of the interpreter's wave.
    #[test]
    fn value_analysis_contains_the_interpreter() {
        let mut x = 0x9E37_79B9_7F4A_7C15u64;
        let mut rnd = move |n: usize| -> usize {
            x ^= x << 13;
            x ^= x >> 7;
            x ^= x << 17;
            (x >> 20) as usize % n
        };
        const SD: [&str; 10] = ["s20", "s21", "s22", "s23", "exec_lo", "exec_lo", "exec_hi", "null", "vcc_lo", "m0"];
        const SD2: [&str; 5] = ["s[20:21]", "s[22:23]", "exec", "exec", "vcc"];
        const IMM: [&str; 9] = ["0", "-1", "1", "31", "32", "0x200", "0xffff", "-16", "0x55555555"];
        const V: [&str; 5] = ["v0", "v1", "v2", "v3", "v4"];
        const S32: [&str; 14] = ["s_and_b32", "s_or_b32", "s_xor_b32", "s_nor_b32", "s_and_not1_b32", "s_and_not1_b32", "s_add_u32", "s_sub_i32", "s_mul_i32", "s_lshl_b32", "s_lshr_b32", "s_ashr_i32", "s_bfm_b32", "s_bfe_u32"];
        const S64: [&str; 5] = ["s_and_b64", "s_or_b64", "s_nor_b64", "s_and_not1_b64", "s_and_not1_b64"];
        const V2: [&str; 11] = ["v_add_nc_u32_e32", "v_sub_nc_u32_e32", "v_subrev_nc_u32_e32", "v_and_b32_e32", "v_xor_b32_e32", "v_lshlrev_b32_e32", "v_lshrrev_b32_e32", "v_max_i32_e32", "v_min_u32_e32", "v_mul_u32_u24_e32", "v_mul_lo_u32"];
        const V3: [&str; 8] = ["v_add3_u32", "v_and_or_b32", "v_lshl_add_u32", "v_add_lshl_u32", "v_lshl_or_b32", "v_bfe_u32", "v_mad_u32_u24", "v_mad_i32_i24"];
        let (mut run, mut full, mut partial, mut known) = (0, 0, 0, 0);
        for _ in 0..200_000 {
            let mut t = String::new();
            for _ in 0..1 + rnd(12) {
                let s = |r: &mut dyn FnMut(usize) -> usize| if r(3) == 0 { IMM[r(9)] } else { SD[r(10)] };
                let s2 = |r: &mut dyn FnMut(usize) -> usize| if r(4) == 0 { ["0", "-1", "1"][r(3)] } else { SD2[r(5)] };
                let l = match rnd(16) {
                    0..=3 => format!("s_mov_b32 {}, {}", SD[rnd(10)], s(&mut rnd)),
                    4 => format!("s_mov_b64 {}, {}", SD2[rnd(5)], s2(&mut rnd)),
                    5 => format!("{} {}, {}, {}", S32[rnd(14)], SD[rnd(10)], s(&mut rnd), s(&mut rnd)),
                    6 => format!("{} {}, {}, {}", S64[rnd(5)], SD2[rnd(5)], s2(&mut rnd), s2(&mut rnd)),
                    7 => format!("s_and_saveexec_b32 {}, {}", SD[rnd(10)], s(&mut rnd)),
                    8 => format!("v_cmpx_le_u32_e32 {}, {}", IMM[rnd(9)], V[rnd(5)]),
                    // ACO's bounds mask, with any registers
                    9 => {
                        let (a, b) = (SD[rnd(4)], SD[rnd(4)]);
                        format!("s_mov_b32 {a}, exec_lo\nv_cmpx_le_u32_e32 {}, {}\ns_and_not1_b32 {b}, {a}, exec_lo\ns_mov_b32 exec_lo, {}", IMM[rnd(9)], V[rnd(5)], if rnd(4) == 0 { a } else { b })
                    }
                    10 => format!("v_readfirstlane_b32 {}, {}", SD[rnd(4)], V[rnd(5)]),
                    11 => format!("v_mov_b32_e32 {}, {}", V[rnd(5)], if rnd(2) == 0 { V[rnd(5)] } else { s(&mut rnd) }),
                    12 => format!("{} {}, {}, {}", V2[rnd(11)], V[rnd(5)], if rnd(2) == 0 { V[rnd(5)] } else { s(&mut rnd) }, V[rnd(5)]),
                    13 => format!("{} {}, {}, {}, {}", V3[rnd(8)], V[rnd(5)], V[rnd(5)], if rnd(2) == 0 { V[rnd(5)] } else { IMM[rnd(4)] }, V[rnd(5)]),
                    14 => format!("v_add_nc_u32_e64 {}, {}, {} clamp", V[rnd(5)], V[rnd(5)], IMM[rnd(9)]),
                    _ => match rnd(5) {
                        0 => format!("s_movk_i32 {}, 0x8001", SD[rnd(10)]),
                        1 => format!("s_addk_i32 {}, {}", SD[rnd(4)], ["-3", "7"][rnd(2)]),
                        2 => format!("s_bitset0_b32 {}, {}", SD[rnd(10)], rnd(32)),
                        3 => format!("v_cmp_gt_u32_e64 {}, {}, {}", SD[rnd(10)], V[rnd(5)], V[rnd(5)]),
                        _ => format!("v_mbcnt_lo_u32_b32 {}, {}, {}", V[rnd(5)], ["-1", "0x55555555"][rnd(2)], ["0", "s20"][rnd(2)]),
                    },
                };
                t += &l;
                t.push('\n');
            }
            let p = parse(&format!("{t}s_endpgm")).unwrap();
            assert!(p.insts.iter().all(|i| ops_of(i).iter().all(|o| unmodelled(o).is_none())), "{t}");
            // the interpreter; s20, s21 are known to the analysis, s22, s23 are not
            let k = [rnd(4) as u32, if rnd(2) == 0 { u32::MAX } else { 0x4000 }];
            let u = [rnd(1 << 30) as u32 * 4, rnd(600) as u32];
            let wv = rnd(2) as u32;
            let st = Setup {
                lanes: 32,
                waves: 1,
                sgprs: vec![vec![(20, k[0]), (21, k[1]), (22, u[0]), (23, u[1])]],
                v0: vec![(0..32).map(|l| 32 * wv + l).collect()],
                exec: vec![0xffff_ffff],
                lds_size: 0,
                bindings: vec![],
                set_addr: 0,
                set_bytes: 0,
            };
            let mut env = NoEnv;
            let mut g = Group::new(&p, &st, &mut env, false);
            // initialised, unknown to the analysis
            for r in 1..5 {
                for l in 0..32 {
                    g.waves[0].v[r * 64 + l] = if r % 2 == 0 { rnd(1200) as u32 } else { (rnd(1 << 30) as u32) << 2 };
                }
            }
            if g.run().is_err() {
                continue; // an operand form the interpreter rejects
            }
            run += 1;
            let mut a = init_state(Iv(32 * wv as u64, 32 * wv as u64 + 31), &[(20, k[0]), (21, k[1])]);
            let mut scc = None;
            for (i, ins) in p.insts[..p.insts.len() - 1].iter().enumerate() {
                if let Some(x) = crate::paths::scc_after(&ins.x, &a) {
                    scc = x;
                }
                let mut w = Vec::new();
                step_value(&mut a, &ins.x, i, &mut AtInst::default(), None, &mut w);
                let ef = a.exec_full;
                apply_writes(&mut a, w, &ins.x.mn);
                note_exec_copy(&mut a, ins, ef);
            }
            let w = &g.waves[0];
            let e = w.exec() as u32;
            let has = |v: &Val, l: usize, y: u32| match v {
                Val::S(s) => s.contains(&y),
                Val::I(i) => i.0 <= y as u64 && y as u64 <= i.1,
                Val::L(s) => s[l] == y,
            };
            assert!(exec_mask(&a).is_none_or(|m| m == e) && (!a.exec_full || e == u32::MAX), "EXEC {e:#x}, analysis {:?} full {}\n{t}", exec_mask(&a), a.exec_full);
            assert!(scc.is_none_or(|s| s == w.scc), "SCC {} analysis {scc:?}\n{t}", w.scc);
            for n in 0..128 {
                // s2, s3 (the descriptor set address) are not set in this run
                assert!(n == 2 || has(&a.s[n], 0, w.s[n]), "s{n} = {:#x}, analysis {:?}\n{t}", w.s[n], a.s[n]);
                assert!(a.saved_full >> n & 1 == 0 || w.s[n] == u32::MAX, "s{n} = {:#x} is not a full EXEC\n{t}", w.s[n]);
                assert!(a.exec_copy >> n & 1 == 0 || w.s[n] == e, "s{n} = {:#x} is not EXEC {e:#x}\n{t}", w.s[n]);
            }
            for n in 0..5 {
                for l in 0..32 {
                    let y = w.v[n * 64 + l];
                    assert!(has(&a.vall[n], l, y), "v{n} lane {l} = {y:#x}, analysis {:?}\n{t}", a.vall[n]);
                    assert!(e >> l & 1 == 0 || has(&a.va[n], l, y), "v{n} active lane {l} = {y:#x}, analysis {:?}\n{t}", a.va[n]);
                }
            }
            full += a.exec_full as usize;
            known += exec_mask(&a).is_some() as usize;
            partial += (e != u32::MAX && e != 0) as usize;
        }
        eprintln!("{run} programs compared: EXEC proven full {full}, mask known {known}, EXEC partial {partial}");
        assert!(run > 50_000 && full > 5_000 && known > full + 5_000 && partial > 5_000);
    }
}
