//! Strict SPIR-V execution for `tv spec`: one work group at a time, all invocations in lockstep
//! from barrier to barrier, on the exact symbolic values of `sym.rs`.
//!
//! What is not on a list here is an error (`Bad::Unknown`): capabilities, decorations, execution
//! modes, built-ins, storage classes, opcodes, operands. `operands.rs` has the list of all operand words
//! and where each is read. Rules for memory (item 8):
//! - An *agent* is an invocation (OpLoad / OpStore) or one dynamic instance of a cooperative
//!   matrix load / store: any invocation of the subgroup may perform it, so it is not ordered
//!   with the scalar accesses or the other cooperative accesses of its own subgroup.
//! - Two accesses of one shared scalar by different agents, one of them a write, are a race
//!   unless an OpControlBarrier lies between them with execution scope Workgroup, memory scope
//!   Workgroup or wider, acquire and release semantics and the WorkgroupMemory bit, and both
//!   accesses are non-private and made available / visible at Workgroup scope or wider.
//! - All invocations reach the same dynamic instance of each control barrier, and all invocations of a
//!   subgroup the same dynamic instances of cooperative-matrix instructions with the same operands:
//!   load, store, multiply-add, and arithmetic and construction of matrices
//!   (SPV_KHR_cooperative_matrix, tangled instructions).
//! - *Reconvergence* (SPIR-V 2.2.5). Two invocations are at the same dynamic instance if they came the
//!   same way: the same calls and loop iterations and the same targets of all conditional branches.
//!   Where the ways of the work group have parted, only this brings them together again: "if control
//!   flow is uniform upon entry into a structured loop or selection, and all invocations leave that loop
//!   or selection via the header block's declared merge block, then control flow reconverges to be
//!   uniform at that merge block". All invocations are those of the work group, also for an instruction
//!   that only a subgroup has to execute together. So nothing reconverges at a block that is not a
//!   merge block (the next case of a switch), at the next iteration of a loop (after a `continue`), after
//!   a return from inside a construct, or in a construct that not every invocation entered. A barrier or
//!   matrix instruction that is reached so is UNKNOWN: drivers may bring the invocations together there,
//!   but nothing promises it. `Machine::converged` does this, from the logs in `Inv::log`.
//!   OpPhi or OpSelect of a matrix is poison if the subgroup does not agree on the predecessor or
//!   the condition. Copies of matrices (function calls, private variables, composites) that a
//!   subgroup does not execute together are not decided.
//! - A cooperative-matrix access goes to a shared array (of arrays) of scalars, vec2 or vec4. Its
//!   pointer, counted from the start of the variable, and its stride are multiples of the lesser
//!   of 16 bytes and the size of a row (VUID-RuntimeSpirv-OpCooperativeMatrixLoadKHR-08986).
//! - Which of two elements a cooperative store writes to the same place is not defined.
//! Behaviour that is undefined when an instruction is executed is a fault even if nothing uses the
//! result (`faulty`, `chain`): an integer division by 0 or one that overflows, and an index outside a
//! vector or array of known size. A result that is only poison counts where it is used.
//! - An OpControlBarrier with execution scope Subgroup is reached by the whole subgroup; with
//!   memory scope Subgroup or wider, acquire and release semantics and the WorkgroupMemory bit it
//!   orders the shared accesses of that subgroup (scalar and cooperative) with each other, and
//!   nothing else. Accesses of different subgroups stay unordered (item 12).
//! - Operations over the subgroup (`groups.rs`): `Machine::meet`. They bring the invocations of a subgroup together and
//!   order no shared memory. All of the subgroup has to take part, else the answer is UNKNOWN.
//! - The length of a buffer (OpArrayLength): `tv conv2d` runs a kernel that reads it with two sizes (`Dispatch::spare`).
//! - The elements of a cooperative matrix an invocation sees through an index are an equal share
//!   of the matrix; which ones is up to the implementation. The tool has two mappings (`Elems`).
//! Without a race the result of an interval does not depend on the order in which its
//! invocations run, so running them one after the other gives the result of every schedule.

use std::collections::HashMap;
use std::rc::Rc;
use std::sync::atomic::{AtomicU64, Ordering};

use super::sym::{cst, Arena, Atoms, Bad, Kind as Undefined, Mat, Op, E, R, S, ZERO};
use super::{operands, Kind, Violation};
use crate::groups;
use crate::rules::{self, Lit, Trail, Way};
use crate::spirv::{decode_string, op, op_name, Id, Inst, Module};

pub mod sc {
    pub const UNIFORM_CONSTANT: u32 = 0;
    pub const INPUT: u32 = 1;
    pub const UNIFORM: u32 = 2;
    pub const WORKGROUP: u32 = 4;
    pub const PRIVATE: u32 = 6;
    pub const FUNCTION: u32 = 7;
    pub const PUSH_CONSTANT: u32 = 9;
    pub const STORAGE_BUFFER: u32 = 12;
}

fn unk<T>(s: impl Into<String>) -> R<T> {
    Err(Bad::Unknown(s.into()))
}
fn name(o: u16) -> &'static str {
    op_name(o).unwrap_or("?")
}

#[derive(Clone, Debug)]
pub enum T {
    Void,
    Bool,
    Int,
    /// An integer of 8 or 16 bits, and whether it is signed. A value of it is a word with zeros above it, for either
    /// sign: an instruction that reads it as a signed number extends it (`Prog::seen_as`).
    Small(u32, bool),
    Float(u32),
    Vec(Id, u32),
    Arr(Id, u32),
    /// runtime array with its stride in bytes
    RtArr(Id, u32),
    /// members and their byte offsets (if decorated)
    Struct(Vec<Id>, Vec<Option<u32>>),
    Ptr(u32, Id),
    Image { dim: u32, sampled: u32, fmt: u32, plain: bool },
    Sampled(Id),
    Coop { comp: Id, rows: u32, cols: u32, usage: u32 },
    Func,
}

#[derive(Clone, Debug)]
pub enum V {
    /// No value (a register not written yet).
    None,
    S(S),
    C(Rc<[V]>),
    P(Ptr),
    Img(u32),
    Mat(u32),
    /// The elements of a cooperative matrix this invocation holds, after a write to one of them.
    Own(Rc<[E]>),
}

/// Slot (one scalar or matrix) for Function, Private, Input and Workgroup storage; byte offset
/// for Uniform, PushConstant and StorageBuffer.
#[derive(Clone, Debug)]
pub struct Ptr {
    sc: u32,
    var: Id,
    off: u64,
    ty: Id,
    /// end (slot) of the innermost array it points into
    lim: u64,
    /// element of the cooperative matrix (of type `mat`) in the slot
    el: Option<u32>,
    mat: Id,
    /// an index was out of bounds (reported by `chain`): the pointer must not be used
    bad: bool,
    /// the variable or a pointer on the way is decorated RelaxedPrecision
    relaxed: bool,
}

// ---------------------------------------------------------------- resources

/// What an image binding holds.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum Img {
    Out,
    Input,
    Bias,
    /// The tensor of zeros the host binds in place of a bias.
    Zeros,
    Residual,
    Scale,
    /// an operand of the epilogue that this question does not have: the host binds some other tensor
    Absent,
    /// The matrix of the im2col route, as its gather dispatches left it (`Iface::gathered`).
    Gathered,
}

/// `E::U` of an element of the packed weight to which the pack shader wrote poison.
pub const POISONED: u32 = u32::MAX;

pub enum Buf<'a> {
    /// The serialized weight: f16 element i.
    WeightSrc { len: u64, live: Option<Live> },
    /// The packed weight (f16 elements; None: never written).
    Packed(&'a [Option<E>]),
    /// Written by the pack shader: size in f16 elements.
    PackOut { len: u64 },
    /// Weights a dispatch reads and scratch it writes after them: what the buffer held before the
    /// dispatch, and who read each element (0 nobody, otherwise `who`, u64::MAX several).
    ReadWrite { init: &'a [Option<E>], readers: &'a [AtomicU64] },
}

impl Buf<'_> {
    /// Its size in f16 elements.
    fn len(&self) -> u64 {
        match self {
            Buf::WeightSrc { len, .. } | Buf::PackOut { len } => *len,
            Buf::Packed(v) | Buf::ReadWrite { init: v, .. } => v.len() as u64,
        }
    }
}

/// The host copies the taps [ki0, ki0 + kh) x [kj0, kj0 + kw) of a kernel of `full` = [K_h, K_w]
/// before packing (slice_conv2d_weight).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Live {
    pub ki0: u32,
    pub kh: u32,
    pub kj0: u32,
    pub kw: u32,
    pub full: [u32; 2],
}
impl Live {
    /// Element of the whole weight that element `i` of the copy is.
    pub fn source(&self, i: u64) -> u64 {
        let (kh, kw) = (self.kh as u64, self.kw as u64);
        let (rest, t) = (i / (kh * kw), i % (kh * kw));
        (rest * self.full[0] as u64 + self.ki0 as u64 + t / kw) * self.full[1] as u64 + self.kj0 as u64 + t % kw
    }
}

/// Invocation number of a dispatch, never 0.
pub fn who(group: u64, lid: u32) -> u64 {
    group << 16 | (lid as u64 + 1)
}

/// The first instruction, if any, through which the module sees the size of its work group or the
/// division of the dispatch into work groups: built-ins other than the global id, shared memory, and
/// any use of the constants that set the local size (specialization ids 0 to 2). An operand that is a
/// literal but equals such an id counts too, and so does the initializer of a variable. A control
/// barrier counts because invocations past the grid, which may return before it, share the work group.
/// (`Machine::new` sees to the subgroup built-ins.)
pub fn sees_work_group(m: &Module) -> Option<String> {
    let of = |d: u32, v: &dyn Fn(u32) -> bool| -> Vec<Id> {
        m.insts.iter().filter(|i| i.op == op::DECORATE && i.w[1] == d && i.w.get(2).is_some_and(|x| v(*x))).map(|i| i.w[0]).collect()
    };
    let size = of(11, &|b| b == 25);
    let mut ids = of(1, &|s| s < 3);
    ids.extend(&size);
    for i in &m.insts {
        let sees = match i.op {
            op::DECORATE | op::NAME | op::CONSTANT | op::EXECUTION_MODE | op::EXECUTION_MODE_ID | op::ENTRY_POINT => false,
            op::VARIABLE => {
                i.w[2] == sc::WORKGROUP
                    || i.w[2] == sc::INPUT && !matches!(m.builtin(i.w[1]), Some(28 | 36 | 38 | 40 | 41))
                    || i.w[3..].iter().any(|x| ids.contains(x))
            }
            op::CONTROL_BARRIER => true,
            o if groups::is(o) => true,
            // gl_WorkGroupSize itself
            _ if i.result().is_some_and(|r| ids.contains(&r)) => false,
            _ => i.w.iter().any(|x| ids.contains(x)),
        };
        if sees {
            return Some(format!("{} at word {}", name(i.op), i.word));
        }
    }
    None
}

/// Whether the module takes its work-group size from the specialization constants 0, 1 and 2, as the
/// host sets it (the third may be the literal 1). If it fixes the size itself, the number of work
/// groups the host derives from its own size does not belong to it.
pub fn size_from_constants(m: &Module) -> bool {
    let given = |ids: &[Id]| {
        ids.len() == 3
            && (0..3).all(|k| {
                let c = m.inst(ids[k as usize]);
                c.op == op::SPEC_CONSTANT && m.spec_id(c.w[1]) == Some(k) || k == 2 && c.op == op::CONSTANT && c.w[2] == 1
            })
    };
    let ids: Vec<Id> = m.insts.iter().filter(|i| i.op == op::DECORATE && i.w[1] == 11 && i.w[2] == 25).map(|i| i.w[0]).collect();
    match ids[..] {
        // WorkgroupSize wins over every execution mode
        [id] => m.inst(id).op == op::SPEC_CONSTANT_COMPOSITE && given(&m.inst(id).w[2..]),
        // LocalSizeId, which glslc writes for Vulkan 1.3
        [] => m.insts.iter().any(|i| i.op == op::EXECUTION_MODE_ID && i.w[1] == 38 && given(&i.w[2..])),
        _ => false,
    }
}

/// Everything a module can see of its dispatch, by binding.
pub struct Iface<'a> {
    pub at: Atoms,
    pub images: Vec<(u32, &'static str, Img, Vec<u32>)>,
    pub ubos: Vec<(u32, &'static str, Vec<S>)>,
    pub bufs: Vec<(u32, &'static str, Buf<'a>)>,
    pub push: Vec<S>,
    /// `Img::Gathered`: lane l of texel (x, y, z) at 4 * (x + W * (y + H * z)) + l; None: never written
    pub gathered: &'a [Option<E>],
    /// Why values that another dispatch wrote are undefined, and whether they are poison: `E::U(i)`
    /// in `gathered` and `bufs` is number i here, not of the arena. (`POISONED`: see there.)
    pub undefined: &'a [(String, bool)],
}
impl Iface<'_> {
    fn stored(&self, ar: &mut Arena, e: E) -> E {
        match e {
            E::U(POISONED) => E::U(ar.poison("an element of the packed weight to which the pack shader wrote poison")),
            E::U(i) => {
                let (why, poison) = &self.undefined[i as usize];
                E::U(ar.no_value(why, if *poison { Undefined::Poison } else { Undefined::Nan }))
            }
            _ => e,
        }
    }
}

// ---------------------------------------------------------------- the prepared module

pub type Spec = HashMap<u32, u32>;

pub struct Prog<'m> {
    pub m: &'m Module,
    types: Vec<Option<T>>,
    /// result type of every id (0: none)
    rtype: Vec<Id>,
    /// position of every label
    label: Vec<usize>,
    coop_const: HashMap<Id, (u32, u32)>,
    consts: Vec<V>,
    /// the word of every OpSpecConstant in this question
    spec_word: HashMap<Id, u32>,
    func: HashMap<Id, usize>,
    glsl: Id,
    /// the first OpFunction
    first: usize,
    pub local: [u32; 3],
    /// Function and Private variables: (first slot, slots); Workgroup: likewise in shared memory
    var_at: HashMap<Id, (u64, u64)>,
    priv_vars: Vec<Id>,
    priv_slots: usize,
    shared_slots: usize,
    shared_vars: Vec<Id>,
    /// per instruction: a Workgroup access that is not (non-private and available / visible at
    /// Workgroup scope)
    weak: Vec<bool>,
    has_weak: bool,
    /// there is a barrier with execution scope Subgroup that orders shared memory
    sub: bool,
    /// there are operations over the subgroup
    groups: bool,
    /// there are integers of 8 or 16 bits
    small: bool,
    /// per instruction: what it does with cooperative matrices
    tangle: Vec<Tangle>,
    /// there is an instruction that invocations have to execute together (a control barrier or one on
    /// matrices), so the ways of the invocations are compared
    tangled: bool,
    /// ids decorated RelaxedPrecision (a member never is: `operands::decoration`)
    relaxed: Vec<bool>,
    /// variables declared NonWritable, NonReadable (themselves or a member of their block)
    no_write: Vec<Id>,
    no_read: Vec<Id>,
}

/// How an instruction other than coopMatLoad / Store / MulAdd handles cooperative matrices.
#[derive(Clone, Copy, PartialEq, Debug)]
enum Tangle {
    /// no matrix involved
    No,
    /// arithmetic on or construction of a matrix: the subgroup must execute it together
    Strict,
    /// OpPhi, OpSelect: poison if the subgroup does not agree
    Choice,
    /// moves a matrix (or something that contains one)
    Move,
}

const CAPS: [(u32, &str); 21] = [
    (1, "Shader"),
    (9, "Float16"),
    (22, "Int16"),
    (39, "Int8"),
    (61, "GroupNonUniform"),
    (62, "GroupNonUniformVote"),
    (63, "GroupNonUniformArithmetic"),
    (64, "GroupNonUniformBallot"),
    (65, "GroupNonUniformShuffle"),
    (66, "GroupNonUniformShuffleRelative"),
    (67, "GroupNonUniformClustered"),
    (68, "GroupNonUniformQuad"),
    (6026, "GroupNonUniformRotateKHR"),
    (4448, "StorageBuffer8BitAccess"),
    (4449, "UniformAndStorageBuffer8BitAccess"),
    (4433, "StorageBuffer16BitAccess"),
    (4434, "UniformAndStorageBuffer16BitAccess"),
    (5345, "VulkanMemoryModel"),
    (5346, "VulkanMemoryModelDeviceScope"),
    (6022, "CooperativeMatrixKHR"),
    (50, "ImageQuery"),
];

