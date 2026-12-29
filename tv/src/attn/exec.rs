//! SPIR-V execution for the attention shaders (item 11): one dispatch, every work group, every
//! invocation, generic in the number domain (`dom.rs`).
//!
//! A work group is one or more invocations; for modules with cooperative matrices it is one
//! subgroup (the host dispatches local size = subgroup size). Every invocation runs until it
//! reaches a control barrier, a cooperative-matrix operation or a subgroup operation; there all
//! invocations must stand at the same instruction, and the operation is done once.
//!
//! Checks made while running:
//! - shared memory (races, item 8): two accesses of different agents to the same 32-bit word in
//!   one barrier interval, at least one a write. Agents are the invocations and, for coopMatLoad /
//!   coopMatStore, every dynamic instance by itself (which invocation performs the access is
//!   implementation-dependent). An interval ends at an OpControlBarrier with Workgroup (here also
//!   Subgroup: the work group is one subgroup) execution scope, a memory scope that covers the work
//!   group and AcquireRelease | WorkgroupMemory. Conflicting accesses in different intervals
//!   must carry NonPrivatePointer and MakePointerAvailable (write) / MakePointerVisible (read).
//! - reads of shared memory that no invocation of this work group wrote;
//! - uniformity: every invocation reaches the same barrier / cooperative / subgroup operation with
//!   the same operands, in the same iteration of the loops around it (the same dynamic instance);
//! - bounds of every access, and the alignment rule of coopMatLoad / coopMatStore
//!   (VUID-RuntimeSpirv-OpCooperativeMatrixLoadKHR-08986);
//! - storage buffers: every written element with its writer; a second write is reported, and so is
//!   any write to an input of the pass.
//!
//! SubgroupLocalInvocationId is not LocalInvocationIndex: Vulkan promises no relation between them
//! (chapter Interfaces), so it is a fixed shuffle here and a shader that mixes them goes wrong. Messages count invocations by LocalInvocationIndex.
//!
//! What the module declares (work group size, offsets, descriptor sets, ...) is read by `iface.rs`.
//! Anything outside the supported subset is an error, which the caller turns into UNKNOWN.

use std::cmp::Ordering;
use std::collections::{HashMap, HashSet};
use std::rc::Rc;

use super::dom::{splitmix, Bad, Dom};
use super::iface::{self, Iface, Rules};
use crate::interp::{sc, Prog, Ty};
use crate::spirv::{op, op_name, Id, Inst, Module};
use crate::value::V;

pub type R<T> = Result<T, String>;

/// First occurrence and count of one kind of violation.
#[derive(Clone, Debug, Default)]
pub struct Found {
    pub first: Option<String>,
    pub n: u64,
    /// Found on a path that a comparison with an arbitrary outcome may have chosen.
    pub open: bool,
}

impl Found {
    pub fn add(&mut self, msg: impl FnOnce() -> String) {
        if self.n == 0 {
            self.first = Some(msg());
        }
        self.n += 1;
    }
}

#[derive(Clone, Debug, Default)]
pub struct Findings {
    pub race: Found,
    pub bounds: Found,
    pub cover: Found,
    /// Races between accesses that only a barrier without memory semantics separates while the
    /// module also has separate memory barriers: not decided.
    pub race_unknown: Found,
}

impl Findings {
    /// From here on the path is arbitrary; what was found before stays.
    pub fn open(&mut self) {
        for x in [&mut self.race, &mut self.bounds, &mut self.cover] {
            x.open |= x.n == 0;
        }
    }
}

#[derive(Clone, Debug, PartialEq)]
struct Mat<F> {
    m: usize,
    n: usize,
    e: Vec<F>,
}

#[derive(Clone, Copy, Debug, PartialEq)]
struct Ptr {
    var: Id,
    /// Pointee type.
    ty: Id,
    n: u8,
    path: [u32; 3],
}

#[derive(Clone, Debug, PartialEq)]
enum Val<F> {
    Undef,
    I(u32),
    B(bool),
    F(F),
    /// A 32-bit word made of two fp16 values.
    H2(F, F),
    /// A 32-bit word holding an fp32 value.
    W(F),
    C(Rc<Vec<Val<F>>>),
    P(Ptr),
    M(Rc<Mat<F>>),
}

/// A storage buffer of fp16 elements.
pub struct Buf<F> {
    pub name: &'static str,
    pub data: Vec<F>,
    /// false: nothing wrote the element yet (reads of it are coverage findings).
    pub init: Vec<bool>,
    /// 1 + the work group that wrote the element in this dispatch.
    pub by: Vec<u32>,
    pub writes: u64,
    /// Input of the pass: any write is a coverage finding.
    pub input: bool,
}

impl<F: Copy> Buf<F> {
    pub fn input(name: &'static str, data: Vec<F>) -> Self {
        let n = data.len();
        Buf { name, data, init: vec![true; n], by: vec![0; n], writes: 0, input: true }
    }
    pub fn output(name: &'static str, n: usize, junk: F) -> Self {
        Buf { name, data: vec![junk; n], init: vec![false; n], by: vec![0; n], writes: 0, input: false }
    }
}

const NONE: u32 = u32::MAX;

#[derive(Clone, Copy)]
struct Acc {
    iv: u32,
    ag: u32,
    pc: u32,
    /// Non-private and made available / visible at a scope that covers the work group.
    ok: bool,
}
const NO_ACC: Acc = Acc { iv: NONE, ag: NONE, pc: 0, ok: true };

#[derive(Clone, Copy)]
struct Cell {
    w: Acc,
    r1: Acc,
    r2: Acc,
}

struct Shared<F> {
    name: String,
    /// Words per array element, element count.
    comps: u32,
    len: u32,
    float: bool,
    /// An array of fp16: each element is a word of its own here, because Vulkan makes it a memory location of its own.
    half: bool,
    words: Vec<Val<F>>,
    cells: Vec<Cell>,
    /// Bit h: half h of the word was written.
    mask: Vec<u8>,
}

struct Inv<F> {
    /// LocalInvocationIndex, SubgroupLocalInvocationId
    me: u32,
    lane: usize,
    env: Vec<Val<F>>,
    pc: usize,
    prev: Id,
    cur: Id,
    vars: HashMap<Id, Val<F>>,
    /// Iteration of every loop since it was last entered.
    iter: Vec<u32>,
    done: bool,
}

/// A loop construct: its header and every block reachable from it without passing the merge block.
struct Loop {
    header: Id,
    body: HashSet<Id>,
}

fn loops_of(m: &Module) -> Vec<Loop> {
    let (mut next, mut heads, mut cur) = (HashMap::<Id, Vec<Id>>::new(), Vec::new(), 0);
    for i in &m.insts {
        let to = match i.op {
            op::LABEL => {
                cur = i.w[0];
                continue;
            }
            op::LOOP_MERGE => {
                heads.push((cur, i.w[0]));
                continue;
            }
            op::BRANCH => vec![i.w[0]],
            op::BRANCH_CONDITIONAL => vec![i.w[1], i.w[2]],
            op::SWITCH => std::iter::once(i.w[1]).chain(i.w[2..].chunks(2).map(|c| c[1])).collect(),
            _ => continue,
        };
        next.insert(cur, to);
    }
    heads
        .into_iter()
        .map(|(header, merge)| {
            let (mut body, mut todo) = (HashSet::new(), vec![header]);
            while let Some(b) = todo.pop() {
                if b != merge && body.insert(b) {
                    todo.extend(next.get(&b).into_iter().flatten());
                }
            }
            Loop { header, body }
        })
        .collect()
}

/// Instructions of one invocation between two group operations, and group operations of one work
/// group, after which a run is given up (UNKNOWN): a loop that does not end has no verdict. Enough for
/// the shipped shaders at a context of 2048 (`large.txt`).
const MAX_STEPS: u32 = 1 << 20;
const MAX_GROUP_OPS: u32 = 1 << 15;

/// The same number in 16 bits: below 2^15 also where nobody says whether it has a sign. The condition of a select is no number.
fn fits16<F>(v: &Val<F>, signed: bool) -> bool {
    match v {
        Val::I(x) => *x < 1 << 15 || signed && *x as i32 >= -(1 << 15),
        Val::C(xs) => xs.iter().all(|x| fits16(x, signed)),
        Val::B(_) | Val::Undef => true,
        _ => false,
    }
}

/// First agent number of cooperative instances.
const COOP: u32 = 1 << 20;

const GROUP_BROADCAST: u16 = 337;
const GROUP_BROADCAST_FIRST: u16 = 338;
const GROUP_SHUFFLE: u16 = 345;
const GROUP_SHUFFLE_XOR: u16 = 346;
const GROUP_SHUFFLE_UP: u16 = 347;
const GROUP_SHUFFLE_DOWN: u16 = 348;
/// OpGroupNonUniformIAdd to OpGroupNonUniformLogicalXor.
const GROUP_FIRST: u16 = 349;
const GROUP_LAST: u16 = 364;
const GROUP_I_ADD: u16 = 349;
const GROUP_F_ADD: u16 = 350;
const GROUP_S_MIN: u16 = 353;
const GROUP_U_MIN: u16 = 354;
const GROUP_F_MIN: u16 = 355;
const GROUP_S_MAX: u16 = 356;
const GROUP_U_MAX: u16 = 357;
const GROUP_F_MAX: u16 = 358;

/// Nothing else is indexed that has no parts.
const ELEMENT: &str = "single elements of a cooperative matrix are not supported: Vulkan does not say which lane holds which element. Go through shared memory or a buffer";
const FULL: &str = "a subgroup size is required and the work group is one such subgroup, SIZE x 1 x 1, or, in a pass, consists of full ones";

/// A place for each invocation of a work group, lane + size * subgroup: not in the same order, because Vulkan does not
/// promise which invocations share a subgroup, nor their lanes.
fn lanes(n: usize) -> Vec<usize> {
    let mut sg: Vec<usize> = (0..n).collect();
    sg.sort_by_key(|&i| splitmix(i as u64));
    sg
}

