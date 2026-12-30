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

use super::bits::{self, cut, known, Got, Word, ALL_BITS};
use super::dom::{splitmix, Bad, Dom};
use super::iface::{self, Iface, Rules};
use super::layout::Lay;
use crate::groups::{self, Arg, Fail};
use crate::interp::{sc, Prog, Ty};
use crate::spirv::{op, op_name, Id, Inst, Module};
use crate::value::{f16_bits, f16_value, V};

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
    /// An operand over the subgroup that breaks a rule of Vulkan.
    pub fault: Found,
    /// Races between accesses that only a barrier without memory semantics separates while the
    /// module also has separate memory barriers: not decided.
    pub race_unknown: Found,
}

impl Findings {
    /// From here on the path is arbitrary; what was found before stays.
    pub fn open(&mut self) {
        for x in [&mut self.race, &mut self.bounds, &mut self.cover, &mut self.fault] {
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
    path: [u32; 8],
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
    /// An integer of which only the bits in the second word are known. Only if the domain has bits (`Dom::BITS`), and then
    /// an integer is always this or `I`, in memory too.
    K(u32, u32),
    C(Rc<Vec<Val<F>>>),
    P(Rc<Ptr>),
    M(Rc<Mat<F>>),
    /// The elements of a cooperative matrix that this invocation holds, once it wrote one of them by itself. An instruction
    /// that takes the whole matrix puts it together from what each invocation holds (`join`).
    Own(Rc<Vec<F>>),
}

/// Which elements of a cooperative matrix an invocation holds. Vulkan leaves it to the device, so a shader has to be right
/// for every way; `passes.rs` runs these two.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Elems {
    /// row by row
    Rows,
    /// the same in a shuffled matrix
    Scattered,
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
    /// The bits of elements that were written as integers and are no number in fp16.
    raw: HashMap<usize, u16>,
}

impl<F: Copy> Buf<F> {
    pub fn input(name: &'static str, data: Vec<F>) -> Self {
        let n = data.len();
        Buf { name, data, init: vec![true; n], by: vec![0; n], writes: 0, input: true, raw: HashMap::new() }
    }
    pub fn output(name: &'static str, n: usize, junk: F) -> Self {
        Buf { name, data: vec![junk; n], init: vec![false; n], by: vec![0; n], writes: 0, input: false, raw: HashMap::new() }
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

/// A shared variable, or the shared blocks all together.
struct Shared<F> {
    name: String,
    /// Of an array: the bytes of an element and of a number in it.
    element: Option<(u64, u64)>,
    /// Memory locations: `unit` bytes each, the smallest number in it.
    unit: u64,
    bytes: u64,
    words: Vec<Val<F>>,
    cells: Vec<Cell>,
    /// Bit b of a word: byte b of it was written.
    mask: Vec<u8>,
}

impl<F> Shared<F> {
    fn place(&self, at: u64) -> String {
        match self.element {
            Some((e, n)) => format!("element {} word {}", at / e, at % e / n),
            None => format!("byte {at}"),
        }
    }
}

/// A number in memory, by its type.
#[derive(Clone, Copy, Debug, PartialEq)]
enum Leaf {
    Bool,
    Int32,
    Small(u32, bool),
    F16,
    F32,
}
impl Leaf {
    fn bytes(self) -> u32 {
        match self {
            Leaf::Bool | Leaf::Int32 | Leaf::F32 => 4,
            Leaf::F16 => 2,
            Leaf::Small(w, _) => w / 8,
        }
    }
}

/// Where a pointer leads in memory with a layout.
struct Spot {
    /// Bytes from the start of the variable.
    at: u64,
    /// The innermost array that it points into: its first byte, the bytes between two elements, and all bytes (None: up to
    /// the end of the buffer).
    array: Option<(u64, u64, Option<u64>)>,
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

fn word<F>((x, k): Word) -> Val<F> {
    if k == ALL_BITS { Val::I(x) } else { Val::K(x, k) }
}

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

/// Nothing else is indexed that has no parts.
const ELEMENT: &str = "single elements of a cooperative matrix are not supported here: Vulkan does not say which lane holds which element. Go through shared memory or a buffer";
const FULL: &str = "a subgroup size is required and the work group is one such subgroup, SIZE x 1 x 1, or, in a pass, consists of full ones";

/// A place for each invocation of a work group, lane + size * subgroup: not in the same order, because Vulkan does not
/// promise which invocations share a subgroup, nor their lanes.
fn lanes(n: usize) -> Vec<usize> {
    let mut sg: Vec<usize> = (0..n).collect();
    sg.sort_by_key(|&i| splitmix(i as u64));
    sg
}

/// Errors of functions and divisions: none, all results too large or too small, or some of each, by chance. The same
/// instruction makes the same error on the same result. `Mixed(n)` and `Mixed(!n)` are opposites.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Off {
    Not,
    Up,
    Down,
    Mixed(u64),
}
/// 16 ULP of fp32 or less.
const ERROR: f64 = 1.0 / (1 << 19) as f64;

impl Off {
    fn up(self, id: Id, x: f64) -> bool {
        match self {
            Off::Not | Off::Up => true,
            Off::Down => false,
            Off::Mixed(n) => {
                let flip = n >> 63 == 1;
                let mut h = (if flip { !n } else { n }) ^ x.to_bits() ^ (id as u64).wrapping_mul(0x9e37_79b9_7f4a_7c15);
                for k in [0xbf58_476d_1ce4_e5b9u64, 0x94d0_49bb_1331_11eb] {
                    h = (h ^ h >> 30).wrapping_mul(k);
                }
                (h >> 63 == 1) != flip
            }
        }
    }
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
    types: Vec<Option<&'a Ty>>,
    labels: Vec<usize>,
    loops: Vec<Loop>,
    is_coop: Vec<bool>,
    /// fp16 and vectors of it.
    is_half: Vec<bool>,
    vars: Vec<Option<(u32, Id, u32)>>,
    var_ids: Vec<Id>,
    start: usize,
    face: Iface,
    /// Whether there are integers of 8 or 16 bits.
    small: bool,
    lay: Vec<Option<Lay>>,
    /// Run with single elements of cooperative matrices, which lie so (see `Elems`).
    pub elems: Option<Elems>,
    /// Whether one was read or written.
    pub apart: bool,
    /// Bytes behind the end of each storage buffer that its length (OpArrayLength) includes, None: no length is given.
    /// Nothing may be there, so an access is a fault all the same.
    pub spare: Option<u64>,
    /// In which direction the functions and divisions are off that Vulkan lets a device compute with an error.
    pub off: Off,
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
        let types: Vec<Option<&Ty>> = (0..n).map(|t| p.types.get(&(t as Id))).collect();
        let lay = (0..n).map(|t| face.lay.get(&(t as Id)).cloned()).collect();
        let small = p.types.values().any(|t| matches!(t, Ty::Int { w: 8 | 16, .. }));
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
                op::DECORATE if i.w[1] == 6 && !rules.passes => {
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
            cov: vec![false; m.insts.len()], consts, types, labels, loops: loops_of(m), is_coop, is_half, vars, var_ids, start, face, sg_size, small, lay, elems: None, apart: false, spare: None, off: Off::Not,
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

    /// Of a type that has one, as all have that memory is made of.
    fn layout(&self, t: Id) -> &Lay {
        self.lay[t as usize].as_ref().expect("a type in memory without a layout")
    }

    fn ty(&self, t: Id) -> &'a Ty {
        self.types[t as usize].unwrap_or(&Ty::Void)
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
            if s != sc::WORKGROUP || self.home(*id) != *id {
                continue;
            }
            let lay = self.lay[t as usize].as_ref().ok_or("shared variable of a type without a size")?;
            let (mut bytes, mut unit, mut element, mut name) = (lay.size, lay.narrowest as u64, None, format!("shared variable %{id}"));
            if self.face.blocks.contains(id) {
                for b in &self.face.blocks {
                    let l = &self.layout(self.var(*b).1);
                    (bytes, unit) = (bytes.max(l.size), unit.min(l.narrowest as u64));
                }
                name = "the shared blocks".into();
            } else if let Ty::Arr { e, len } = self.p.ty(t) {
                let (comps, scalar) = match self.p.ty(*e) {
                    Ty::Vec { e, n } => (*n, self.p.ty(*e)),
                    x => (1, x),
                };
                let ty = match scalar {
                    Ty::Float { w: 16 } => ["float16_t", "f16vec"],
                    Ty::Float { .. } => ["float", "vec"],
                    Ty::Int { w: 32, .. } => ["uint", "uvec"],
                    Ty::Int { w: 16, .. } => ["uint16_t", "u16vec"],
                    Ty::Int { .. } => ["uint8_t", "u8vec"],
                    _ => [""; 2],
                };
                if !ty[0].is_empty() {
                    let ty = if comps == 1 { ty[0].to_string() } else { format!("{}{comps}", ty[1]) };
                    name = format!("shared {ty}[{}] %{id}", self.p.const_u32(*len)?);
                    element = Some((lay.stride, lay.stride / comps as u64));
                }
            }
            let words = bytes.div_ceil(4) as usize;
            self.sh.insert(*id, Shared {
                name, element, unit, bytes,
                words: vec![Val::H2(bad, bad); words],
                cells: vec![Cell { w: NO_ACC, r1: NO_ACC, r2: NO_ACC }; bytes.div_ceil(unit) as usize],
                mask: vec![0; words],
            });
        }
        Ok(())
    }

    /// The shared variable whose memory a variable has: blocks with a layout of their own all share that of the first.
    fn home(&self, var: Id) -> Id {
        if self.face.blocks.contains(&var) { self.face.blocks[0] } else { var }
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
                            b if full && groups::MASKS.contains(&b) => Val::C(Rc::new(groups::mask(b, lane, size).iter().map(|x| Val::I(*x)).collect())),
                            36..=41 | 4416..=4420 => return Err(format!("built-in {b} about the subgroup: only supported if {FULL}")),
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
                o if groups::is(o) => return Ok(()),
                op::CONTROL_BARRIER | op::COOPERATIVE_MATRIX_LOAD_KHR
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
                    inv.env[w[1] as usize] = Val::P(Rc::new(q));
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
                    if self.is_coop[rt as usize] && !matches!(i.op, op::PHI | op::COPY_OBJECT | op::COMPOSITE_INSERT) {
                        return Ok(());
                    }
                    if self.elements(i, inv, pc, me)? {
                        inv.pc += 1;
                        continue;
                    }
                    let v = self.pure(i, &inv.env).map_err(|e| format!("{e}, {}", self.at(pc)))?;
                    let from = match i.op {
                        op::EXT_INST => &w[4..],
                        op::COMPOSITE_EXTRACT => &w[2..3],
                        op::VECTOR_SHUFFLE => &w[2..4],
                        op::BIT_FIELD_INSERT => &w[2..4],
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
            return Ok(Ptr { var: id, ty: t, n: 0, path: [0; 8] });
        }
        match &inv.env[id as usize] {
            Val::P(q) => Ok(**q),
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

    /// The part of a value that `path` leads to. Err(None): a matrix or a scalar that has no parts here.
    fn walk<'v>(&mut self, mut v: &'v Val<D::F>, path: &[u32], pc: usize, me: u32) -> R<&'v Val<D::F>> {
        for &k in path {
            let Val::C(xs) = v else { return Err(ELEMENT.into()) };
            if k as usize >= xs.len() {
                return Err(self.private_oob(k, xs.len(), pc, me));
            }
            v = &xs[k as usize];
        }
        Ok(v)
    }

    /// Whether the last index of a pointer to a private variable chooses an element of a cooperative matrix, and of what type.
    fn into_matrix(&self, q: Ptr) -> Option<(usize, Id)> {
        if q.n == 0 || !matches!(self.ty(q.ty), Ty::Int { .. } | Ty::Float { .. }) {
            return None;
        }
        let n = q.n as usize - 1;
        let t = self.p.walk(self.var(q.var).1, &q.path[..n]).ok()?;
        self.is_coop[t as usize].then_some((n, t))
    }

    fn load(&mut self, inv: &Inv<D::F>, q: Ptr, pc: usize, me: u32, ok: bool) -> R<Val<D::F>> {
        let (s, _, binding) = self.var(q.var);
        match s {
            sc::FUNCTION | sc::PRIVATE | sc::INPUT => {
                if let Some((n, t)) = self.into_matrix(q) {
                    let m = self.walk(&inv.vars[&q.var], &q.path[..n], pc, me)?.clone();
                    return self.read_element(inv.lane, &m, t, q.path[n], pc, me);
                }
                Ok(self.walk(&inv.vars[&q.var], &q.path[..q.n as usize], pc, me)?.clone())
            }
            sc::UNIFORM => {
                let spot = self.spot(q, pc, me)?;
                self.gather(q.ty, spot.map(|s| s.at), &mut |x, at, leaf| {
                    let Some(at) = at else { return x.none(leaf) };
                    let u = x.ubos.get(&binding).ok_or_else(|| format!("uniform buffer {binding} is not bound"))?;
                    if at % 4 != 0 || at / 4 >= u.len() as u64 {
                        let msg = format!("read of byte {at} of uniform buffer {binding}, {} bytes, {}, invocation {me} of work group {:?}", 4 * u.len(), x.at(pc), x.wg);
                        x.find.bounds.add(|| msg.clone());
                        return Err(msg);
                    }
                    let w = u[at as usize / 4];
                    Ok(match leaf {
                        Leaf::Int32 => Val::I(w),
                        Leaf::F32 => Val::F(x.d.konst(f32::from_bits(w) as f64)),
                        _ => return Err("uniform access".into()),
                    })
                })
            }
            sc::WORKGROUP => {
                let spot = self.spot(q, pc, me)?;
                self.gather(q.ty, spot.map(|s| s.at), &mut |x, at, leaf| match at {
                    None => x.none(leaf),
                    Some(at) => x.sh_read(q.var, at, leaf, leaf.bytes(), me, pc, ok),
                })
            }
            sc::STORAGE_BUFFER => {
                self.allowed(q.var, false)?;
                let spot = self.spot(q, pc, me)?;
                self.gather(q.ty, spot.map(|s| s.at), &mut |x, at, leaf| match at {
                    None => x.none(leaf),
                    Some(at) => x.buf_get(binding, at, leaf, pc, me),
                })
            }
            _ => Err(format!("load from storage class {s}")),
        }
    }

    fn store(&mut self, inv: &mut Inv<D::F>, q: Ptr, v: Val<D::F>, pc: usize, me: u32, ok: bool) -> R<()> {
        let (s, _, binding) = self.var(q.var);
        match s {
            sc::FUNCTION | sc::PRIVATE => {
                let (mut n, mut v) = (q.n as usize, v);
                if let Some((k, t)) = self.into_matrix(q) {
                    let m = self.walk(&inv.vars[&q.var], &q.path[..k], pc, me)?.clone();
                    v = self.write_element(inv.lane, &m, t, q.path[k], &v, pc, me)?;
                    n = k;
                }
                self.walk(&inv.vars[&q.var], &q.path[..n], pc, me)?;
                let mut t = inv.vars.get_mut(&q.var).unwrap();
                for &k in &q.path[..n] {
                    let Val::C(xs) = t else { return Err(ELEMENT.into()) };
                    t = &mut Rc::make_mut(xs)[k as usize];
                }
                *t = v;
                Ok(())
            }
            sc::WORKGROUP => {
                let Some(spot) = self.spot(q, pc, me)? else { return Ok(()) };
                self.scatter(q.ty, spot.at, &v, &mut |x, at, leaf, v| x.sh_write(q.var, at, leaf, leaf.bytes(), v, me, pc, ok).map(|_| ()))
            }
            sc::STORAGE_BUFFER => {
                self.allowed(q.var, true)?;
                let Some(spot) = self.spot(q, pc, me)? else { return Ok(()) };
                self.scatter(q.ty, spot.at, &v, &mut |x, at, leaf, v| x.buf_put(binding, at, leaf, v, pc, me))
            }
            _ => Err(format!("store to storage class {s}")),
        }
    }

    fn private_oob(&mut self, k: u32, n: usize, pc: usize, me: u32) -> String {
        let msg = format!("index {k} into a private array of {n}, {}, invocation {me} of work group {:?}", self.at(pc), self.wg);
        self.find.bounds.add(|| msg.clone());
        msg
    }

    /// Where a pointer into a buffer or into shared memory leads. None: past the end of an array in it, which is noted.
    fn spot(&mut self, q: Ptr, pc: usize, me: u32) -> R<Option<Spot>> {
        let (s, mut t, _) = self.var(q.var);
        let mut spot = Spot { at: 0, array: None };
        for &k in &q.path[..q.n as usize] {
            let l = self.lay[t as usize].as_ref().ok_or("memory of a type without a size")?;
            let past = |n: u32| if k >= n { Some(n) } else { None };
            let (next, step, past) = match self.ty(t) {
                Ty::Struct(ms) => (*ms.get(k as usize).ok_or("a member that a struct does not have")?, l.at[k as usize], None),
                Ty::Vec { e, n } => {
                    if k >= *n {
                        return Err(format!("component {k} of a vector of {n} in memory"));
                    }
                    (*e, k as u64 * l.stride, None)
                }
                Ty::Arr { e, len } => (*e, k as u64 * l.stride, past(self.p.const_u32(*len)?)),
                Ty::RtArr { e } => (*e, k as u64 * l.stride, None),
                x => return Err(format!("an index into {x:?} in memory")),
            };
            if let Some(n) = past {
                let name = match s {
                    sc::WORKGROUP => self.sh[&self.home(q.var)].name.clone(),
                    _ => format!("an array in buffer %{}", q.var),
                };
                let msg = format!("{} at {name} element {k}, length {n}, {} of work group {:?}", self.at(pc), self.agent(me), self.wg);
                self.find.bounds.add(|| msg);
                return Ok(None);
            }
            match self.ty(t) {
                Ty::Arr { .. } => spot.array = Some((spot.at, l.stride, Some(l.size))),
                Ty::RtArr { .. } => spot.array = Some((spot.at, l.stride, None)),
                Ty::Struct(_) => spot.array = None,
                _ => {}
            }
            (t, spot.at) = (next, spot.at + step);
        }
        Ok(Some(spot))
    }

    fn leaf(&self, t: Id) -> R<Leaf> {
        Ok(match self.ty(t) {
            Ty::Bool => Leaf::Bool,
            Ty::Int { w: 32, .. } => Leaf::Int32,
            Ty::Int { w, signed } => Leaf::Small(*w, *signed),
            Ty::Float { w: 16 } => Leaf::F16,
            Ty::Float { w: 32 } => Leaf::F32,
            t => return Err(format!("{t:?} in memory")),
        })
    }

    /// The value of an access past the end.
    fn none(&mut self, leaf: Leaf) -> R<Val<D::F>> {
        let b = self.d.bad(Bad::Oob);
        Ok(match leaf {
            Leaf::F16 | Leaf::F32 => Val::F(b),
            _ if D::BITS => Val::Undef,
            _ => Val::H2(b, b),
        })
    }

    /// A value of type `t` at byte `at`, from `get` for each number in it.
    fn gather(&mut self, t: Id, at: Option<u64>, get: &mut dyn FnMut(&mut Self, Option<u64>, Leaf) -> R<Val<D::F>>) -> R<Val<D::F>> {
        let (parts, step, starts): (Vec<Id>, u64, Vec<u64>) = match self.ty(t) {
            Ty::Vec { e, n } => {
                let (leaf, step) = (self.leaf(*e)?, self.layout(t).stride);
                let mut out = Vec::with_capacity(*n as usize);
                for k in 0..*n as u64 {
                    out.push(get(self, at.map(|a| a + k * step), leaf)?);
                }
                return Ok(Val::C(Rc::new(out)));
            }
            Ty::Arr { e, len } => (vec![*e; self.p.const_u32(*len)? as usize], self.layout(t).stride, vec![]),
            Ty::Struct(ms) => (ms.clone(), 0, self.lay[t as usize].as_ref().ok_or("a struct without a size")?.at.clone()),
            _ => {
                let leaf = self.leaf(t)?;
                return get(self, at, leaf);
            }
        };
        let mut out = Vec::with_capacity(parts.len());
        for (k, e) in parts.into_iter().enumerate() {
            let off = starts.get(k).copied().unwrap_or(k as u64 * step);
            out.push(self.gather(e, at.map(|a| a + off), get)?);
        }
        Ok(Val::C(Rc::new(out)))
    }

    /// The numbers of `v`, of type `t`, to byte `at`.
    fn scatter(&mut self, t: Id, at: u64, v: &Val<D::F>, put: &mut dyn FnMut(&mut Self, u64, Leaf, &Val<D::F>) -> R<()>) -> R<()> {
        let (parts, step, starts): (Vec<Id>, u64, Vec<u64>) = match self.ty(t) {
            Ty::Vec { e, n } => {
                let (leaf, step) = (self.leaf(*e)?, self.layout(t).stride);
                for k in 0..*n as usize {
                    let x = match v {
                        Val::C(xs) if xs.len() == *n as usize => &xs[k],
                        Val::Undef => &Val::Undef,
                        _ => return Err("store of a value of another size".into()),
                    };
                    put(self, at + k as u64 * step, leaf, x)?;
                }
                return Ok(());
            }
            Ty::Arr { e, len } => (vec![*e; self.p.const_u32(*len)? as usize], self.layout(t).stride, vec![]),
            Ty::Struct(ms) => (ms.clone(), 0, self.lay[t as usize].as_ref().ok_or("a struct without a size")?.at.clone()),
            _ => {
                let leaf = self.leaf(t)?;
                return put(self, at, leaf, v);
            }
        };
        for (k, e) in parts.into_iter().enumerate() {
            let off = starts.get(k).copied().unwrap_or(k as u64 * step);
            let x = match v {
                Val::C(xs) if xs.len() > k => &xs[k],
                Val::Undef => &Val::Undef,
                _ => return Err("store of a value of another size".into()),
            };
            self.scatter(e, at + off, x, put)?;
        }
        Ok(())
    }

    /// An error if the declaration of a buffer forbids the access.
    fn allowed(&self, var: Id, write: bool) -> R<()> {
        let (set, what) = if write { (&self.face.no_write, "written") } else { (&self.face.no_read, "read") };
        if set.contains(&var) { Err(format!("buffer %{var} is declared not to be {what}, and is")) } else { Ok(()) }
    }

    /// The bits of a float, or of an integer, as a 32-bit word. Err: the domain has no bits.
    fn word_of(&self, v: &Val<D::F>) -> R<Word> {
        let half = |x: D::F| self.d.bits(x).map_or((0, 0), |b| (f16_bits(f32::from_bits(b) as f64) as u32, 0xffff));
        Ok(match v {
            Val::I(x) => known(*x),
            Val::K(x, k) => (*x, *k),
            _ if !D::BITS => return Err("integer operation on other operands".into()),
            Val::Undef => (0, 0),
            Val::B(b) => known(*b as u32),
            Val::W(f) => self.d.bits(*f).map_or((0, 0), known),
            Val::H2(a, b) => {
                let (a, b) = (half(*a), half(*b));
                (a.0 | b.0 << 16, a.1 | b.1 << 16)
            }
            _ => return Err("integer operation on other operands".into()),
        })
    }

    /// A 32-bit word as an integer (`Val::K`).
    fn int(&self, v: Val<D::F>) -> R<Val<D::F>> {
        Ok(match v {
            Val::W(_) | Val::H2(..) if D::BITS => word(self.word_of(&v)?),
            v => v,
        })
    }

    /// A float. One that is undefined is not known.
    fn fl(&self, v: &Val<D::F>, what: &str) -> R<D::F> {
        match v {
            Val::F(f) => Ok(*f),
            Val::Undef if D::BITS => Ok(self.d.bad(Bad::Unwritten)),
            _ => Err(what.into()),
        }
    }

    /// The number of type `leaf` at byte `at` of a word.
    fn word_get(&mut self, w: &Val<D::F>, at: u32, leaf: Leaf) -> R<Val<D::F>> {
        Ok(match leaf {
            Leaf::F32 => Val::F(self.as_f32(w)?),
            Leaf::F16 => {
                let h = self.halves(w)?;
                Val::F(if at / 2 == 0 { h.0 } else { h.1 })
            }
            Leaf::Int32 => self.int(w.clone())?,
            Leaf::Bool => match self.word_of(w)? {
                (x, ALL_BITS) => Val::B(x != 0),
                _ => Val::Undef,
            },
            Leaf::Small(bits, signed) => {
                let (x, k) = self.word_of(w)?;
                word(cut((x >> (8 * at), k >> (8 * at)), bits, signed))
            }
        })
    }

    /// A word after the number `v` of type `leaf` went to its byte `at`.
    fn word_put(&mut self, old: &Val<D::F>, at: u32, leaf: Leaf, v: &Val<D::F>) -> R<Val<D::F>> {
        let other = || format!("store of {v:?} to memory");
        let merge = |old: Word, new: Word, bits: u32| {
            let m = ALL_BITS >> (32 - bits) << (8 * at);
            word((old.0 & !m | new.0 << (8 * at) & m, old.1 & !m | new.1 << (8 * at) & m))
        };
        Ok(match (leaf, v) {
            (Leaf::F32, v) => Val::W(self.fl(v, &other())?),
            (Leaf::F16, v) => {
                let f = self.fl(v, &other())?;
                if D::BITS {
                    merge(self.word_of(old)?, self.word_of(&Val::H2(f, f))?, 16)
                } else {
                    let h = self.halves(old)?;
                    if at / 2 == 0 { Val::H2(f, h.1) } else { Val::H2(h.0, f) }
                }
            }
            (Leaf::Int32, Val::I(_) | Val::K(..) | Val::H2(..) | Val::W(_)) => self.int(v.clone())?,
            (Leaf::Int32 | Leaf::Bool, Val::Undef) if D::BITS => word((0, 0)),
            (Leaf::Bool, Val::B(b)) => Val::I(*b as u32),
            (Leaf::Small(bits, _), Val::I(_) | Val::K(..) | Val::Undef) => merge(self.word_of(old)?, self.word_of(v)?, bits),
            _ => return Err(other()),
        })
    }

    /// A number at a byte of a storage buffer, whose elements are fp16.
    fn buf_get(&mut self, b: u32, at: u64, leaf: Leaf, pc: usize, me: u32) -> R<Val<D::F>> {
        if at % (leaf.bytes() as u64).min(2) != 0 {
            return Err(format!("a number at byte {at} of a buffer"));
        }
        if leaf == Leaf::F16 {
            return Ok(Val::F(self.buf_read(b, at / 2, pc, me)?));
        }
        let mut got = (0, ALL_BITS);
        let mut halves = [self.d.bad(Bad::Oob); 2];
        let n = leaf.bytes().div_ceil(2);
        for k in 0..n {
            let i = at / 2 + k as u64;
            let f = self.buf_read(b, i, pc, me)?;
            halves[k as usize] = f;
            if D::BITS {
                let raw = self.bufs[&b].raw.get(&(i as usize));
                let (x, known) = raw.map_or_else(|| self.word_of(&Val::H2(f, f)), |x| Ok((*x as u32, 0xffff)))?;
                got = (got.0 | (x & 0xffff) << (16 * k), got.1 & !(!(known & 0xffff) << (16 * k)) | ALL_BITS.checked_shl(16 * (k + 1)).unwrap_or(0));
            }
        }
        let w = if D::BITS { word(got) } else { Val::H2(halves[0], halves[1]) };
        self.word_get(&w, (at % 2) as u32, leaf)
    }

    fn buf_put(&mut self, b: u32, at: u64, leaf: Leaf, v: &Val<D::F>, pc: usize, me: u32) -> R<()> {
        let what = "store of a non-float to a buffer";
        if at % 2 != 0 || leaf.bytes() == 1 {
            return Err("a byte written to a buffer of fp16 numbers: write 16 or 32 bits".into());
        }
        if leaf == Leaf::F16 {
            let f = self.fl(v, what)?;
            return self.buf_write(b, at / 2, f, pc, me);
        }
        let zero = Val::I(0);
        let w = self.word_put(&zero, 0, leaf, v)?;
        let h = self.halves(&w)?;
        for (k, f) in [h.0, h.1].into_iter().take(leaf.bytes().div_ceil(2) as usize).enumerate() {
            let i = at / 2 + k as u64;
            self.buf_write(b, i, f, pc, me)?;
            // a number in fp16 has only one NaN here
            if D::BITS && self.d.bits(f).is_none() {
                let (x, known) = self.word_of(&w)?;
                let buf = self.bufs.get_mut(&b).unwrap();
                if known >> (16 * k) & 0xffff == 0xffff && i < buf.data.len() as u64 {
                    buf.raw.insert(i as usize, (x >> (16 * k)) as u16);
                }
            }
        }
        Ok(())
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
        let (wg, wg_no) = (self.wg, self.wg_no);
        let buf = self.bufs.get_mut(&b).ok_or_else(|| format!("buffer {b} is not bound"))?;
        buf.writes += 1;
        let (name, input, len) = (buf.name, buf.input, buf.data.len());
        let mut twice = None;
        if i < len as u64 {
            let k = i as usize;
            buf.raw.remove(&k);
            if buf.by[k] != 0 {
                twice = Some(buf.by[k] == wg_no);
            }
            buf.by[k] = wg_no;
            buf.init[k] = true;
            buf.data[k] = v;
            if !input && twice.is_none() {
                return Ok(());
            }
        }
        let (at, ag) = (self.at(pc), self.agent(me));
        if input {
            self.find.cover.add(|| format!("{name}[{i}] is an input and is written, {at}, {ag} of work group {wg:?}"));
        }
        if i >= len as u64 {
            self.find.bounds.add(|| format!("write of {name}[{i}], {len} elements, {at}, {ag} of work group {wg:?}"));
        }
        if let Some(same) = twice {
            let msg = format!("{name}[{i}] is written twice, the second time by {at}, {ag} of work group {wg:?} (first by {})", if same { "the same work group" } else { "another work group" });
            if !same {
                // No barrier orders two work groups of a dispatch.
                self.find.race.add(|| msg.clone());
            }
            self.find.cover.add(|| msg);
        }
        Ok(())
    }

    /// Record an access to `len` bytes of shared memory from byte `at`, by a pointer to numbers of `wide` bytes; false when
    /// it is out of bounds (reported by the caller). Two accesses to bytes of one such number are taken for accesses to the
    /// same memory.
    #[allow(clippy::too_many_arguments)]
    fn sh_touch(&mut self, var: Id, at: u64, len: u32, wide: u32, write: bool, me: u32, pc: usize, ok: bool) -> bool {
        let home = self.home(var);
        let sh = self.sh.get_mut(&home).unwrap();
        if at + len as u64 > sh.bytes {
            return false;
        }
        let now = Acc { iv: self.iv, ag: me, pc: pc as u32, ok };
        let mut hit = None;
        let first = at / wide as u64 * wide as u64;
        let last = (at + len as u64).max(first + wide as u64).min(sh.bytes);
        for cell in &mut sh.cells[(first / sh.unit) as usize..last.div_ceil(sh.unit) as usize] {
            let c = *cell;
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
                    hit = hit.or(Some((o, o_write, false)));
                }
            }
            if write {
                cell.w = now;
            } else if c.r1.iv != now.iv {
                cell.r1 = now;
                cell.r2 = NO_ACC;
            } else if c.r1.ag != me {
                cell.r2 = now;
            }
        }
        if write {
            sh.mask[at as usize / 4] |= ((1u32 << len) - 1 << (at % 4)) as u8;
        }
        if let Some((o, ow, same)) = hit {
            let (name, place) = (sh.name.clone(), sh.place(at));
            let kind = |w: bool| if w { "write" } else { "read" };
            let msg = format!(
                "{name} {place}: {} by {} and {} by {} {}, work group {:?}",
                kind(ow), self.who(o), kind(write), self.who(now),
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

    /// Read a number of shared memory.
    #[allow(clippy::too_many_arguments)]
    fn sh_read(&mut self, var: Id, at: u64, leaf: Leaf, wide: u32, me: u32, pc: usize, ok: bool) -> R<Val<D::F>> {
        if !self.sh_touch(var, at, leaf.bytes(), wide, false, me, pc, ok) {
            return self.none(leaf);
        }
        let sh = &self.sh[&self.home(var)];
        let mask = ((1u32 << leaf.bytes()) - 1 << (at % 4)) as u8;
        if sh.mask[at as usize / 4] & mask != mask {
            let msg = format!("{} {} is read before anything wrote it, {}, {} of work group {:?}", sh.name, sh.place(at), self.at(pc), self.agent(me), self.wg);
            self.find.race.add(|| msg);
        }
        let w = sh.words[at as usize / 4].clone();
        self.word_get(&w, (at % 4) as u32, leaf)
    }

    /// Write one; false when it is out of bounds.
    #[allow(clippy::too_many_arguments)]
    fn sh_write(&mut self, var: Id, at: u64, leaf: Leaf, wide: u32, v: &Val<D::F>, me: u32, pc: usize, ok: bool) -> R<bool> {
        if !self.sh_touch(var, at, leaf.bytes(), wide, true, me, pc, ok) {
            return Ok(false);
        }
        let (home, k) = (self.home(var), at as usize / 4);
        let old = self.sh[&home].words[k].clone();
        let new = self.word_put(&old, (at % 4) as u32, leaf, v)?;
        self.sh.get_mut(&home).unwrap().words[k] = new;
        Ok(true)
    }

    fn halves(&mut self, x: &Val<D::F>) -> R<(D::F, D::F)> {
        Ok(match x {
            Val::H2(a, b) => (*a, *b),
            Val::W(f) => self.d.split(*f),
            Val::I(b) => {
                let h = |b: u32| f16_value(b as u16);
                (self.d.konst(h(*b)), self.d.konst(h(*b >> 16)))
            }
            Val::K(b, k) => {
                let mut h = |s: u32| if k >> s & 0xffff == 0xffff { self.d.konst(f16_value((b >> s) as u16)) } else { self.d.bad(Bad::Unwritten) };
                (h(0), h(16))
            }
            x => return Err(format!("{x:?} as two halves")),
        })
    }

    fn as_f32(&mut self, x: &Val<D::F>) -> R<D::F> {
        Ok(match x {
            Val::W(f) | Val::F(f) => *f,
            Val::H2(a, b) => self.d.join(*a, *b),
            Val::I(b) => self.d.konst(f32::from_bits(*b) as f64),
            Val::K(..) => self.d.bad(Bad::Unwritten),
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
            o if groups::is(o) => vec![],
            op::CONTROL_BARRIER => vec![],
            op::COOPERATIVE_MATRIX_LOAD_KHR => w[2..].iter().take(3).copied().collect(),
            op::COOPERATIVE_MATRIX_STORE_KHR => w.iter().take(4).copied().collect(),
            op::COOPERATIVE_MATRIX_MUL_ADD_KHR => w[2..5].to_vec(),
            _ => w[2..].to_vec(),
        };
        for id in same {
            if self.vars[id as usize].is_some() {
                continue;
            }
            self.join(id, invs)?;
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
            o if groups::is(o) => self.over_subgroup(i, invs, pc).map_err(|e| format!("{e}, {}", self.at(pc)))?,
            op::COOPERATIVE_MATRIX_LOAD_KHR => {
                let q = self.ptr(&invs[0], w[2])?;
                let (r, c, bits) = coop_dims(self.p, w[0])?;
                let leaf = if bits == 16 { Leaf::F16 } else { Leaf::F32 };
                let Some((f, end, wide)) = self.footprint(&invs[0].env, q, (r, c, bits), w[3], w.get(4), pc)? else { return Err("a cooperative matrix from outside of an array".into()) };
                let ok = self.synced(w.get(5..).unwrap_or(&[]), false)?;
                let me = self.instance(pc);
                let (s, _, binding) = self.var(q.var);
                if s == sc::STORAGE_BUFFER {
                    self.allowed(q.var, false)?;
                }
                let mut e = Vec::with_capacity(r * c);
                let mut oob = Vec::new();
                for at in f {
                    let x = if s == sc::STORAGE_BUFFER {
                        self.buf_get(binding, at, leaf, pc, me)?
                    } else if at + leaf.bytes() as u64 > end {
                        oob.push(at);
                        self.none(leaf)?
                    } else {
                        self.sh_read(q.var, at, leaf, wide, me, pc, ok)?
                    };
                    e.push(self.fl(&x, "an element of a cooperative matrix")?);
                }
                self.coop_oob(q, &oob, end, pc);
                let v = Val::M(Rc::new(Mat { m: r, n: c, e }));
                invs.iter_mut().for_each(|x| x.env[w[1] as usize] = v.clone());
            }
            op::COOPERATIVE_MATRIX_STORE_KHR => {
                let q = self.ptr(&invs[0], w[0])?;
                let Val::M(mat) = invs[0].env[w[1] as usize].clone() else { return Err("coopMatStore of an undefined matrix".into()) };
                let ot = self.m.inst(w[1]).result_type().ok_or("matrix without a type")?;
                let (r, c, bits) = coop_dims(self.p, ot)?;
                let leaf = if bits == 16 { Leaf::F16 } else { Leaf::F32 };
                let Some((f, end, wide)) = self.footprint(&invs[0].env, q, (r, c, bits), w[2], w.get(3), pc)? else { return Err("a cooperative matrix to outside of an array".into()) };
                let ok = self.synced(w.get(4..).unwrap_or(&[]), true)?;
                let me = self.instance(pc);
                let (s, _, binding) = self.var(q.var);
                if s == sc::STORAGE_BUFFER {
                    self.allowed(q.var, true)?;
                }
                let mut oob = Vec::new();
                for (at, x) in f.into_iter().zip(&mat.e) {
                    if s == sc::STORAGE_BUFFER {
                        self.buf_put(binding, at, leaf, &Val::F(*x), pc, me)?;
                    } else if at + leaf.bytes() as u64 > end || !self.sh_write(q.var, at, leaf, wide, &Val::F(*x), me, pc, ok)? {
                        oob.push(at);
                    }
                }
                self.coop_oob(q, &oob, end, pc);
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

    /// An operation over the subgroup `invs`.
    fn over_subgroup(&mut self, i: &Inst, invs: &mut [Inv<D::F>], pc: usize) -> R<()> {
        let (o, rt, id) = (i.op, i.w[0], i.w[1] as usize);
        let f = groups::form(i);
        if self.sg_size.is_none() || self.p.const_u32(f.scope)? != groups::SUBGROUP {
            return Err(format!("operations over the subgroup are only supported if {FULL}"));
        }
        let size = invs.len() as u32;
        let cluster = f.cluster.map(|c| self.p.const_u32(c)).transpose()?;
        let mut by_lane = vec![0; invs.len()];
        invs.iter().enumerate().for_each(|(k, v)| by_lane[v.lane] = k);
        let of = |id: Id| -> Vec<Val<D::F>> { by_lane.iter().map(|k| invs[*k].env[id as usize].clone()).collect() };
        let values = f.value.map(of).unwrap_or_default();
        let by: Vec<Arg> = f.by.map(of).unwrap_or_default().iter().map(|x| match x {
            Val::I(x) => Ok(Arg::Is(*x)),
            Val::K(..) => Ok(Arg::Data),
            Val::Undef => Ok(Arg::Undefined),
            _ => Err("an operand over the subgroup that is not an integer".to_string()),
        }).collect::<R<_>>()?;
        let wg = self.wg;
        macro_rules! sure {
            ($e:expr) => {
                match $e {
                    Ok(x) => x,
                    Err(Fail::Unknown(t)) => return Err(t),
                    Err(Fail::Fault(t)) => {
                        let at = self.at(pc);
                        self.find.fault.add(|| format!("{t}, {at}, work group {wg:?}"));
                        return Err(t);
                    }
                }
            };
        }
        let yes = |values: &[Val<D::F>]| values.iter().map(|v| if let Val::B(b) = v { Ok(*b) } else { Err("a vote or a ballot on an undefined value".to_string()) }).collect::<R<Vec<bool>>>();
        let all = |v: Val<D::F>| vec![v; size as usize];
        let out: Vec<Val<D::F>> = match o {
            op::GROUP_NON_UNIFORM_ELECT => (0..size).map(|k| Val::B(k == 0)).collect(),
            op::GROUP_NON_UNIFORM_ANY => all(Val::B(yes(&values)?.contains(&true))),
            op::GROUP_NON_UNIFORM_ALL => all(Val::B(!yes(&values)?.contains(&false))),
            op::GROUP_NON_UNIFORM_ALL_EQUAL => {
                // Some(false) if two differ for sure
                fn same<D: Dom>(x: &Exec<D>, a: &Val<D::F>, b: &Val<D::F>) -> R<Option<bool>> {
                    Ok(match (a, b) {
                        (Val::C(p), Val::C(q)) => {
                            let r = p.iter().zip(q.iter()).map(|(a, b)| same(x, a, b)).collect::<R<Vec<_>>>()?;
                            if r.contains(&Some(false)) { Some(false) } else if r.contains(&None) { None } else { Some(true) }
                        }
                        (Val::F(p), Val::F(q)) => match (x.d.bits(*p), x.d.bits(*q)) {
                            (Some(p), Some(q)) => Some(f32::from_bits(p) == f32::from_bits(q)),
                            _ => None,
                        },
                        (Val::Undef, _) | (_, Val::Undef) => None,
                        (Val::B(p), Val::B(q)) => Some(p == q),
                        _ => {
                            let (p, q) = (x.word_of(a)?, x.word_of(b)?);
                            if (p.0 ^ q.0) & p.1 & q.1 != 0 { Some(false) } else if p.1 & q.1 == ALL_BITS { Some(true) } else { None }
                        }
                    })
                }
                if !D::BITS {
                    return Err("a comparison over the subgroup".into());
                }
                let r = values.iter().map(|v| same(self, &values[0], v)).collect::<R<Vec<_>>>()?;
                all(if r.contains(&Some(false)) { Val::B(false) } else if r.contains(&None) { Val::Undef } else { Val::B(true) })
            }
            op::GROUP_NON_UNIFORM_BALLOT => all(Val::C(Rc::new(groups::ballot(&yes(&values)?).iter().map(|x| Val::I(*x)).collect()))),
            op::GROUP_NON_UNIFORM_INVERSE_BALLOT..=op::GROUP_NON_UNIFORM_BALLOT_FIND_MSB => {
                let mut out = vec![];
                let mut first = None;
                for (k, v) in values.iter().enumerate() {
                    let Val::C(xs) = v else { return Err("a ballot that is undefined".into()) };
                    let x: Vec<u32> = xs.iter().map(|x| if let Val::I(x) = x { Ok(*x) } else { Err("a ballot that is not known".to_string()) }).collect::<R<_>>()?;
                    let x: [u32; 4] = x.try_into().map_err(|_| "a ballot is a vector of 4")?;
                    if o == op::GROUP_NON_UNIFORM_INVERSE_BALLOT && *first.get_or_insert(x) != x {
                        sure!(Err(Fail::Fault("an inverse ballot that is not the same in the whole subgroup".into())));
                    }
                    out.push(match sure!(groups::read(o, x, k as u32, size, by.get(k).copied(), f.how)) {
                        groups::Out::I(x) => Val::I(x),
                        groups::Out::B(b) => Val::B(b),
                        groups::Out::Undefined(_) => Val::Undef,
                    });
                }
                out
            }
            _ if groups::moves(o) => {
                let from = sure!(groups::sources(o, &by, cluster, size));
                from.iter().map(|k| k.map_or(Val::Undef, |k| values[k as usize].clone())).collect()
            }
            _ if groups::reduces(o) => {
                let ranges = sure!(groups::folded(f.how.unwrap_or(u32::MAX), cluster, size));
                let (n, e) = if let Ty::Vec { e, n } = self.ty(rt) { (Some(*n as usize), *e) } else { (None, rt) };
                let half = self.is_half[rt as usize];
                let small = if let Ty::Int { w: w @ (8 | 16), signed } = self.ty(e) { Some((*w, *signed)) } else { None };
                let sign = match o {
                    op::GROUP_NON_UNIFORM_S_MIN | op::GROUP_NON_UNIFORM_S_MAX => Some(true),
                    op::GROUP_NON_UNIFORM_U_MIN | op::GROUP_NON_UNIFORM_U_MAX => Some(false),
                    _ => None,
                };
                let mut values = values;
                if let (Some((bits, _)), Some(sign)) = (small, sign) {
                    for v in &mut values {
                        *v = resize(v, bits, sign)?;
                    }
                }
                let one = match (groups::identity_f(o), groups::identity(o, small.map_or(32, |s| s.0))) {
                    (Some(x), _) => Val::F(self.d.konst(x)),
                    (_, Some(x)) if matches!(self.ty(e), Ty::Bool) => Val::B(x != 0),
                    // the largest or the smallest of a small type
                    (_, Some(x)) => Val::I(match (small, o) {
                        (Some((b, _)), op::GROUP_NON_UNIFORM_S_MIN) => (1 << (b - 1)) - 1,
                        (Some((b, _)), op::GROUP_NON_UNIFORM_S_MAX) => (-1i32 << (b - 1)) as u32,
                        (Some((b, _)), op::GROUP_NON_UNIFORM_U_MIN) => (1 << b) - 1,
                        _ => x,
                    }),
                    _ => return Err("this reduction is not supported".into()),
                };
                let one = if let Some(n) = n { Val::C(Rc::new(vec![one; n])) } else { one };
                let out = groups::fold(&ranges, &values, &mut || Ok::<_, String>(one.clone()), &mut |x, y| {
                    lift2(x, y, &mut |x, y| Ok(match (x, y) {
                        (Val::B(x), Val::B(y)) => {
                            let m = |b: bool| if b { ALL_BITS } else { 0 };
                            Val::B(groups::add(o, m(*x), m(*y)).ok_or("this reduction is not supported")? != 0)
                        }
                        (Val::I(x), Val::I(y)) => Val::I(groups::add(o, *x, *y).ok_or("this reduction is not supported")?),
                        _ if groups::identity_f(o).is_some() => {
                            let (x, y) = (self.fl(x, "a reduction of other numbers")?, self.fl(y, "a reduction of other numbers")?);
                            let r = match o {
                                op::GROUP_NON_UNIFORM_F_ADD => self.d.add(x, y),
                                op::GROUP_NON_UNIFORM_F_MUL => self.d.mul(x, y),
                                op::GROUP_NON_UNIFORM_F_MAX => self.d.max(x, y),
                                _ => self.min(x, y),
                            };
                            Val::F(if half { self.d.to16(r) } else { r })
                        }
                        (Val::Undef | Val::K(..), _) | (_, Val::Undef | Val::K(..)) => Val::Undef,
                        _ => return Err("this reduction is not supported".into()),
                    }))
                })?;
                match small {
                    Some((bits, signed)) => out.iter().map(|v| resize(v, bits, signed)).collect::<R<_>>()?,
                    None => out,
                }
            }
            _ => return Err("unsupported instruction".into()),
        };
        for (v, k) in out.into_iter().zip(by_lane) {
            invs[k].env[id] = v;
        }
        if let Some(from) = f.value {
            for v in invs.iter() {
                self.relaxed(id as Id, &v.env[id], &[from], &v.env, pc)?;
            }
        }
        Ok(())
    }

    // ---- single elements of cooperative matrices ----

    /// Elements that each invocation of a subgroup holds.
    fn share(&mut self, t: Id, lane: usize) -> R<usize> {
        let (r, c, _) = coop_dims(self.p, t)?;
        let s = self.sg_size.ok_or("a cooperative matrix without a subgroup size")? as usize;
        if self.elems.is_none() {
            return Err(ELEMENT.into());
        }
        if r * c % s != 0 || r * c != 256 {
            return Err(format!("single elements of a cooperative matrix of {r} x {c} in a subgroup of {s}"));
        }
        self.apart = true;
        Ok(groups::share((256 / s) as u32, lane as u32, s as u32, self.elems == Some(Elems::Scattered)) as usize)
    }

    /// The number, row by row, of element i of those that a lane holds.
    fn element_of(&self, lane: usize, i: usize) -> usize {
        let s = self.sg_size.expect("`share` was asked");
        let scattered = self.elems == Some(Elems::Scattered);
        let at = groups::place(256 / s, lane as u32, s, scattered, i as u32) as usize;
        if !scattered {
            return at;
        }
        // a permutation of 8 bits that keeps neither rows nor columns nor an order in them
        let x = (at * 167 + 91) & 0xff;
        let x = x ^ x >> 3;
        (x * 109 + 58) & 0xff
    }

    /// The elements of a matrix that a lane holds.
    fn own(&mut self, lane: usize, m: &Val<D::F>, t: Id) -> R<Rc<Vec<D::F>>> {
        let n = self.share(t, lane)?;
        Ok(match m {
            Val::Own(e) => e.clone(),
            Val::Undef => Rc::new(vec![self.d.bad(Bad::Unwritten); n]),
            Val::M(m) => Rc::new((0..n).map(|i| m.e[self.element_of(lane, i)]).collect()),
            _ => return Err("an element of something that is not a cooperative matrix".into()),
        })
    }

    fn past_share(&mut self, i: u32, n: usize, pc: usize, me: u32) -> bool {
        if (i as usize) < n {
            return false;
        }
        let msg = format!("element {i} of a cooperative matrix of which each invocation holds {n}, {}, invocation {me} of work group {:?}", self.at(pc), self.wg);
        self.find.bounds.add(|| msg);
        true
    }

    fn read_element(&mut self, lane: usize, m: &Val<D::F>, t: Id, i: u32, pc: usize, me: u32) -> R<Val<D::F>> {
        let e = self.own(lane, m, t)?;
        Ok(Val::F(if self.past_share(i, e.len(), pc, me) { self.d.bad(Bad::Oob) } else { e[i as usize] }))
    }

    #[allow(clippy::too_many_arguments)]
    fn write_element(&mut self, lane: usize, m: &Val<D::F>, t: Id, i: u32, v: &Val<D::F>, pc: usize, me: u32) -> R<Val<D::F>> {
        let mut e = self.own(lane, m, t)?;
        let f = self.fl(v, "an element of a cooperative matrix that is not a float")?;
        if !self.past_share(i, e.len(), pc, me) {
            Rc::make_mut(&mut e)[i as usize] = f;
        }
        Ok(Val::Own(e))
    }

    /// The instructions on single elements that do not go through a variable. False: another instruction.
    fn elements(&mut self, i: &Inst, inv: &mut Inv<D::F>, pc: usize, me: u32) -> R<bool> {
        let w = &i.w;
        let coop = |x: &Self, id: Id| x.m.inst(id).result_type().filter(|t| x.is_coop[*t as usize]);
        let v = match i.op {
            op::COOPERATIVE_MATRIX_LENGTH_KHR => Val::I(self.share(w[2], inv.lane)? as u32),
            op::COMPOSITE_EXTRACT if w.len() == 4 => {
                let Some(t) = coop(self, w[2]) else { return Ok(false) };
                self.read_element(inv.lane, &inv.env[w[2] as usize].clone(), t, w[3], pc, me)?
            }
            op::COMPOSITE_INSERT if self.is_coop[w[0] as usize] && w.len() == 5 => {
                self.write_element(inv.lane, &inv.env[w[3] as usize].clone(), w[0], w[4], &inv.env[w[2] as usize].clone(), pc, me)?
            }
            _ => return Ok(false),
        };
        inv.env[w[1] as usize] = v;
        Ok(true)
    }

    /// Before an instruction that takes the whole matrix `id`: puts it together if an invocation wrote a part by itself.
    fn join(&mut self, id: Id, invs: &mut [Inv<D::F>]) -> R<()> {
        if !invs.iter().any(|v| matches!(v.env[id as usize], Val::Own(_))) {
            return Ok(());
        }
        let t = self.m.inst(id).result_type().ok_or("matrix without a type")?;
        let (m, n, _) = coop_dims(self.p, t)?;
        let mut e = vec![self.d.bad(Bad::Unwritten); m * n];
        for v in invs.iter() {
            for (i, x) in self.own(v.lane, &v.env[id as usize], t)?.iter().enumerate() {
                e[self.element_of(v.lane, i)] = *x;
            }
        }
        let whole = Val::M(Rc::new(Mat { m, n, e }));
        invs.iter_mut().for_each(|v| v.env[id as usize] = whole.clone());
        Ok(())
    }

    fn min(&mut self, x: D::F, y: D::F) -> D::F {
        let (x, y) = (self.d.neg(x), self.d.neg(y));
        let m = self.d.max(x, y);
        self.d.neg(m)
    }

    fn instance(&mut self, pc: usize) -> u32 {
        self.coop_n += 1;
        self.coop_pc.push(pc as u32);
        COOP + self.coop_n
    }

    fn coop_oob(&mut self, q: Ptr, oob: &[u64], end: u64, pc: usize) {
        if let Some(b) = oob.first() {
            let sh = &self.sh[&self.home(q.var)];
            let msg = format!("{} touches byte {b} of {}, {end} bytes, work group {:?}", self.at(pc), sh.name, self.wg);
            self.find.bounds.add(|| msg);
        }
    }

    /// Byte address of every element, row-major by (row, column) of the matrix, the end of the array that they lie in, and
    /// the bytes of a number in it. None: the pointer is past the end of an array.
    #[allow(clippy::type_complexity)]
    fn footprint(&mut self, env: &[Val<D::F>], q: Ptr, (r, c, bits): (usize, usize, u32), layout: Id, stride: Option<&Id>, pc: usize) -> R<Option<(Vec<u64>, u64, u32)>> {
        let layout = self.p.const_u32(layout)?;
        if layout > 1 {
            return Err(format!("cooperative matrix layout {layout}"));
        }
        let Some(Val::I(stride)) = stride.map(|s| &env[*s as usize]) else { return Err("coopmat access without a stride".into()) };
        let lay = self.lay[q.ty as usize].as_ref().ok_or("coopmat pointer")?;
        let (elt, wide) = (lay.size, lay.widest);
        let Some(spot) = self.spot(q, pc, COOP)? else { return Ok(None) };
        let Some((start, step, len)) = spot.array else { return Err("coopmat pointer".into()) };
        if step != elt || !matches!(self.ty(q.ty), Ty::Int { .. } | Ty::Float { .. } | Ty::Vec { .. }) {
            return Err("coopmat pointer".into());
        }
        let base = spot.at;
        if self.var(q.var).0 == sc::WORKGROUP && start != 0 && self.face.blocks.is_empty() {
            return Err("a cooperative matrix in an array inside of a shared struct without a layout, whose alignment nobody states".into());
        }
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
        Ok(Some((f, len.map_or(u64::MAX, |n| start + n), wide)))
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
                mat(i.w[2])?.e.iter().map(|f| self.d.neg(*f)).collect()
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
            COPY_OBJECT | COPY_LOGICAL => g(2).clone(),
            ARRAY_LENGTH => {
                let (Some((_, t, binding)), Some(spare)) = (self.vars[w[2] as usize], self.spare) else { return Err("the length of a buffer".into()) };
                let b = self.bufs.get(&binding).ok_or_else(|| format!("buffer {binding} is not bound"))?;
                let Ty::Struct(ms) = self.ty(t) else { return Err("buffer block".into()) };
                let array = ms.get(w[3] as usize).ok_or("a member that a struct does not have")?;
                let bytes = (2 * b.data.len() as u64 + spare).checked_sub(self.layout(t).at[w[3] as usize]).ok_or("a buffer that ends before its array")?;
                Val::I((bytes / self.layout(*array).stride) as u32)
            }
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
                        Val::C(ys) if matches!(self.ty(w[0]), Ty::Vec { .. }) => xs.extend(ys.iter().cloned()),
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
            VECTOR_INSERT_DYNAMIC => {
                let v = if let Val::Undef = g(2) { blank(self.p, w[0])? } else { g(2).clone() };
                let (Val::C(mut xs), Val::I(k)) = (v, g(4)) else { return Err("insert into a non-vector".into()) };
                *Rc::make_mut(&mut xs).get_mut(*k as usize).ok_or("a component that the vector does not have")? = g(3).clone();
                Val::C(xs)
            }
            F_NEGATE => {
                lift1(g(2), &mut |x| {
                    let f = self.fl(x, "negation of a non-float")?;
                    Ok(Val::F(self.d.neg(f)))
                })?
            }
            DOT => {
                let (Val::C(x), Val::C(y)) = (g(2), g(3)) else { return Err("dot of non-vectors".into()) };
                let mut sum = self.d.konst(0.0);
                for (x, y) in x.iter().zip(y.iter()) {
                    let (x, y) = (self.fl(x, "dot of non-floats")?, self.fl(y, "dot of non-floats")?);
                    let p = self.d.mul(x, y);
                    sum = self.d.add(sum, p);
                }
                Val::F(if to16 { self.d.to16(sum) } else { sum })
            }
            ANY | ALL => {
                let Val::C(xs) = g(2) else { return Err("any or all of a non-vector".into()) };
                let xs = xs.iter().map(|x| if let Val::B(b) = x { Ok(*b) } else { Err("any or all of an undefined value".to_string()) }).collect::<R<Vec<bool>>>()?;
                Val::B(if i.op == ANY { xs.contains(&true) } else { !xs.contains(&false) })
            }
            BITCAST => self.bitcast(w[0], w[2], &g(2).clone())?,
            SELECT => match (g(2), g(3), g(4)) {
                (Val::B(c), x, y) => if *c { x.clone() } else { y.clone() },
                (Val::Undef, ..) => blank(self.p, w[0])?,
                (Val::C(c), Val::C(x), Val::C(y)) => {
                    let mut v = Vec::with_capacity(c.len());
                    for k in 0..c.len() {
                        if D::BITS && matches!(c[k], Val::Undef) {
                            v.push(Val::Undef);
                            continue;
                        }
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
                    27 => {
                        let v = lift1(g(4), &mut |x| { let f = self.fl(x, "exp of a non-float")?; Ok(Val::F(self.d.exp(f))) })?;
                        self.nudge(v, to16, w[1], |x, off| x * (1.0 + off))?
                    }
                    50 => {
                        let p = self.arith(F_MUL, g(4), g(5))?;
                        self.arith(F_ADD, &p, g(6))?
                    }
                    // FAbs, SAbs
                    4 | 5 => {
                        let x = if n == 5 { self.view(i.op, Some(n), w[4], g(4))? } else { g(4).clone() };
                        lift1(&x, &mut |x| match x {
                            Val::I(k) if n == 5 => Ok(Val::I((*k as i32).wrapping_abs() as u32)),
                            Val::K(..) | Val::Undef if n == 5 && D::BITS => Ok(Val::Undef),
                            x if n == 4 => {
                                let f = self.fl(x, "abs of another operand")?;
                                Ok(Val::F(self.d.abs(f)))
                            }
                            _ => Err("abs of another operand".into()),
                        })?
                    }
                    // FClamp and NClamp, UClamp, SClamp: the smaller of the upper limit and the larger of the other two
                    43 | 44 | 45 | 81 => {
                        let (min, max) = match n { 44 => (38, 41), 45 => (39, 42), _ => (37, 40) };
                        let v = [4, 5, 6].map(|k| self.view(i.op, Some(n), w[k], g(k)));
                        let [x, low, high] = v;
                        let low = self.min_max(max, &x?, &low?)?;
                        self.min_max(min, &low, &high?)?
                    }
                    // FMix: x * (1 - a) + y * a
                    46 => {
                        let one = lift1(g(6), &mut |_| Ok(Val::F(self.d.konst(1.0))))?;
                        let b = self.arith(F_SUB, &one, g(6))?;
                        let rest = self.arith(F_MUL, g(4), &b)?;
                        let part = self.arith(F_MUL, g(5), g(6))?;
                        self.arith(F_ADD, &rest, &part)?
                    }
                    // packHalf2x16, unpackHalf2x16
                    58 => {
                        let Val::C(xs) = g(4) else { return Err("packHalf2x16 of a non-vector".into()) };
                        let (a, b) = (self.fl(&xs[0], "packHalf2x16 of non-floats")?, self.fl(&xs[1], "packHalf2x16 of non-floats")?);
                        let x = Val::H2(self.d.to16(a), self.d.to16(b));
                        self.int(x)?
                    }
                    62 => {
                        let h = self.halves(&g(4).clone())?;
                        Val::C(Rc::new(vec![Val::F(h.0), Val::F(h.1)]))
                    }
                    38 | 39 | 41 | 42 | 37 | 40 | 79 | 80 => {
                        let (x, y) = (self.view(i.op, Some(n), w[4], g(4))?, self.view(i.op, Some(n), w[5], g(5))?);
                        self.min_max(n, &x, &y)?
                    }
                    _ if D::BITS => {
                        let a = (4..w.len()).map(|k| self.view(i.op, Some(n), w[k], g(k))).collect::<R<Vec<_>>>()?;
                        let v = self.numeric(n, &a)?;
                        match n {
                            // 2^-11, whatever the result
                            13 | 14 => self.nudge(v, to16, w[1], |x, off| x + off.signum() / 2048.0)?,
                            // 2^-21 where the result is close to 0
                            28 | 30 => self.nudge(v, to16, w[1], |x, off| x + off * x.abs().max(0.25))?,
                            21 | 26 | 29 | 31 | 32 => self.nudge(v, to16, w[1], |x, off| x * (1.0 + off))?,
                            _ => v,
                        }
                    }
                    _ => return Err(format!("extended instruction {n} is not supported")),
                };
                if to16 { self.half(&v)? } else { self.fit(w[0], v)? }
            }
            F_CONVERT => if to16 { self.half(g(2))? } else { g(2).clone() },
            F_ADD | F_SUB | F_MUL | F_DIV => {
                let mut v = self.arith(i.op, g(2), g(3))?;
                if i.op == F_DIV {
                    v = self.nudge(v, to16, w[1], |x, off| x * (1.0 + off / 8.0))?;
                }
                if to16 { self.half(&v)? } else { v }
            }
            // x - y * floor(x / y), and with trunc
            F_MOD | F_REM if D::BITS => {
                let v = lift2(g(2), g(3), &mut |x, y| {
                    let (x, y) = (self.fl(x, "float arithmetic on other operands")?, self.fl(y, "float arithmetic on other operands")?);
                    let (Some(x), Some(y)) = (self.number(x), self.number(y)) else { return Ok(Val::F(self.d.bad(Bad::Unwritten))) };
                    let by = match self.off {
                        Off::Not => x / y,
                        // the quotient may be off, and with it the whole number that is taken of it
                        off => x / y * (1.0 + if off.up(w[1], x / y) { ERROR } else { -ERROR } * if to16 { 1024.0 } else { 1.0 }),
                    };
                    Ok(Val::F(self.d.konst(match (self.off, i.op) {
                        (Off::Not, F_REM) => x % y,
                        (_, F_REM) => x - y * by.trunc(),
                        _ => x - y * by.floor(),
                    })))
                })?;
                if to16 { self.half(&v)? } else { v }
            }
            IS_NAN | IS_INF if D::BITS => lift1(g(2), &mut |x| {
                let f = self.fl(x, "a question about a non-float")?;
                Ok(self.number(f).map_or(Val::Undef, |x| Val::B(i.op == IS_INF && x.is_infinite())))
            })?,
            VECTOR_TIMES_SCALAR => {
                let s = self.fl(g(3), "vector times a non-float")?;
                lift1(g(2), &mut |x| {
                    let x = self.fl(x, "vector times scalar operands")?;
                    let r = self.d.mul(x, s);
                    Ok(Val::F(if to16 { self.d.to16(r) } else { r }))
                })?
            }
            F_ORD_EQUAL..=F_UNORD_GREATER_THAN_EQUAL => {
                let v = lift2(g(2), g(3), &mut |x, y| match (x, y) {
                    (Val::F(_) | Val::Undef, Val::F(_) | Val::Undef) => {
                        let (x, y) = (self.fl(x, "float comparison of other operands")?, self.fl(y, "float comparison of other operands")?);
                        // what is not known is as likely one as the other
                        if D::BITS && (self.d.bits(x).is_none() || self.d.bits(y).is_none()) {
                            return Ok(Val::Undef);
                        }
                        let c = self.d.cmp(x, y);
                        Ok(Val::B(match i.op {
                            F_UNORD_EQUAL => matches!(c, None | Some(Ordering::Equal)),
                            F_UNORD_LESS_THAN => matches!(c, None | Some(Ordering::Less)),
                            F_UNORD_GREATER_THAN => matches!(c, None | Some(Ordering::Greater)),
                            F_UNORD_LESS_THAN_EQUAL => c != Some(Ordering::Greater),
                            F_UNORD_GREATER_THAN_EQUAL => c != Some(Ordering::Less),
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
            LOGICAL_NOT => lift1(g(2), &mut |x| match x { Val::B(b) => Ok(Val::B(!b)), Val::Undef if D::BITS => Ok(Val::Undef), _ => Err("not of a non-boolean".into()) })?,
            LOGICAL_AND | LOGICAL_OR | LOGICAL_EQUAL | LOGICAL_NOT_EQUAL => lift2(g(2), g(3), &mut |x, y| match (x, y) {
                (Val::B(x), Val::B(y)) => Ok(Val::B(match i.op { LOGICAL_AND => *x && *y, LOGICAL_OR => *x || *y, LOGICAL_EQUAL => x == y, _ => x != y })),
                (Val::B(x), Val::Undef) | (Val::Undef, Val::B(x)) => Ok(match i.op {
                    LOGICAL_AND if !*x => Val::B(false),
                    LOGICAL_OR if *x => Val::B(true),
                    _ => Val::Undef,
                }),
                (Val::Undef, Val::Undef) if D::BITS => Ok(Val::Undef),
                _ => Err("logical operation on other operands".into()),
            })?,
            CONVERT_U_TO_F | CONVERT_S_TO_F => {
                let signed = i.op == CONVERT_S_TO_F;
                let x = self.view(i.op, None, w[2], g(2))?;
                let v = lift1(&x, &mut |x| match x {
                    Val::I(k) => Ok(Val::F(self.d.konst(if signed { *k as i32 as f64 } else { *k as f64 }))),
                    Val::K(..) | Val::Undef if D::BITS => Ok(Val::F(self.d.bad(Bad::Unwritten))),
                    _ => Err("int to float of a non-integer".into()),
                })?;
                if to16 { self.half(&v)? } else { v }
            }
            CONVERT_F_TO_S | CONVERT_F_TO_U if D::BITS => {
                let (bits, _) = self.width(w[0]);
                let signed = i.op == CONVERT_F_TO_S;
                let v = lift1(g(2), &mut |x| {
                    let f = self.fl(x, "float to int of a non-float")?;
                    let Some(x) = self.number(f) else { return Ok(Val::Undef) };
                    let (x, top) = (x.trunc(), 2f64.powi(bits as i32 - signed as i32));
                    if x >= top || x < if signed { -top } else { 0.0 } {
                        return Err(format!("conversion of {x}, which does not fit, to an integer of {bits} bits: undefined"));
                    }
                    Ok(Val::I(x as i64 as u32))
                })?;
                self.fit(w[0], v)?
            }
            BIT_FIELD_INSERT | BIT_FIELD_S_EXTRACT | BIT_FIELD_U_EXTRACT => {
                let last = w.len() - 1;
                if self.width(w[0]).0 != 32 {
                    return Err("a bit field of a small integer".into());
                }
                let count = |k: usize| match g(k) {
                    Val::I(x) => Ok(*x),
                    _ => Err("a bit field at a place that is not known".to_string()),
                };
                let (at, n) = (count(last - 1)?, count(last)?);
                let insert = if i.op == BIT_FIELD_INSERT { g(3) } else { g(2) };
                lift2(g(2), insert, &mut |x, y| Ok(word(bits::field(i.op, self.word_of(x)?, self.word_of(y)?, at, n)?)))?
            }
            BIT_REVERSE => {
                let (bits, _) = self.width(w[0]);
                let v = lift1(g(2), &mut |x| {
                    let (x, k) = self.word_of(x)?;
                    Ok(word((x.reverse_bits() >> (32 - bits), k.reverse_bits() >> (32 - bits))))
                })?;
                self.fit(w[0], v)?
            }
            _ => {
                let one = matches!(i.op, S_NEGATE | NOT | BIT_COUNT | U_CONVERT | S_CONVERT);
                if w.len() != if one { 3 } else { 4 } {
                    return Err("unsupported instruction".into());
                }
                let x = self.view(i.op, None, w[2], g(2))?;
                let y = if one { x.clone() } else { self.view(i.op, None, w[3], g(3))? };
                let shift = if bits::shifts(i.op) { self.width(w[0]).0 } else { 32 };
                let v = lift2(&x, &y, &mut |x, y| match (x, y) {
                    // such as what a shuffle gives at the end of the subgroup; a branch, an index or an output refuses it
                    (Val::Undef, Val::I(_) | Val::K(..) | Val::Undef) | (Val::I(_) | Val::K(..), Val::Undef) if !matches!(i.op, U_DIV | S_DIV | U_MOD | S_REM | S_MOD) => Ok(Val::Undef),
                    (Val::B(_) | Val::F(_), _) | (_, Val::B(_) | Val::F(_)) => Err("integer operation on other operands".into()),
                    (_, Val::I(k)) if bits::shifts(i.op) && *k >= shift => Err(format!("shift by {k} of an integer of {shift} bits")),
                    _ if matches!(i.op, U_CONVERT | S_CONVERT) => Ok(word(self.word_of(x)?)),
                    _ => Ok(match bits::int(i.op, self.word_of(x)?, self.word_of(y)?)? {
                        Got::I(x) => word(x),
                        Got::B(b) => Val::B(b),
                        Got::Open => Val::Undef,
                    }),
                })?;
                self.fit(w[0], v)?
            }
        })
    }

    /// Bits and sign of the integers of a type; 32 for all else.
    fn width(&self, t: Id) -> (u32, bool) {
        let t = if let Ty::Vec { e, .. } = self.ty(t) { self.ty(*e) } else { self.ty(t) };
        if let Ty::Int { w, signed } = t { (*w, *signed) } else { (32, false) }
    }

    /// The operand `id` with the value `v` as an instruction reads it (`bits::sign`).
    fn view(&self, o: u16, ext: Option<u32>, id: Id, v: &Val<D::F>) -> R<Val<D::F>> {
        let sign = if self.small { bits::sign(o, ext) } else { None };
        let Some(sign) = sign else { return Ok(v.clone()) };
        // the amount of a shift has no sign
        let bits = self.width(self.m.inst(id).result_type().ok_or("an operand without a type")?).0;
        if bits == 32 { Ok(v.clone()) } else { resize(v, bits, sign) }
    }

    /// A result as an integer of 8 or 16 bits, if the type is one.
    fn fit(&self, t: Id, v: Val<D::F>) -> R<Val<D::F>> {
        match self.width(t) {
            (bits, signed) if bits < 32 => resize(&v, bits, signed),
            _ => Ok(v),
        }
    }

    /// The number, if it is known.
    fn number(&self, f: D::F) -> Option<f64> {
        self.d.bits(f).map(|b| f32::from_bits(b) as f64)
    }

    /// The result of a function or division that a device may compute with an error of a few ULP ("Precision and Operation
    /// of SPIR-V Instructions" in Vulkan), as `f` changes it: `Exec::off`. An error in fp16 is 2^10 times as large, which is 2 ULP there.
    fn nudge(&mut self, v: Val<D::F>, half: bool, id: Id, f: impl Fn(f64, f64) -> f64) -> R<Val<D::F>> {
        if self.off == Off::Not {
            return Ok(v);
        }
        let (how, size) = (self.off, if half { ERROR * 1024.0 } else { ERROR });
        lift1(&v, &mut |x| {
            let y = self.fl(x, "a function without a float result")?;
            Ok(match self.number(y) {
                Some(y) if y.is_finite() => Val::F(self.d.konst(f(y, if how.up(id, y) { size } else { -size }))),
                _ => x.clone(),
            })
        })
    }

    /// Float arithmetic without the rounding to fp16.
    fn arith(&mut self, o: u16, x: &Val<D::F>, y: &Val<D::F>) -> R<Val<D::F>> {
        let what = "float arithmetic on other operands";
        lift2(x, y, &mut |x, y| {
            let (x, y) = (self.fl(x, what)?, self.fl(y, what)?);
            Ok(Val::F(arith(self.d, o, x, y)))
        })
    }

    /// Extended instructions that only the concrete domain has. What SPIR-V leaves undefined is not known.
    fn numeric(&mut self, n: u32, a: &[Val<D::F>]) -> R<Val<D::F>> {
        let round = |x: f64| x.round_ties_even();
        let one = |x: f64| -> Option<f64> {
            Some(match n {
                1 if (x - x.trunc()).abs() == 0.5 => return None, // the direction of a tie is left open by Round
                1 | 2 => round(x),
                3 => x.trunc(),
                6 => if x == 0.0 { 0.0 } else { x.signum() },
                8 => x.floor(),
                9 => x.ceil(),
                10 => x - x.floor(),
                13 => x.sin(),
                14 => x.cos(),
                21 => x.tanh(),
                28 if x > 0.0 => x.ln(),
                29 => x.exp2(),
                30 if x > 0.0 => x.log2(),
                31 if x >= 0.0 => x.sqrt(),
                32 if x > 0.0 => 1.0 / x.sqrt(),
                _ => return None,
            })
        };
        let two = |x: f64, y: f64| -> Option<f64> {
            Some(match n {
                26 if x > 0.0 || x == 0.0 && y > 0.0 => x.powf(y),
                48 => if y < x { 0.0 } else { 1.0 },
                _ => return None,
            })
        };
        let float = |s: &mut Self, x: Option<f64>| Val::F(match x {
            Some(x) => s.d.konst(x),
            None => s.d.bad(Bad::Unwritten),
        });
        let what = "an operand that is not a float";
        match n {
            1..=3 | 6 | 8..=10 | 13 | 14 | 21 | 28..=32 => lift1(&a[0], &mut |x| {
                let x = self.fl(x, what)?;
                let r = self.number(x).and_then(one);
                Ok(float(self, r))
            }),
            26 | 48 => lift2(&a[0], &a[1], &mut |x, y| {
                let (x, y) = (self.fl(x, what)?, self.fl(y, what)?);
                let r = if let (Some(x), Some(y)) = (self.number(x), self.number(y)) { two(x, y) } else { None };
                Ok(float(self, r))
            }),
            // Ldexp; more than 128 is undefined, less than -126 may be 0
            53 => lift2(&a[0], &a[1], &mut |x, e| {
                let x = self.fl(x, what)?;
                let r = if let (Some(x), Val::I(e)) = (self.number(x), e) {
                    let e = *e as i32;
                    (e <= 128).then(|| if e < -126 { 0.0 } else { x * 2f64.powi(e) })
                } else {
                    None
                };
                Ok(float(self, r))
            }),
            // SSign, FindILsb, FindSMsb, FindUMsb
            7 | 73..=75 => lift1(&a[0], &mut |x| {
                let (x, k) = self.word_of(x)?;
                if k != ALL_BITS {
                    return Ok(Val::Undef);
                }
                let top = |x: u32| if x == 0 { -1 } else { 31 - x.leading_zeros() as i32 };
                Ok(Val::I(match n {
                    7 => (x as i32).signum(),
                    73 => if x == 0 { -1 } else { x.trailing_zeros() as i32 },
                    74 => top(if (x as i32) < 0 { !x } else { x }),
                    _ => top(x),
                } as u32))
            }),
            // PackSnorm4x8, PackUnorm4x8, PackSnorm2x16, PackUnorm2x16
            54..=57 => {
                let Val::C(xs) = &a[0] else { return Err("a pack of a non-vector".into()) };
                let (bits, least) = (32 / xs.len() as u32, if n % 2 == 0 { -1.0 } else { 0.0 });
                let scale = 2f64.powi(bits as i32 - (n % 2 == 0) as i32) - 1.0;
                let mut w = (0, ALL_BITS);
                for (k, x) in xs.iter().enumerate() {
                    let x = self.fl(x, what)?;
                    let (at, low) = (k as u32 * bits, ALL_BITS >> (32 - bits));
                    match self.number(x) {
                        Some(x) => w.0 |= (round(x.clamp(least, 1.0) * scale) as i32 as u32 & low) << at,
                        None => w.1 &= !(low << at),
                    }
                }
                Ok(word(w))
            }
            // UnpackSnorm2x16, UnpackUnorm2x16, UnpackSnorm4x8, UnpackUnorm4x8
            60 | 61 | 63 | 64 => {
                let signed = matches!(n, 60 | 63);
                let bits = if n < 62 { 16 } else { 8 };
                let scale = 2f64.powi(bits as i32 - signed as i32) - 1.0;
                let (x, k) = self.word_of(&a[0])?;
                let xs = (0..32 / bits).map(|i| {
                    let r = match cut((x >> (i * bits), k >> (i * bits)), bits, signed) {
                        (x, ALL_BITS) if signed => Some((x as i32 as f64 / scale).max(-1.0)),
                        (x, ALL_BITS) => Some(x as f64 / scale),
                        _ => None,
                    };
                    float(self, r)
                }).collect();
                Ok(Val::C(Rc::new(xs)))
            }
            _ => Err(format!("extended instruction {n} is not supported")),
        }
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
            (Val::F(_) | Val::Undef, Val::F(_) | Val::Undef) if matches!(n, 40 | 80 | 37 | 79) => {
                let what = "float min / max of undefined values";
                let (x, y) = (self.fl(x, what)?, self.fl(y, what)?);
                Val::F(if matches!(n, 40 | 80) { self.d.max(x, y) } else { self.min(x, y) })
            }
            (Val::Undef | Val::K(..), _) | (_, Val::Undef | Val::K(..)) if D::BITS && matches!(n, 38 | 39 | 41 | 42) => Val::Undef,
            _ => return Err(format!("extended instruction {n} on these operands")),
        }))
    }

    /// Conversion of a float or a vector of floats to fp16.
    fn half(&mut self, x: &Val<D::F>) -> R<Val<D::F>> {
        lift1(x, &mut |x| {
            let f = self.fl(x, "conversion of a non-float to fp16")?;
            Ok(Val::F(self.d.to16(f)))
        })
    }

    /// Between vectors of any numbers with as many bits, by way of the bits.
    fn recast(&mut self, rt: Id, from: Id, x: &Val<D::F>) -> R<Val<D::F>> {
        let split = |s: &Self, t: Id| -> R<(usize, Leaf)> {
            let (n, e) = if let Ty::Vec { e, n } = s.ty(t) { (*n as usize, *e) } else { (1, t) };
            Ok((n, s.leaf(e)?))
        };
        let ((n, a), (m, b)) = (split(self, self.m.inst(from).result_type().ok_or("an operand without a type")?)?, split(self, rt)?);
        if n as u32 * a.bytes() != m as u32 * b.bytes() {
            return Err("bitcast size".into());
        }
        let mut words = vec![Val::I(0); (n * a.bytes() as usize).div_ceil(4)];
        for k in 0..n {
            let x = match x {
                Val::C(xs) => &xs[k],
                x => x,
            };
            let at = k * a.bytes() as usize;
            words[at / 4] = self.word_put(&words[at / 4], at as u32 % 4, a, x)?;
        }
        let mut out = Vec::with_capacity(m);
        for k in 0..m {
            let at = k * b.bytes() as usize;
            out.push(self.word_get(&words[at / 4], at as u32 % 4, b)?);
        }
        Ok(if m == 1 { out.pop().unwrap() } else { Val::C(Rc::new(out)) })
    }

    fn bitcast(&mut self, rt: Id, from: Id, x: &Val<D::F>) -> R<Val<D::F>> {
        if D::BITS {
            return self.recast(rt, from, x);
        }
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

/// The low bits of integers, extended to 32 with their sign or with zeros.
fn resize<F: Clone>(v: &Val<F>, bits: u32, signed: bool) -> R<Val<F>> {
    lift1(v, &mut |x| Ok(match x {
        Val::I(x) => word(cut(known(*x), bits, signed)),
        Val::K(x, k) => word(cut((*x, *k), bits, signed)),
        x => x.clone(),
    }))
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
        // an undefined vector
        (Val::C(xs), Val::Undef) => Ok(Val::C(Rc::new(xs.iter().map(|x| f(x, &Val::Undef)).collect::<R<_>>()?))),
        (Val::Undef, Val::C(ys)) => Ok(Val::C(Rc::new(ys.iter().map(|y| f(&Val::Undef, y)).collect::<R<_>>()?))),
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
        Ty::Struct(ms) => Val::C(Rc::new(ms.iter().map(|m| blank(p, *m)).collect::<R<_>>()?)),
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