impl<'m> Prog<'m> {
    pub fn new(m: &'m Module, spec: &Spec) -> R<Prog<'m>> {
        let mut p = Prog {
            m,
            types: vec![None; m.bound as usize],
            rtype: vec![0; m.bound as usize],
            label: vec![0; m.bound as usize],
            coop_const: HashMap::new(),
            consts: vec![V::None; m.bound as usize],
            spec_word: HashMap::new(),
            func: HashMap::new(),
            glsl: 0,
            first: m.insts.iter().position(|i| i.op == op::FUNCTION).unwrap_or(m.insts.len()),
            local: [0; 3],
            var_at: HashMap::new(),
            priv_vars: vec![],
            priv_slots: 0,
            shared_slots: 0,
            shared_vars: vec![],
            weak: vec![false; m.insts.len()],
            has_weak: false,
            sub: false,
            groups: m.insts.iter().any(|i| groups::is(i.op)),
            small: m.insts.iter().any(|i| i.op == op::TYPE_INT && i.w[1] < 32),
            tangle: vec![Tangle::No; m.insts.len()],
            tangled: m.insts.iter().any(|i| groups::is(i.op) || matches!(i.op, op::CONTROL_BARRIER | op::TYPE_COOPERATIVE_MATRIX_KHR)),
            relaxed: vec![false; m.bound as usize],
            no_write: vec![],
            no_read: vec![],
        };
        let mut ar = Arena::default();
        let mut offsets: HashMap<(Id, u32), u32> = HashMap::new();
        let (mut entries, mut local, mut local_id, mut wgs) = (0, None, None, None);
        let (mut nw, mut nr): (Vec<Id>, Vec<Id>) = (vec![], vec![]);
        for i in &m.insts {
            operands::known(m, i).map_err(Bad::Unknown)?;
            let w = &i.w;
            match i.op {
                op::CAPABILITY if !CAPS.iter().any(|c| c.0 == w[0]) => return unk(format!("capability {}", w[0])),
                op::ENTRY_POINT => {
                    entries += 1;
                    if w[0] != 5 || entries > 1 {
                        return unk("not a module with one compute entry point");
                    }
                }
                op::EXECUTION_MODE => {
                    if local.replace([w[2], w[3], w[4]]).is_some() {
                        return unk("two work-group sizes");
                    }
                }
                op::EXECUTION_MODE_ID => {
                    if w[1] != 38 {
                        return unk(format!("execution mode {}", w[1]));
                    }
                    local_id = Some([w[2], w[3], w[4]]);
                }
                op::DECORATE => {
                    match w[1] {
                        0 => p.relaxed[w[0] as usize] = true,
                        24 => nw.push(w[0]),
                        25 => nr.push(w[0]),
                        _ => {}
                    }
                    if w[1] == 34 && w[2] != 0 {
                        return unk("descriptor set other than 0");
                    }
                    if w[1] == 11 && w[2] == 25 && wgs.replace(w[0]).is_some() {
                        return unk("two objects decorated WorkgroupSize");
                    }
                }
                op::MEMBER_DECORATE => {
                    match w[2] {
                        35 => drop(offsets.insert((w[0], w[1]), w[3])),
                        24 => nw.push(w[0]),
                        25 => nr.push(w[0]),
                        _ => {}
                    }
                }
                op::EXT_INST_IMPORT => {
                    let n = decode_string(&w[1..]).0;
                    if n != "GLSL.std.450" {
                        return unk(format!("instruction set {n}"));
                    }
                    p.glsl = w[0];
                }
                _ => {}
            }
        }
        for (k, i) in m.insts.iter().enumerate() {
            let w = &i.w;
            if let Some(t) = i.result_type() {
                p.rtype[w[1] as usize] = t;
            }
            if i.op == op::LABEL {
                p.label[w[0] as usize] = k;
            }
            let dup = |p: &Prog, id: Id| -> R<u32> { p.k32(id) };
            match i.op {
                op::TYPE_VOID => { p.types[w[0] as usize] = Some(T::Void); }
                op::TYPE_BOOL => { p.types[w[0] as usize] = Some(T::Bool); }
                op::TYPE_INT => {
                    p.types[w[0] as usize] = Some(match w[1] {
                        32 => T::Int,
                        8 | 16 => T::Small(w[1], w[2] == 1),
                        n => return unk(format!("{n}-bit integers")),
                    });
                }
                op::TYPE_FLOAT => {
                    if w[1] != 16 && w[1] != 32 || w.len() > 2 {
                        return unk(format!("{}-bit floats or another float encoding", w[1]));
                    }
                    p.types[w[0] as usize] = Some(T::Float(w[1]));
                }
                op::TYPE_VECTOR => { p.types[w[0] as usize] = Some(T::Vec(w[1], w[2])); }
                op::TYPE_ARRAY => {
                    let n = dup(&p, w[2])?;
                    if n == 0 {
                        return unk("an array of length 0");
                    }
                    p.types[w[0] as usize] = Some(T::Arr(w[1], n));
                }
                op::TYPE_RUNTIME_ARRAY => {
                    let s = m.decoration(w[0], 6).map(|v| v[0]).unwrap_or(0);
                    p.types[w[0] as usize] = Some(T::RtArr(w[1], s));
                }
                op::TYPE_STRUCT => {
                    let off = (0..w.len() as u32 - 1).map(|k| offsets.get(&(w[0], k)).copied()).collect();
                    p.types[w[0] as usize] = Some(T::Struct(w[1..].to_vec(), off));
                }
                op::TYPE_POINTER => { p.types[w[0] as usize] = Some(T::Ptr(w[1], w[2])); }
                op::TYPE_FUNCTION => { p.types[w[0] as usize] = Some(T::Func); }
                op::TYPE_IMAGE => {
                    let plain = matches!(p.types[w[1] as usize], Some(T::Float(32))) && w[3] == 0 && w[4] == 0 && w[5] == 0;
                    p.types[w[0] as usize] = Some(T::Image { dim: w[2], sampled: w[6], fmt: w[7], plain });
                }
                op::TYPE_SAMPLED_IMAGE => { p.types[w[0] as usize] = Some(T::Sampled(w[1])); }
                op::TYPE_COOPERATIVE_MATRIX_KHR => {
                    if dup(&p, w[2])? != 3 {
                        return unk("cooperative matrix with a scope other than Subgroup");
                    }
                    let t = T::Coop { comp: w[1], rows: dup(&p, w[3])?, cols: dup(&p, w[4])?, usage: dup(&p, w[5])? };
                    if let T::Coop { rows, cols, .. } = t {
                        if rows == 0 || cols == 0 || rows as u64 * cols as u64 > 1 << 16 {
                            return unk(format!("a cooperative matrix of {rows} x {cols}"));
                        }
                    }
                    if dup(&p, w[5])? > 2 {
                        return unk("cooperative matrix with a use other than A, B or accumulator");
                    }
                    if !matches!(p.ty(w[1])?, T::Float(_)) {
                        return unk("cooperative matrix of a type other than f16 or f32");
                    }
                    p.types[w[0] as usize] = Some(t);
                }
                op::TYPE_MATRIX | op::TYPE_SAMPLER => return unk(name(i.op)),
                op::CONSTANT_TRUE => p.consts[w[1] as usize] = V::S(S::B(true)),
                op::CONSTANT_FALSE => p.consts[w[1] as usize] = V::S(S::B(false)),
                op::SPEC_CONSTANT_TRUE | op::SPEC_CONSTANT_FALSE => {
                    let v = m.spec_id(w[1]).and_then(|s| spec.get(&s)).map(|x| *x != 0).unwrap_or(i.op == op::SPEC_CONSTANT_TRUE);
                    p.consts[w[1] as usize] = V::S(S::B(v));
                }
                op::CONSTANT | op::SPEC_CONSTANT => {
                    let mut b = w[2];
                    if i.op == op::SPEC_CONSTANT {
                        if let Some(x) = m.spec_id(w[1]).and_then(|s| spec.get(&s)) {
                            b = *x;
                        }
                        p.spec_word.insert(w[1], b);
                    }
                    p.consts[w[1] as usize] = V::S(match p.ty(w[0])? {
                        T::Int => S::I(b),
                        T::Small(..) if i.op == op::SPEC_CONSTANT => return unk("a specialization constant of 8 or 16 bits"),
                        T::Small(n, _) => S::I(cut(b, *n)),
                        T::Float(32) => S::F(cst(f32::from_bits(b) as f64)),
                        T::Float(_) => S::F(cst(crate::value::f16_value(b as u16))),
                        t => return unk(format!("constant of type {t:?}")),
                    });
                }
                op::CONSTANT_COMPOSITE | op::SPEC_CONSTANT_COMPOSITE => {
                    let parts: Vec<V> = w[2..].iter().map(|x| p.konst(*x)).collect::<R<_>>()?;
                    p.fits(w[0], parts.len())?;
                    p.consts[w[1] as usize] = match p.ty(w[0])? {
                        // matrices live in the arena of a run: kept as the scalar, see `val`
                        T::Coop { rows, cols, .. } => {
                            let d = (*rows, *cols);
                            p.coop_const.insert(w[1], d);
                            parts[0].clone()
                        }
                        _ => V::C(parts.into()),
                    };
                }
                op::CONSTANT_NULL => {
                    if let T::Coop { rows, cols, .. } = p.ty(w[0])? {
                        let d = (*rows, *cols);
                        p.coop_const.insert(w[1], d);
                    }
                    let v = p.zero(w[0])?;
                    p.consts[w[1] as usize] = v;
                }
                op::UNDEF => {
                    // module-scope or in a function: undefined wherever it is read
                    if k < p.first {
                        p.consts[w[1] as usize] = V::S(S::U(u32::MAX));
                    }
                }
                op::SPEC_CONSTANT_OP => {
                    let o = w[2] as u16;
                    let v = match o {
                        op::COMPOSITE_EXTRACT => extract(&p.konst(w[3])?, &w[4..])?,
                        op::VECTOR_SHUFFLE => shuffle(&p.konst(w[3])?, &p.konst(w[4])?, &w[5..])?,
                        op::COMPOSITE_INSERT => {
                            let mut c = p.konst(w[4])?;
                            insert(&mut c, &w[5..], p.konst(w[3])?)?;
                            c
                        }
                        _ => {
                            let a: Vec<V> = w[3..].iter().map(|x| p.konst(*x)).collect::<R<_>>()?;
                            if p.relaxed[w[1] as usize] {
                                relaxed_operands(None, o, &a)?;
                            }
                            let v = match p.calc(&mut ar, None, o, w[0], &w[3..], &a) {
                                Err(Bad::Behaviour(_)) => return unk("a specialization constant that is not a number"),
                                v => v?,
                            };
                            if !concrete(&v) || ar.any_rounded() || ar.doubt.is_some() {
                                return unk("a specialization constant that is not a number, or was rounded");
                            }
                            v
                        }
                    };
                    p.consts[w[1] as usize] = v;
                }
                op::FUNCTION => { p.func.insert(w[1], k); }
                op::VARIABLE => p.variable(i)?,
                // a pointer made from a relaxed one is relaxed
                op::ACCESS_CHAIN | op::IN_BOUNDS_ACCESS_CHAIN => p.relaxed[w[1] as usize] |= p.relaxed[w[2] as usize],
                op::COPY_OBJECT if matches!(p.ty(w[0])?, T::Ptr(..)) => p.relaxed[w[1] as usize] |= p.relaxed[w[2] as usize],
                _ => {}
            }
            if let (Some(_), true) = (i.result_type(), k < p.first) {
                if p.relaxed[w[1] as usize] {
                    narrow(&p.consts[w[1] as usize])?;
                }
            }
        }
        p.local = match wgs {
            Some(id) => {
                let v = p.konst(id)?;
                let g = |k: u32| extract(&v, &[k]).and_then(|x| match x { V::S(S::I(n)) => Ok(n), _ => unk("work-group size") });
                [g(0)?, g(1)?, g(2)?]
            }
            None => match (local, local_id) {
                (Some(l), None) => l,
                (None, Some(l)) => [p.k32(l[0])?, p.k32(l[1])?, p.k32(l[2])?],
                _ => return unk("no work-group size, or two"),
            },
        };
        if p.local.iter().any(|x| *x == 0) || p.local.iter().map(|x| *x as u64).product::<u64>() > 4096 {
            return unk(format!("work-group size {:?}", p.local));
        }
        let pointees: Vec<Id> = m.insts.iter().filter(|i| i.op == op::VARIABLE).filter_map(|i| match p.ty(i.w[0]) { Ok(T::Ptr(_, t)) => Some(*t), _ => None }).collect();
        if nw.iter().chain(&nr).any(|x| m.inst(*x).op != op::VARIABLE && !pointees.contains(x)) {
            return unk("NonWritable or NonReadable on a member of something that is not the block of a variable");
        }
        crate::rules::no_alias(m, &|id| p.pointer(id))?;
        let mut out = 0;
        for i in m.insts.iter().filter(|i| i.op == op::VARIABLE) {
            let T::Ptr(_, t) = *p.ty(i.w[0])? else { unreachable!() };
            if nw.contains(&i.w[1]) || nw.contains(&t) {
                p.no_write.push(i.w[1]);
            }
            if nr.contains(&i.w[1]) || nr.contains(&t) {
                p.no_read.push(i.w[1]);
            }
            out += (m.binding(i.w[1]) == Some(0)) as u32;
        }
        if out > 1 {
            return unk("two variables for the output, which may alias");
        }
        if !p.shared_vars.is_empty() && m.memory_model().1 != 3 {
            return unk("shared memory under a memory model other than Vulkan");
        }
        for k in 0..m.insts.len() {
            p.tangle[k] = p.tangle_of(&m.insts[k]);
            if let Some((ptr, ops, write)) = shared_access(&m.insts[k]) {
                // Aligned N is a promise; the type of the pointee is all that is known here
                if let [mask, n, ..] = ops {
                    if let (true, T::Ptr(_, t)) = (mask & 2 != 0, p.ty(p.type_of(ptr)?)?) {
                        if p.layout(*t)?.is_none_or(|l| *n == 0 || l.1 % *n as u64 != 0) {
                            return unk(format!("an access that promises an alignment of {n} bytes, more than its type has"));
                        }
                    }
                }
                if crate::analysis::root_var(m, ptr).map(|v| m.inst(v).w[2]) != Some(sc::WORKGROUP) {
                    // a pointer passed to a function: its operands are checked all the same
                    if crate::analysis::root_var(m, ptr).is_some() {
                        continue;
                    }
                }
                p.weak[k] = !p.synchronized(ops, write)?;
                p.has_weak |= p.weak[k];
            }
        }
        for i in m.insts.iter().filter(|i| i.op == op::CONTROL_BARRIER) {
            p.sub |= orders_subgroup(p.k32(i.w[0])?, p.k32(i.w[1])?, p.k32(i.w[2])?);
        }
        Ok(p)
    }

    /// The number of constituents of a composite has to be that of its type. (`spirv-val` compares it with
    /// the default of a specialization constant, if at all.)
    fn fits(&self, t: Id, n: usize) -> R<()> {
        let want = match self.ty(t)? {
            T::Vec(_, k) | T::Arr(_, k) => *k as usize,
            T::Struct(ms, _) => ms.len(),
            T::Coop { .. } => 1,
            t => return unk(format!("a composite of type {t:?}")),
        };
        if n == want { Ok(()) } else { unk(format!("a composite of {n} constituents, its type has {want}")) }
    }

    /// The storage class of a value that is a pointer.
    fn pointer(&self, id: Id) -> R<Option<u32>> {
        Ok(if let T::Ptr(c, _) = self.ty(self.type_of(id)?)? { Some(*c) } else { None })
    }

    /// See `rules::frozen`.
    pub fn frozen(&self) -> R<Vec<u32>> {
        rules::frozen(self.m, &self.spec_word, &|t, id| self.lit(t, &self.konst(id)?))
    }
    fn lit(&self, t: Id, v: &V) -> R<Option<Lit>> {
        if !concrete(v) {
            return Ok(None);
        }
        Ok(Some(match (self.ty(t)?, v) {
            (T::Bool, V::S(S::B(b))) => Lit::B(*b),
            (T::Int, V::S(S::I(x))) => Lit::I(*x),
            (T::Vec(e, _), V::C(xs)) if matches!(self.ty(*e)?, T::Bool | T::Int) => {
                let part = |x| self.lit(*e, x)?.ok_or(Bad::Unknown("a specialization constant that is not a number".into()));
                Lit::V(*e, xs.iter().map(part).collect::<R<_>>()?)
            }
            _ => return Ok(None),
        }))
    }

    /// Whether a value of the type is or contains a cooperative matrix.
    fn holds_matrix(&self, t: Id) -> bool {
        match self.types.get(t as usize) {
            Some(Some(T::Coop { .. })) => true,
            Some(Some(T::Arr(e, _))) => self.holds_matrix(*e),
            Some(Some(T::Struct(ms, _))) => ms.iter().any(|m| self.holds_matrix(*m)),
            _ => false,
        }
    }

    fn tangle_of(&self, i: &Inst) -> Tangle {
        let w = &i.w;
        let of = |id: &Id| self.holds_matrix(self.rtype[*id as usize]);
        let result = i.result_type().is_some_and(|t| self.holds_matrix(t));
        match i.op {
            op::COOPERATIVE_MATRIX_LOAD_KHR | op::COOPERATIVE_MATRIX_STORE_KHR | op::COOPERATIVE_MATRIX_MUL_ADD_KHR => Tangle::No,
            op::CONSTANT_COMPOSITE | op::SPEC_CONSTANT_COMPOSITE | op::CONSTANT_NULL | op::UNDEF | op::FUNCTION | op::FUNCTION_PARAMETER => Tangle::No,
            op::PHI | op::SELECT if result => Tangle::Choice,
            op::STORE if of(&w[1]) => Tangle::Move,
            op::RETURN_VALUE if of(&w[0]) => Tangle::Move,
            op::FUNCTION_CALL if result || w[3..].iter().any(of) => Tangle::Move,
            op::COMPOSITE_EXTRACT if of(&w[2]) => Tangle::Move,
            op::LOAD | op::COPY_OBJECT | op::COPY_LOGICAL | op::COMPOSITE_INSERT if result => Tangle::Move,
            op::COMPOSITE_CONSTRUCT if result && !matches!(self.types[w[0] as usize], Some(T::Coop { .. })) => Tangle::Move,
            _ if result => Tangle::Strict,
            _ => Tangle::No,
        }
    }

    /// What in the module depends on the subgroup size or on which invocations form a subgroup.
    fn subgroup_use(&self) -> R<Option<String>> {
        for i in &self.m.insts {
            let w = &i.w;
            if groups::is(i.op) {
                return Ok(Some(name(i.op).to_string()));
            }
            let scopes = match i.op {
                // every built-in but the work-group and invocation ids and sizes
                op::VARIABLE if w[2] == sc::INPUT => match self.m.builtin(w[1]) {
                    Some(24..=29) => continue,
                    b => return Ok(Some(format!("{} with built-in {}", self.m.name(w[1]), b.map_or("none".into(), |b| b.to_string())))),
                },
                op::TYPE_COOPERATIVE_MATRIX_KHR => return Ok(Some("a cooperative matrix".into())),
                op::CONTROL_BARRIER => vec![w[0], w[1]],
                op::MEMORY_BARRIER => vec![w[0]],
                _ => match shared_access(i) {
                    // memory operands: the scopes of MakePointerAvailable and MakePointerVisible
                    Some((_, ops, _)) if !ops.is_empty() => {
                        let first = 1 + (ops[0] >> 1 & 1) as usize;
                        let n = (ops[0] >> 3 & 1) + (ops[0] >> 4 & 1);
                        ops[first..first + n as usize].to_vec()
                    }
                    _ => continue,
                },
            };
            for s in scopes {
                if self.k32(s)? == 3 {
                    return Ok(Some(format!("{} with scope Subgroup", name(i.op))));
                }
            }
        }
        Ok(None)
    }

    /// Whether memory operands make an access non-private and available (write) / visible (read)
    /// at Workgroup scope or wider.
    fn synchronized(&self, ops: &[u32], write: bool) -> R<bool> {
        let Some(mask) = ops.first() else { return Ok(false) };
        if mask & !0x3f != 0 {
            return unk(format!("memory operands 0x{mask:x}"));
        }
        let mut k = 1 + (mask >> 1 & 1) as usize;
        let mut ok = false;
        for (bit, w) in [(0x8, true), (0x10, false)] {
            if mask & bit != 0 {
                let s = self.k32(ops[k])?;
                k += 1;
                ok |= w == write && matches!(s, 1 | 2 | 5);
            }
        }
        Ok(ok && mask & 0x20 != 0)
    }

    fn variable(&mut self, i: &Inst) -> R<()> {
        let w = &i.w;
        let T::Ptr(_, t) = *self.ty(w[0])? else { return unk("variable of a non-pointer type") };
        match w[2] {
            sc::FUNCTION | sc::PRIVATE => {
                let n = self.slots(t)?;
                self.var_at.insert(w[1], (self.priv_slots as u64, n));
                self.priv_slots += n as usize;
                if w[2] == sc::PRIVATE {
                    self.priv_vars.push(w[1]);
                }
            }
            sc::WORKGROUP => {
                if w.len() > 3 {
                    return unk("shared variable with an initializer");
                }
                let n = self.slots(t)?;
                self.var_at.insert(w[1], (self.shared_slots as u64, n));
                self.shared_slots += n as usize;
                self.shared_vars.push(w[1]);
            }
            sc::INPUT => {
                let b = self.m.builtin(w[1]);
                let ok = match b {
                    Some(24 | 26 | 27 | 28) => matches!(self.ty(t)?, T::Vec(_, 3)),
                    Some(29 | 36 | 38 | 40 | 41) => matches!(self.ty(t)?, T::Int),
                    Some(b) if groups::MASKS.contains(&b) => matches!(self.ty(t)?, T::Vec(_, 4)),
                    _ => false,
                };
                if !ok {
                    return unk(format!("input variable with built-in {b:?}"));
                }
            }
            sc::UNIFORM | sc::STORAGE_BUFFER | sc::UNIFORM_CONSTANT => {
                if self.m.binding(w[1]).is_none() {
                    return unk("resource without a binding");
                }
            }
            sc::PUSH_CONSTANT => {}
            s => return unk(format!("variable in storage class {s}")),
        }
        Ok(())
    }

    /// The cooperative matrices are of a size that ExecuTorch looks for on the 780M, 16 x 16, with fp16 or fp32
    /// elements. (Which products there are follows: fp16 factors, sums in fp16 or fp32.)
    pub fn matrices_of_the_family(&self) -> R<()> {
        for t in self.types.iter().flatten() {
            if let T::Coop { comp, rows, cols, .. } = t {
                if (*rows, *cols) != (16, 16) || !matches!(self.ty(*comp)?, T::Float(_)) {
                    return unk(format!("a {rows} x {cols} cooperative matrix of {:?}, which the host does not look for on the device", self.ty(*comp)?));
                }
            }
        }
        Ok(())
    }
    /// Bytes of the shared variables, as Vulkan counts them against maxComputeSharedMemorySize: each
    /// laid out by the rules of std430 (a vec3 takes 16) from a multiple of 16 on.
    pub fn shared_bytes(&self) -> R<u64> {
        // size and alignment
        fn of(p: &Prog, t: Id) -> R<(u64, u64)> {
            Ok(match p.ty(t)? {
                T::Bool | T::Int | T::Float(32) => (4, 4),
                T::Float(_) => (2, 2),
                T::Small(w, _) => (*w as u64 / 8, *w as u64 / 8),
                T::Vec(e, n) => {
                    let (s, _) = of(p, *e)?;
                    (s * *n as u64, s * n.next_power_of_two() as u64)
                }
                T::Arr(e, n) => {
                    let (s, a) = of(p, *e)?;
                    (s.next_multiple_of(a) * *n as u64, a)
                }
                T::Struct(ms, _) => {
                    let (mut at, mut al) = (0u64, 1);
                    for m in ms {
                        let (s, a) = of(p, *m)?;
                        (at, al) = (at.next_multiple_of(a) + s, al.max(a));
                    }
                    (at.next_multiple_of(al), al)
                }
                t => return unk(format!("shared variable containing {t:?}")),
            })
        }
        let mut n = 0u64;
        for v in &self.shared_vars {
            let T::Ptr(_, t) = *self.ty(self.m.inst(*v).w[0])? else { unreachable!() };
            n = n.next_multiple_of(16) + of(self, t)?.0;
        }
        Ok(n)
    }
    fn ty(&self, t: Id) -> R<&T> {
        self.types[t as usize].as_ref().ok_or_else(|| Bad::Unknown(format!("unknown type %{t}")))
    }
    fn konst(&self, id: Id) -> R<V> {
        match &self.consts[id as usize] {
            V::None => unk(format!("%{id} is not a constant")),
            v => Ok(v.clone()),
        }
    }
    fn k32(&self, id: Id) -> R<u32> {
        match self.konst(id)? {
            V::S(S::I(x)) => Ok(x),
            _ => unk(format!("%{id} is not an integer constant")),
        }
    }
    fn zero(&self, t: Id) -> R<V> {
        Ok(match self.ty(t)? {
            T::Bool => V::S(S::B(false)),
            T::Int | T::Small(..) => V::S(S::I(0)),
            T::Float(_) | T::Coop { .. } => V::S(S::F(ZERO)),
            T::Vec(e, n) | T::Arr(e, n) => V::C(vec![self.zero(*e)?; *n as usize].into()),
            T::Struct(ms, _) => V::C(ms.iter().map(|x| self.zero(*x)).collect::<R<Vec<V>>>()?.into()),
            t => return unk(format!("null constant of {t:?}")),
        })
    }
    /// An access through the pointer `id` to a variable or pointer decorated RelaxedPrecision: the value
    /// may pass through 16 bits (`narrow`).
    fn relaxed_access(&self, q: &Ptr, id: Id) -> bool {
        q.relaxed || self.relaxed[id as usize]
    }
    fn slots(&self, t: Id) -> R<u64> {
        Ok(match self.ty(t)? {
            T::Bool | T::Int | T::Small(..) | T::Float(_) | T::Coop { .. } => 1,
            T::Vec(_, n) => *n as u64,
            T::Arr(e, n) => {
                let k = self.slots(*e)?.saturating_mul(*n as u64);
                if k > 1 << 24 {
                    return unk("a variable of more than 2^24 scalars");
                }
                k
            }
            T::Struct(ms, _) => {
                let mut n = 0;
                for x in ms {
                    n += self.slots(*x)?;
                }
                n
            }
            t => return unk(format!("variable containing {t:?}")),
        })
    }
    /// Leaves of a type with explicit layout: (byte offset, type).
    fn leaves(&self, t: Id, at: u64, out: &mut Vec<(u64, Id)>) -> R<()> {
        match self.ty(t)? {
            T::Int | T::Small(..) | T::Float(_) => out.push((at, t)),
            T::Vec(e, n) => {
                let sz = self.bytes(*e)?;
                for k in 0..*n {
                    out.push((at + (k * sz) as u64, *e));
                }
            }
            T::Struct(ms, off) => {
                for (m, o) in ms.iter().zip(off) {
                    let Some(o) = o else { return unk("block member without an offset") };
                    self.leaves(*m, at + *o as u64, out)?;
                }
            }
            t => return unk(format!("load of {t:?} from a buffer")),
        }
        Ok(())
    }

    /// Bytes of a number in a buffer.
    fn bytes(&self, t: Id) -> R<u32> {
        Ok(match self.ty(t)? {
            T::Small(w, _) | T::Float(w) => w / 8,
            _ => 4,
        })
    }

    /// Size and base alignment in bytes of a type in the Standard Storage Buffer Layout, and with
    /// that the distance of the elements of an array. None: not a type with a layout. The size of
    /// a runtime array is that of one element.
    fn layout(&self, t: Id) -> R<Option<(u64, u64)>> {
        Ok(match self.ty(t)? {
            T::Int => Some((4, 4)),
            T::Small(w, _) | T::Float(w) => Some((*w as u64 / 8, *w as u64 / 8)),
            T::Vec(e, n) => self.layout(*e)?.map(|(s, _)| (s * *n as u64, s * n.next_power_of_two() as u64)),
            T::Arr(e, n) => self.layout(*e)?.map(|(s, a)| (s.next_multiple_of(a) * *n as u64, a)),
            T::RtArr(e, _) => self.layout(*e)?,
            T::Struct(ms, _) => {
                let (mut at, mut al) = (0u64, 1);
                for m in ms {
                    let Some((s, a)) = self.layout(*m)? else { return Ok(None) };
                    at = at.next_multiple_of(a) + s;
                    al = al.max(a);
                }
                Some((at.next_multiple_of(al), al))
            }
            _ => None,
        })
    }
    /// The byte at which scalar `slot` of a value of type `t` starts in that layout.
    fn byte_of(&self, t: Id, slot: u64) -> R<Option<u64>> {
        Ok(match self.ty(t)? {
            T::Arr(e, _) | T::Vec(e, _) => {
                let (n, Some((s, a))) = (self.slots(*e)?, self.layout(*e)?) else { return Ok(None) };
                self.byte_of(*e, slot % n)?.map(|b| slot / n * s.next_multiple_of(a) + b)
            }
            T::Struct(ms, _) => {
                let (mut at, mut slot) = (0u64, slot);
                for m in ms {
                    let (n, Some((s, a))) = (self.slots(*m)?, self.layout(*m)?) else { return Ok(None) };
                    at = at.next_multiple_of(a);
                    if slot < n {
                        return Ok(self.byte_of(*m, slot)?.map(|b| at + b));
                    }
                    (at, slot) = (at + s, slot - n);
                }
                None
            }
            _ => Some(0),
        })
    }
    /// Element type of a scalar or vector.
    fn scalar(&self, t: Id) -> R<(&T, u32)> {
        Ok(match self.ty(t)? {
            T::Vec(e, n) => (self.ty(*e)?, *n),
            x => (x, 1),
        })
    }
    fn var_name(&self, id: Id) -> String {
        self.m.name(id)
    }

    // ---- operations on values

    /// An operation on values: `ext` of GLSL.std.450 or the core instruction `o`.
    ///
    /// Floats are computed exactly here, a shader rounds. For values that depend on tensor data the
    /// difference is not judged (see the findings). A constant may end in a condition or an address, so
    /// it has to be the number every implementation gets, or the answer is UNKNOWN. What Vulkan says
    /// ("Precision and Operation of SPIR-V Instructions") and what follows for constants:
    ///
    /// - Operands. "Any denormalized floating-point value input into a shader or potentially generated by
    ///   any instruction" may be flushed to 0, and NotInf and NotNaN are assumed. So an operand that is
    ///   denormal in its own type, infinite or NaN is UNKNOWN (`usual`), except for the instructions that
    ///   only move bits (OpSelect here, loads, stores and composites elsewhere) and OpBitcast, which must
    ///   not flush.
    /// - A result that is 0 has no known sign (NSZ is assumed): it is `E::Z`, whose bits are unknown.
    /// - Any other result has to be exact and normal in its type (`representable`).
    ///
    /// With this, per operation:
    /// - OpFAdd, OpFSub, OpFMul, OpVectorTimesScalar are correctly rounded, but without NoContraction
    ///   they may be rearranged by associativity and distributivity, with intermediate results that round
    ///   although none does in the order written. OpFDiv has an error of 2.5 ULP. OpDot is inherited from
    ///   its sum of products in any order, Fma from OpFMul and OpFAdd. So arithmetic on two constants is
    ///   UNKNOWN (`arith`); only sums and differences of zeros and products with a zero are 0 in every
    ///   order.
    /// - OpFNegate, FAbs: correct result.
    /// - OpFConvert, OpConvertUToF, OpConvertSToF: correctly rounded, so exact if representable.
    /// - OpConvertFToU, OpConvertFToS: defined as rounding toward 0, undefined out of range.
    /// - Floor, RoundEven: correctly rounded; the result is defined as an integer next to the operand,
    ///   which is representable.
    /// - FMin, FMax, NMin, NMax are not in the tables. They are defined as one of the two operands,
    ///   chosen by a comparison ("Result is y if y < x, otherwise x"); comparisons are correct and nothing
    ///   is computed. Either operand may be returned if both are 0: `E::Z`. FClamp, NClamp are defined as
    ///   min(max(x, minVal), maxVal), poison if minVal > maxVal.
    /// - OpFOrd*, OpFUnord*, OpIsNan, OpIsInf: correct result.
    /// - PackHalf2x16: a conversion to f16, so the operands must be exact and normal there.
    ///   UnpackHalf2x16: a conversion from f16, which may flush what is denormal in f16.
    /// - Everything else is not supported.
    fn calc(&self, ar: &mut Arena, ext: Option<u32>, o: u16, rt: Id, ids: &[Id], a: &[V]) -> R<V> {
        let bits = ext.is_none() && matches!(o, op::SELECT | op::BITCAST);
        if !bits {
            for (x, id) in a.iter().zip(ids) {
                if let T::Float(w) = self.scalar(self.type_of(*id)?)?.0 {
                    usual(x, *w)?;
                }
            }
        }
        // before `to_f16` rounds them
        if ext == Some(58) || ext.is_none() && o == op::F_CONVERT && matches!(self.scalar(rt)?.0, T::Float(16)) {
            representable(&a[0], 16)?;
            floats(&a[0], &mut |e| ar.narrowing(e));
        }
        let v = if self.small {
            let a = self.seen_as(ext, o, rt, ids, a)?;
            let v = match ext {
                Some(n) => self.ext(ar, n, &a)?,
                None => self.pure(ar, o, rt, ids, &a)?,
            };
            self.fitted(ar, o, rt, v)?
        } else {
            match ext {
                Some(n) => self.ext(ar, n, a)?,
                None => self.pure(ar, o, rt, ids, a)?,
            }
        };
        match self.scalar(rt)?.0 {
            T::Float(w) if !bits => {
                representable(&v, if ext == Some(62) { 16 } else { *w })?;
                lift1(&v, &mut |x| Ok(if let S::F(e) = x && Arena::konst(e) == Some(0.0) { S::F(E::Z) } else { x }))
            }
            _ => Ok(v),
        }
    }

    /// The operands of an instruction as words of 32 bits, on which it gives what it gives on integers of 8 or 16 bits, but
    /// for the bits above (`fitted`): extended by the sign where the instruction reads signed numbers, by zeros elsewhere.
    fn seen_as(&self, ext: Option<u32>, o: u16, rt: Id, ids: &[Id], a: &[V]) -> R<Vec<V>> {
        use op::*;
        let shift = ext.is_none() && matches!(o, SHIFT_LEFT_LOGICAL | SHIFT_RIGHT_LOGICAL | SHIFT_RIGHT_ARITHMETIC);
        if let (true, T::Small(w, _)) = (shift, self.scalar(rt)?.0) {
            for n in comps(&a[1])? {
                if !matches!(n, S::I(n) if n < *w) {
                    return unk(format!("a shift of a {w}-bit integer by {w} or more, which is undefined, or by data"));
                }
            }
        }
        let mut out = a.to_vec();
        for (k, id) in ids.iter().enumerate().take(a.len()) {
            let T::Small(w, _) = *self.scalar(self.type_of(*id)?)?.0 else { continue };
            let signed = match ext {
                Some(n) => matches!(n, 39 | 42 | 45),
                None => match o {
                    S_DIV | S_REM | S_MOD | S_GREATER_THAN | S_GREATER_THAN_EQUAL | S_LESS_THAN | S_LESS_THAN_EQUAL => true,
                    S_CONVERT | CONVERT_S_TO_F => true,
                    SHIFT_RIGHT_ARITHMETIC => k == 0,
                    _ => false,
                },
            };
            if signed {
                out[k] = lift1(&a[k], &mut |x| extended(x, w))?;
            }
        }
        Ok(out)
    }

    /// See `faulty`.
    fn faulty(&self, o: u16, rt: Id, ids: &[Id], a: &[V]) -> R<Option<&'static str>> {
        match self.scalar(rt)?.0 {
            T::Small(w, _) if self.small && matches!(o, op::S_DIV | op::S_REM | op::S_MOD) => faulty(o, &self.seen_as(None, o, rt, ids, a)?, *w),
            _ => faulty(o, a, 32),
        }
    }

