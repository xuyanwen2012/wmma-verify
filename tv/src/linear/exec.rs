//! Strict SPIR-V execution for `tv linear`: one work group at a time, all invocations in lockstep
//! from barrier to barrier, on the values of `val.rs`.
//!
//! Forked from `spec/exec.rs` (item 10) and kept in step with its corrections (topic/item10 at
//! eebb3ce). What is new here:
//! - integers that depend on data, int8 / int32 cooperative matrices, `OpSDotAccSat`, element-wise
//!   matrix arithmetic, integer images, cooperative stores to an output buffer;
//! - shared memory in a module with the GLSL450 memory model (the quantize shader). Such a module
//!   has no NonPrivatePointer or MakePointerAvailable operands; GLSL's `shared` variables are
//!   implicitly coherent (GLSL 4.60, 4.3.8), and the accesses count as synchronized at Workgroup
//!   scope. The barriers are judged as in the Vulkan memory model.
//! - an invocation that returned while others of its work group wait at a control barrier is a
//!   violation, but the execution goes on, without that invocation, so that the rest of the
//!   shader is checked as well (`Machine::returned`).
//!
//! - operations over the subgroup (`groups.rs`): `Machine::meet`. They bring the invocations of a subgroup together
//!   and order no shared memory. All of the subgroup has to take part, else the answer is UNKNOWN;
//! - the length of a buffer (OpArrayLength), which `check` runs with two sizes (`Dispatch::spare`).
//!
//! What the host does not fix, a shader must not see: a dispatch without a subgroup size
//! (`Dispatch::sg_size` None) makes every use of subgroups UNKNOWN, and which invocations form a
//! subgroup is one of several numberings (`Numbering`), all of which `check` runs.
//!
//! What is not on a list here is an error (`Bad::Unknown`): capabilities, decorations, execution
//! modes, built-ins, storage classes, opcodes, operands. Rules for memory (item 8):
//! - An *agent* is an invocation (OpLoad / OpStore) or one dynamic instance of a cooperative
//!   matrix load / store: any invocation of the subgroup may perform it, so it is not ordered
//!   with the scalar accesses or the other cooperative accesses of its own subgroup.
//! - Two accesses of one shared scalar by different agents, one of them a write, are a race
//!   unless an OpControlBarrier lies between them with execution scope Workgroup, memory scope
//!   Workgroup or wider, acquire and release semantics and the WorkgroupMemory bit, and both
//!   accesses are non-private and made available / visible at Workgroup scope or wider.
//! - All invocations reach the same dynamic instance of each control barrier (same instruction,
//!   same iteration of the enclosing loops), and all invocations of a subgroup the same dynamic
//!   instances of cooperative-matrix instructions with the same operands: load, store, multiply-add,
//!   and arithmetic and construction of matrices (SPV_KHR_cooperative_matrix, tangled instructions).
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
//! Without a race the result of an interval does not depend on the order in which its
//! invocations run, so running them one after the other gives the result of every schedule.

use std::collections::{BTreeSet, HashMap};
use std::rc::Rc;

use super::val::{mk_lin, unk, var, Ar, Mat, Word, FW, Q, S, SC, SX, X, ZP};
use super::def;
use super::floats::{self, Made};
use crate::spec::sym::{cst, Bad, Op, E, R, ZERO};
use crate::groups;
use crate::spec::{operands, Kind, Violation};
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

fn name(o: u16) -> &'static str {
    op_name(o).unwrap_or("?")
}

#[derive(Clone, Debug)]
pub enum T {
    Void,
    Bool,
    Int,
    /// signed 8-bit integers: elements of matrices, and values that are unpacked from a word or packed into one.
    /// The scalar is the number as a 32-bit word
    Byte,
    /// the same without sign
    UByte,
    /// 16-bit integers with and without sign, likewise the number as a 32-bit word. Of the bits of an fp16 value only the low
    /// half counts, also with sign (`Ar::narrow`)
    Short,
    UShort,
    Float(u32),
    Vec(Id, u32),
    Arr(Id, u32),
    /// runtime array with its stride in bytes
    RtArr(Id, u32),
    /// members and their byte offsets (if decorated)
    Struct(Vec<Id>, Vec<Option<u32>>),
    Ptr(u32, Id),
    /// `int`: the sampled type is a signed 32-bit integer; `plain`: it is that or a 32-bit float, and
    /// the image is neither arrayed nor multisampled nor a depth image
    Image { int: bool, dim: u32, sampled: u32, fmt: u32, plain: bool },
    Sampled(Id),
    Coop { comp: Id, rows: u32, cols: u32, usage: u32 },
    Func,
}

impl T {
    /// Bits and sign of an integer type of less than 32 bits.
    fn small(&self) -> Option<(u32, bool)> {
        match self {
            T::Byte => Some((8, true)),
            T::UByte => Some((8, false)),
            T::Short => Some((16, true)),
            T::UShort => Some((16, false)),
            _ => None,
        }
    }
    /// Bytes of a scalar.
    fn bytes(&self) -> u64 {
        match self {
            T::Float(w) => *w as u64 / 8,
            t => t.small().map_or(4, |x| x.0 as u64 / 8),
        }
    }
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
}

// ---------------------------------------------------------------- resources

/// What an image binding holds.
pub enum Img<'a> {
    /// the output, rgba16f
    Out,
    /// an output of integer words, rgba32i
    OutWords,
    /// x, width-packed
    Input,
    /// scale / zero point of the rows of x, four per texel; the zero point as int or float texels.
    /// Texel components past the last row are padding with unspecified contents.
    Sx,
    Zp { int: bool },
    /// integer texels written by an earlier shader (None: never written)
    Words(&'a [Option<Word>]),
    /// the same for float texels
    Halves(&'a [Option<E>]),
    /// an output of floats for a later shader, rgba16f
    OutHalves,
    /// a tensor of one element that the host binds where the layer has none
    Unused,
}
impl Img<'_> {
    fn written(&self) -> bool {
        matches!(self, Img::Out | Img::OutWords | Img::OutHalves)
    }
}