pub struct Exec<'a, D: Dom> {
    m: &'a Module,
    p: &'a Prog<'a>,
    pub d: &'a mut D,
    pub bufs: HashMap<u32, Buf<D::F>>,
    pub ubos: HashMap<u32, Vec<u32>>,
    pub find: Findings,
    /// Executed instructions, by index.
    pub cov: Vec<bool>,
    consts: Vec<Val<D::F>>,
    /// Tables by id: types, instruction index of labels, whether a type is a cooperative matrix, or
    /// fp16, and (storage class, pointee type, binding) of variables.
    types: Vec<Option<Ty>>,
    labels: Vec<usize>,
    loops: Vec<Loop>,
    is_coop: Vec<bool>,
    /// fp16 and vectors of it.
    is_half: Vec<bool>,
    vars: Vec<Option<(u32, Id, u32)>>,
    var_ids: Vec<Id>,
    start: usize,
    face: Iface,
    /// The size of the full subgroups that the work group consists of, if the host makes sure of them.
    sg_size: Option<u32>,
    // per work group
    wg: [u32; 3],
    wg_no: u32,
    sh: HashMap<Id, Shared<D::F>>,
    iv: u32,
    coop_n: u32,
    coop_pc: Vec<u32>,
    weak: bool,
    has_membar: bool,
    /// The GLSL450 memory model: shared memory is coherent, so a barrier alone makes writes visible.
    implicit: bool,
    /// Work groups of the dispatch, for the built-in.
    pub groups: [u32; 3],
    pub barriers: u64,
}

impl<'a, D: Dom> Exec<'a, D> {
    /// `scale_ids`: the SpecIds of the float specialization constants that hold `scale`.
    /// `subgroup`: the subgroup size the host requires, None if it does not.
    pub fn new(p: &'a Prog<'a>, d: &'a mut D, scale_ids: &[u32], scale: D::F, subgroup: Option<u32>, rules: Rules) -> R<Self> {
        let m = p.m;
        let face = iface::check(p, scale_ids, rules)?;
        // VUID-VkPipelineShaderStageCreateInfo-module-08987 for full subgroups: a multiple in x
        let sg_size = subgroup.filter(|n| face.local == [*n, 1, 1] || rules.passes && *n > 0 && face.local[0] % n == 0);
        let mut consts: Vec<Val<D::F>> = vec![Val::Undef; m.bound as usize];
        let n = m.bound as usize;
        let (mut vars, mut labels, mut is_coop) = (vec![None; n], vec![0; n], vec![false; n]);
        let mut var_ids = Vec::new();
        let types: Vec<Option<Ty>> = (0..n).map(|t| p.types.get(&(t as Id)).cloned()).collect();
        let is_half = (0..n).map(|t| types[t].is_some() && float_bits(p, t as Id) == Ok(16)).collect();
        for (t, ty) in &p.types {
            if let Ty::Coop { scope, .. } = ty {
                if p.const_u32(*scope)? != 3 {
                    return Err(format!("cooperative matrix type %{t} whose scope is not Subgroup"));
                }
                is_coop[*t as usize] = true;
            }
        }
        for (k, i) in m.insts.iter().enumerate() {
            match i.op {
                op::LABEL => {
                    labels[i.w[0] as usize] = k;
                }
                op::VARIABLE => {
                    let Ty::Ptr { sc: s, t } = p.ty(i.w[0]) else { return Err("variable without pointer type".into()) };
                    if *s != i.w[2] || i.w.len() > 3 {
                        return Err(format!("OpVariable %{} with an initializer", i.w[1]));
                    }
                    vars[i.w[1] as usize] = Some((*s, *t, m.binding(i.w[1]).unwrap_or(NONE)));
                    var_ids.push(i.w[1]);
                }
                op::FUNCTION_CALL => return Err("OpFunctionCall is not supported".into()),
                op::DECORATE if i.w[1] == 6 => {
                    // ArrayStride: only tightly packed arrays
                    if let Some(Ty::RtArr { e } | Ty::Arr { e, .. }) = p.types.get(&i.w[0]) {
                        if size_of(p, *e)? != i.w[2] {
                            return Err(format!("array type %{} with a stride that is not its element size", i.w[0]));
                        }
                    }
                }
                _ => {}
            }
        }
        for (id, v) in &p.consts {
            let ins = m.inst(*id);
            if ins.op == op::SPEC_CONSTANT && m.spec_id(*id).is_some_and(|x| scale_ids.contains(&x)) {
                if !matches!(p.ty(ins.w[0]), Ty::Float { w: 32 }) {
                    return Err("the specialization constant for scale is not an fp32 number".into());
                }
                consts[*id as usize] = Val::F(scale);
            } else if is_coop[ins.w[0] as usize] {
                let (r, c, _) = coop_dims(p, ins.w[0])?;
                let (op::CONSTANT_COMPOSITE, Some(V::F(f))) = (ins.op, ins.w.get(2).and_then(|x| p.consts.get(x))) else {
                    return Err(format!("cooperative matrix constant %{id}"));
                };
                consts[*id as usize] = Val::M(Rc::new(Mat { m: r, n: c, e: vec![d.konst(*f); r * c] }));
            } else {
                consts[*id as usize] = conv(d, v)?;
            }
        }
        let start = *p.func_start.get(&m.entry_function()).ok_or("no entry function")?;
        if p.func_start.len() != 1 {
            return Err("more than one function".into());
        }
        if is_coop.contains(&true) && sg_size.is_none() {
            return Err(format!("cooperative matrices in a work group of {:?}, which is not one subgroup in x (subgroup size {subgroup:?}): {FULL}", face.local));
        }
        let has_membar = m.insts.iter().any(|i| i.op == op::MEMORY_BARRIER);
        let mut find = Findings::default();
        if d.undecided() {
            find.open();
        }
        Ok(Exec {
            m, p, d, bufs: HashMap::new(), ubos: HashMap::new(), find,
            cov: vec![false; m.insts.len()], consts, types, labels, loops: loops_of(m), is_coop, is_half, vars, var_ids, start, face, sg_size,
            wg: [0; 3], wg_no: 0, sh: HashMap::new(), iv: 0, coop_n: 0, coop_pc: Vec::new(),
            weak: false, has_membar, implicit: m.memory_model().1 == 1, groups: [0; 3], barriers: 0,
        })
    }

    /// Whether a memory scope covers the work group: Device, Workgroup, QueueFamily, and Subgroup
    /// if the work group is one.
    fn scope_ok(&self, s: u32) -> bool {
        matches!(s, 1 | 2 | 5) || s == 3 && self.one_sg()
    }

    /// The work group is one full subgroup.
    fn one_sg(&self) -> bool {
        self.sg_size == Some(self.face.local.iter().product())
    }

    fn ty(&self, t: Id) -> &Ty {
        self.types[t as usize].as_ref().unwrap_or(&Ty::Void)
    }

    /// (storage class, pointee type, binding) of a variable a pointer was made from.
    fn var(&self, id: Id) -> (u32, Id, u32) {
        self.vars[id as usize].expect("pointer to a variable")
    }

    fn at(&self, pc: usize) -> String {
        let i = &self.m.insts[pc];
        format!("{} at word {}", op_name(i.op).map_or_else(|| format!("opcode {}", i.op), String::from), i.word)
    }

    fn who(&self, a: Acc) -> String {
        if a.ag >= COOP {
            format!("{} ({})", if self.m.insts[a.pc as usize].op == op::COOPERATIVE_MATRIX_STORE_KHR { "coopMatStore" } else { "coopMatLoad" }, self.at(a.pc as usize))
        } else {
            format!("invocation {} ({})", a.ag, self.at(a.pc as usize))
        }
    }

    fn reset_shared(&mut self) -> R<()> {
        self.sh.clear();
        let bad = self.d.bad(Bad::Unwritten);
        for id in &self.var_ids {
            let (s, t, _) = self.var(*id);
            if s != sc::WORKGROUP {
                continue;
            }
            let Ty::Arr { e, len } = self.p.ty(t) else { return Err(format!("shared variable %{id} is not an array")) };
            let len = self.p.const_u32(*len)?;
            let (comps, scalar) = match self.p.ty(*e) {
                Ty::Vec { e, n } => (*n, self.p.ty(*e)),
                x => (1, x),
            };
            let half = matches!(scalar, Ty::Float { w: 16 });
            let float = match scalar {
                Ty::Float { w: 16 | 32 } => true,
                Ty::Int { w: 32, .. } => false,
                x => return Err(format!("shared array of {x:?}")),
            };
            let ty = if half { ["float16_t", "f16vec"] } else if float { ["float", "vec"] } else { ["uint", "uvec"] };
            let ty = if comps == 1 { ty[0].to_string() } else { format!("{}{comps}", ty[1]) };
            let n = (len * comps) as usize;
            self.sh.insert(*id, Shared {
                name: format!("shared {ty}[{len}] %{id}"), comps, len, float, half,
                words: vec![Val::H2(bad, bad); n],
                cells: vec![Cell { w: NO_ACC, r1: NO_ACC, r2: NO_ACC }; n],
                mask: vec![0; n],
            });
        }
        Ok(())
    }

    /// Run one work group.
    pub fn run_wg(&mut self, wg: [u32; 3]) -> R<()> {
        self.wg = wg;
        self.wg_no += 1;
        (self.iv, self.coop_n, self.weak) = (0, 0, false);
        self.coop_pc.clear();
        self.reset_shared()?;
        let l = self.face.local;
        let n = l[0] * l[1] * l[2];
        let place = lanes(n as usize);
        let size = self.sg_size.unwrap_or(n);
        let mut invs: Vec<Inv<D::F>> = Vec::with_capacity(n as usize);
        // By subgroup, and in each by LocalInvocationIndex
        let mut order: Vec<u32> = (0..n).collect();
        order.sort_by_key(|&i| place[i as usize] as u32 / size);
        for i in order {
            let (sg, lane) = (place[i as usize] as u32 / size, place[i as usize] as u32 % size);
            let full = self.sg_size.is_some();
            let lid = [i % l[0], i / l[0] % l[1], i / l[0] / l[1]];
            let mut vars = HashMap::new();
            for id in &self.var_ids {
                let (s, t, _) = self.var(*id);
                match s {
                    sc::INPUT => {
                        let b = self.m.builtin(*id).ok_or("input variable without BuiltIn")?;
                        let v3 = |x: [u32; 3]| Val::C(Rc::new(x.iter().map(|x| Val::I(*x)).collect()));
                        let v = match b {
                            26 => v3(wg),
                            27 => v3(lid),
                            28 => v3([wg[0] * l[0] + lid[0], wg[1] * l[1] + lid[1], wg[2] * l[2] + lid[2]]),
                            41 if full => Val::I(lane),
                            36 if full => Val::I(size),
                            38 if full => Val::I(n / size),
                            40 if full => Val::I(sg),
                            24 if self.groups[0] > 0 => v3(self.groups),
                            29 => Val::I(i),
                            36..=41 => return Err(format!("built-in {b} about the subgroup: only supported if {FULL}")),
                            _ => return Err(format!("built-in {b} is not supported")),
                        };
                        vars.insert(*id, v);
                    }
                    sc::FUNCTION | sc::PRIVATE => {
                        vars.insert(*id, blank(self.p, t)?);
                    }
                    sc::WORKGROUP | sc::STORAGE_BUFFER | sc::UNIFORM => {}
                    s => return Err(format!("storage class {s} is not supported")),
                }
            }
            invs.push(Inv { me: i, lane: lane as usize, env: self.consts.clone(), pc: self.start, prev: 0, cur: 0, vars, iter: vec![0; self.loops.len()], done: false });
        }
        // Each subgroup by itself up to a barrier of the work group, where they meet.
        let mut left = MAX_GROUP_OPS;
        loop {
            for invs in invs.chunks_mut(size as usize) {
                loop {
                    for inv in invs.iter_mut().filter(|v| !v.done) {
                        self.run_inv(inv, inv.me)?;
                    }
                    self.together(invs)?;
                    if invs[0].done || self.m.insts[invs[0].pc].op == op::CONTROL_BARRIER {
                        break;
                    }
                    left = left.checked_sub(1).ok_or_else(|| format!("work group {wg:?} does not end within {MAX_GROUP_OPS} barriers and group operations"))?;
                    self.group_op(invs)?;
                }
            }
            self.together(&invs)?;
            if invs[0].done {
                return Ok(());
            }
            left = left.checked_sub(1).ok_or_else(|| format!("work group {wg:?} does not end within {MAX_GROUP_OPS} barriers and group operations"))?;
            self.group_op(&mut invs)?;
        }
    }