    /// The result of an instruction, computed with 32 bits, in an integer type of 8 or 16.
    fn fitted(&self, ar: &mut Arena, o: u16, rt: Id, v: V) -> R<V> {
        let T::Small(w, _) = *self.scalar(rt)?.0 else { return Ok(v) };
        lift1(&v, &mut |x| {
            if let (S::I(x), op::CONVERT_F_TO_U | op::CONVERT_F_TO_S) = (x, o) {
                let fits = if o == op::CONVERT_F_TO_U { x == cut(x, w) } else { extended(S::I(cut(x, w)), w)? == S::I(x) };
                if !fits {
                    return unk(format!("conversion of a float to an integer of {w} bits that cannot hold it"));
                }
            }
            match x {
                S::I(x) => Ok(S::I(cut(x, w))),
                S::U(_) => Ok(x),
                _ => ar.int(op::BITWISE_AND, x, S::I(cut(u32::MAX, w))),
            }
        })
    }

    /// The result `v` of an instruction of type `rt` that may be computed with 16 bits, because of its
    /// type or RelaxedPrecision: `Arena::narrow_op`.
    fn in_half(&self, ar: &mut Arena, ext: Option<u32>, o: u16, rt: Id, relaxed: bool, a: &[V], v: &V) -> R<()> {
        let computes = matches!((ext, o), (Some(50), _) | (None, op::F_ADD | op::F_SUB | op::F_MUL | op::F_DIV | op::VECTOR_TIMES_SCALAR | op::DOT));
        if computes && (relaxed || self.half(rt)?) {
            if let V::Mat(m) = v {
                ar.narrow_mat(*m);
            } else {
                let (mut from, mut r) = (vec![], vec![]);
                a.iter().for_each(|x| floats(x, &mut |e| from.push(e)));
                floats(v, &mut |e| r.push(e));
                ar.narrow_op(&from, &r);
            }
        }
        Ok(())
    }
    /// Whether a type consists of 16-bit floats.
    fn half(&self, t: Id) -> R<bool> {
        Ok(match self.scalar(t)?.0 {
            T::Coop { comp, .. } => matches!(self.ty(*comp)?, T::Float(16)),
            t => matches!(t, T::Float(16)),
        })
    }

    /// Core instructions whose operands are all ids of values: arithmetic, comparison, conversion.
    /// To be called through `calc`.
    fn pure(&self, ar: &mut Arena, o: u16, rt: Id, ids: &[Id], a: &[V]) -> R<V> {
        use op::*;
        match o {
            I_ADD | I_SUB | I_MUL | U_DIV | S_DIV | U_MOD | S_REM | S_MOD | SHIFT_RIGHT_LOGICAL
            | SHIFT_RIGHT_ARITHMETIC | SHIFT_LEFT_LOGICAL | BITWISE_OR | BITWISE_XOR | BITWISE_AND => {
                lift2(&a[0], &a[1], &mut |x, y| int2(ar, o, x, y))
            }
            NOT => lift1(&a[0], &mut |x| match x {
                S::I(v) => Ok(S::I(!v)),
                _ => ar.int(BITWISE_XOR, x, S::I(!0)),
            }),
            S_NEGATE => lift1(&a[0], &mut |x| int2(ar, I_SUB, S::I(0), x)),
            I_EQUAL | I_NOT_EQUAL | U_GREATER_THAN | S_GREATER_THAN | U_GREATER_THAN_EQUAL | S_GREATER_THAN_EQUAL
            | U_LESS_THAN | S_LESS_THAN | U_LESS_THAN_EQUAL | S_LESS_THAN_EQUAL => {
                lift2(&a[0], &a[1], &mut |x, y| Ok(icmp(ar, o, x, y)))
            }
            LOGICAL_AND => lift2(&a[0], &a[1], &mut |x, y| ar.logic(Op::And, x, y)),
            LOGICAL_OR => lift2(&a[0], &a[1], &mut |x, y| ar.logic(Op::Or, x, y)),
            LOGICAL_NOT => lift1(&a[0], &mut |x| ar.logic(Op::Not, x, S::B(false))),
            LOGICAL_EQUAL | LOGICAL_NOT_EQUAL => lift2(&a[0], &a[1], &mut |x, y| match (x, y) {
                _ if ar.poison_of(x, y).is_some() => Ok(S::U(ar.poison_of(x, y).unwrap())),
                (S::B(p), S::B(q)) => Ok(S::B((p == q) == (o == LOGICAL_EQUAL))),
                _ => unk("comparison of booleans that are undefined or depend on data"),
            }),
            F_ADD | F_SUB | F_MUL | F_DIV if matches!(self.ty(rt)?, T::Coop { .. }) => {
                let (V::Mat(x), V::Mat(y)) = (&a[0], &a[1]) else { return unk("cooperative-matrix arithmetic on constants") };
                let (rows, cols) = (ar.mats[*x as usize].rows, ar.mats[*x as usize].cols);
                Ok(V::Mat(match o {
                    F_ADD => ar.mat(rows, cols, Mat::Add(*x, *y)),
                    F_SUB => ar.mat(rows, cols, Mat::Sub(*x, *y)),
                    _ => return unk("element-wise cooperative-matrix product"),
                }))
            }
            F_ADD => self.f2(ar, Op::Add, a),
            F_SUB => self.f2(ar, Op::Sub, a),
            F_MUL => self.f2(ar, Op::Mul, a),
            F_DIV => self.f2(ar, Op::Div, a),
            F_NEGATE => lift1(&a[0], &mut |x| Ok(S::F(ar.f1(Op::Neg, fl(x)?)?))),
            VECTOR_TIMES_SCALAR => {
                let V::S(k) = a[1] else { return unk("vector times non-scalar") };
                lift1(&a[0], &mut |x| Ok(S::F(arith(ar, Op::Mul, fl(x)?, fl(k)?)?)))
            }
            DOT => {
                let p = self.f2(ar, Op::Mul, a)?;
                let V::C(xs) = p else { return unk("dot product of scalars") };
                let mut s = ZERO;
                for x in xs.iter() {
                    let V::S(x) = x else { return unk("dot product") };
                    s = arith(ar, Op::Add, s, fl(*x)?)?;
                }
                Ok(V::S(S::F(s)))
            }
            // no NaN in exact arithmetic: ordered and unordered comparisons agree
            F_ORD_EQUAL | F_UNORD_EQUAL => lift2(&a[0], &a[1], &mut |x, y| fcmp(ar, Op::Eq, x, y)),
            F_ORD_NOT_EQUAL | F_UNORD_NOT_EQUAL => lift2(&a[0], &a[1], &mut |x, y| {
                let e = fcmp(ar, Op::Eq, x, y)?;
                ar.logic(Op::Not, e, S::B(false))
            }),
            F_ORD_GREATER_THAN | F_UNORD_GREATER_THAN => lift2(&a[0], &a[1], &mut |x, y| fcmp(ar, Op::Gt, x, y)),
            F_ORD_LESS_THAN | F_UNORD_LESS_THAN => lift2(&a[0], &a[1], &mut |x, y| fcmp(ar, Op::Gt, y, x)),
            F_ORD_GREATER_THAN_EQUAL | F_UNORD_GREATER_THAN_EQUAL => lift2(&a[0], &a[1], &mut |x, y| fcmp(ar, Op::Ge, x, y)),
            F_ORD_LESS_THAN_EQUAL | F_UNORD_LESS_THAN_EQUAL => lift2(&a[0], &a[1], &mut |x, y| fcmp(ar, Op::Ge, y, x)),
            IS_NAN => lift1(&a[0], &mut |x| Ok(ar.fclass(Op::IsNan, fl(x)?))),
            IS_INF => lift1(&a[0], &mut |x| ar.firm(fl(x)?).map(|e| ar.fclass(Op::IsInf, e))),
            // rounding is not modelled: `calc` admits no constant that would be rounded, and of the push
            // constants the host's rounded copy is known (`Arena::to_f16`)
            // the same elements: values are exact, and a computed one that becomes fp16 is a doubt
            F_CONVERT if matches!(self.ty(rt)?, T::Coop { .. }) => match &a[0] {
                V::Mat(m) => {
                    if self.half(rt)? && !self.half(self.type_of(ids[0])?)? {
                        ar.narrow_mat(*m);
                    }
                    Ok(V::Mat(*m))
                }
                _ => unk("conversion of a cooperative matrix that was written element by element"),
            },
            F_CONVERT => {
                let narrow = matches!(self.scalar(rt)?.0, T::Float(16));
                lift1(&a[0], &mut |x| fl(x).map(|e| S::F(if narrow { ar.to_f16(e) } else { e })))
            }
            CONVERT_U_TO_F | CONVERT_S_TO_F => lift1(&a[0], &mut |x| match x {
                S::I(v) => Ok(S::F(cst(if o == CONVERT_U_TO_F { v as f64 } else { v as i32 as f64 }))),
                S::U(u) if ar.is_poison(u) => Ok(S::F(E::U(u))),
                _ => unk("conversion of undefined or data-dependent integers to float"),
            }),
            CONVERT_F_TO_U | CONVERT_F_TO_S => lift1(&a[0], &mut |x| match ar.firm(fl(x)?)? {
                e @ (E::C(_) | E::Z) => {
                    let f = Arena::konst(e).unwrap();
                    let v = f.trunc();
                    if o == CONVERT_F_TO_U && f >= 0.0 && v < 4294967296.0 {
                        Ok(S::I(v as u32))
                    } else if o == CONVERT_F_TO_S && (-2147483648.0..2147483648.0).contains(&v) {
                        Ok(S::I(v as i32 as u32))
                    } else {
                        unk("conversion of an out-of-range float")
                    }
                }
                E::U(u) if ar.is_poison(u) => Ok(S::U(u)),
                _ => unk("conversion of data or of an undefined value to integers"),
            }),
            // the bits above are a matter of `seen_as` and `fitted`
            U_CONVERT | S_CONVERT => Ok(a[0].clone()),
            BIT_COUNT | BIT_REVERSE | BIT_FIELD_U_EXTRACT | BIT_FIELD_S_EXTRACT | BIT_FIELD_INSERT if !matches!(self.scalar(self.type_of(ids[0])?)?.0, T::Int) => {
                unk("bits of an integer that has not 32, which Vulkan does not allow here")
            }
            BIT_COUNT | BIT_REVERSE => lift1(&a[0], &mut |x| match x {
                S::I(x) => Ok(S::I(if o == BIT_COUNT { x.count_ones() } else { x.reverse_bits() })),
                S::U(_) => Ok(x),
                _ => unk("bits of data, counted or reversed"),
            }),
            BIT_FIELD_U_EXTRACT | BIT_FIELD_S_EXTRACT | BIT_FIELD_INSERT => {
                let n = if o == BIT_FIELD_INSERT { 2 } else { 1 };
                let (V::S(S::I(at)), V::S(S::I(count))) = (&a[n], &a[n + 1]) else { return unk("a bit field at a place that is not a known number") };
                let (at, count) = (*at, *count);
                if at > 32 || count > 32 || at + count > 32 {
                    let u = ar.undefined("a bit field past the end of its word");
                    return lift1(&a[0], &mut |_| Ok(S::U(u)));
                }
                if o == BIT_FIELD_INSERT {
                    return lift2(&a[0], &a[1], &mut |base, x| {
                        if count == 0 {
                            return Ok(base);
                        }
                        let mask = (u32::MAX >> (32 - count)) << at;
                        let x = if at == 0 { x } else { int2(ar, SHIFT_LEFT_LOGICAL, x, S::I(at))? };
                        let x = int2(ar, BITWISE_AND, x, S::I(mask))?;
                        let base = int2(ar, BITWISE_AND, base, S::I(!mask))?;
                        int2(ar, BITWISE_OR, base, x)
                    });
                }
                lift1(&a[0], &mut |x| {
                    if count == 0 {
                        return Ok(S::I(0));
                    }
                    if o == BIT_FIELD_S_EXTRACT {
                        let x = int2(ar, SHIFT_LEFT_LOGICAL, x, S::I(32 - count - at))?;
                        return int2(ar, SHIFT_RIGHT_ARITHMETIC, x, S::I(32 - count));
                    }
                    let x = if at == 0 { x } else { int2(ar, SHIFT_RIGHT_LOGICAL, x, S::I(at))? };
                    int2(ar, BITWISE_AND, x, S::I(u32::MAX >> (32 - count)))
                })
            }
            VECTOR_EXTRACT_DYNAMIC | VECTOR_INSERT_DYNAMIC => {
                let V::S(at) = a[a.len() - 1] else { return unk("a component of a vector by an index that is not a number") };
                let V::C(xs) = &a[0] else { return unk("a component of something that is not a vector") };
                let at = match at {
                    S::I(i) if (i as usize) < xs.len() => i as usize,
                    S::I(i) => return Err(Bad::Behaviour(format!("component {i} of a vector of {}", xs.len()))),
                    S::U(_) => return Err(Bad::Behaviour("a component of a vector by an undefined index".into())),
                    _ => return unk("a component of a vector chosen by data"),
                };
                if o == VECTOR_EXTRACT_DYNAMIC {
                    return Ok(xs[at].clone());
                }
                let mut v = a[0].clone();
                insert(&mut v, &[at as u32], a[1].clone())?;
                Ok(v)
            }
            BITCAST => self.bitcast(ar, rt, self.type_of(ids[0])?, &a[0]),
            ANY | ALL => {
                let V::C(xs) = &a[0] else { return unk("any / all of a scalar") };
                let k = if o == ALL { Op::And } else { Op::Or };
                let mut r = S::B(o == ALL);
                for x in xs.iter() {
                    let V::S(x) = x else { return unk("any / all") };
                    r = ar.logic(k, r, *x)?;
                }
                Ok(V::S(r))
            }
            SELECT => select(ar, &a[0], &a[1], &a[2]),
            _ => unk(format!("instruction {}", name(o))),
        }
    }

    fn f2(&self, ar: &mut Arena, o: Op, a: &[V]) -> R<V> {
        lift2(&a[0], &a[1], &mut |x, y| Ok(S::F(arith(ar, o, fl(x)?, fl(y)?)?)))
    }

    fn type_of(&self, id: Id) -> R<Id> {
        match self.rtype[id as usize] {
            0 => unk(format!("%{id} has no type")),
            t => Ok(t),
        }
    }

    fn bitcast(&self, ar: &mut Arena, rt: Id, st: Id, x: &V) -> R<V> {
        let ((s, sn), (d, dn)) = (self.scalar(st)?, self.scalar(rt)?);
        let xs = comps(x)?;
        if xs.len() != sn as usize {
            return unk("bitcast operand");
        }
        if let (T::Small(..), _) | (_, T::Small(..)) = (s, d) {
            return self.bitcast_small(ar, (s, d, dn), xs);
        }
        let words: Vec<S> = match s {
            T::Int => xs,
            T::Float(32) => xs.into_iter().map(|x| ar.bits32(fl(x)?)).collect::<R<_>>()?,
            T::Float(_) if sn % 2 == 0 => xs.chunks(2).map(|c| ar.pair(fl(c[0])?, fl(c[1])?).map(|w| ar.scalar(w))).collect::<R<_>>()?,
            t => return unk(format!("bitcast from {t:?}")),
        };
        let mut out = Vec::new();
        for w in words {
            match d {
                T::Int => out.push(w),
                T::Float(32) => out.push(S::F(ar.of_bits32(w)?)),
                T::Float(_) => {
                    out.push(S::F(ar.half(w, 0)?));
                    out.push(S::F(ar.half(w, 1)?));
                }
                t => return unk(format!("bitcast to {t:?}")),
            }
        }
        if out.len() != dn as usize {
            return unk("bitcast between different sizes");
        }
        Ok(if dn == 1 { V::S(out[0]) } else { V::C(out.into_iter().map(V::S).collect()) })
    }

    /// OpBitcast from or to integers of 8 or 16 bits: `xs` of type `s` to `dn` of type `d`. Two bytes of data are not told apart.
    fn bitcast_small(&self, ar: &mut Arena, (s, d, dn): (&T, &T, u32), xs: Vec<S>) -> R<V> {
        let width = |t: &T| match t {
            T::Small(w, _) | T::Float(w) => *w,
            _ => 32,
        };
        let (from, to) = (width(s), width(d));
        if from as usize * xs.len() != to as usize * dn as usize {
            return unk("bitcast between different sizes");
        }
        // pieces of 16 bits, the lowest first; whole bytes only if they are known
        let mut parts: Vec<S> = vec![];
        for c in xs.chunks((16 / from).max(1) as usize) {
            match (s, c) {
                (T::Float(16), [x]) => {
                    let w = ar.pair(fl(*x)?, ZERO)?;
                    parts.push(ar.scalar(w));
                }
                (T::Small(16, _), [x]) => parts.push(*x),
                (T::Small(8, _), [S::I(a), S::I(b)]) => parts.push(S::I(a | b << 8)),
                // the same bytes, with another sign
                _ if from == to => return Ok(if dn == 1 { V::S(xs[0]) } else { V::C(xs.into_iter().map(V::S).collect()) }),
                (T::Small(..), _) => return unk("a bitcast of bytes that depend on data"),
                (_, [x]) => {
                    let w = if let S::F(e) = x { ar.bits32(*e)? } else { *x };
                    for k in 0..2 {
                        parts.push(match w {
                            S::I(b) => S::I(b >> (16 * k) & 0xffff),
                            S::U(_) => w,
                            _ => {
                                let e = ar.half(w, k)?;
                                ar.pair(e, ZERO)?
                            }
                        });
                    }
                }
                _ => return unk("bitcast between different sizes"),
            }
        }
        let mut out: Vec<S> = vec![];
        for c in parts.chunks((to / 16).max(1) as usize) {
            match (d, c) {
                (T::Small(16, _), [x]) => out.push(*x),
                (T::Float(16), [x]) => out.push(S::F(ar.half(*x, 0)?)),
                (T::Small(8, _), [S::I(x)]) => out.extend([S::I(x & 0xff), S::I(x >> 8)]),
                (T::Small(8, _), [S::U(u)]) => out.extend([S::U(*u); 2]),
                (T::Int | T::Float(32), [lo, hi]) => {
                    let w = if let (S::I(a), S::I(b)) = (lo, hi) {
                        S::I(a | b << 16)
                    } else {
                        let (lo, hi) = (ar.half(*lo, 0)?, ar.half(*hi, 0)?);
                        let w = ar.pair(lo, hi)?;
                        ar.scalar(w)
                    };
                    out.push(if matches!(d, T::Int) { w } else { S::F(ar.of_bits32(w)?) });
                }
                _ => return unk("a bitcast of data to bytes"),
            }
        }
        Ok(if dn == 1 { V::S(out[0]) } else { V::C(out.into_iter().map(V::S).collect()) })
    }

    fn ext(&self, ar: &mut Arena, n: u32, a: &[V]) -> R<V> {
        let min = |ar: &mut Arena, x: S, y: S| -> R<S> { Ok(S::F(ar.f2(Op::Min, fl(x)?, fl(y)?)?)) };
        let max = |ar: &mut Arena, x: S, y: S| -> R<S> { Ok(S::F(ar.f2(Op::Max, fl(x)?, fl(y)?)?)) };
        let int = |ar: &Arena, x: S, y: S, f: &dyn Fn(u32, u32) -> u32| -> R<S> {
            match (x, y) {
                (S::I(x), S::I(y)) => Ok(S::I(f(x, y))),
                _ if ar.poison_of(x, y).is_some() => Ok(S::U(ar.poison_of(x, y).unwrap())),
                _ => unk("integer min / max of data or of an undefined value"),
            }
        };
        let smin = |x: u32, y: u32| (x as i32).min(y as i32) as u32;
        let smax = |x: u32, y: u32| (x as i32).max(y as i32) as u32;
        // NMin, NMax and NClamp drop a NaN, the others may return it (`Arena::passed`)
        if matches!(n, 79..=81) {
            for v in a {
                if comps(v)?.into_iter().any(|x| ar.loose(x)) {
                    return unk("NMin, NMax or NClamp of an undefined value");
                }
            }
        }
        match n {
            2 => lift1(&a[0], &mut |x| Ok(S::F(ar.f1(Op::RoundEven, fl(x)?)?))),
            4 => lift1(&a[0], &mut |x| Ok(S::F(ar.f1(Op::Abs, fl(x)?)?))),
            8 => lift1(&a[0], &mut |x| Ok(S::F(ar.f1(Op::Floor, fl(x)?)?))),
            37 | 79 => lift2(&a[0], &a[1], &mut |x, y| min(ar, x, y)),
            40 | 80 => lift2(&a[0], &a[1], &mut |x, y| max(ar, x, y)),
            43 | 81 => {
                let hi = lift2(&a[1], &a[2], &mut |x, y| Ok(S::F(ar.clamp_bound(fl(x)?, fl(y)?)?)))?;
                let t = lift2(&a[0], &a[1], &mut |x, y| max(ar, x, y))?;
                lift2(&t, &hi, &mut |x, y| min(ar, x, y))
            }
            38 => lift2(&a[0], &a[1], &mut |x, y| int(ar, x, y, &|x, y| x.min(y))),
            41 => lift2(&a[0], &a[1], &mut |x, y| int(ar, x, y, &|x, y| x.max(y))),
            39 => lift2(&a[0], &a[1], &mut |x, y| int(ar, x, y, &smin)),
            42 => lift2(&a[0], &a[1], &mut |x, y| int(ar, x, y, &smax)),
            44 | 45 => {
                let ok = lift2(&a[1], &a[2], &mut |x, y| match (x, y) {
                    (S::I(x), S::I(y)) if (n == 44 && x > y) || (n == 45 && x as i32 > y as i32) => Ok(S::U(ar.poison(REVERSED))),
                    _ => Ok(S::B(true)),
                })?;
                let t = lift2(&a[0], &a[1], &mut |x, y| if n == 44 { int(ar, x, y, &|x, y| x.max(y)) } else { int(ar, x, y, &smax) })?;
                let t = lift2(&t, &a[2], &mut |x, y| if n == 44 { int(ar, x, y, &|x, y| x.min(y)) } else { int(ar, x, y, &smin) })?;
                lift2(&ok, &t, &mut |ok, t| Ok(if let S::U(_) = ok { ok } else { t }))
            }
            50 => {
                let t = self.f2(ar, Op::Mul, a)?;
                self.f2(ar, Op::Add, &[t, a[2].clone()])
            }
            58 => {
                let c = comps(&a[0])?;
                let (lo, hi) = (ar.to_f16(fl(c[0])?), ar.to_f16(fl(c[1])?));
                let w = ar.pair(lo, hi)?;
                Ok(V::S(ar.scalar(w)))
            }
            62 => {
                let c = comps(&a[0])?;
                Ok(V::C(vec![V::S(S::F(ar.half(c[0], 0)?)), V::S(S::F(ar.half(c[0], 1)?))].into()))
            }
            _ => unk(format!("GLSL.std.450 instruction {n}")),
        }
    }
}

