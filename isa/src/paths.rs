//! Item 9 / 5 (a) and (c), path-sensitive (review rounds 1 and 2).
//!
//! Both sides are explored path by path under the specialization the ISA was compiled for.
//! Scalar values that the specialization constants (SPIR-V) or the immediates and the wave's
//! known inputs (ISA: tg_size, v0 lanes, the descriptor set address) determine are tracked
//! exactly (statics.rs values on the ISA side, tv's constant folding on the SPIR-V side).
//! Work-group-uniform values that are not constants are tracked as polynomials over Z/2^32 in
//! the symbols `wg0..2`, `nwg0..2` (WorkgroupId, NumWorkgroups), `pc<d>` (push-constant dword
//! d) and `ubo<b>.<d>` (dword d of the uniform buffer at binding b):
//!   ISA: the conv ABI (setup.rs; Mesa 26.1.1 radv_shader_args.c) puts the inlined push dwords
//!     in s3.. (which dwords: tv's log, `push` fact), then NumWorkgroups x, y, z, then
//!     WorkgroupId x, y, z. s_mov / s_add / s_sub / s_mul_i32 / s_lshl (constant count) /
//!     s_addk / s_mulk / s_lshl<n>_add transfer polynomials; s_load from the descriptor set
//!     address s[2:3] records which set dwords an SGPR holds, and s_buffer_load from the four
//!     dwords of a uniform-buffer descriptor (setup.rs binding offsets) gives `ubo` symbols.
//!   SPIR-V: OpLoad through OpAccessChain of the WorkgroupId / NumWorkgroups built-ins, the
//!     push-constant block and Uniform blocks (byte offsets from Offset / ArrayStride
//!     decorations), then OpIAdd / OpISub / OpIMul / OpShiftLeftLogical (constant) /
//!     OpSNegate / OpBitcast / OpCopyObject / OpCompositeExtract on 32-bit integers.
//! A comparison of two such values (s_cmp / s_cmpk; OpIEqual .. OpSLessThanEqual) is a literal
//! (a <u b, a <s b or d == 0, with a polarity; `compare` gives one canonical form for the
//! equivalent comparisons). A branch on a literal that the path's condition (a conjunction of
//! literals) decides takes one successor; otherwise both, each with the literal (or its
//! negation) added. A branch on anything else takes both successors with the same condition.
//! States are keyed by (program point, barrier word so far, path condition, and on the ISA
//! side the path's observation log and its count of barrier-free loop iterations) and joined
//! only when all agree, so a loop whose trip count the specialization fixes (the K loop) is
//! unrolled exactly. On the ISA side EXEC is an exact lane mask when known (statics.rs
//! `exec_mask`), and s_cbranch_execz / execnz on a known mask take one successor.
//! Termination (review round 3): an infinite ISA path either passes s_barrier without end (its
//! word outgrows every SPIR-V word, a failure) or stays in a cycle without an s_barrier; every
//! such cycle has a backward edge i -> t (t <= i, t reaching i without an s_barrier,
//! `loop_edges`). The count of those edges a path takes is part of its key, so no such loop is
//! closed by joining (a path is never dropped because revisiting a state adds nothing), and a
//! path that takes more than MAXITER of them fails (a). Every kept path therefore reaches
//! s_endpgm or a failure.
//!
//! (a) Per side and barrier word (the s_barrier / OpControlBarrier sequence from entry to
//!     s_endpgm / OpReturn; ISA barriers named by the SPIR-V barrier they executed as in the
//!     item-3 runs), the disjunction of the conditions of the paths that end with that word,
//!     simplified (merging C && l with C && !l, dropping implied disjuncts). Required:
//!     - the conditions of different words are disjoint on each side (each pair contains a
//!       literal and its negation): which word a work group takes is decided by tracked
//!       literals only, not by an untracked branch;
//!     - every wave of the ISA has the same words with the same conditions (syntactically,
//!       after simplification) as the SPIR-V.
//!     So for every value of the symbols, the ISA executes the barrier word the SPIR-V does
//!     (the early return `(wg1 + wg2 * nwg1) * 32 >=u ubo7.0 * ubo7.1` included). A word
//!     longer than every SPIR-V word stops the exploration (a failure). A path condition
//!     holds at most MAXLIT literals (a further literal is dropped: the condition gets weaker,
//!     which can only make the check fail).
//! (c) Each VGPR half carries a tag (statics.rs): the 16-bit half an LDS load of barrier
//!     interval `iv` read, with the byte address it read in each lane, or VGPR `part` of
//!     version `ver` of an accumulator chain (started by the WMMA with C = 0; each WMMA with C
//!     = parts 0..7 of version v of one chain writes version v + 1), moved by v_mov_b32 (half
//!     by half), v_mov_b16, v_pack_b32_f16, anything else `Other`. Each path logs, in order,
//!     every WMMA (the tag of each of the 16 A and 16 B operand slots, slot 2j + h = VGPR j
//!     bits 16h..16h+15, and the (chain, version) D gets) and every LDS store of accumulator
//!     data (per stored dword: tag and per-lane byte address). Per end of a path, against the
//!     SPIR-V accumulators of the subgroup (tv's log: `mul` / `accst` facts):
//!     - the WMMAs of a chain appear in version order 1, 2, .. (a restarted chain or a WMMA
//!       reading a stale version fails);
//!     - each chain matches exactly one unused SPIR-V accumulator with the same number of
//!       MulAdds: for MulAdd t and every lane l (EXEC all ones at every WMMA) and slot k, A slot
//!       k holds the LDS half of interval iv(A_t) at the byte of A_t's element (row l % 16,
//!       column k) and B slot k the byte of B_t's element (row k, column l % 16) (RDNA3 WMMA
//!       layout, ISA guide 7.9; tv's element addresses, compare.rs);
//!     - every stored accumulator dword is part p of the chain's final version, stored in lane
//!       l at the byte of the coopMatStore element (row 2p + l / 16, column l % 16), each part
//!       of each chain exactly once on the path (EXEC all ones at the store);
//!     - each of those stores is in the barrier interval of the SPIR-V's coopMatStores on the
//!       same word (`Coop::st`, from the SPIR-V exploration): a part stored after the barrier
//!       that publishes it is not seen by the readers (review round 4);
//!     - survival: from the path's first store of accumulator data on, every LDS store is
//!       logged (tags, per-lane addresses, the exact EXEC mask if known, the byte range when the
//!       address is not known lane by lane); replayed in order, every (part, lane) of every
//!       matched chain is still at its coopMatStore byte at the end of the path (an unknown lane
//!       or address may overwrite; a dword at an overlapping, unaligned byte overwrites part).
//!       Every LDS-writing DS form is logged: a form statics.rs does not model is a store with
//!       no address and an unbounded range.
//!     Across waves (statics.rs): per barrier interval, the dwords each wave may store (all
//!     paths, `st_dw`) must miss the dwords of the other waves' accumulator data (`acc_dw`) in
//!     that interval and every later one.
//!     Paths whose word runs no cooperative-matrix operation on the SPIR-V side must run no
//!     WMMA and store no accumulator.

use std::collections::{BTreeMap, BTreeSet, HashMap};

use crate::asm::*;
use crate::compare::{acc_byte, Layout};
use crate::machine::{Reg, R};
use crate::statics::{apply_writes, cfg, defs_uses, exact, exec_mask, init_state, note_exec_copy, ops_of, src_val, step_value, AtInst, Iv, Tag, TagTab, VSt, NOADDR};

// ------------------------------------------------------------------ barrier words

/// Barrier words as a trie; id 0 is the empty word.
pub struct Words {
    nodes: Vec<(u32, u32, u32)>, // (parent, letter, length)
    ids: HashMap<(u32, u32), u32>,
    letters: Vec<String>,
    lid: HashMap<String, u32>,
}

impl Default for Words {
    fn default() -> Self {
        Words { nodes: vec![(u32::MAX, u32::MAX, 0)], ids: HashMap::new(), letters: Vec::new(), lid: HashMap::new() }
    }
}

impl Words {
    pub fn push(&mut self, w: u32, l: &str) -> u32 {
        let li = match self.lid.get(l) {
            Some(x) => *x,
            None => {
                self.letters.push(l.to_string());
                self.lid.insert(l.to_string(), self.letters.len() as u32 - 1);
                self.letters.len() as u32 - 1
            }
        };
        if let Some(x) = self.ids.get(&(w, li)) {
            return *x;
        }
        let len = self.nodes[w as usize].2 + 1;
        self.nodes.push((w, li, len));
        let id = self.nodes.len() as u32 - 1;
        self.ids.insert((w, li), id);
        id
    }
    pub fn len(&self, w: u32) -> u32 {
        self.nodes[w as usize].2
    }
    pub fn word(&self, mut w: u32) -> Vec<String> {
        let mut out = Vec::new();
        while w != 0 {
            let (p, l, _) = self.nodes[w as usize];
            out.push(self.letters[l as usize].clone());
            w = p;
        }
        out.reverse();
        out
    }
}

/// A word with runs compressed: `s1 s2^17 s3 s4`; the empty word is `()`.
pub fn show_word(w: &[String]) -> String {
    if w.is_empty() {
        return "()".into();
    }
    let mut out = Vec::new();
    let mut i = 0;
    while i < w.len() {
        let mut j = i;
        while j + 1 < w.len() && w[j + 1] == w[i] {
            j += 1;
        }
        out.push(if j > i { format!("{}^{}", w[i], j - i + 1) } else { w[i].clone() });
        i = j + 1;
    }
    out.join(" ")
}

// ------------------------------------------------------------------ symbolic scalars

/// Literals per path condition.
pub const MAXLIT: usize = 8;

/// A polynomial over Z/2^32: monomial (sorted symbol names, with repetition) -> coefficient.
#[derive(Clone, Debug, Default, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Poly(BTreeMap<Vec<String>, u32>);