    /// All of them are at the same instruction, in the same iteration of the loops around it.
    fn together(&mut self, invs: &[Inv<D::F>]) -> R<()> {
        let (wg, one) = (self.wg, &invs[0]);
        let msg = if let Some(v) = invs.iter().find(|v| (v.pc, v.done) != (one.pc, one.done)) {
            let show = |v: &Inv<D::F>| if v.done { "has returned".to_string() } else { format!("is at {}", self.at(v.pc)) };
            format!("control flow is not uniform in work group {wg:?}: invocation {} {}, invocation {} {}", one.me, show(one), v.me, show(v))
        } else if one.done {
            return Ok(());
        } else {
            let around = self.loops.iter().enumerate().filter(|(_, l)| l.body.contains(&one.cur));
            let Some((k, l, v)) = around.filter_map(|(k, l)| Some((k, l, invs.iter().find(|v| v.iter[k] != one.iter[k])?))).next() else { return Ok(()) };
            format!(
                "control flow is not uniform in work group {wg:?}: {} is reached by invocation {} in iteration {} and by invocation {} in iteration {} of the loop %{}",
                self.at(one.pc), one.me, one.iter[k], v.me, v.iter[k], l.header
            )
        };
        self.find.race.add(|| msg.clone());
        Err(msg)
    }

    /// Execute until the next group operation (pc stays on it) or the return.
    fn run_inv(&mut self, inv: &mut Inv<D::F>, me: u32) -> R<()> {
        for _ in 0..MAX_STEPS {
            let pc = inv.pc;
            let m = self.m;
            let i = &m.insts[pc];
            self.cov[pc] = true;
            let w = &i.w;
            match i.op {
                op::FUNCTION | op::VARIABLE | op::SELECTION_MERGE | op::LOOP_MERGE | op::NOP | op::LINE | op::NO_LINE
                | op::MEMORY_BARRIER | op::NAME => {}
                op::LABEL => {
                    inv.prev = inv.cur;
                    inv.cur = w[0];
                    for (n, l) in inv.iter.iter_mut().zip(&self.loops) {
                        if l.header == inv.cur {
                            *n = if l.body.contains(&inv.prev) { *n + 1 } else { 0 };
                        }
                    }
                    // Phis read their operands before any of them is written.
                    let mut k = pc + 1;
                    let mut new = Vec::new();
                    while m.insts[k].op == op::PHI {
                        let pw = &m.insts[k].w;
                        let v = pw[2..].chunks(2).find(|c| c[1] == inv.prev)
                            .ok_or_else(|| format!("OpPhi %{} without the edge from %{}", pw[1], inv.prev))?[0];
                        self.relaxed(pw[1], &inv.env[v as usize], &[v], &inv.env, k)?;
                        new.push((pw[1], inv.env[v as usize].clone()));
                        self.cov[k] = true;
                        k += 1;
                    }
                    for (id, v) in new {
                        inv.env[id as usize] = v;
                    }
                    inv.pc = k;
                    continue;
                }
                op::BRANCH => {
                    inv.pc = self.labels[w[0] as usize];
                    continue;
                }
                op::BRANCH_CONDITIONAL => {
                    let Val::B(c) = inv.env[w[0] as usize] else { return Err(format!("branch on an undefined value, {}", self.at(pc))) };
                    inv.pc = self.labels[w[if c { 1 } else { 2 }] as usize];
                    continue;
                }
                op::SWITCH => {
                    let Val::I(s) = inv.env[w[0] as usize] else { return Err("switch on an undefined value".into()) };
                    let t = w[2..].chunks(2).find(|c| c[0] == s).map(|c| c[1]).unwrap_or(w[1]);
                    inv.pc = self.labels[t as usize];
                    continue;
                }
                op::RETURN => {
                    inv.done = true;
                    return Ok(());
                }
                op::CONTROL_BARRIER | op::GROUP_NON_UNIFORM_ANY | op::GROUP_NON_UNIFORM_ALL | GROUP_BROADCAST..=GROUP_LAST | op::COOPERATIVE_MATRIX_LOAD_KHR
                | op::COOPERATIVE_MATRIX_STORE_KHR | op::COOPERATIVE_MATRIX_MUL_ADD_KHR => return Ok(()),
                op::ACCESS_CHAIN | op::IN_BOUNDS_ACCESS_CHAIN => {
                    let Ty::Ptr { t, .. } = *self.ty(w[0]) else { return Err("access chain type".into()) };
                    let mut q = self.ptr(inv, w[2])?;
                    for x in &w[3..] {
                        let Val::I(k) = inv.env[*x as usize] else { return Err(format!("undefined index, {}", self.at(pc))) };
                        if q.n as usize == q.path.len() {
                            return Err("access chain too deep".into());
                        }
                        q.path[q.n as usize] = k;
                        q.n += 1;
                    }
                    q.ty = t;
                    inv.env[w[1] as usize] = Val::P(q);
                }
                op::LOAD => {
                    let q = self.ptr(inv, w[2])?;
                    let v = self.load(inv, q, pc, me, self.synced(&w[3..], false)?)?;
                    inv.env[w[1] as usize] = v;
                }
                op::STORE => {
                    let q = self.ptr(inv, w[0])?;
                    let v = inv.env[w[1] as usize].clone();
                    let ok = self.synced(&w[2..], true)?;
                    self.store(inv, q, v, pc, me, ok)?;
                }
                _ => {
                    let Some(rt) = i.result_type() else { return Err(format!("unsupported instruction {}", self.at(pc))) };
                    if self.is_coop[rt as usize] && !matches!(i.op, op::PHI | op::COPY_OBJECT) {
                        return Ok(());
                    }
                    let v = self.pure(i, &inv.env).map_err(|e| format!("{e}, {}", self.at(pc)))?;
                    let from = match i.op {
                        op::EXT_INST => &w[4..],
                        op::COMPOSITE_EXTRACT => &w[2..3],
                        op::VECTOR_SHUFFLE => &w[2..4],
                        _ => &w[2..],
                    };
                    self.relaxed(w[1], &v, from, &inv.env, pc)?;
                    inv.env[w[1] as usize] = v;
                }
            }
            inv.pc += 1;
        }
        Err(format!("invocation {me} of work group {:?} does not end within {MAX_STEPS} instructions, {}", self.wg, self.at(inv.pc)))
    }

    fn ptr(&self, inv: &Inv<D::F>, id: Id) -> R<Ptr> {
        if let Some((_, t, _)) = self.vars[id as usize] {
            return Ok(Ptr { var: id, ty: t, n: 0, path: [0; 3] });
        }
        match &inv.env[id as usize] {
            Val::P(q) => Ok(*q),
            _ => Err(format!("%{id} is not a pointer")),
        }
    }

    /// Whether memory operands give NonPrivatePointer and availability (write) or visibility
    /// (read) at a scope that covers the work group.
    fn synced(&self, ops: &[u32], write: bool) -> R<bool> {
        let Some(&mask) = ops.first() else { return Ok(self.implicit) };
        // Nontemporal, MakePointerAvailable, MakePointerVisible, NonPrivatePointer
        if mask & !0x3c != 0 {
            return Err(format!("memory operands {mask:#x}"));
        }
        let mut k = 1;
        let mut ok = mask & 0x20 != 0;
        let mut need = false;
        for (bit, for_write) in [(8, true), (0x10, false)] {
            if mask & bit != 0 {
                let s = self.p.const_u32(*ops.get(k).ok_or("memory operand without scope")?)?;
                k += 1;
                need |= for_write == write && self.scope_ok(s);
            }
        }
        ok &= need;
        Ok(ok || self.implicit)
    }

    // ---- memory ----