const REVERSED: &str = "a clamp with minVal > maxVal";

/// (pointer, memory operands, is a write) of the instructions that can access shared memory.
fn shared_access(i: &Inst) -> Option<(Id, &[u32], bool)> {
    let tail = |k: usize| if i.w.len() > k { &i.w[k..] } else { &[] };
    match i.op {
        op::LOAD => Some((i.w[2], tail(3), false)),
        op::STORE => Some((i.w[0], tail(2), true)),
        op::COOPERATIVE_MATRIX_LOAD_KHR => Some((i.w[2], tail(5), false)),
        op::COOPERATIVE_MATRIX_STORE_KHR => Some((i.w[0], tail(4), true)),
        _ => None,
    }
}

/// Arithmetic on floats that is not exact in every order of evaluation is not done on constants: see
/// `Prog::calc`.
fn arith(ar: &mut Arena, o: Op, x: E, y: E) -> R<E> {
    if let (E::U(_), _) | (_, E::U(_)) = (x, y) {
        return ar.f2(o, x, y);
    }
    if ar.coordinates {
        let zero = |e: E| Arena::konst(e) == Some(0.0);
        if o == Op::Mul && (zero(x) && matches!(y, E::K(_)) || zero(y) && matches!(x, E::K(_))) {
            return Ok(E::Z);
        }
        let known = zero(x) && zero(y) && o != Op::Div || (zero(x) || zero(y)) && o == Op::Mul;
        if !known && let Some(k) = ar.near(o, x, y) {
            return Ok(k);
        }
    }
    match (Arena::konst(x), Arena::konst(y)) {
        (Some(a), Some(b)) if a == 0.0 && b == 0.0 && o != Op::Div => Ok(E::Z),
        // A zero comes from a literal or from zeros alone, never from a sum that cancels, so no order of
        // evaluation has another product here. (The other factor is finite: `usual`.)
        (Some(a), Some(b)) if (a == 0.0 || b == 0.0) && o == Op::Mul => Ok(E::Z),
        (Some(a), Some(b)) => unk(format!("float arithmetic on constants, {o:?}({a:e}, {b:e}), whose rounding Vulkan leaves open")),
        _ => ar.f2(o, x, y),
    }
}

/// The smallest normal number of a float type of `width` bits.
fn least(width: u32) -> f64 {
    2f64.powi(if width == 16 { -14 } else { -126 })
}

/// No scalar of an operand of `width` bits is a denormal (it may be flushed to 0), infinite or NaN
/// (assumed not to occur).
fn usual(v: &V, width: u32) -> R<()> {
    match v {
        V::S(S::F(E::C(b))) => {
            let x = f64::from_bits(*b);
            if x == 0.0 || x.is_finite() && x.abs() >= least(width) { Ok(()) } else { unk(format!("the constant {x:e}, denormal, infinite or NaN in {width} bits, as an operand")) }
        }
        V::S(S::F(E::K(_))) if width != 32 => unk("a coordinate of a sampler computed in 16 bits"),
        V::C(xs) => xs.iter().try_for_each(|x| usual(x, width)),
        _ => Ok(()),
    }
}

/// A constant computed in a float type of `width` bits must be exact and normal there, or the tool
/// would continue with another number than the shader: see `Prog::calc`.
fn representable(v: &V, width: u32) -> R<()> {
    match v {
        V::S(S::F(E::C(b))) => {
            let x = f64::from_bits(*b);
            let y = if width == 16 { crate::value::f16_value(crate::value::f16_bits(x)) } else { x as f32 as f64 };
            if x == 0.0 || y == x && x.is_finite() && x.abs() >= least(width) {
                Ok(())
            } else {
                unk(format!("the constant {x:e} is {} in {width} bits", if y == x && x.is_finite() { "denormal" } else { "rounded" }))
            }
        }
        V::S(S::F(E::K(_))) if width != 32 => unk("a coordinate of a sampler computed in 16 bits"),
        V::C(xs) => xs.iter().try_for_each(|x| representable(x, width)),
        _ => Ok(()),
    }
}

/// A value that may be cut to 16 bits, because it or the memory it is in is decorated RelaxedPrecision:
/// is it still the same? "For some N, 16 <= N <= 32: the operation is executed as though its type were N
/// bits in size, and the result is zero or sign extended to 32 bits as determined by the signedness of the
/// result type"; "the instruction's operands may also be truncated".
/// - An integer has to be 0 to 2^15 - 1. Cut to any N and extended with zeros or with the sign, it is
///   itself; a negative one or one from 2^15 on is not in every case. (Negative numbers in signed
///   operations would be right too. No shader here has them, and they are UNKNOWN.)
/// - A float constant has to be exact in f16 and in the range that relaxed precision guarantees, which ends
///   at 2^14. The bits of a float in an integer are UNKNOWN.
fn narrow(v: &V) -> R<()> {
    match v {
        V::S(S::I(x)) if *x >= 1 << 15 => unk(format!("an integer with RelaxedPrecision that is not in 0 to 32767: {}", *x as i32)),
        V::S(S::H(..) | S::FB(_) | S::X(_)) => unk("the bits of a float in an integer with RelaxedPrecision"),
        V::S(S::F(E::C(b))) if f64::from_bits(*b).abs() >= 16384.0 => unk("a float with RelaxedPrecision of 2^14 or more"),
        V::S(S::F(_)) => representable(v, 16),
        V::C(xs) => xs.iter().try_for_each(narrow),
        _ => Ok(()),
    }
}

/// `narrow`, and a computed value that is kept in 16 bits: `Arena::narrowing`.
fn thin(ar: &mut Arena, v: &V) -> R<()> {
    narrow(v)?;
    if let V::Mat(m) = v {
        ar.narrowing(E::M(*m, 0, 0));
    }
    floats(v, &mut |e| ar.narrowing(e));
    Ok(())
}

/// Whether an instruction with RelaxedPrecision gives with N bits, 16 <= N <= 32, what it gives with 32.
/// Its result has to pass `narrow` too, which the caller sees to: so operands and result, as 32 bits
/// compute it, are in 0 to 2^15 - 1. Per operation:
/// - OpIAdd, OpISub, OpIMul, OpSNegate: the N-bit result is the 32-bit one modulo 2^N, and as that is less
///   than 2^15 they are equal, also where a wrap-around lies in between.
/// - OpShiftLeftLogical: the same, if the amount is less than 16. From N on the result is undefined, and N
///   may be 16. OpShiftRightLogical, OpShiftRightArithmetic: the amount again; the operand is not negative
///   for any N, so both shift in zeros.
/// - OpUDiv, OpSDiv, OpUMod, OpSRem, OpSMod: the operands are the same numbers, and not negative.
/// - OpBitwiseAnd, OpBitwiseOr, OpBitwiseXor: bit by bit, and bits 15 and up are 0 in all of them. OpNot
///   sets them, so its result never passes.
/// - Comparisons, OpSelect, UMin, SMin, UMax, SMax, UClamp, SClamp: the operands are the same numbers.
/// - OpConvertUToF, OpConvertSToF, OpConvertFToU, OpConvertFToS: the same number on both sides.
/// - Float operations: `Prog::calc` for constants, with operands and results that `narrow` admits. For
///   tensor data it is rounding, which is not judged.
/// - OpBitcast, PackHalf2x16, UnpackHalf2x16: not a number but bits, with a width of their own: UNKNOWN. A cast between
///   signed and unsigned words keeps the number, as `narrow` has it.
/// - Instructions that move values (OpLoad, OpStore, OpPhi, composites, calls): `narrow` alone.
fn relaxed_operands(ext: Option<u32>, o: u16, a: &[V]) -> R<()> {
    use op::*;
    a.iter().try_for_each(narrow)?;
    match (ext, o) {
        (Some(58 | 62), _) | (None, BITCAST) => unk("RelaxedPrecision on an operation on bits"),
        (None, SHIFT_LEFT_LOGICAL | SHIFT_RIGHT_LOGICAL | SHIFT_RIGHT_ARITHMETIC) => {
            for n in comps(&a[1])? {
                if !matches!(n, S::I(0..16) | S::U(_)) {
                    return unk("a shift with RelaxedPrecision by 16 or more");
                }
            }
            Ok(())
        }
        _ => Ok(()),
    }
}

fn concrete(v: &V) -> bool {
    match v {
        V::S(S::I(_) | S::B(_) | S::F(E::C(_) | E::Z)) => true,
        V::C(x) => x.iter().all(concrete),
        _ => false,
    }
}
/// The low `w` bits of a word.
fn cut(x: u32, w: u32) -> u32 {
    x & u32::MAX >> (32 - w)
}
/// An integer of `w` bits, with zeros above, as the signed number that it is.
fn extended(x: S, w: u32) -> R<S> {
    match x {
        S::I(x) => Ok(S::I(((x << (32 - w)) as i32 >> (32 - w)) as u32)),
        S::U(_) => Ok(x),
        _ => unk(format!("{w} bits of data read as a signed number")),
    }
}
fn one(v: &V) -> R<S> {
    if let V::S(s) = v { Ok(*s) } else { unk("a value that is not a scalar") }
}
fn fl(s: S) -> R<E> {
    match s {
        S::F(e) => Ok(e),
        S::U(u) => Ok(E::U(u)),
        _ => unk(format!("float operation on {s:?}")),
    }
}
fn comps(v: &V) -> R<Vec<S>> {
    match v {
        V::S(s) => Ok(vec![*s]),
        V::C(xs) => xs.iter().map(|x| if let V::S(s) = x { Ok(*s) } else { unk("nested composite") }).collect(),
        _ => unk("a value that is not a scalar or vector"),
    }
}
/// `f` on every float of a scalar or vector.
fn floats(v: &V, f: &mut dyn FnMut(E)) {
    match v {
        V::S(S::F(e)) => f(*e),
        V::C(xs) => xs.iter().for_each(|x| floats(x, f)),
        _ => {}
    }
}
fn lift1(a: &V, f: &mut dyn FnMut(S) -> R<S>) -> R<V> {
    match a {
        V::S(x) => Ok(V::S(f(*x)?)),
        V::C(xs) => Ok(V::C(xs.iter().map(|x| lift1(x, f)).collect::<R<Vec<V>>>()?.into())),
        _ => unk("arithmetic on a value that is not a scalar or vector"),
    }
}
fn lift2(a: &V, b: &V, f: &mut dyn FnMut(S, S) -> R<S>) -> R<V> {
    match (a, b) {
        (V::S(x), V::S(y)) => Ok(V::S(f(*x, *y)?)),
        (V::C(xs), V::C(ys)) if xs.len() == ys.len() => {
            Ok(V::C(xs.iter().zip(ys.iter()).map(|(x, y)| lift2(x, y, f)).collect::<R<Vec<V>>>()?.into()))
        }
        _ => unk("arithmetic on operands of different shapes"),
    }
}
/// Undefined behaviour of an integer instruction on these operands, whether or not its result is
/// used: a divisor that is 0 or undefined, a division that overflows, an undefined float converted to
/// an integer.
fn faulty(o: u16, a: &[V], width: u32) -> R<Option<&'static str>> {
    use op::*;
    let signed = matches!(o, S_DIV | S_REM | S_MOD);
    if matches!(o, CONVERT_F_TO_U | CONVERT_F_TO_S) {
        return Ok(comps(&a[0])?.iter().any(|x| matches!(x, S::U(_) | S::F(E::U(_)))).then_some("conversion of an undefined value"));
    }
    if !signed && !matches!(o, U_DIV | U_MOD) {
        return Ok(None);
    }
    for (x, y) in comps(&a[0])?.into_iter().zip(comps(&a[1])?) {
        match (x, y) {
            (_, S::I(0)) => return Ok(Some("division by 0")),
            (_, S::U(_)) => return Ok(Some("division by an undefined value")),
            (S::U(_), S::I(0xffff_ffff)) if signed => return Ok(Some("a signed division that overflows")),
            (S::I(x), S::I(0xffff_ffff)) if signed && x == !0 << (width - 1) => return Ok(Some("a signed division that overflows")),
            (_, S::I(_)) => {}
            _ => return unk(format!("{} by an integer that depends on data", name(o))),
        }
    }
    Ok(None)
}
/// Integer arithmetic. Where Vulkan and SPIR-V say less than `int_bin` computes:
/// - OpSRem and OpSMod with a negative operand are poison without the feature maintenance8 ("Precision
///   and Operation of SPIR-V Instructions"), which the tool does not assume;
/// - for OpSDiv the specification does not say in which direction an inexact quotient is rounded; with
///   two positive operands it is taken as the quotient OpUDiv gives.
fn int2(ar: &mut Arena, o: u16, x: S, y: S) -> R<S> {
    if let (S::I(a), S::I(b)) = (x, y) {
        let negative = a as i32 | b as i32;
        if matches!(o, op::S_REM | op::S_MOD) && negative < 0 {
            return Ok(S::U(ar.poison(&format!("{} of {} and {} (a negative operand, without maintenance8)", name(o), a as i32, b as i32))));
        }
        if o == op::S_DIV && negative < 0 && b != 0 && (a as i32).wrapping_rem(b as i32) != 0 {
            return unk(format!("the rounding of the OpSDiv {} / {}, which SPIR-V leaves open: divide numbers that are not negative", a as i32, b as i32));
        }
    }
    match (x, y) {
        (S::I(a), S::I(b)) => {
            ar.division(o, x, y)?;
            Ok(match crate::interp::int_bin(o, a, b) {
                Ok(v) => S::I(v),
                // shift by 32 or more
                Err(e) => S::U(ar.poison(&e)),
            })
        }
        (S::I(_) | S::H(..) | S::FB(_) | S::X(_) | S::U(_), S::I(_) | S::H(..) | S::FB(_) | S::X(_) | S::U(_)) => ar.int(o, x, y),
        _ => unk(format!("{} on {x:?} and {y:?}", name(o))),
    }
}
fn fcmp(ar: &mut Arena, o: Op, x: S, y: S) -> R<S> {
    let (x, y) = (fl(x)?, fl(y)?);
    let r = ar.fcmp(o, x, y);
    if let S::B(_) = r {
        (ar.firm(x)?, ar.firm(y)?);
    }
    Ok(r)
}
fn icmp(ar: &mut Arena, o: u16, x: S, y: S) -> S {
    use op::*;
    let (x, y) = (ar.scalar(x), ar.scalar(y));
    if let Some(u) = ar.poison_of(x, y) {
        return S::U(u);
    }
    match (x, y) {
        (S::I(x), S::I(y)) => {
            let (sx, sy) = (x as i32, y as i32);
            S::B(match o {
                I_EQUAL => x == y,
                I_NOT_EQUAL => x != y,
                U_GREATER_THAN => x > y,
                S_GREATER_THAN => sx > sy,
                U_GREATER_THAN_EQUAL => x >= y,
                S_GREATER_THAN_EQUAL => sx >= sy,
                U_LESS_THAN => x < y,
                S_LESS_THAN => sx < sy,
                U_LESS_THAN_EQUAL => x <= y,
                _ => sx <= sy,
            })
        }
        _ => S::SB(ar.node(Op::ICmp(o), [x, y, S::I(0)])),
    }
}
fn select(ar: &mut Arena, c: &V, a: &V, b: &V) -> R<V> {
    match c {
        V::S(S::B(true)) => Ok(a.clone()),
        V::S(S::B(false)) => Ok(b.clone()),
        V::S(c) => match (a, b) {
            (V::S(x), V::S(y)) => Ok(V::S(ar.select(*c, *x, *y)?)),
            (V::C(xs), V::C(ys)) if xs.len() == ys.len() => {
                let c = V::S(*c);
                Ok(V::C(xs.iter().zip(ys.iter()).map(|(x, y)| select(ar, &c, x, y)).collect::<R<Vec<V>>>()?.into()))
            }
            _ => unk("select of objects on data"),
        },
        V::C(cs) => {
            let (V::C(xs), V::C(ys)) = (a, b) else { return unk("select operands") };
            Ok(V::C((0..cs.len()).map(|i| select(ar, &cs[i], &xs[i], &ys[i])).collect::<R<Vec<V>>>()?.into()))
        }
        _ => unk("select condition"),
    }
}
fn extract(v: &V, path: &[u32]) -> R<V> {
    let mut v = v;
    for i in path {
        match v {
            V::C(xs) if (*i as usize) < xs.len() => v = &xs[*i as usize],
            // a component of an undefined composite
            V::S(S::U(_)) => return Ok(v.clone()),
            _ => return unk("extract from a value without that component (cooperative-matrix elements are not supported)"),
        }
    }
    Ok(v.clone())
}
fn insert(v: &mut V, path: &[u32], x: V) -> R<()> {
    if path.is_empty() {
        *v = x;
        return Ok(());
    }
    match v {
        V::C(xs) if (path[0] as usize) < xs.len() => {
            let mut ys = xs.to_vec();
            insert(&mut ys[path[0] as usize], &path[1..], x)?;
            *v = V::C(ys.into());
            Ok(())
        }
        _ => unk("insert into a value without that component"),
    }
}
fn shuffle(a: &V, b: &V, lit: &[u32]) -> R<V> {
    let (V::C(x), V::C(y)) = (a, b) else { return unk("shuffle of an undefined vector") };
    lit.iter()
        .map(|i| match *i as usize {
            0xffff_ffff => Ok(V::S(S::U(u32::MAX))),
            i if i < x.len() => Ok(x[i].clone()),
            i if i < x.len() + y.len() => Ok(y[i - x.len()].clone()),
            _ => unk("shuffle index"),
        })
        .collect::<R<Vec<V>>>()
        .map(|v| V::C(v.into()))
}

// ---------------------------------------------------------------- execution

struct Frame {
    pc: usize,
    cur: Id,
    prev: Id,
    res: Id,
    /// `Trail::base` of the caller
    base: usize,
}

#[derive(Clone, Copy, PartialEq, Debug)]
enum Status {
    Run,
    Barrier(usize),
    /// before an operation over the subgroup
    Group(usize),
    Done,
}

struct Inv {
    regs: Vec<V>,
    mem: Vec<V>,
    frames: Vec<Frame>,
    pc: usize,
    cur: Id,
    prev: Id,
    trail: Trail,
    st: Status,
    lid: u32,
    sg: u32,
    /// its number in the subgroup
    sg_id: u32,
    inputs: [[u32; 3]; 9],
    /// cooperative-matrix instructions executed in this interval, by stream
    coop: [usize; 2],
}

/// Streams of dynamic instances a subgroup has to agree on. A difference in the first is a fault
/// for sure; in the second (copies, OpPhi, OpSelect) it makes the result poison or the answer UNKNOWN.
const STRICT: usize = 0;
const LOOSE: usize = 1;

/// How an instance compares with the one the first invocation of the subgroup executed.
enum Same {
    First,
    Yes(u32),
    /// the same instruction in the same iteration, with other operands
    Operands(u32),
    No,
}

/// One dynamic instance of a cooperative-matrix instruction, as its first invocation executed it.
struct CoopRec {
    pc: usize,
    path: Vec<u32>,
    ops: [u64; 4],
    res: u32,
    /// matrices put together from the elements each invocation holds, per operand
    own: [Option<u32>; 3],
}

#[derive(Clone, Copy)]
struct Acc {
    agent: u32,
    pc: u32,
    iv: u32,
    /// its subgroup, and how many ordering barriers of that subgroup it had passed
    sg: u32,
    sge: u32,
}
const NOBODY: Acc = Acc { agent: u32::MAX, pc: 0, iv: 0, sg: 0, sge: 0 };

/// The accesses of one shared scalar: the last write, and reads of up to two different agents.
/// With subgroup barriers (`sub`), reads of up to two agents of the last subgroup epoch, for two
/// subgroups: a later write that is unordered with a read left out is unordered with one kept.
#[derive(Clone, Copy)]
struct Cell {
    epoch: u32,
    w: Acc,
    r: [Acc; 2],
    r2: [Acc; 2],
}
const EMPTY: Cell = Cell { epoch: 0, w: NOBODY, r: [NOBODY; 2], r2: [NOBODY; 2] };

impl Cell {
    /// An earlier access that conflicts with `me` and that no barrier of a common subgroup orders
    /// before it.
    fn conflict(&self, me: &Acc, write: bool, sub: bool) -> Option<(Acc, bool)> {
        let other = |a: &Acc| a.agent != u32::MAX && a.agent != me.agent && !(sub && a.sg == me.sg && a.sge < me.sge);
        if other(&self.w) {
            return Some((self.w, true));
        }
        if write {
            return self.r.iter().chain(&self.r2).find(|a| other(a)).map(|a| (*a, false));
        }
        None
    }
    fn record(&mut self, a: Acc, write: bool, sub: bool) {
        if write {
            self.w = a;
            return;
        }
        let mut r = &mut self.r;
        if sub {
            if r[0].agent != u32::MAX && r[0].sg != a.sg {
                r = &mut self.r2;
                if r[0].agent != u32::MAX && r[0].sg != a.sg {
                    return;
                }
            }
            if r[0].agent != u32::MAX && r[0].sge < a.sge {
                *r = [NOBODY; 2];
            }
        }
        if r[0].agent == u32::MAX || r[0].agent == a.agent {
            r[0] = a;
        } else if r[1].agent == u32::MAX {
            r[1] = a;
        }
    }
}

/// A texel written to the output image.
pub struct OutWrite {
    pub at: [u32; 3],
    pub lanes: [E; 4],
    pub lid: u32,
    pub pc: usize,
}
/// An element written to the packed weight.
pub struct BufWrite {
    pub at: u64,
    pub val: E,
    /// `val` is poison
    pub poison: bool,
    pub lid: u32,
}

/// The builtins of a dispatch besides the ids.
#[derive(Clone, Copy)]
pub struct Dispatch {
    pub groups: [u32; 3],
    /// None: the question does not say, so nothing may depend on it
    pub sg_size: Option<u32>,
    pub sg_map: SgMap,
    pub elems: Elems,
    /// Bytes past the end of each storage buffer that its length (OpArrayLength) includes. Nothing may be there, so an
    /// access is a fault all the same. None: the question does not ask for lengths.
    pub spare: Option<u64>,
}

/// Which elements of a cooperative matrix (row-major number e) an invocation holds, of n
/// invocations and l elements each: element i of invocation s is s * l + i, or i * n + s of the
/// column-major numbering.
#[derive(Clone, Copy, PartialEq, Debug, Default)]
pub enum Elems {
    #[default]
    Rows,
    Columns,
    /// Columns, and some invocations hold more than others (`groups::share`).
    Uneven,
}

/// Which invocations of the work group form a subgroup, and in which order. Vulkan relates neither to
/// the invocation's index, so a shader has to be right for every way.
#[derive(Clone, Copy, PartialEq, Debug)]
pub enum SgMap {
    /// invocation i is number i % size of subgroup i / size
    Linear,
    /// number i / n of subgroup i % n, with n subgroups
    Interleaved,
    /// a fixed permutation without a pattern
    Shuffled,
}

impl SgMap {
    pub const ALL: [SgMap; 3] = [SgMap::Linear, SgMap::Interleaved, SgMap::Shuffled];
    pub fn name(self) -> &'static str {
        match self {
            SgMap::Linear => "linear",
            SgMap::Interleaved => "interleaved",
            SgMap::Shuffled => "shuffled",
        }
    }
    /// (subgroup, number in it) of each of `n` invocations in subgroups of `size`.
    pub fn places(self, n: u32, size: u32) -> Vec<(u32, u32)> {
        let mut at: Vec<u32> = (0..n).collect();
        if self == SgMap::Shuffled {
            // Fisher-Yates with the constants of a common 64-bit generator; invocation 0 goes to the
            // last place, so that it leads no subgroup
            let mut x = 0x9e37_79b9_7f4a_7c15u64;
            for i in (1..n as usize).rev() {
                x = x.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
                at.swap(i, (x >> 33) as usize % (i + 1));
            }
            let last = at.iter().position(|p| *p == n - 1).unwrap();
            at.swap(0, last);
        }
        let k = n / size;
        at.into_iter().map(|p| if self == SgMap::Interleaved { (p % k, p / k) } else { (p / size, p % size) }).collect()
    }
}

/// The first thing in the module that depends on the subgroup size or on which invocations form a
/// subgroup: a cooperative matrix, a built-in, a group operation or a scope.
pub fn sees_subgroups(p: &Prog) -> R<Option<String>> {
    p.subgroup_use()
}