impl Poly {
    pub fn k(c: u32) -> Poly {
        let mut m = BTreeMap::new();
        if c != 0 {
            m.insert(vec![], c);
        }
        Poly(m)
    }
    pub fn sym(s: String) -> Poly {
        Poly([(vec![s], 1)].into_iter().collect())
    }
    pub fn konst(&self) -> Option<u32> {
        match self.0.len() {
            0 => Some(0),
            1 => self.0.get(&vec![]).copied(),
            _ => None,
        }
    }
    pub fn add(&self, o: &Poly) -> Poly {
        let mut m = self.0.clone();
        for (k, c) in &o.0 {
            let e = m.entry(k.clone()).or_insert(0);
            *e = e.wrapping_add(*c);
            if *e == 0 {
                m.remove(k);
            }
        }
        Poly(m)
    }
    pub fn scale(&self, c: u32) -> Poly {
        Poly(self.0.iter().map(|(k, x)| (k.clone(), x.wrapping_mul(c))).filter(|x| x.1 != 0).collect())
    }
    pub fn sub(&self, o: &Poly) -> Poly {
        self.add(&o.scale(u32::MAX))
    }
    pub fn mul(&self, o: &Poly) -> Poly {
        let mut r = Poly::default();
        for (ka, ca) in &self.0 {
            for (kb, cb) in &o.0 {
                let mut k = ka.clone();
                k.extend(kb.iter().cloned());
                k.sort();
                let c = ca.wrapping_mul(*cb);
                if c != 0 {
                    r = r.add(&Poly([(k, c)].into_iter().collect()));
                }
            }
        }
        r
    }
    pub fn show(&self) -> String {
        if self.0.is_empty() {
            return "0".into();
        }
        self.0
            .iter()
            .map(|(m, c)| {
                let (neg, c) = if *c > 1 << 31 { (true, c.wrapping_neg()) } else { (false, *c) };
                let t = if m.is_empty() {
                    c.to_string()
                } else if c == 1 {
                    m.join("*")
                } else {
                    format!("{c}*{}", m.join("*"))
                };
                if neg { format!("-{t}") } else { t }
            })
            .collect::<Vec<_>>()
            .join(" + ")
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Atom {
    Ult(Poly, Poly),
    Slt(Poly, Poly),
    Eq0(Poly),
}

/// An atom and its polarity.
pub type Lit = (Atom, bool);
pub type Conj = BTreeSet<Lit>;

/// `a rel b` on 32-bit values (rel: eq ne lt le gt ge): its value if constant, else a literal
/// in canonical form (lt: a < b; ge: !(a < b); gt: b < a; le: !(b < a); eq / ne: (a - b) == 0,
/// the difference negated if its first coefficient exceeds 2^31).
pub fn compare(rel: &str, signed: bool, a: &Poly, b: &Poly) -> Option<Result<bool, Lit>> {
    let d = a.sub(b);
    if let (Some(x), Some(y)) = (a.konst(), b.konst()) {
        let (x, y) = if signed { (x as i32 as i64, y as i32 as i64) } else { (x as i64, y as i64) };
        return Some(Ok(match rel {
            "eq" => x == y,
            "ne" => x != y,
            "lt" => x < y,
            "le" => x <= y,
            "gt" => x > y,
            "ge" => x >= y,
            _ => return None,
        }));
    }
    let mk = |p: &Poly, q: &Poly| if signed { Atom::Slt(p.clone(), q.clone()) } else { Atom::Ult(p.clone(), q.clone()) };
    Some(Err(match rel {
        "eq" | "ne" => {
            if let Some(c) = d.konst() {
                return Some(Ok((c == 0) == (rel == "eq")));
            }
            let d = if d.0.values().next().is_some_and(|c| *c > 1 << 31) { d.scale(u32::MAX) } else { d };
            (Atom::Eq0(d), rel == "eq")
        }
        "lt" => (mk(a, b), true),
        "ge" => (mk(a, b), false),
        "gt" => (mk(b, a), true),
        "le" => (mk(b, a), false),
        _ => return None,
    }))
}

pub fn show_lit((a, p): &Lit) -> String {
    match a {
        Atom::Ult(x, y) => format!("{} {} {}", x.show(), if *p { "<u" } else { ">=u" }, y.show()),
        Atom::Slt(x, y) => format!("{} {} {}", x.show(), if *p { "<s" } else { ">=s" }, y.show()),
        Atom::Eq0(d) => format!("{} {} 0", d.show(), if *p { "==" } else { "!=" }),
    }
}

pub fn show_conj(c: &Conj) -> String {
    if c.is_empty() {
        return "true".into();
    }
    c.iter().map(show_lit).collect::<Vec<_>>().join(" && ")
}

pub fn show_dnf(d: &BTreeSet<Conj>) -> String {
    if d.len() == 1 {
        return show_conj(d.iter().next().unwrap());
    }
    d.iter().map(|c| format!("({})", show_conj(c))).collect::<Vec<_>>().join(" || ")
}

/// Words with their conditions: `W1 [if C1] | W2 [if C2]` (no `if` for `true`).
pub fn show_words(d: &BTreeMap<Vec<String>, BTreeSet<Conj>>) -> String {
    d.iter()
        .map(|(w, c)| {
            let tru = c.len() == 1 && c.iter().next().unwrap().is_empty();
            if tru { show_word(w) } else { format!("{} [if {}]", show_word(w), show_dnf(c)) }
        })
        .collect::<Vec<_>>()
        .join(" | ")
}

/// Path conditions, interned; id 0 is `true`.
pub struct Conjs {
    pub v: Vec<Conj>,
    ids: HashMap<Conj, u32>,
    /// literals not added because a condition already had MAXLIT
    pub dropped: usize,
}

impl Default for Conjs {
    fn default() -> Self {
        let mut c = Conjs { v: Vec::new(), ids: HashMap::new(), dropped: 0 };
        c.id(Conj::new());
        c
    }
}

impl Conjs {
    fn id(&mut self, c: Conj) -> u32 {
        if let Some(i) = self.ids.get(&c) {
            return *i;
        }
        self.v.push(c.clone());
        self.ids.insert(c, self.v.len() as u32 - 1);
        self.v.len() as u32 - 1
    }
    fn holds(&self, c: u32, a: &Atom) -> Option<bool> {
        self.v[c as usize].iter().find(|l| &l.0 == a).map(|l| l.1)
    }
    fn and(&mut self, c: u32, l: Lit) -> u32 {
        if self.v[c as usize].len() >= MAXLIT {
            self.dropped += 1;
            return c;
        }
        let mut n = self.v[c as usize].clone();
        n.insert(l);
        self.id(n)
    }
    /// The conditions of the two successors of a branch taken iff `l` holds (None: infeasible).
    fn split(&mut self, c: u32, l: &Lit) -> (Option<u32>, Option<u32>) {
        match self.holds(c, &l.0) {
            Some(v) if v == l.1 => (Some(c), None),
            Some(_) => (None, Some(c)),
            None => (Some(self.and(c, l.clone())), Some(self.and(c, (l.0.clone(), !l.1)))),
        }
    }
}

/// Simplify a disjunction of conjunctions: C && l, C && !l -> C; drop a conjunction that
/// contains another one.
pub fn simplify(mut s: BTreeSet<Conj>) -> BTreeSet<Conj> {
    loop {
        let v: Vec<Conj> = s.iter().cloned().collect();
        let keep: BTreeSet<Conj> = v.iter().filter(|c| !v.iter().any(|d| d != *c && d.is_subset(c))).cloned().collect();
        let mut changed = keep.len() != s.len();
        s = keep;
        let v: Vec<Conj> = s.iter().cloned().collect();
        'o: for i in 0..v.len() {
            for j in i + 1..v.len() {
                if v[i].len() != v[j].len() {
                    continue;
                }
                let d1: Vec<&Lit> = v[i].difference(&v[j]).collect();
                let d2: Vec<&Lit> = v[j].difference(&v[i]).collect();
                if d1.len() == 1 && d2.len() == 1 && d1[0].0 == d2[0].0 {
                    let mut c = v[i].clone();
                    c.remove(d1[0]);
                    if s.insert(c) {
                        changed = true;
                        break 'o;
                    }
                }
            }
        }
        if !changed {
            return s;
        }
    }
}

/// Pairs of words whose conditions are not disjoint (a conjunction of each without a
/// complementary pair of literals).
pub fn overlaps(d: &BTreeMap<Vec<String>, BTreeSet<Conj>>) -> Vec<String> {
    let mut out = Vec::new();
    let ws: Vec<(&Vec<String>, &BTreeSet<Conj>)> = d.iter().collect();
    for i in 0..ws.len() {
        for j in i + 1..ws.len() {
            for a in ws[i].1 {
                for b in ws[j].1 {
                    if !a.iter().any(|(x, p)| b.contains(&(x.clone(), !p))) {
                        out.push(format!(
                            "barrier words {} and {} are not separated by a tracked condition: paths under {} and under {}",
                            show_word(ws[i].0),
                            show_word(ws[j].0),
                            show_conj(a),
                            show_conj(b)
                        ));
                    }
                }
            }
        }
    }
    out
}

// ------------------------------------------------------------------ observation logs

/// What a path observed, in order.
#[derive(Clone, Debug, PartialEq, Eq, Hash)]
pub enum Obs {
    /// a WMMA: tag per A and B slot (MIXED: several origins), the (chain, version) D holds
    W { line: usize, a: Vec<u32>, b: Vec<u32>, d: Result<(u32, u32), String> },
    /// an LDS store, logged from the path's first store of accumulator data on: per dword (tag
    /// or MIXED, address id or NOADDR), barrier interval, the exact EXEC mask if known, the
    /// byte ranges it may touch (when a dword's address is not known lane by lane), and
    /// whether it stores accumulator data
    S { line: usize, iv: u32, items: Vec<(u32, u32)>, mask: Option<u32>, hull: Vec<(u64, u64)>, acc: bool },
}

pub const MIXED: u32 = u32::MAX;

/// Logs as hash-consed lists; id 0 is the empty log.
pub struct Logs {
    nodes: Vec<(u32, u32)>, // (parent, observation)
    ids: HashMap<(u32, u32), u32>,
    pub obs: Vec<Obs>,
    oids: HashMap<Obs, u32>,
}

impl Default for Logs {
    fn default() -> Self {
        Logs { nodes: vec![(u32::MAX, u32::MAX)], ids: HashMap::new(), obs: Vec::new(), oids: HashMap::new() }
    }
}

impl Logs {
    fn push(&mut self, log: u32, o: Obs) -> u32 {
        let oi = match self.oids.get(&o) {
            Some(x) => *x,
            None => {
                self.obs.push(o.clone());
                self.oids.insert(o, self.obs.len() as u32 - 1);
                self.obs.len() as u32 - 1
            }
        };
        if let Some(x) = self.ids.get(&(log, oi)) {
            return *x;
        }
        self.nodes.push((log, oi));
        let id = self.nodes.len() as u32 - 1;
        self.ids.insert((log, oi), id);
        id
    }
    pub fn list(&self, mut log: u32) -> Vec<&Obs> {
        let mut out = Vec::new();
        while log != 0 {
            let (p, o) = self.nodes[log as usize];
            out.push(&self.obs[o as usize]);
            log = p;
        }
        out.reverse();
        out
    }
}

// ------------------------------------------------------------------ ISA

/// SCC: a constant, a literal (SCC = the literal holds), or untracked.
#[derive(Clone, PartialEq, Debug)]
enum Scc {
    K(bool),
    A(Lit),
    U,
}

#[derive(Clone, PartialEq)]
struct XSt {
    v: VSt,
    /// SGPR -> polynomial
    y: Vec<Option<Poly>>,
    /// SGPR -> descriptor-set dword it holds
    desc: BTreeMap<u16, u32>,
    scc: Scc,
    /// the path has stored accumulator data (every later LDS store is logged)
    acc_seen: bool,
}

impl XSt {
    fn join(&self, o: &XSt) -> XSt {
        XSt {
            v: self.v.join(&o.v),
            y: self.y.iter().zip(&o.y).map(|(a, b)| if a == b { a.clone() } else { None }).collect(),
            desc: self.desc.iter().filter(|(k, v)| o.desc.get(k) == Some(v)).map(|(k, v)| (*k, *v)).collect(),
            scc: if self.scc == o.scc { self.scc.clone() } else { Scc::U },
            acc_seen: self.acc_seen || o.acc_seen,
        }
    }
}

/// The wave's scalar ABI (conv shaders, setup.rs): `push[i]` = the push-constant dword in
/// SGPR 3 + i; `ubo`: descriptor-set dword of a uniform-buffer descriptor -> binding.
pub struct Abi {
    pub push: Vec<u32>,
    pub ubo: HashMap<u32, u32>,
}

impl Abi {
    pub fn conv(push: Vec<u32>) -> Abi {
        let ubo = crate::setup::conv_bindings(&Default::default())
            .into_iter()
            .filter(|b| b.kind == crate::machine::ResKind::Ubo)
            .map(|b| (b.offset / 4, b.binding))
            .collect();
        Abi { push, ubo }
    }
    fn init(&self) -> Vec<Option<Poly>> {
        let mut y = vec![None; 128];
        let n = self.push.len();
        for (i, d) in self.push.iter().enumerate() {
            y[3 + i] = Some(Poly::sym(format!("pc{d}")));
        }
        for k in 0..3 {
            y[3 + n + k] = Some(Poly::sym(format!("nwg{k}")));
            y[6 + n + k] = Some(Poly::sym(format!("wg{k}")));
        }
        y
    }
}

fn poly(x: &XSt, s: &Src) -> Option<Poly> {
    if s.abs || s.neg {
        return None;
    }
    match &s.o {
        Opnd::Imm(v) => Some(Poly::k(*v as u32)),
        Opnd::S(NULL, 1) => Some(Poly::k(0)),
        Opnd::S(n, 1) if *n < 128 => x.y[*n as usize].clone().or_else(|| x.v.s[*n as usize].single().map(Poly::k)),
        _ => None,
    }
}

/// The symbolic effect of scalar instruction `op` on state `x` (before it): SGPR results,
/// descriptor-set dwords loaded, and the comparison it makes (SCC).
#[allow(clippy::type_complexity)]
fn sym_step(x: &XSt, op: &Op, abi: &Abi) -> (Vec<(u16, Poly)>, Vec<(u16, u32)>, Option<Result<bool, Lit>>) {
    let mn = op.mn.as_str();
    let p = |k: usize| op.ops.get(k).and_then(|s| poly(x, s));
    let imm16 = |k: usize, signed: bool| match op.ops.get(k).map(|s| &s.o) {
        Some(Opnd::Imm(v)) => Some(Poly::k(if signed { *v as u16 as i16 as i32 as u32 } else { *v as u16 as u32 })),
        _ => None,
    };
    let dst = match op.ops.first().map(|s| &s.o) {
        Some(Opnd::S(n, c)) if *n < 128 => Some((*n, *c)),
        _ => None,
    };
    let mut out = Vec::new();
    let mut desc = Vec::new();
    let mut cmp = None;
    let one = |v: Option<Poly>, out: &mut Vec<(u16, Poly)>| {
        if let (Some((d, 1)), Some(v)) = (dst, v) {
            out.push((d, v));
        }
    };
    match mn {
        "s_mov_b32" => one(p(1), &mut out),
        "s_movk_i32" => one(imm16(1, true), &mut out),
        "s_add_u32" | "s_add_i32" => one(p(1).zip(p(2)).map(|(a, b)| a.add(&b)), &mut out),
        "s_sub_u32" | "s_sub_i32" => one(p(1).zip(p(2)).map(|(a, b)| a.sub(&b)), &mut out),
        "s_mul_i32" => one(p(1).zip(p(2)).map(|(a, b)| a.mul(&b)), &mut out),
        "s_lshl_b32" => one(p(1).zip(p(2).and_then(|k| k.konst())).map(|(a, k)| a.scale(1u32 << (k & 31))), &mut out),
        "s_lshl1_add_u32" | "s_lshl2_add_u32" | "s_lshl3_add_u32" | "s_lshl4_add_u32" => {
            let n = mn.as_bytes()[6] - b'0';
            one(p(1).zip(p(2)).map(|(a, b)| a.scale(1 << n).add(&b)), &mut out)
        }
        "s_addk_i32" => one(p(0).zip(imm16(1, true)).map(|(a, b)| a.add(&b)), &mut out),
        "s_mulk_i32" => one(p(0).zip(imm16(1, true)).map(|(a, b)| a.mul(&b)), &mut out),
        _ if mn.starts_with("s_load_b") => {
            // from the descriptor set (s[2:3] = SET_ADDR, setup.rs)
            let set = matches!(op.ops.get(1).map(|s| &s.o), Some(Opnd::S(2, 2)))
                && x.v.s[2].single() == Some(crate::setup::SET_LO)
                && x.v.s[3].single() == Some((crate::setup::SET_ADDR >> 32) as u32);
            if let (true, Some((n, c)), Some(Opnd::Imm(off))) = (set, dst, op.ops.get(2).map(|s| &s.o)) {
                if *off >= 0 && off % 4 == 0 {
                    for j in 0..c {
                        desc.push((n + j, (*off / 4) as u32 + j as u32));
                    }
                }
            }
        }
        _ if mn.starts_with("s_buffer_load_b") => {
            let res = match op.ops.get(1).map(|s| &s.o) {
                Some(Opnd::S(q, 4)) => x.desc.get(q).copied().filter(|d0| (0..4u16).all(|j| x.desc.get(&(q + j)) == Some(&(d0 + j as u32)))),
                _ => None,
            };
            let off = match op.ops.get(2).map(|s| &s.o) {
                Some(Opnd::Imm(v)) if *v >= 0 => Some(*v as u32),
                Some(Opnd::S(NULL, 1)) => Some(0),
                Some(Opnd::S(k, 1)) if *k < 128 => x.v.s[*k as usize].single(),
                _ => None,
            };
            if let (Some(b), Some(off), Some((n, c))) = (res.and_then(|d0| abi.ubo.get(&d0)), off, dst) {
                if off % 4 == 0 {
                    for j in 0..c {
                        out.push((n + j, Poly::sym(format!("ubo{b}.{}", off / 4 + j as u32))));
                    }
                }
            }
        }
        _ if mn.starts_with("s_cmp_") || mn.starts_with("s_cmpk_") => {
            let k = mn.starts_with("s_cmpk_");
            let rest = mn.trim_start_matches("s_cmpk_").trim_start_matches("s_cmp_");
            if let Some((rel, ty)) = rest.split_once('_') {
                let rel = if rel == "lg" { "ne" } else { rel };
                let signed = ty == "i32";
                let b = if k { imm16(1, signed) } else { p(1) };
                if matches!(ty, "u32" | "i32") {
                    if let (Some(a), Some(b)) = (p(0), b) {
                        cmp = compare(rel, signed, &a, &b);
                    }
                }
            }
        }
        _ => {}
    }
    (out, desc, cmp)
}

/// SCC after `op` (None: `op` does not write SCC; Some(None): written, value unknown). Follows
/// exec.rs, which follows the guide's pseudo-code.
pub(crate) fn scc_after(op: &Op, st: &VSt) -> Option<Option<bool>> {
    let mn = op.mn.as_str();
    if !mn.starts_with("s_") {
        return None;
    }
    let k = |i: usize| op.ops.get(i).and_then(|s| src_val(st, s).single());
    let simm = |i: usize| match op.ops.get(i).map(|s| &s.o) {
        Some(Opnd::Imm(v)) => Some(*v as u16),
        _ => None,
    };
    match mn {
        "s_mov_b32" | "s_mov_b64" | "s_movk_i32" | "s_mulk_i32" | "s_mul_i32" | "s_mul_hi_u32" | "s_bfm_b32" | "s_bfm_b64" | "s_cselect_b32"
        | "s_brev_b32" | "s_bitset0_b32" | "s_waitcnt" | "s_waitcnt_depctr" | "s_delay_alu" | "s_clause" | "s_nop" | "s_sendmsg" | "s_barrier"
        | "s_endpgm" | "s_branch" => None,
        _ if mn.starts_with("s_load") || mn.starts_with("s_buffer_load") || mn.starts_with("s_cbranch") => None,
        "s_addk_i32" => Some((|| {
            let d = k(0)?;
            let c = simm(1)? as i16 as i32;
            let r = (d as i32).wrapping_add(c);
            Some(((d >> 31) == ((c as u32) >> 31)) && ((d >> 31) != ((r as u32) >> 31)))
        })()),
        "s_cmpk_ge_u32" => Some((|| Some(k(0)? >= simm(1)? as u32))()),
        "s_cmp_eq_i32" => Some((|| Some(k(0)? == k(1)?))()),
        "s_cmp_ge_u32" => Some((|| Some(k(0)? >= k(1)?))()),
        "s_cmp_lt_u32" => Some((|| Some(k(0)? < k(1)?))()),
        "s_add_u32" => Some((|| Some(k(1)? as u64 + k(2)? as u64 >= 1 << 32))()),
        "s_sub_i32" => Some((|| {
            let (a, b) = (k(1)?, k(2)?);
            let r = (a as i32).wrapping_sub(b as i32) as u32;
            Some((a >> 31 != b >> 31) && (a >> 31 != r >> 31))
        })()),
        "s_and_b32" | "s_or_b32" | "s_xor_b32" | "s_nor_b32" | "s_and_not1_b32" | "s_lshl_b32" | "s_lshr_b32" | "s_ashr_i32" | "s_bfe_u32" => {
            Some((|| Some(exact(mn, &[k(1)?, k(2)?])? != 0))())
        }
        "s_abs_i32" => Some((|| Some(k(1)? != 0))()),
        // 64-bit logic, s_and_saveexec and anything else: written, not tracked
        _ => Some(None),
    }
}

/// The exploration of one wave of an ISA.
pub struct IsaPaths {
    /// (word, path condition, log) at each s_endpgm reached
    pub ends: BTreeSet<(u32, u32, u32)>,
    pub words: Words,
    pub conjs: Conjs,
    pub logs: Logs,
    pub tags: TagTab,
    pub blocks: usize,
    /// control and barrier errors ((a))
    pub errs: BTreeSet<String>,
    /// WMMA / accumulator-store errors ((c))
    pub cerrs: BTreeSet<String>,
    /// LDS accesses not proven aligned ((d))
    pub derrs: BTreeSet<String>,
    /// over all paths, per barrier interval: the LDS dwords (byte address / 4) any store of the
    /// wave may write, those its stores of accumulator data write, and the intervals with a
    /// store whose addresses are not bounded (more than 64 KiB)
    pub st_dw: BTreeMap<u32, BTreeSet<u32>>,
    pub acc_dw: BTreeMap<u32, BTreeSet<u32>>,
    pub st_any: BTreeSet<u32>,
}

impl IsaPaths {
    /// word -> simplified disjunction of the conditions of the paths ending with it
    pub fn dnf(&self) -> BTreeMap<Vec<String>, BTreeSet<Conj>> {
        let mut d: BTreeMap<Vec<String>, BTreeSet<Conj>> = BTreeMap::new();
        for (w, c, _) in &self.ends {
            d.entry(self.words.word(*w)).or_default().insert(self.conjs.v[*c as usize].clone());
        }
        d.into_iter().map(|(w, c)| (w, simplify(c))).collect()
    }
}

type XKey = (usize, u32, u32, u32, u32); // (instruction, word, condition, log, loop iterations)

/// Most iterations of barrier-free loops one ISA path may take (a path that takes more fails
/// (a): its termination is not proven). The drain loops of the shipped ISAs take 8.
pub const MAXITER: u32 = 4096;

/// The backward edges (i -> t, t <= i) that lie on a cycle without an s_barrier: t reaches i
/// through instructions that are not s_barrier. Every barrier-free cycle has one.
/// Edges from instructions no path from the entry reaches are left out.
pub(crate) fn loop_edges(p: &Prog, succ: &[Vec<usize>]) -> BTreeSet<(usize, usize)> {
    let mut reach = vec![false; succ.len()];
    let mut stack = vec![0];
    while let Some(x) = stack.pop() {
        if !std::mem::replace(&mut reach[x], true) {
            stack.extend(&succ[x]);
        }
    }
    let bar = |i: usize| p.insts[i].x.mn == "s_barrier";
    let mut out = BTreeSet::new();
    for (i, ss) in succ.iter().enumerate() {
        for &t in ss {
            if !reach[i] || t > i || bar(i) || bar(t) {
                continue;
            }
            let mut seen = vec![false; succ.len()];
            let mut stack = vec![t];
            seen[t] = true;
            while let Some(x) = stack.pop() {
                if x == i {
                    out.insert((i, t));
                    break;
                }
                for &y in &succ[x] {
                    if !seen[y] && !bar(y) {
                        seen[y] = true;
                        stack.push(y);
                    }
                }
            }
        }
    }
    out
}

/// Explore one wave of an ISA. `pairs`: s_barrier line -> SPIR-V barrier name.
#[allow(clippy::too_many_arguments)]
pub fn isa_paths(p: &Prog, pairs: &HashMap<usize, String>, v0: Iv, sconst: &[(usize, u32)], abi: &Abi, max_len: u32, max_blocks: usize) -> R<IsaPaths> {
    let succ = cfg(p)?;
    let n = p.insts.len();
    let mut preds = vec![0u32; n + 1];
    let mut start = vec![false; n + 1];
    for (i, s) in succ.iter().enumerate() {
        for x in s {
            preds[*x] += 1;
            if s.len() != 1 || *x != i + 1 {
                start[*x] = true;
            }
        }
    }
    for i in 0..n {
        if preds[i] >= 2 {
            start[i] = true;
        }
    }
    let mut out = IsaPaths { ends: BTreeSet::new(), words: Words::default(), conjs: Conjs::default(), logs: Logs::default(), tags: TagTab::new(), blocks: 0, errs: BTreeSet::new(), cerrs: BTreeSet::new(), derrs: BTreeSet::new(), st_dw: BTreeMap::new(), acc_dw: BTreeMap::new(), st_any: BTreeSet::new() };
    let mut cur: HashMap<XKey, XSt> = HashMap::new();
    let mut next: HashMap<XKey, XSt> = HashMap::new();
    let mut visits: HashMap<XKey, u32> = HashMap::new();
    let mut st0 = XSt { v: init_state(v0, sconst), y: abi.init(), desc: BTreeMap::new(), scc: Scc::U, acc_seen: false };
    for k in 0..128 {
        if let Some(c) = st0.v.s[k].single() {
            st0.y[k] = Some(Poly::k(c));
        }
    }
    cur.insert((0, 0, 0, 0, 0), st0);
    let mut queue: Vec<XKey> = vec![(0, 0, 0, 0, 0)];
    let lp = loop_edges(p, &succ);
    fn join(map: &mut HashMap<XKey, XSt>, queue: Option<(&mut Vec<XKey>, &mut HashMap<XKey, u32>)>, key: XKey, st: XSt) {
        match map.get(&key) {
            None => {
                map.insert(key, st);
                if let Some((q, _)) = queue {
                    q.push(key);
                }
            }
            Some(old) => {
                let j = old.join(&st);
                if j == *old {
                    return;
                }
                let j = match queue {
                    Some((q, visits)) => {
                        q.push(key);
                        let c = visits.entry(key).or_default();
                        *c += 1;
                        if *c > 4 { XSt { v: old.v.widen(&j.v), ..j } } else { j }
                    }
                    None => j,
                };
                map.insert(key, j);
            }
        }
    }
    loop {
        while let Some(key) = queue.pop() {
            out.blocks += 1;
            if out.blocks > max_blocks {
                return Err(format!("path exploration: more than {max_blocks} blocks"));
            }
            let mut st = cur[&key].clone();
            let (mut i, w, c, mut log, it) = key;
            // the iteration count after the edge i -> t (None: more than MAXITER)
            let step_it = |i: usize, t: usize, errs: &mut BTreeSet<String>| -> Option<u32> {
                if !lp.contains(&(i, t)) {
                    return Some(it);
                }
                if it >= MAXITER {
                    errs.insert(format!("line {}: more than {MAXITER} iterations of barrier-free loops on some path (termination not proven)", p.insts[i].line));
                    return None;
                }
                Some(it + 1)
            };
            loop {
                let ins = &p.insts[i];
                let mn = ins.x.mn.as_str();
                if mn == "s_endpgm" {
                    out.ends.insert((w, c, log));
                    break;
                }
                if mn == "s_barrier" {
                    match pairs.get(&ins.line) {
                        None => {
                            out.errs.insert(format!("line {}: s_barrier never executed in the item-3 runs (no SPIR-V barrier paired)", ins.line));
                        }
                        Some(name) => {
                            let w2 = out.words.push(w, name);
                            if out.words.len(w2) > max_len {
                                out.errs.insert(format!("line {}: barrier word longer than {max_len} (every SPIR-V word is shorter)", ins.line));
                            } else {
                                join(&mut next, None, (i + 1, w2, c, log, it), st);
                            }
                        }
                    }
                    break;
                }
                if mn == "s_branch" {
                    if let Some(it2) = step_it(i, succ[i][0], &mut out.errs) {
                        join(&mut cur, Some((&mut queue, &mut visits)), (succ[i][0], w, c, log, it2), st);
                    }
                    break;
                }
                if mn.starts_with("s_cbranch") {
                    let (t, f) = (succ[i][0], succ[i][1]);
                    // (condition of the taken successor, of the fall-through)
                    let (ct, cf) = match mn {
                        "s_cbranch_scc0" | "s_cbranch_scc1" => {
                            let one = mn == "s_cbranch_scc1";
                            match &st.scc {
                                Scc::K(b) => if *b == one { (Some(c), None) } else { (None, Some(c)) },
                                Scc::A((a, pol)) => out.conjs.split(c, &(a.clone(), if one { *pol } else { !*pol })),
                                Scc::U => (Some(c), Some(c)),
                            }
                        }
                        _ => {
                            let taken = match mn {
                                // the exact EXEC mask when known (statics.rs `exec_mask`)
                                "s_cbranch_execz" => exec_mask(&st.v).map(|m| m == 0).or(st.v.exec_full.then_some(false)),
                                "s_cbranch_execnz" => exec_mask(&st.v).map(|m| m != 0).or(st.v.exec_full.then_some(true)),
                                "s_cbranch_vccz" => st.v.s[VCC_LO as usize].single().map(|x| x == 0),
                                "s_cbranch_vccnz" => st.v.s[VCC_LO as usize].single().map(|x| x != 0),
                                _ => None,
                            };
                            match taken {
                                Some(true) => (Some(c), None),
                                Some(false) => (None, Some(c)),
                                None => (Some(c), Some(c)),
                            }
                        }
                    };
                    if let (Some(ct), Some(it2)) = (ct, step_it(i, t, &mut out.errs)) {
                        join(&mut cur, Some((&mut queue, &mut visits)), (t, w, ct, log, it2), st.clone());
                    }
                    if let Some(cf) = cf {
                        join(&mut cur, Some((&mut queue, &mut visits)), (f, w, cf, log, it), st);
                    }
                    break;
                }
                let mut a = AtInst::default();
                let mut wr = Vec::new();
                let scc = scc_after(&ins.x, &st.v);
                let (sy, sd, scmp) = if mn.starts_with("s_") { sym_step(&st, &ins.x, abi) } else { (vec![], vec![], None) };
                let iv = out.words.len(w);
                for op in ops_of(ins) {
                    step_value(&mut st.v, op, i, &mut a, Some((&mut out.tags, iv)), &mut wr);
                }
                let ef = st.v.exec_full;
                apply_writes(&mut st.v, wr, &ins.x.mn);
                note_exec_copy(&mut st.v, ins, ef);
                // symbolic scalars
                for op in ops_of(ins) {
                    if op.mn.starts_with("s_movreld") {
                        // the destination is SGPR[D + M0]: any SGPR
                        st.y.iter_mut().for_each(|y| *y = None);
                        st.desc.clear();
                    }
                    for r in defs_uses(op).0 {
                        if let Reg::S(k) = r {
                            if k < 128 {
                                st.y[k as usize] = None;
                                st.desc.remove(&k);
                            }
                        }
                    }
                }
                for (k, v) in sy {
                    st.y[k as usize] = Some(v);
                }
                for (k, d) in sd {
                    st.desc.insert(k, d);
                }
                for k in 0..128 {
                    if let Some(x) = st.v.s[k].single() {
                        st.y[k] = Some(Poly::k(x));
                    }
                }
                // EXEC_LO is the exact mask or nothing (implicit writes: v_cmpx, saveexec)
                st.y[EXEC_LO as usize] = exec_mask(&st.v).map(Poly::k);
                match scmp {
                    Some(Ok(b)) => st.scc = Scc::K(b),
                    Some(Err(l)) => st.scc = Scc::A(l),
                    None => {
                        if let Some(s) = scc {
                            st.scc = match s {
                                Some(b) => Scc::K(b),
                                None => Scc::U,
                            };
                        }
                    }
                }
                // observations
                if a.misaligned {
                    out.derrs.insert(format!("line {}: LDS address not proven a multiple of the access size on some path", ins.line));
                }
                if a.wmma.is_some() {
                    if !a.exec_full {
                        out.cerrs.insert(format!("line {}: WMMA with EXEC not all ones on some path", ins.line));
                    }
                    let one = |os: &Vec<u32>| if os.len() == 1 { os[0] } else { MIXED };
                    let (sa, sb) = a.wslots.take().unwrap_or_default();
                    let d = a.dacc.clone().unwrap_or_else(|| Err("D not an accumulator".into()));
                    log = out.logs.push(log, Obs::W { line: ins.line, a: sa.iter().map(one).collect(), b: sb.iter().map(one).collect(), d });
                }
                if let Some(items) = a.st.take() {
                    let tags = &out.tags;
                    let is_acc = |t: &u32| matches!(tags.tags[*t as usize], Tag::Acc { .. });
                    let acc = items.iter().any(|(lo, hi, _)| lo.iter().chain(hi).any(is_acc));
                    let mask = exec_mask(&st.v);
                    // EXEC known to be 0: the store writes nothing
                    let items = if mask == Some(0) { vec![] } else { items };
                    let a = AtInst { lds: if mask == Some(0) { vec![] } else { std::mem::take(&mut a.lds) }, ..a };
                    // the dwords this store may write (the lanes of an exact EXEC, else all)
                    let lanes: Vec<usize> = (0..32).filter(|l| mask.is_none_or(|m| m >> l & 1 == 1)).collect();
                    let noaddr = items.iter().any(|x| x.2.is_none());
                    for (lo, hi, ad) in &items {
                        if let Some(ad) = ad {
                            let item_acc = lo.iter().chain(hi).any(is_acc);
                            for &l in &lanes {
                                let b = out.tags.addrs[*ad as usize][l];
                                for d in [b / 4, b.wrapping_add(3) / 4] {
                                    out.st_dw.entry(iv).or_default().insert(d);
                                    if item_acc {
                                        out.acc_dw.entry(iv).or_default().insert(d);
                                    }
                                }
                            }
                        }
                    }
                    if noaddr {
                        for &(lo, hi) in &a.lds {
                            if hi.saturating_sub(lo) > 1 << 16 {
                                out.st_any.insert(iv);
                            } else {
                                out.st_dw.entry(iv).or_default().extend((lo / 4) as u32..=((hi.max(lo + 1) - 1) / 4) as u32);
                            }
                        }
                    }
                    if acc && !a.exec_full {
                        out.cerrs.insert(format!("line {}: LDS store of accumulator data with EXEC not all ones on some path", ins.line));
                    }
                    if acc || st.acc_seen {
                        st.acc_seen = true;
                        let it = items.iter().map(|(lo, hi, ad)| (if lo.len() == 1 && hi == lo { lo[0] } else { MIXED }, ad.unwrap_or(NOADDR))).collect();
                        let hull = if noaddr { a.lds.clone() } else { vec![] };
                        log = out.logs.push(log, Obs::S { line: ins.line, iv, items: it, mask, hull, acc });
                    }
                }
                i += 1;
                if i >= n {
                    out.errs.insert("control leaves the program".into());
                    break;
                }
                if start[i] {
                    join(&mut cur, Some((&mut queue, &mut visits)), (i, w, c, log, it), st);
                    break;
                }
            }
        }
        if next.is_empty() {
            break;
        }
        cur = std::mem::take(&mut next);
        visits.clear();
        queue = cur.keys().copied().collect();
        queue.sort();
    }
    Ok(out)
}

// ------------------------------------------------------------------ SPIR-V

/// A symbolic SPIR-V value.
#[derive(Clone, PartialEq, Debug)]
enum SV {
    I(Poly),
    Vec(Vec<Poly>),
    B(Lit),
    P(Pt),
}

/// A pointer: into a Uniform block (binding) or the push constants (None) at a byte offset,
/// to type `t`; or into the WorkgroupId (26) / NumWorkgroups (24) built-in, component.
#[derive(Clone, PartialEq, Debug)]
enum Pt {
    Mem { ubo: Option<u32>, off: u32, t: u32 },
    Bi(u32, Option<u32>),
}

#[derive(Clone, PartialEq, Default)]
struct Env {
    c: HashMap<u32, tv::value::V>,
    s: HashMap<u32, SV>,
}

/// What a SPIR-V path ran so far: any cooperative-matrix MulAdd or store, and the first and
/// last barrier interval of its coopMatStores.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub struct Coop {
    pub ran: bool,
    pub st: Option<(u32, u32)>,
}