    fn load(&mut self, inv: &Inv<D::F>, q: Ptr, pc: usize, me: u32, ok: bool) -> R<Val<D::F>> {
        let (s, _, binding) = self.var(q.var);
        let path = &q.path[..q.n as usize];
        match s {
            sc::FUNCTION | sc::PRIVATE | sc::INPUT => {
                let mut v = &inv.vars[&q.var];
                for &k in path {
                    let Val::C(xs) = v else { return Err(ELEMENT.into()) };
                    if k as usize >= xs.len() {
                        return Err(self.private_oob(k, xs.len(), pc, me));
                    }
                    v = &xs[k as usize];
                }
                Ok(v.clone())
            }
            sc::UNIFORM => {
                let u = self.ubos.get(&binding).ok_or_else(|| format!("uniform buffer {binding} is not bound"))?;
                if let ([0], Ty::Vec { n, .. }) = (path, self.p.ty(q.ty)) {
                    let at = self.face.offset[&q.var] as usize / 4;
                    let v = u.get(at..at + *n as usize).ok_or_else(|| format!("read past the end of uniform buffer {binding}"))?;
                    return Ok(Val::C(Rc::new(v.iter().map(|x| Val::I(*x)).collect())));
                }
                let i = match path {
                    [0] if matches!(self.p.ty(q.ty), Ty::Int { .. }) => 0,
                    [0, i] => *i,
                    _ => return Err("uniform access".into()),
                };
                let byte = self.face.offset[&q.var] as u64 + 4 * i as u64;
                if byte % 4 != 0 || byte / 4 >= u.len() as u64 {
                    let msg = format!("read of byte {byte} of uniform buffer {binding}, {} bytes, {}, invocation {me} of work group {:?}", 4 * u.len(), self.at(pc), self.wg);
                    self.find.bounds.add(|| msg.clone());
                    return Err(msg);
                }
                Ok(Val::I(u[byte as usize / 4]))
            }
            sc::WORKGROUP => {
                let sh = &self.sh[&q.var];
                let (c0, n) = match path {
                    [_] => (0, sh.comps),
                    [_, c] if *c < sh.comps => (*c, 1),
                    _ => return Err("shared access".into()),
                };
                let (idx, vec, float) = (path[0], path.len() == 1 && sh.comps > 1, sh.float);
                if idx >= sh.len {
                    let msg = format!("{} of {} element {idx}, length {}, invocation {me} of work group {:?}", self.at(pc), sh.name, sh.len, self.wg);
                    self.find.bounds.add(|| msg);
                }
                let base = idx as u64 * sh.comps as u64 + c0 as u64;
                let mut out = Vec::with_capacity(n as usize);
                for k in 0..n as u64 {
                    let x = self.sh_read(q.var, base + k, 3, me, pc, ok);
                    out.push(if float { Val::F(self.as_f32(&x)?) } else { x });
                }
                Ok(if vec { Val::C(Rc::new(out)) } else { out.pop().unwrap() })
            }
            sc::STORAGE_BUFFER => {
                let (first, n, vec) = self.buf_range(q, false)?;
                let mut out = Vec::with_capacity(n as usize);
                for k in 0..n as u64 {
                    out.push(Val::F(self.buf_read(binding, first + k, pc, me)?));
                }
                Ok(if vec { Val::C(Rc::new(out)) } else { out.pop().unwrap() })
            }
            _ => Err(format!("load from storage class {s}")),
        }
    }

    fn store(&mut self, inv: &mut Inv<D::F>, q: Ptr, v: Val<D::F>, pc: usize, me: u32, ok: bool) -> R<()> {
        let (s, _, binding) = self.var(q.var);
        let path = &q.path[..q.n as usize];
        match s {
            sc::FUNCTION | sc::PRIVATE => {
                let mut t = inv.vars.get_mut(&q.var).unwrap();
                for &k in path {
                    let Val::C(xs) = t else { return Err(ELEMENT.into()) };
                    if k as usize >= xs.len() {
                        return Err(self.private_oob(k, xs.len(), pc, me));
                    }
                    t = &mut Rc::make_mut(xs)[k as usize];
                }
                *t = v;
                Ok(())
            }
            sc::WORKGROUP => {
                let sh = &self.sh[&q.var];
                let (c0, n) = match path {
                    [_] => (0, sh.comps),
                    [_, c] if *c < sh.comps => (*c, 1),
                    _ => return Err("shared access".into()),
                };
                let (idx, float) = (path[0], sh.float);
                if idx >= sh.len {
                    let msg = format!("{} to {} element {idx}, length {}, invocation {me} of work group {:?}", self.at(pc), sh.name, sh.len, self.wg);
                    self.find.bounds.add(|| msg);
                }
                let base = idx as u64 * sh.comps as u64 + c0 as u64;
                let vs = match v {
                    Val::C(xs) => (*xs).clone(),
                    x => vec![x],
                };
                if vs.len() != n as usize {
                    return Err("store of a value of another size".into());
                }
                for (k, x) in vs.into_iter().enumerate() {
                    let x = match (float, x) {
                        (true, Val::F(f)) => Val::W(f),
                        (false, x @ (Val::I(_) | Val::H2(..) | Val::W(_))) => x,
                        (_, x) => return Err(format!("store of {x:?} to shared memory")),
                    };
                    if self.sh_touch(q.var, base + k as u64, 3, true, me, pc, ok) {
                        self.sh.get_mut(&q.var).unwrap().words[(base + k as u64) as usize] = x;
                    }
                }
                Ok(())
            }
            sc::STORAGE_BUFFER => {
                let (first, n, _) = self.buf_range(q, true)?;
                let vs = match v {
                    Val::C(xs) => (*xs).clone(),
                    x => vec![x],
                };
                if vs.len() != n as usize {
                    return Err("store of a value of another size".into());
                }
                for (k, x) in vs.into_iter().enumerate() {
                    let Val::F(f) = x else { return Err("store of a non-float to a buffer".into()) };
                    self.buf_write(binding, first + k as u64, f, pc, me)?;
                }
                Ok(())
            }
            _ => Err(format!("store to storage class {s}")),
        }
    }

    fn private_oob(&mut self, k: u32, n: usize, pc: usize, me: u32) -> String {
        let msg = format!("index {k} into a private array of {n}, {}, invocation {me} of work group {:?}", self.at(pc), self.wg);
        self.find.bounds.add(|| msg.clone());
        msg
    }

    /// (first element, element count, is a vector) of a buffer pointer.
    fn buf_range(&self, q: Ptr, write: bool) -> R<(u64, u32, bool)> {
        let (_, t, _) = self.var(q.var);
        let off = self.buf_offset(q.var, write)? / 2;
        let Ty::Struct(ms) = self.ty(t) else { return Err("buffer block".into()) };
        let Ty::RtArr { e } = self.ty(ms[0]) else { return Err("buffer without a runtime array".into()) };
        let lanes = match self.ty(*e) {
            Ty::Vec { n, e } if matches!(self.ty(*e), Ty::Float { w: 16 }) => *n,
            Ty::Float { w: 16 } => 1,
            x => return Err(format!("buffer of {x:?}")),
        };
        match &q.path[..q.n as usize] {
            [0, i] => Ok((off + *i as u64 * lanes as u64, lanes, lanes > 1)),
            [0, _, c] if *c >= lanes => Err(format!("component {c} of a buffer vector of {lanes}")),
            [0, i, c] => Ok((off + *i as u64 * lanes as u64 + *c as u64, 1, false)),
            _ => Err("buffer access".into()),
        }
    }

    /// Byte offset of the array in a storage buffer; an error if the declaration forbids the access.
    fn buf_offset(&self, var: Id, write: bool) -> R<u64> {
        let (set, what) = if write { (&self.face.no_write, "written") } else { (&self.face.no_read, "read") };
        if set.contains(&var) {
            return Err(format!("buffer %{var} is declared not to be {what}, and is"));
        }
        match self.face.offset[&var] {
            o if o % 2 == 0 => Ok(o as u64),
            o => Err(format!("buffer %{var} at the odd offset {o}")),
        }
    }

    fn agent(&self, me: u32) -> String {
        if me >= COOP { "coopmat access".into() } else { format!("invocation {me}") }
    }

    fn buf_read(&mut self, b: u32, i: u64, pc: usize, me: u32) -> R<D::F> {
        let buf = self.bufs.get(&b).ok_or_else(|| format!("buffer {b} is not bound"))?;
        if buf.writes > 0 {
            return Err(format!("{} is read and written in one dispatch", buf.name));
        }
        if i >= buf.data.len() as u64 {
            let msg = format!("read of {}[{i}], {} elements, {}, {} of work group {:?}", buf.name, buf.data.len(), self.at(pc), self.agent(me), self.wg);
            self.find.bounds.add(|| msg);
            return Ok(self.d.bad(Bad::Oob));
        }
        if !buf.init[i as usize] {
            let msg = format!("read of {}[{i}], which no invocation of the pack pass wrote, {}, {} of work group {:?}", buf.name, self.at(pc), self.agent(me), self.wg);
            self.find.cover.add(|| msg);
        }
        Ok(buf.data[i as usize])
    }

    fn buf_write(&mut self, b: u32, i: u64, v: D::F, pc: usize, me: u32) -> R<()> {
        let at = self.at(pc);
        let ag = self.agent(me);
        let buf = self.bufs.get_mut(&b).ok_or_else(|| format!("buffer {b} is not bound"))?;
        buf.writes += 1;
        if buf.input {
            let (msg, wg) = (format!("{}[{i}] is an input and is written, {at}, {ag}", buf.name), self.wg);
            self.find.cover.add(|| format!("{msg} of work group {wg:?}"));
        }
        if i >= buf.data.len() as u64 {
            let (msg, wg) = (format!("write of {}[{i}], {} elements, {at}, {ag}", buf.name, buf.data.len()), self.wg);
            self.find.bounds.add(|| format!("{msg} of work group {wg:?}"));
            return Ok(());
        }
        let k = i as usize;
        if buf.by[k] != 0 {
            let same = buf.by[k] == self.wg_no;
            let msg = format!("{}[{i}] is written twice, the second time by {at}, {ag} of work group {:?} (first by {})", buf.name, self.wg, if same { "the same work group" } else { "another work group" });
            if !same {
                // No barrier orders two work groups of a dispatch.
                self.find.race.add(|| msg.clone());
            }
            self.find.cover.add(|| msg);
        }
        buf.by[k] = self.wg_no;
        buf.init[k] = true;
        buf.data[k] = v;
        Ok(())
    }

    /// Record an access to a shared word (halves `mask`); false when it is out of bounds
    /// (reported by the caller).
    #[allow(clippy::too_many_arguments)]
    fn sh_touch(&mut self, var: Id, i: u64, mask: u8, write: bool, me: u32, pc: usize, ok: bool) -> bool {
        let sh = self.sh.get_mut(&var).unwrap();
        if i >= sh.words.len() as u64 {
            return false;
        }
        let k = i as usize;
        let c = sh.cells[k];
        let now = Acc { iv: self.iv, ag: me, pc: pc as u32, ok };
        let mut hit = None;
        for (o, o_write) in [(c.w, true), (c.r1, false), (c.r2, false)] {
            if o.iv == NONE || o.ag == me || !(write || o_write) {
                continue;
            }
            if o.iv == now.iv {
                hit = Some((o, o_write, true));
                break;
            }
            // Ordered by a barrier. A read before a write needs no availability.
            if (o_write && !o.ok) || (!(write && o_write) && !write && !ok) {
                hit = Some((o, o_write, false));
            }
        }
        if write {
            sh.cells[k].w = now;
            sh.mask[k] |= mask;
        } else if c.r1.iv != now.iv {
            sh.cells[k].r1 = now;
            sh.cells[k].r2 = NO_ACC;
        } else if c.r1.ag != me {
            sh.cells[k].r2 = now;
        }
        if let Some((o, ow, same)) = hit {
            let (name, comps) = (sh.name.clone(), sh.comps as u64);
            let kind = |w: bool| if w { "write" } else { "read" };
            let msg = format!(
                "{name} element {} word {}: {} by {} and {} by {} {}, work group {:?}",
                i / comps, i % comps, kind(ow), self.who(o), kind(write), self.who(now),
                if same { format!("in the same barrier interval ({})", now.iv) } else { "without availability / visibility operands".into() },
                self.wg
            );
            if same && self.weak && self.has_membar {
                self.find.race_unknown.add(|| msg);
            } else {
                self.find.race.add(|| msg);
            }
        }
        true
    }