pub struct Machine<'p, 'm> {
    pub p: &'p Prog<'m>,
    pub io: &'p Iface<'p>,
    pub d: Dispatch,
    pub ar: Arena,
    invs: Vec<Inv>,
    shared: Vec<S>,
    cells: Vec<Cell>,
    ever: Vec<Cell>,
    weakc: Vec<Cell>,
    /// [subgroup][stream]
    coop: Vec<[Vec<CoopRec>; 2]>,
    /// numbers for lists of operands
    lists: HashMap<Vec<(u64, u64, S)>, u64>,
    coop_n: Vec<u32>,
    /// barrier interval; `epoch` advances only at barriers that order shared memory
    iv: u32,
    epoch: u32,
    /// invocations of a subgroup (1 if nothing depends on it)
    sg_size: u32,
    /// the invocations of each subgroup in their order
    lanes: Vec<Vec<usize>>,
    /// per subgroup: barriers passed that order its shared accesses
    sge: Vec<u32>,
    /// the barriers passed that do not order shared memory (instructions)
    partial: Vec<usize>,
    /// the last interval in which an OpMemoryBarrier was executed
    membar_iv: Option<u32>,
    /// why the answer is UNKNOWN unless a violation is found (accesses of unclear order)
    pub maybe: Option<String>,
    /// likewise, but the values are compared: a cooperative access not known to be aligned
    pub unaligned: Option<String>,
    /// The first executed instruction with undefined behaviour: the work group is wrong. It goes on
    /// with poison as the result, because what follows from that says more if there is something.
    pub behaviour: Option<Violation>,
    pub wg: [u32; 3],
    /// number of the work group in the dispatch
    group: u64,
    pub out: Vec<OutWrite>,
    pub buf: Vec<BufWrite>,
    pub viol: Vec<Violation>,
    pub raced: bool,
    pub steps: u64,
    /// the instructions that ran, in any work group
    pub seen: Vec<bool>,
    /// The shader read or wrote single elements of a cooperative matrix, so the answer may depend on `Elems`.
    pub elements: bool,
}

/// Instructions one work group may execute before the tool gives up.
pub const FUEL: u64 = 100_000_000;
const MAX_VIOL: usize = 8;

impl<'p, 'm> Machine<'p, 'm> {
    pub fn new(p: &'p Prog<'m>, io: &'p Iface<'p>, d: Dispatch) -> R<Self> {
        for i in &p.m.insts {
            if i.op != op::VARIABLE {
                continue;
            }
            let T::Ptr(_, t) = *p.ty(i.w[0])? else { unreachable!() };
            let b = p.m.binding(i.w[1]).unwrap_or(u32::MAX);
            let ok = match i.w[2] {
                sc::UNIFORM_CONSTANT => {
                    let img = io.images.iter().find(|x| x.0 == b);
                    let (it, sampled) = match p.ty(t)? {
                        T::Sampled(x) => (p.ty(*x)?, true),
                        x => (x, false),
                    };
                    match (img, it) {
                        // the output is a storage image of format Rgba16f, the others are sampled
                        (Some((_, _, k, ext)), T::Image { dim, sampled: s, fmt, plain: true }) => {
                            *dim + 1 == ext.len() as u32
                                && if *k == Img::Out { !sampled && *s == 2 && *fmt == 2 } else { sampled && *s == 1 && *fmt == 0 }
                        }
                        _ => false,
                    }
                }
                sc::UNIFORM => io.ubos.iter().any(|x| x.0 == b),
                sc::STORAGE_BUFFER => io.bufs.iter().any(|x| x.0 == b),
                sc::PUSH_CONSTANT => {
                    // "the block must be contained inside the push constant range in layout", read or not
                    let (mut ls, end) = (vec![], io.push.len() as u64 * 4);
                    p.leaves(t, 0, &mut ls)?;
                    if let Some((at, _)) = ls.iter().find(|x| x.0 >= end) {
                        return unk(format!("the push constant block has a member at byte {at}, the host passes {end} bytes"));
                    }
                    true
                }
                _ => true,
            };
            if !ok {
                return unk(format!("binding {b} has a type or storage class the interface of the kernel does not have"));
            }
        }
        let n = p.local.iter().product::<u32>();
        let sg_size = match d.sg_size {
            Some(s) if s == 0 || n % s != 0 => return unk(format!("work-group size {n} is not a multiple of the subgroup size {s}")),
            Some(s) => {
                // VUID-VkPipelineShaderStageCreateInfo-module-08987, and the same for full subgroups
                if p.local[0] % s != 0 {
                    if let Some(i) = sees_subgroups(p)? {
                        return unk(format!("{i} depends on subgroups, and the work-group size in x, {}, is not a multiple of the subgroup size {s}", p.local[0]));
                    }
                }
                s
            }
            None => {
                if let Some(i) = sees_subgroups(p)? {
                    return unk(format!("{i} depends on subgroups, and the subgroup size of this dispatch is not known"));
                }
                1
            }
        };
        let places = d.sg_map.places(n, sg_size);
        let mut lanes = vec![vec![0; sg_size as usize]; (n / sg_size) as usize];
        places.iter().enumerate().for_each(|(k, (sg, at))| lanes[*sg as usize][*at as usize] = k);
        Ok(Machine {
            p,
            io,
            d,
            ar: Arena::of(&io.at),
            invs: (0..n)
                .map(|lid| Inv {
                    regs: vec![V::None; p.consts.len()],
                    mem: vec![V::None; p.priv_slots],
                    frames: vec![],
                    pc: 0,
                    cur: 0,
                    prev: 0,
                    trail: Trail::default(),
                    st: Status::Run,
                    lid,
                    sg: places[lid as usize].0,
                    sg_id: places[lid as usize].1,
                    inputs: [[0; 3]; 9],
                    coop: [0; 2],
                })
                .collect(),
            shared: vec![S::U(0); p.shared_slots],
            cells: vec![EMPTY; p.shared_slots],
            ever: vec![EMPTY; if p.has_weak { p.shared_slots } else { 0 }],
            weakc: vec![EMPTY; if p.has_weak { p.shared_slots } else { 0 }],
            coop: (0..n / sg_size).map(|_| [vec![], vec![]]).collect(),
            lists: HashMap::new(),
            coop_n: vec![0; (n / sg_size) as usize],
            iv: 0,
            epoch: 1,
            sge: vec![0; (n / sg_size) as usize],
            sg_size,
            lanes,
            partial: vec![],
            membar_iv: None,
            maybe: None,
            unaligned: None,
            behaviour: None,
            wg: [0; 3],
            group: 0,
            out: vec![],
            buf: vec![],
            viol: vec![],
            raced: false,
            steps: 0,
            seen: vec![false; p.m.insts.len()],
            elements: false,
        })
    }

    fn violation(&mut self, kind: Kind, text: String) {
        if self.viol.len() < MAX_VIOL {
            self.viol.push(Violation { kind, text: format!("work group {:?}: {text}", self.wg) });
        }
    }

    fn at(&self, pc: usize) -> String {
        let i = &self.p.m.insts[pc];
        format!("{} at word {}", name(i.op), i.word)
    }

    /// Run one work group. Definite faults are collected in `viol`; an error is something the
    /// tool cannot decide.
    pub fn run_group(&mut self, wg: [u32; 3]) -> R<()> {
        let p = self.p;
        self.wg = wg;
        self.group = wg[0] as u64 + self.d.groups[0] as u64 * (wg[1] as u64 + self.d.groups[1] as u64 * wg[2] as u64);
        self.ar.clear();
        self.out.clear();
        self.buf.clear();
        self.raced = false;
        self.steps = 0;
        self.iv = 0;
        self.epoch = 1;
        self.sge.fill(0);
        self.partial.clear();
        self.membar_iv = None;
        self.maybe = None;
        self.unaligned = None;
        self.behaviour = None;
        let u = self.ar.poison("shared memory that no invocation wrote");
        self.shared.fill(S::U(u));
        for c in [&mut self.cells, &mut self.ever, &mut self.weakc] {
            c.fill(EMPTY);
        }
        self.coop.iter_mut().flatten().for_each(|c| c.clear());
        self.lists.clear();
        self.coop_n.fill(0);
        let f = p.m.entry_function();
        let start = p.func[&f];
        let undef = self.ar.poison("a variable that was not written");
        let l = p.local;
        let nsg = self.coop.len() as u32;
        let sg_size = self.sg_size;
        for k in 0..self.invs.len() {
            let inv = &mut self.invs[k];
            inv.regs.fill(V::None);
            inv.mem.fill(V::S(S::U(undef)));
            inv.frames.clear();
            inv.trail.clear();
            inv.coop = [0; 2];
            inv.st = Status::Run;
            inv.prev = 0;
            let id = [inv.lid % l[0], inv.lid / l[0] % l[1], inv.lid / l[0] / l[1]];
            inv.inputs = [
                self.d.groups,
                wg,
                id,
                [0, 1, 2].map(|k| wg[k].wrapping_mul(l[k]).wrapping_add(id[k])),
                [inv.lid, 0, 0],
                [sg_size, 0, 0],
                [nsg, 0, 0],
                [inv.sg, 0, 0],
                [inv.sg_id, 0, 0],
            ];
            let mut pc = start;
            while p.m.insts[pc].op != op::LABEL {
                pc += 1;
            }
            inv.cur = p.m.insts[pc].w[0];
            inv.pc = pc + 1;
        }
        for v in &p.priv_vars {
            let w = &p.m.inst(*v).w;
            if w.len() > 3 {
                let init = p.konst(w[3])?;
                let T::Ptr(_, t) = *p.ty(w[0])? else { unreachable!() };
                for k in 0..self.invs.len() {
                    let at = p.var_at[v].0;
                    self.scatter(k, at, t, &init)?;
                }
            }
        }
        loop {
            loop {
                for k in 0..self.invs.len() {
                    // at the start of an interval an invocation is ready to run, has returned, or is in
                    // a subgroup that waits for the others
                    if self.invs[k].st == Status::Run && !self.run(k)? {
                        return Ok(()); // undefined behaviour, reported
                    }
                }
                if self.raced {
                    return Ok(());
                }
                // Operations over the subgroup order no shared memory: the interval goes on.
                match self.meet()? {
                    None => return Ok(()),
                    Some(true) => {}
                    Some(false) => break,
                }
            }
            // cooperative instructions: the same number in every invocation of a subgroup
            for k in 0..self.invs.len() {
                let (lid, sg, c) = (self.invs[k].lid, self.invs[k].sg, self.invs[k].coop);
                if let Some(r) = self.coop[sg as usize][LOOSE].get(c[LOOSE]) {
                    let t = format!("invocation {lid} does not execute {}, which handles a cooperative matrix, with the rest of subgroup {sg}", self.at(r.pc));
                    self.maybe.get_or_insert(t);
                }
                if let Some(r) = self.coop[sg as usize][STRICT].get(c[STRICT]) {
                    let rec = self.at(r.pc);
                    self.violation(Kind::Barrier, format!("invocation {lid} does not execute {rec} with the rest of subgroup {sg}"));
                    return Ok(());
                }
            }
            self.coop.iter_mut().flatten().for_each(|c| c.clear());
            self.invs.iter_mut().for_each(|i| i.coop = [0; 2]);
            self.ar.settle();
            // A subgroup that waits at a barrier of its own goes on. The ways go on too (they are compared
            // at the next barrier of the work group, up to which nothing brings all invocations together).
            if p.sub {
                match self.release_subgroups()? {
                    None => return Ok(()),
                    Some(true) => {
                        self.iv += 1;
                        continue;
                    }
                    Some(false) => {}
                }
            }
            // Reported as UNKNOWN; the run goes on as if the barrier had worked, to find what is wrong anyway.
            let uniform = self.converged();
            self.invs.iter_mut().for_each(|i| i.trail.log.clear());
            let done = self.invs.iter().filter(|i| i.st == Status::Done).count();
            if done == self.invs.len() {
                return Ok(());
            }
            let first = self.invs.iter().position(|i| i.st != Status::Done).unwrap();
            let Status::Barrier(b) = self.invs[first].st else { unreachable!() };
            let class = self.barrier_class(b)?;
            if class == Class::NotWorkgroup && done > 0 {
                return unk("a barrier that not every invocation of the work group reaches, with a scope smaller than the work group");
            }
            if done > 0 {
                let d = self.invs.iter().find(|i| i.st == Status::Done).unwrap().lid;
                let t = format!("invocation {} waits at {} while invocation {d} has returned", self.invs[first].lid, self.at(b));
                self.violation(Kind::Barrier, t);
                return Ok(());
            }
            let path = path_of(&self.invs[first]);
            for k in 0..self.invs.len() {
                if self.invs[k].st != Status::Barrier(b) || path_of(&self.invs[k]) != path {
                    let Status::Barrier(o) = self.invs[k].st else { unreachable!() };
                    if class == Class::NotWorkgroup {
                        return unk("different barriers with a scope smaller than the work group");
                    }
                    let t = format!(
                        "invocations {} and {} wait at different barriers or loop iterations ({}, {})",
                        self.invs[first].lid, self.invs[k].lid, self.at(b), self.at(o)
                    );
                    self.violation(Kind::Barrier, t);
                    return Ok(());
                }
            }
            if !uniform {
                let t = format!("the invocations of the work group reach {} on different ways, and nothing promises that they execute it together", self.at(b));
                self.maybe.get_or_insert(t);
            }
            self.invs.iter_mut().for_each(|i| i.st = Status::Run);
            self.iv += 1;
            if class == Class::Full {
                self.epoch += 1;
            } else if !self.partial.contains(&b) {
                self.partial.push(b);
            }
        }
    }

    /// Executes the operation over the subgroup at which the invocations of one wait, for each subgroup, and lets them go
    /// on. Returns whether there was one; None: undefined behaviour, reported. The whole subgroup has to be there, else the
    /// answer is UNKNOWN: see `linear::exec`. Whether all of them provably came together is seen at the next barrier
    /// (`converged`), with the rest of the way.
    fn meet(&mut self) -> R<Option<bool>> {
        if !self.p.groups {
            return Ok(Some(false));
        }
        let mut any = false;
        for sg in 0..self.lanes.len() {
            let of = std::mem::take(&mut self.lanes[sg]);
            let r = self.meet_one(&of);
            self.lanes[sg] = of;
            match r? {
                None => return Ok(None),
                Some(b) => any |= b,
            }
        }
        Ok(Some(any))
    }
    fn meet_one(&mut self, of: &[usize]) -> R<Option<bool>> {
        let waits = |k: &usize| if let Status::Group(pc) = self.invs[*k].st { Some((*k, pc)) } else { None };
        let Some((first, pc)) = of.iter().find_map(waits) else { return Ok(Some(false)) };
        let path = path_of(&self.invs[first]);
        if let Some(k) = of.iter().find(|k| self.invs[**k].st != Status::Group(pc) || path_of(&self.invs[**k]) != path) {
            return unk(format!(
                "{} is executed by a part of the subgroup: invocation {} comes to it, invocation {} of the same subgroup does not, or in another iteration",
                self.at(pc), self.invs[first].lid, self.invs[*k].lid
            ));
        }
        let id = self.p.m.insts[pc].w[1];
        let r = self.over_subgroup(of, pc).map_err(|e| match e {
            Bad::Unknown(s) => Bad::Unknown(format!("{s} ({})", self.at(pc))),
            e => e,
        })?;
        match r {
            Err(why) => {
                let t = format!("subgroup {}: {}: {why}", self.invs[first].sg, self.at(pc));
                self.violation(Kind::Value, t);
                return Ok(None);
            }
            Ok(vs) => {
                for (k, v) in of.iter().zip(vs) {
                    if self.p.relaxed[id as usize] {
                        thin(&mut self.ar, &v)?;
                    }
                    let inv = &mut self.invs[*k];
                    inv.regs[id as usize] = v;
                    inv.pc = pc + 1;
                    inv.st = Status::Run;
                    inv.trail.log.push(Way::Tangled(pc as u32));
                }
            }
        }
        Ok(Some(true))
    }

    /// The results of an operation for the invocations `of` a subgroup, in their order. Err: undefined behaviour.
    fn over_subgroup(&mut self, of: &[usize], pc: usize) -> R<Result<Vec<V>, String>> {
        macro_rules! sure {
            ($e:expr) => {
                match $e {
                    Ok(x) => x,
                    Err(groups::Fail::Unknown(t)) => return unk(t),
                    Err(groups::Fail::Fault(t)) => return Ok(Err(t)),
                }
            };
        }
        let p = self.p;
        let i = &p.m.insts[pc];
        let (o, rt, id) = (i.op, i.w[0], i.w[1]);
        let f = groups::form(i);
        let size = of.len() as u32;
        if p.k32(f.scope)? != groups::SUBGROUP {
            return unk("a scope other than Subgroup");
        }
        let cluster = f.cluster.map(|c| p.k32(c)).transpose()?;
        let mut values = Vec::with_capacity(of.len());
        if let Some(x) = f.value {
            let t = p.type_of(x)?;
            for k in of {
                let v = self.val(*k, x)?;
                let v = self.spread(t, v)?;
                if p.relaxed[id as usize] {
                    thin(&mut self.ar, &v)?;
                }
                comps(&v)?; // a scalar or vector
                values.push(v);
            }
        }
        let mut by = Vec::new();
        if let Some(x) = f.by {
            for k in of {
                by.push(match self.val(*k, x)? {
                    V::S(S::I(x)) => groups::Arg::Is(x),
                    V::S(S::U(_)) => groups::Arg::Undefined,
                    _ => groups::Arg::Data,
                });
            }
        }
        if groups::moves(o) {
            let from = sure!(groups::sources(o, &by, cluster, size));
            let mut out = Vec::with_capacity(of.len());
            for x in from {
                out.push(match x {
                    Some(k) => values[k as usize].clone(),
                    None => {
                        let u = self.undef(&format!("the value that {} takes from an invocation that the subgroup does not have", self.at(pc)));
                        self.spread(rt, V::S(u))?
                    }
                });
            }
            return Ok(Ok(out));
        }
        if groups::reduces(o) {
            let ranges = sure!(groups::folded(f.how.unwrap_or(u32::MAX), cluster, size));
            return self.reduce(o, id, &ranges, &values).map(Ok);
        }
        let all = |s: S| Ok(Ok(vec![V::S(s); of.len()]));
        match o {
            op::GROUP_NON_UNIFORM_ELECT => Ok(Ok((0..size).map(|k| V::S(S::B(k == 0))).collect())),
            op::GROUP_NON_UNIFORM_ALL | op::GROUP_NON_UNIFORM_ANY => {
                let and = o == op::GROUP_NON_UNIFORM_ALL;
                let mut r = S::B(and);
                for v in &values {
                    r = self.ar.logic(if and { Op::And } else { Op::Or }, r, one(v)?)?;
                }
                all(r)
            }
            op::GROUP_NON_UNIFORM_ALL_EQUAL => {
                let mut r = true;
                let first = comps(&values[0])?;
                for v in &values {
                    if let T::Float(w) = p.scalar(p.type_of(f.value.unwrap())?)?.0 {
                        usual(v, *w)?;
                    }
                    for (x, y) in first.iter().zip(comps(v)?) {
                        r &= match (*x, y) {
                            (S::U(_) | S::F(E::U(_)), _) => return all(*x),
                            (_, S::U(_) | S::F(E::U(_))) => return all(y),
                            (S::I(x), S::I(y)) => x == y,
                            (S::B(x), S::B(y)) => x == y,
                            (S::F(x), S::F(y)) if Arena::konst(x).is_some() && Arena::konst(y).is_some() => Arena::konst(x) == Arena::konst(y),
                            _ => return unk("a comparison over the subgroup of values that depend on data"),
                        };
                    }
                }
                all(S::B(r))
            }
            op::GROUP_NON_UNIFORM_BALLOT => {
                let mut yes = Vec::with_capacity(of.len());
                for v in &values {
                    match one(v)? {
                        S::B(b) => yes.push(b),
                        u @ S::U(_) => return Ok(Ok(vec![self.spread(rt, V::S(u))?; of.len()])),
                        _ => return unk("a ballot on data"),
                    }
                }
                let v = V::C(groups::ballot(&yes).map(|x| V::S(S::I(x))).to_vec().into());
                Ok(Ok(vec![v; of.len()]))
            }
            _ => {
                let mut out = Vec::with_capacity(of.len());
                let mut first = None;
                for (k, v) in values.iter().enumerate() {
                    let mut x = [0; 4];
                    let mut bad = None;
                    for (x, s) in x.iter_mut().zip(comps(v)?) {
                        match s {
                            S::I(b) => *x = b,
                            S::U(_) => bad = Some(s),
                            _ => return unk("a ballot that depends on data"),
                        }
                    }
                    if o == op::GROUP_NON_UNIFORM_INVERSE_BALLOT && (bad.is_some() || *first.get_or_insert(x) != x) {
                        return Ok(Err("a ballot that is undefined or not the same in the whole subgroup".into()));
                    }
                    let r = sure!(groups::read(o, x, k as u32, size, by.get(k).copied(), f.how));
                    out.push(V::S(match (bad, r) {
                        (Some(u), _) => u,
                        (_, groups::Out::I(x)) => S::I(x),
                        (_, groups::Out::B(b)) => S::B(b),
                        (_, groups::Out::Undefined(t)) => self.undef(t),
                    }));
                }
                Ok(Ok(out))
            }
        }
    }

    /// A reduction or scan (instruction `o` with result `id`) of the values of a subgroup.
    ///
    /// Nothing states the order in which a device adds up. It does not matter for integers, and rounding of tensor data is not
    /// judged. Constants that are not 0 are refused as everywhere (`arith`), and so is a sum in fp16 where the definition
    /// has fp32 (`Arena::narrowing`).
    fn reduce(&mut self, o: u16, id: Id, ranges: &[std::ops::Range<u32>], values: &[V]) -> R<Vec<V>> {
        use op::*;
        let p = self.p;
        let t = p.type_of(id)?;
        let (width, small) = match p.scalar(t)?.0 {
            T::Float(w) => (Some(*w), None),
            T::Small(w, _) => (None, Some(*w)),
            _ => (None, None),
        };
        let signed = matches!(o, GROUP_NON_UNIFORM_S_MIN | GROUP_NON_UNIFORM_S_MAX);
        let mut values = values.to_vec();
        for v in &mut values {
            if let Some(w) = width {
                usual(v, w)?;
            }
            if let (Some(w), true) = (small, signed) {
                *v = lift1(v, &mut |x| extended(x, w))?;
            }
        }
        let e = match (groups::identity(o, small.unwrap_or(32)), groups::identity_f(o)) {
            (_, Some(x)) => S::F(cst(x)),
            (Some(x), _) if matches!(p.scalar(t)?.0, T::Bool) => S::B(x != 0),
            (Some(x), _) => S::I(x),
            _ => return unk(name(o)),
        };
        let e = match p.ty(t)? {
            T::Vec(_, n) => V::C(vec![V::S(e); *n as usize].into()),
            _ => V::S(e),
        };
        let ar = &mut self.ar;
        let mut add = |x: S, y: S| -> R<S> {
            Ok(match o {
                GROUP_NON_UNIFORM_F_ADD => S::F(arith(ar, Op::Add, fl(x)?, fl(y)?)?),
                GROUP_NON_UNIFORM_F_MUL => S::F(arith(ar, Op::Mul, fl(x)?, fl(y)?)?),
                GROUP_NON_UNIFORM_F_MIN => S::F(ar.f2(Op::Min, fl(x)?, fl(y)?)?),
                GROUP_NON_UNIFORM_F_MAX => S::F(ar.f2(Op::Max, fl(x)?, fl(y)?)?),
                GROUP_NON_UNIFORM_I_ADD => int2(ar, I_ADD, x, y)?,
                GROUP_NON_UNIFORM_I_MUL => int2(ar, I_MUL, x, y)?,
                GROUP_NON_UNIFORM_BITWISE_AND => int2(ar, BITWISE_AND, x, y)?,
                GROUP_NON_UNIFORM_BITWISE_OR => int2(ar, BITWISE_OR, x, y)?,
                GROUP_NON_UNIFORM_BITWISE_XOR => int2(ar, BITWISE_XOR, x, y)?,
                GROUP_NON_UNIFORM_LOGICAL_AND => ar.logic(Op::And, x, y)?,
                GROUP_NON_UNIFORM_LOGICAL_OR => ar.logic(Op::Or, x, y)?,
                _ => match (x, y) {
                    (S::U(_), _) => x,
                    (_, S::U(_)) => y,
                    (S::I(a), S::I(b)) => S::I(groups::add(o, a, b).expect("an integer operation")),
                    (S::B(a), S::B(b)) => S::B(a != b),
                    _ => return unk("this reduction of values that depend on data"),
                },
            })
        };
        let mut out = groups::fold(ranges, &values, &mut || Ok(e.clone()), &mut |x, y| lift2(x, y, &mut add))?;
        for v in &mut out {
            if let Some(w) = width {
                representable(v, w)?;
                if w == 16 || p.relaxed[id as usize] {
                    floats(v, &mut |e| self.ar.narrowing(e));
                }
            }
            if small.is_some() {
                *v = p.fitted(&mut self.ar, o, t, v.clone())?;
            }
        }
        Ok(out)
    }

    /// `rules::converged` for all invocations. Returns whether they are at one dynamic instance again;
    /// instructions that a subgroup did not provably execute together make the answer UNKNOWN (`maybe`).
    fn converged(&mut self) -> bool {
        if !self.p.tangled {
            return true;
        }
        let logs: Vec<&[Way]> = self.invs.iter().map(|i| &i.trail.log[..]).collect();
        let sg: Vec<u32> = self.invs.iter().map(|i| i.sg).collect();
        let (uniform, why) = rules::converged(&logs, &sg);
        if let Some((f, j, pc)) = why {
            let t = format!(
                "invocations {} and {} of subgroup {} reach {} on different ways, and nothing promises that they execute it together",
                self.invs[f].lid, self.invs[j].lid, self.invs[j].sg, self.at(pc as usize)
            );
            self.maybe.get_or_insert(t);
        }
        uniform
    }