/// The SPIR-V side: barrier words with their conditions, and per word the cooperative-matrix
/// operations of its paths.
pub struct SpvPaths {
    pub dnf: BTreeMap<Vec<String>, BTreeSet<Conj>>,
    pub coop: BTreeMap<Vec<String>, BTreeSet<Coop>>,
    pub blocks: usize,
    pub dropped: usize,
}

/// Explore a SPIR-V module (one function, no calls) under `spec`; letters are tv's barrier
/// names `s<n>` (OpControlBarrier ordinal in module order).
pub fn spv_paths(m: &tv::spirv::Module, spec: &tv::interp::Spec, max_len: u32, max_blocks: usize) -> R<SpvPaths> {
    use tv::interp::Ty;
    use tv::spirv::op;
    use tv::value::V;
    let prog = tv::interp::Prog::new(m, spec)?;
    let mut bar_name: HashMap<usize, String> = HashMap::new();
    let mut member_off: HashMap<(u32, u32), u32> = HashMap::new();
    let mut nc = 0;
    for (k, ins) in m.insts.iter().enumerate() {
        if ins.op == op::CONTROL_BARRIER {
            nc += 1;
            bar_name.insert(k, format!("s{nc}"));
        }
        if ins.op == op::FUNCTION_CALL {
            return Err("SPIR-V with OpFunctionCall: not handled by the path exploration".into());
        }
        // OpMemberDecorate struct member Offset(35) byte
        if ins.op == op::MEMBER_DECORATE && ins.w.len() >= 4 && ins.w[2] == 35 {
            member_off.insert((ins.w[0], ins.w[1]), ins.w[3]);
        }
    }
    let f = m.entry_function();
    let entry = m.def[&f];
    let mut k0 = entry;
    while m.insts[k0].op != op::LABEL {
        k0 += 1;
    }
    // a known value: concrete scalars and composites of them
    fn concrete(v: &V) -> bool {
        match v {
            V::I(_) | V::B(_) | V::F(_) => true,
            V::C(xs) => xs.iter().all(concrete),
            _ => false,
        }
    }
    let int32 = |t: u32| matches!(prog.types.get(&t), Some(Ty::Int { w: 32, .. }));
    // the pointer a module-scope OpVariable is
    let root = |id: u32| -> Option<Pt> {
        let ins = &m.insts[*m.def.get(&id)?];
        if ins.op != op::VARIABLE {
            return None;
        }
        let pointee = match prog.types.get(&ins.w[0])? {
            Ty::Ptr { t, .. } => *t,
            _ => return None,
        };
        match ins.w[2] {
            2 => m.binding(id).map(|b| Pt::Mem { ubo: Some(b), off: 0, t: pointee }),
            9 => Some(Pt::Mem { ubo: None, off: 0, t: pointee }),
            1 => m.builtin(id).filter(|b| *b == 24 || *b == 26).map(|b| Pt::Bi(b, None)),
            _ => None,
        }
    };
    type Key = (usize, u32, u32, u32, Coop); // (instruction index, label context, word, condition, coop)
    let mut words = Words::default();
    let mut conjs = Conjs::default();
    let mut ends: BTreeSet<(u32, u32, Coop)> = BTreeSet::new();
    let mut cur: HashMap<Key, Env> = HashMap::new();
    let mut next: HashMap<Key, Env> = HashMap::new();
    cur.insert((k0, 0, 0, 0, Coop::default()), Env::default());
    let mut queue: Vec<Key> = vec![(k0, 0, 0, 0, Coop::default())];
    let mut blocks = 0;
    fn join(map: &mut HashMap<Key, Env>, queue: Option<&mut Vec<Key>>, key: Key, env: Env) {
        match map.get(&key) {
            None => {
                map.insert(key, env);
                if let Some(q) = queue {
                    q.push(key);
                }
            }
            Some(old) => {
                let j = Env {
                    c: old.c.iter().filter(|(k, v)| env.c.get(k) == Some(v)).map(|(k, v)| (*k, v.clone())).collect(),
                    s: old.s.iter().filter(|(k, v)| env.s.get(k) == Some(v)).map(|(k, v)| (*k, v.clone())).collect(),
                };
                if j.c.len() == old.c.len() && j.s.len() == old.s.len() {
                    return;
                }
                map.insert(key, j);
                if let Some(q) = queue {
                    q.push(key);
                }
            }
        }
    }
    let lab = |id: u32| -> R<usize> { m.def.get(&id).copied().ok_or_else(|| format!("SPIR-V: unknown label %{id}")) };
    loop {
        while let Some(key) = queue.pop() {
            blocks += 1;
            if blocks > max_blocks {
                return Err(format!("SPIR-V path exploration: more than {max_blocks} blocks"));
            }
            let mut env = cur[&key].clone();
            let (mut k, ctx, w, c, mut coop) = key;
            let mut label = ctx;
            if m.insts[k].op == op::LABEL {
                let pred = ctx;
                label = m.insts[k].w[0];
                k += 1;
                let mut news = Vec::new();
                while m.insts[k].op == op::PHI {
                    let ins = &m.insts[k];
                    let mut v = None;
                    let mut s = None;
                    for pair in ins.w[2..].chunks(2) {
                        if pair[1] == pred {
                            v = prog.consts.get(&pair[0]).or_else(|| env.c.get(&pair[0])).cloned();
                            s = env.s.get(&pair[0]).cloned();
                        }
                    }
                    news.push((ins.w[1], v, s));
                    k += 1;
                }
                for (id, v, s) in news {
                    match v {
                        Some(v) if concrete(&v) => {
                            env.c.insert(id, v);
                        }
                        _ => {
                            env.c.remove(&id);
                        }
                    }
                    match s {
                        Some(s) => {
                            env.s.insert(id, s);
                        }
                        None => {
                            env.s.remove(&id);
                        }
                    }
                }
            }
            loop {
                let ins = &m.insts[k];
                let w_ = &ins.w;
                let get = |env: &Env, id: u32| prog.consts.get(&id).or_else(|| env.c.get(&id)).cloned().filter(concrete);
                let pv = |env: &Env, id: u32| -> Option<Poly> {
                    match get(env, id) {
                        Some(V::I(x)) => Some(Poly::k(x)),
                        Some(_) => None,
                        None => match env.s.get(&id) {
                            Some(SV::I(p)) => Some(p.clone()),
                            _ => None,
                        },
                    }
                };
                match ins.op {
                    op::CONTROL_BARRIER => {
                        let w2 = words.push(w, &bar_name[&k]);
                        if words.len(w2) > max_len {
                            return Err(format!("SPIR-V barrier word longer than {max_len}"));
                        }
                        join(&mut next, None, (k + 1, label, w2, c, coop), env);
                        break;
                    }
                    op::BRANCH => {
                        join(&mut cur, Some(&mut queue), (lab(w_[0])?, label, w, c, coop), env);
                        break;
                    }
                    op::BRANCH_CONDITIONAL => {
                        let (ct, cf) = match (get(&env, w_[0]), env.s.get(&w_[0])) {
                            (Some(V::B(true)), _) => (Some(c), None),
                            (Some(V::B(false)), _) => (None, Some(c)),
                            (_, Some(SV::B(l))) => conjs.split(c, l),
                            _ => (Some(c), Some(c)),
                        };
                        if let Some(ct) = ct {
                            join(&mut cur, Some(&mut queue), (lab(w_[1])?, label, w, ct, coop), env.clone());
                        }
                        if let Some(cf) = cf {
                            join(&mut cur, Some(&mut queue), (lab(w_[2])?, label, w, cf, coop), env);
                        }
                        break;
                    }
                    op::SWITCH => {
                        match get(&env, w_[0]) {
                            Some(V::I(x)) => {
                                let t = w_[2..].chunks(2).find(|c| c[0] == x).map(|c| c[1]).unwrap_or(w_[1]);
                                join(&mut cur, Some(&mut queue), (lab(t)?, label, w, c, coop), env);
                            }
                            _ => {
                                join(&mut cur, Some(&mut queue), (lab(w_[1])?, label, w, c, coop), env.clone());
                                for cs in w_[2..].chunks(2) {
                                    join(&mut cur, Some(&mut queue), (lab(cs[1])?, label, w, c, coop), env.clone());
                                }
                            }
                        }
                        break;
                    }
                    op::RETURN | op::RETURN_VALUE => {
                        ends.insert((w, c, coop));
                        break;
                    }
                    op::UNREACHABLE | op::KILL => break,
                    op::LABEL => return Err("SPIR-V: block without terminator".into()),
                    o => {
                        if o == op::COOPERATIVE_MATRIX_MUL_ADD_KHR || o == op::COOPERATIVE_MATRIX_STORE_KHR {
                            coop.ran = true;
                        }
                        if o == op::COOPERATIVE_MATRIX_STORE_KHR {
                            let iv = words.len(w);
                            coop.st = Some(coop.st.map_or((iv, iv), |(a, b)| (a.min(iv), b.max(iv))));
                        }
                        let (rt, rid) = tv::spirv::result_layout(o);
                        if rt && rid {
                            let res = w_[1];
                            let v: Option<V> = match o {
                                op::LOAD | op::ACCESS_CHAIN | op::IN_BOUNDS_ACCESS_CHAIN | op::VARIABLE | op::IMAGE | op::SAMPLED_IMAGE
                                | op::IMAGE_FETCH | op::COOPERATIVE_MATRIX_LOAD_KHR | op::COOPERATIVE_MATRIX_MUL_ADD_KHR | op::PHI => None,
                                op::COPY_OBJECT => get(&env, w_[2]),
                                op::COMPOSITE_CONSTRUCT => {
                                    let parts: Option<Vec<V>> = w_[2..].iter().map(|i| get(&env, *i)).collect();
                                    parts.map(|ps| {
                                        let mut flat = Vec::new();
                                        for x in ps {
                                            match x {
                                                V::C(xs) if matches!(prog.ty(w_[0]), Ty::Vec { .. }) => flat.extend(xs.iter().cloned()),
                                                s => flat.push(s),
                                            }
                                        }
                                        V::vec(flat)
                                    })
                                }
                                op::COMPOSITE_EXTRACT => get(&env, w_[2]).and_then(|mut v| {
                                    for i in &w_[3..] {
                                        v = v.comps().ok()?.get(*i as usize)?.clone();
                                    }
                                    Some(v)
                                }),
                                op::VECTOR_SHUFFLE => match (get(&env, w_[2]), get(&env, w_[3])) {
                                    (Some(a), Some(b)) => (|| {
                                        let mut all = a.comps().ok()?.clone();
                                        all.extend(b.comps().ok()?.iter().cloned());
                                        let v: Option<Vec<V>> = w_[4..].iter().map(|i| all.get(*i as usize).cloned()).collect();
                                        v.map(V::vec)
                                    })(),
                                    _ => None,
                                },
                                op::EXT_INST => {
                                    let args: Option<Vec<V>> = w_[4..].iter().map(|i| get(&env, *i)).collect();
                                    args.and_then(|a| tv::interp::ext_inst_lifted(w_[3], &a).ok())
                                }
                                _ => {
                                    let args: Option<Vec<V>> = w_[2..].iter().map(|i| get(&env, *i)).collect();
                                    args.and_then(|a| prog.pure(o, w_[0], &a).ok())
                                }
                            };
                            // symbolic value, when not concrete
                            let mut v = v.filter(concrete);
                            let s: Option<SV> = if v.is_some() {
                                None
                            } else {
                                match o {
                                    op::ACCESS_CHAIN | op::IN_BOUNDS_ACCESS_CHAIN => (|| {
                                        let mut p = match env.s.get(&w_[2]) {
                                            Some(SV::P(p)) => p.clone(),
                                            Some(_) => return None,
                                            None => root(w_[2])?,
                                        };
                                        for idx in &w_[3..] {
                                            let kx = match get(&env, *idx) {
                                                Some(V::I(x)) => x,
                                                _ => return None,
                                            };
                                            p = match p {
                                                Pt::Bi(b, None) => Pt::Bi(b, Some(kx)),
                                                Pt::Mem { ubo, off, t } => match prog.types.get(&t)? {
                                                    Ty::Struct(ms) => Pt::Mem { ubo, off: off + member_off.get(&(t, kx))?, t: *ms.get(kx as usize)? },
                                                    Ty::Vec { e, .. } if int32(*e) || matches!(prog.types.get(e), Some(Ty::Float { w: 32 })) => Pt::Mem { ubo, off: off + 4 * kx, t: *e },
                                                    Ty::Arr { e, .. } | Ty::RtArr { e } => Pt::Mem { ubo, off: off + m.decoration(t, 6)?.first()? * kx, t: *e },
                                                    _ => return None,
                                                },
                                                _ => return None,
                                            };
                                        }
                                        Some(SV::P(p))
                                    })(),
                                    op::LOAD => match env.s.get(&w_[2]).cloned().or_else(|| root(w_[2]).map(SV::P)) {
                                        Some(SV::P(Pt::Mem { ubo, off, t })) if int32(t) && off % 4 == 0 => Some(SV::I(Poly::sym(match ubo {
                                            Some(b) => format!("ubo{b}.{}", off / 4),
                                            None => format!("pc{}", off / 4),
                                        }))),
                                        Some(SV::P(Pt::Bi(b, Some(kx)))) if int32(w_[0]) => Some(SV::I(Poly::sym(format!("{}{kx}", if b == 26 { "wg" } else { "nwg" })))),
                                        Some(SV::P(Pt::Bi(b, None))) => Some(SV::Vec((0..3).map(|kx| Poly::sym(format!("{}{kx}", if b == 26 { "wg" } else { "nwg" }))).collect())),
                                        _ => None,
                                    },
                                    op::COMPOSITE_EXTRACT if w_.len() == 4 => match env.s.get(&w_[2]) {
                                        Some(SV::Vec(xs)) => xs.get(w_[3] as usize).cloned().map(SV::I),
                                        _ => None,
                                    },
                                    op::I_ADD | op::I_SUB | op::I_MUL | op::SHIFT_LEFT_LOGICAL if int32(w_[0]) => (|| {
                                        let (a, b) = (pv(&env, w_[2])?, pv(&env, w_[3])?);
                                        Some(SV::I(match o {
                                            op::I_ADD => a.add(&b),
                                            op::I_SUB => a.sub(&b),
                                            op::I_MUL => a.mul(&b),
                                            _ => {
                                                let kx = b.konst().filter(|x| *x < 32)?;
                                                a.scale(1 << kx)
                                            }
                                        }))
                                    })(),
                                    op::S_NEGATE if int32(w_[0]) => pv(&env, w_[2]).map(|a| SV::I(Poly::default().sub(&a))),
                                    op::BITCAST | op::COPY_OBJECT if int32(w_[0]) => pv(&env, w_[2]).map(SV::I),
                                    op::LOGICAL_NOT => match env.s.get(&w_[2]) {
                                        Some(SV::B((a, p))) => Some(SV::B((a.clone(), !p))),
                                        _ => None,
                                    },
                                    op::I_EQUAL
                                    | op::I_NOT_EQUAL
                                    | op::U_GREATER_THAN
                                    | op::S_GREATER_THAN
                                    | op::U_GREATER_THAN_EQUAL
                                    | op::S_GREATER_THAN_EQUAL
                                    | op::U_LESS_THAN
                                    | op::S_LESS_THAN
                                    | op::U_LESS_THAN_EQUAL
                                    | op::S_LESS_THAN_EQUAL => {
                                        let (rel, signed) = match o {
                                            op::I_EQUAL => ("eq", false),
                                            op::I_NOT_EQUAL => ("ne", false),
                                            op::U_GREATER_THAN => ("gt", false),
                                            op::S_GREATER_THAN => ("gt", true),
                                            op::U_GREATER_THAN_EQUAL => ("ge", false),
                                            op::S_GREATER_THAN_EQUAL => ("ge", true),
                                            op::U_LESS_THAN => ("lt", false),
                                            op::S_LESS_THAN => ("lt", true),
                                            op::U_LESS_THAN_EQUAL => ("le", false),
                                            _ => ("le", true),
                                        };
                                        let scalar = |id: u32| m.def.get(&id).and_then(|d| m.insts[*d].result_type()).is_some_and(int32) || prog.consts.contains_key(&id);
                                        match (scalar(w_[2]) && scalar(w_[3]), pv(&env, w_[2]), pv(&env, w_[3])) {
                                            (true, Some(a), Some(b)) => match compare(rel, signed, &a, &b) {
                                                Some(Ok(x)) => {
                                                    v = Some(V::B(x));
                                                    None
                                                }
                                                Some(Err(l)) => Some(SV::B(l)),
                                                None => None,
                                            },
                                            _ => None,
                                        }
                                    }
                                    _ => None,
                                }
                            };
                            match v {
                                Some(v) => {
                                    env.c.insert(res, v);
                                }
                                None => {
                                    env.c.remove(&res);
                                }
                            }
                            match s {
                                Some(s) => {
                                    env.s.insert(res, s);
                                }
                                None => {
                                    env.s.remove(&res);
                                }
                            }
                        }
                        k += 1;
                    }
                }
            }
        }
        if next.is_empty() {
            break;
        }
        cur = std::mem::take(&mut next);
        queue = cur.keys().copied().collect();
        queue.sort();
    }
    let mut dnf: BTreeMap<Vec<String>, BTreeSet<Conj>> = BTreeMap::new();
    let mut co: BTreeMap<Vec<String>, BTreeSet<Coop>> = BTreeMap::new();
    for (w, c, cp) in ends {
        let word = words.word(w);
        dnf.entry(word.clone()).or_default().insert(conjs.v[c as usize].clone());
        co.entry(word).or_default().insert(cp);
    }
    Ok(SpvPaths { dnf: dnf.into_iter().map(|(w, c)| (w, simplify(c))).collect(), coop: co, blocks, dropped: conjs.dropped })
}