pub enum Buf<'a> {
    /// The serialized 4-bit weight.
    Weight,
    /// Words written by an earlier shader.
    Words(&'a [Option<Word>]),
    /// Sums of the weight per group and output channel: [groups, N] int32.
    WeightSums,
    /// f16 elements: x [M, K], weight scales [groups, N], bias.
    Input,
    Scales,
    Bias,
    /// The float weight [N, K], f16 elements.
    Source,
    /// f16 elements written by an earlier shader (None: never written)
    Halves(&'a [Option<E>]),
    /// the output, f16 elements
    Out,
    OutWords,
    /// f16 elements for a later shader
    OutHalves,
}
impl Buf<'_> {
    fn written(&self) -> bool {
        matches!(self, Buf::Out | Buf::OutWords | Buf::OutHalves)
    }
    /// The bytes of an element, of which `Iface::bufs` has the number.
    fn element(&self) -> u64 {
        match self {
            Buf::Weight | Buf::Words(_) | Buf::WeightSums | Buf::OutWords => 4,
            Buf::Input | Buf::Scales | Buf::Bias | Buf::Source | Buf::Halves(_) | Buf::Out | Buf::OutHalves => 2,
        }
    }
}
/// Scalars of a row of a width-packed buffer: whole vec4.
pub fn row(n: u32) -> u64 {
    n.next_multiple_of(4) as u64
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

pub use crate::spec::exec::size_from_constants;

/// Everything a module can see of its dispatch, by binding.
pub struct Iface<'a> {
    pub s: def::Shape,
    pub images: Vec<(u32, &'static str, Img<'a>, Vec<u32>)>,
    pub ubos: Vec<(u32, &'static str, Vec<S>)>,
    /// with the size in elements (f16 or 32-bit words)
    pub bufs: Vec<(u32, &'static str, Buf<'a>, u64)>,
    pub push: Vec<S>,
    /// Sums and products in fp16 where the definition has fp32 are taken as right (`Machine::halved` says if
    /// there were any); else they leave a doubt.
    pub fp16_sums: bool,
    /// Tensor data has no value (`BLIND`): only what does not depend on it is followed.
    pub blind: bool,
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
    coop_const: HashMap<Id, (u32, u32, bool)>,
    consts: Vec<V>,
    /// the value of every OpSpecConstant
    spec_word: HashMap<Id, u32>,
    func: HashMap<Id, usize>,
    glsl: Id,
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
    /// per instruction: what it does with cooperative matrices
    tangle: Vec<Tangle>,
    /// there is an instruction that invocations have to execute together (a control barrier or one on
    /// matrices), so the ways of the invocations are compared
    tangled: bool,
    /// there are operations over the subgroup
    groups: bool,
    /// how a value came about is followed in each invocation (`Machine::made`)
    follow: bool,
    /// single elements of cooperative matrices are read or written
    pub elements: bool,
    /// integer types with a sign
    sint: Vec<bool>,
    /// ids decorated RelaxedPrecision
    relaxed: Vec<bool>,
    /// ids decorated NoContraction
    fixed: Vec<bool>,
    /// how the value of an id came about, if it is a float
    made: Vec<Made>,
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

const CAPS: [(u32, &str); 24] = [
    (1, "Shader"),
    (9, "Float16"),
    (22, "Int16"),
    (4448, "StorageBuffer8BitAccess"),
    (4449, "UniformAndStorageBuffer8BitAccess"),
    (61, "GroupNonUniform"),
    (62, "GroupNonUniformVote"),
    (63, "GroupNonUniformArithmetic"),
    (64, "GroupNonUniformBallot"),
    (65, "GroupNonUniformShuffle"),
    (66, "GroupNonUniformShuffleRelative"),
    (67, "GroupNonUniformClustered"),
    (68, "GroupNonUniformQuad"),
    (6026, "GroupNonUniformRotateKHR"),
    (4433, "StorageBuffer16BitAccess"),
    (4434, "UniformAndStorageBuffer16BitAccess"),
    (5345, "VulkanMemoryModel"),
    (5346, "VulkanMemoryModelDeviceScope"),
    (6022, "CooperativeMatrixKHR"),
    (39, "Int8"),
    (6016, "DotProductInputAll"),
    (6017, "DotProductInput4x8Bit"),
    (6018, "DotProductInput4x8BitPacked"),
    (6019, "DotProduct"),
];
/// RelaxedPrecision (`narrow`), SpecId, Block, ArrayStride, BuiltIn, Restrict, Coherent, NonWritable,
/// NonReadable, Binding, DescriptorSet, Offset, NoContraction.
const DECOR: [u32; 13] = [0, 1, 2, 6, 11, 19, 23, 24, 25, 33, 34, 35, 42];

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
            local: [0; 3],
            var_at: HashMap::new(),
            priv_vars: vec![],
            priv_slots: 0,
            shared_slots: 0,
            shared_vars: vec![],
            weak: vec![false; m.insts.len()],
            has_weak: false,
            tangle: vec![Tangle::No; m.insts.len()],
            tangled: m.insts.iter().any(|i| groups::is(i.op) || matches!(i.op, op::CONTROL_BARRIER | op::TYPE_COOPERATIVE_MATRIX_KHR)),
            groups: m.insts.iter().any(|i| groups::is(i.op)),
            follow: m.insts.iter().any(|i| groups::is(i.op) || i.op == op::EXT_INST && i.w[3] == 50),
            elements: false,
            sint: vec![false; m.bound as usize],
            relaxed: vec![false; m.bound as usize],
            fixed: vec![false; m.bound as usize],
            made: vec![Made::Bits; m.bound as usize],
            no_write: vec![],
            no_read: vec![],
        };
        let mut ar = Ar::default();
        let mut offsets: HashMap<(Id, u32), u32> = HashMap::new();
        let (mut entries, mut local, mut local_id, mut wgs) = (0, None, None, None);
        let (mut nw, mut nr): (Vec<Id>, Vec<Id>) = (vec![], vec![]);
        for i in &m.insts {
            operands::known_to_linear(m, i).map_err(Bad::Unknown)?;
            let w = &i.w;
            match i.op {
                op::CAPABILITY if !CAPS.iter().any(|c| c.0 == w[0]) => return unk(format!("capability {}", w[0])),
                op::MEMORY_MODEL if w[0] != 0 => return unk("addressing model other than Logical"),
                op::ENTRY_POINT => {
                    entries += 1;
                    if decode_string(&w[2..]).0 != "main" {
                        return unk("an entry point other than main, the one the host asks for");
                    }
                    if w[0] != 5 || entries > 1 {
                        return unk("not a module with one compute entry point");
                    }
                }
                op::EXECUTION_MODE => {
                    if w[1] != 17 {
                        return unk(format!("execution mode {}", w[1]));
                    }
                    if local.replace([w[2], w[3], w[4]]).is_some() || local_id.is_some() {
                        return unk("two work-group sizes");
                    }
                }
                op::EXECUTION_MODE_ID => {
                    if w[1] != 38 {
                        return unk(format!("execution mode {}", w[1]));
                    }
                    if local_id.replace([w[2], w[3], w[4]]).is_some() || local.is_some() {
                        return unk("two work-group sizes");
                    }
                }
                op::DECORATE => {
                    if !DECOR.contains(&w[1]) {
                        return unk(format!("decoration {}", w[1]));
                    }
                    match w[1] {
                        0 => p.relaxed[w[0] as usize] = true,
                        42 => p.fixed[w[0] as usize] = true,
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
                    if !DECOR.contains(&w[2]) || w[2] == 0 {
                        return unk(format!("member decoration {}", w[2]));
                    }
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
                p.made[w[1] as usize] = p.how(i);
            }
            if i.op == op::LABEL {
                p.label[w[0] as usize] = k;
            }
            // the words of the labels would need the type; Vulkan has bit fields for 32 bits only
            let read = match i.op {
                op::SWITCH => &w[..1],
                op::BIT_FIELD_INSERT..=op::BIT_FIELD_U_EXTRACT => &w[2..],
                _ => &[],
            };
            let small = |x: &Id| p.rtype[*x as usize] != 0 && matches!(p.scalar(p.rtype[*x as usize]), Ok((t, _)) if t.small().is_some());
            if read.iter().any(small) {
                return unk(format!("{} on integers of 8 or 16 bits", name(i.op)));
            }
            let dup = |p: &Prog, id: Id| -> R<u32> { p.k32(id) };
            match i.op {
                op::TYPE_VOID => { p.types[w[0] as usize] = Some(T::Void); }
                op::TYPE_BOOL => { p.types[w[0] as usize] = Some(T::Bool); }
                op::TYPE_INT => {
                    p.sint[w[0] as usize] = w[2] == 1;
                    p.types[w[0] as usize] = Some(match (w[1], w[2]) {
                        (32, _) => T::Int,
                        (8, 1) => T::Byte,
                        (8, _) => T::UByte,
                        (16, 1) => T::Short,
                        (16, _) => T::UShort,
                        _ => return unk(format!("{}-bit integers (signed: {})", w[1], w[2])),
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
                    // the host binds the integer images as SINT, and the numeric type of the view's format
                    // must match the sampled type (VUID-vkCmdDispatch-format-07753): an unsigned one is not
                    // `plain`, so no binding of the interface takes it
                    let int = p.signed(w[1]);
                    let plain = (int || matches!(p.types[w[1] as usize], Some(T::Float(32)))) && w[3] == 0 && w[4] == 0 && w[5] == 0;
                    p.types[w[0] as usize] = Some(T::Image { int, dim: w[2], sampled: w[6], fmt: w[7], plain });
                }
                op::TYPE_SAMPLED_IMAGE => { p.types[w[0] as usize] = Some(T::Sampled(w[1])); }
                op::TYPE_COOPERATIVE_MATRIX_KHR => {
                    if dup(&p, w[2])? != 3 {
                        return unk("cooperative matrix with a scope other than Subgroup");
                    }
                    let t = T::Coop { comp: w[1], rows: dup(&p, w[3])?, cols: dup(&p, w[4])?, usage: dup(&p, w[5])? };
                    if !matches!(p.ty(w[1])?, T::Float(_) | T::Byte | T::UByte | T::Int) {
                        return unk("cooperative matrix of a type other than f16, f32, int8, uint8, int32 or uint32");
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
                            // the host passes 4 bytes, and the size must match the type
                            // (VUID-VkSpecializationMapEntry-constantID-00776)
                            if !matches!(p.ty(w[0])?, T::Int | T::Float(32)) {
                                return unk(format!("{} is set by the host with 4 bytes and has another size", p.var_name(w[1])));
                            }
                            b = *x;
                        }
                        p.spec_word.insert(w[1], b);
                    }
                    p.consts[w[1] as usize] = V::S(match p.ty(w[0])? {
                        // (a narrow literal is extended by its sign, if it has one)
                        T::Int | T::Byte | T::UByte | T::Short | T::UShort => S::I(b),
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
                            let d = (*rows, *cols, !matches!(p.coop_comp(w[0])?, T::Float(_)));
                            p.coop_const.insert(w[1], d);
                            parts[0].clone()
                        }
                        _ => V::C(parts.into()),
                    };
                }
                op::CONSTANT_NULL => {
                    if let T::Coop { rows, cols, .. } = p.ty(w[0])? {
                        let d = (*rows, *cols, !matches!(p.coop_comp(w[0])?, T::Float(_)));
                        p.coop_const.insert(w[1], d);
                    }
                    let v = p.zero(w[0])?;
                    p.consts[w[1] as usize] = v;
                }
                op::UNDEF => {
                    // module-scope or in a function: undefined wherever it is read
                    if k < p.first_function() {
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
                            let mut a: Vec<V> = w[3..].iter().map(|x| p.konst(*x)).collect::<R<_>>()?;
                            p.viewed(&mut ar, o, None, &w[3..], &mut a)?;
                            if let Some(doubt) = p.settled(&ar, o, None, w[1], &w[3..], &a, &|x| p.made[x as usize])? {
                                return unk(doubt);
                            }
                            let v = p.pure(&mut ar, o, w[0], &w[3..], &a).and_then(|v| p.fitted(&mut ar, w[0], v))?;
                            if !concrete(&v) {
                                return unk("a specialization constant that is not a number");
                            }
                            v
                        }
                    };
                    if let (true, T::Float(width)) = (rounds(o), p.scalar(w[0])?.0) {
                        representable(&ar, &v, *width)?;
                    }
                    if p.relaxed[w[1] as usize] {
                        narrow(&ar, &v)?;
                    }
                    p.consts[w[1] as usize] = v;
                }
                op::FUNCTION => { p.func.insert(w[1], k); }
                op::VARIABLE => p.variable(i)?,
                _ => {}
            }
        }
        // values that come round a loop: until nothing changes (`Made` only goes up)
        loop {
            let mut same = true;
            for i in m.insts.iter().filter(|i| i.result_type().is_some()) {
                let h = p.how(i);
                same &= p.made[i.w[1] as usize] == h;
                p.made[i.w[1] as usize] = h;
            }
            if same {
                break;
            }
        }
        p.local = match wgs {
            Some(id) => {
                let v = p.konst(id)?;
                let g = |k: u32| extract(&v, &[k]).and_then(|x| match x { V::S(S::I(n)) => Ok(n), _ => unk("work-group size") });
                [g(0)?, g(1)?, g(2)?]
            }
            None => match (local, local_id) {
                (Some(l), _) => l,
                (None, Some([x, y, z])) => [p.k32(x)?, p.k32(y)?, p.k32(z)?],
                (None, None) => return unk("no work-group size"),
            },
        };
        if p.local.iter().any(|x| *x == 0) || p.local.iter().map(|x| *x as u64).product::<u64>() > 4096 {
            return unk(format!("work-group size {:?}", p.local));
        }
        rules::no_alias(m, &|id| p.pointer(id))?;
        let mut bound: Vec<u32> = vec![];
        for i in m.insts.iter().filter(|i| i.op == op::VARIABLE) {
            let T::Ptr(_, t) = *p.ty(i.w[0])? else { unreachable!() };
            if nw.contains(&i.w[1]) || nw.contains(&t) {
                p.no_write.push(i.w[1]);
            }
            if nr.contains(&i.w[1]) || nr.contains(&t) {
                p.no_read.push(i.w[1]);
            }
            if let Some(b) = m.binding(i.w[1]) {
                // Nothing reads what a shader writes here, nor writes what it reads, and no element is written twice. So it does not
                // matter that the compiler may take two views of a storage buffer as different buffers.
                if bound.contains(&b) && i.w[2] != sc::STORAGE_BUFFER {
                    return unk(format!("two variables for binding {b}, which may alias"));
                }
                bound.push(b);
            }
        }
        let glsl450 = m.memory_model().1 == 1;
        if !p.shared_vars.is_empty() && !glsl450 && m.memory_model().1 != 3 {
            return unk("shared memory under a memory model other than Vulkan or GLSL450");
        }
        for k in 0..m.insts.len() {
            p.elements |= p.takes_apart(&m.insts[k]);
            p.tangle[k] = p.tangle_of(&m.insts[k]);
            if let Some((ptr, ops, write)) = shared_access(&m.insts[k]) {
                if crate::analysis::root_var(m, ptr).map(|v| m.inst(v).w[2]) != Some(sc::WORKGROUP) {
                    // a pointer passed to a function: its operands are checked all the same
                    if crate::analysis::root_var(m, ptr).is_some() {
                        continue;
                    }
                }
                if glsl450 {
                    if ops.first().is_some_and(|x| x & !0x2 != 0) {
                        return unk("memory operands of the Vulkan memory model in a GLSL450 module");
                    }
                    continue;
                }
                p.weak[k] = !p.synchronized(ops, write)?;
                p.has_weak |= p.weak[k];
            }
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

    fn is_matrix(&self, t: Id) -> bool {
        matches!(self.types.get(t as usize), Some(Some(T::Coop { .. })))
    }
    /// Whether the instruction goes into a cooperative matrix, or may do so.
    fn takes_apart(&self, i: &Inst) -> bool {
        let pointee = |t: Id| if let Some(Some(T::Ptr(_, t))) = self.types.get(t as usize) { *t } else { 0 };
        match i.op {
            op::ACCESS_CHAIN | op::IN_BOUNDS_ACCESS_CHAIN => self.holds_matrix(pointee(self.rtype[i.w[2] as usize])) && !self.holds_matrix(pointee(i.w[0])),
            op::COMPOSITE_EXTRACT => self.holds_matrix(self.rtype[i.w[2] as usize]) && !self.holds_matrix(i.w[0]),
            op::COMPOSITE_INSERT => self.is_matrix(i.w[0]),
            op::COOPERATIVE_MATRIX_LENGTH_KHR => true,
            _ => false,
        }
    }
    /// The operands (as positions in the words) of an instruction that uses whole cooperative matrices.
    fn matrices(&self, i: &Inst) -> Vec<Id> {
        let from = match i.op {
            op::COOPERATIVE_MATRIX_MUL_ADD_KHR => 2..5,
            op::COOPERATIVE_MATRIX_STORE_KHR => 1..2,
            op::EXT_INST => 4..i.w.len(),
            _ if self.tangle_of(i) == Tangle::Strict => 2..i.w.len(),
            _ => return vec![],
        };
        i.w[from].iter().copied().filter(|x| self.is_matrix(self.rtype.get(*x as usize).copied().unwrap_or(0))).collect()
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
            // each invocation by itself
            op::COMPOSITE_EXTRACT if of(&w[2]) && !result => Tangle::No,
            op::COMPOSITE_INSERT if self.is_matrix(w[0]) => Tangle::No,
            op::COMPOSITE_EXTRACT if of(&w[2]) => Tangle::Move,
            op::LOAD | op::COPY_OBJECT | op::COMPOSITE_INSERT if result => Tangle::Move,
            op::COMPOSITE_CONSTRUCT if result && !matches!(self.types[w[0] as usize], Some(T::Coop { .. })) => Tangle::Move,
            _ if result => Tangle::Strict,
            _ => Tangle::No,
        }
    }

    /// The first thing in the module that depends on the subgroup size or on which invocations form a
    /// subgroup.
    fn subgroup_use(&self) -> R<Option<String>> {
        for i in &self.m.insts {
            let scopes: &[Id] = match i.op {
                op::CONTROL_BARRIER => &i.w[..2],
                op::MEMORY_BARRIER => &i.w[..1],
                _ => &[],
            };
            let mut dep = i.op == op::TYPE_COOPERATIVE_MATRIX_KHR || groups::is(i.op);
            dep |= i.op == op::VARIABLE && i.w[2] == sc::INPUT && self.m.builtin(i.w[1]).is_some_and(|b| matches!(b, 36 | 38 | 40 | 41) || groups::MASKS.contains(&b));
            for s in scopes {
                dep |= self.k32(*s)? == 3;
            }
            if dep {
                return Ok(Some(format!("{} at word {}", name(i.op), i.word)));
            }
        }
        Ok(None)
    }

    fn first_function(&self) -> usize {
        self.m.insts.iter().position(|i| i.op == op::FUNCTION).unwrap_or(self.m.insts.len())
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
                if self.m.binding(w[1]).is_none() || self.m.decoration(w[1], 34).is_none() {
                    return unk("resource without a binding or descriptor set");
                }
            }
            sc::PUSH_CONSTANT => {}
            s => return unk(format!("variable in storage class {s}")),
        }
        Ok(())
    }

    fn ty(&self, t: Id) -> R<&T> {
        self.types[t as usize].as_ref().ok_or_else(|| Bad::Unknown(format!("unknown type %{t}")))
    }
    /// Element type of a cooperative matrix type.
    fn coop_comp(&self, t: Id) -> R<&T> {
        match self.ty(t)? {
            T::Coop { comp, .. } => self.ty(*comp),
            _ => unk("not a cooperative-matrix type"),
        }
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
            T::Int | T::Byte | T::UByte | T::Short | T::UShort => V::S(S::I(0)),
            T::Float(_) | T::Coop { .. } => V::S(S::F(ZERO)),
            T::Vec(e, n) | T::Arr(e, n) => V::C(vec![self.zero(*e)?; *n as usize].into()),
            T::Struct(ms, _) => V::C(ms.iter().map(|x| self.zero(*x)).collect::<R<Vec<V>>>()?.into()),
            t => return unk(format!("null constant of {t:?}")),
        })
    }
    fn slots(&self, t: Id) -> R<u64> {
        Ok(match self.ty(t)? {
            T::Bool | T::Int | T::Byte | T::UByte | T::Short | T::UShort | T::Float(_) | T::Coop { .. } => 1,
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
    /// Whether the type is the signed 32-bit integer (`T::Int` is either).
    fn signed(&self, t: Id) -> bool {
        matches!(self.types[t as usize], Some(T::Int)) && self.sint[t as usize]
    }
    /// The cooperative matrices are ones the host has looked for on the device (CF:251-257, `has_shape`):
    /// 16 x 16 x 16 with fp16 factors and fp32 sums, or with int8 factors and int32 sums. With `fp16_sums`
    /// also with fp16 sums. The host does not look for the ones with uint8 or uint32; a device that has the one of int8 usually
    /// has them (RADV does), and without them the pipeline is not made.
    pub fn matrices_of_the_family(&self, fp16_sums: bool) -> R<()> {
        let elem = |t: Id| -> R<&str> {
            Ok(match self.ty(t)? {
                T::Coop { comp, rows: 16, cols: 16, .. } => match self.ty(*comp)? {
                    T::Float(16) => "fp16",
                    T::Float(_) => "fp32",
                    T::Byte => "int8",
                    T::UByte => "uint8",
                    _ if self.signed(*comp) => "int32",
                    _ => "uint32",
                },
                T::Coop { rows, cols, .. } => return unk(format!("a {rows} x {cols} cooperative matrix, a size the host does not look for on the device")),
                _ => return unk("not a cooperative-matrix type"),
            })
        };
        for i in &self.m.insts {
            if i.op == op::TYPE_COOPERATIVE_MATRIX_KHR {
                elem(i.w[0])?;
            }
            if i.op == op::COOPERATIVE_MATRIX_MUL_ADD_KHR {
                let mut t = [elem(i.w[0])?; 4];
                for (t, x) in t[1..].iter_mut().zip(&i.w[2..5]) {
                    *t = elem(self.type_of(*x)?)?;
                }
                let known = matches!(t, ["fp32", "fp16", "fp16", "fp32"] | ["int32", "int8" | "uint8", "int8" | "uint8", "int32"])
                    || matches!(t, ["uint32", "int8" | "uint8", "int8" | "uint8", "uint32"]);
                if !known && !(fp16_sums && t == ["fp16"; 4]) {
                    let [y, a, b, c] = t;
                    return unk(format!("a cooperative-matrix product {a} * {b} + {c} -> {y}, which the host does not look for on the device{}", if t == ["fp16"; 4] { " (--fp16-sums allows it)" } else { "" }));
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
                T::Bool => (4, 4),
                t @ (T::Int | T::Float(_) | T::Byte | T::UByte | T::Short | T::UShort) => (t.bytes(), t.bytes()),
                T::Vec(e, n) => {
                    let (s, _) = of(p, *e)?;
                    let a = s * n.next_power_of_two() as u64;
                    (s * *n as u64, a)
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

    // ---- float steps on constants

    fn how(&self, i: &Inst) -> Made {
        self.how_from(i, &|x| self.made[x as usize])
    }
    /// How the result of an instruction came about, if `made` says it of its operands.
    fn how_from(&self, i: &Inst, made: &dyn Fn(Id) -> Made) -> Made {
        use op::*;
        let w = &i.w;
        let of = |ids: &[Id]| ids.iter().map(|x| made(*x)).fold(Made::Bits, |m, x| if x > m { x } else { m });
        let step = |m: Made| if m > Made::Step { m } else { Made::Step };
        let loose = |m: Made| if self.fixed[w[1] as usize] { Made::Step } else { m };
        let most = |a: Made, b: Made| if a > b { a } else { b };
        let (o, ids) = if i.op == SPEC_CONSTANT_OP { (w[2] as u16, &w[3..]) } else { (i.op, &w[2..]) };
        match o {
            LOAD => match self.types[self.rtype[w[2] as usize] as usize] {
                Some(T::Ptr(sc::UNIFORM | sc::PUSH_CONSTANT | sc::STORAGE_BUFFER, _)) => Made::Bits,
                _ => Made::Chain,
            },
            PHI => ids.iter().step_by(2).fold(Made::Bits, |m, x| most(m, made(*x))),
            FUNCTION_CALL | FUNCTION_PARAMETER | COOPERATIVE_MATRIX_LOAD_KHR => Made::Chain,
            F_MUL | VECTOR_TIMES_SCALAR => loose(most(Made::Product, of(ids))),
            F_ADD | F_SUB | F_DIV | DOT | COOPERATIVE_MATRIX_MUL_ADD_KHR => loose(Made::Chain),
            CONVERT_U_TO_F | CONVERT_S_TO_F => Made::Step,
            F_NEGATE | F_CONVERT => step(of(&ids[..1])),
            EXT_INST if w[3] == 50 => loose(Made::Chain),
            EXT_INST if matches!(w[3], 1 | 2 | 8) => if of(&w[4..]) == Made::Chain { Made::Chain } else { Made::Rounded },
            EXT_INST if w[3] == 62 => Made::Step,
            EXT_INST => step(of(&w[4..])),
            SELECT => of(&ids[1..]),
            COMPOSITE_EXTRACT | COPY_OBJECT | VECTOR_EXTRACT_DYNAMIC => of(&ids[..1]),
            COMPOSITE_INSERT | VECTOR_SHUFFLE => of(&ids[..2]),
            COMPOSITE_CONSTRUCT => of(ids),
            // (after the scope, and the group operation)
            o if groups::moves(o) => of(&ids[1..2]),
            GROUP_NON_UNIFORM_F_ADD | GROUP_NON_UNIFORM_F_MUL => loose(Made::Chain),
            GROUP_NON_UNIFORM_F_MIN | GROUP_NON_UNIFORM_F_MAX => step(of(&ids[2..3])),
            // the bits may be those of a computed float, whose zero has an open sign
            BITCAST if matches!(self.scalar(w[0]), Ok((T::Float(_), _))) => Made::Step,
            // constants, bit casts to integers, integers and booleans
            _ => Made::Bits,
        }
    }

    /// Whether every device computes this step as the tool does, as far as its operands are constants
    /// (see `floats`). `o` is the opcode, or `ext` the number of the extended instruction. A step that may
    /// be rearranged is returned as a doubt: a device may also run it as written, so a fault that is
    /// found then is one, but the answer cannot be ACCEPT.
    /// `made`: how each operand came about.
    #[allow(clippy::too_many_arguments)]
    fn settled(&self, ar: &Ar, o: u16, ext: Option<u32>, id: Id, ids: &[Id], a: &[V], made: &dyn Fn(Id) -> Made) -> R<Option<&'static str>> {
        use op::*;
        let arithmetic = match ext {
            None => matches!(o, F_ADD | F_SUB | F_MUL | F_DIV | VECTOR_TIMES_SCALAR | DOT),
            Some(n) => n == 50,
        };
        // a + b > c is a > c - b in exact arithmetic, and so for min, max and clamp
        let compares = match ext {
            None => {
                matches!(o, F_ORD_EQUAL | F_ORD_NOT_EQUAL | F_UNORD_NOT_EQUAL | F_ORD_GREATER_THAN)
                    || matches!(o, F_ORD_LESS_THAN | F_ORD_GREATER_THAN_EQUAL | F_ORD_LESS_THAN_EQUAL)
            }
            Some(n) => matches!(n, 37 | 40 | 43 | 79 | 80 | 81),
        };
        let step = arithmetic
            || compares
            || match ext {
                None => matches!(o, F_NEGATE | F_CONVERT | CONVERT_F_TO_S | CONVERT_F_TO_U | IS_NAN | IS_INF),
                Some(n) => matches!(n, 1 | 2 | 4 | 8 | 58),
            };
        if !step {
            return Ok(None);
        }
        let width = |x: Id| -> R<u32> {
            let t = self.type_of(x)?;
            let t = if matches!(self.ty(t)?, T::Coop { .. }) { self.coop_comp(t)? } else { self.scalar(t)?.0 };
            Ok(if matches!(t, T::Float(16)) || self.relaxed[id as usize] { 16 } else { 32 })
        };
        for (x, v) in ids.iter().zip(a) {
            floats::usable(ar, v, width(*x)?)?;
        }
        match (o, ext) {
            (F_DIV, None) => floats::quotient(ar, &a[0], &a[1])?,
            (DOT, None) => floats::sums(ar, &a[0], &a[1], width(ids[0])?, true)?,
            (_, Some(50)) => floats::sums(ar, &a[0], &a[1], width(ids[0])?, false)?,
            (_, Some(1)) => floats::tie(ar, &a[0])?,
            _ => {}
        }
        if arithmetic || compares {
            let pair = |i: usize, j: usize| floats::behind(ar, &a[i], &a[j]);
            if pair(0, 1) || a.len() > 2 && (pair(0, 2) || pair(1, 2)) {
                return unk("a float step on two constants, one of them out of a matrix");
            }
        }
        // what a rounding to a whole number gave can be rearranged with a sum, not with a product
        let from = if compares || matches!(o, F_MUL | VECTOR_TIMES_SCALAR) { Made::Product } else { Made::Rounded };
        let chain = |i: usize| made(ids[i]) >= from;
        if compares || arithmetic && !self.fixed[id as usize] {
            // two constants, one of which is such a result
            let pair = |i: usize, j: usize| (chain(i) || chain(j)) && floats::both(ar, &a[i], &a[j]);
            if pair(0, 1) || a.len() > 2 && (pair(0, 2) || pair(1, 2)) {
                return Ok(Some(REARRANGED));
            }
        }
        Ok(None)
    }

    // ---- operations on values

    /// Operations whose operands are all ids of values: arithmetic, comparison, conversion.
    fn pure(&self, ar: &mut Ar, o: u16, rt: Id, ids: &[Id], a: &[V]) -> R<V> {
        use op::*;
        match o {
            I_ADD | I_SUB | I_MUL | U_DIV | S_DIV | U_MOD | S_REM | S_MOD | SHIFT_RIGHT_LOGICAL
            | SHIFT_RIGHT_ARITHMETIC | SHIFT_LEFT_LOGICAL | BITWISE_OR | BITWISE_XOR | BITWISE_AND
                if !matches!(self.ty(rt)?, T::Coop { .. }) =>
            {
                lift2(&a[0], &a[1], &mut |x, y| int2(ar, o, x, y))
            }
            NOT => lift1(&a[0], &mut |x| match x {
                S::I(v) => Ok(S::I(!v)),
                _ => ar.int(BITWISE_XOR, x, S::I(!0)),
            }),
            BIT_FIELD_S_EXTRACT | BIT_FIELD_U_EXTRACT | BIT_FIELD_INSERT => {
                let n = a.len();
                let (V::S(S::I(at)), V::S(S::I(len))) = (&a[n - 2], &a[n - 1]) else {
                    return unk(format!("{} of a field that is not known", name(o)));
                };
                let (at, len) = (*at, *len);
                if at.checked_add(len).is_none_or(|e| e > 32) {
                    let u = ar.undefined(&format!("{} of {len} bits from bit {at} on", name(o)));
                    return lift1(&a[0], &mut |_| Ok(S::U(u)));
                }
                if o != BIT_FIELD_INSERT {
                    let right = if o == BIT_FIELD_S_EXTRACT { SHIFT_RIGHT_ARITHMETIC } else { SHIFT_RIGHT_LOGICAL };
                    return lift1(&a[0], &mut |x| match (x, len) {
                        (S::U(_), _) => Ok(x),
                        (_, 0) => unk("a bit field without bits"),
                        _ => {
                            let x = ar.int(SHIFT_LEFT_LOGICAL, x, S::I(32 - len - at))?;
                            ar.int(right, x, S::I(32 - len))
                        }
                    });
                }
                let mask = ((1u64 << len) - 1) as u32;
                lift2(&a[0], &a[1], &mut |x, y| {
                    if len == 0 {
                        return unk("a bit field without bits");
                    }
                    let y = ar.int(BITWISE_AND, y, S::I(mask))?;
                    let y = ar.int(SHIFT_LEFT_LOGICAL, y, S::I(at))?;
                    let x = ar.int(BITWISE_AND, x, S::I(!(mask << at)))?;
                    ar.int(BITWISE_OR, x, y)
                })
            }
            S_NEGATE => lift1(&a[0], &mut |x| ar.int(I_SUB, S::I(0), x)),
            I_EQUAL | I_NOT_EQUAL | U_GREATER_THAN | S_GREATER_THAN | U_GREATER_THAN_EQUAL | S_GREATER_THAN_EQUAL
            | U_LESS_THAN | S_LESS_THAN | U_LESS_THAN_EQUAL | S_LESS_THAN_EQUAL => {
                lift2(&a[0], &a[1], &mut |x, y| icmp(ar, o, x, y))
            }
            LOGICAL_AND => lift2(&a[0], &a[1], &mut |x, y| ar.logic(Op::And, x, y)),
            LOGICAL_OR => lift2(&a[0], &a[1], &mut |x, y| ar.logic(Op::Or, x, y)),
            LOGICAL_NOT => lift1(&a[0], &mut |x| ar.logic(Op::Not, x, S::B(false))),
            LOGICAL_EQUAL | LOGICAL_NOT_EQUAL => lift2(&a[0], &a[1], &mut |x, y| match (x, y) {
                (S::U(_), _) => Ok(x),
                (_, S::U(_)) => Ok(y),
                (S::B(p), S::B(q)) => Ok(S::B((p == q) == (o == LOGICAL_EQUAL))),
                _ => unk("comparison of booleans that depend on data"),
            }),
            F_ADD | F_SUB | F_MUL | F_DIV if matches!(self.ty(rt)?, T::Coop { .. }) => {
                let (V::Mat(x), V::Mat(y)) = (&a[0], &a[1]) else { return unk("cooperative-matrix arithmetic on constants") };
                let (rows, cols) = (ar.mats[*x as usize].rows, ar.mats[*x as usize].cols);
                // constants on constants: as scalars, so that the result is checked like one
                if let (Mat::Fill(p @ E::C(_)), Mat::Fill(q @ E::C(_)), true) = (&ar.mats[*x as usize].m, &ar.mats[*y as usize].m, o != F_DIV) {
                    let k = if o == F_ADD { Op::Add } else if o == F_SUB { Op::Sub } else { Op::Mul };
                    let e = ar.f2(k, *p, *q)?;
                    return Ok(V::Mat(ar.mat(rows, cols, false, Mat::Fill(e))?));
                }
                if ar.mats[*x as usize].konst && ar.mats[*y as usize].konst {
                    return unk("arithmetic on two matrices with constant elements");
                }
                Ok(V::Mat(match o {
                    F_ADD => ar.mat(rows, cols, false, Mat::Add(*x, *y))?,
                    F_SUB => ar.mat(rows, cols, false, Mat::Sub(*x, *y))?,
                    F_MUL => ar.mat(rows, cols, false, Mat::Mul(*x, *y))?,
                    _ => return unk("element-wise cooperative-matrix quotient"),
                }))
            }
            CONVERT_U_TO_F | U_CONVERT if matches!(self.ty(rt)?, T::Coop { .. }) => match &a[0] {
                // the elements are the numbers they are without a sign, and a sum was kept from being negative
                V::Mat(_) if !matches!(self.coop_comp(rt)?, T::Byte | T::UByte) && !self.has_sign(self.coop_id(self.type_of(ids[0])?)?) && matches!(a[0], V::Mat(x) if !ar.mats[x as usize].minus) => Ok(a[0].clone()),
                _ => unk("this conversion of a cooperative matrix without sign"),
            },
            I_ADD | I_SUB | I_MUL if matches!(self.ty(rt)?, T::Coop { .. }) => {
                let (V::Mat(x), V::Mat(y)) = (&a[0], &a[1]) else { return unk("cooperative-matrix arithmetic on constants") };
                if !matches!(self.coop_comp(rt)?, T::Int) {
                    return unk("int8 cooperative-matrix arithmetic");
                }
                let (rows, cols) = (ar.mats[*x as usize].rows, ar.mats[*x as usize].cols);
                let m = match o {
                    I_ADD => Mat::Add(*x, *y),
                    I_SUB => Mat::Sub(*x, *y),
                    _ => Mat::Mul(*x, *y),
                };
                let id = ar.mat(rows, cols, true, m)?;
                if ar.mats[id as usize].minus && !self.signed(self.coop_id(rt)?) {
                    return unk("a sum in a cooperative matrix of unsigned integers that may be negative");
                }
                Ok(V::Mat(id))
            }
            // conversions of matrices: exact, integers were kept in range
            F_CONVERT | CONVERT_S_TO_F if matches!(self.ty(rt)?, T::Coop { .. }) => match &a[0] {
                V::Mat(_) if o == F_CONVERT || self.has_sign(self.coop_id(self.type_of(ids[0])?)?) => Ok(a[0].clone()),
                _ => unk("conversion of a cooperative-matrix constant"),
            },
            S_CONVERT if matches!(self.ty(rt)?, T::Coop { .. }) => {
                let ok = matches!((self.coop_comp(self.type_of(ids[0])?)?, self.coop_comp(rt)?), (T::Byte, T::Int)) && self.signed(self.coop_id(rt)?);
                if ok { Ok(a[0].clone()) } else { unk("a narrowing cooperative-matrix conversion") }
            }
            // `viewed` extended the operand by the sign of the instruction, `fitted` cuts the result off
            S_CONVERT | U_CONVERT if !matches!(self.ty(rt)?, T::Coop { .. }) => Ok(a[0].clone()),
            VECTOR_EXTRACT_DYNAMIC => {
                let V::C(xs) = &a[0] else { return unk("component of a scalar") };
                match a[1] {
                    V::S(S::I(i)) if (i as usize) < xs.len() => Ok(xs[i as usize].clone()),
                    V::S(S::I(_)) => Ok(V::S(S::U(ar.undefined("a vector component outside the vector")))),
                    V::S(S::U(u)) => Ok(V::S(S::U(u))),
                    _ => unk("a vector component chosen by data"),
                }
            }
            F_ADD => self.f2(ar, Op::Add, a),
            F_SUB => self.f2(ar, Op::Sub, a),
            F_MUL => lift2(&a[0], &a[1], &mut |x, y| Ok(S::F(ar.mul(fl(x)?, fl(y)?)?))),
            F_DIV => self.f2(ar, Op::Div, a),
            F_NEGATE => lift1(&a[0], &mut |x| Ok(S::F(ar.f1(Op::Neg, fl(x)?)?))),
            VECTOR_TIMES_SCALAR => {
                let V::S(k) = a[1] else { return unk("vector times non-scalar") };
                lift1(&a[0], &mut |x| Ok(S::F(ar.mul(fl(x)?, fl(k)?)?)))
            }
            DOT => {
                let p = self.f2(ar, Op::Mul, a)?;
                let V::C(xs) = p else { return unk("dot product of scalars") };
                let mut s = ZERO;
                for x in xs.iter() {
                    let V::S(x) = x else { return unk("dot product") };
                    s = ar.f2(Op::Add, s, fl(*x)?)?;
                }
                Ok(V::S(S::F(s)))
            }
            // no NaN in exact arithmetic: ordered and unordered comparisons agree
            F_ORD_EQUAL => lift2(&a[0], &a[1], &mut |x, y| ar.fcmp(Op::Eq, fl(x)?, fl(y)?)),
            F_ORD_NOT_EQUAL | F_UNORD_NOT_EQUAL => lift2(&a[0], &a[1], &mut |x, y| {
                let e = ar.fcmp(Op::Eq, fl(x)?, fl(y)?)?;
                ar.logic(Op::Not, e, S::B(false))
            }),
            F_ORD_GREATER_THAN => lift2(&a[0], &a[1], &mut |x, y| ar.fcmp(Op::Gt, fl(x)?, fl(y)?)),
            F_ORD_LESS_THAN => lift2(&a[0], &a[1], &mut |x, y| ar.fcmp(Op::Gt, fl(y)?, fl(x)?)),
            F_ORD_GREATER_THAN_EQUAL => lift2(&a[0], &a[1], &mut |x, y| ar.fcmp(Op::Ge, fl(x)?, fl(y)?)),
            F_ORD_LESS_THAN_EQUAL => lift2(&a[0], &a[1], &mut |x, y| ar.fcmp(Op::Ge, fl(y)?, fl(x)?)),
            IS_NAN => lift1(&a[0], &mut |x| Ok(ar.f.fclass(Op::IsNan, fl(x)?).into())),
            IS_INF => lift1(&a[0], &mut |x| Ok(ar.f.fclass(Op::IsInf, fl(x)?).into())),
            // rounding is not modelled
            F_CONVERT => lift1(&a[0], &mut |x| Ok(S::F(fl(x)?))),
            CONVERT_U_TO_F | CONVERT_S_TO_F => lift1(&a[0], &mut |x| Ok(S::F(ar.to_float(x, o == CONVERT_U_TO_F)?))),
            CONVERT_F_TO_S | CONVERT_F_TO_U => {
                let (bits, signed) = self.scalar(rt)?.0.small().unwrap_or((32, o == CONVERT_F_TO_S));
                lift1(&a[0], &mut |x| {
                    let e = fl(x)?;
                    if let E::C(b) = e {
                        let v = f64::from_bits(b).trunc();
                        let top = 2f64.powi(bits as i32 - signed as i32);
                        if v >= top || v < if signed { -top } else { 0.0 } {
                            return unk("conversion of an out-of-range float");
                        }
                        return Ok(S::I(v as i64 as u32));
                    }
                    let x = ar.to_int(e)?;
                    if matches!(x, S::U(_)) || (bits, signed) == (32, true) || ar.fits(x, bits, signed) || bits == 32 && ar.fits(x, 31, false) {
                        return Ok(x);
                    }
                    unk(if signed { "conversion of data to small integers, which it may not fit" } else { "conversion of data that may be negative to unsigned integers" })
                })
            }
            BITCAST => self.bitcast(ar, rt, ids[0], &a[0]),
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

    fn f2(&self, ar: &mut Ar, o: Op, a: &[V]) -> R<V> {
        lift2(&a[0], &a[1], &mut |x, y| Ok(S::F(ar.f2(o, fl(x)?, fl(y)?)?)))
    }

    fn type_of(&self, id: Id) -> R<Id> {
        match self.rtype[id as usize] {
            0 => unk(format!("%{id} has no type")),
            t => Ok(t),
        }
    }

    fn bitcast(&self, ar: &mut Ar, rt: Id, id: Id, x: &V) -> R<V> {
        let ((s, sn), (d, dn)) = (self.scalar(self.type_of(id)?)?, self.scalar(rt)?);
        // the sign of a zero that a float step gave is open: its bits are kept as those of a float
        let open = |e: E| floats::zero(e) && self.made[id as usize] != Made::Bits;
        let xs = comps(x)?;
        let bits = |t: &T| matches!(t, T::Int | T::Float(_) | T::Byte | T::UByte | T::Short | T::UShort).then(|| t.bytes() as u32 * 8);
        let (Some(from), Some(to)) = (bits(s), bits(d)) else { return unk(format!("bitcast from {s:?} to {d:?}")) };
        if xs.len() != sn as usize {
            return unk("bitcast operand");
        }
        if from * sn != to * dn {
            return unk("bitcast between different sizes");
        }
        let pair = |ar: &mut Ar, e: E, f: E| if open(e) || open(f) { Ok(S::H(e, f)) } else { ar.pair(e, f) };
        // one for one
        match (s.small(), d.small()) {
            (Some((b, _)), Some((_, signed))) if from == to => return lift1(x, &mut |x| ar.narrow(x, b, signed)),
            (Some(_), None) if from == to => return lift1(x, &mut |x| Ok(S::F(ar.half(x, 0)?))),
            (None, Some((_, signed))) if from == to => {
                return lift1(x, &mut |x| {
                    let w = pair(ar, fl(x)?, ZERO)?;
                    ar.narrow(w, 16, signed)
                })
            }
            _ => {}
        }
        let words: Vec<S> = match (s, from) {
            (T::Float(_), 32) => xs.into_iter().map(|x| { let e = fl(x)?; if open(e) { Ok(S::FB(e)) } else { ar.bits32(e) } }).collect::<R<_>>()?,
            (T::Float(_), _) => {
                xs.chunks(2).map(|c| pair(ar, fl(c[0])?, c.get(1).map_or(Ok(ZERO), |x| fl(*x))?)).collect::<R<_>>()?
            }
            (_, 32) => xs,
            (_, 16) => xs.chunks(2).map(|c| ar.pack_halves(c[0], c.get(1).copied().unwrap_or(S::I(0)))).collect::<R<_>>()?,
            _ => xs.chunks(4).map(|c| ar.pack_bytes(c)).collect::<R<_>>()?,
        };
        let mut out = Vec::new();
        for w in words {
            for k in 0..32 / to {
                out.push(match (d, d.small()) {
                    (_, Some((8, signed))) => ar.byte_of(w, k, signed)?,
                    (_, Some((_, signed))) => ar.half_of(w, k, signed)?,
                    (T::Float(32), _) => S::F(ar.of_bits32(w)?),
                    (T::Float(_), _) => S::F(ar.half(w, k as u8)?),
                    _ => w,
                });
            }
        }
        out.truncate(dn as usize);
        Ok(if dn == 1 { V::S(out[0]) } else { V::C(out.into_iter().map(V::S).collect()) })
    }

    /// The operands `a` (ids `ids`) of an instruction as it reads them: integers of 8 or 16 bits extended to 32 with or without
    /// their sign, as the instruction says, whatever their type. Where neither matters, only the low bits do.
    fn viewed(&self, ar: &mut Ar, o: u16, ext: Option<u32>, ids: &[Id], a: &mut [V]) -> R<()> {
        use op::*;
        let shift = ext.is_none() && matches!(o, SHIFT_RIGHT_LOGICAL | SHIFT_RIGHT_ARITHMETIC | SHIFT_LEFT_LOGICAL);
        let sign = match (ext, o) {
            (Some(5 | 39 | 42 | 45), _) => Some(true),
            (Some(38 | 41 | 44), _) => Some(false),
            (Some(_), _) => None,
            (_, U_DIV | U_MOD | SHIFT_RIGHT_LOGICAL | U_CONVERT | CONVERT_U_TO_F | I_EQUAL | I_NOT_EQUAL) => Some(false),
            (_, U_GREATER_THAN | U_GREATER_THAN_EQUAL | U_LESS_THAN | U_LESS_THAN_EQUAL) => Some(false),
            (_, S_DIV | S_REM | S_MOD | SHIFT_RIGHT_ARITHMETIC | S_CONVERT | CONVERT_S_TO_F) => Some(true),
            (_, S_GREATER_THAN | S_GREATER_THAN_EQUAL | S_LESS_THAN | S_LESS_THAN_EQUAL) => Some(true),
            _ => None,
        };
        if sign.is_none() && !shift {
            return Ok(());
        }
        let small = |id: Id| -> R<Option<(u32, bool)>> {
            let t = self.type_of(id)?;
            Ok(if matches!(self.ty(t)?, T::Coop { .. }) { None } else { self.scalar(t)?.0.small() })
        };
        for n in 0..a.len() {
            // a shift is by a number without sign
            let sign = if shift && n == 1 { Some(false) } else { sign };
            if let (Some((bits, _)), Some(sign)) = (small(ids[n])?, sign) {
                a[n] = lift1(&a[n], &mut |x| ar.extend(x, bits, sign))?;
            }
        }
        if let (true, Some((bits, _))) = (shift, small(ids[0])?) {
            // by the width of the base or more: undefined, as 32 is for a word
            a[1] = lift1(&a[1], &mut |x| match x {
                S::I(n) if n >= bits => Ok(S::I(32)),
                S::I(_) | S::U(_) => Ok(x),
                _ => unk("a shift of a small integer by data"),
            })?;
        }
        Ok(())
    }
    /// The result of an instruction in its type: of integers of 8 or 16 bits the low bits.
    fn fitted(&self, ar: &mut Ar, rt: Id, v: V) -> R<V> {
        if matches!(self.ty(rt)?, T::Coop { .. }) {
            return Ok(v);
        }
        match self.scalar(rt)?.0.small() {
            Some((bits, signed)) => lift1(&v, &mut |x| ar.narrow(x, bits, signed)),
            None => Ok(v),
        }
    }
    /// The type of the elements of a cooperative matrix type.
    fn coop_id(&self, t: Id) -> R<Id> {
        if let T::Coop { comp, .. } = self.ty(t)? { Ok(*comp) } else { unk("not a cooperative-matrix type") }
    }
    /// Whether an integer type of any width has a sign.
    fn has_sign(&self, t: Id) -> bool {
        self.sint[t as usize]
    }

    fn ext(&self, ar: &mut Ar, n: u32, a: &[V]) -> R<V> {
        use op::{I_ADD, I_SUB};
        let min = |ar: &mut Ar, x: S, y: S| -> R<S> { Ok(S::F(ar.f2(Op::Min, fl(x)?, fl(y)?)?)) };
        let max = |ar: &mut Ar, x: S, y: S| -> R<S> { Ok(S::F(ar.f2(Op::Max, fl(x)?, fl(y)?)?)) };
        match n {
            // the direction of a tie is left open by Round (1); the rounding of data is not judged here
            1 | 2 => lift1(&a[0], &mut |x| match fl(x)? {
                E::C(b) if n == 1 && f64::from_bits(b).fract().abs() == 0.5 => unk("round() of a constant that ends in .5 (roundEven() has a direction)"),
                e => Ok(S::F(ar.f1(Op::RoundEven, e)?)),
            }),
            4 => lift1(&a[0], &mut |x| Ok(S::F(ar.f1(Op::Abs, fl(x)?)?))),
            8 => lift1(&a[0], &mut |x| Ok(S::F(ar.f1(Op::Floor, fl(x)?)?))),
            37 | 79 => lift2(&a[0], &a[1], &mut |x, y| min(ar, x, y)),
            40 | 80 => lift2(&a[0], &a[1], &mut |x, y| max(ar, x, y)),
            43 | 81 => {
                let ok = lift2(&a[1], &a[2], &mut |x, y| match (fl(x)?, fl(y)?) {
                    (E::U(u), _) | (_, E::U(u)) => Ok(S::U(u)),
                    (E::C(x), E::C(y)) => match f64::from_bits(x).partial_cmp(&f64::from_bits(y)) {
                        Some(std::cmp::Ordering::Greater) => Ok(S::U(ar.undefined(REVERSED))),
                        Some(_) => Ok(S::B(true)),
                        None => unk("clamp with a NaN bound"),
                    },
                    (E::A(x), E::A(y)) if x == y => Ok(S::B(true)),
                    _ => unk("clamp with bounds that are not known to be in order"),
                })?;
                let t = lift2(&a[0], &a[1], &mut |x, y| max(ar, x, y))?;
                let t = lift2(&t, &a[2], &mut |x, y| min(ar, x, y))?;
                lift2(&ok, &t, &mut |ok, t| Ok(if let S::U(_) = ok { ok } else { t }))
            }
            5 => lift1(&a[0], &mut |x| match x {
                S::I(v) if v == 1 << 31 => unk("the absolute value of the smallest integer"),
                S::I(v) => Ok(S::I((v as i32).unsigned_abs())),
                S::U(_) => Ok(x),
                _ => {
                    // max(x, 0) + max(-x, 0), of one variable alone
                    let y = ar.int(I_SUB, S::I(0), x)?;
                    let (p, q) = (ar.least(x, S::I(0), true, true)?, ar.least(y, S::I(0), true, true)?);
                    ar.int(I_ADD, p, q)
                }
            }),
            38 => lift2(&a[0], &a[1], &mut |x, y| ar.least(x, y, false, false)),
            41 => lift2(&a[0], &a[1], &mut |x, y| ar.least(x, y, false, true)),
            39 => lift2(&a[0], &a[1], &mut |x, y| ar.least(x, y, true, false)),
            42 => lift2(&a[0], &a[1], &mut |x, y| ar.least(x, y, true, true)),
            45 => lift3(&a[0], &a[1], &a[2], &mut |x, l, h| match (l, h) {
                (S::I(p), S::I(q)) if p as i32 > q as i32 => Ok(S::U(ar.undefined(REVERSED))),
                _ => ar.clamp(x, l, h),
            }),
            44 => {
                let ok = lift2(&a[1], &a[2], &mut |x, y| match (x, y) {
                    (S::I(x), S::I(y)) if x > y => Ok(S::U(ar.undefined(REVERSED))),
                    _ => Ok(S::B(true)),
                })?;
                let t = lift2(&a[0], &a[1], &mut |x, y| ar.least(x, y, false, true))?;
                let t = lift2(&t, &a[2], &mut |x, y| ar.least(x, y, false, false))?;
                lift2(&ok, &t, &mut |ok, t| Ok(if let S::U(_) = ok { ok } else { t }))
            }
            50 => {
                let t = self.f2(ar, Op::Mul, a)?;
                self.f2(ar, Op::Add, &[t, a[2].clone()])
            }
            58 => {
                representable(ar, &a[0], 16)?;
                if !ar.in_half_range(&a[0]) {
                    return unk("an integer that may be too large for 16-bit floats");
                }
                let c = comps(&a[0])?;
                let (e, f) = (fl(c[0])?, fl(c[1])?);
                // (the sign of a zero is open)
                Ok(V::S(if floats::zero(e) || floats::zero(f) { S::H(e, f) } else { ar.pair(e, f)? }))
            }
            62 => {
                let c = comps(&a[0])?;
                let v = V::C(vec![V::S(S::F(ar.half(c[0], 0)?)), V::S(S::F(ar.half(c[0], 1)?))].into());
                floats::usable(ar, &v, 16)?;
                Ok(v)
            }
            _ => unk(format!("GLSL.std.450 instruction {n}")),
        }
    }
}

const REARRANGED: &str = "several float steps on constants without NoContraction, which a device may rearrange";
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

/// A constant computed in a float type of `width` bits must be exact there, or the tool would continue
/// with another number than the shader, for example in a condition or an address. (Rounding of values
/// that depend on tensor data is not judged; such values never reach a condition or an address.) A
/// denormal result may be flushed to 0.
pub fn representable(ar: &Ar, v: &V, width: u32) -> R<()> {
    floats::constants(ar, v, &mut |x| {
        let y = if width == 16 { crate::value::f16_value(crate::value::f16_bits(x)) } else { x as f32 as f64 };
        if x == 0.0 || y == x && x.is_finite() && x.abs() >= floats::least(width) { Ok(()) } else { unk(format!("the constant {x:e} is rounded in {width} bits")) }
    })
}

/// An integer with RelaxedPrecision may be computed in 16 bits: it has to fit, whether signed or not.
/// So has a float that is a constant. (For the range of other floats see `Machine::thin`.)
fn narrow(ar: &Ar, v: &V) -> R<()> {
    match v {
        V::S(S::I(x)) if !(-32768..32768).contains(&(*x as i32)) => unk("an integer with RelaxedPrecision that does not fit in 16 bits"),
        V::S(S::H(..) | S::FB(_) | S::X(_) | S::W(_) | S::V(..)) => unk("data in an integer with RelaxedPrecision"),
        V::Mat(_) | V::Own(_) => unk("a cooperative matrix with RelaxedPrecision"),
        V::S(S::F(_)) => representable(ar, v, 16),
        V::C(xs) => xs.iter().try_for_each(|x| narrow(ar, x)),
        _ => Ok(()),
    }
}

/// Instructions that compute a float (and do not only move or reinterpret one).
fn rounds(o: u16) -> bool {
    use op::*;
    matches!(o, F_ADD | F_SUB | F_MUL | F_DIV | F_NEGATE | VECTOR_TIMES_SCALAR | DOT | F_CONVERT | CONVERT_U_TO_F | CONVERT_S_TO_F)
}

/// The float steps that do more than convert or change a sign.
fn sums(o: u16) -> bool {
    rounds(o) && !matches!(o, op::F_NEGATE | op::F_CONVERT | op::CONVERT_U_TO_F | op::CONVERT_S_TO_F)
}

/// Whether all of a scalar or vector is the float 0.
fn zeros(v: &V) -> bool {
    match v {
        V::S(S::F(e)) => floats::zero(*e),
        V::C(xs) => xs.iter().all(zeros),
        _ => false,
    }
}
fn concrete(v: &V) -> bool {
    match v {
        V::S(S::I(_) | S::B(_) | S::F(E::C(_))) => true,
        V::C(x) => x.iter().all(concrete),
        _ => false,
    }
}
fn fl(s: S) -> R<E> {
    match s {
        S::F(e) => Ok(e),
        S::U(u) => Ok(E::U(u)),
        _ => unk(format!("float operation on {s:?}")),
    }
}
fn one(v: &V) -> R<S> {
    if let V::S(s) = v { Ok(*s) } else { unk("a value that is not a scalar") }
}
fn comps(v: &V) -> R<Vec<S>> {
    match v {
        V::S(s) => Ok(vec![*s]),
        V::C(xs) => xs.iter().map(|x| if let V::S(s) = x { Ok(*s) } else { unk("nested composite") }).collect(),
        _ => unk("a value that is not a scalar or vector"),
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
fn lift3(a: &V, b: &V, c: &V, f: &mut dyn FnMut(S, S, S) -> R<S>) -> R<V> {
    match (a, b, c) {
        (V::S(x), V::S(y), V::S(z)) => Ok(V::S(f(*x, *y, *z)?)),
        (V::C(x), V::C(y), V::C(z)) if x.len() == y.len() && y.len() == z.len() => {
            Ok(V::C((0..x.len()).map(|i| lift3(&x[i], &y[i], &z[i], f)).collect::<R<Vec<V>>>()?.into()))
        }
        _ => unk("arithmetic on operands of different shapes"),
    }
}
/// Undefined behaviour of an integer instruction on these operands, whether or not its result is
/// used: a divisor that is 0 or undefined, a division that overflows, an undefined float converted to
/// an integer.
fn faulty(ar: &Ar, o: u16, a: &[V], bits: u32) -> R<Option<&'static str>> {
    use op::*;
    let opaque = |s: S| if let S::U(u) | S::F(E::U(u)) = s { ar.behind_opaque(u) } else { None };
    let signed = matches!(o, S_DIV | S_REM | S_MOD);
    if matches!(o, CONVERT_F_TO_U | CONVERT_F_TO_S) {
        if let Some(t) = comps(&a[0])?.into_iter().find_map(opaque) {
            return unk(format!("a conversion to an integer of what the tool does not compute: {t}"));
        }
        return Ok(comps(&a[0])?.iter().any(|x| matches!(x, S::U(_) | S::F(E::U(_)))).then_some("conversion of an undefined value"));
    }
    if !signed && !matches!(o, U_DIV | U_MOD) {
        return Ok(None);
    }
    for (x, y) in comps(&a[0])?.into_iter().zip(comps(&a[1])?) {
        match (x, y) {
            (_, S::I(0)) => return Ok(Some("division by 0")),
            _ if opaque(x).or(opaque(y)).is_some() => {
                return unk(format!("a division of what the tool does not compute: {}", opaque(x).or(opaque(y)).unwrap()));
            }
            (_, S::U(_)) => return Ok(Some("division by an undefined value")),
            (S::I(x), S::I(0xffff_ffff)) if signed && x == (i32::MIN >> (32 - bits)) as u32 => return Ok(Some("a signed division that overflows")),
            (S::U(_), S::I(0xffff_ffff)) if signed => return Ok(Some("a signed division that overflows")),
            (_, S::I(_)) => {}
            _ => return unk(format!("{} by an integer that depends on data", name(o))),
        }
    }
    Ok(None)
}
/// What a value is opaque because of that comes from a tensor, with `Iface::blind`.
pub const BLIND: &str = "tensor data, which --no-values leaves out";

/// Operations that have a result, if an undefined one, for all operands: SPIR-V does not give any of them undefined
/// behaviour. (It does to divisions by 0 and to floats too large for the integer they are converted to.)
fn harmless(o: u16) -> bool {
    use op::*;
    matches!(o, CONVERT_S_TO_F..=F_CONVERT | BITCAST | 126..=133 | F_DIV | 142 | DOT | 154..=191 | 194..=205)
}
/// Integer arithmetic. Where Vulkan and SPIR-V say less than `int_bin` computes:
/// - OpSRem and OpSMod with a negative operand are poison without the feature maintenance8 ("Precision
///   and Operation of SPIR-V Instructions"), which the tool does not assume;
/// - for OpSDiv the specification does not say in which direction an inexact quotient is rounded; with
///   two positive operands it is taken as the quotient OpUDiv gives.
/// - on data the three signed divisions are not supported.
fn int2(ar: &mut Ar, o: u16, x: S, y: S) -> R<S> {
    if (x.is_data() || y.is_data()) && matches!(o, op::S_REM | op::S_MOD | op::S_DIV) {
        return unk(format!("{} on an integer that depends on data", name(o)));
    }
    if let (S::U(u), S::I(0)) | (S::I(0), S::U(u)) = (x, y) {
        // tensor data has some value (`Iface::blind`), so no bit of it is left
        if o == op::BITWISE_AND && ar.behind_opaque(u) == Some(BLIND) {
            return Ok(S::I(0));
        }
    }
    if let (S::I(a), S::I(b)) = (x, y) {
        let negative = a as i32 | b as i32;
        if matches!(o, op::S_REM | op::S_MOD) && negative < 0 {
            return Ok(S::U(ar.undefined(&format!("{} of {} and {} (a negative operand, without maintenance8)", name(o), a as i32, b as i32))));
        }
        if o == op::S_DIV && negative < 0 && b != 0 && (a as i32).wrapping_rem(b as i32) != 0 {
            return unk(format!("the rounding of the OpSDiv {} / {}, which SPIR-V leaves open: divide numbers that are not negative", a as i32, b as i32));
        }
    }
    ar.int(o, x, y)
}
fn icmp(ar: &mut Ar, o: u16, x: S, y: S) -> R<S> {
    use op::*;
    Ok(match (x, y) {
        (S::U(_), _) => x,
        (_, S::U(_)) => y,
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
        (x, y) if x.is_data() || y.is_data() => return unk("comparison of integers that depend on data"),
        _ => {
            let (x, y) = (ar.sym(x)?, ar.sym(y)?);
            S::SB(ar.f.node(Op::ICmp(o), [x, y, crate::spec::sym::S::I(0)]))
        }
    })
}
fn select(ar: &mut Ar, c: &V, a: &V, b: &V) -> R<V> {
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

/// Rows, columns, use, element bits, whether the elements are integers, and whether these have a sign.
type CoopTy = (u32, u32, u32, u32, bool, bool);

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
    /// before an operation over the subgroup
    Group(usize),
    Barrier(usize),
    Done,
}

struct Inv {
    regs: Vec<V>,
    /// how the values in `regs` came about, on the way that this invocation took (`Machine::made`)
    made: Vec<Made>,
    /// the same for each slot of `mem`; what no instruction wrote is a constant or undefined
    mem_made: Vec<Made>,
    mem: Vec<V>,
    frames: Vec<Frame>,
    pc: usize,
    cur: Id,
    prev: Id,
    trail: Trail,
    st: Status,
    lid: u32,
    sg: u32,
    sg_lid: u32,
    /// the instruction whose matrix operands were just put together (`Machine::join`)
    joined: usize,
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
}

#[derive(Clone, Copy)]
struct Acc {
    agent: u32,
    pc: u32,
    iv: u32,
}
const NOBODY: Acc = Acc { agent: u32::MAX, pc: 0, iv: 0 };

/// The accesses of one shared scalar: the last write, and reads of up to two different agents.
#[derive(Clone, Copy)]
struct Cell {
    epoch: u32,
    w: Acc,
    r: [Acc; 2],
    /// a barrier orders the write before the access that is looked at
    w_old: bool,
}
const EMPTY: Cell = Cell { epoch: 0, w: NOBODY, r: [NOBODY; 2], w_old: false };

impl Cell {
    fn conflict(&self, agent: u32, write: bool) -> Option<(Acc, bool)> {
        let other = |a: &Acc| a.agent != u32::MAX && a.agent != agent;
        if !self.w_old && other(&self.w) {
            return Some((self.w, true));
        }
        if write {
            return self.r.iter().find(|a| other(a)).map(|a| (*a, false));
        }
        None
    }
    fn record(&mut self, a: Acc, write: bool) {
        if write {
            self.w = a;
        } else if self.r[0].agent == u32::MAX || self.r[0].agent == a.agent {
            self.r[0] = a;
        } else if self.r[1].agent == u32::MAX || self.r[1].agent == a.agent {
            self.r[1] = a;
        }
    }
}

/// An element written to the output: y[at / N][at % N]. From M * N on: the padding of the rows, one row after the
/// other.
pub struct OutWrite {
    pub at: u64,
    pub val: E,
    /// an invocation, or 1 << 31 | a subgroup (cooperative store)
    pub who: u32,
}
/// A 32-bit word written to another resource (its binding).
pub struct BufWrite {
    pub b: u32,
    pub at: u64,
    pub val: S,
    pub lid: u32,
}

/// The builtins of a dispatch besides the ids.
#[derive(Clone, Copy)]
pub struct Dispatch {
    pub groups: [u32; 3],
    /// None: the question does not say, so nothing may depend on it
    pub sg_size: Option<u32>,
    pub numbering: Numbering,
    /// Bytes past the end of each storage buffer that its length (OpArrayLength) includes. Nothing may be there,
    /// so an access is a fault all the same.
    pub spare: u64,
    pub elems: Elems,
}

/// Which elements of a cooperative matrix an invocation holds, of n invocations and l elements each. Vulkan leaves it to the
/// device, and a shader has to be right for every way; these two are run.
#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub enum Elems {
    /// element i of invocation s is s * l + i, row by row
    #[default]
    Rows,
    /// the same in a shuffled matrix
    Scattered,
}

/// Which invocations form a subgroup, and their order in it. Vulkan promises no relation between
/// LocalInvocationIndex and SubgroupId or SubgroupLocalInvocationId (full subgroups only fix how many
/// invocations each has), so a shader must be right for every numbering. These three are run.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Numbering {
    /// subgroup index / size, invocation index % size: what drivers usually do
    Consecutive,
    /// subgroup index % number, invocation index / number
    Interleaved,
    /// a fixed permutation of the indices, then consecutive
    Shuffled,
}
impl Numbering {
    pub const ALL: [Numbering; 3] = [Numbering::Consecutive, Numbering::Interleaved, Numbering::Shuffled];
    pub fn name(self) -> &'static str {
        match self {
            Numbering::Consecutive => "consecutive",
            Numbering::Interleaved => "interleaved",
            Numbering::Shuffled => "shuffled",
        }
    }
    /// (subgroup, invocation in it) of each of the n invocations.
    fn of(self, n: u32, size: u32) -> Vec<(u32, u32)> {
        let mut at: Vec<u32> = (0..n).collect();
        if self == Numbering::Shuffled {
            // splitmix64 of the index as the key
            at.sort_by_key(|i| {
                let mut h = (*i as u64 + 1).wrapping_mul(0x9e37_79b9_7f4a_7c15);
                h = (h ^ h >> 30).wrapping_mul(0xbf58_476d_1ce4_e5b9);
                h = (h ^ h >> 27).wrapping_mul(0x94d0_49bb_1331_11eb);
                h ^ h >> 31
            });
        }
        let groups = n / size;
        at.into_iter().map(|p| if self == Numbering::Interleaved { (p % groups, p / groups) } else { (p / size, p % size) }).collect()
    }
}

pub struct Machine<'p, 'm> {
    pub p: &'p Prog<'m>,
    pub io: &'p Iface<'p>,
    pub d: Dispatch,
    pub ar: Ar,
    invs: Vec<Inv>,
    /// the invocations of each subgroup in their order
    lanes: Vec<Vec<usize>>,
    /// the size of a subgroup
    size: u32,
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
    /// the barriers passed that do not order shared memory (instructions)
    partial: Vec<usize>,
    /// the last interval in which an OpMemoryBarrier was executed
    membar_iv: Option<u32>,
    /// the first interval after the last barrier that orders the shared accesses of each subgroup among
    /// themselves; 0 without one
    fence: u32,
    /// why the answer is UNKNOWN unless a violation is found (accesses of unclear order)
    pub maybe: Option<String>,
    /// An instruction for all that they may not execute together. The run goes on as if they did: a fault it
    /// finds is one, because the other case is undefined. Without a fault the answer is UNKNOWN.
    pub apart: Option<String>,
    /// likewise: an integer that may be infinite as a 16-bit float, float steps that may be rearranged
    pub range: Option<String>,
    /// Likewise, a doubt about the precision of tensor data alone: no address, branch or integer depends on it.
    pub soft: Option<String>,
    /// the operations that the tool did not compute (`Machine::opaque`), of any work group so far
    pub opaque: BTreeSet<String>,
    /// tensor data was added or multiplied in fp16, and `Iface::fp16_sums` allows it (in any work group so far)
    pub halved: bool,
    pub wg: [u32; 3],
    pub out: Vec<OutWrite>,
    pub buf: Vec<BufWrite>,
    pub viol: Vec<Violation>,
    pub raced: bool,
    /// an invocation returned while others waited at a control barrier
    pub returned: Option<String>,
    pub steps: u64,
    /// the instructions that some invocation of some work group so far has executed (OpPhi: not noted)
    pub seen: Vec<bool>,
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
                        // outputs are storage images of format Rgba16f / Rgba32i, the others are sampled
                        (Some((_, _, k, ext)), T::Image { int, dim, sampled: s, fmt, plain: true }) => {
                            let want = match k {
                                Img::Out => !sampled && *s == 2 && *fmt == 2 && !*int,
                                Img::OutWords => !sampled && *s == 2 && *fmt == 21 && *int,
                                Img::Input | Img::Sx => sampled && *s == 1 && !*int,
                                Img::Zp { int: i } => sampled && *s == 1 && *int == *i,
                                Img::Words(_) => sampled && *s == 1 && *int,
                                Img::Halves(_) | Img::Unused => sampled && *s == 1 && !*int,
                                Img::OutHalves => !sampled && *s == 2 && *fmt == 2 && !*int,
                            };
                            *dim + 1 == ext.len() as u32 && want
                        }
                        _ => false,
                    }
                }
                sc::UNIFORM => io.ubos.iter().any(|x| x.0 == b),
                sc::STORAGE_BUFFER => io.bufs.iter().any(|x| x.0 == b),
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
                    if let Some(i) = p.subgroup_use()? {
                        return unk(format!("{i} depends on subgroups, and the work-group size in x, {}, is not a multiple of the subgroup size {s}", p.local[0]));
                    }
                }
                s
            }
            None => {
                if let Some(i) = p.subgroup_use()? {
                    return unk(format!("{i} depends on subgroups, and the subgroup size of this dispatch is not known"));
                }
                1
            }
        };
        let place = d.numbering.of(n, sg_size);
        let mut lanes = vec![vec![0; sg_size as usize]; (n / sg_size) as usize];
        place.iter().enumerate().for_each(|(k, (sg, at))| lanes[*sg as usize][*at as usize] = k);
        Ok(Machine {
            p,
            io,
            d,
            ar: Ar::default(),
            invs: (0..n)
                .map(|lid| Inv {
                    regs: vec![V::None; p.consts.len()],
                    made: if p.follow { p.made.clone() } else { vec![] },
                    mem_made: vec![Made::Bits; if p.follow { p.priv_slots } else { 0 }],
                    mem: vec![V::None; p.priv_slots],
                    frames: vec![],
                    pc: 0,
                    cur: 0,
                    prev: 0,
                    trail: Trail::default(),
                    st: Status::Run,
                    lid,
                    sg: place[lid as usize].0,
                    sg_lid: place[lid as usize].1,
                    joined: usize::MAX,
                    inputs: [[0; 3]; 9],
                    coop: [0; 2],
                })
                .collect(),
            lanes,
            size: sg_size,
            shared: vec![S::U(0); p.shared_slots],
            cells: vec![EMPTY; p.shared_slots],
            ever: vec![EMPTY; if p.has_weak { p.shared_slots } else { 0 }],
            weakc: vec![EMPTY; if p.has_weak { p.shared_slots } else { 0 }],
            coop: (0..n / sg_size).map(|_| [vec![], vec![]]).collect(),
            lists: HashMap::new(),
            coop_n: vec![0; (n / sg_size) as usize],
            iv: 0,
            epoch: 1,
            partial: vec![],
            membar_iv: None,
            fence: 0,
            maybe: None,
            apart: None,
            range: None,
            soft: None,
            opaque: BTreeSet::new(),
            halved: false,
            wg: [0; 3],
            out: vec![],
            buf: vec![],
            viol: vec![],
            raced: false,
            returned: None,
            steps: 0,
            seen: vec![false; p.m.insts.len()],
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
        self.ar.clear();
        self.out.clear();
        self.buf.clear();
        self.raced = false;
        self.returned = None;
        self.steps = 0;
        self.iv = 0;
        self.epoch = 1;
        self.partial.clear();
        self.membar_iv = None;
        self.fence = 0;
        self.maybe = None;
        self.apart = None;
        self.range = None;
        self.soft = None;
        let u = self.ar.undefined("shared memory that no invocation wrote");
        self.shared.fill(S::U(u));
        for c in [&mut self.cells, &mut self.ever, &mut self.weakc] {
            c.fill(EMPTY);
        }
        self.coop.iter_mut().flatten().for_each(|c| c.clear());
        self.lists.clear();
        self.coop_n.fill(0);
        let f = p.m.entry_function();
        let start = p.func[&f];
        let undef = self.ar.undefined("a variable that was not written");
        let l = p.local;
        let nsg = self.coop.len() as u32;
        let sg_size = self.invs.len() as u32 / nsg;
        for k in 0..self.invs.len() {
            let inv = &mut self.invs[k];
            inv.regs.fill(V::None);
            if p.follow {
                inv.mem_made.fill(Made::Bits);
                inv.made.copy_from_slice(&p.made);
            }
            inv.mem.fill(V::S(S::U(undef)));
            inv.frames.clear();
            inv.trail.clear();
            inv.coop = [0; 2];
            inv.st = Status::Run;
            inv.joined = usize::MAX;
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
                [inv.sg_lid, 0, 0],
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
            self.invs.iter_mut().filter(|i| i.st != Status::Done).for_each(|i| i.st = Status::Run);
            loop {
                for k in 0..self.invs.len() {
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
            let done = self.invs.iter().filter(|i| i.st == Status::Done).count();
            // Reported as UNKNOWN; the run goes on as if the barrier had worked, to find what is wrong anyway.
            // Once some have returned before the others, that is the fault, and there is nothing to compare.
            let uniform = self.returned.is_some() || (done > 0 && done < self.invs.len()) || self.converged();
            self.invs.iter_mut().for_each(|i| i.trail.log.clear());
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
                let t = format!(
                    "work group {:?}: invocation {} waits at {} while invocation {d} has returned ({done} of {} have)",
                    self.wg, self.invs[first].lid, self.at(b), self.invs.len()
                );
                self.returned.get_or_insert(t);
            }
            let path = path_of(&self.invs[first]);
            for k in 0..self.invs.len() {
                if self.invs[k].st == Status::Done {
                    continue;
                }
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
                self.apart.get_or_insert(t);
            }
            self.iv += 1;
            if class == Class::Full {
                self.epoch += 1;
            } else {
                if self.orders_subgroups(b)? {
                    self.fence = self.iv;
                }
                if !self.partial.contains(&b) {
                    self.partial.push(b);
                }
            }
        }
    }

    /// `rules::converged` for all invocations. Returns whether they are at one dynamic instance again;
    /// instructions that a subgroup did not provably execute together make the answer UNKNOWN (`apart`).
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
            self.apart.get_or_insert(t);
        }
        uniform
    }

    /// Executes the operation over the subgroup at which the invocations of one wait, for each subgroup, and lets them go
    /// on. Returns whether there was one; None: undefined behaviour, reported.
    ///
    /// The whole subgroup has to be there. SPIR-V defines the operations for a part of it too, those invocations that
    /// came the same way, but which these are at any place but the first of a branch is up to the device. Whether all of them
    /// provably came together is seen at the next barrier (`converged`), with the rest of the way.
    fn meet(&mut self) -> R<Option<bool>> {
        if !self.p.groups && !self.p.elements {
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
        if !groups::is(self.p.m.insts[pc].op) {
            self.join(of, pc)?;
            return Ok(Some(true));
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
                for (k, (v, made)) in of.iter().zip(vs) {
                    if self.p.relaxed[id as usize] {
                        self.thin(&v, pc)?;
                    }
                    let inv = &mut self.invs[*k];
                    inv.regs[id as usize] = v;
                    inv.made[id as usize] = made;
                    inv.pc = pc + 1;
                    inv.st = Status::Run;
                    inv.trail.log.push(Way::Tangled(pc as u32));
                }
            }
        }
        Ok(Some(true))
    }

    /// Before an instruction that uses whole matrices, in a module that takes some apart: a matrix whose elements the
    /// invocations `of` a subgroup wrote one by one is put together from what each holds.
    fn join(&mut self, of: &[usize], pc: usize) -> R<()> {
        let p = self.p;
        for x in p.matrices(&p.m.insts[pc]) {
            let t = p.type_of(x)?;
            let vs: Vec<V> = of.iter().map(|k| self.val(*k, x)).collect::<R<_>>()?;
            if !vs.iter().any(|v| matches!(v, V::Own(_))) {
                continue;
            }
            let ty = self.coop_ty(t)?;
            let mut el = vec![ZERO; (ty.0 * ty.1) as usize];
            for (k, v) in of.iter().zip(&vs) {
                let n = self.share(*k, t)?;
                for (i, e) in self.own(*k, v, t, n)?.iter().enumerate() {
                    el[self.place(*k, t, i as u32)? as usize] = *e;
                }
            }
            if !ty.4 {
                for e in &el {
                    floats::usable(&self.ar, &V::S(S::F(*e)), ty.3)?;
                }
            }
            let id = self.ar.elements(ty.0, ty.1, ty.4, el)?;
            for k in of {
                self.invs[*k].regs[x as usize] = V::Mat(id);
            }
        }
        for k in of {
            let inv = &mut self.invs[*k];
            (inv.joined, inv.pc, inv.st) = (pc, pc, Status::Run);
        }
        Ok(())
    }

    /// Elements of a cooperative matrix each invocation holds (OpCooperativeMatrixLengthKHR).
    fn share(&self, k: usize, t: Id) -> R<u32> {
        let ty = self.coop_ty(t)?;
        let (n, s) = (ty.0 * ty.1, self.size);
        if n % s != 0 {
            return unk("a cooperative matrix whose elements are not shared out evenly");
        }
        Ok(groups::share(n / s, self.invs[k].sg_lid, s, self.d.elems == Elems::Scattered))
    }
    /// The `n` elements of the matrix `m` of type `t` that invocation k holds.
    fn own(&self, k: usize, m: &V, t: Id, n: u32) -> R<Rc<[E]>> {
        Ok(match m {
            V::Own(e) => e.clone(),
            V::S(S::U(u)) => vec![E::U(*u); n as usize].into(),
            V::Mat(id) => {
                let mt = &self.ar.mats[*id as usize];
                let of = |i: u32| {
                    let e = self.place(k, t, i)?;
                    Ok(match &mt.m {
                        Mat::El(v) => v[e as usize],
                        Mat::Fill(e) => *e,
                        Mat::Vars(v) if v[e as usize][0] == 0 => E::A(v[e as usize][1]),
                        _ => E::M(*id, (e / mt.cols) as u16, (e % mt.cols) as u16),
                    })
                };
                (0..n).map(of).collect::<R<Vec<E>>>()?.into()
            }
            _ => return unk("an element of something that is not a cooperative matrix"),
        })
    }
    /// Row-major number of element `i` of the share of invocation k.
    fn place(&self, k: usize, t: Id, i: u32) -> R<u32> {
        let ty = self.coop_ty(t)?;
        let n = ty.0 * ty.1;
        let at = groups::place(n / self.size, self.invs[k].sg_lid, self.size, self.d.elems == Elems::Scattered, i);
        if self.d.elems == Elems::Rows {
            return Ok(at);
        }
        if n != 256 {
            return unk("a single element of a cooperative matrix of another size than 16 x 16");
        }
        // a permutation of the 8 bits that keeps neither rows nor columns nor an order in them
        let x = at * 167 + 91 & 0xff;
        let x = x ^ x >> 3;
        Ok(x * 109 + 58 & 0xff)
    }
    fn read_element(&mut self, k: usize, m: &V, t: Id, i: u32) -> R<S> {
        let n = self.share(k, t)?;
        if i >= n {
            let t = format!("invocation {}: element {i} of a cooperative matrix with {n} elements per invocation", self.invs[k].lid);
            self.violation(Kind::Bounds, t);
            return Ok(self.undef("an out-of-bounds read"));
        }
        let e = self.own(k, m, t, n)?[i as usize];
        Ok(if self.coop_ty(t)?.4 { self.ar.whole(e)? } else { S::F(e) })
    }
    fn write_element(&mut self, k: usize, m: &V, t: Id, i: u32, x: S) -> R<V> {
        let (n, ty) = (self.share(k, t)?, self.coop_ty(t)?);
        let mut els = self.own(k, m, t, n)?;
        if i >= n {
            let t = format!("invocation {}: element {i} of a cooperative matrix with {n} elements per invocation", self.invs[k].lid);
            self.violation(Kind::Bounds, t);
            return Ok(V::Own(els));
        }
        let e = if ty.4 { self.ar.to_float(x, !ty.5)? } else { fl(x)? };
        Rc::make_mut(&mut els)[i as usize] = e;
        Ok(V::Own(els))
    }

    /// The results of an operation for the invocations `of` a subgroup, in their order, and how they came about. Err: undefined
    /// behaviour.
    fn over_subgroup(&mut self, of: &[usize], pc: usize) -> R<Result<Vec<(V, Made)>, String>> {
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
        let mades: Vec<Made> = f.value.map_or(vec![], |x| of.iter().map(|k| self.made(*k, x)).collect());
        if let Some(x) = f.value {
            let t = p.type_of(x)?;
            for k in of {
                let v = self.val(*k, x)?;
                let v = self.spread(t, v)?;
                if p.relaxed[id as usize] {
                    self.thin(&v, pc)?;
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
                    V::S(S::U(u)) => {
                        self.not_opaque(u, "an operation over the subgroup")?;
                        groups::Arg::Undefined
                    }
                    _ => groups::Arg::Data,
                });
            }
        }
        if groups::moves(o) {
            let from = sure!(groups::sources(o, &by, cluster, size));
            let mut out = Vec::with_capacity(of.len());
            for x in from {
                out.push(match x {
                    Some(k) => (values[k as usize].clone(), mades[k as usize]),
                    None => {
                        let u = self.undef(&format!("the value that {} takes from an invocation that the subgroup does not have", self.at(pc)));
                        (self.spread(rt, V::S(u))?, Made::Bits)
                    }
                });
            }
            return Ok(Ok(out));
        }
        if groups::reduces(o) {
            let ranges = sure!(groups::folded(f.how.unwrap_or(u32::MAX), cluster, size));
            return match self.reduce(o, id, &ranges, &values, &mades, pc) {
                Err(Bad::Unknown(t)) => {
                    let v = self.opaque(rt, &t, pc)?;
                    Ok(Ok(vec![(v, Made::Product); of.len()]))
                }
                r => r.map(Ok),
            };
        }
        let all = |s: S| Ok(Ok(vec![(V::S(s), Made::Bits); of.len()]));
        match o {
            op::GROUP_NON_UNIFORM_ELECT => Ok(Ok((0..size).map(|k| (V::S(S::B(k == 0)), Made::Bits)).collect())),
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
                    floats::usable(&self.ar, v, 32)?;
                    for (x, y) in first.iter().zip(comps(v)?) {
                        r &= match (*x, y) {
                            (S::U(_), _) => return all(*x),
                            (_, S::U(_)) => return all(y),
                            (S::I(x), S::I(y)) => x == y,
                            (S::B(x), S::B(y)) => x == y,
                            (S::F(E::C(x)), S::F(E::C(y))) => f64::from_bits(x) == f64::from_bits(y),
                            _ => {
                                let v = self.opaque(rt, "a comparison over the subgroup of values that depend on data", pc)?;
                                return Ok(Ok(vec![(v, Made::Bits); of.len()]));
                            }
                        };
                    }
                }
                if matches!(first[0], S::F(_)) && mades.iter().any(|m| *m >= Made::Product) && self.range.is_none() {
                    self.range = Some(format!("{REARRANGED} ({})", self.at(pc)));
                }
                all(S::B(r))
            }
            op::GROUP_NON_UNIFORM_BALLOT => {
                let mut yes = Vec::with_capacity(of.len());
                for v in &values {
                    match one(v)? {
                        S::B(b) => yes.push(b),
                        S::U(u) => {
                            let v = self.spread(rt, V::S(S::U(u)))?;
                            return Ok(Ok(vec![(v, Made::Bits); of.len()]));
                        }
                        _ => return unk("a ballot on data"),
                    }
                }
                let v = V::C(groups::ballot(&yes).map(|x| V::S(S::I(x))).to_vec().into());
                Ok(Ok(vec![(v, Made::Bits); of.len()]))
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
                            S::U(u) => {
                                self.not_opaque(u, "an operation over the subgroup")?;
                                bad = Some(s);
                            }
                            _ => return unk("a ballot that depends on data"),
                        }
                    }
                    if o == op::GROUP_NON_UNIFORM_INVERSE_BALLOT {
                        if bad.is_some() || *first.get_or_insert(x) != x {
                            return Ok(Err("a ballot that is undefined or not the same in the whole subgroup".into()));
                        }
                    }
                    let r = sure!(groups::read(o, x, k as u32, size, by.get(k).copied(), f.how));
                    let s = match (bad, r) {
                        (Some(u), _) => u,
                        (_, groups::Out::I(x)) => S::I(x),
                        (_, groups::Out::B(b)) => S::B(b),
                        (_, groups::Out::Undefined(t)) => self.undef(t),
                    };
                    out.push((V::S(s), Made::Bits));
                }
                Ok(Ok(out))
            }
        }
    }

    /// A reduction or scan (instruction `o` with result `id`) of the values of a subgroup; `mades`: how each came about.
    ///
    /// Nothing states the order in which a device adds up. It does not matter for integers, and rounding of tensor data is not
    /// judged; what may depend on it, constants and what is computed in 16 bits, is looked at in `any_order`.
    fn reduce(&mut self, o: u16, id: Id, ranges: &[std::ops::Range<u32>], values: &[V], mades: &[Made], pc: usize) -> R<Vec<(V, Made)>> {
        use op::*;
        let p = self.p;
        let t = p.type_of(id)?;
        let width = match p.scalar(t)?.0 {
            T::Float(w) => Some(if p.relaxed[id as usize] { 16 } else { *w }),
            _ => None,
        };
        if let Some(w) = width {
            for r in groups::widest(ranges) {
                let r = r.start as usize..r.end as usize;
                self.any_order(o, &values[r.clone()], &mades[r], w, pc)?;
            }
        }
        let e = match (groups::identity(o, p.scalar(t)?.0.small().map_or(32, |x| x.0)), groups::identity_f(o)) {
            (_, Some(x)) => S::F(cst(x)),
            (Some(x), _) if matches!(p.scalar(t)?.0, T::Bool) => S::B(x != 0),
            (Some(x), _) => S::I(x),
            _ => return unk(name(o)),
        };
        let e = match p.ty(t)? {
            T::Vec(_, n) => V::C(vec![V::S(e); *n as usize].into()),
            _ => V::S(e),
        };
        // a small integer as the operation reads it, whatever the sign of its type
        let mut viewed = values.to_vec();
        if let Some((w, _)) = p.scalar(t)?.0.small() {
            let up = 32 - w;
            for v in &mut viewed {
                *v = lift1(v, &mut |x| {
                    Ok(match (x, o) {
                        (S::I(x), GROUP_NON_UNIFORM_S_MIN | GROUP_NON_UNIFORM_S_MAX) => S::I(((x << up) as i32 >> up) as u32),
                        (S::I(x), GROUP_NON_UNIFORM_U_MIN | GROUP_NON_UNIFORM_U_MAX) => S::I(x << up >> up),
                        _ => x,
                    })
                })?;
            }
        }
        let ar = &mut self.ar;
        let mut add = |x: S, y: S| -> R<S> {
            Ok(match o {
                GROUP_NON_UNIFORM_F_ADD => S::F(ar.f2(Op::Add, fl(x)?, fl(y)?)?),
                GROUP_NON_UNIFORM_F_MUL => S::F(ar.mul(fl(x)?, fl(y)?)?),
                GROUP_NON_UNIFORM_F_MIN => S::F(ar.f2(Op::Min, fl(x)?, fl(y)?)?),
                GROUP_NON_UNIFORM_F_MAX => S::F(ar.f2(Op::Max, fl(x)?, fl(y)?)?),
                GROUP_NON_UNIFORM_I_ADD => ar.int(I_ADD, x, y)?,
                GROUP_NON_UNIFORM_I_MUL => ar.int(I_MUL, x, y)?,
                GROUP_NON_UNIFORM_BITWISE_AND => ar.int(BITWISE_AND, x, y)?,
                GROUP_NON_UNIFORM_BITWISE_OR => ar.int(BITWISE_OR, x, y)?,
                GROUP_NON_UNIFORM_BITWISE_XOR => ar.int(BITWISE_XOR, x, y)?,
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
        let out = groups::fold(ranges, &viewed, &mut || Ok(e.clone()), &mut |x, y| lift2(x, y, &mut add))?;
        if let (Some(w), GROUP_NON_UNIFORM_F_ADD | GROUP_NON_UNIFORM_F_MUL) = (width, o) {
            for v in &out {
                if w == 16 {
                    self.half_range(v, pc);
                }
                representable(&self.ar, v, w)?;
            }
        }
        let most = mades.iter().fold(Made::Step, |m, x| if *x > m { *x } else { m });
        Ok(out
            .into_iter()
            .zip(ranges)
            .map(|(v, r)| {
                let plain = |k: u32| mades[k as usize] <= Made::Step && zeros(&values[k as usize]);
                let made = match o {
                    _ if width.is_none() => Made::Bits,
                    GROUP_NON_UNIFORM_F_ADD if r.clone().all(plain) => Made::Step,
                    GROUP_NON_UNIFORM_F_ADD | GROUP_NON_UNIFORM_F_MUL => if p.fixed[id as usize] { Made::Step } else { Made::Chain },
                    _ => most,
                };
                (v, made)
            })
            .collect())
    }

    /// The values of a float reduction whose order is open, in `width` bits.
    /// - Constants: every sum or product of some of them has to be exact, or a device may get another number.
    /// - Sums and products in 16 bits, as in `half_step`: whole numbers that stay small in every order, or a doubt.
    fn any_order(&mut self, o: u16, values: &[V], mades: &[Made], width: u32, pc: usize) -> R<()> {
        let mul = o == op::GROUP_NON_UNIFORM_F_MUL;
        let sums = mul || o == op::GROUP_NON_UNIFORM_F_ADD;
        let from = if o == op::GROUP_NON_UNIFORM_F_ADD { Made::Rounded } else { Made::Product };
        let all: Vec<Vec<S>> = values.iter().map(comps).collect::<R<_>>()?;
        for c in 0..all[0].len() {
            let es: Vec<E> = all.iter().map(|v| fl(v[c])).collect::<R<_>>()?;
            let v = V::C(es.iter().map(|e| V::S(S::F(*e))).collect());
            floats::usable(&self.ar, &v, width)?;
            let known: Vec<f64> = es.iter().filter_map(|e| if let E::C(b) = e { Some(f64::from_bits(*b)) } else { None }).collect();
            let hidden = es.iter().filter(|e| !matches!(e, E::C(_)) && self.ar.konst(**e)).count();
            if hidden > 0 && hidden + known.iter().filter(|x| **x != 0.0).count() > 1 {
                return unk("a reduction of several constants, one of them out of a matrix");
            }
            let chain = es.iter().zip(mades).any(|(e, m)| matches!(e, E::C(_)) && *m >= from);
            if known.len() > 1 && chain && self.range.is_none() {
                self.range = Some(format!("{REARRANGED} ({})", self.at(pc)));
            }
            if !sums {
                continue;
            }
            if !floats::any_order(&known, width, mul) {
                return unk(format!("a reduction of constants that is not exact in every order in {width} bits"));
            }
            if width == 16 {
                let one = cst(1.0);
                let es: Vec<E> = es.into_iter().filter(|e| if mul { *e != one } else { !floats::zero(*e) }).collect();
                if es.len() > 1 {
                    // the largest that a partial result can be
                    let sizes: Option<Vec<f64>> = es.iter().map(|e| self.ar.size(*e)).collect();
                    let most = sizes.map(|s| if mul { s.iter().map(|x| x.max(1.0)).product::<f64>() } else { s.iter().sum() });
                    if most.is_some_and(|m| m >= 65520.0) && self.range.is_none() {
                        self.range = Some(format!("an integer that may be too large for 16-bit floats ({})", self.at(pc)));
                    }
                    if most.is_none_or(|m| m > 2048.0) {
                        self.computed_in_half(pc);
                    }
                }
            }
        }
        Ok(())
    }

    fn barrier_class(&self, pc: usize) -> R<Class> {
        let w = &self.p.m.insts[pc].w;
        let (ex, mem, sem) = (self.p.k32(w[0])?, self.p.k32(w[1])?, self.p.k32(w[2])?);
        if ex != 2 {
            return Ok(Class::NotWorkgroup);
        }
        // at most one of Acquire, Release, AcquireRelease; storage classes, MakeAvailable, MakeVisible
        if sem & !0x6fce != 0 || (sem & 0xe).count_ones() > 1 {
            return unk(format!("{}: memory semantics {sem:#x}", self.at(pc)));
        }
        let acq_rel = sem & 0x8 != 0;
        Ok(if matches!(mem, 1 | 2 | 5) && acq_rel && sem & 0x100 != 0 { Class::Full } else { Class::NoOrder })
    }

    /// Whether a barrier of the subgroups orders the shared accesses before it and after it in each of them.
    /// Every invocation of the work group comes to it (`run_group`), so an interval ends for all.
    fn orders_subgroups(&self, pc: usize) -> R<bool> {
        let w = &self.p.m.insts[pc].w;
        let (ex, mem, sem) = (self.p.k32(w[0])?, self.p.k32(w[1])?, self.p.k32(w[2])?);
        let known = sem & !0x6fce == 0 && sem & 0xe == 0x8 && sem & 0x100 != 0;
        // (with accesses that are not made available and visible, `weakc` would have to know it too)
        Ok(ex == 3 && matches!(mem, 1 | 2 | 3 | 5) && known && !self.p.has_weak)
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
        let me = Acc { agent, pc: pc as u32, iv: self.iv };
        let c = &mut self.cells[slot as usize];
        if c.epoch != self.epoch {
            *c = Cell { epoch: self.epoch, ..EMPTY };
        }
        let mut c = *c;
        let mine = self.sg_of(agent);
        if self.fence > 0 {
            // reads of this subgroup before its last barrier come before all that it does from now on
            let old = |a: &Acc| a.agent != u32::MAX && a.iv < self.fence && self.sg_of(a.agent) == mine;
            c.r.iter_mut().filter(|a| old(a)).for_each(|a| *a = NOBODY);
            c.w_old = old(&c.w);
        }
        let mut hit = c.conflict(agent, write);
        // reads of two subgroups are kept rather than two of one, which a barrier may order before a write
        if !write && c.r.iter().all(|a| a.agent != u32::MAX && a.agent != agent) && self.sg_of(c.r[0].agent) == self.sg_of(c.r[1].agent) && self.sg_of(c.r[0].agent) != mine {
            c.r[1] = me;
        }
        c.record(me, write);
        c.w_old = false;
        self.cells[slot as usize] = c;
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
                hit = if self.p.weak[pc] { self.ever[s].conflict(agent, write) } else { self.weakc[s].conflict(agent, write) };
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
            self.ever[s].record(me, write);
            if self.p.weak[pc] {
                self.weakc[s].record(me, write);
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

    /// Leaves of a type with explicit layout: (byte offset, type).
    fn leaves(&self, t: Id, at: u64, out: &mut Vec<(u64, Id)>) -> R<()> {
        let p = self.p;
        match p.ty(t)? {
            T::Int | T::Float(_) | T::Byte | T::UByte | T::Short | T::UShort => out.push((at, t)),
            T::Vec(e, n) => {
                let sz = p.ty(*e)?.bytes();
                for k in 0..*n as u64 {
                    out.push((at + k * sz, *e));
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

    fn undef(&mut self, why: &str) -> S {
        S::U(self.ar.undefined(why))
    }

    /// A value of a tensor with `Iface::blind`.
    fn data(&mut self) -> S {
        S::U(self.ar.opaque(BLIND))
    }
    /// Whether a value of `what` is really undefined, and not only opaque.
    fn not_opaque(&self, u: u32, what: &str) -> R<()> {
        match self.ar.behind_opaque(u) {
            Some(t) => unk(format!("{what} that depends on what the tool does not compute: {t}")),
            None => Ok(()),
        }
    }
    /// The result, of type `t`, of an instruction that has one for every operand and does nothing else, where the tool
    /// has no value for it (`why`): opaque. The run goes on.
    fn opaque(&mut self, t: Id, why: &str, pc: usize) -> R<V> {
        let why = format!("{why} ({})", self.at(pc));
        let u = self.ar.opaque(&why);
        self.opaque.insert(why);
        if self.p.is_matrix(t) {
            let ty = self.coop_ty(t)?;
            return Ok(V::Mat(self.ar.mat(ty.0, ty.1, ty.4, Mat::Fill(E::U(u)))?));
        }
        self.spread(t, V::S(S::U(u)))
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
                let v = groups::mask(p.m.builtin(q.var).unwrap(), self.invs[k].sg_lid, self.lanes[0].len() as u32);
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
                    let m = self.invs[k].mem[q.off as usize].clone();
                    return Ok(V::S(self.read_element(k, &m, q.mat, i)?));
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
                let mut o = q.off as usize;
                self.gather(q.ty, &mut |_| {
                    o += 1;
                    Ok(V::S(self.shared[o - 1]))
                })
            }
            sc::UNIFORM | sc::PUSH_CONSTANT | sc::STORAGE_BUFFER => {
                let mut ls = Vec::new();
                self.leaves(q.ty, q.off, &mut ls)?;
                let mut vals = Vec::with_capacity(ls.len());
                for (at, t) in ls {
                    vals.push(self.load_leaf(k, q, at, p.ty(t)?, pc)?);
                }
                let mut it = vals.into_iter();
                self.gather(q.ty, &mut |_| Ok(V::S(it.next().unwrap())))
            }
            s => unk(format!("load from storage class {s}")),
        }
    }

    /// The scalar of type `t` at byte `at` of the block `q` points into. The bits are those of the buffer, whatever it holds.
    fn load_leaf(&mut self, k: usize, q: &Ptr, at: u64, t: &T, pc: usize) -> R<S> {
        let p = self.p;
        let io = self.io;
        let bytes = t.bytes();
        if at % bytes != 0 {
            return unk("a misaligned buffer access");
        }
        let (what, w): (&str, S) = if q.sc == sc::STORAGE_BUFFER {
            let b = p.m.binding(q.var).unwrap();
            let (_, nm, buf, len) = io.bufs.iter().find(|x| x.0 == b).unwrap();
            let sh = &io.s;
            if io.blind && !buf.written() && !matches!(buf, Buf::Bias) {
                let past = at / buf.element() >= *len || (at + bytes - 1) / buf.element() >= *len;
                if !past {
                    return Ok(self.data());
                }
            }
            let f16s = |ar: &mut Ar, i: u64| -> Option<E> {
                if i >= *len {
                    return None;
                }
                let two = |w: u64| ((i / w) as u32, (i % w) as u32);
                Some(E::A(match buf {
                    Buf::Input => {
                        let (m, k) = two(row(sh.k));
                        if k >= sh.k {
                            return Some(E::U(ar.undefined("the padding of a row of the input")));
                        }
                        var(X, m, k)
                    }
                    Buf::Source => var(FW, two(sh.k as u64).0, two(sh.k as u64).1),
                    Buf::Halves(v) => match v[i as usize] {
                        Some(e) => return Some(e),
                        None => return Some(E::U(ar.undefined(&format!("an element of {nm} that no shader wrote")))),
                    },
                    _ => var(SC, two(sh.n as u64).0, two(sh.n as u64).1),
                }))
            };
            match buf {
                Buf::Out | Buf::OutWords | Buf::OutHalves => return unk(format!("a read of {nm}, an output of the shader")),
                Buf::Bias => return unk(format!("{} reads {nm}, which this layer does not have: the host binds a tensor of one element", self.at(pc))),
                Buf::Input | Buf::Scales | Buf::Source | Buf::Halves(_) => {
                    if bytes < 4 {
                        match f16s(&mut self.ar, at / 2) {
                            Some(e) if matches!(t, T::Float(_)) => return Ok(S::F(e)),
                            Some(e) => {
                                let (w, (bits, signed)) = (self.ar.pair(e, ZERO)?, t.small().unwrap());
                                return if bits == 16 { self.ar.narrow(w, 16, signed) } else { self.ar.byte_of(w, at as u32 % 2, signed) };
                            }
                            None => (nm, S::U(u32::MAX)),
                        }
                    } else {
                        match (f16s(&mut self.ar, at / 2), f16s(&mut self.ar, at / 2 + 1)) {
                            (Some(a), Some(b)) => (nm, self.ar.pair(a, b)?),
                            _ => (nm, S::U(u32::MAX)),
                        }
                    }
                }
                _ if at / 4 >= *len => (nm, S::U(u32::MAX)),
                Buf::Weight => {
                    // nibbles by the storage rule of the definition: the word holds bytes 4i .. 4i+3
                    let row = (sh.k / 2) as u64;
                    let v = [0, 1, 2, 3, 4, 5, 6, 7u32].map(|h| {
                        let at = at & !3;
                        let byte = at + (h / 2) as u64;
                        let (n, k) = ((byte / row) as u32, (byte % row) as u32 * 2 + h % 2);
                        assert_eq!(def::weight_at(sh, n, k), (byte, 4 * (h % 2)));
                        var(Q, n, k)
                    });
                    (nm, self.ar.nibbles(v)?)
                }
                Buf::WeightSums => {
                    let i = at / 4;
                    let (g, n) = ((i / sh.n as u64) as u32, (i % sh.n as u64) as u32);
                    let w = mk_lin(0, def::group(sh, g).map(|k| (var(Q, n, k), 1)).collect())?;
                    (nm, self.ar.word(w))
                }
                Buf::Words(v) => (nm, self.stored(v, at / 4, nm)),
            }
        } else {
            let (nm, words) = if q.sc == sc::PUSH_CONSTANT {
                ("push constants", &io.push)
            } else {
                let b = p.m.binding(q.var).unwrap();
                let u = io.ubos.iter().find(|x| x.0 == b).unwrap();
                (u.1, &u.2)
            };
            (nm, words.get(at as usize / 4).copied().unwrap_or(S::U(u32::MAX)))
        };
        if w == S::U(u32::MAX) {
            let t = format!("invocation {}: {} reads {what} at byte {at}, past its end", self.invs[k].lid, self.at(pc));
            self.violation(Kind::Bounds, t);
            let u = self.undef("an out-of-bounds read");
            return Ok(u);
        }
        Ok(match (t, t.small()) {
            (T::Float(32), _) => S::F(self.ar.of_bits32(w)?),
            (T::Float(_), _) => S::F(self.ar.half(w, (at / 2 % 2) as u8)?),
            (_, Some((8, signed))) => self.ar.byte_of(w, (at % 4) as u32, signed)?,
            (_, Some((_, signed))) => self.ar.half_of(w, (at / 2 % 2) as u32, signed)?,
            _ => w,
        })
    }

    /// Word i of what an earlier shader wrote.
    fn stored(&mut self, v: &[Option<Word>], i: u64, nm: &str) -> S {
        match &v[i as usize] {
            Some(w) => self.ar.word(w.clone()),
            None => self.undef(&format!("a word of {nm} that no shader wrote")),
        }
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
                    let m = std::mem::replace(&mut self.invs[k].mem[q.off as usize], V::None);
                    let m = self.write_element(k, &m, q.mat, i, one(v)?)?;
                    self.invs[k].mem[q.off as usize] = m;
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
                let (_, nm, buf, len) = self.io.bufs.iter().find(|x| x.0 == b).unwrap();
                if !matches!(buf, Buf::Out | Buf::OutWords | Buf::OutHalves) {
                    let t = format!("invocation {}: {} writes {nm}, which is not an output", self.invs[k].lid, self.at(pc));
                    self.violation(Kind::Ownership, t);
                    return Ok(());
                }
                let sz = if matches!(buf, Buf::OutWords) { 4 } else { 2 };
                let (mut ls, mut vals) = (Vec::new(), Vec::new());
                self.leaves(q.ty, q.off, &mut ls)?;
                self.flat(q.ty, v, &mut vals)?;
                let who = self.invs[k].lid;
                for ((at, t), v) in ls.into_iter().zip(vals) {
                    // what each element of the buffer gets: two f16 out of a word
                    let t = p.ty(t)?;
                    let els = match (buf, t) {
                        (Buf::OutWords, T::Int) | (Buf::Out | Buf::OutHalves, T::Float(16)) => vec![v],
                        (Buf::Out | Buf::OutHalves, T::Short | T::UShort) => vec![S::F(self.ar.half(v, 0)?)],
                        (Buf::Out | Buf::OutHalves, T::Int | T::Float(32)) => {
                            let w = self.word(v)?;
                            vec![S::F(self.ar.half(w, 0)?), S::F(self.ar.half(w, 1)?)]
                        }
                        _ => return unk(format!("a store to {nm} with another type")),
                    };
                    if at % t.bytes() != 0 {
                        return unk(format!("a store to {nm} with another alignment"));
                    }
                    for (i, v) in (at / sz..).zip(els) {
                        if i >= *len {
                            let t = format!("invocation {who}: {} writes {nm} at element {i}, past its end ({len})", self.at(pc));
                            self.violation(Kind::Bounds, t);
                        } else if matches!(buf, Buf::Out) {
                            self.output(i, fl(v)?, who);
                        } else {
                            self.buf.push(BufWrite { b, at: i, val: v, lid: who });
                        }
                    }
                }
                Ok(())
            }
            s => unk(format!("store to storage class {s}")),
        }
    }

    /// The output buffer gets `val` at scalar `at`. The value does not matter in the padding of a row, but who
    /// writes it does.
    fn output(&mut self, at: u64, val: E, who: u32) {
        let (n, all) = (self.io.s.n as u64, row(self.io.s.n));
        let (m, c) = (at / all, at % all);
        let at = if c < n { m * n + c } else { self.io.s.m as u64 * n + m * (all - n) + c - n };
        self.out.push(OutWrite { at, val, who });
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
                out.push(*s);
                Ok(())
            }
            V::C(xs) => {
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
                // an index is read with a sign, whatever its type
                V::S(S::I(i)) if matches!(p.scalar(p.type_of(*id)?)?.0.small(), Some((bits, false)) if i >> (bits - 1) != 0) => {
                    return unk("an index in a small unsigned type with its top bit set, which is read as a negative one");
                }
                V::S(S::I(i)) => i,
                V::S(S::U(u)) => {
                    self.not_opaque(u, "an address")?;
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
                let (_, _, buf, len) = self.io.bufs.iter().find(|x| x.0 == b).unwrap();
                let size = buf.element();
                if q.off + (i + 1) * *s as u64 > size * len {
                    let t = format!("{}: index {i} is past the end of {}", self.at(pc), p.var_name(q.var));
                    self.maybe.get_or_insert(t);
                }
            }
            if bytes {
                q.off += i * match p.ty(q.ty)? {
                    T::RtArr(_, s) if *s > 0 => *s as u64,
                    T::Vec(e, _) => p.ty(*e)?.bytes(),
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

    fn val(&mut self, k: usize, id: Id) -> R<V> {
        let p = self.p;
        match &p.consts[id as usize] {
            V::None => {}
            V::S(s) => {
                if !p.coop_const.is_empty() {
                    if let Some((rows, cols, int)) = p.coop_const.get(&id) {
                        return Ok(V::Mat(self.fill(*rows, *cols, *int, *s)?));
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
                    return Ok(V::P(Ptr { sc: s, var: id, off: at, ty: t, lim: at + n, el: None, mat: 0, bad: false }));
                }
                unk(format!("%{id} is used before it is defined"))
            }
            v => Ok(v.clone()),
        }
    }

    /// How the value of an id came about in invocation k. With operations over the subgroup, many invocations have a 0
    /// in place of data, and what counts is where that 0 is from. Without them: anywhere in the module (`Prog::made`).
    fn made(&self, k: usize, id: Id) -> Made {
        if self.p.follow { self.invs[k].made[id as usize] } else { self.p.made[id as usize] }
    }
    /// Whether the value is a zero, and nothing but zeros went into it: it stays 0 however steps are rearranged.
    fn plain_zero(&mut self, k: usize, id: Id) -> R<bool> {
        Ok(self.made(k, id) <= Made::Step && zeros(&self.val(k, id)?))
    }
    /// `made` for the result `v` of an instruction that invocation k has executed.
    fn trace(&mut self, k: usize, i: &Inst, v: &V) -> R<Made> {
        use op::*;
        let w = &i.w;
        let m = match (i.op, zeros(v)) {
            (F_ADD | F_SUB, true) if self.plain_zero(k, w[2])? && self.plain_zero(k, w[3])? => Made::Step,
            (F_MUL | VECTOR_TIMES_SCALAR, true) if self.plain_zero(k, w[2])? || self.plain_zero(k, w[3])? => Made::Step,
            // x * y + z
            (EXT_INST, true) if w[3] == 50 && self.plain_zero(k, w[6])? && (self.plain_zero(k, w[4])? || self.plain_zero(k, w[5])?) => Made::Step,
            (LOAD, _) => match self.ptr(k, w[2])? {
                q if matches!(q.sc, sc::FUNCTION | sc::PRIVATE) => {
                    let n = self.p.slots(q.ty)?;
                    self.invs[k].mem_made[q.off as usize..(q.off + n) as usize].iter().fold(Made::Bits, |a, b| if *b > a { *b } else { a })
                }
                _ => self.p.how_from(i, &|x| self.made(k, x)),
            },
            (SELECT, _) => match self.val(k, w[2])? {
                V::S(S::B(c)) => self.made(k, w[if c { 3 } else { 4 }]),
                _ => self.p.how_from(i, &|x| self.made(k, x)),
            },
            _ => self.p.how_from(i, &|x| self.made(k, x)),
        };
        Ok(m)
    }

    /// A matrix with all elements equal to a scalar.
    fn fill(&mut self, rows: u32, cols: u32, int: bool, s: S) -> R<u32> {
        let e = match s {
            S::F(e) => e,
            s => self.ar.to_float(s, false)?,
        };
        self.ar.mat(rows, cols, int, Mat::Fill(e))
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
                self.thin(&v, pc)?;
            }
            news.push((i.w[1], v, self.made(k, c[0])));
            self.invs[k].pc += 1;
        }
        for (id, v, made) in news {
            self.invs[k].regs[id as usize] = v;
            if self.p.follow {
                self.invs[k].made[id as usize] = made;
            }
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
        self.coop[inv.sg as usize][stream].push(CoopRec { pc, path, ops, res });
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
            op::LOAD | op::COPY_OBJECT | op::COMPOSITE_EXTRACT => &w[2..3],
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
                let t = &self.ar.mats[*x as usize];
                let (rows, cols, int) = (t.rows, t.cols, t.bound.is_some());
                let id = self.ar.mat(rows, cols, int, Mat::Copy(*x))?;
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

    fn coop_ty(&self, t: Id) -> R<CoopTy> {
        match self.p.ty(t)? {
            T::Coop { comp, rows, cols, usage } => {
                let t = self.p.ty(*comp)?;
                Ok((*rows, *cols, *usage, t.bytes() as u32 * 8, !matches!(t, T::Float(_)), self.p.has_sign(*comp)))
            }
            _ => unk("not a cooperative-matrix type"),
        }
    }

    /// The shared scalars (slot, f16 half) of the elements of a cooperative load or store,
    /// row-major: element (r, c) is element c of the row that starts `stride` pointees after
    /// the previous one (column-major: with r and c exchanged).
    fn coop_slots(&mut self, k: usize, pc: usize, q: &Ptr, layout: u32, stride: u32, t: CoopTy) -> R<Option<Vec<(u64, u8)>>> {
        let p = self.p;
        if q.sc != sc::WORKGROUP {
            return unk("a cooperative-matrix access outside shared memory");
        }
        if layout > 1 {
            return unk(format!("cooperative-matrix layout {layout}"));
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
            T::Bool => return unk("a cooperative-matrix access to booleans"),
            t => t.bytes() as u32 * 8,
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
        self.aligned(k, pc, q, row, (q.off - p.var_at[&q.var].0) * sw as u64 / 8, step * sw as u64 / 8);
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

    /// VUID-RuntimeSpirv-OpCooperativeMatrixLoadKHR-08986: pointer (`at` bytes into its variable) and
    /// stride (`by` bytes) are multiples of the lesser of 16 and the bytes of a `row`.
    fn aligned(&mut self, k: usize, pc: usize, q: &Ptr, row: u64, at: u64, by: u64) {
        let need = row.min(16);
        if (at % need != 0 || by % need != 0) && !self.viol.iter().any(|v| v.kind == Kind::Align) {
            let t = format!(
                "subgroup {}: {} at byte {at} of {} with a stride of {by} bytes; both must be multiples of {need}",
                self.invs[k].sg, self.at(pc), self.p.var_name(q.var)
            );
            self.violation(Kind::Align, t);
        }
    }

    /// The bytes from one element to the next of the array that `q` points into, if the scalars of its
    /// elements lie side by side in the whole buffer.
    fn plain_array(&self, q: &Ptr) -> R<u64> {
        let p = self.p;
        let T::Ptr(_, block) = *p.ty(p.m.inst(q.var).w[0])? else { unreachable!() };
        let (e, n) = p.scalar(q.ty)?;
        let size = n as u64 * e.bytes();
        match p.ty(block)? {
            T::Struct(ms, off) if ms.len() == 1 && off[0].is_some() && n != 3 => match p.ty(ms[0])? {
                T::RtArr(t, stride) if *t == q.ty && *stride as u64 == size => Ok(size),
                _ => unk("a cooperative-matrix access to a buffer that is not one array of scalars, vec2 or vec4"),
            },
            _ => unk("a cooperative-matrix access to a buffer that is not one array of scalars, vec2 or vec4"),
        }
    }

    /// The elements of a cooperative load from a storage buffer (which no invocation writes: `load_leaf`).
    fn coop_load_buffer(&mut self, k: usize, pc: usize, q: &Ptr, layout: u32, stride: u32, t: CoopTy) -> R<Vec<E>> {
        let all = (t.0 * t.1) as usize;
        if layout > 1 {
            return unk(format!("cooperative-matrix layout {layout}"));
        }
        if self.p.no_read.contains(&q.var) {
            return unk(format!("{} reads {}, which is declared NonReadable", self.at(pc), self.p.var_name(q.var)));
        }
        let (step, size) = (self.plain_array(q)? * stride as u64, t.3 as u64 / 8);
        let mut el = Vec::with_capacity(all);
        if !q.bad {
            self.aligned(k, pc, q, if layout == 0 { t.1 } else { t.0 } as u64 * size, q.off, step);
            let before = self.viol.len();
            for r in 0..t.0 as u64 {
                for c in 0..t.1 as u64 {
                    let (maj, min) = if layout == 0 { (r, c) } else { (c, r) };
                    let at = q.off + maj * step + min * size;
                    // the bits of the buffer, whatever the type of its elements
                    let e = match (t.4, t.3) {
                        (true, w) => {
                            let of = if w == 32 { T::Int } else if t.5 { T::Byte } else { T::UByte };
                            let x = self.load_leaf(k, q, at, &of, pc)?;
                            self.ar.to_float(x, !t.5)?
                        }
                        (false, w) => fl(self.load_leaf(k, q, at, &T::Float(w), pc)?)?,
                    };
                    if self.viol.len() > before {
                        break;
                    }
                    el.push(e);
                }
            }
        }
        if el.len() < all {
            let u = self.ar.undefined("an out-of-bounds read");
            el = vec![E::U(u); all];
        }
        Ok(el)
    }

    /// A cooperative store to the output buffer: element (r, c) goes `stride` elements per row
    /// after the pointer (column-major: with r and c exchanged).
    #[allow(clippy::too_many_arguments)]
    fn coop_store_out(&mut self, k: usize, pc: usize, q: &Ptr, layout: u32, stride: u32, t: CoopTy, mat: u64) -> R<()> {
        let p = self.p;
        let b = p.m.binding(q.var).unwrap();
        let (_, nm, buf, len) = self.io.bufs.iter().find(|x| x.0 == b).unwrap();
        if !matches!(buf, Buf::Out) || !matches!(p.scalar(q.ty)?.0, T::Float(16)) || t.3 != 16 || layout > 1 || q.off % 2 != 0 {
            return unk("a cooperative store to a buffer that is not f16 elements of the output");
        }
        let step = self.plain_array(q)? * stride as u64;
        let sg = self.invs[k].sg;
        if q.bad {
            return Ok(());
        }
        if p.no_write.contains(&q.var) {
            return unk(format!("{} writes {}, which is declared NonWritable", self.at(pc), p.var_name(q.var)));
        }
        let row = if layout == 0 { t.1 } else { t.0 } as u64 * 2;
        self.aligned(k, pc, q, row, q.off, step);
        for r in 0..t.0 {
            for c in 0..t.1 {
                let (maj, min) = if layout == 0 { (r, c) } else { (c, r) };
                let at = q.off / 2 + maj as u64 * step / 2 + min as u64;
                if at >= *len {
                    let t = format!("subgroup {sg}: {} writes {nm} at element {at}, past its end ({len}) (matrix element ({r}, {c}))", self.at(pc));
                    self.violation(Kind::Bounds, t);
                    return Ok(());
                }
                let val = if mat >> 32 == 1 { E::U(mat as u32) } else { E::M(mat as u32, r as u16, c as u16) };
                self.output(at, val, 1 << 31 | sg);
            }
        }
        Ok(())
    }

    /// The bits of a 32-bit shared scalar.
    fn word(&mut self, x: S) -> R<S> {
        if let S::F(e) = x { self.ar.bits32(e) } else { Ok(x) }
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
            if p.elements && self.invs[k].joined != pc && !p.matrices(i).is_empty() {
                self.invs[k].st = Status::Group(pc);
                return Ok(true);
            }
            self.invs[k].joined = usize::MAX;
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
                            w[2..].chunks(2).find(|x| x[0] == c).map(|x| x[1]).unwrap_or(w[1])
                        }
                        V::S(S::U(u)) => {
                            self.not_opaque(u, &format!("control flow (invocation {}, {})", self.invs[k].lid, self.at(pc)))?;
                            let t = format!("invocation {}: {} on an undefined value ({})", self.invs[k].lid, self.at(pc), self.ar.why(u));
                            self.violation(Kind::Value, t);
                            return Ok(false);
                        }
                        _ => return unk("control flow that depends on tensor data"),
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
                    for v in args {
                        if p.relaxed[m.insts[at].w[1] as usize] {
                            self.thin(&v, pc)?;
                        }
                        self.invs[k].regs[m.insts[at].w[1] as usize] = v;
                        at += 1;
                    }
                    let inv = &mut self.invs[k];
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
                    let v = if w.len() > 3 { self.val(k, w[3])? } else { V::S(self.undef("a variable that was not written")) };
                    self.scatter(k, p.var_at[&w[1]].0, t, &v)?;
                }
                op::UNDEF => set = Some((w[1], V::S(self.undef("OpUndef")))),
                op::ACCESS_CHAIN | op::IN_BOUNDS_ACCESS_CHAIN => {
                    let b = self.ptr(k, w[2])?;
                    set = Some((w[1], V::P(self.chain(k, &b, &w[3..], pc)?)));
                }
                op::LOAD => {
                    let q = self.ptr(k, w[2])?;
                    let v = self.load(k, &q, pc)?;
                    if p.relaxed[q.var as usize] {
                        self.thin(&v, pc)?;
                    }
                    set = Some((w[1], v));
                }
                op::STORE => {
                    let q = self.ptr(k, w[0])?;
                    let v = self.val(k, w[1])?;
                    self.store(k, &q, &v, pc)?;
                    if p.follow && matches!(q.sc, sc::FUNCTION | sc::PRIVATE) && !q.bad {
                        let (made, n) = (self.made(k, w[1]), p.slots(q.ty)?);
                        self.invs[k].mem_made[q.off as usize..(q.off + n) as usize].fill(made);
                    }
                }
                op::IMAGE | op::COPY_OBJECT => set = Some((w[1], self.val(k, w[2])?)),
                op::IMAGE_FETCH => {
                    let V::Img(b) = self.val(k, w[2])? else { return unk("fetch from something that is not an image") };
                    let io = self.io;
                    let (_, nm, kind, ext) = io.images.iter().find(|x| x.0 == b).unwrap();
                    if w.len() > 4 {
                        // SignExtend, from SPIR-V 1.4 on: what a signed integer image does anyway
                        const LOD: u32 = 2;
                        const SIGN_EXTEND: u32 = 0x1000;
                        let signed = matches!(kind, Img::Words(_) | Img::Zp { int: true });
                        let known = w[4] == LOD || w[4] == LOD | SIGN_EXTEND && signed;
                        if !(known && w.len() == 6 && matches!(self.val(k, w[5])?, V::S(S::I(0)))) {
                            return unk("OpImageFetch with operands other than Lod 0 and, for a signed integer image, SignExtend");
                        }
                    }
                    if kind.written() {
                        return unk("a read of an output image");
                    }
                    if matches!(kind, Img::Unused) {
                        return unk(format!("{} reads {nm}, which this layer does not have: the host binds a tensor of one element", self.at(pc)));
                    }
                    let v = match self.coords(k, w[3], pc, nm, ext, "reads")? {
                        None => V::C(vec![V::S(self.undef("an out-of-bounds read")); 4].into()),
                        Some(c) => {
                            let mut l = [S::I(0); 4];
                            for (j, l) in l.iter_mut().enumerate() {
                                let x = 4 * c[0] + j as u32;
                                *l = match kind {
                                    _ if io.blind => self.data(),
                                    Img::Sx | Img::Zp { .. } if x >= io.s.m => self.undef("the padding of a texel of row parameters"),
                                    Img::Input if x >= io.s.k => self.undef("the padding of a texel of the input"),
                                    Img::Input => S::F(E::A(var(X, c[1], x))),
                                    Img::Sx => S::F(E::A(var(SX, x, 0))),
                                    Img::Zp { int: false } => S::F(E::A(var(ZP, x, 0))),
                                    Img::Zp { int: true } => self.ar.to_int(E::A(var(ZP, x, 0)))?,
                                    Img::Words(v) => self.stored(v, 4 * (c[0] as u64 + ext[0] as u64 * c[1] as u64) + j as u64, nm),
                                    Img::Halves(v) => match v[(4 * (c[0] as u64 + ext[0] as u64 * c[1] as u64) + j as u64) as usize] {
                                        Some(e) => S::F(e),
                                        None => self.undef(&format!("a texel of {nm} that no shader wrote")),
                                    },
                                    Img::Out | Img::OutWords | Img::OutHalves | Img::Unused => unreachable!(),
                                };
                            }
                            V::C(l.map(V::S).to_vec().into())
                        }
                    };
                    set = Some((w[1], v));
                }
                op::IMAGE_WRITE => {
                    let V::Img(b) = self.val(k, w[0])? else { return unk("write to something that is not an image") };
                    // Nontemporal is a hint
                    if w.len() > 3 && w[3..] != [0x4000] {
                        return unk("OpImageWrite with image operands");
                    }
                    let io = self.io;
                    let (_, nm, kind, ext) = io.images.iter().find(|x| x.0 == b).unwrap();
                    if !kind.written() {
                        return unk("a write to an image that is not an output");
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
                        let who = self.invs[k].lid;
                        for (j, v) in ls.into_iter().enumerate() {
                            let j = j as u64;
                            if matches!(kind, Img::Out) {
                                // width-packed: texel (n / 4, m, 0)
                                self.output(c[1] as u64 * row(io.s.n) + 4 * c[0] as u64 + j, fl(v)?, who);
                            } else {
                                let at = 4 * (c[0] as u64 + ext[0] as u64 * c[1] as u64) + j;
                                self.buf.push(BufWrite { b, at, val: v, lid: who });
                            }
                        }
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
                    let T::Struct(ms, off) = p.ty(q.ty)? else { return unk("the length of something that is not in a block") };
                    let (Some(t), Some(Some(at)), sc::STORAGE_BUFFER) = (ms.get(w[3] as usize), off.get(w[3] as usize), q.sc) else {
                        return unk("the length of an array that is not in a storage buffer");
                    };
                    let T::RtArr(_, stride @ 1..) = p.ty(*t)? else { return unk("the length of an array without a stride") };
                    let b = p.m.binding(q.var).unwrap();
                    let (_, _, buf, len) = self.io.bufs.iter().find(|x| x.0 == b).unwrap();
                    let size = buf.element() * len + self.d.spare;
                    set = Some((w[1], V::S(S::I((size.saturating_sub(q.off + *at as u64) / *stride as u64) as u32))));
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
                            let shared = if q.sc == sc::STORAGE_BUFFER { None } else { self.coop_slots(k, pc, &q, layout, stride, ty)? };
                            let el = match shared {
                                None if q.sc == sc::STORAGE_BUFFER => self.coop_load_buffer(k, pc, &q, layout, stride, ty)?,
                                None => {
                                    let u = self.ar.undefined("an out-of-bounds read");
                                    vec![E::U(u); (ty.0 * ty.1) as usize]
                                }
                                Some(slots) => {
                                    let sw = p.scalar(q.ty)?.0.bytes() as u32 * 8;
                                    let g = self.coop_agent(k)?;
                                    self.touch_all(&slots, g, pc, false)?;
                                    let mut el = Vec::with_capacity(slots.len());
                                    for (s, h) in slots {
                                        // bits are reinterpreted, not converted: only a float of the
                                        // matrix's own width is the element itself
                                        let x = self.shared[s as usize];
                                        el.push(match x {
                                            S::U(u) => E::U(u),
                                            S::F(_) if ty.4 => return unk("an integer matrix from an array of floats"),
                                            x if ty.4 && ty.3 == 8 => {
                                                let b = self.ar.byte_of(x, h as u32, ty.5)?;
                                                self.ar.to_float(b, !ty.5)?
                                            }
                                            x if ty.4 => self.ar.to_float(x, !ty.5)?,
                                            S::F(e) if ty.3 == sw => e,
                                            x if ty.3 == sw && sw == 16 => self.ar.half(x, 0)?,
                                            x if ty.3 == sw => self.ar.of_bits32(x)?,
                                            x => {
                                                let word = self.word(x)?;
                                                self.ar.half(word, h)?
                                            }
                                        });
                                    }
                                    el
                                }
                            };
                            if !ty.4 {
                                for e in &el {
                                    floats::usable(&self.ar, &V::S(S::F(*e)), ty.3)?;
                                }
                            }
                            let id = self.ar.elements(ty.0, ty.1, ty.4, el)?;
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
                        None if q.sc == sc::STORAGE_BUFFER => {
                            self.coop_store_out(k, pc, &q, layout, stride, ty, mat)?;
                            self.coop_record(k, pc, ops, 0);
                        }
                        None => {
                            if let Some(slots) = self.coop_slots(k, pc, &q, layout, stride, ty)? {
                                let g = self.coop_agent(k)?;
                                self.touch_all(&slots, g, pc, true)?;
                                let float = matches!(p.scalar(q.ty)?.0, T::Float(_));
                                let sw = p.scalar(q.ty)?.0.bytes() as u32 * 8;
                                // rows that overlap: which element ends up there is not defined
                                let mut times: HashMap<(u64, u8), u32> = HashMap::new();
                                let (major, minor) = if layout == 0 { (ty.0, ty.1) } else { (ty.1, ty.0) };
                                let per = sw / ty.3;
                                if major > 1 && p.slots(q.ty)? * (stride as u64) < minor.div_ceil(per) as u64 {
                                    for x in &slots {
                                        *times.entry(*x).or_default() += 1;
                                    }
                                }
                                let mut parts: HashMap<u64, [Option<S>; 4]> = HashMap::new();
                                for (n, (s, h)) in slots.into_iter().enumerate() {
                                    let e = if times.get(&(s, h)).is_some_and(|n| *n > 1) {
                                        E::U(self.ar.undefined("shared memory where rows of one coopMatStore overlap"))
                                    } else if mat >> 32 == 1 {
                                        E::U(mat as u32)
                                    } else {
                                        self.ar.element(mat as u32, n as u32 / ty.1, n as u32 % ty.1)
                                    };
                                    if ty.4 {
                                        if float {
                                            return unk("a matrix of integers stored to an array of floats");
                                        }
                                        let x = self.ar.whole(e)?;
                                        if ty.3 == sw { self.shared[s as usize] = x } else { parts.entry(s).or_default()[h as usize] = Some(x) }
                                        continue;
                                    }
                                    // the bits of a zero stay those of a float: its sign may be open
                                    self.shared[s as usize] = if ty.3 == sw && sw == 16 && !float {
                                        S::H(e, ZERO)
                                    } else if ty.3 == sw {
                                        if float { S::F(e) } else if floats::zero(e) { S::FB(e) } else { self.ar.bits32(e)? }
                                    } else {
                                        let old = self.word(self.shared[s as usize])?;
                                        let other = self.ar.half(old, 1 - h)?;
                                        let (x, y) = if h == 0 { (e, other) } else { (other, e) };
                                        let word = if floats::zero(x) || floats::zero(y) { S::H(x, y) } else { self.ar.pair(x, y)? };
                                        if float { S::F(self.ar.of_bits32(word)?) } else { word }
                                    };
                                }
                                // bytes in wider integers
                                for (s, b) in parts {
                                    let old = self.shared[s as usize];
                                    let mut all = Vec::with_capacity(4);
                                    for (n, b) in b.into_iter().enumerate().take(per as usize) {
                                        all.push(match (b, old) {
                                            (Some(b), _) => b,
                                            (None, S::U(_)) => return unk("a matrix that fills a part of an integer whose rest was not written"),
                                            (None, old) => self.ar.byte_of(old, n as u32, false)?,
                                        });
                                    }
                                    self.shared[s as usize] = self.ar.pack_bytes(&all)?;
                                }
                            }
                            self.coop_record(k, pc, ops, 0);
                        }
                    }
                }
                op::COOPERATIVE_MATRIX_MUL_ADD_KHR => {
                    let (ta, tb, tc) = (self.coop_ty(p.type_of(w[2])?)?, self.coop_ty(p.type_of(w[3])?)?, self.coop_ty(p.type_of(w[4])?)?);
                    let tr = self.coop_ty(w[0])?;
                    if (ta.2, tb.2, tc.2) != (0, 1, 2) || ta.1 != tb.0 || (ta.0, tb.1) != (tc.0, tc.1) || (tr.0, tr.1) != (tc.0, tc.1) {
                        return unk("coopMatMulAdd with other than A (MxK), B (KxN), accumulator (MxN)");
                    }
                    // integers: signed where the types are, not saturating (MatrixA/B/C/ResultSignedComponents)
                    let types = if tr.4 {
                        let signs = [ta, tb, tc, tr].iter().enumerate().map(|(n, t)| (t.5 as u32) << n).sum::<u32>();
                        ta.3 == 8 && tb.3 == 8 && ta.4 && tb.4 && tc.3 == 32 && tc.4 && tr.3 == 32 && tc.5 == tr.5 && w.get(5).unwrap_or(&0) == &signs
                    } else {
                        !ta.4 && !tb.4 && !tc.4 && w.get(5).is_none_or(|x| *x == 0)
                    };
                    if !types {
                        return unk("coopMatMulAdd with other element types or operands");
                    }
                    let mut ids = [0u32; 3];
                    for (n, x) in w[2..5].iter().enumerate() {
                        let t = [ta, tb, tc][n];
                        ids[n] = match self.val(k, *x)? {
                            V::Mat(x) => x,
                            V::S(S::U(u)) => self.ar.mat(t.0, t.1, t.4, Mat::Fill(E::U(u)))?,
                            _ => return unk("coopMatMulAdd on something that is not a matrix"),
                        };
                    }
                    if !tr.4 {
                        for (x, t) in ids.iter().zip([ta, tb, tc]) {
                            floats::usable(&self.ar, &V::Mat(*x), t.3)?;
                        }
                        if self.ar.mats[ids[0] as usize].konst && self.ar.mats[ids[1] as usize].konst {
                            return unk("a product of two matrices with constant elements, which is summed up in any order");
                        }
                    }
                    let ops = [ids[0] as u64, ids[1] as u64, ids[2] as u64, 0];
                    let id = match self.coop_instance(k, pc, ops) {
                        Some((r, true)) => r,
                        Some((_, false)) => {
                            self.coop_mismatch(k, pc);
                            return Ok(false);
                        }
                        None => {
                            let r = self.ar.mat(tc.0, tc.1, tr.4, Mat::MulAdd { a: ids[0], b: ids[1], c: ids[2], k: ta.1 });
                            let r = match r {
                                Ok(id) if tr.4 && !tr.5 && self.ar.mats[id as usize].minus => unk("a product of matrices with sums without sign that may be negative"),
                                r => r,
                            };
                            let id = match r {
                                Err(Bad::Unknown(t)) => {
                                    let V::Mat(id) = self.opaque(w[0], &t, pc)? else { unreachable!() };
                                    id
                                }
                                r => r?,
                            };
                            self.coop_record(k, pc, ops, id);
                            id
                        }
                    };
                    let v = V::Mat(id);
                    self.half_step(w[0], w[1], false, &[], &v, pc)?;
                    set = Some((w[1], v));
                }
                op::COOPERATIVE_MATRIX_LENGTH_KHR => set = Some((w[1], V::S(S::I(self.share(k, w[2])?)))),
                op::COMPOSITE_CONSTRUCT => {
                    let v = match *p.ty(w[0])? {
                        T::Coop { rows, cols, .. } => {
                            let V::S(s) = self.val(k, w[2])? else { return unk("cooperative matrix from a composite") };
                            {
                                let int = !matches!(p.coop_comp(w[0])?, T::Float(_));
                                V::Mat(self.fill(rows, cols, int, s)?)
                            }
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
                        _ => V::C(w[2..].iter().map(|x| self.val(k, *x)).collect::<R<Vec<V>>>()?.into()),
                    };
                    set = Some((w[1], v));
                }
                op::COMPOSITE_EXTRACT => {
                    let v = self.val(k, w[2])?;
                    let t = p.type_of(w[2])?;
                    let v = if p.is_matrix(t) { V::S(self.read_element(k, &v, t, w[3])?) } else { extract(&v, &w[3..])? };
                    set = Some((w[1], v));
                }
                op::COMPOSITE_INSERT => {
                    let v = self.val(k, w[3])?;
                    let mut v = self.spread(w[0], v)?;
                    let x = self.val(k, w[2])?;
                    if p.is_matrix(w[0]) {
                        v = self.write_element(k, &v, w[0], w[4], one(&x)?)?;
                    } else {
                        insert(&mut v, &w[4..], x)?;
                    }
                    set = Some((w[1], v));
                }
                op::VECTOR_SHUFFLE => {
                    let (x, y) = (self.val(k, w[2])?, self.val(k, w[3])?);
                    let (x, y) = (self.spread(p.type_of(w[2])?, x)?, self.spread(p.type_of(w[3])?, y)?);
                    let v = shuffle(&x, &y, &w[4..])?;
                    let u = self.undef("OpUndef");
                    set = Some((w[1], lift1(&v, &mut |s| Ok(if s == S::U(u32::MAX) { u } else { s }))?));
                }
                op::S_DOT..=op::SU_DOT_ACC_SAT => {
                    let n = if i.op >= op::S_DOT_ACC_SAT { 3 } else { 2 };
                    let (t, len) = p.scalar(p.type_of(w[2])?)?;
                    // four int8 in a word (PackedVectorFormat4x8Bit), or as a vector
                    let packed = matches!(t, T::Int) && len == 1 && w.get(2 + n) == Some(&0);
                    let bytes = matches!(t, T::Byte | T::UByte) && len == 4;
                    let ints = i.op == op::S_DOT && matches!(t, T::Int) && len > 1;
                    if !packed && !bytes && !ints || !matches!(p.ty(w[0])?, T::Int) {
                        return unk(format!("{} on other than 4 x 8 bit with a 32-bit result", name(i.op)));
                    }
                    let x: Vec<V> = w[2..2 + n].iter().map(|x| self.val(k, *x)).collect::<R<_>>()?;
                    let mut dot = || if ints {
                        let mut sum = S::I(0);
                        for (x, y) in comps(&x[0])?.into_iter().zip(comps(&x[1])?) {
                            let z = self.ar.int(op::I_MUL, x, y)?;
                            sum = self.ar.int(op::I_ADD, sum, z)?;
                        }
                        Ok(sum)
                    } else {
                        let mut word = |x: &V| if packed || matches!(x, V::S(_)) { one(x) } else { self.ar.pack_bytes(&comps(x)?) };
                        let (a, b) = (word(&x[0])?, word(&x[1])?);
                        self.ar.dot(i.op, a, b, x.get(2).map_or(Ok(S::I(0)), one)?)
                    };
                    let v = match dot() {
                        Err(Bad::Unknown(t)) => self.opaque(w[0], &t, pc)?,
                        v => V::S(v?),
                    };
                    set = Some((w[1], v));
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
                    // a matrix times a scalar is an element-wise product
                    let mut o = i.op;
                    if let (op::MATRIX_TIMES_SCALAR, [V::Mat(x), V::S(y)]) = (o, &a[..]) {
                        let (rows, cols, int, y) = (self.ar.mats[*x as usize].rows, self.ar.mats[*x as usize].cols, self.ar.mats[*x as usize].bound.is_some(), *y);
                        a[1] = V::Mat(self.fill(rows, cols, int, y)?);
                        o = if int { op::I_MUL } else { op::F_MUL };
                    }
                    let by = if p.tangle[pc] == Tangle::Choice { Some(self.list(&a[..1])?) } else { None };
                    let mut v = match self.compute(k, pc, o, &mut a) {
                        // what has no fault for any operand goes on without a value
                        Err(Bad::Unknown(t)) if ext || harmless(o) => self.opaque(w[0], &t, pc)?,
                        Err(Bad::Unknown(t)) => return unk(format!("{t} ({})", self.at(pc))),
                        v => match v? {
                            Some(v) => v,
                            None => return Ok(false),
                        },
                    };
                    if let Some(by) = by {
                        v = self.choice(k, pc, by, v)?;
                    }
                    set = Some((w[1], v));
                }
            }
            if let Some((id, v)) = set {
                if p.relaxed[id as usize] {
                    self.thin(&v, pc)?;
                }
                if p.follow {
                    let made = self.trace(k, i, &v)?;
                    self.invs[k].made[id as usize] = made;
                }
                self.invs[k].regs[id as usize] = v;
            }
        }
    }

    /// Computes instruction `pc`, whose result depends on its operands `a` alone, as operation `o`. None: undefined
    /// behaviour, reported.
    fn compute(&mut self, k: usize, pc: usize, o: u16, a: &mut [V]) -> R<Option<V>> {
        let p = self.p;
        let i = &p.m.insts[pc];
        let w = &i.w;
        let ext = i.op == op::EXT_INST;
        let ids = &w[if ext { 4 } else { 2 }..];
        p.viewed(&mut self.ar, o, ext.then(|| w[3]), ids, a)?;
        if p.relaxed[w[1] as usize] {
            a.iter().try_for_each(|v| self.thin(v, pc))?;
        }
        if ext && w[3] == 58 {
            self.rounded(&a[0], 16, pc);
        }
        if let Some(why) = if ext { None } else { faulty(&self.ar, o, a, p.scalar(w[0])?.0.small().map_or(32, |x| x.0))? } {
            let t = format!("invocation {}: {}: {why}, which is undefined behaviour", self.invs[k].lid, self.at(pc));
            self.violation(Kind::Value, t);
            return Ok(None);
        }
        let v = p.settled(&self.ar, o, ext.then(|| w[3]), w[1], ids, a, &|x| self.made(k, x)).and_then(|doubt| {
            if let (Some(t), None) = (doubt, &self.range) {
                self.range = Some(format!("{t} ({})", self.at(pc)));
            }
            if ext { p.ext(&mut self.ar, w[3], a) } else { p.pure(&mut self.ar, o, w[0], ids, a) }.and_then(|v| p.fitted(&mut self.ar, w[0], v))
        });
        let v = v?;
        if if ext { w[3] == 50 } else { sums(o) } {
            self.half_step(w[0], w[1], matches!(o, op::F_MUL | op::VECTOR_TIMES_SCALAR), a, &v, pc)?;
        }
        if ext || rounds(o) {
            let el = if matches!(p.ty(w[0])?, T::Coop { .. }) { p.coop_comp(w[0])? } else { p.scalar(w[0])?.0 };
            if let T::Float(width) = el {
                if *width == 16 {
                    self.half_range(&v, pc);
                }
                if i.op == op::CONVERT_S_TO_F || i.op == op::F_CONVERT && *width == 16 {
                    self.rounded(&v, *width, pc);
                }
                representable(&self.ar, &v, *width)?;
            }
        }
        Ok(Some(v))
    }

    /// A sum or product that is computed in 16 bits, because of its type or RelaxedPrecision, where the
    /// definition has fp32: a doubt (`Ar::half_step`). Conversions of the output are not meant.
    fn half_step(&mut self, t: Id, id: Id, mul: bool, a: &[V], v: &V, pc: usize) -> R<()> {
        let p = self.p;
        let el = if matches!(p.ty(t)?, T::Coop { .. }) { p.coop_comp(t)? } else { p.scalar(t)?.0 };
        let half = match el {
            T::Float(w) => *w == 16 || p.relaxed[id as usize],
            _ => false,
        };
        if half && !self.ar.half_step(mul, a, v) {
            self.computed_in_half(pc);
        }
        Ok(())
    }
    fn computed_in_half(&mut self, pc: usize) {
        if self.io.fp16_sums {
            self.halved = true;
        } else if self.soft.is_none() {
            self.soft = Some(format!("a sum or product of tensor data in fp16, where the definition has fp32: rounding is not modelled, --fp16-sums takes it as right ({})", self.at(pc)));
        }
    }
    /// A value that is computed or kept in 16 bits, because of its type or RelaxedPrecision: an integer
    /// that may be infinite there leaves a doubt (`range`).
    fn half_range(&mut self, v: &V, pc: usize) {
        if self.range.is_none() && !self.ar.in_half_range(v) {
            self.range = Some(format!("an integer that may be too large for 16-bit floats ({})", self.at(pc)));
        }
    }
    /// A value that is converted to a float of `width` bits: if it may be a constant that is not known, it
    /// may be another one after it. That leaves a doubt too.
    fn rounded(&mut self, v: &V, width: u32, pc: usize) {
        let whole = if let V::Mat(i) = v { self.ar.mats[*i as usize].bound } else { None };
        let exact = whole.is_some_and(|b| b <= if width == 16 { 1 << 11 } else { 1 << 24 });
        if self.range.is_none() && !exact && floats::unknown(&self.ar, v) {
            self.range = Some(format!("a constant from a matrix that may be rounded in {width} bits ({})", self.at(pc)));
        }
    }
    /// A value with RelaxedPrecision, or an operand of such an instruction.
    fn thin(&mut self, v: &V, pc: usize) -> R<()> {
        narrow(&self.ar, v)?;
        self.half_range(v, pc);
        self.rounded(v, 16, pc);
        if !self.ar.half_step(false, &[], v) {
            self.computed_in_half(pc);
        }
        Ok(())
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
            V::S(S::I(x)) => Ok(x),
            _ => unk("a layout or stride that is not a known integer"),
        }
    }

    /// Image coordinates, or None (reported) outside the extent.
    fn coords(&mut self, k: usize, id: Id, pc: usize, nm: &str, ext: &[u32], verb: &str) -> R<Option<Vec<u32>>> {
        let v = self.val(k, id)?;
        let v = self.spread(self.p.type_of(id)?, v)?;
        let c = comps(&v)?;
        if c.len() != ext.len() {
            return unk("image coordinate of another dimension");
        }
        let mut out = Vec::new();
        for s in &c {
            match s {
                S::I(x) => out.push(*x),
                S::U(u) => {
                    self.not_opaque(*u, "an image coordinate")?;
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

/// See `Trail::path`.
fn path_of(i: &Inv) -> Vec<u32> {
    let frames: Vec<(usize, usize)> = i.frames.iter().map(|f| (f.pc, f.base)).collect();
    i.trail.path(&frames)
}