    /// Lets every subgroup go on that waits at a barrier with execution scope Subgroup. Returns
    /// whether there was one; None: its invocations do not wait at the same barrier (reported).
    fn release_subgroups(&mut self) -> R<Option<bool>> {
        let mut any = false;
        for sg in 0..self.sge.len() as u32 {
            let of: Vec<usize> = (0..self.invs.len()).filter(|k| self.invs[*k].sg == sg).collect();
            let mut at = None;
            for k in &of {
                if let Status::Barrier(b) = self.invs[*k].st {
                    if self.p.k32(self.p.m.insts[b].w[0])? == 3 {
                        at = Some((*k, b));
                        break;
                    }
                }
            }
            let Some((first, b)) = at else { continue };
            let path = path_of(&self.invs[first]);
            if let Some(k) = of.iter().find(|k| self.invs[**k].st != Status::Barrier(b) || path_of(&self.invs[**k]) != path) {
                let t = format!(
                    "invocation {} waits at {} for the rest of subgroup {sg}, invocation {} does not reach it",
                    self.invs[first].lid, self.at(b), self.invs[*k].lid
                );
                self.violation(Kind::Barrier, t);
                return Ok(None);
            }
            let w = &self.p.m.insts[b].w;
            self.barrier_class(b)?;
            if orders_subgroup(self.p.k32(w[0])?, self.p.k32(w[1])?, self.p.k32(w[2])?) {
                self.sge[sg as usize] += 1;
            } else if !self.partial.contains(&b) {
                self.partial.push(b);
            }
            for k in &of {
                self.invs[*k].st = Status::Run;
                // judged with the rest of the way: `converged`
                self.invs[*k].trail.log.push(Way::Tangled(b as u32));
            }
            any = true;
        }
        Ok(Some(any))
    }

    fn barrier_class(&self, pc: usize) -> R<Class> {
        let w = &self.p.m.insts[pc].w;
        let (ex, mem, sem) = (self.p.k32(w[0])?, self.p.k32(w[1])?, self.p.k32(w[2])?);
        if ex != 2 && !self.p.sub {
            return Ok(Class::NotWorkgroup);
        }
        // at most one of Acquire, Release, AcquireRelease; storage classes, MakeAvailable, MakeVisible
        if sem & !0x6fce != 0 || (sem & 0xe).count_ones() > 1 {
            return unk(format!("{}: memory semantics {sem:#x}", self.at(pc)));
        }
        if ex != 2 {
            return Ok(Class::NotWorkgroup);
        }
        let acq_rel = sem & 0x8 != 0;
        Ok(if matches!(mem, 1 | 2 | 5) && acq_rel && sem & 0x100 != 0 { Class::Full } else { Class::NoOrder })
    }

    // ---- races

    fn agent_name(&self, a: Acc) -> String {
        let i = self.at(a.pc as usize);
        if a.agent >> 31 == 0 {
            format!("invocation {} ({i})", a.agent)
        } else {
            format!("subgroup {} ({i}, cooperative access {})", a.agent >> 22 & 0x1ff, a.agent & 0x3f_ffff)
        }
    }

    fn slot_name(&self, slot: u64) -> String {
        for v in &self.p.shared_vars {
            let (at, n) = self.p.var_at[v];
            if slot >= at && slot < at + n {
                let k = slot - at;
                let Ok(T::Ptr(_, t)) = self.p.ty(self.p.m.inst(*v).w[0]) else { unreachable!() };
                if let Ok(T::Arr(e, _)) = self.p.ty(*t) {
                    if let Ok(T::Vec(_, m)) = self.p.ty(*e) {
                        return format!("{}[{}].{}", self.p.var_name(*v), k / *m as u64, ["x", "y", "z", "w"][(k % *m as u64) as usize]);
                    }
                }
                return format!("{}[{k}]", self.p.var_name(*v));
            }
        }
        format!("shared scalar {slot}")
    }

    fn sg_of(&self, agent: u32) -> u32 {
        if agent >> 31 == 1 { agent >> 22 & 0x1ff } else { self.invs[agent as usize].sg }
    }

    fn touch(&mut self, slot: u64, agent: u32, pc: usize, write: bool) -> R<()> {
        let sg = self.sg_of(agent);
        let sub = self.p.sub;
        let me = Acc { agent, pc: pc as u32, iv: self.iv, sg, sge: self.sge[sg as usize] };
        let c = &mut self.cells[slot as usize];
        if c.epoch != self.epoch {
            *c = Cell { epoch: self.epoch, ..EMPTY };
        }
        let mut hit = c.conflict(&me, write, sub);
        c.record(me, write, sub);
        let mut why = "in the same barrier interval";
        if let Some((o, _)) = hit {
            if o.iv != self.iv {
                // only barriers that do not order shared memory lie between them. No order at all:
                // no OpMemoryBarrier that could add one ran since the interval of the first access,
                // or no barrier has Workgroup execution scope; and the agents are in different
                // subgroups or no scope involved is the subgroup. Otherwise the tool does not know:
                // the answer for this work group is UNKNOWN unless a definite violation follows.
                let same_sg = self.sg_of(o.agent) == self.sg_of(agent);
                let (mut sub, mut all_narrow) = (false, true);
                for b in &self.partial {
                    let w = &self.p.m.insts[*b].w;
                    sub |= self.p.k32(w[0])? != 2 || !matches!(self.p.k32(w[1])?, 1 | 2 | 5);
                    all_narrow &= self.barrier_class(*b)? == Class::NotWorkgroup;
                }
                let none = self.membar_iv.is_none_or(|i| i < o.iv) || all_narrow;
                if !none || (same_sg && sub) {
                    if self.maybe.is_none() {
                        self.maybe = Some(format!(
                            "shared accesses ordered, if at all, by {} (its scope or semantics are not the supported ones)",
                            self.at(*self.partial.last().expect("a barrier was passed"))
                        ));
                    }
                    hit = None;
                }
                why = "with only a barrier between them that does not order shared memory";
            }
        }
        if self.p.has_weak {
            let s = slot as usize;
            if hit.is_none() {
                hit = if self.p.weak[pc] { self.ever[s].conflict(&me, write, false) } else { self.weakc[s].conflict(&me, write, false) };
                if hit.is_some() {
                    let mk = self.p.m.insts.iter().any(|i| {
                        let k = match i.op {
                            op::CONTROL_BARRIER => 2,
                            op::MEMORY_BARRIER => 1,
                            _ => return false,
                        };
                        self.p.k32(i.w[k]).map(|s| s & 0x6000 != 0).unwrap_or(true)
                    });
                    if mk {
                        return unk("shared accesses made available or visible by a barrier instead of by the access");
                    }
                    why = "and one of them is private or not made available / visible to the work group";
                }
            }
            self.ever[s].record(me, write, false);
            if self.p.weak[pc] {
                self.weakc[s].record(me, write, false);
            }
        }
        if let Some((o, ow)) = hit {
            if !self.raced {
                let t = format!(
                    "race on {}: {} {} it, {} {} it, {why} (interval {})",
                    self.slot_name(slot),
                    self.agent_name(o),
                    if ow { "writes" } else { "reads" },
                    self.agent_name(me),
                    if write { "writes" } else { "reads" },
                    self.iv
                );
                self.violation(Kind::Race, t);
            }
            self.raced = true;
        }
        Ok(())
    }

    // ---- memory

    /// The scalars of `v`, a value of type `t`, into the private slots from `at` on.
    fn scatter(&mut self, k: usize, at: u64, t: Id, v: &V) -> R<()> {
        let n = self.p.slots(t)?;
        if n == 1 && !matches!(v, V::C(_)) {
            self.invs[k].mem[at as usize] = v.clone();
            return Ok(());
        }
        match v {
            V::C(xs) => {
                self.p.fits(t, xs.len())?;
                let mut at = at;
                for (i, x) in xs.iter().enumerate() {
                    let e = match self.p.ty(t)? {
                        T::Vec(e, _) | T::Arr(e, _) => *e,
                        T::Struct(ms, _) => ms[i],
                        t => return unk(format!("store of {t:?}")),
                    };
                    self.scatter(k, at, e, x)?;
                    at += self.p.slots(e)?;
                }
                Ok(())
            }
            V::S(S::U(_)) => {
                for i in 0..n {
                    self.invs[k].mem[(at + i) as usize] = v.clone();
                }
                Ok(())
            }
            _ => unk("store of a value that does not fit its type"),
        }
    }

    /// A value of type `t` from consecutive scalars.
    fn gather(&self, t: Id, next: &mut dyn FnMut(&T) -> R<V>) -> R<V> {
        let p = self.p;
        Ok(match p.ty(t)? {
            T::Vec(e, n) | T::Arr(e, n) => V::C((0..*n).map(|_| self.gather(*e, next)).collect::<R<Vec<V>>>()?.into()),
            T::Struct(ms, _) => V::C(ms.iter().map(|m| self.gather(*m, next)).collect::<R<Vec<V>>>()?.into()),
            x => next(x)?,
        })
    }

    fn undef(&mut self, why: &str) -> S {
        S::U(self.ar.undefined(why))
    }

    fn load(&mut self, k: usize, q: &Ptr, pc: usize) -> R<V> {
        let p = self.p;
        if q.bad {
            return Ok(V::S(self.undef("an out-of-bounds read")));
        }
        // (loading an image is loading its handle; a fetch from the output is refused elsewhere)
        if q.sc != sc::UNIFORM_CONSTANT && p.no_read.contains(&q.var) {
            return unk(format!("{} reads {}, which is declared NonReadable", self.at(pc), p.var_name(q.var)));
        }
        match q.sc {
            sc::UNIFORM_CONSTANT => Ok(V::Img(p.m.binding(q.var).unwrap())),
            sc::INPUT if groups::MASKS.contains(&p.m.builtin(q.var).unwrap()) => {
                let v = groups::mask(p.m.builtin(q.var).unwrap(), self.invs[k].sg_id, self.sg_size);
                let mut o = q.off as usize;
                self.gather(q.ty, &mut |_| {
                    o += 1;
                    Ok(V::S(S::I(v[o - 1])))
                })
            }
            sc::INPUT => {
                let i = match p.m.builtin(q.var).unwrap() {
                    24 => 0,
                    26 => 1,
                    27 => 2,
                    28 => 3,
                    29 => 4,
                    36 => 5,
                    38 => 6,
                    40 => 7,
                    _ => 8,
                };
                let v = self.invs[k].inputs[i];
                let mut o = q.off as usize;
                self.gather(q.ty, &mut |_| {
                    o += 1;
                    Ok(V::S(S::I(v[o - 1])))
                })
            }
            sc::FUNCTION | sc::PRIVATE => {
                if let Some(i) = q.el {
                    let (m, n) = (self.invs[k].mem[q.off as usize].clone(), self.share(k, q.mat)?);
                    self.elements = true;
                    let els = self.own_elements(k, &m, q.mat, n)?;
                    return Ok(V::S(S::F(els[i as usize])));
                }
                let mut o = q.off as usize;
                self.gather(q.ty, &mut |_| {
                    o += 1;
                    Ok(self.invs[k].mem[o - 1].clone())
                })
            }
            sc::WORKGROUP => {
                let n = p.slots(q.ty)?;
                let lid = self.invs[k].lid;
                for s in q.off..q.off + n {
                    self.touch(s, lid, pc, false)?;
                }
                let ar = &mut self.ar;
                let vals: Vec<S> = self.shared[q.off as usize..(q.off + n) as usize].iter().map(|s| ar.scalar(*s)).collect();
                let mut vals = vals.into_iter();
                self.gather(q.ty, &mut |_| Ok(V::S(vals.next().unwrap())))
            }
            sc::UNIFORM | sc::PUSH_CONSTANT | sc::STORAGE_BUFFER => {
                let mut ls = Vec::new();
                self.p.leaves(q.ty, q.off, &mut ls)?;
                let mut vals = Vec::with_capacity(ls.len());
                for (at, t) in ls {
                    vals.push(self.load_leaf(k, q, at, t, pc)?);
                }
                let mut it = vals.into_iter();
                self.gather(q.ty, &mut |_| Ok(V::S(it.next().unwrap())))
            }
            s => unk(format!("load from storage class {s}")),
        }
    }

    fn load_leaf(&mut self, k: usize, q: &Ptr, at: u64, t: Id, pc: usize) -> R<S> {
        let p = self.p;
        let io = self.io;
        let half = matches!(p.ty(t)?, T::Float(16) | T::Small(16, _));
        let float = matches!(p.ty(t)?, T::Float(_));
        if let T::Small(8, _) = p.ty(t)? {
            return unk("a byte of a buffer");
        }
        if at % if half { 2 } else { 4 } != 0 {
            return unk("a misaligned buffer access");
        }
        let (what, w): (&str, S) = if q.sc == sc::STORAGE_BUFFER {
            let b = p.m.binding(q.var).unwrap();
            let (_, nm, buf) = io.bufs.iter().find(|x| x.0 == b).unwrap();
            let me = who(self.group, self.invs[k].lid);
            let get = |ar: &mut Arena, i: u64| -> R<Option<E>> {
                if let Buf::ReadWrite { readers, .. } = buf {
                    if let Some(r) = readers.get(i as usize) {
                        let _ = r.try_update(Ordering::Relaxed, Ordering::Relaxed, |x| (x != me && x != u64::MAX).then_some(if x == 0 { me } else { u64::MAX }));
                    }
                }
                Ok(match buf {
                    Buf::WeightSrc { len, live } => {
                        (i < *len).then(|| E::A(super::sym::atom(super::sym::WT, live.map(|l| l.source(i)).unwrap_or(i))))
                    }
                    Buf::Packed(v) | Buf::ReadWrite { init: v, .. } => match v.get(i as usize) {
                        None => None,
                        Some(Some(e)) => Some(io.stored(ar, *e)),
                        Some(None) => Some(E::U(ar.undefined("an element of the packed weight that the pack shader did not write"))),
                    },
                    Buf::PackOut { .. } => return unk("a read of the packed weight in the pack shader"),
                })
            };
            let lo = get(&mut self.ar, at / 2)?;
            if half {
                match lo {
                    Some(e) if float => return Ok(S::F(e)),
                    Some(e) => {
                        let w = self.ar.pair(e, ZERO)?;
                        return Ok(self.ar.scalar(w));
                    }
                    None => (nm, S::U(u32::MAX)),
                }
            } else {
                match (lo, get(&mut self.ar, at / 2 + 1)?) {
                    (Some(a), Some(b)) => (nm, self.ar.pair(a, b)?),
                    _ => (nm, S::U(u32::MAX)),
                }
            }
        } else {
            let (nm, words) = if q.sc == sc::PUSH_CONSTANT {
                ("push constants", &io.push)
            } else {
                let b = p.m.binding(q.var).unwrap();
                let u = io.ubos.iter().find(|x| x.0 == b).unwrap();
                (u.1, &u.2)
            };
            if half {
                return unk("16 bits in a uniform block");
            }
            (nm, words.get(at as usize / 4).copied().unwrap_or(S::U(u32::MAX)))
        };
        if w == S::U(u32::MAX) {
            let t = format!("invocation {}: {} reads {what} at byte {at}, past its end", self.invs[k].lid, self.at(pc));
            self.violation(Kind::Bounds, t);
            let u = self.undef("an out-of-bounds read");
            return Ok(u);
        }
        let w = self.ar.scalar(w);
        Ok(if float { S::F(self.ar.of_bits32(w)?) } else { w })
    }

    fn store(&mut self, k: usize, q: &Ptr, v: &V, pc: usize) -> R<()> {
        let p = self.p;
        if q.bad {
            return Ok(());
        }
        if p.no_write.contains(&q.var) {
            return unk(format!("{} writes {}, which is declared NonWritable", self.at(pc), p.var_name(q.var)));
        }
        match q.sc {
            sc::FUNCTION | sc::PRIVATE => {
                if let Some(i) = q.el {
                    let V::S(x) = v else { return unk("store of a composite to a matrix element") };
                    let (m, n) = (std::mem::replace(&mut self.invs[k].mem[q.off as usize], V::None), self.share(k, q.mat)?);
                    self.elements = true;
                    let mut els = self.own_elements(k, &m, q.mat, n)?;
                    drop(m);
                    Rc::make_mut(&mut els)[i as usize] = fl(*x)?;
                    self.invs[k].mem[q.off as usize] = V::Own(els);
                    return Ok(());
                }
                self.scatter(k, q.off, q.ty, v)
            }
            sc::WORKGROUP => {
                let mut leaves = Vec::new();
                self.flat(q.ty, v, &mut leaves)?;
                let lid = self.invs[k].lid;
                for (i, s) in leaves.into_iter().enumerate() {
                    let at = q.off + i as u64;
                    self.touch(at, lid, pc, true)?;
                    self.shared[at as usize] = s;
                }
                Ok(())
            }
            sc::STORAGE_BUFFER => {
                let b = p.m.binding(q.var).unwrap();
                let (_, nm, buf) = self.io.bufs.iter().find(|x| x.0 == b).unwrap();
                let len = match buf {
                    Buf::PackOut { len } => *len,
                    Buf::ReadWrite { init, .. } => init.len() as u64,
                    _ => {
                    let t = format!("invocation {}: {} writes {nm}, which is not an output", self.invs[k].lid, self.at(pc));
                    self.violation(Kind::Ownership, t);
                    return Ok(());
                    }
                };
                let (mut ls, mut vals) = (Vec::new(), Vec::new());
                self.p.leaves(q.ty, q.off, &mut ls)?;
                self.flat(q.ty, v, &mut vals)?;
                for ((at, t), v) in ls.into_iter().zip(vals) {
                    let es = match (p.ty(t)?, v) {
                        (T::Float(16), v) => vec![(at / 2, fl(v)?)],
                        (T::Small(16, _), w) => vec![(at / 2, self.ar.half(w, 0)?)],
                        (T::Small(..), _) => return unk("a byte written to a buffer"),
                        (T::Float(_), v) => {
                            let w = self.ar.bits32(fl(v)?)?;
                            vec![(at / 2, self.ar.half(w, 0)?), (at / 2 + 1, self.ar.half(w, 1)?)]
                        }
                        (_, w) => vec![(at / 2, self.ar.half(w, 0)?), (at / 2 + 1, self.ar.half(w, 1)?)],
                    };
                    if at % p.bytes(t)? as u64 != 0 {
                        return unk("a misaligned buffer access");
                    }
                    for (i, e) in es {
                        if i >= len {
                            let t = format!("invocation {}: {} writes {nm} at f16 element {i}, past its end ({len})", self.invs[k].lid, self.at(pc));
                            self.violation(Kind::Bounds, t);
                            continue;
                        }
                        let poison = matches!(e, E::U(u) if self.ar.is_poison(u));
                        self.buf.push(BufWrite { at: i, val: e, poison, lid: self.invs[k].lid });
                    }
                }
                Ok(())
            }
            s => unk(format!("store to storage class {s}")),
        }
    }

    /// The scalars of a value of type `t` (undefined composites are spread).
    fn flat(&self, t: Id, v: &V, out: &mut Vec<S>) -> R<()> {
        match v {
            V::S(S::U(u)) => {
                for _ in 0..self.p.slots(t)? {
                    out.push(S::U(*u));
                }
                Ok(())
            }
            V::S(s) => {
                if self.p.slots(t)? != 1 {
                    return unk("store of a value that does not fit its type");
                }
                out.push(*s);
                Ok(())
            }
            V::C(xs) => {
                self.p.fits(t, xs.len())?;
                for (i, x) in xs.iter().enumerate() {
                    let e = match self.p.ty(t)? {
                        T::Vec(e, _) | T::Arr(e, _) => *e,
                        T::Struct(ms, _) => ms[i],
                        _ => return unk("a composite of a scalar type"),
                    };
                    self.flat(e, x, out)?;
                }
                Ok(())
            }
            _ => unk("an object in memory"),
        }
    }

    /// An index outside a vector or array of known size is undefined behaviour here, not only where
    /// the pointer is used. For a runtime array (its length is that of the buffer) the access reports
    /// it; without one the answer is UNKNOWN.
    fn chain(&mut self, k: usize, base: &Ptr, idx: &[Id], pc: usize) -> R<Ptr> {
        let p = self.p;
        let mut q = base.clone();
        let bytes = matches!(q.sc, sc::UNIFORM | sc::PUSH_CONSTANT | sc::STORAGE_BUFFER);
        for id in idx {
            let i = match self.val(k, *id)? {
                // an index is read as a signed number
                V::S(S::I(i)) => match p.ty(p.type_of(*id)?)? {
                    T::Small(w, _) => ((i << (32 - w)) as i32 >> (32 - w)) as u32,
                    _ => i,
                },
                V::S(S::U(u)) => {
                    if !q.bad {
                        let t = format!("invocation {}: {}: an index that is undefined ({})", self.invs[k].lid, self.at(pc), self.ar.why(u));
                        self.violation(Kind::Bounds, t);
                    }
                    q.bad = true;
                    0
                }
                _ => return unk("an address that depends on data"),
            };
            let (e, n) = match p.ty(q.ty)? {
                T::Struct(ms, off) => {
                    let Some(m) = ms.get(i as usize) else { return unk("struct member index") };
                    if bytes {
                        let Some(o) = off[i as usize] else { return unk("block member without an offset") };
                        q.off += o as u64;
                    } else {
                        for x in &ms[..i as usize] {
                            q.off += p.slots(*x)?;
                        }
                    }
                    q.ty = *m;
                    continue;
                }
                T::Vec(e, n) | T::Arr(e, n) => (*e, Some(*n)),
                T::RtArr(e, _) => (*e, None),
                T::Coop { comp, .. } if matches!(q.sc, sc::FUNCTION | sc::PRIVATE) => {
                    let n = self.share(k, q.ty)?;
                    if i >= n {
                        if !q.bad {
                            let t = format!("invocation {}: {}: index {i} of a cooperative matrix with {n} elements per invocation", self.invs[k].lid, self.at(pc));
                            self.violation(Kind::Bounds, t);
                        }
                        q.bad = true;
                    }
                    (q.el, q.mat, q.ty) = (Some(if i < n { i } else { 0 }), q.ty, *comp);
                    continue;
                }
                T::Coop { .. } => return unk("a single element of a cooperative matrix: which row and column it is depends on the device. Store the matrix to memory instead"),
                t => return unk(format!("index into {t:?}")),
            };
            // indices are signed
            if n.map(|n| i >= n).unwrap_or(i >= 1 << 31) {
                if !q.bad {
                    let size = n.map(|n| n.to_string()).unwrap_or("runtime".into());
                    let t = format!("invocation {}: {}: index {} of {} (size {size})", self.invs[k].lid, self.at(pc), i as i32, p.var_name(q.var));
                    self.violation(Kind::Bounds, t);
                }
                q.bad = true;
            }
            let i = if q.bad { 0 } else { i as u64 };
            if let (T::RtArr(_, s), sc::STORAGE_BUFFER) = (p.ty(q.ty)?, q.sc) {
                let b = p.m.binding(q.var).unwrap();
                let len = self.io.bufs.iter().find(|x| x.0 == b).unwrap().2.len();
                if (i + 1) * *s as u64 > 2 * len {
                    let t = format!("{}: index {i} is past the end of {}", self.at(pc), p.var_name(q.var));
                    self.maybe.get_or_insert(t);
                }
            }
            if bytes {
                q.off += i * match p.ty(q.ty)? {
                    T::RtArr(_, s) if *s > 0 => *s as u64,
                    T::Vec(e, _) => p.bytes(*e)? as u64,
                    _ => return unk("an array without a stride in a buffer"),
                };
            } else {
                let sz = p.slots(e)?;
                if matches!(p.ty(q.ty)?, T::Arr(..)) {
                    q.lim = q.off + n.unwrap() as u64 * sz;
                }
                q.off += i * sz;
            }
            q.ty = e;
        }
        Ok(q)
    }

    // ---- instructions

    /// Elements of a cooperative matrix each invocation holds (OpCooperativeMatrixLengthKHR).
    fn share(&self, k: usize, t: Id) -> R<u32> {
        let (rows, cols, _, _) = self.coop_ty(t)?;
        let (n, s) = (rows * cols, self.sg_size);
        if n % s != 0 {
            return unk("a cooperative matrix whose elements are not shared out evenly");
        }
        Ok(groups::share(n / s, self.invs[k].sg_id, s, self.d.elems == Elems::Uneven))
    }

    /// The elements of matrix `m` (of type `t`) that invocation `k` holds.
    fn own_elements(&self, k: usize, m: &V, t: Id, n: u32) -> R<Rc<[E]>> {
        Ok(match m {
            V::Own(e) => e.clone(),
            V::S(S::U(u)) => vec![E::U(*u); n as usize].into(),
            V::Mat(id) => {
                let mt = &self.ar.mats[*id as usize];
                (0..n)
                    .map(|i| {
                        let e = self.element(k, t, i)?;
                        Ok(match &mt.m {
                            Mat::El(v) => v[e as usize],
                            Mat::Fill(e) => *e,
                            _ => E::M(*id, (e / mt.cols) as u16, (e % mt.cols) as u16),
                        })
                    })
                    .collect::<R<Vec<E>>>()?
                    .into()
            }
            _ => return unk("an element of something that is not a cooperative matrix"),
        })
    }