// ------------------------------------------------------------------ (c) identity

/// One MulAdd of a SPIR-V accumulator (tv's log): the coopMatLoads of A and B (interval,
/// `at` and `stride` in uvec4 units of the layout).
#[derive(Clone, Debug, PartialEq, Eq, PartialOrd, Ord)]
pub struct Step {
    pub aiv: u32,
    pub aat: i64,
    pub ast: i64,
    pub biv: u32,
    pub bat: i64,
    pub bst: i64,
}

/// One SPIR-V accumulator of a subgroup: its MulAdds in order and its coopMatStore.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct SpvAcc {
    pub steps: Vec<Step>,
    pub at: i64,
    pub st: i64,
}

/// Why slot tag `t` is not the LDS half of interval `iv` at byte `exp(lane)` in every lane.
fn slot_err(tab: &TagTab, t: u32, iv: u32, exp: impl Fn(usize) -> i64) -> Option<String> {
    if t == MIXED {
        return Some("data of several origins (paths joined)".into());
    }
    match tab.tags[t as usize] {
        Tag::Lds { iv: i, a } => {
            if i != iv {
                return Some(format!("LDS data of barrier interval {i}, the coopMatLoad is in interval {iv}"));
            }
            if a == NOADDR {
                return Some("LDS data whose address is not known lane by lane".into());
            }
            let ad = &tab.addrs[a as usize];
            (0..32).find(|l| ad[*l] as i64 != exp(*l)).map(|l| format!("lane {l} holds LDS byte {}, the coopMatLoad element is at byte {}", ad[l], exp(l)))
        }
        t => Some(format!("{t:?}")),
    }
}