    /// Read a shared word; `mask`: the halves used.
    fn sh_read(&mut self, var: Id, i: u64, mask: u8, me: u32, pc: usize, ok: bool) -> Val<D::F> {
        if !self.sh_touch(var, i, mask, false, me, pc, ok) {
            let b = self.d.bad(Bad::Oob);
            return Val::H2(b, b);
        }
        let sh = &self.sh[&var];
        if sh.mask[i as usize] & mask != mask {
            let msg = format!("{} element {} word {} is read before anything wrote it, {}, {} of work group {:?}", sh.name, i / sh.comps as u64, i % sh.comps as u64, self.at(pc), self.agent(me), self.wg);
            self.find.race.add(|| msg);
        }
        sh.words[i as usize].clone()
    }

    fn halves(&mut self, x: &Val<D::F>) -> R<(D::F, D::F)> {
        Ok(match x {
            Val::H2(a, b) => (*a, *b),
            Val::W(f) => self.d.split(*f),
            Val::I(b) => {
                let h = |b: u32| crate::value::f16_value(b as u16);
                (self.d.konst(h(*b)), self.d.konst(h(*b >> 16)))
            }
            x => return Err(format!("{x:?} as two halves")),
        })
    }

    fn as_f32(&mut self, x: &Val<D::F>) -> R<D::F> {
        Ok(match x {
            Val::W(f) | Val::F(f) => *f,
            Val::H2(a, b) => self.d.join(*a, *b),
            Val::I(b) => self.d.konst(f32::from_bits(*b) as f64),
            x => return Err(format!("{x:?} as fp32")),
        })
    }

    // ---- group operations ----

    fn group_op(&mut self, invs: &mut [Inv<D::F>]) -> R<()> {
        let pc = invs[0].pc;
        let m = self.m;
        let i = &m.insts[pc];
        let w = &i.w;
        // Operands every invocation must agree on.
        let same: Vec<Id> = match i.op {
            op::CONTROL_BARRIER | op::GROUP_NON_UNIFORM_ANY | op::GROUP_NON_UNIFORM_ALL | GROUP_BROADCAST..=GROUP_LAST => vec![],
            op::COOPERATIVE_MATRIX_LOAD_KHR => w[2..].iter().take(3).copied().collect(),
            op::COOPERATIVE_MATRIX_STORE_KHR => w.iter().take(4).copied().collect(),
            op::COOPERATIVE_MATRIX_MUL_ADD_KHR => w[2..5].to_vec(),
            _ => w[2..].to_vec(),
        };
        for id in same {
            if self.vars[id as usize].is_some() {
                continue;
            }
            for k in 1..invs.len() {
                let (x, y) = (&invs[0].env[id as usize], &invs[k].env[id as usize]);
                let eq = match (x, y) {
                    (Val::M(a), Val::M(b)) => Rc::ptr_eq(a, b) || a == b,
                    _ => x == y,
                };
                if !eq {
                    let msg = format!("operand %{id} of {} differs between invocations {} and {} of work group {:?}", self.at(pc), invs[0].me, invs[k].me, self.wg);
                    self.find.race.add(|| msg.clone());
                    return Err(msg);
                }
            }
        }
        match i.op {
            op::CONTROL_BARRIER => {
                let (ex, ms, sem) = (self.p.const_u32(w[0])?, self.p.const_u32(w[1])?, self.p.const_u32(w[2])?);
                if ex == 3 && !self.one_sg() {
                    return Err(format!("a barrier of the subgroup in a work group of several: use barrier(), {}", self.at(pc)));
                }
                if !matches!(ex, 2 | 3) {
                    return Err(format!("execution scope {ex}, {}", self.at(pc)));
                }
                // Acquire .. SequentiallyConsistent, the storage classes, MakeAvailable, MakeVisible
                if sem & !0x6fde != 0 {
                    return Err(format!("memory semantics {sem:#x}, {}", self.at(pc)));
                }
                self.barriers += 1;
                if self.scope_ok(ms) && (sem & 0x18 != 0 || sem & 6 == 6) && sem & 0x100 != 0 {
                    self.iv += 1;
                } else {
                    self.weak = true;
                }
            }
            op::GROUP_NON_UNIFORM_ANY | op::GROUP_NON_UNIFORM_ALL => {
                if self.p.const_u32(w[2])? != 3 || self.sg_size.is_none() {
                    return Err(format!("scope of {}", self.at(pc)));
                }
                let (mut any, mut all) = (false, true);
                for v in invs.iter() {
                    let Val::B(b) = v.env[w[3] as usize] else { return Err("subgroup vote on an undefined value".into()) };
                    any |= b;
                    all &= b;
                }
                let r = if i.op == op::GROUP_NON_UNIFORM_ANY { any } else { all };
                invs.iter_mut().for_each(|v| v.env[w[1] as usize] = Val::B(r));
            }
            GROUP_FIRST..=GROUP_LAST => self.reduce(i, invs).map_err(|e| format!("{e}, {}", self.at(pc)))?,
            GROUP_BROADCAST..GROUP_FIRST => self.shuffle(i, invs).map_err(|e| format!("{e}, {}", self.at(pc)))?,
            op::COOPERATIVE_MATRIX_LOAD_KHR => {
                let q = self.ptr(&invs[0], w[2])?;
                let (r, c, bits) = coop_dims(self.p, w[0])?;
                let f = self.footprint(&invs[0].env, q, (r, c, bits), w[3], w.get(4), pc, false)?;
                let ok = self.synced(w.get(5..).unwrap_or(&[]), false)?;
                let me = self.instance(pc);
                let (s, _, binding) = self.var(q.var);
                let mut e = Vec::with_capacity(r * c);
                let mut oob = Vec::new();
                for byte in f {
                    e.push(if s == sc::STORAGE_BUFFER {
                        if bits != 16 {
                            return Err("fp32 matrix from an fp16 buffer".into());
                        }
                        self.buf_read(binding, byte / 2, pc, me)?
                    } else {
                        if byte / 4 >= self.sh[&q.var].words.len() as u64 {
                            oob.push(byte);
                        }
                        let half = (byte / 2 % 2) as u8;
                        let x = self.sh_read(q.var, byte / 4, if bits == 16 { 1 << half } else { 3 }, me, pc, ok);
                        if bits == 16 {
                            let h = self.halves(&x)?;
                            if half == 0 { h.0 } else { h.1 }
                        } else {
                            self.as_f32(&x)?
                        }
                    });
                }
                self.coop_oob(q, &oob, pc);
                let v = Val::M(Rc::new(Mat { m: r, n: c, e }));
                invs.iter_mut().for_each(|x| x.env[w[1] as usize] = v.clone());
            }
            op::COOPERATIVE_MATRIX_STORE_KHR => {
                let q = self.ptr(&invs[0], w[0])?;
                let Val::M(mat) = invs[0].env[w[1] as usize].clone() else { return Err("coopMatStore of an undefined matrix".into()) };
                let ot = self.m.inst(w[1]).result_type().ok_or("matrix without a type")?;
                let (r, c, bits) = coop_dims(self.p, ot)?;
                let f = self.footprint(&invs[0].env, q, (r, c, bits), w[2], w.get(3), pc, true)?;
                let ok = self.synced(w.get(4..).unwrap_or(&[]), true)?;
                let me = self.instance(pc);
                let (s, _, binding) = self.var(q.var);
                let mut oob = Vec::new();
                for (byte, x) in f.into_iter().zip(&mat.e) {
                    if s == sc::STORAGE_BUFFER {
                        if bits != 16 {
                            return Err("fp32 matrix to an fp16 buffer".into());
                        }
                        self.buf_write(binding, byte / 2, *x, pc, me)?;
                        continue;
                    }
                    let (wi, half) = (byte / 4, (byte / 2 % 2) as u8);
                    if !self.sh_touch(q.var, wi, if bits == 16 { 1 << half } else { 3 }, true, me, pc, ok) {
                        oob.push(byte);
                        continue;
                    }
                    let new = if bits == 16 {
                        let old = self.sh[&q.var].words[wi as usize].clone();
                        let h = self.halves(&old)?;
                        if half == 0 { Val::H2(*x, h.1) } else { Val::H2(h.0, *x) }
                    } else {
                        Val::W(*x)
                    };
                    self.sh.get_mut(&q.var).unwrap().words[wi as usize] = new;
                }
                self.coop_oob(q, &oob, pc);
            }
            op::COOPERATIVE_MATRIX_MUL_ADD_KHR => {
                if w.get(5).is_some_and(|x| *x != 0) {
                    return Err("coopMatMulAdd with operands (saturating or signed)".into());
                }
                let g = |id: u32| match &invs[0].env[id as usize] {
                    Val::M(x) => Ok(x.clone()),
                    _ => Err(format!("%{id} is not a matrix")),
                };
                let (a, b, c) = (g(w[2])?, g(w[3])?, g(w[4])?);
                if a.n != b.m || c.m != a.m || c.n != b.n {
                    return Err("coopMatMulAdd shapes".into());
                }
                let mut e = self.d.muladd(&a.e, &b.e, &c.e, (a.m, a.n, b.n));
                if coop_dims(self.p, w[0])?.2 == 16 {
                    e.iter_mut().for_each(|x| *x = self.d.to16(*x));
                }
                let v = Val::M(Rc::new(Mat { m: a.m, n: b.n, e }));
                invs.iter_mut().for_each(|x| x.env[w[1] as usize] = v.clone());
            }
            _ => {
                let v = self.coop_arith(i, &invs[0].env).map_err(|e| format!("{e}, {}", self.at(pc)))?;
                invs.iter_mut().for_each(|x| x.env[w[1] as usize] = v.clone());
            }
        }
        if (GROUP_BROADCAST..=GROUP_LAST).contains(&i.op) {
            for v in invs.iter() {
                self.relaxed(w[1], &v.env[w[1] as usize], if i.op >= GROUP_FIRST { &w[4..5] } else { &w[3..4] }, &v.env, pc)?;
            }
        }
        invs.iter_mut().for_each(|v| v.pc += 1);
        Ok(())
    }