    /// Row-major number of element `i` of the share of invocation `k`.
    fn element(&self, k: usize, t: Id, i: u32) -> R<u32> {
        let (rows, cols, _, _) = self.coop_ty(t)?;
        let n = rows * cols / self.sg_size;
        let s = self.invs[k].inputs[8][0];
        Ok(match self.d.elems {
            Elems::Rows => s * n + i,
            Elems::Columns => {
                let c = i * self.sg_size + s;
                c / rows + c % rows * cols
            }
            Elems::Uneven => {
                let at = groups::place(n, s, self.sg_size, true, i);
                let c = at % n * self.sg_size + at / n;
                c / rows + c % rows * cols
            }
        })
    }

    /// The operand `slot` of the cooperative instruction that invocation `k` just recorded or
    /// joined, when it is given by the elements the invocations hold: the matrix all invocations
    /// of the subgroup put together. Its elements are read when the output is compared, after
    /// every invocation reached the instruction (checked at the next barrier).
    fn fill_own(&mut self, k: usize, t: Id, slot: usize, els: &[E]) -> R<()> {
        let inv = &self.invs[k];
        let rec = &self.coop[inv.sg as usize][STRICT][inv.coop[STRICT] - 1];
        let (m, res) = (rec.own[slot].expect("operand kind is part of the key"), rec.res);
        let at: Vec<u32> = (0..els.len() as u32).map(|i| self.element(k, t, i)).collect::<R<_>>()?;
        let deep = self.ar.fill(m, res, at.into_iter().zip(els.iter().copied()));
        if deep as u64 * self.sg_size as u64 * 2 > super::sym::MAX_DEPTH as u64 {
            self.maybe.get_or_insert("cooperative matrices put together from deeply nested expressions".into());
        }
        Ok(())
    }

    fn val(&mut self, k: usize, id: Id) -> R<V> {
        let p = self.p;
        match &p.consts[id as usize] {
            V::None => {}
            V::S(s) => {
                if !p.coop_const.is_empty() {
                    if let Some((rows, cols)) = p.coop_const.get(&id) {
                        return Ok(V::Mat(self.ar.mat(*rows, *cols, Mat::Fill(fl(*s)?))));
                    }
                }
                if let S::U(u32::MAX) = s {
                    return Ok(V::S(self.undef("OpUndef")));
                }
                return Ok(V::S(*s));
            }
            v => return Ok(v.clone()),
        }
        match &self.invs[k].regs[id as usize] {
            V::None => {
                let i = p.m.inst(id);
                if i.op == op::VARIABLE {
                    let T::Ptr(s, t) = *p.ty(i.w[0])? else { unreachable!() };
                    let (at, n) = p.var_at.get(&id).copied().unwrap_or((0, 0));
                    return Ok(V::P(Ptr { sc: s, var: id, off: at, ty: t, lim: at + n, el: None, mat: 0, bad: false, relaxed: p.relaxed[id as usize] }));
                }
                unk(format!("%{id} is used before it is defined"))
            }
            v => Ok(v.clone()),
        }
    }

    fn ptr(&mut self, k: usize, id: Id) -> R<Ptr> {
        match self.val(k, id)? {
            V::P(p) => Ok(p),
            _ => unk("a pointer that is not a variable or access chain"),
        }
    }

    fn jump(&mut self, k: usize, target: Id) -> R<()> {
        let m = self.p.m;
        let at = self.p.label[target as usize];
        let inv = &mut self.invs[k];
        inv.prev = inv.cur;
        inv.cur = target;
        inv.pc = at + 1;
        inv.trail.jump(target, self.p.tangled);
        let mut news = Vec::new();
        let prev = inv.prev;
        while m.insts[self.invs[k].pc].op == op::PHI {
            let i = &m.insts[self.invs[k].pc];
            let Some(c) = i.w[2..].chunks(2).find(|c| c[1] == prev) else { return unk("OpPhi without the predecessor") };
            let mut v = self.val(k, c[0])?;
            let pc = self.invs[k].pc;
            if self.p.tangle[pc] == Tangle::Choice {
                v = self.choice(k, pc, prev as u64, v)?;
            }
            if self.p.relaxed[i.w[1] as usize] {
                thin(&mut self.ar, &v)?;
            }
            news.push((i.w[1], v));
            self.invs[k].pc += 1;
        }
        for (id, v) in news {
            self.invs[k].regs[id as usize] = v;
        }
        Ok(())
    }

    /// A cooperative-matrix instruction: the first invocation of the subgroup to reach a dynamic
    /// instance performs it, the others must reach the same one with the same operands.
    fn instance(&mut self, k: usize, stream: usize, pc: usize, ops: [u64; 4]) -> Same {
        let inv = &mut self.invs[k];
        let Some(r) = self.coop[inv.sg as usize][stream].get(inv.coop[stream]) else { return Same::First };
        inv.coop[stream] += 1;
        inv.trail.log.push(Way::Tangled(pc as u32));
        match r.pc == pc && r.path == path_of(inv) {
            true if r.ops == ops => Same::Yes(r.res),
            true => Same::Operands(r.res),
            false => Same::No,
        }
    }
    fn record(&mut self, k: usize, stream: usize, pc: usize, ops: [u64; 4], res: u32) {
        let inv = &mut self.invs[k];
        inv.coop[stream] += 1;
        inv.trail.log.push(Way::Tangled(pc as u32));
        let path = path_of(inv);
        self.coop[inv.sg as usize][stream].push(CoopRec { pc, path, ops, res, own: [None; 3] });
    }
    /// The first two of `instance` for the strict stream: the record of the first invocation, if
    /// there is one, and whether they agree.
    fn coop_instance(&mut self, k: usize, pc: usize, ops: [u64; 4]) -> Option<(u32, bool)> {
        match self.instance(k, STRICT, pc, ops) {
            Same::First => None,
            Same::Yes(r) => Some((r, true)),
            _ => Some((0, false)),
        }
    }
    fn coop_record(&mut self, k: usize, pc: usize, ops: [u64; 4], res: u32) {
        self.record(k, STRICT, pc, ops, res);
    }

    /// A number for a list of values: equal lists have the same.
    fn list(&mut self, vs: &[V]) -> R<u64> {
        fn go(v: &V, out: &mut Vec<(u64, u64, S)>) -> R<()> {
            let no = S::B(false);
            match v {
                V::S(s) => out.push((0, 0, *s)),
                V::Mat(m) => out.push((1, *m as u64, no)),
                V::P(q) => out.push((2 + q.bad as u64, (q.var as u64) << 32 | q.off, q.el.map_or(no, S::I))),
                V::Img(b) => out.push((4, *b as u64, no)),
                // the elements are a matter of each invocation
                V::Own(_) => out.push((6, 0, no)),
                V::C(xs) => {
                    out.push((5, xs.len() as u64, no));
                    for x in xs.iter() {
                        go(x, out)?;
                    }
                }
                V::None => return unk("a value that was not computed"),
            }
            Ok(())
        }
        let mut l = Vec::new();
        for v in vs {
            go(v, &mut l)?;
        }
        let n = self.lists.len() as u64;
        Ok(*self.lists.entry(l).or_insert(n))
    }

    /// Before an instruction that computes (`Strict`) or moves (`Move`) a matrix: does the subgroup
    /// execute it together, with the same operands? False: a fault was reported.
    fn together(&mut self, k: usize, pc: usize, tangle: Tangle) -> R<bool> {
        let w = &self.p.m.insts[pc].w;
        let ids = match self.p.m.insts[pc].op {
            op::STORE => &w[..2],
            op::RETURN_VALUE => &w[..1],
            op::FUNCTION_CALL => &w[3..],
            op::LOAD | op::COPY_OBJECT | op::COPY_LOGICAL | op::COMPOSITE_EXTRACT => &w[2..3],
            op::COMPOSITE_INSERT => &w[2..4],
            _ => &w[2..],
        };
        let vs: Vec<V> = ids.iter().map(|x| self.val(k, *x)).collect::<R<_>>()?;
        let ops = [self.list(&vs)?, 0, 0, 0];
        let stream = if tangle == Tangle::Strict { STRICT } else { LOOSE };
        match self.instance(k, stream, pc, ops) {
            Same::First => self.record(k, stream, pc, ops, 0),
            Same::Yes(_) => {}
            _ if stream == STRICT => {
                self.coop_mismatch(k, pc);
                return Ok(false);
            }
            _ => self.not_together(k, pc),
        }
        Ok(true)
    }

    fn not_together(&mut self, k: usize, pc: usize) {
        let t = format!(
            "invocation {}: {}, which handles a cooperative matrix, differs from the rest of subgroup {}",
            self.invs[k].lid, self.at(pc), self.invs[k].sg
        );
        self.maybe.get_or_insert(t);
    }

    /// The result `v` of an OpPhi (`by`: the predecessor) or OpSelect (the condition) of a matrix:
    /// one matrix for the subgroup, poison if an invocation differs.
    fn choice(&mut self, k: usize, pc: usize, by: u64, v: V) -> R<V> {
        let ops = [by, self.list(std::slice::from_ref(&v))?, 0, 0];
        Ok(match (self.instance(k, LOOSE, pc, ops), &v) {
            (Same::First, V::Mat(x)) => {
                let (rows, cols) = (self.ar.mats[*x as usize].rows, self.ar.mats[*x as usize].cols);
                let id = self.ar.mat(rows, cols, Mat::Copy(*x));
                self.record(k, LOOSE, pc, ops, id);
                V::Mat(id)
            }
            (Same::First, _) => {
                self.record(k, LOOSE, pc, ops, u32::MAX);
                v
            }
            (Same::Yes(r), V::Mat(_)) => V::Mat(r),
            (Same::Yes(_), _) => v,
            (Same::Operands(r), V::Mat(_)) if r != u32::MAX => {
                let what = if self.p.m.insts[pc].op == op::PHI { "predecessor" } else { "condition" };
                let why = format!(
                    "the cooperative matrix of {}: its {what} is not the same in all invocations of subgroup {} (invocation {} differs)",
                    self.at(pc), self.invs[k].sg, self.invs[k].lid
                );
                if self.ar.mats[r as usize].poison.is_none() {
                    let u = self.ar.undefined(&why);
                    self.ar.mats[r as usize].poison = Some(u);
                }
                V::Mat(r)
            }
            _ => {
                self.not_together(k, pc);
                v
            }
        })
    }
    fn coop_mismatch(&mut self, k: usize, pc: usize) {
        let (lid, sg) = (self.invs[k].lid, self.invs[k].sg);
        let t = format!("invocation {lid}: {} differs (instruction, loop iteration or operands) from the rest of subgroup {sg}", self.at(pc));
        self.violation(Kind::Barrier, t);
    }

    fn coop_ty(&self, t: Id) -> R<(u32, u32, u32, u32)> {
        match self.p.ty(t)? {
            T::Coop { comp, rows, cols, usage } => {
                let T::Float(w) = self.p.ty(*comp)? else { return unk("cooperative matrix type") };
                Ok((*rows, *cols, *usage, *w))
            }
            _ => unk("not a cooperative-matrix type"),
        }
    }

    /// VUID-RuntimeSpirv-OpCooperativeMatrixLoadKHR-08986: pointer and stride of a cooperative
    /// load or store are multiples of the smaller of 16 bytes and the size of a row (column-major:
    /// of a column). The tool knows offsets, not addresses: a variable is taken to start at a
    /// multiple of the base alignment of its type, as the Standard Storage Buffer Layout has it,
    /// and of nothing larger (`Atoms::shared_at_16`: a multiple of 16). Where that does not give the alignment the answer is not ACCEPT.
    fn coop_aligned(&mut self, pc: usize, q: &Ptr, layout: u32, stride: u32, t: (u32, u32, u32, u32)) -> R<()> {
        if q.relaxed && matches!(self.p.scalar(q.ty)?.0, T::Int) {
            return unk("a cooperative matrix in integers with RelaxedPrecision");
        }
        if self.unaligned.is_some() || q.bad {
            return Ok(());
        }
        let p = self.p;
        let need = (if layout == 0 { t.1 } else { t.0 } as u64 * t.3 as u64 / 8).min(16);
        let T::Ptr(_, whole) = *p.ty(p.m.inst(q.var).w[0])? else { unreachable!() };
        let buffer = q.sc == sc::STORAGE_BUFFER;
        if let (true, T::Struct(ms, _)) = (buffer, p.ty(whole)?) {
            // `coop_buffer` steps by the size of the pointee
            for m in ms {
                if let T::RtArr(e, s) = p.ty(*m)? {
                    if p.layout(*e)?.is_none_or(|l| l.0 != *s as u64) {
                        return unk("a cooperative-matrix access to a buffer array with gaps between its elements");
                    }
                }
            }
        }
        let at = if buffer { Some(q.off) } else { p.byte_of(whole, q.off - p.var_at[&q.var].0)? };
        let start = if self.io.at.shared_at_16 { 16 } else { 1 };
        let (base, step) = (p.layout(whole)?.map(|l| l.1.max(start)), p.layout(q.ty)?.map(|l| l.0 * stride as u64));
        let why = match (at, base, step) {
            (_, _, Some(step)) if step % need != 0 => format!("its stride of {stride} elements is {step} bytes"),
            (Some(at), _, _) if at % need != 0 => format!("its pointer is at byte {at} of {}", p.var_name(q.var)),
            (Some(_), Some(base), Some(_)) if base % need == 0 => return Ok(()),
            (Some(_), Some(base), Some(_)) => format!("{} is only known to start at a multiple of {base} bytes", p.var_name(q.var)),
            _ => format!("the layout of {} is not known", p.var_name(q.var)),
        };
        self.unaligned = Some(format!("{}: pointer and stride have to be multiples of {need} bytes, and {why}", self.at(pc)));
        Ok(())
    }

    /// The shared scalars (slot, f16 half) of the elements of a cooperative load or store,
    /// row-major: element (r, c) is element c of the row that starts `stride` pointees after
    /// the previous one (column-major: with r and c exchanged).
    fn coop_slots(&mut self, k: usize, pc: usize, q: &Ptr, layout: u32, stride: u32, t: (u32, u32, u32, u32)) -> R<Option<Vec<(u64, u8)>>> {
        let p = self.p;
        if q.sc != sc::WORKGROUP {
            return unk("a cooperative-matrix access outside shared memory");
        }
        if layout > 1 {
            return unk(format!("cooperative-matrix layout {layout}"));
        }
        if q.el.is_some() {
            return unk("a cooperative-matrix access through a matrix element");
        }
        // The elements of a row are taken as consecutive scalars, across vectors: that is their place
        // only in a plain array, not across struct members or the holes between vec3.
        let T::Ptr(_, mut leaf) = *p.ty(p.m.inst(q.var).w[0])? else { unreachable!() };
        let mut array = false;
        while let T::Arr(e, _) = p.ty(leaf)? {
            (leaf, array) = (*e, true);
        }
        if !array || leaf != q.ty || matches!(p.ty(leaf)?, T::Vec(_, 3)) {
            return unk("a cooperative-matrix access to something other than an element of an array of scalars, vec2 or vec4");
        }
        let (e, _) = p.scalar(q.ty)?;
        let sw = match e {
            T::Int | T::Float(32) => 32,
            T::Float(_) => 16,
            t => return unk(format!("a cooperative-matrix access to {t:?}")),
        };
        if t.3 > sw {
            return unk("a cooperative-matrix access with components wider than the shared type");
        }
        let per = (sw / t.3) as u64;
        let step = p.slots(q.ty)? * stride as u64;
        if q.bad {
            return Ok(None);
        }
        let row = if layout == 0 { t.1 } else { t.0 } as u64 * t.3 as u64 / 8;
        let need = row.min(16);
        let (at, by) = ((q.off - p.var_at[&q.var].0) * sw as u64 / 8, step * sw as u64 / 8);
        if (at % need != 0 || by % need != 0) && !self.viol.iter().any(|v| v.kind == Kind::Align) {
            let t = format!(
                "subgroup {}: {} at byte {at} of {} with a stride of {by} bytes; both must be multiples of {need}",
                self.invs[k].sg, self.at(pc), p.var_name(q.var)
            );
            self.violation(Kind::Align, t);
        }
        let mut out = Vec::with_capacity((t.0 * t.1) as usize);
        for r in 0..t.0 as u64 {
            for c in 0..t.1 as u64 {
                let (maj, min) = if layout == 0 { (r, c) } else { (c, r) };
                let s = q.off + maj * step + min / per;
                if s >= q.lim {
                    let t = format!(
                        "subgroup {}: {} accesses {} at scalar {}, past its end ({}) (matrix element ({r}, {c}))",
                        self.invs[k].sg, self.at(pc), p.var_name(q.var), s - p.var_at[&q.var].0, q.lim - p.var_at[&q.var].0
                    );
                    self.violation(Kind::Bounds, t);
                    return Ok(None);
                }
                out.push((s, (min % per) as u8));
            }
        }
        Ok(Some(out))
    }

    /// The bits of a 32-bit shared scalar.
    fn word(&mut self, x: S) -> R<S> {
        if let S::F(e) = x { self.ar.bits32(e) } else { Ok(x) }
    }

    /// The elements of a cooperative load from a storage buffer: element (r, c) starts
    /// `stride` pointees times the row (row-major) or the column (column-major) after the pointer.
    /// Only f16 matrices and buffers of the packed weight that this dispatch does not write.
    fn coop_buffer(&mut self, k: usize, pc: usize, q: &Ptr, layout: u32, stride: u32, t: (u32, u32, u32, u32)) -> R<Vec<E>> {
        let p = self.p;
        let b = p.m.binding(q.var).unwrap();
        let io = self.io;
        let (_, nm, buf) = io.bufs.iter().find(|x| x.0 == b).unwrap();
        let Buf::Packed(data) = buf else { return unk("a cooperative-matrix load from a buffer other than the packed weight") };
        if t.3 != 16 || layout > 1 {
            return unk("a cooperative-matrix load of a buffer with this layout or component type");
        }
        let mut oob = vec![E::U(self.ar.undefined("an out-of-bounds read")); (t.0 * t.1) as usize];
        if q.bad {
            return Ok(oob);
        }
        let (e, n) = p.scalar(q.ty)?;
        let size = n as u64 * match e { T::Int | T::Float(32) => 2, T::Float(_) => 1, t => return unk(format!("a cooperative-matrix access to {t:?}")) };
        if q.off % 2 != 0 {
            return unk("a misaligned buffer access");
        }
        let hole = self.ar.undefined("an element of the packed weight that the pack shader did not write");
        for r in 0..t.0 as u64 {
            for c in 0..t.1 as u64 {
                let (maj, min) = if layout == 0 { (r, c) } else { (c, r) };
                let i = q.off / 2 + maj * stride as u64 * size + min;
                let Some(x) = data.get(i as usize) else {
                    let t = format!(
                        "subgroup {}: {} reads {nm} at f16 element {i}, past its end ({}) (matrix element ({r}, {c}))",
                        self.invs[k].sg, self.at(pc), data.len()
                    );
                    self.violation(Kind::Bounds, t);
                    return Ok(oob);
                };
                oob[(r * t.1 as u64 + c) as usize] = x.map_or(E::U(hole), |x| io.stored(&mut self.ar, x));
            }
        }
        Ok(oob)
    }

    fn coop_agent(&mut self, k: usize) -> R<u32> {
        let sg = self.invs[k].sg;
        let n = &mut self.coop_n[sg as usize];
        *n += 1;
        if *n >= 1 << 22 || sg >= 1 << 9 {
            return unk("too many cooperative accesses");
        }
        Ok(1 << 31 | sg << 22 | *n)
    }

    fn touch_all(&mut self, slots: &[(u64, u8)], agent: u32, pc: usize, write: bool) -> R<()> {
        let mut last = u64::MAX;
        for (s, _) in slots {
            if *s != last {
                self.touch(*s, agent, pc, write)?;
                last = *s;
            }
        }
        Ok(())
    }