/// The mismatching slots of one WMMA against one MulAdd: (number of the 32 A and B slots that
/// mismatch, the first mismatch).
fn step_errs(tab: &TagTab, a: &[u32], b: &[u32], s: &Step, lay: Layout) -> (usize, Option<String>) {
    let half = |k: usize| format!("VGPR {} bits {}", k / 2, if k % 2 == 0 { "15:0" } else { "31:16" });
    let mut n = 0;
    let mut first = None;
    for k in 0..16 {
        // A element (row l % 16, column k)
        if let Some(e) = slot_err(tab, a[k], s.aiv, |l| lay.byte(s.aat + (l as i64 % 16) * s.ast + k as i64 / 8) + 2 * (k as i64 % 8)) {
            n += 1;
            first.get_or_insert(format!("A {} (K = {k}): {e}", half(k)));
        }
    }
    for k in 0..16 {
        // B element (row k, column l % 16)
        if let Some(e) = slot_err(tab, b[k], s.biv, |l| lay.byte(s.bat + k as i64 * s.bst + (l as i64 % 16) / 8) + 2 * (l as i64 % 8)) {
            n += 1;
            first.get_or_insert(format!("B {} (K = {k}): {e}", half(k)));
        }
    }
    (n, first)
}

fn step_err(tab: &TagTab, a: &[u32], b: &[u32], s: &Step, lay: Layout) -> Option<String> {
    step_errs(tab, a, b, s, lay).1
}