    /// Refuses an instruction with RelaxedPrecision whose result, or an operand in `from`, may lose bits.
    fn relaxed(&self, id: Id, v: &Val<D::F>, from: &[Id], env: &[Val<D::F>], pc: usize) -> R<()> {
        if !self.face.relaxed.contains(&id) {
            return Ok(());
        }
        let signed = |id: Id| {
            let t = self.m.inst(id).result_type().map(|t| self.ty(t));
            let t = if let Some(Ty::Vec { e, .. }) = t { Some(self.ty(*e)) } else { t };
            matches!(t, Some(Ty::Int { signed: true, .. }))
        };
        if fits16(v, signed(id)) && from.iter().all(|x| fits16(&env[*x as usize], signed(*x))) {
            return Ok(());
        }
        Err(format!("an integer with RelaxedPrecision that may not fit in 16 bits, {}", self.at(pc)))
    }

    /// A value of another invocation of the subgroup `invs`. Undefined if there is no such invocation.
    fn shuffle(&mut self, i: &Inst, invs: &mut [Inv<D::F>]) -> R<()> {
        let w = &i.w;
        if !matches!(i.op, GROUP_BROADCAST | GROUP_BROADCAST_FIRST | GROUP_SHUFFLE..=GROUP_SHUFFLE_DOWN) {
            return Err(format!("subgroup operation {} is not supported", i.op));
        }
        self.whole_subgroup(w[2])?;
        let mut values = vec![Val::Undef; invs.len()];
        for v in invs.iter() {
            values[v.lane] = v.env[w[3] as usize].clone();
        }
        let mut by = vec![0; invs.len()];
        if i.op != GROUP_BROADCAST_FIRST {
            for (v, by) in invs.iter().zip(&mut by) {
                let Val::I(x) = v.env[w[4] as usize] else { return Err("a shuffle by an undefined value".into()) };
                *by = x;
            }
            if i.op != GROUP_SHUFFLE && by.iter().any(|x| *x != by[0]) {
                return Err("the last operand is not the same in the whole subgroup".into());
            }
        }
        for (v, by) in invs.iter_mut().zip(by) {
            let me = v.lane as u32;
            let from = match i.op {
                GROUP_SHUFFLE_XOR => Some(me ^ by),
                GROUP_SHUFFLE_UP => me.checked_sub(by),
                GROUP_SHUFFLE_DOWN => me.checked_add(by),
                _ => Some(by),
            };
            v.env[w[1] as usize] = from.and_then(|k| values.get(k as usize)).cloned().unwrap_or(Val::Undef);
        }
        Ok(())
    }

    fn whole_subgroup(&self, scope: Id) -> R<()> {
        if self.sg_size.is_none() || self.p.const_u32(scope)? != 3 {
            return Err(format!("operations over the subgroup are only supported if {FULL}"));
        }
        Ok(())
    }

    /// Reductions and scans over the subgroup `invs` in the order of its lanes.
    fn reduce(&mut self, i: &Inst, invs: &mut [Inv<D::F>]) -> R<()> {
        let w = &i.w;
        self.whole_subgroup(w[2])?;
        let scan = w[3]; // 0 reduce, 1 inclusive scan, 2 exclusive scan
        if scan > 2 || w.len() != 5 {
            return Err("a reduction over clusters or a partition is not supported".into());
        }
        let start = match i.op {
            _ if scan != 2 => None,
            GROUP_F_ADD => Some(Val::F(self.d.konst(0.0))),
            GROUP_F_MAX => Some(Val::F(self.d.konst(f64::NEG_INFINITY))),
            GROUP_F_MIN => Some(Val::F(self.d.konst(f64::INFINITY))),
            GROUP_I_ADD | GROUP_U_MAX => Some(Val::I(0)),
            _ => return Err("this exclusive scan is not supported".into()),
        };
        let half = self.is_half[w[0] as usize];
        let mut values = vec![Val::Undef; invs.len()];
        for v in invs.iter() {
            values[v.lane] = v.env[w[4] as usize].clone();
        }
        let mut sum = values[0].clone();
        let mut sums = vec![sum.clone()];
        for x in &values[1..] {
            sum = lift2(&sum, x, &mut |x, y| Ok(match (i.op, x, y) {
                (GROUP_F_ADD, Val::F(x), Val::F(y)) => {
                    let r = self.d.add(*x, *y);
                    Val::F(if half { self.d.to16(r) } else { r })
                }
                (GROUP_F_MAX, Val::F(x), Val::F(y)) => Val::F(self.d.max(*x, *y)),
                (GROUP_F_MIN, Val::F(x), Val::F(y)) => Val::F(self.min(*x, *y)),
                (GROUP_I_ADD, Val::I(x), Val::I(y)) => Val::I(x.wrapping_add(*y)),
                (GROUP_U_MAX, Val::I(x), Val::I(y)) => Val::I(*x.max(y)),
                (GROUP_S_MAX, Val::I(x), Val::I(y)) => Val::I((*x as i32).max(*y as i32) as u32),
                (GROUP_U_MIN, Val::I(x), Val::I(y)) => Val::I(*x.min(y)),
                (GROUP_S_MIN, Val::I(x), Val::I(y)) => Val::I((*x as i32).min(*y as i32) as u32),
                _ => return Err("this reduction is not supported".into()),
            }))?;
            sums.push(sum.clone());
        }
        // a vector has the first value in each of its elements
        let start = start.map(|x| if let Val::C(xs) = &sum { Val::C(Rc::new(vec![x; xs.len()])) } else { x });
        for v in invs.iter_mut() {
            let k = v.lane;
            v.env[w[1] as usize] = match scan {
                0 => sum.clone(),
                1 => sums[k].clone(),
                _ => if k == 0 { start.clone().unwrap() } else { sums[k - 1].clone() },
            };
        }
        Ok(())
    }

    fn min(&mut self, x: D::F, y: D::F) -> D::F {
        let zero = self.d.konst(0.0);
        let (x, y) = (self.d.sub(zero, x), self.d.sub(zero, y));
        let m = self.d.max(x, y);
        self.d.sub(zero, m)
    }

    fn instance(&mut self, pc: usize) -> u32 {
        self.coop_n += 1;
        self.coop_pc.push(pc as u32);
        COOP + self.coop_n
    }

    fn coop_oob(&mut self, q: Ptr, oob: &[u64], pc: usize) {
        if let Some(b) = oob.first() {
            let sh = &self.sh[&q.var];
            let msg = format!("{} touches byte {b} of {}, {} bytes, work group {:?}", self.at(pc), sh.name, 4 * sh.words.len(), self.wg);
            self.find.bounds.add(|| msg);
        }
    }

    /// Byte address of every element, row-major by (row, column) of the matrix.
    #[allow(clippy::too_many_arguments)]
    fn footprint(&mut self, env: &[Val<D::F>], q: Ptr, (r, c, bits): (usize, usize, u32), layout: Id, stride: Option<&Id>, pc: usize, write: bool) -> R<Vec<u64>> {
        let layout = self.p.const_u32(layout)?;
        if layout > 1 {
            return Err(format!("cooperative matrix layout {layout}"));
        }
        let Some(Val::I(stride)) = stride.map(|s| &env[*s as usize]) else { return Err("coopmat access without a stride".into()) };
        let elt = size_of(self.p, q.ty)? as u64;
        let (s, _, _) = self.var(q.var);
        if s == sc::WORKGROUP && self.sh[&q.var].half {
            return Err("a cooperative matrix in a shared array of fp16: use uint or uvec4, with packFloat2x16".into());
        }
        let base = match (s, &q.path[..q.n as usize]) {
            (sc::WORKGROUP, [i]) => *i as u64 * elt,
            (sc::STORAGE_BUFFER, [0, i]) => self.buf_offset(q.var, write)? + *i as u64 * elt,
            _ => return Err("coopmat pointer".into()),
        };
        let (sb, cb) = (*stride as u64 * elt, bits as u64 / 8);
        let minor = if layout == 0 { c } else { r } as u64;
        let al = (minor * cb).min(16);
        if base % al != 0 || sb % al != 0 {
            let msg = format!("{}: pointer at byte {base}, stride {sb} bytes, must be aligned to {al} (VUID-RuntimeSpirv-OpCooperativeMatrixLoadKHR-08986), work group {:?}", self.at(pc), self.wg);
            self.find.bounds.add(|| msg);
        }
        let mut f = Vec::with_capacity(r * c);
        for i in 0..r as u64 {
            for j in 0..c as u64 {
                let (major, minor) = if layout == 0 { (i, j) } else { (j, i) };
                f.push(base + major * sb + minor * cb);
            }
        }
        Ok(f)
    }

    fn coop_arith(&mut self, i: &Inst, env: &[Val<D::F>]) -> R<Val<D::F>> {
        let (r, c, bits) = coop_dims(self.p, i.w[0])?;
        let mat = |id: u32| match &env[id as usize] {
            Val::M(x) if x.m == r && x.n == c => Ok(x.clone()),
            _ => Err(format!("%{id} is not a {r} x {c} matrix")),
        };
        let e = match i.op {
            op::F_CONVERT => {
                let x = mat(i.w[2])?;
                if bits == 16 { x.e.iter().map(|f| self.d.to16(*f)).collect() } else { x.e.clone() }
            }
            op::MATRIX_TIMES_SCALAR => {
                let x = mat(i.w[2])?;
                let Val::F(s) = env[i.w[3] as usize] else { return Err("matrix times an undefined scalar".into()) };
                x.e.iter().map(|f| self.d.mul(*f, s)).collect()
            }
            op::F_NEGATE => {
                let zero = self.d.konst(0.0);
                mat(i.w[2])?.e.iter().map(|f| self.d.sub(zero, *f)).collect()
            }
            op::F_ADD | op::F_SUB | op::F_MUL | op::F_DIV => {
                let (x, y) = (mat(i.w[2])?, mat(i.w[3])?);
                x.e.iter().zip(&y.e).map(|(a, b)| arith(self.d, i.op, *a, *b)).collect()
            }
            op::COMPOSITE_CONSTRUCT => {
                let Val::F(s) = env[i.w[2] as usize] else { return Err("matrix fill".into()) };
                vec![s; r * c]
            }
            _ => return Err("unsupported cooperative-matrix instruction".into()),
        };
        let e: Vec<D::F> = if bits == 16 && !matches!(i.op, op::F_CONVERT) { e.into_iter().map(|f| self.d.to16(f)).collect() } else { e };
        Ok(Val::M(Rc::new(Mat { m: r, n: c, e })))
    }