    /// Execute one invocation up to its next barrier or its end. False: undefined behaviour was
    /// found and reported, the work group cannot be continued.
    fn run(&mut self, k: usize) -> R<bool> {
        let p = self.p;
        let m = p.m;
        let mut a: Vec<V> = Vec::new();
        loop {
            let pc = self.invs[k].pc;
            let i = &m.insts[pc];
            let w = &i.w;
            self.invs[k].pc += 1;
            self.seen[pc] = true;
            self.steps += 1;
            if self.steps > FUEL {
                return unk("too many instructions (a loop that does not end?)");
            }
            let mut set: Option<(Id, V)> = None;
            if matches!(p.tangle[pc], Tangle::Strict | Tangle::Move) && !self.together(k, pc, p.tangle[pc])? {
                return Ok(false);
            }
            match i.op {
                // the controls are hints only: `operands::known`
                op::LINE | op::NO_LINE | op::NOP => {}
                op::SELECTION_MERGE => {
                    let inv = &mut self.invs[k];
                    inv.trail.selection(inv.cur, w[0]);
                }
                op::LOOP_MERGE => {
                    let inv = &mut self.invs[k];
                    inv.trail.enter_loop(inv.cur, w[0], w[1]);
                }
                op::BRANCH => self.jump(k, w[0])?,
                op::BRANCH_CONDITIONAL | op::SWITCH => {
                    let t = match self.val(k, w[0])? {
                        V::S(S::B(c)) if i.op == op::BRANCH_CONDITIONAL => if c { w[1] } else { w[2] },
                        V::S(S::I(c)) if i.op == op::SWITCH => {
                            let n = if let T::Small(n, _) = p.ty(p.type_of(w[0])?)? { *n } else { 32 };
                            w[2..].chunks(2).find(|x| cut(x[0], n) == c).map(|x| x[1]).unwrap_or(w[1])
                        }
                        V::S(S::U(u)) if !self.ar.is_poison(u) => return unk(format!("control flow that depends on an undefined value ({})", self.ar.why(u))),
                        V::S(S::U(u)) => {
                            let t = format!("invocation {}: {} on an undefined value ({})", self.invs[k].lid, self.at(pc), self.ar.why(u));
                            self.violation(Kind::Value, t);
                            return Ok(false);
                        }
                        _ => return unk("control flow that depends on tensor data, or on the sign of a zero"),
                    };
                    if p.tangled {
                        self.invs[k].trail.branch(t);
                    }
                    self.jump(k, t)?;
                }
                op::RETURN | op::RETURN_VALUE => {
                    let v = if i.op == op::RETURN_VALUE { Some(self.val(k, w[0])?) } else { None };
                    let inv = &mut self.invs[k];
                    match inv.frames.pop() {
                        None => {
                            inv.st = Status::Done;
                            return Ok(true);
                        }
                        Some(f) => {
                            inv.pc = f.pc;
                            inv.cur = f.cur;
                            inv.prev = f.prev;
                            inv.trail.ret(f.base, p.tangled);
                            if let Some(v) = v {
                                // the result of the call or the function itself
                                if p.relaxed[f.res as usize] || p.relaxed[m.insts[f.pc - 1].w[2] as usize] {
                                    thin(&mut self.ar, &v)?;
                                }
                                inv.regs[f.res as usize] = v;
                            }
                        }
                    }
                }
                op::FUNCTION_CALL => {
                    if self.invs[k].frames.len() > 64 {
                        return unk("deep recursion");
                    }
                    let args: Vec<V> = w[3..].iter().map(|x| self.val(k, *x)).collect::<R<_>>()?;
                    let mut at = p.func[&w[2]] + 1;
                    let inv = &mut self.invs[k];
                    for mut v in args {
                        let id = m.insts[at].w[1];
                        if p.relaxed[id as usize] {
                            if let V::P(q) = &mut v {
                                q.relaxed = true;
                            }
                            thin(&mut self.ar, &v)?;
                        }
                        inv.regs[id as usize] = v;
                        at += 1;
                    }
                    if m.insts[at].op != op::LABEL {
                        return unk("a function without a body");
                    }
                    inv.frames.push(Frame { pc: inv.pc, cur: inv.cur, prev: inv.prev, res: w[1], base: inv.trail.call() });
                    inv.cur = m.insts[at].w[0];
                    inv.prev = 0;
                    inv.pc = at + 1;
                }
                op::VARIABLE => {
                    let T::Ptr(_, t) = *p.ty(w[0])? else { unreachable!() };
                    let v = if w.len() > 3 { self.val(k, w[3])? } else { V::S(S::U(self.ar.poison("a variable that was not written"))) };
                    if p.relaxed[w[1] as usize] {
                        thin(&mut self.ar, &v)?;
                    }
                    self.scatter(k, p.var_at[&w[1]].0, t, &v)?;
                }
                op::UNDEF => set = Some((w[1], V::S(self.undef("OpUndef")))),
                op::ACCESS_CHAIN | op::IN_BOUNDS_ACCESS_CHAIN => {
                    let b = self.ptr(k, w[2])?;
                    let mut q = self.chain(k, &b, &w[3..], pc)?;
                    q.relaxed |= p.relaxed[w[1] as usize];
                    set = Some((w[1], V::P(q)));
                }
                op::LOAD => {
                    let q = self.ptr(k, w[2])?;
                    let v = self.load(k, &q, pc)?;
                    if p.relaxed_access(&q, w[2]) {
                        thin(&mut self.ar, &v)?;
                    }
                    set = Some((w[1], v));
                }
                op::STORE => {
                    let q = self.ptr(k, w[0])?;
                    let v = self.val(k, w[1])?;
                    if p.relaxed_access(&q, w[0]) {
                        thin(&mut self.ar, &v)?;
                    }
                    self.store(k, &q, &v, pc)?;
                }
                op::IMAGE | op::COPY_OBJECT | op::COPY_LOGICAL => set = Some((w[1], self.val(k, w[2])?)),
                op::IMAGE_FETCH => {
                    let V::Img(b) = self.val(k, w[2])? else { return unk("fetch from something that is not an image") };
                    if w.len() > 4 {
                        let zero = w[4] == 2 && w.len() == 6 && matches!(self.val(k, w[5])?, V::S(S::I(0)));
                        if !zero {
                            return unk("OpImageFetch with operands other than Lod 0");
                        }
                    }
                    let io = self.io;
                    let (_, nm, kind, ext) = io.images.iter().find(|x| x.0 == b).unwrap();
                    if *kind == Img::Out {
                        return unk("a read of the output image");
                    }
                    if *kind == Img::Absent {
                        return unk(format!("{} reads {nm}, which this question does not have: the host binds another tensor there", self.at(pc)));
                    }
                    if p.relaxed[w[1] as usize] {
                        narrow(&self.val(k, w[3])?)?;
                    }
                    let v = match self.coords(k, w[3], pc, nm, ext, "reads")? {
                        None => V::C(vec![V::S(self.undef("an out-of-bounds read")); 4].into()),
                        Some(c) => {
                            let at = io.at;
                            let none = if *kind == Img::Gathered { self.ar.undefined(&format!("a texel of {nm} that was not written")) } else { 0 };
                            V::C(
                                (0..4)
                                    .map(|l| {
                                        V::S(S::F(match kind {
                                            Img::Input => E::A(at.input(c[0], c[1], 4 * c[2] + l)),
                                            Img::Bias => E::A(at.bias(4 * c[0] + l)),
                                            Img::Zeros => ZERO,
                                            Img::Scale => E::A(at.scale(4 * c[0] + l)),
                                            Img::Gathered => {
                                                let i = c[0] as usize + ext[0] as usize * (c[1] as usize + ext[1] as usize * c.get(2).map_or(0, |z| *z as usize));
                                                io.gathered[4 * i + l as usize].map_or(E::U(none), |x| io.stored(&mut self.ar, x))
                                            }
                                            _ => E::A(at.residual(c[0], c[1], 4 * c[2] + l)),
                                        }))
                                    })
                                    .collect(),
                            )
                        }
                    };
                    set = Some((w[1], v));
                }
                op::IMAGE_QUERY_SIZE_LOD => {
                    let V::Img(b) = self.val(k, w[2])? else { return unk("the size of something that is not an image") };
                    let (_, nm, kind, ext) = self.io.images.iter().find(|x| x.0 == b).unwrap();
                    if *kind != Img::Input || !self.io.at.border || !matches!(self.val(k, w[3])?, V::S(S::I(0))) {
                        return unk(format!("the size of the image of {nm}, which may be larger than the tensor"));
                    }
                    set = Some((w[1], V::C(ext.iter().map(|x| V::S(S::I(*x))).collect())));
                    self.ar.sampled = true;
                }
                op::IMAGE_SAMPLE_EXPLICIT_LOD => {
                    let V::Img(b) = self.val(k, w[2])? else { return unk("a sample of something that is not an image") };
                    let (_, _, kind, ext) = self.io.images.iter().find(|x| x.0 == b).unwrap();
                    if *kind != Img::Input || !self.io.at.border {
                        return unk(format!("{}: only the input is known to have a sampler that gives zeros outside", self.at(pc)));
                    }
                    // Lod 0, and ConstOffset
                    const LOD: u32 = 2;
                    const OFFSET: u32 = 8;
                    let zero = |v: V| matches!(v, V::S(S::F(e)) if Arena::konst(e) == Some(0.0));
                    let fits = w.len() == 6 && w[4] == LOD || w.len() == 7 && w[4] == LOD | OFFSET;
                    if !fits || !zero(self.val(k, w[5])?) {
                        return unk("OpImageSampleExplicitLod with operands other than Lod 0 and ConstOffset");
                    }
                    let by = if w.len() == 7 { comps(&self.val(k, w[6])?)? } else { vec![S::I(0); ext.len()] };
                    // (RelaxedPrecision on a read of an image is about the texel; only on arithmetic may it shorten the
                    // operands, SPIR-V 2.15. A coordinate that is itself RelaxedPrecision was refused where it was made.)
                    let c = comps(&self.val(k, w[3])?)?;
                    if c.len() != ext.len() || by.len() != ext.len() {
                        return unk("image coordinate of another dimension");
                    }
                    let mut texel = vec![];
                    for ((c, by), n) in c.into_iter().zip(by).zip(ext) {
                        let S::I(by) = by else { return unk("an offset of a sampler that is not a constant") };
                        // (minTexelOffset and maxTexelOffset that every device has)
                        if !(-8..=7).contains(&(by as i32)) {
                            return unk("an offset of a sampler outside -8 to 7");
                        }
                        let e = fl(c)?;
                        if let E::U(_) = e {
                            return unk("an undefined coordinate of a sampler");
                        }
                        let t = self.ar.texel(e, *n).map_err(|e| match e {
                            Bad::Unknown(s) => Bad::Unknown(format!("{s} ({})", self.at(pc))),
                            e => e,
                        })?;
                        texel.push(t + by as i32);
                    }
                    self.ar.sampled = true;
                    let outside = texel.iter().zip(ext).any(|(x, n)| !(0..*n as i32).contains(x));
                    let c: Vec<u32> = texel.iter().map(|x| *x as u32).collect();
                    let at = self.io.at;
                    let v = (0..4).map(|l| V::S(S::F(if outside { ZERO } else { E::A(at.input(c[0], c[1], 4 * c[2] + l)) }))).collect();
                    set = Some((w[1], V::C(v)));
                }
                op::IMAGE_WRITE => {
                    let V::Img(b) = self.val(k, w[0])? else { return unk("write to something that is not an image") };
                    // Nontemporal is a hint
                    if w.len() > 3 && w[3..] != [0x4000] {
                        return unk("OpImageWrite with image operands");
                    }
                    let io = self.io;
                    let (_, nm, kind, ext) = io.images.iter().find(|x| x.0 == b).unwrap();
                    if *kind != Img::Out {
                        return unk("a write to an image that is not the output");
                    }
                    if !p.no_write.is_empty() && p.no_write.iter().any(|v| p.m.binding(*v) == Some(b)) {
                        return unk(format!("{} writes {nm}, which is declared NonWritable", self.at(pc)));
                    }
                    let v = self.val(k, w[2])?;
                    let c = self.coords(k, w[1], pc, nm, ext, "writes")?;
                    let mut ls = Vec::new();
                    self.flat(p.type_of(w[2])?, &v, &mut ls)?;
                    if ls.len() != 4 {
                        return unk("a texel that is not a vec4");
                    }
                    if let Some(c) = c {
                        let lanes = [fl(ls[0])?, fl(ls[1])?, fl(ls[2])?, fl(ls[3])?];
                        self.out.push(OutWrite { at: [c[0], c[1], c.get(2).copied().unwrap_or(0)], lanes, lid: self.invs[k].lid, pc });
                    }
                }
                op::CONTROL_BARRIER => {
                    self.invs[k].st = Status::Barrier(pc);
                    return Ok(true);
                }
                op::MEMORY_BARRIER => self.membar_iv = Some(self.iv),
                o if groups::is(o) => {
                    self.invs[k].st = Status::Group(pc);
                    return Ok(true);
                }
                op::ARRAY_LENGTH => {
                    let q = self.ptr(k, w[2])?;
                    let Some(spare) = self.d.spare else { return unk("the length of a buffer") };
                    let T::Struct(ms, off) = p.ty(q.ty)? else { return unk("the length of something that is not in a block") };
                    let (Some(t), Some(Some(at)), sc::STORAGE_BUFFER) = (ms.get(w[3] as usize), off.get(w[3] as usize), q.sc) else {
                        return unk("the length of an array that is not in a storage buffer");
                    };
                    let T::RtArr(_, stride @ 1..) = p.ty(*t)? else { return unk("the length of an array without a stride") };
                    let b = p.m.binding(q.var).unwrap();
                    let len = self.io.bufs.iter().find(|x| x.0 == b).unwrap().2.len();
                    set = Some((w[1], V::S(S::I(((2 * len + spare).saturating_sub(q.off + *at as u64) / *stride as u64) as u32))));
                }
                op::COOPERATIVE_MATRIX_LOAD_KHR => {
                    if w.len() < 5 {
                        return unk("coopMatLoad without a stride");
                    }
                    let q = self.ptr(k, w[2])?;
                    let (layout, stride) = (self.int(k, w[3])?, self.int(k, w[4])?);
                    let ty = self.coop_ty(w[0])?;
                    let ops = [q.off, (q.var as u64) << 1 | q.bad as u64, layout as u64, stride as u64];
                    let id = match self.coop_instance(k, pc, ops) {
                        Some((r, true)) => r,
                        Some((_, false)) => {
                            self.coop_mismatch(k, pc);
                            return Ok(false);
                        }
                        None => {
                            self.coop_aligned(pc, &q, layout, stride, ty)?;
                            let el = if q.sc == sc::STORAGE_BUFFER {
                                self.coop_buffer(k, pc, &q, layout, stride, ty)?
                            } else {
                                match self.coop_slots(k, pc, &q, layout, stride, ty)? {
                                    None => {
                                        let u = self.ar.undefined("an out-of-bounds read");
                                        vec![E::U(u); (ty.0 * ty.1) as usize]
                                    }
                                    Some(slots) => {
                                        let sw = if matches!(p.scalar(q.ty)?.0, T::Float(16)) { 16 } else { 32 };
                                        let g = self.coop_agent(k)?;
                                        self.touch_all(&slots, g, pc, false)?;
                                        let mut el = Vec::with_capacity(slots.len());
                                        for (s, h) in slots {
                                            // bits are reinterpreted, not converted: only a float of the
                                            // matrix's own width is the element itself
                                            let x = self.shared[s as usize];
                                            if p.relaxed_access(&q, w[2]) {
                                                thin(&mut self.ar, &V::S(x))?;
                                            }
                                            el.push(if ty.3 == sw {
                                                if let S::F(e) = x { e } else { self.ar.of_bits32(x)? }
                                            } else {
                                                let word = self.word(x)?;
                                                self.ar.half(word, h)?
                                            });
                                        }
                                        el
                                    }
                                }
                            };
                            let id = self.ar.mat(ty.0, ty.1, Mat::El(el));
                            self.coop_record(k, pc, ops, id);
                            id
                        }
                    };
                    set = Some((w[1], V::Mat(id)));
                }
                op::COOPERATIVE_MATRIX_STORE_KHR => {
                    if w.len() < 4 {
                        return unk("coopMatStore without a stride");
                    }
                    let q = self.ptr(k, w[0])?;
                    let obj = self.val(k, w[1])?;
                    let (layout, stride) = (self.int(k, w[2])?, self.int(k, w[3])?);
                    let ty = self.coop_ty(p.type_of(w[1])?)?;
                    let mat = match obj {
                        V::Mat(x) => x as u64,
                        V::S(S::U(u)) => 1 << 32 | u as u64,
                        _ => return unk("coopMatStore of something that is not a matrix"),
                    };
                    let ops = [q.off << 1 | q.bad as u64, (q.var as u64) << 1 | layout as u64, mat, stride as u64];
                    match self.coop_instance(k, pc, ops) {
                        Some((_, true)) => {}
                        Some((_, false)) => {
                            self.coop_mismatch(k, pc);
                            return Ok(false);
                        }
                        None => {
                            self.coop_aligned(pc, &q, layout, stride, ty)?;
                            if let Some(slots) = self.coop_slots(k, pc, &q, layout, stride, ty)? {
                                let g = self.coop_agent(k)?;
                                self.touch_all(&slots, g, pc, true)?;
                                let float = matches!(p.scalar(q.ty)?.0, T::Float(_));
                                let sw = if matches!(p.scalar(q.ty)?.0, T::Float(16)) { 16 } else { 32 };
                                // rows that overlap: which element ends up there is not defined
                                let mut times: HashMap<(u64, u8), u32> = HashMap::new();
                                let (major, minor) = if layout == 0 { (ty.0, ty.1) } else { (ty.1, ty.0) };
                                let per = sw / ty.3;
                                if major > 1 && p.slots(q.ty)? * (stride as u64) < minor.div_ceil(per) as u64 {
                                    for x in &slots {
                                        *times.entry(*x).or_default() += 1;
                                    }
                                }
                                for (n, (s, h)) in slots.into_iter().enumerate() {
                                    let e = if times.get(&(s, h)).is_some_and(|n| *n > 1) {
                                        E::U(self.ar.undefined("shared memory where rows of one coopMatStore overlap"))
                                    } else if mat >> 32 == 1 {
                                        E::U(mat as u32)
                                    } else {
                                        E::M(mat as u32, (n as u32 / ty.1) as u16, (n as u32 % ty.1) as u16)
                                    };
                                    self.shared[s as usize] = if ty.3 == sw {
                                        if float { S::F(e) } else { self.ar.bits32(e)? }
                                    } else {
                                        // one half of a word: the other one stays
                                        let old = self.word(self.shared[s as usize])?;
                                        let other = self.ar.half(old, 1 - h)?;
                                        let e = match e {
                                            // a constant word if the matrix is constant
                                            E::M(m, ..) if float => if let Mat::Fill(c) = self.ar.mats[m as usize].m { c } else { e },
                                            e => e,
                                        };
                                        let word = if h == 0 { self.ar.pair(e, other)? } else { self.ar.pair(other, e)? };
                                        if float { S::F(self.ar.of_bits32(word)?) } else { word }
                                    };
                                    if p.relaxed_access(&q, w[0]) {
                                        thin(&mut self.ar, &V::S(self.shared[s as usize]))?;
                                    }
                                }
                            }
                            self.coop_record(k, pc, ops, 0);
                        }
                    }
                }
                op::COOPERATIVE_MATRIX_MUL_ADD_KHR => {
                    if w.len() > 5 && w[5] != 0 {
                        return unk("coopMatMulAdd with operands");
                    }
                    let (ta, tb, tc) = (self.coop_ty(p.type_of(w[2])?)?, self.coop_ty(p.type_of(w[3])?)?, self.coop_ty(p.type_of(w[4])?)?);
                    let tr = self.coop_ty(w[0])?;
                    if (ta.2, tb.2, tc.2) != (0, 1, 2) || ta.1 != tb.0 || (ta.0, tb.1) != (tc.0, tc.1) || (tr.0, tr.1) != (tc.0, tc.1) {
                        return unk("coopMatMulAdd with other than A (MxK), B (KxN), accumulator (MxN)");
                    }
                    let mut ids = [0u32; 3];
                    let mut own: [Option<Rc<[E]>>; 3] = [None, None, None];
                    for (n, x) in w[2..5].iter().enumerate() {
                        let t = [ta, tb, tc][n];
                        ids[n] = match self.val(k, *x)? {
                            V::Mat(x) => x,
                            V::S(S::U(u)) => self.ar.mat(t.0, t.1, Mat::Fill(E::U(u))),
                            V::Own(e) => {
                                own[n] = Some(e);
                                0
                            }
                            _ => return unk("coopMatMulAdd on something that is not a matrix"),
                        };
                    }
                    let held = (0..3).map(|n| (own[n].is_some() as u64) << n).sum();
                    let ops = [ids[0] as u64, ids[1] as u64, ids[2] as u64, held];
                    let id = match self.coop_instance(k, pc, ops) {
                        Some((r, true)) => r,
                        Some((_, false)) => {
                            let inv = &self.invs[k];
                            if self.coop[inv.sg as usize][STRICT][inv.coop[STRICT] - 1].ops[3] != held {
                                return unk("a matrix operand that only some invocations wrote element by element");
                            }
                            self.coop_mismatch(k, pc);
                            return Ok(false);
                        }
                        None => {
                            let mut made = [None; 3];
                            for n in 0..3 {
                                if own[n].is_some() {
                                    let t = [ta, tb, tc][n];
                                    let u = self.ar.poison("a matrix element no invocation holds");
                                    ids[n] = self.ar.unfilled(t.0, t.1, u);
                                    made[n] = Some(ids[n]);
                                }
                            }
                            let id = self.ar.mat(tc.0, tc.1, Mat::MulAdd { a: ids[0], b: ids[1], c: ids[2], k: ta.1 });
                            self.coop_record(k, pc, ops, id);
                            self.coop[self.invs[k].sg as usize][STRICT].last_mut().unwrap().own = made;
                            id
                        }
                    };
                    for n in 0..3 {
                        if let Some(e) = &own[n] {
                            self.fill_own(k, p.type_of(w[2 + n])?, n, e)?;
                        }
                    }
                    if p.half(w[0])? || p.relaxed[w[1] as usize] {
                        self.ar.narrow_mat(id);
                    }
                    set = Some((w[1], V::Mat(id)));
                }
                op::COOPERATIVE_MATRIX_LENGTH_KHR => set = Some((w[1], V::S(S::I(self.share(k, w[2])?)))),
                op::COMPOSITE_CONSTRUCT => {
                    let v = match *p.ty(w[0])? {
                        T::Coop { rows, cols, .. } => {
                            let V::S(s) = self.val(k, w[2])? else { return unk("cooperative matrix from a composite") };
                            V::Mat(self.ar.mat(rows, cols, Mat::Fill(fl(s)?)))
                        }
                        T::Vec(_, n) => {
                            let mut c = Vec::with_capacity(n as usize);
                            for x in &w[2..] {
                                match self.val(k, *x)? {
                                    V::C(xs) => c.extend(xs.iter().cloned()),
                                    V::S(S::U(u)) => {
                                        let n = p.slots(p.type_of(*x)?)?;
                                        c.extend((0..n).map(|_| V::S(S::U(u))));
                                    }
                                    v => c.push(v),
                                }
                            }
                            if c.len() != n as usize {
                                return unk("vector construction");
                            }
                            V::C(c.into())
                        }
                        _ => {
                            p.fits(w[0], w.len() - 2)?;
                            V::C(w[2..].iter().map(|x| self.val(k, *x)).collect::<R<Vec<V>>>()?.into())
                        }
                    };
                    set = Some((w[1], v));
                }
                op::COMPOSITE_EXTRACT => {
                    let v = self.val(k, w[2])?;
                    set = Some((w[1], extract(&v, &w[3..])?));
                }
                op::COMPOSITE_INSERT => {
                    let v = self.val(k, w[3])?;
                    let mut v = self.spread(w[0], v)?;
                    let x = self.val(k, w[2])?;
                    insert(&mut v, &w[4..], x)?;
                    set = Some((w[1], v));
                }
                op::VECTOR_SHUFFLE => {
                    let (x, y) = (self.val(k, w[2])?, self.val(k, w[3])?);
                    let (x, y) = (self.spread(p.type_of(w[2])?, x)?, self.spread(p.type_of(w[3])?, y)?);
                    let v = shuffle(&x, &y, &w[4..])?;
                    let u = self.undef("OpUndef");
                    set = Some((w[1], lift1(&v, &mut |s| Ok(if s == S::U(u32::MAX) { u } else { s }))?));
                }
                op::EXT_INST | op::SELECT | _ => {
                    let ext = i.op == op::EXT_INST;
                    if !ext && !crate::spirv::result_layout(i.op).0 {
                        return unk(format!("instruction {}", name(i.op)));
                    }
                    if ext && w[2] != p.glsl {
                        return unk("an extended instruction of another set");
                    }
                    let ids = &w[if ext { 4 } else { 2 }..];
                    a.clear();
                    for x in ids {
                        let v = self.val(k, *x)?;
                        // undefined vectors take the shape of their type
                        let v = if matches!(v, V::S(S::U(_))) { self.spread(p.type_of(*x)?, v)? } else { v };
                        a.push(v);
                    }
                    if p.relaxed[w[1] as usize] {
                        // (a cast between signed and unsigned: the same number)
                        let sign = i.op == op::BITCAST && matches!((p.scalar(w[0])?.0, p.scalar(p.type_of(w[2])?)?.0), (T::Int, T::Int));
                        relaxed_operands(if ext { Some(w[3]) } else { None }, if sign { op::COPY_OBJECT } else { i.op }, &a)?;
                    }
                    let by = if p.tangle[pc] == Tangle::Choice { Some(self.list(&a[..1])?) } else { None };
                    let v = match if ext { None } else { p.faulty(i.op, w[0], ids, &a)? } {
                        Some(why) => Err(Bad::Behaviour(why.into())),
                        None => p.calc(&mut self.ar, if ext { Some(w[3]) } else { None }, i.op, w[0], ids, &a),
                    };
                    let v = match v {
                        Err(Bad::Behaviour(t)) => {
                            let u = self.ar.poison(&t);
                            if self.behaviour.is_none() {
                                let t = format!("work group {:?}: invocation {}: {}: {t}, which is undefined behaviour", self.wg, self.invs[k].lid, self.at(pc));
                                self.behaviour = Some(Violation { kind: Kind::Value, text: t });
                            }
                            self.spread(w[0], V::S(S::U(u)))
                        }
                        v => v,
                    };
                    let mut v = v.map_err(|e| match e {
                        Bad::Unknown(s) => Bad::Unknown(format!("{s} ({})", self.at(pc))),
                        e => e,
                    })?;
                    p.in_half(&mut self.ar, ext.then(|| w[3]), i.op, w[0], p.relaxed[w[1] as usize], &a, &v)?;
                    if let Some(by) = by {
                        v = self.choice(k, pc, by, v)?;
                    }
                    set = Some((w[1], v));
                }
            }
            if let Some((id, v)) = set {
                if p.relaxed[id as usize] {
                    thin(&mut self.ar, &v)?;
                }
                self.invs[k].regs[id as usize] = v;
            }
        }
    }

    /// An undefined value of a composite type as a composite of undefined scalars.
    fn spread(&self, t: Id, v: V) -> R<V> {
        match v {
            V::S(S::U(u)) if matches!(self.p.ty(t)?, T::Vec(..) | T::Arr(..) | T::Struct(..)) => {
                self.gather(t, &mut |_| Ok(V::S(S::U(u))))
            }
            v => Ok(v),
        }
    }

    fn int(&mut self, k: usize, id: Id) -> R<u32> {
        match self.val(k, id)? {
            V::S(S::I(x)) if !matches!(self.p.ty(self.p.type_of(id)?)?, T::Small(..)) => Ok(x),
            _ => unk("a layout or stride that is not a known integer"),
        }
    }

    /// Image coordinates, or None (reported) outside the extent.
    fn coords(&mut self, k: usize, id: Id, pc: usize, nm: &str, ext: &[u32], verb: &str) -> R<Option<Vec<u32>>> {
        let v = self.val(k, id)?;
        let v = self.spread(self.p.type_of(id)?, v)?;
        if let T::Small(..) = self.p.scalar(self.p.type_of(id)?)?.0 {
            return unk("image coordinates of 8 or 16 bits");
        }
        let c = comps(&v)?;
        if c.len() != ext.len() {
            return unk("image coordinate of another dimension");
        }
        let mut out = Vec::new();
        for s in &c {
            match s {
                S::I(x) => out.push(*x),
                S::U(u) => {
                    let t = format!("invocation {}: {} {verb} {nm} at an undefined coordinate ({})", self.invs[k].lid, self.at(pc), self.ar.why(*u));
                    self.violation(Kind::Bounds, t);
                    return Ok(None);
                }
                _ => return unk("an image coordinate that depends on data"),
            }
        }
        if out.iter().zip(ext).any(|(x, e)| x >= e) {
            let at: Vec<i32> = out.iter().map(|x| *x as i32).collect();
            let t = format!("invocation {}: {} {verb} {nm} at {at:?}, outside its size {ext:?}", self.invs[k].lid, self.at(pc));
            self.violation(Kind::Bounds, t);
            return Ok(None);
        }
        Ok(Some(out))
    }
}

#[derive(Clone, Copy, PartialEq)]
enum Class {
    /// orders shared memory between all invocations of the work group
    Full,
    /// Workgroup execution scope, but no (sufficient) memory semantics
    NoOrder,
    /// execution scope other than Workgroup
    NotWorkgroup,
}

/// A control barrier that orders the shared accesses of a subgroup with each other.
fn orders_subgroup(ex: u32, mem: u32, sem: u32) -> bool {
    ex == 3 && matches!(mem, 1 | 2 | 3 | 5) && sem & 0x8 != 0 && sem & 0x100 != 0
}

/// See `Trail::path`.
fn path_of(i: &Inv) -> Vec<u32> {
    let frames: Vec<(usize, usize)> = i.frames.iter().map(|f| (f.pc, f.base)).collect();
    i.trail.path(&frames)
}