/// (c) of one path end of one wave: match its chains to the subgroup's SPIR-V accumulators.
/// `st_iv`: the barrier interval of the SPIR-V's coopMatStores on this word. `line_of`:
/// instruction index -> line. Returns the failures and a summary.
pub fn identity(tab: &TagTab, obs: &[&Obs], accs: &BTreeMap<u32, SpvAcc>, lay: Layout, st_iv: u32, line_of: &dyn Fn(u32) -> usize) -> (Vec<String>, String) {
    let mut fails = Vec::new();
    // chain -> its WMMAs in path order (line, A slots, B slots)
    let mut chains: BTreeMap<u32, Vec<(usize, &Vec<u32>, &Vec<u32>)>> = BTreeMap::new();
    for o in obs {
        if let Obs::W { line, a, b, d } = o {
            match d {
                Ok((c, v)) => {
                    let e = chains.entry(*c).or_default();
                    if *v as usize == e.len() + 1 {
                        e.push((*line, a, b));
                    } else {
                        fails.push(format!("line {line}: WMMA writes version {v} of the chain started at line {}, which is at version {} on this path", line_of(*c), e.len()));
                    }
                }
                Err(m) => fails.push(format!("line {line}: WMMA C operand: {m}")),
            }
        }
    }
    let mut matched: BTreeMap<u32, u32> = BTreeMap::new();
    let mut used: BTreeSet<u32> = BTreeSet::new();
    for (c, steps) in &chains {
        let fits: Vec<u32> = accs
            .iter()
            .filter(|(_, acc)| acc.steps.len() == steps.len() && steps.iter().zip(&acc.steps).all(|(s, t)| step_err(tab, s.1, s.2, t, lay).is_none()))
            .map(|(k, _)| *k)
            .collect();
        match fits.as_slice() {
            [k] if used.insert(*k) => {
                matched.insert(*c, *k);
            }
            [k] => fails.push(format!("chain of line {}: matches SPIR-V accumulator {k}, which another chain matched", line_of(*c))),
            [] => {
                // the closest accumulator: same number of MulAdds, fewest mismatching slots
                let best = accs
                    .iter()
                    .map(|(k, acc)| {
                        let errs: Vec<(usize, Option<String>)> = steps.iter().zip(&acc.steps).map(|(s, t)| step_errs(tab, s.1, s.2, t, lay)).collect();
                        let bad: usize = errs.iter().map(|e| e.0).sum();
                        let first = errs.into_iter().enumerate().find_map(|(j, e)| e.1.map(|x| (j, x)));
                        ((acc.steps.len() != steps.len(), bad, *k), first)
                    })
                    .min_by_key(|x| x.0.clone());
                let why = match best {
                    Some(((_, bad, k), Some((j, e)))) => format!("closest is SPIR-V accumulator {k} ({bad} of {} operand slots differ): MulAdd {} (WMMA line {}): {e}", 32 * steps.len(), j + 1, steps[j].0),
                    Some(((_, _, k), None)) => format!("SPIR-V accumulator {k} has {} MulAdds", accs[&k].steps.len()),
                    None => "the subgroup has no SPIR-V accumulator".into(),
                };
                fails.push(format!("chain of line {} ({} WMMAs) matches no SPIR-V accumulator: {why}", line_of(*c), steps.len()));
            }
            _ => fails.push(format!("chain of line {}: matches several SPIR-V accumulators {fits:?}", line_of(*c))),
        }
    }
    if chains.len() != accs.len() {
        fails.push(format!("{} accumulator chains on this path, the SPIR-V subgroup has {} accumulators", chains.len(), accs.len()));
    }
    // stores: the final version, each part once, each lane at its coopMatStore byte
    let mut stored: BTreeMap<(u32, u8), u32> = BTreeMap::new();
    for o in obs {
        if let Obs::S { line, iv, items, acc: true, .. } = o {
            if *iv != st_iv {
                fails.push(format!("line {line}: stores accumulator data in barrier interval {iv}, the SPIR-V's coopMatStores are in interval {st_iv}"));
            }
            for (j, (t, ad)) in items.iter().enumerate() {
                let tg = if *t == MIXED { None } else { Some(tab.tags[*t as usize]) };
                match tg {
                    Some(Tag::Acc { chain, ver, part }) => {
                        let fin = chains.get(&chain).map(|v| v.len() as u32).unwrap_or(0);
                        if ver != fin {
                            fails.push(format!("line {line}: stores version {ver} of the chain of line {}, whose final version is {fin}", line_of(chain)));
                            continue;
                        }
                        *stored.entry((chain, part)).or_default() += 1;
                        if let Some(k) = matched.get(&chain) {
                            let acc = &accs[k];
                            let exp = |l: usize| acc_byte(lay, acc.at, acc.st, 2 * part as i64 + l as i64 / 16, l as i64 % 16);
                            if *ad == NOADDR {
                                fails.push(format!("line {line}: dword {j} (part {part} of the chain of line {}): address not known lane by lane", line_of(chain)));
                            } else if let Some(l) = (0..32).find(|l| tab.addrs[*ad as usize][*l] as i64 != exp(*l)) {
                                fails.push(format!(
                                    "line {line}: dword {j} stores part {part} of the chain of line {} at LDS byte {} in lane {l}; the coopMatStore of SPIR-V accumulator {k} puts that element (row {}, column {}) at byte {}",
                                    line_of(chain),
                                    tab.addrs[*ad as usize][l],
                                    2 * part as usize + l / 16,
                                    l % 16,
                                    exp(l)
                                ));
                            }
                        }
                    }
                    other => fails.push(format!(
                        "line {line}: LDS store mixes accumulator data with {}",
                        match other {
                            None => "data of several origins".to_string(),
                            Some(t) => format!("{t:?}"),
                        }
                    )),
                }
            }
        }
    }
    for c in chains.keys() {
        for p in 0..8u8 {
            let n = stored.get(&(*c, p)).copied().unwrap_or(0);
            if n != 1 {
                fails.push(format!("chain of line {}: part {p} of the final version stored {n} times on this path (once expected)", line_of(*c)));
            }
        }
    }
    // survival: replay the logged LDS stores (from the first store of accumulator data to the
    // end of the path) dword by dword. A lane of a known EXEC mask writes its dword; a lane EXEC
    // may or may not enable, and any dword of a store whose address is not known lane by lane,
    // may overwrite; a dword written at another byte that overlaps a tracked one overwrites
    // part of it. At the end of the path, lane l of part p of each matched chain's final
    // version must still be at its coopMatStore byte.
    #[derive(Clone, PartialEq)]
    enum Cell {
        Has(u32, usize, usize), // tag, lane, line
        Lost(usize),            // line of the store that may have overwritten it, or part of it
    }
    let mut mem: HashMap<u32, Cell> = HashMap::new();
    for o in obs {
        if let Obs::S { line, items, mask, hull, .. } = o {
            for (t, ad) in items {
                if *ad == NOADDR {
                    continue;
                }
                for l in 0..32 {
                    if mask.is_some_and(|m| m >> l & 1 == 0) {
                        continue;
                    }
                    let b = tab.addrs[*ad as usize][l];
                    // a dword at another byte that shares bytes with [b, b + 4) is partly
                    // overwritten (LDS addresses need not be dword aligned)
                    for d in 1..4u32 {
                        for b2 in [b.wrapping_sub(d), b.wrapping_add(d)] {
                            if mem.contains_key(&b2) {
                                mem.insert(b2, Cell::Lost(*line));
                            }
                        }
                    }
                    let new = Cell::Has(*t, l, *line);
                    match mask {
                        Some(_) => {
                            mem.insert(b, new);
                        }
                        None => {
                            if !matches!(mem.get(&b), Some(Cell::Has(t0, l0, _)) if t0 == t && *l0 == l) {
                                mem.insert(b, Cell::Lost(*line));
                            }
                        }
                    }
                }
            }
            for (lo, hi) in hull {
                let keys: Vec<u32> = mem.keys().copied().filter(|b| (*b as u64) + 4 > *lo && (*b as u64) < *hi).collect();
                for b in keys {
                    mem.insert(b, Cell::Lost(*line));
                }
            }
        }
    }
    for (c, k) in &matched {
        let acc = &accs[k];
        let fin = chains[c].len() as u32;
        'part: for p in 0..8u8 {
            for l in 0..32usize {
                let b = acc_byte(lay, acc.at, acc.st, 2 * p as i64 + l as i64 / 16, l as i64 % 16) as u32;
                let ok = match mem.get(&b) {
                    Some(Cell::Has(t, l0, _)) => *l0 == l && *t != MIXED && tab.tags[*t as usize] == Tag::Acc { chain: *c, ver: fin, part: p },
                    _ => false,
                };
                if !ok {
                    let why = match mem.get(&b) {
                        None => "never written on this path".to_string(),
                        Some(Cell::Has(_, _, w)) => format!("overwritten by line {w}"),
                        Some(Cell::Lost(w)) => format!("possibly or partly overwritten by line {w}"),
                    };
                    fails.push(format!(
                        "chain of line {}: part {p}, lane {l} (row {}, column {} of SPIR-V accumulator {k}) is not at LDS byte {b} at the end of the path: {why}",
                        line_of(*c),
                        2 * p as usize + l / 16,
                        l % 16
                    ));
                    break 'part;
                }
            }
        }
    }
    let summary = matched.iter().map(|(c, k)| format!("line {} -> acc {k} ({} steps)", line_of(*c), accs[k].steps.len())).collect::<Vec<_>>().join(", ");
    (fails, summary)
}