    // ---- instructions without side effects ----

    /// Every instruction that computes an fp16 number ends in `to16`; the others only copy numbers.
    fn pure(&mut self, i: &Inst, env: &[Val<D::F>]) -> R<Val<D::F>> {
        use op::*;
        let w = &i.w;
        let g = |k: usize| &env[w[k] as usize];
        let to16 = self.is_half[w[0] as usize];
        Ok(match i.op {
            UNDEF => Val::Undef,
            COOPERATIVE_MATRIX_LENGTH_KHR => return Err(ELEMENT.into()),
            COPY_OBJECT => g(2).clone(),
            COMPOSITE_EXTRACT => {
                let mut v = g(2);
                for &k in &w[3..] {
                    let Val::C(xs) = v else { return Err(ELEMENT.into()) };
                    v = xs.get(k as usize).ok_or("extract index")?;
                }
                v.clone()
            }
            COMPOSITE_CONSTRUCT => {
                let mut xs = Vec::with_capacity(4);
                for k in 2..w.len() {
                    match g(k) {
                        Val::C(ys) => xs.extend(ys.iter().cloned()),
                        x => xs.push(x.clone()),
                    }
                }
                Val::C(Rc::new(xs))
            }
            VECTOR_SHUFFLE => {
                let (Val::C(x), Val::C(y)) = (g(2), g(3)) else { return Err("shuffle of non-vectors".into()) };
                let xs = w[4..].iter().map(|&k| x.iter().chain(y.iter()).nth(k as usize).cloned().unwrap_or(Val::Undef)).collect();
                Val::C(Rc::new(xs))
            }
            COMPOSITE_INSERT => {
                fn put<F: Clone>(into: &mut Val<F>, x: &Val<F>, path: &[u32]) -> R<()> {
                    let Some((k, rest)) = path.split_first() else {
                        *into = x.clone();
                        return Ok(());
                    };
                    let Val::C(xs) = into else { return Err(ELEMENT.into()) };
                    put(Rc::make_mut(xs).get_mut(*k as usize).ok_or("insert index")?, x, rest)
                }
                let mut v = match g(3) {
                    Val::Undef => blank(self.p, w[0])?,
                    v => v.clone(),
                };
                put(&mut v, g(2), &w[4..])?;
                v
            }
            VECTOR_EXTRACT_DYNAMIC => {
                let (Val::C(xs), Val::I(k)) = (g(2), g(3)) else { return Err("extract from a non-vector".into()) };
                xs.get(*k as usize).ok_or("a component that the vector does not have")?.clone()
            }
            F_NEGATE => {
                let zero = self.d.konst(0.0);
                lift1(g(2), &mut |x| match x {
                    Val::F(f) => Ok(Val::F(self.d.sub(zero, *f))),
                    _ => Err("negation of a non-float".into()),
                })?
            }
            DOT => {
                let (Val::C(x), Val::C(y)) = (g(2), g(3)) else { return Err("dot of non-vectors".into()) };
                let mut sum = self.d.konst(0.0);
                for (x, y) in x.iter().zip(y.iter()) {
                    let (Val::F(x), Val::F(y)) = (x, y) else { return Err("dot of non-floats".into()) };
                    let p = self.d.mul(*x, *y);
                    sum = self.d.add(sum, p);
                }
                Val::F(if to16 { self.d.to16(sum) } else { sum })
            }
            ANY | ALL => {
                let Val::C(xs) = g(2) else { return Err("any or all of a non-vector".into()) };
                let xs = xs.iter().map(|x| if let Val::B(b) = x { Ok(*b) } else { Err("any or all of an undefined value".to_string()) }).collect::<R<Vec<bool>>>()?;
                Val::B(if i.op == ANY { xs.contains(&true) } else { !xs.contains(&false) })
            }
            BITCAST => self.bitcast(w[0], &g(2).clone())?,
            SELECT => match (g(2), g(3), g(4)) {
                (Val::B(c), x, y) => if *c { x.clone() } else { y.clone() },
                (Val::Undef, ..) => blank(self.p, w[0])?,
                (Val::C(c), Val::C(x), Val::C(y)) => {
                    let mut v = Vec::with_capacity(c.len());
                    for k in 0..c.len() {
                        let Val::B(b) = c[k] else { return Err("select on an undefined value".into()) };
                        v.push(if b { x[k].clone() } else { y[k].clone() });
                    }
                    Val::C(Rc::new(v))
                }
                _ => return Err("select operands".into()),
            },
            EXT_INST => {
                let n = w[3];
                let v = match n {
                    27 => lift1(g(4), &mut |x| match x { Val::F(f) => Ok(Val::F(self.d.exp(*f))), _ => Err("exp of a non-float".into()) })?,
                    50 => {
                        let p = lift2(g(4), g(5), &mut |x, y| match (x, y) {
                            (Val::F(x), Val::F(y)) => Ok(Val::F(self.d.mul(*x, *y))),
                            _ => Err("fma of non-floats".into()),
                        })?;
                        lift2(&p, g(6), &mut |x, y| match (x, y) {
                            (Val::F(x), Val::F(y)) => Ok(Val::F(self.d.add(*x, *y))),
                            _ => Err("fma of non-floats".into()),
                        })?
                    }
                    // FAbs, SAbs
                    4 | 5 => {
                        let zero = self.d.konst(0.0);
                        lift1(g(4), &mut |x| match x {
                            Val::F(f) if n == 4 => { let less = self.d.sub(zero, *f); Ok(Val::F(self.d.max(*f, less))) }
                            Val::I(k) if n == 5 => Ok(Val::I((*k as i32).wrapping_abs() as u32)),
                            _ => Err("abs of another operand".into()),
                        })?
                    }
                    // FClamp and NClamp, UClamp, SClamp: the smaller of the upper limit and the larger of the other two
                    43 | 44 | 45 | 81 => {
                        let (min, max) = match n { 44 => (38, 41), 45 => (39, 42), _ => (37, 40) };
                        let low = self.min_max(max, g(4), g(5))?;
                        self.min_max(min, &low, g(6))?
                    }
                    // FMix: x * (1 - a) + y * a
                    46 => {
                        let one = self.d.konst(1.0);
                        let rest = lift2(g(4), g(6), &mut |x, a| match (x, a) {
                            (Val::F(x), Val::F(a)) => { let b = self.d.sub(one, *a); Ok(Val::F(self.d.mul(*x, b))) }
                            _ => Err("mix of non-floats".into()),
                        })?;
                        let part = lift2(g(5), g(6), &mut |y, a| match (y, a) {
                            (Val::F(y), Val::F(a)) => Ok(Val::F(self.d.mul(*y, *a))),
                            _ => Err("mix of non-floats".into()),
                        })?;
                        lift2(&rest, &part, &mut |x, y| match (x, y) {
                            (Val::F(x), Val::F(y)) => Ok(Val::F(self.d.add(*x, *y))),
                            _ => Err("mix of non-floats".into()),
                        })?
                    }
                    // packHalf2x16, unpackHalf2x16
                    58 => {
                        let Val::C(xs) = g(4) else { return Err("packHalf2x16 of a non-vector".into()) };
                        let (Val::F(a), Val::F(b)) = (&xs[0], &xs[1]) else { return Err("packHalf2x16 of non-floats".into()) };
                        Val::H2(self.d.to16(*a), self.d.to16(*b))
                    }
                    62 => {
                        let h = self.halves(&g(4).clone())?;
                        Val::C(Rc::new(vec![Val::F(h.0), Val::F(h.1)]))
                    }
                    38 | 39 | 41 | 42 | 37 | 40 | 79 | 80 => self.min_max(n, g(4), g(5))?,
                    _ => return Err(format!("extended instruction {n} is not supported")),
                };
                if to16 { self.half(&v)? } else { v }
            }
            F_CONVERT => if to16 { self.half(g(2))? } else { g(2).clone() },
            F_ADD | F_SUB | F_MUL | F_DIV => {
                lift2(g(2), g(3), &mut |x, y| match (x, y) {
                    (Val::F(x), Val::F(y)) => {
                        let r = arith(self.d, i.op, *x, *y);
                        Ok(Val::F(if to16 { self.d.to16(r) } else { r }))
                    }
                    _ => Err("float arithmetic on other operands".into()),
                })?
            }
            VECTOR_TIMES_SCALAR => {
                let Val::F(s) = g(3) else { return Err("vector times a non-float".into()) };
                lift1(g(2), &mut |x| match x {
                    Val::F(x) => {
                        let r = self.d.mul(*x, *s);
                        Ok(Val::F(if to16 { self.d.to16(r) } else { r }))
                    }
                    _ => Err("vector times scalar operands".into()),
                })?
            }
            F_ORD_EQUAL | F_ORD_NOT_EQUAL | F_UNORD_NOT_EQUAL | F_ORD_LESS_THAN | F_ORD_GREATER_THAN | F_ORD_LESS_THAN_EQUAL | F_ORD_GREATER_THAN_EQUAL => {
                let v = lift2(g(2), g(3), &mut |x, y| match (x, y) {
                    (Val::F(x), Val::F(y)) => {
                        let c = self.d.cmp(*x, *y);
                        Ok(Val::B(match i.op {
                            F_ORD_EQUAL => c == Some(Ordering::Equal),
                            F_ORD_NOT_EQUAL => matches!(c, Some(Ordering::Less | Ordering::Greater)),
                            F_UNORD_NOT_EQUAL => c != Some(Ordering::Equal),
                            F_ORD_LESS_THAN => c == Some(Ordering::Less),
                            F_ORD_GREATER_THAN => c == Some(Ordering::Greater),
                            F_ORD_LESS_THAN_EQUAL => matches!(c, Some(Ordering::Less | Ordering::Equal)),
                            _ => matches!(c, Some(Ordering::Greater | Ordering::Equal)),
                        }))
                    }
                    _ => Err("float comparison of other operands".into()),
                })?;
                if self.d.undecided() {
                    self.find.open();
                }
                v
            }
            LOGICAL_NOT => lift1(g(2), &mut |x| match x { Val::B(b) => Ok(Val::B(!b)), _ => Err("not of a non-boolean".into()) })?,
            LOGICAL_AND | LOGICAL_OR | LOGICAL_EQUAL | LOGICAL_NOT_EQUAL => lift2(g(2), g(3), &mut |x, y| match (x, y) {
                (Val::B(x), Val::B(y)) => Ok(Val::B(match i.op { LOGICAL_AND => *x && *y, LOGICAL_OR => *x || *y, LOGICAL_EQUAL => x == y, _ => x != y })),
                (Val::B(x), Val::Undef) | (Val::Undef, Val::B(x)) => Ok(match i.op {
                    LOGICAL_AND if !*x => Val::B(false),
                    LOGICAL_OR if *x => Val::B(true),
                    _ => Val::Undef,
                }),
                _ => Err("logical operation on other operands".into()),
            })?,
            CONVERT_U_TO_F | CONVERT_S_TO_F => {
                let signed = i.op == CONVERT_S_TO_F;
                let v = lift1(g(2), &mut |x| match x {
                    Val::I(k) => Ok(Val::F(self.d.konst(if signed { *k as i32 as f64 } else { *k as f64 }))),
                    _ => Err("int to float of a non-integer".into()),
                })?;
                if to16 { self.half(&v)? } else { v }
            }
            _ => lift2(g(2), if w.len() > 3 { g(3) } else { g(2) }, &mut |x, y| match (x, y) {
                (Val::I(x), Val::I(y)) => int_op(i.op, *x, *y),
                // such as what a shuffle gives at the end of the subgroup; a branch, an index or an output refuses it
                (Val::Undef, Val::I(_) | Val::Undef) | (Val::I(_), Val::Undef) if !matches!(i.op, U_DIV | S_DIV | U_MOD | S_REM | S_MOD) => Ok(Val::Undef),
                _ => Err("integer operation on other operands".into()),
            })?,
        })
    }

    /// The extended instructions FMin, UMin, SMin, FMax, UMax, SMax, NMin and NMax.
    fn min_max(&mut self, n: u32, x: &Val<D::F>, y: &Val<D::F>) -> R<Val<D::F>> {
        lift2(x, y, &mut |x, y| Ok(match (x, y) {
            (Val::I(x), Val::I(y)) => Val::I(match n {
                38 => *x.min(y),
                41 => *x.max(y),
                39 => (*x as i32).min(*y as i32) as u32,
                42 => (*x as i32).max(*y as i32) as u32,
                _ => return Err("float min / max of integers".into()),
            }),
            (Val::F(x), Val::F(y)) if matches!(n, 40 | 80) => Val::F(self.d.max(*x, *y)),
            (Val::F(x), Val::F(y)) if matches!(n, 37 | 79) => Val::F(self.min(*x, *y)),
            _ => return Err(format!("extended instruction {n} on these operands")),
        }))
    }

    /// Conversion of a float or a vector of floats to fp16.
    fn half(&mut self, x: &Val<D::F>) -> R<Val<D::F>> {
        lift1(x, &mut |x| match x {
            Val::F(f) => Ok(Val::F(self.d.to16(*f))),
            _ => Err("conversion of a non-float to fp16".into()),
        })
    }

    fn bitcast(&mut self, rt: Id, x: &Val<D::F>) -> R<Val<D::F>> {
        let (n, e) = match self.ty(rt) {
            Ty::Vec { e, n } => (*n, self.ty(*e).clone()),
            t => (1, t.clone()),
        };
        let xs: Vec<Val<D::F>> = match x {
            Val::C(xs) => (**xs).clone(),
            x => vec![x.clone()],
        };
        // to 32-bit words
        let mut words = Vec::new();
        if xs.len() == 2 * n as usize && !matches!(e, Ty::Float { w: 16 }) {
            for p in xs.chunks(2) {
                let (Val::F(a), Val::F(b)) = (&p[0], &p[1]) else { return Err("bitcast operands".into()) };
                words.push(Val::H2(*a, *b));
            }
        } else {
            for x in xs {
                words.push(match x { Val::F(f) => Val::W(f), x => x });
            }
        }
        let mut out = Vec::new();
        for x in words {
            match (&e, x) {
                (Ty::Int { w: 32, .. }, x @ (Val::I(_) | Val::H2(..) | Val::W(_))) => out.push(x),
                (Ty::Float { w: 32 }, x) => out.push(Val::F(self.as_f32(&x)?)),
                (Ty::Float { w: 16 }, x) => {
                    let h = self.halves(&x)?;
                    out.push(Val::F(h.0));
                    out.push(Val::F(h.1));
                }
                _ => return Err("bitcast".into()),
            }
        }
        if out.len() != n as usize {
            return Err("bitcast size".into());
        }
        Ok(if n == 1 { out.pop().unwrap() } else { Val::C(Rc::new(out)) })
    }
}

fn arith<D: Dom>(d: &mut D, o: u16, x: D::F, y: D::F) -> D::F {
    match o {
        op::F_ADD => d.add(x, y),
        op::F_SUB => d.sub(x, y),
        op::F_MUL => d.mul(x, y),
        _ => d.div(x, y),
    }
}

fn int_op<F>(o: u16, x: u32, y: u32) -> R<Val<F>> {
    use op::*;
    let (sx, sy) = (x as i32, y as i32);
    Ok(match o {
        I_ADD => Val::I(x.wrapping_add(y)),
        I_SUB => Val::I(x.wrapping_sub(y)),
        I_MUL => Val::I(x.wrapping_mul(y)),
        U_DIV | U_MOD if y == 0 => return Err("integer division by zero".into()),
        U_DIV => Val::I(x / y),
        U_MOD => Val::I(x % y),
        S_DIV | S_REM | S_MOD if y == 0 || (sx, sy) == (i32::MIN, -1) => return Err("integer division by zero, or that overflows".into()),
        S_DIV => Val::I((sx / sy) as u32),
        S_REM => Val::I((sx % sy) as u32),
        S_MOD => Val::I(match sx % sy {
            r if r != 0 && (r < 0) != (sy < 0) => r + sy, // the signs differ, so this cannot overflow
            r => r,
        } as u32),
        SHIFT_LEFT_LOGICAL | SHIFT_RIGHT_LOGICAL | SHIFT_RIGHT_ARITHMETIC if y >= 32 => return Err("shift by 32 or more".into()),
        SHIFT_LEFT_LOGICAL => Val::I(x << y),
        SHIFT_RIGHT_LOGICAL => Val::I(x >> y),
        SHIFT_RIGHT_ARITHMETIC => Val::I((sx >> y) as u32),
        BITWISE_AND => Val::I(x & y),
        BITWISE_OR => Val::I(x | y),
        BITWISE_XOR => Val::I(x ^ y),
        S_NEGATE => Val::I(x.wrapping_neg()),
        NOT => Val::I(!x),
        I_EQUAL => Val::B(x == y),
        I_NOT_EQUAL => Val::B(x != y),
        U_LESS_THAN => Val::B(x < y),
        U_LESS_THAN_EQUAL => Val::B(x <= y),
        U_GREATER_THAN => Val::B(x > y),
        U_GREATER_THAN_EQUAL => Val::B(x >= y),
        S_LESS_THAN => Val::B(sx < sy),
        S_LESS_THAN_EQUAL => Val::B(sx <= sy),
        S_GREATER_THAN => Val::B(sx > sy),
        S_GREATER_THAN_EQUAL => Val::B(sx >= sy),
        _ => return Err(format!("unsupported instruction {}", op_name(o).unwrap_or("?"))),
    })
}

fn lift1<F: Clone>(x: &Val<F>, f: &mut dyn FnMut(&Val<F>) -> R<Val<F>>) -> R<Val<F>> {
    match x {
        Val::C(xs) => Ok(Val::C(Rc::new(xs.iter().map(f).collect::<R<_>>()?))),
        x => f(x),
    }
}

fn lift2<F: Clone>(x: &Val<F>, y: &Val<F>, f: &mut dyn FnMut(&Val<F>, &Val<F>) -> R<Val<F>>) -> R<Val<F>> {
    match (x, y) {
        (Val::C(xs), Val::C(ys)) => {
            if xs.len() != ys.len() {
                return Err("vector sizes differ".into());
            }
            Ok(Val::C(Rc::new(xs.iter().zip(ys.iter()).map(|(x, y)| f(x, y)).collect::<R<_>>()?)))
        }
        (x, y) => f(x, y),
    }
}

fn float_bits(p: &Prog, t: Id) -> R<u32> {
    match p.ty(t) {
        Ty::Float { w } => Ok(*w),
        Ty::Vec { e, .. } => float_bits(p, *e),
        t => Err(format!("{t:?} is not a float type")),
    }
}

fn coop_dims(p: &Prog, t: Id) -> R<(usize, usize, u32)> {
    let Ty::Coop { comp, rows, cols, .. } = p.ty(t) else { return Err(format!("%{t} is not a cooperative matrix type")) };
    Ok((p.const_u32(*rows)? as usize, p.const_u32(*cols)? as usize, float_bits(p, *comp)?))
}

fn size_of(p: &Prog, t: Id) -> R<u32> {
    Ok(match p.ty(t) {
        Ty::Int { w, .. } | Ty::Float { w } => w / 8,
        Ty::Vec { e, n } => n * size_of(p, *e)?,
        Ty::Arr { e, len } => p.const_u32(*len)? * size_of(p, *e)?,
        t => return Err(format!("size of {t:?}")),
    })
}

fn blank<F: Clone>(p: &Prog, t: Id) -> R<Val<F>> {
    Ok(match p.ty(t) {
        Ty::Arr { e, len } => Val::C(Rc::new(vec![blank(p, *e)?; p.const_u32(*len)? as usize])),
        Ty::Vec { n, .. } => Val::C(Rc::new(vec![Val::Undef; *n as usize])),
        Ty::Bool | Ty::Int { .. } | Ty::Float { .. } | Ty::Coop { .. } => Val::Undef,
        t => return Err(format!("variable of {t:?}")),
    })
}

fn conv<D: Dom>(d: &mut D, v: &V) -> R<Val<D::F>> {
    Ok(match v {
        V::I(x) => Val::I(*x),
        V::B(b) => Val::B(*b),
        V::F(f) => Val::F(d.konst(*f)),
        V::C(xs) => Val::C(Rc::new(xs.iter().map(|x| conv(d, x)).collect::<R<_>>()?)),
        V::Undef => Val::Undef,
        v => return Err(format!("constant {}", v.show())),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn signed_modulo() {
        for (x, y, want) in [(1_500_000_000, 2_000_000_000, 1_500_000_000), (-1, 5, 4), (1, -5, -4), (-6, -5, -1), (-5, 5, 0), (i32::MIN, i32::MAX, i32::MAX - 1)] {
            let Ok(Val::I(got)) = int_op::<f32>(op::S_MOD, x as u32, y as u32) else { panic!("{x} mod {y}") };
            assert_eq!(got as i32, want, "{x} mod {y}");
        }
    }
}
