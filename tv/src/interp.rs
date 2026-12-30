//! A SPIR-V interpreter for the subset used by the conv2d_wmma kernels and the weight-pack
//! shader: one work group, every invocation, in barrier-interval lockstep.
//!
//! Semantics implemented (everything else is rejected with an error, never guessed):
//! - 32-bit integer and boolean arithmetic, exactly (wrapping add/sub/mul, unsigned and signed
//!   division with the SPIR-V rules; division by zero, signed overflow of SDiv and shifts by
//!   >= 32 are reported as errors because their result is undefined);
//! - structured control flow (OpBranch, OpBranchConditional, OpSwitch, OpPhi, merges), function
//!   calls, OpReturn;
//! - variables in the Function, Private, Workgroup, StorageBuffer, Uniform, PushConstant,
//!   Input and UniformConstant storage classes, through OpAccessChain / OpLoad / OpStore;
//! - OpImageFetch / OpImageWrite (coordinates are logged; texel data are symbolic atoms);
//! - floating-point values: constants are concrete, data are symbolic (`value.rs`);
//! - cooperative matrices: descriptors of loads, accumulators as the ordered list of products
//!   added to their initial value; coopMatStore writes element (r, c) of an fp32 accumulator to
//!   fp32 element (offset + r * stride) * 4 + c of the uvec4 array (row-major layout only);
//! - OpControlBarrier / OpMemoryBarrier: logged with their operands; the control barrier is the
//!   synchronisation point of the lockstep scheduler.
//!
//! Checks made while running: every invocation of the work group reaches the same
//! OpControlBarrier (or all return), every invocation of a subgroup issues the same
//! cooperative-matrix operations with the same operands in each barrier interval, no two
//! different agents access the same uvec4 of Workgroup memory in one interval with at least one
//! write (agents as in `Races.lean`: invocations for OpLoad/OpStore, subgroups for the
//! cooperative-matrix operations), and memory accesses are in bounds.

use std::collections::{BTreeSet, HashMap};
use std::rc::Rc;

use crate::spirv::{op, Id, Inst, Module};
use crate::num::{self, NTy, Num};
use crate::value::{acc_digests, elem_body, fnv1a, FNV_BASIS, f16_bits, f16_value, Coop, Frag, Ptr, Sym, V};

pub type R<T> = Result<T, String>;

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

pub fn sc_name(s: u32) -> &'static str {
    match s {
        0 => "UniformConstant",
        1 => "Input",
        2 => "Uniform",
        3 => "Output",
        4 => "Workgroup",
        5 => "CrossWorkgroup",
        6 => "Private",
        7 => "Function",
        9 => "PushConstant",
        11 => "Image",
        12 => "StorageBuffer",
        _ => "?",
    }
}

#[derive(Clone, Debug)]
pub enum Ty {
    Void,
    Bool,
    Int { w: u32, signed: bool },
    Float { w: u32 },
    Vec { e: Id, n: u32 },
    Arr { e: Id, len: Id },
    RtArr { e: Id },
    Struct(Vec<Id>),
    Ptr { sc: u32, t: Id },
    Func,
    Image { dim: u32 },
    Sampler,
    SampledImage,
    Coop { comp: Id, scope: Id, rows: Id, cols: Id, usage: Id },
}

/// A module prepared for execution: types, constants with the given specialization.
pub struct Prog<'m> {
    pub m: &'m Module,
    pub types: HashMap<Id, Ty>,
    pub consts: HashMap<Id, V>,
    pub func_start: HashMap<Id, usize>,
}

/// Specialization constant values by SpecId: raw 32-bit words (bools as 0/1).
pub type Spec = HashMap<u32, u32>;

impl<'m> Prog<'m> {
    pub fn new(m: &'m Module, spec: &Spec) -> R<Prog<'m>> {
        Prog::with(m, spec, false)
    }

    /// `small`: also constants of 8 and 16 bits, as SPIR-V has them, extended to 32 with the sign that the type has. `pure`
    /// knows nothing of them, so this is for a caller with an arithmetic of its own.
    pub fn with(m: &'m Module, spec: &Spec, small: bool) -> R<Prog<'m>> {
        let mut p = Prog { m, types: HashMap::new(), consts: HashMap::new(), func_start: HashMap::new() };
        for (k, ins) in m.insts.iter().enumerate() {
            let w = &ins.w;
            match ins.op {
                op::TYPE_VOID => { p.types.insert(w[0], Ty::Void); }
                op::TYPE_BOOL => { p.types.insert(w[0], Ty::Bool); }
                op::TYPE_INT => { p.types.insert(w[0], Ty::Int { w: w[1], signed: w[2] == 1 }); }
                op::TYPE_FLOAT => { p.types.insert(w[0], Ty::Float { w: w[1] }); }
                op::TYPE_VECTOR => { p.types.insert(w[0], Ty::Vec { e: w[1], n: w[2] }); }
                op::TYPE_ARRAY => { p.types.insert(w[0], Ty::Arr { e: w[1], len: w[2] }); }
                op::TYPE_RUNTIME_ARRAY => { p.types.insert(w[0], Ty::RtArr { e: w[1] }); }
                op::TYPE_STRUCT => { p.types.insert(w[0], Ty::Struct(w[1..].to_vec())); }
                op::TYPE_POINTER => { p.types.insert(w[0], Ty::Ptr { sc: w[1], t: w[2] }); }
                op::TYPE_FUNCTION => { p.types.insert(w[0], Ty::Func); }
                op::TYPE_IMAGE => { p.types.insert(w[0], Ty::Image { dim: w[2] }); }
                op::TYPE_SAMPLER => { p.types.insert(w[0], Ty::Sampler); }
                op::TYPE_SAMPLED_IMAGE => { p.types.insert(w[0], Ty::SampledImage); }
                op::TYPE_COOPERATIVE_MATRIX_KHR => {
                    p.types.insert(w[0], Ty::Coop { comp: w[1], scope: w[2], rows: w[3], cols: w[4], usage: w[5] });
                }
                op::TYPE_MATRIX => return Err("OpTypeMatrix is not supported".into()),
                op::CONSTANT_TRUE => { p.consts.insert(w[1], V::B(true)); }
                op::CONSTANT_FALSE => { p.consts.insert(w[1], V::B(false)); }
                op::SPEC_CONSTANT_TRUE | op::SPEC_CONSTANT_FALSE => {
                    let def = ins.op == op::SPEC_CONSTANT_TRUE;
                    let v = match m.spec_id(w[1]) { Some(id) => spec.get(&id).map(|x| *x != 0).unwrap_or(def), None => def };
                    p.consts.insert(w[1], V::B(v));
                }
                op::CONSTANT | op::SPEC_CONSTANT => {
                    let mut bits = w[2];
                    if ins.op == op::SPEC_CONSTANT {
                        if let Some(id) = m.spec_id(w[1]) {
                            if let Some(x) = spec.get(&id) { bits = *x; }
                        }
                    }
                    if w.len() > 3 { return Err("64-bit constants are not supported".into()); }
                    let v = match p.types.get(&w[0]) {
                        Some(Ty::Int { w: 32, .. }) => V::I(bits),
                        Some(Ty::Int { w: 8 | 16, .. }) if small => V::I(bits),
                        Some(Ty::Float { w: 32 }) => V::F(f32::from_bits(bits) as f64),
                        Some(Ty::Float { w: 16 }) => V::F(f16_value(bits as u16)),
                        t => return Err(format!("constant of type {t:?}")),
                    };
                    p.consts.insert(w[1], v);
                }
                op::CONSTANT_COMPOSITE | op::SPEC_CONSTANT_COMPOSITE => {
                    let parts: Vec<V> = w[2..].iter().map(|i| p.consts[i].clone()).collect();
                    let v = match p.types.get(&w[0]) {
                        Some(Ty::Coop { .. }) => V::M(Rc::new(Coop::zero(fmt_const(&parts[0])))),
                        _ => V::vec(parts),
                    };
                    p.consts.insert(w[1], v);
                }
                op::CONSTANT_NULL => {
                    let v = p.zero_of(w[0])?;
                    p.consts.insert(w[1], v);
                }
                op::UNDEF => { p.consts.insert(w[1], V::Undef); }
                op::SPEC_CONSTANT_OP => {
                    let o = w[2] as u16;
                    let args: Vec<V> = w[3..].iter().map(|i| p.consts[i].clone()).collect();
                    if small && std::iter::once(&w[0]).chain(w[3..].iter().map(|x| &m.inst(*x).w[0])).any(|t| matches!(p.scalar_of(*t), Ty::Int { w: 8 | 16, .. })) {
                        return Err(format!("OpSpecConstantOp %{} with integers of 8 or 16 bits", w[1]));
                    }
                    let v = p.pure(o, w[0], &args)?;
                    p.consts.insert(w[1], v);
                }
                op::FUNCTION => { p.func_start.insert(w[1], k); }
                _ => {}
            }
        }
        Ok(p)
    }

    pub fn ty(&self, t: Id) -> &Ty {
        self.types.get(&t).unwrap_or_else(|| panic!("unknown type %{t}"))
    }

    pub fn const_u32(&self, id: Id) -> R<u32> {
        self.consts.get(&id).ok_or_else(|| format!("%{id} is not a constant"))?.as_u32()
    }

    fn zero_of(&self, t: Id) -> R<V> {
        Ok(match self.ty(t).clone() {
            Ty::Bool => V::B(false),
            Ty::Int { .. } => V::I(0),
            Ty::Float { .. } => V::F(0.0),
            Ty::Vec { e, n } => V::vec((0..n).map(|_| self.zero_of(e)).collect::<R<_>>()?),
            Ty::Arr { e, len } => V::vec(vec![self.zero_of(e)?; self.const_u32(len)? as usize]),
            Ty::Struct(ms) => V::vec(ms.iter().map(|m| self.zero_of(*m)).collect::<R<_>>()?),
            t => return Err(format!("OpConstantNull of {t:?}")),
        })
    }

    /// Initial contents of a variable of type `t`, every scalar leaf `leaf`.
    pub fn fill(&self, t: Id, leaf: &V) -> R<V> {
        Ok(match self.ty(t).clone() {
            Ty::Bool | Ty::Int { .. } | Ty::Float { .. } => leaf.clone(),
            Ty::Vec { n, .. } => V::vec(vec![leaf.clone(); n as usize]),
            Ty::Arr { e, len } => {
                let n = self.const_u32(len)?;
                let x = self.fill(e, leaf)?;
                V::vec(vec![x; n as usize])
            }
            Ty::Struct(ms) => V::vec(ms.iter().map(|m| self.fill(*m, leaf)).collect::<R<_>>()?),
            t => return Err(format!("cannot allocate a variable of {t:?}")),
        })
    }

    /// Type reached from `t` by following `path`.
    pub fn walk(&self, mut t: Id, path: &[u32]) -> R<Id> {
        for &i in path {
            t = match self.ty(t) {
                Ty::Vec { e, .. } | Ty::Arr { e, .. } | Ty::RtArr { e } => *e,
                Ty::Struct(ms) => *ms.get(i as usize).ok_or("struct index out of range")?,
                other => return Err(format!("cannot index into {other:?}")),
            };
        }
        Ok(t)
    }

    /// Scalar width in bits of a (vector of) int / float type.
    fn scalar_of(&self, t: Id) -> Ty {
        match self.ty(t) {
            Ty::Vec { e, .. } => self.ty(*e).clone(),
            x => x.clone(),
        }
    }

    /// Operations without side effects or literals: arithmetic, comparisons, conversions.
    pub fn pure(&self, o: u16, rt: Id, a: &[V]) -> R<V> {
        use op::*;
        if a.iter().any(has_n) && !matches!(o, BITCAST | SELECT) {
            return self.num_pure(o, rt, a);
        }
        match o {
            I_ADD | I_SUB | I_MUL | U_DIV | S_DIV | U_MOD | S_REM | S_MOD | SHIFT_RIGHT_LOGICAL
            | SHIFT_RIGHT_ARITHMETIC | SHIFT_LEFT_LOGICAL | BITWISE_OR | BITWISE_XOR
            | BITWISE_AND | I_EQUAL | I_NOT_EQUAL | U_GREATER_THAN | S_GREATER_THAN
            | U_GREATER_THAN_EQUAL | S_GREATER_THAN_EQUAL | U_LESS_THAN | S_LESS_THAN
            | U_LESS_THAN_EQUAL | S_LESS_THAN_EQUAL | LOGICAL_AND | LOGICAL_OR | LOGICAL_EQUAL
            | LOGICAL_NOT_EQUAL | F_ADD | F_SUB | F_MUL | F_DIV | F_ORD_EQUAL | F_ORD_NOT_EQUAL
            | F_ORD_LESS_THAN | F_ORD_GREATER_THAN | F_ORD_LESS_THAN_EQUAL
            | F_ORD_GREATER_THAN_EQUAL => lift2(&a[0], &a[1], &mut |x, y| scalar_bin(o, x, y)),
            VECTOR_TIMES_SCALAR => lift1(&a[0], &mut |x| scalar_bin(F_MUL, x, &a[1])),
            S_NEGATE | NOT | LOGICAL_NOT | F_NEGATE | IS_NAN | IS_INF => lift1(&a[0], &mut |x| scalar_un(o, x)),
            CONVERT_U_TO_F | CONVERT_S_TO_F | CONVERT_F_TO_U | CONVERT_F_TO_S => {
                lift1(&a[0], &mut |x| scalar_un(o, x))
            }
            F_CONVERT => {
                let w = match self.scalar_of(rt) { Ty::Float { w } => w, t => return Err(format!("FConvert to {t:?}")) };
                lift1(&a[0], &mut |x| match x {
                    V::F(f) => Ok(V::F(if w == 16 { f16_value(f16_bits(*f)) } else { *f as f32 as f64 })),
                    V::S(_) => Ok(x.clone()),
                    _ => Err(format!("FConvert of {}", x.show())),
                })
            }
            BITCAST => self.bitcast(rt, &a[0]),
            ANY | ALL => {
                let xs = a[0].comps()?;
                if xs.iter().all(|x| matches!(x, V::B(_))) {
                    let bs = xs.iter().map(|x| x.as_bool().unwrap());
                    Ok(V::B(if o == ALL { bs.into_iter().all(|b| b) } else { bs.into_iter().any(|b| b) }))
                } else {
                    Ok(V::sbool(&[&a[0]]))
                }
            }
            SELECT => select(&a[0], &a[1], &a[2]),
            _ => Err(format!("unsupported operation {}", crate::spirv::op_name(o).unwrap_or("?"))),
        }
    }

    fn bitcast(&self, rt: Id, x: &V) -> R<V> {
        let half = |t: &Ty| matches!(t, Ty::Float { w: 16 });
        match self.ty(rt).clone() {
            Ty::Int { w: 32, .. } => match x {
                V::N(n) if matches!(n.ty, NTy::F32 | NTy::I32) => Ok(retag(n, NTy::I32)),
                V::C(xs) if xs.len() == 2 && xs.iter().any(has_n) => {
                    let (lo, hi) = (num::of(&xs[0], NTy::F16)?, num::of(&xs[1], NTy::F16)?);
                    Ok(num::ilift(NTy::I32, &[&lo, &hi], &|v| Ok(v[0] | v[1] << 16))?.v())
                }
                V::I(_) | V::S(_) => Ok(x.clone()),
                V::F(f) => Ok(V::I((*f as f32).to_bits())),
                V::C(xs) if xs.len() == 2 => match (&xs[0], &xs[1]) {
                    (V::F(a), V::F(b)) => Ok(V::I(f16_bits(*a) as u32 | (f16_bits(*b) as u32) << 16)),
                    (a, b) => Ok(V::S(Rc::new(Sym::Pair(a.clone(), b.clone())))),
                },
                _ => Err(format!("bitcast of {} to int", x.show())),
            },
            Ty::Float { w: 32 } => match x {
                V::N(n) if matches!(n.ty, NTy::F32 | NTy::I32) => Ok(retag(n, NTy::F32)),
                V::I(b) => Ok(V::F(f32::from_bits(*b) as f64)),
                V::F(_) | V::S(_) => Ok(x.clone()),
                _ => Err(format!("bitcast of {} to float", x.show())),
            },
            Ty::Vec { e, n } => {
                let et = self.ty(e).clone();
                match x {
                    V::C(xs) if xs.len() == n as usize => {
                        Ok(V::vec(xs.iter().map(|y| self.bitcast(e, y)).collect::<R<_>>()?))
                    }
                    V::N(w) if n == 2 && half(&et) && w.ty == NTy::I32 => {
                        let lo = Num::new(NTy::F16, w.c.iter().map(|b| b & 0xffff).collect())?;
                        let hi = Num::new(NTy::F16, w.c.iter().map(|b| b >> 16).collect())?;
                        Ok(V::vec(vec![lo.v(), hi.v()]))
                    }
                    V::I(b) if n == 2 && half(&et) => {
                        Ok(V::vec(vec![V::F(f16_value(*b as u16)), V::F(f16_value((*b >> 16) as u16))]))
                    }
                    V::S(s) if n == 2 && half(&et) => match &**s {
                        Sym::Pair(a, b) => Ok(V::vec(vec![a.clone(), b.clone()])),
                        _ => Err(format!("bitcast of {} to two halves", x.show())),
                    },
                    _ => Err(format!("bitcast of {} to {:?}", x.show(), self.ty(rt))),
                }
            }
            t => Err(format!("bitcast to {t:?}")),
        }
    }
}

impl Prog<'_> {
    /// The numeric pass (`num.rs`): an operation with a numeric operand. Lanes without one are
    /// computed as in the symbolic pass.
    fn num_pure(&self, o: u16, rt: Id, a: &[V]) -> R<V> {
        use op::*;
        let rty = match self.scalar_of(rt) {
            Ty::Float { w: 16 } => NTy::F16,
            Ty::Float { w: 32 } => NTy::F32,
            Ty::Int { w: 32, .. } => NTy::I32,
            Ty::Bool => NTy::B,
            t => return Err(format!("numeric {} with result {t:?}", op_name(o))),
        };
        let fop = |o: u16| match o {
            F_ADD => num::FOp::Add,
            F_SUB => num::FOp::Sub,
            _ => num::FOp::Mul,
        };
        let cmp = |o: u16| match o {
            F_ORD_EQUAL => num::Cmp::Eq,
            F_ORD_NOT_EQUAL => num::Cmp::Ne,
            F_ORD_LESS_THAN => num::Cmp::Lt,
            F_ORD_GREATER_THAN => num::Cmp::Gt,
            F_ORD_LESS_THAN_EQUAL => num::Cmp::Le,
            _ => num::Cmp::Ge,
        };
        match o {
            I_ADD | I_SUB | I_MUL | U_DIV | S_DIV | U_MOD | S_REM | S_MOD | SHIFT_RIGHT_LOGICAL
            | SHIFT_RIGHT_ARITHMETIC | SHIFT_LEFT_LOGICAL | BITWISE_OR | BITWISE_XOR | BITWISE_AND => {
                lift2(&a[0], &a[1], &mut |x, y| {
                    if !has_n(x) && !has_n(y) {
                        return scalar_bin(o, x, y);
                    }
                    let (x, y) = (num::of(x, NTy::I32)?, num::of(y, NTy::I32)?);
                    Ok(num::ilift(NTy::I32, &[&x, &y], &|v| int_bin(o, v[0], v[1]))?.v())
                })
            }
            I_EQUAL | I_NOT_EQUAL | U_GREATER_THAN | S_GREATER_THAN | U_GREATER_THAN_EQUAL
            | S_GREATER_THAN_EQUAL | U_LESS_THAN | S_LESS_THAN | U_LESS_THAN_EQUAL | S_LESS_THAN_EQUAL => {
                lift2(&a[0], &a[1], &mut |x, y| {
                    if !has_n(x) && !has_n(y) {
                        return scalar_bin(o, x, y);
                    }
                    let (x, y) = (num::of(x, NTy::I32)?, num::of(y, NTy::I32)?);
                    Ok(num::ilift(NTy::B, &[&x, &y], &|v| scalar_bin(o, &V::I(v[0]), &V::I(v[1]))?.as_bool().map(|b| b as u32))?.v())
                })
            }
            LOGICAL_AND | LOGICAL_OR | LOGICAL_EQUAL | LOGICAL_NOT_EQUAL => lift2(&a[0], &a[1], &mut |x, y| {
                if !has_n(x) && !has_n(y) {
                    return scalar_bin(o, x, y);
                }
                let (x, y) = (num::of(x, NTy::B)?, num::of(y, NTy::B)?);
                Ok(num::ilift(NTy::B, &[&x, &y], &|v| scalar_bin(o, &V::B(v[0] != 0), &V::B(v[1] != 0))?.as_bool().map(|b| b as u32))?.v())
            }),
            F_ADD | F_SUB | F_MUL => lift2(&a[0], &a[1], &mut |x, y| {
                if !has_n(x) && !has_n(y) {
                    return scalar_bin(o, x, y);
                }
                Ok(num::fbin(fop(o), rty, &num::of(x, rty)?, &num::of(y, rty)?)?.v())
            }),
            VECTOR_TIMES_SCALAR => {
                lift1(&a[0], &mut |x| Ok(num::fbin(num::FOp::Mul, rty, &num::of(x, rty)?, &num::of(&a[1], rty)?)?.v()))
            }
            F_ORD_EQUAL | F_ORD_NOT_EQUAL | F_ORD_LESS_THAN | F_ORD_GREATER_THAN | F_ORD_LESS_THAN_EQUAL
            | F_ORD_GREATER_THAN_EQUAL => lift2(&a[0], &a[1], &mut |x, y| {
                let t = match (x, y) {
                    (V::N(n), _) | (_, V::N(n)) => n.ty,
                    _ => return scalar_bin(o, x, y),
                };
                Ok(num::fcmp(cmp(o), &num::of(x, t)?, &num::of(y, t)?)?.v())
            }),
            F_NEGATE | IS_NAN | IS_INF | LOGICAL_NOT | NOT | S_NEGATE => lift1(&a[0], &mut |x| {
                let V::N(n) = x else { return scalar_un(o, x) };
                match o {
                    F_NEGATE => {
                        let sb = if n.ty == NTy::F16 { 0x8000 } else { 0x8000_0000 };
                        Ok(num::ilift(n.ty, &[n], &|v| Ok(v[0] ^ sb))?.v())
                    }
                    IS_NAN | IS_INF => {
                        let (e, m) = if n.ty == NTy::F16 { (0x7c00u32, 0x3ffu32) } else { (0x7f80_0000, 0x7f_ffff) };
                        if n.c.iter().any(|b| b & e == e && b & m != 0) {
                            return Err("NaN value (not modelled)".into());
                        }
                        Ok(num::ilift(NTy::B, &[n], &|v| Ok((o == IS_INF && v[0] & (e | m) == e) as u32))?.v())
                    }
                    LOGICAL_NOT => Ok(num::ilift(NTy::B, &[n], &|v| Ok((v[0] == 0) as u32))?.v()),
                    NOT => Ok(num::ilift(NTy::I32, &[n], &|v| Ok(!v[0]))?.v()),
                    _ => Ok(num::ilift(NTy::I32, &[n], &|v| Ok((v[0] as i32).wrapping_neg() as u32))?.v()),
                }
            }),
            F_CONVERT => lift1(&a[0], &mut |x| match x {
                V::N(n) => Ok(num::fconvert(rty, n)?.v()),
                V::F(f) => Ok(V::F(if rty == NTy::F16 { f16_value(f16_bits(*f)) } else { *f as f32 as f64 })),
                _ => Err(format!("FConvert of {}", x.show())),
            }),
            ANY | ALL => {
                let xs = a[0].comps()?;
                let ns: Vec<Num> = xs.iter().map(|x| num::of(x, NTy::B)).collect::<R<_>>()?;
                let refs: Vec<&Num> = ns.iter().collect();
                Ok(num::ilift(NTy::B, &refs, &|v| Ok(if o == ALL { v.iter().all(|b| *b != 0) } else { v.iter().any(|b| *b != 0) } as u32))?.v())
            }
            _ => Err(format!("{} in the numeric pass", op_name(o))),
        }
    }
}

/// Whether a value holds a numeric (numeric-pass) component.
pub fn has_n(v: &V) -> bool {
    match v {
        V::N(_) => true,
        V::C(xs) => xs.iter().any(has_n),
        _ => false,
    }
}

fn retag(n: &Num, ty: NTy) -> V {
    Num { ty, c: n.c.clone(), prod: None }.v()
}

pub fn fmt_const(v: &V) -> String {
    match v {
        V::F(f) if *f == 0.0 => "0".into(),
        V::F(f) => format!("{f}"),
        V::I(i) => format!("{i}"),
        _ => v.show(),
    }
}

fn lift1(a: &V, f: &mut dyn FnMut(&V) -> R<V>) -> R<V> {
    match a {
        V::C(xs) => Ok(V::vec(xs.iter().map(|x| f(x)).collect::<R<_>>()?)),
        _ => f(a),
    }
}

fn lift2(a: &V, b: &V, f: &mut dyn FnMut(&V, &V) -> R<V>) -> R<V> {
    match (a, b) {
        (V::C(xs), V::C(ys)) => {
            if xs.len() != ys.len() {
                return Err("component count mismatch".into());
            }
            Ok(V::vec(xs.iter().zip(ys.iter()).map(|(x, y)| f(x, y)).collect::<R<_>>()?))
        }
        (V::C(_), _) | (_, V::C(_)) => Err("vector / scalar mismatch".into()),
        _ => f(a, b),
    }
}

fn select(c: &V, a: &V, b: &V) -> R<V> {
    match c {
        V::B(true) => Ok(a.clone()),
        V::B(false) => Ok(b.clone()),
        V::C(cs) => {
            let (xs, ys) = (a.comps()?, b.comps()?);
            Ok(V::vec((0..cs.len()).map(|i| select(&cs[i], &xs[i], &ys[i])).collect::<R<_>>()?))
        }
        V::S(_) => lift2(a, b, &mut |x, y| Ok(V::opq(&[x, y, c]))),
        V::N(n) => match n.single() {
            Some(1) => Ok(a.clone()),
            Some(_) => Ok(b.clone()),
            // the condition may go either way: either operand is a permitted result
            None => lift2(a, b, &mut |x, y| {
                let t = match (x, y) {
                    (V::N(m), _) | (_, V::N(m)) => m.ty,
                    _ if x == y => return Ok(x.clone()),
                    _ => return Err(format!("select between constants {} and {} on a numeric condition", x.show(), y.show())),
                };
                Ok(num::union(&num::of(x, t)?, &num::of(y, t)?)?.v())
            }),
        },
        _ => Err(format!("select on {}", c.show())),
    }
}

fn scalar_bin(o: u16, a: &V, b: &V) -> R<V> {
    use op::*;
    match o {
        I_ADD | I_SUB | I_MUL | U_DIV | S_DIV | U_MOD | S_REM | S_MOD | SHIFT_RIGHT_LOGICAL
        | SHIFT_RIGHT_ARITHMETIC | SHIFT_LEFT_LOGICAL | BITWISE_OR | BITWISE_XOR | BITWISE_AND => {
            match (a, b) {
                (V::I(x), V::I(y)) => int_bin(o, *x, *y).map(V::I),
                _ if o == BITWISE_AND => sym_and(a, b),
                (V::S(_), _) | (_, V::S(_)) => Ok(V::opq(&[a, b])),
                _ => Err(format!("{} on {} and {}", op_name(o), a.show(), b.show())),
            }
        }
        I_EQUAL | I_NOT_EQUAL | U_GREATER_THAN | S_GREATER_THAN | U_GREATER_THAN_EQUAL
        | S_GREATER_THAN_EQUAL | U_LESS_THAN | S_LESS_THAN | U_LESS_THAN_EQUAL | S_LESS_THAN_EQUAL => {
            match (a, b) {
                (V::I(x), V::I(y)) => {
                    let (x, y, sx, sy) = (*x, *y, *x as i32, *y as i32);
                    Ok(V::B(match o {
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
                    }))
                }
                (V::S(_), _) | (_, V::S(_)) => Ok(V::sbool(&[a, b])),
                _ => Err(format!("{} on {} and {}", op_name(o), a.show(), b.show())),
            }
        }
        LOGICAL_AND | LOGICAL_OR | LOGICAL_EQUAL | LOGICAL_NOT_EQUAL => match (a, b) {
            (V::B(x), V::B(y)) => Ok(V::B(match o {
                LOGICAL_AND => *x && *y,
                LOGICAL_OR => *x || *y,
                LOGICAL_EQUAL => x == y,
                _ => x != y,
            })),
            (V::B(false), _) | (_, V::B(false)) if o == LOGICAL_AND => Ok(V::B(false)),
            (V::B(true), _) | (_, V::B(true)) if o == LOGICAL_OR => Ok(V::B(true)),
            (V::S(_), _) | (_, V::S(_)) => Ok(V::sbool(&[a, b])),
            _ => Err(format!("{} on {} and {}", op_name(o), a.show(), b.show())),
        },
        F_ADD | F_SUB | F_MUL | F_DIV => match (a, b) {
            (V::F(x), V::F(y)) => Ok(V::F(match o {
                F_ADD => x + y,
                F_SUB => x - y,
                F_MUL => x * y,
                _ => x / y,
            })),
            (V::S(_) | V::F(_), V::S(_) | V::F(_)) => Ok(V::opq(&[a, b])),
            _ => Err(format!("{} on {} and {}", op_name(o), a.show(), b.show())),
        },
        F_ORD_EQUAL | F_ORD_NOT_EQUAL | F_ORD_LESS_THAN | F_ORD_GREATER_THAN
        | F_ORD_LESS_THAN_EQUAL | F_ORD_GREATER_THAN_EQUAL => match (a, b) {
            (V::F(x), V::F(y)) => Ok(V::B(match o {
                F_ORD_EQUAL => x == y,
                F_ORD_NOT_EQUAL => x != y && !x.is_nan() && !y.is_nan(),
                F_ORD_LESS_THAN => x < y,
                F_ORD_GREATER_THAN => x > y,
                F_ORD_LESS_THAN_EQUAL => x <= y,
                _ => x >= y,
            })),
            (V::S(_) | V::F(_), V::S(_) | V::F(_)) => Ok(V::sbool(&[a, b])),
            _ => Err(format!("{} on {} and {}", op_name(o), a.show(), b.show())),
        },
        _ => Err(format!("unsupported binary {}", op_name(o))),
    }
}

fn op_name(o: u16) -> &'static str {
    crate::spirv::op_name(o).unwrap_or("?")
}

/// `a & b` with a symbolic operand: a pair of f16 halves masked by 0x0000 / 0xFFFF per half
/// keeps or zeroes each half; anything else is opaque.
fn sym_and(a: &V, b: &V) -> R<V> {
    let (s, m) = match (a, b) {
        (V::S(_), V::I(m)) => (a, *m),
        (V::I(m), V::S(_)) => (b, *m),
        _ => return Ok(V::opq(&[a, b])),
    };
    if m == 0 {
        return Ok(V::I(0));
    }
    if m == 0xffff_ffff {
        return Ok(s.clone());
    }
    if let V::S(sy) = s {
        if let Sym::Pair(lo, hi) = &**sy {
            let keep = |half: u32, x: &V| -> R<V> {
                match half {
                    0 => Ok(V::F(0.0)),
                    0xffff => Ok(x.clone()),
                    _ => Err(format!("partial mask 0x{half:04x} of an f16 half")),
                }
            };
            return Ok(V::S(Rc::new(Sym::Pair(keep(m & 0xffff, lo)?, keep(m >> 16, hi)?))));
        }
    }
    Ok(V::opq(&[a, b]))
}

pub(crate) fn int_bin(o: u16, x: u32, y: u32) -> R<u32> {
    use op::*;
    let (sx, sy) = (x as i32, y as i32);
    Ok(match o {
        I_ADD => x.wrapping_add(y),
        I_SUB => x.wrapping_sub(y),
        I_MUL => x.wrapping_mul(y),
        U_DIV => {
            if y == 0 { return Err("OpUDiv by zero (undefined)".into()); }
            x / y
        }
        U_MOD => {
            if y == 0 { return Err("OpUMod by zero (undefined)".into()); }
            x % y
        }
        S_DIV | S_REM | S_MOD => {
            if sy == 0 || (sx == i32::MIN && sy == -1) {
                return Err(format!("{} {sx} / {sy} (undefined)", op_name(o)));
            }
            (match o {
                S_DIV => sx / sy,
                S_REM => sx % sy,
                _ => {
                    let r = sx % sy;
                    if r != 0 && ((r < 0) != (sy < 0)) { r + sy } else { r }
                }
            }) as u32
        }
        SHIFT_RIGHT_LOGICAL | SHIFT_RIGHT_ARITHMETIC | SHIFT_LEFT_LOGICAL => {
            if y >= 32 { return Err(format!("shift by {y} (undefined)")); }
            match o {
                SHIFT_RIGHT_LOGICAL => x >> y,
                SHIFT_RIGHT_ARITHMETIC => (sx >> y) as u32,
                _ => x << y,
            }
        }
        BITWISE_OR => x | y,
        BITWISE_XOR => x ^ y,
        BITWISE_AND => x & y,
        _ => unreachable!(),
    })
}

fn scalar_un(o: u16, a: &V) -> R<V> {
    use op::*;
    match (o, a) {
        (S_NEGATE, V::I(x)) => Ok(V::I((*x as i32).wrapping_neg() as u32)),
        (NOT, V::I(x)) => Ok(V::I(!x)),
        (LOGICAL_NOT, V::B(b)) => Ok(V::B(!b)),
        (F_NEGATE, V::F(f)) => Ok(V::F(-f)),
        (IS_NAN, V::F(f)) => Ok(V::B(f.is_nan())),
        (IS_INF, V::F(f)) => Ok(V::B(f.is_infinite())),
        (CONVERT_U_TO_F, V::I(x)) => Ok(V::F(*x as f64)),
        (CONVERT_S_TO_F, V::I(x)) => Ok(V::F(*x as i32 as f64)),
        (LOGICAL_NOT | IS_NAN | IS_INF, V::S(_)) => Ok(V::sbool(&[a])),
        (_, V::S(_)) => Ok(V::opq(&[a])),
        _ => Err(format!("{} on {}", op_name(o), a.show())),
    }
}

/// GLSL.std.450 extended instructions used by the kernels.
fn ext_inst(n: u32, a: &[V]) -> R<V> {
    if a.iter().any(has_n) {
        let t = a.iter().find_map(|x| if let V::N(m) = x { Some(m.ty) } else { None }).unwrap();
        let ns: Vec<Num> = a.iter().map(|x| num::of(x, t)).collect::<R<_>>()?;
        let refs: Vec<&Num> = ns.iter().collect();
        let int = |f: &dyn Fn(&[u32]) -> u32| -> R<V> { Ok(num::ilift(NTy::I32, &refs, &|v| Ok(f(v)))?.v()) };
        return match n {
            38 => int(&|x| x[0].min(x[1])),
            41 => int(&|x| x[0].max(x[1])),
            39 => int(&|x| (x[0] as i32).min(x[1] as i32) as u32),
            42 => int(&|x| (x[0] as i32).max(x[1] as i32) as u32),
            44 => int(&|x| x[0].max(x[1]).min(x[2])),
            45 => int(&|x| (x[0] as i32).max(x[1] as i32).min(x[2] as i32) as u32),
            _ => Ok(num::fext(n, t, &refs)?.v()),
        };
    }
    let ints = |f: &dyn Fn(&[u32]) -> u32| -> R<V> {
        if a.iter().all(|x| matches!(x, V::I(_))) {
            let xs: Vec<u32> = a.iter().map(|x| x.as_u32().unwrap()).collect();
            Ok(V::I(f(&xs)))
        } else {
            Ok(V::opq(&a.iter().collect::<Vec<_>>()))
        }
    };
    let floats = |f: &dyn Fn(&[f64]) -> f64| -> R<V> {
        if a.iter().all(|x| matches!(x, V::F(_))) {
            let xs: Vec<f64> = a.iter().map(|x| if let V::F(f) = x { *f } else { 0.0 }).collect();
            Ok(V::F(f(&xs)))
        } else if a.iter().all(|x| matches!(x, V::F(_) | V::S(_))) {
            Ok(V::opq(&a.iter().collect::<Vec<_>>()))
        } else {
            Err(format!("GLSL.std.450 {n} on {:?}", a.iter().map(|x| x.show()).collect::<Vec<_>>()))
        }
    };
    match n {
        38 => ints(&|x| x[0].min(x[1])),
        41 => ints(&|x| x[0].max(x[1])),
        39 => ints(&|x| (x[0] as i32).min(x[1] as i32) as u32),
        42 => ints(&|x| (x[0] as i32).max(x[1] as i32) as u32),
        44 => ints(&|x| x[0].max(x[1]).min(x[2])),
        45 => ints(&|x| (x[0] as i32).max(x[1] as i32).min(x[2] as i32) as u32),
        2 => floats(&|x| {
            let r = x[0].round();
            if (x[0] - x[0].trunc()).abs() == 0.5 { 2.0 * (x[0] / 2.0).round() } else { r }
        }),
        4 => floats(&|x| x[0].abs()),
        8 => floats(&|x| x[0].floor()),
        37 => floats(&|x| x[0].min(x[1])),
        40 => floats(&|x| x[0].max(x[1])),
        43 => floats(&|x| x[0].max(x[1]).min(x[2])),
        _ => Err(format!("unsupported GLSL.std.450 instruction {n}")),
    }
}

pub fn ext_inst_lifted(n: u32, a: &[V]) -> R<V> {
    if let Some(len) = a.iter().find_map(|x| if let V::C(xs) = x { Some(xs.len()) } else { None }) {
        let mut out = Vec::with_capacity(len);
        for i in 0..len {
            let lane: Vec<V> = a
                .iter()
                .map(|x| match x {
                    V::C(xs) => xs[i].clone(),
                    s => s.clone(),
                })
                .collect();
            out.push(ext_inst(n, &lane)?);
        }
        Ok(V::vec(out))
    } else {
        ext_inst(n, a)
    }
}

pub fn get_path(v: &V, path: &[u32]) -> R<V> {
    let mut cur = v;
    for &i in path {
        match cur {
            V::C(xs) => cur = xs.get(i as usize).ok_or_else(|| format!("index {i} out of range ({})", xs.len()))?,
            _ => return Err(format!("indexing a non-composite {}", cur.show())),
        }
    }
    Ok(cur.clone())
}

pub fn set_path(v: &mut V, path: &[u32], x: V) -> R<()> {
    if path.is_empty() {
        *v = x;
        return Ok(());
    }
    match v {
        V::C(xs) => {
            let xs = Rc::make_mut(xs);
            let n = xs.len();
            let slot = xs.get_mut(path[0] as usize).ok_or_else(|| format!("index {} out of range ({n})", path[0]))?;
            set_path(slot, &path[1..], x)
        }
        _ => Err("store into a non-composite".into()),
    }
}

/// Who performs a Workgroup-memory access. Scalar accesses: the invocation. Cooperative-matrix
/// loads and stores: the Vulkan memory model lets an implementation-dependent invocation of the
/// subgroup perform each location's access of each dynamic instance, so every dynamic instance
/// (subgroup, ordinal of the cooperative operation in that subgroup) is its own agent, distinct
/// from every invocation and from the subgroup's other cooperative operations. This is stricter
/// than `Races.lean`, whose agent is the subgroup.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Agent {
    Inv(u32),
    Coop(u32, u32),
}

#[derive(Clone, Debug, PartialEq)]
pub enum Status {
    Running,
    Barrier(usize),
    Done,
}

struct Frame {
    ret_pc: usize,
    ret_block: Id,
    ret_prev: Id,
    result: Option<Id>,
}

/// One invocation.
pub struct Inv {
    vals: HashMap<Id, V>,
    pub inputs: HashMap<Id, V>,
    private: HashMap<Id, V>,
    frames: Vec<Frame>,
    pc: usize,
    cur: Id,
    prev: Id,
    pub status: Status,
    /// JSON fragment naming the agent in events, e.g. `"inv":5` or `"g":[3,1]`.
    pub agent: String,
    pub lid: u32,
    pub sg: u32,
    coop_ops: Vec<String>,
    /// dynamic cooperative-matrix load / store instances executed so far
    coop_seq: u32,
    /// Parameter provenance (see `Tags`): the parameter reads each SSA value depends on.
    tags: HashMap<Id, Tags>,
    /// Provenance of the contents of Function / Private variables: (path, tags) entries per variable.
    mtags: HashMap<Id, Vec<(Vec<u32>, Tags)>>,
}

/// The parameter values (indices into `Machine::pkeys`: built-in, UBO field or push-constant
/// field, with the path and the value read) a value depends on, sorted. Loads of Input, Uniform
/// and PushConstant storage create a tag; instructions that compute from tagged operands pass
/// the union on and record a *use* (`Machine::use_tags`); instructions that only move a value
/// (OpCopyObject, OpPhi, composite construct / extract / insert, vector shuffle, a store into a
/// Function or Private variable and the load back) pass the tags on without a use.
pub type Tags = Rc<Vec<u32>>;

fn tunion(parts: &[Option<Tags>]) -> Option<Tags> {
    let mut v: Vec<u32> = Vec::new();
    for t in parts.iter().flatten() {
        v.extend(t.iter().cloned());
    }
    if v.is_empty() {
        return None;
    }
    v.sort();
    v.dedup();
    Some(Rc::new(v))
}

fn path_overlaps(a: &[u32], b: &[u32]) -> bool {
    let n = a.len().min(b.len());
    a[..n] == b[..n]
}

/// How the interpreter talks to the resources of one dispatch.
pub trait Io {
    /// Name of the resource at `binding` (for events).
    fn name(&self, binding: u32) -> String;
    /// Texel of an OpImageFetch (vec4), or an error if the coordinate is unsupported.
    fn fetch(&mut self, binding: u32, coord: &[i32], diags: &mut Vec<String>) -> R<V>;
    /// Element `path` (after the block member index) of a storage buffer, of type `ty`.
    fn buf_load(&mut self, binding: u32, path: &[u32], diags: &mut Vec<String>) -> R<V>;
    fn buf_store(&mut self, binding: u32, path: &[u32], val: &V, diags: &mut Vec<String>) -> R<()>;
    fn image_write(&mut self, binding: u32, coord: &[i32], texel: &V, diags: &mut Vec<String>) -> R<()>;
    /// Bounds of an image at `binding` for the out-of-bounds check (None: not checked).
    fn extent(&self, binding: u32) -> Option<Vec<i64>>;
    /// Name of member `m` of the push-constant block (for `param` events).
    fn push_name(&self, m: u32) -> String;
}

/// Names of the built-ins the kernels read (SPIR-V BuiltIn numbers).
pub fn builtin_name(b: u32) -> Option<&'static str> {
    Some(match b {
        24 => "NumWorkgroups",
        26 => "WorkgroupId",
        27 => "LocalInvocationId",
        28 => "GlobalInvocationId",
        40 => "SubgroupId",
        _ => return None,
    })
}

#[derive(Default, Clone)]
pub struct Coverage {
    pub exec: Vec<u64>,
    pub br: HashMap<usize, [u64; 2]>,
    pub sw: HashMap<(usize, Id), u64>,
    /// per OpSelect: lanes with condition true, false, symbolic
    pub sel: HashMap<usize, [u64; 3]>,
}

impl Coverage {
    pub fn new(n: usize) -> Self {
        Coverage { exec: vec![0; n], ..Default::default() }
    }
    pub fn merge(&mut self, o: &Coverage) {
        for (a, b) in self.exec.iter_mut().zip(&o.exec) {
            *a += b;
        }
        for (k, v) in &o.br {
            let e = self.br.entry(*k).or_default();
            e[0] += v[0];
            e[1] += v[1];
        }
        for (k, v) in &o.sw {
            *self.sw.entry(*k).or_default() += v;
        }
        for (k, v) in &o.sel {
            let e = self.sel.entry(*k).or_default();
            for i in 0..3 {
                e[i] += v[i];
            }
        }
    }
}

/// The numeric pass (item 9): input labels to f16 bits, and the coopMatMulAdd implementation.
pub struct NumCtx<'a> {
    pub label: &'a mut dyn FnMut(&str) -> R<u16>,
    pub mma: &'a dyn num::MmaModel,
    /// accumulator values by (the previous values' vector, by identity, or 0 for the zero
    /// matrix; A fragment; B fragment): within one work group a fragment name (interval and
    /// offset) determines its data, and every vector here stays alive, so the key determines
    /// the result
    cache: HashMap<(usize, String, String), Rc<Vec<u32>>>,
}

impl<'a> NumCtx<'a> {
    pub fn new(label: &'a mut dyn FnMut(&str) -> R<u16>, mma: &'a dyn num::MmaModel) -> Self {
        NumCtx { label, mma, cache: HashMap::new() }
    }
}

/// A Workgroup access recorded for the race check.
#[derive(Default)]
struct Access {
    readers: BTreeSet<Agent>,
    writers: BTreeSet<Agent>,
}

pub struct Machine<'p, 'm> {
    pub p: &'p Prog<'m>,
    pub io: &'p mut dyn Io,
    pub shared: HashMap<Id, V>,
    /// Uniform / PushConstant contents by variable.
    pub uniforms: HashMap<Id, V>,
    pub iv: u32,
    pub events: Vec<String>,
    pub diags: Vec<String>,
    pub cov: Coverage,
    access: HashMap<(Id, u32), Access>,
    /// Every Workgroup access of the group: (interval, agent, uvec4 index, is write).
    pub shared_log: BTreeSet<(u32, Agent, u32, bool)>,
    /// Ordinal (1-based, in module order) of each OpControlBarrier / OpMemoryBarrier.
    bar_ord: HashMap<usize, (char, usize)>,
    /// The parameter values read so far: `"src":..,"at":..,"val":..` of the `param` event.
    pkeys: Vec<String>,
    pkey_ix: HashMap<String, u32>,
    /// (interval, agent, parameter value) of every use already logged as a `puse` event.
    uses: BTreeSet<(u32, String, u32)>,
    /// Tags of the value the last `load` returned.
    load_tags: Option<Tags>,
    /// Log the data image fetches, buffer loads and coopMatLoads move (`"data"`: labels).
    pub log_data: bool,
    /// The numeric pass: data are numbers, events carry `"num"` (as the last field).
    pub num: Option<NumCtx<'p>>,
}

impl<'p, 'm> Machine<'p, 'm> {
    pub fn new(p: &'p Prog<'m>, io: &'p mut dyn Io) -> R<Self> {
        let mut shared = HashMap::new();
        for ins in &p.m.insts {
            if ins.op == op::VARIABLE && ins.w[2] == sc::WORKGROUP {
                let Ty::Ptr { t, .. } = p.ty(ins.w[0]).clone() else { unreachable!() };
                shared.insert(ins.w[1], p.fill(t, &V::atom("uninit"))?);
            }
        }
        let mut bar_ord = HashMap::new();
        let (mut nc, mut nm) = (0, 0);
        for (k, ins) in p.m.insts.iter().enumerate() {
            if ins.op == op::CONTROL_BARRIER {
                nc += 1;
                bar_ord.insert(k, ('s', nc));
            } else if ins.op == op::MEMORY_BARRIER {
                nm += 1;
                bar_ord.insert(k, ('m', nm));
            }
        }
        Ok(Machine {
            p,
            io,
            shared,
            uniforms: HashMap::new(),
            iv: 0,
            events: Vec::new(),
            diags: Vec::new(),
            cov: Coverage::new(p.m.insts.len()),
            access: HashMap::new(),
            shared_log: BTreeSet::new(),
            bar_ord,
            pkeys: Vec::new(),
            pkey_ix: HashMap::new(),
            uses: BTreeSet::new(),
            load_tags: None,
            log_data: false,
            num: None,
        })
    }

    /// Variable with the given storage class and binding (None: the only one of that class).
    pub fn var(&self, storage: u32, binding: Option<u32>) -> Option<Id> {
        self.p.m.insts.iter().find_map(|i| {
            (i.op == op::VARIABLE && i.w[2] == storage && (binding.is_none() || self.p.m.binding(i.w[1]) == binding))
                .then(|| i.w[1])
        })
    }

    pub fn new_inv(&self, lid: u32, sg: u32, agent: String, builtins: &HashMap<u32, V>) -> R<Inv> {
        let m = self.p.m;
        let f = m.entry_function();
        let start = self.p.func_start[&f];
        let mut inputs = HashMap::new();
        let mut private = HashMap::new();
        for ins in &m.insts {
            if ins.op != op::VARIABLE {
                continue;
            }
            let id = ins.w[1];
            match ins.w[2] {
                sc::INPUT => {
                    let b = m.builtin(id).ok_or("Input variable without BuiltIn")?;
                    let v = builtins.get(&b).ok_or_else(|| format!("builtin {b} not provided"))?;
                    inputs.insert(id, v.clone());
                }
                sc::PRIVATE => {
                    let Ty::Ptr { t, .. } = self.p.ty(ins.w[0]).clone() else { unreachable!() };
                    let init = if ins.w.len() > 3 { self.p.consts[&ins.w[3]].clone() } else { self.p.fill(t, &V::Undef)? };
                    private.insert(id, init);
                }
                _ => {}
            }
        }
        // first label of the entry function
        let mut pc = start;
        while m.insts[pc].op != op::LABEL {
            pc += 1;
        }
        Ok(Inv {
            vals: HashMap::new(),
            inputs,
            private,
            frames: Vec::new(),
            pc: pc + 1,
            cur: m.insts[pc].w[0],
            prev: 0,
            status: Status::Running,
            agent,
            lid,
            sg,
            coop_ops: Vec::new(),
            coop_seq: 0,
            tags: HashMap::new(),
            mtags: HashMap::new(),
        })
    }

    fn val(&self, inv: &Inv, id: Id) -> R<V> {
        if let Some(v) = self.p.consts.get(&id) {
            return Ok(v.clone());
        }
        if let Some(v) = inv.vals.get(&id) {
            return Ok(v.clone());
        }
        // global variables evaluate to pointers
        let ins = self.p.m.inst(id);
        if ins.op == op::VARIABLE {
            let Ty::Ptr { sc, t } = self.p.ty(ins.w[0]).clone() else { unreachable!() };
            return Ok(V::P(Ptr { var: id, sc, path: vec![], ty: t }));
        }
        Err(format!("%{id} used before definition"))
    }

    /// The numeric pass: the input atoms of `v` (of type `t`) as numbers, through the label map.
    fn numify(&mut self, v: &V, t: Id) -> R<V> {
        let p = self.p;
        let Some(nc) = self.num.as_mut() else { return Ok(v.clone()) };
        fn go(p: &Prog, nc: &mut NumCtx, v: &V, t: Id) -> R<V> {
            match v {
                V::C(xs) => {
                    let e = match p.ty(t) {
                        Ty::Vec { e, .. } => *e,
                        x => return Err(format!("numify a composite of type {x:?}")),
                    };
                    Ok(V::vec(xs.iter().map(|x| go(p, nc, x, e)).collect::<R<_>>()?))
                }
                V::S(s) => match &**s {
                    Sym::Atom(l) => {
                        let bits = (nc.label)(l)?;
                        match p.ty(t) {
                            Ty::Float { w: 16 } => Ok(Num::one(NTy::F16, bits as u32).v()),
                            Ty::Float { w: 32 } => Ok(Num::one(NTy::F32, (f16_value(bits) as f32).to_bits()).v()),
                            x => Err(format!("input element {l} of type {x:?}")),
                        }
                    }
                    _ => Err(format!("numify {}", v.show())),
                },
                V::F(_) | V::I(_) => Ok(v.clone()),
                _ => Err(format!("numify {}", v.show())),
            }
        }
        go(p, nc, v, t)
    }

    fn ev(&mut self, inv: &Inv, body: String) {
        self.events.push(format!("{{\"iv\":{},{},{}}}", self.iv, inv.agent, body));
    }

    /// A read of a built-in, a UBO field or a push-constant field (`"k":"param"`): which
    /// field and which value. Floats are opaque (the host passes them through unchanged).
    fn param(&mut self, inv: &Inv, name: &str, path: &[u32], v: &V) -> Tags {
        let val = match v {
            V::I(x) => x.to_string(),
            V::C(xs) => format!(
                "[{}]",
                xs.iter().map(|x| match x { V::I(i) => i.to_string(), _ => "\"opaque\"".to_string() }).collect::<Vec<_>>().join(",")
            ),
            _ => "\"opaque\"".to_string(),
        };
        let key = format!("\"src\":\"{name}\",\"at\":{},\"val\":{val}", ints_str(&path.iter().map(|x| *x as i32).collect::<Vec<_>>()));
        self.ev(inv, format!("\"k\":\"param\",{key}"));
        let n = self.pkeys.len() as u32;
        let ix = *self.pkey_ix.entry(key.clone()).or_insert(n);
        if ix == n {
            self.pkeys.push(key);
        }
        Rc::new(vec![ix])
    }

    /// The tags of the value of SSA id `id` (constants and untagged values have none).
    fn tg(&self, inv: &Inv, id: Id) -> Option<Tags> {
        inv.tags.get(&id).cloned()
    }

    fn tg_ids(&self, inv: &Inv, ids: &[Id]) -> Option<Tags> {
        tunion(&ids.iter().map(|i| self.tg(inv, *i)).collect::<Vec<_>>())
    }

    fn set_tg(inv: &mut Inv, id: Id, t: Option<Tags>) {
        match t {
            Some(t) => {
                inv.tags.insert(id, t);
            }
            None => {
                inv.tags.remove(&id);
            }
        }
    }

    /// The current instruction computes from (or addresses memory with) values that depend on
    /// these parameter reads: log a `puse` event once per (interval, agent, parameter value).
    fn use_tags(&mut self, inv: &Inv, t: &Option<Tags>) {
        if let Some(t) = t {
            for k in t.iter() {
                if self.uses.insert((self.iv, inv.agent.clone(), *k)) {
                    let key = self.pkeys[*k as usize].clone();
                    self.ev(inv, format!("\"k\":\"puse\",{key}"));
                }
            }
        }
    }

    /// Use of the operands `ids` by the current instruction, and the union of their tags.
    fn use_ids(&mut self, inv: &Inv, ids: &[Id]) -> Option<Tags> {
        let t = self.tg_ids(inv, ids);
        self.use_tags(inv, &t);
        t
    }

    fn touch(&mut self, var: Id, addr: u32, who: Agent, write: bool) {
        self.shared_log.insert((self.iv, who, addr, write));
        let a = self.access.entry((var, addr)).or_default();
        if write { a.writers.insert(who); } else { a.readers.insert(who); }
    }

    /// End of a barrier interval: race check over the recorded Workgroup accesses.
    fn close_interval(&mut self, invs: &mut [Inv]) -> R<()> {
        let mut races = Vec::new();
        for ((var, addr), a) in &self.access {
            for w in &a.writers {
                if let Some(o) = a.writers.iter().chain(a.readers.iter()).find(|x| *x != w) {
                    races.push(format!("race in interval {}: %{var}[{addr}] written by {w:?}, accessed by {o:?}", self.iv));
                    break;
                }
            }
        }
        races.sort();
        self.diags.extend(races);
        self.access.clear();
        // cooperative operations: identical within each subgroup, logged once per subgroup
        let mut by_sg: std::collections::BTreeMap<u32, Vec<usize>> = Default::default();
        for (k, inv) in invs.iter().enumerate() {
            by_sg.entry(inv.sg).or_default().push(k);
        }
        for (sg, members) in by_sg {
            let first = &invs[members[0]].coop_ops;
            for &k in &members[1..] {
                let strip = |ops: &Vec<String>| -> Vec<String> {
                    ops.iter().map(|o| o.split(",\"res\":").next().unwrap_or(o).to_string()).collect()
                };
                if invs[k].coop_ops != *first && strip(&invs[k].coop_ops) == strip(first) {
                    // the same operations on different data: the loads raced with a store
                    self.diags.push(format!(
                        "interval {}: invocations of subgroup {sg} compute different cooperative-matrix contents",
                        self.iv
                    ));
                } else if invs[k].coop_ops != *first {
                    return Err(format!(
                        "interval {}: invocations of subgroup {sg} issue different cooperative-matrix operations",
                        self.iv
                    ));
                }
            }
            for e in first.clone() {
                self.events.push(format!("{{\"iv\":{},\"sg\":{sg},{e}}}", self.iv));
            }
            for &k in &members {
                invs[k].coop_ops.clear();
            }
        }
        Ok(())
    }

    /// Run all invocations of a work group to completion in barrier-interval lockstep.
    pub fn run_group(&mut self, invs: &mut [Inv]) -> R<()> {
        loop {
            for k in 0..invs.len() {
                if invs[k].status != Status::Done {
                    invs[k].status = Status::Running;
                    self.run(&mut invs[k])?;
                }
            }
            self.close_interval(invs)?;
            let done = invs.iter().filter(|i| i.status == Status::Done).count();
            if done == invs.len() {
                return Ok(());
            }
            let bars: BTreeSet<usize> = invs
                .iter()
                .filter_map(|i| if let Status::Barrier(b) = i.status { Some(b) } else { None })
                .collect();
            if done > 0 {
                return Err(format!(
                    "interval {}: {done} invocations returned while {} wait at a barrier (non-uniform barrier)",
                    self.iv,
                    invs.len() - done
                ));
            }
            if bars.len() != 1 {
                return Err(format!("interval {}: invocations wait at different barriers {bars:?}", self.iv));
            }
            self.iv += 1;
        }
    }

    fn jump(&mut self, inv: &mut Inv, target: Id) -> R<()> {
        let m = self.p.m;
        let at = *m.def.get(&target).ok_or("branch to undefined label")?;
        inv.prev = inv.cur;
        inv.cur = target;
        inv.pc = at + 1;
        // phis evaluated in parallel on entry
        let mut news = Vec::new();
        while m.insts[inv.pc].op == op::PHI {
            let ins = &m.insts[inv.pc];
            self.cov.exec[inv.pc] += 1;
            let mut found = None;
            let mut tag = None;
            for pair in ins.w[2..].chunks(2) {
                if pair[1] == inv.prev {
                    found = Some(self.val(inv, pair[0])?);
                    tag = self.tg(inv, pair[0]);
                }
            }
            news.push((ins.w[1], found.ok_or("OpPhi without an entry for the predecessor")?, tag));
            inv.pc += 1;
        }
        for (id, v, t) in news {
            inv.vals.insert(id, v);
            Self::set_tg(inv, id, t);
        }
        Ok(())
    }

    fn ptr(&self, inv: &Inv, id: Id) -> R<Ptr> {
        match self.val(inv, id)? {
            V::P(p) => Ok(p),
            v => Err(format!("expected a pointer, got {}", v.show())),
        }
    }

    fn load(&mut self, inv: &mut Inv, p: &Ptr) -> R<V> {
        self.load_tags = None;
        match p.sc {
            sc::INPUT => {
                let v = get_path(&inv.inputs[&p.var], &p.path)?;
                let b = self.p.m.builtin(p.var).ok_or("Input variable without BuiltIn")?;
                let name = builtin_name(b).ok_or_else(|| format!("unnamed BuiltIn {b}"))?;
                self.load_tags = Some(self.param(inv, name, &p.path, &v));
                Ok(v)
            }
            sc::PRIVATE | sc::FUNCTION => {
                let parts: Vec<Option<Tags>> = inv
                    .mtags
                    .get(&p.var)
                    .map(|es| es.iter().filter(|(q, _)| path_overlaps(q, &p.path)).map(|(_, t)| Some(t.clone())).collect())
                    .unwrap_or_default();
                self.load_tags = tunion(&parts);
                get_path(&inv.private[&p.var], &p.path)
            }
            sc::UNIFORM | sc::PUSH_CONSTANT => {
                let u = self.uniforms.get(&p.var).ok_or_else(|| format!("no contents for uniform %{}", p.var))?;
                let v = get_path(u, &p.path)?;
                let name = if p.sc == sc::UNIFORM {
                    let b = self.p.m.binding(p.var).ok_or("Uniform without binding")?;
                    self.io.name(b)
                } else {
                    // member index of the push-constant block, then the path inside the member
                    let m = *p.path.first().ok_or("load of the whole push-constant block")?;
                    self.io.push_name(m)
                };
                let path: &[u32] = if p.sc == sc::UNIFORM { &p.path[p.path.len().min(1)..] } else { &p.path[1..] };
                self.load_tags = Some(self.param(inv, &name, path, &v));
                Ok(v)
            }
            sc::UNIFORM_CONSTANT => {
                let b = self.p.m.binding(p.var).ok_or("UniformConstant without binding")?;
                Ok(V::Img(b))
            }
            sc::WORKGROUP => {
                let addr = *p.path.first().ok_or("load of a whole Workgroup array")?;
                let v = get_path(&self.shared[&p.var], &p.path).map_err(|e| format!("Workgroup load: {e}"))?;
                self.touch(p.var, addr, Agent::Inv(inv.lid), false);
                let lane = if p.path.len() > 1 { format!(",\"lane\":{}", p.path[1]) } else { String::new() };
                let nm = if self.num.is_some() { format!(",\"num\":{}", num::json(&v)) } else { String::new() };
                self.ev(inv, format!("\"k\":\"shld\",\"at\":{addr}{lane},\"val\":{}{nm}", fmt_words(&v)));
                Ok(v)
            }
            sc::STORAGE_BUFFER => {
                let b = self.p.m.binding(p.var).ok_or("StorageBuffer without binding")?;
                if p.path.len() < 2 || p.path[0] != 0 {
                    return Err("unsupported storage-buffer access path".into());
                }
                let v = self.io.buf_load(b, &p.path[1..], &mut self.diags)?;
                let name = self.io.name(b);
                let data = if self.log_data { format!(",\"data\":{}", fmt_halves(&v)) } else { String::new() };
                self.ev(inv, format!("\"k\":\"bufld\",\"buf\":\"{name}\",\"at\":{}{data}", path_str(&p.path[1..])));
                self.numify(&v, p.ty)
            }
            s => Err(format!("load from storage class {s}")),
        }
    }

    fn store(&mut self, inv: &mut Inv, p: &Ptr, v: V, store_tags: Option<Tags>) -> R<()> {
        match p.sc {
            sc::PRIVATE | sc::FUNCTION => {
                let es = inv.mtags.entry(p.var).or_default();
                es.retain(|(q, _)| !(q.len() >= p.path.len() && q[..p.path.len()] == p.path[..]));
                if let Some(t) = store_tags {
                    es.push((p.path.clone(), t));
                }
                set_path(inv.private.get_mut(&p.var).unwrap(), &p.path, v)
            }
            sc::WORKGROUP => {
                let addr = *p.path.first().ok_or("store of a whole Workgroup array")?;
                let lane = if p.path.len() > 1 { format!(",\"lane\":{}", p.path[1]) } else { String::new() };
                let nm = if self.num.is_some() { format!(",\"num\":{}", num::json(&v)) } else { String::new() };
                self.ev(inv, format!("\"k\":\"shst\",\"at\":{addr}{lane},\"val\":{}{nm}", fmt_halves(&v)));
                self.touch(p.var, addr, Agent::Inv(inv.lid), true);
                set_path(self.shared.get_mut(&p.var).unwrap(), &p.path, v).map_err(|e| format!("Workgroup store: {e}"))
            }
            sc::STORAGE_BUFFER => {
                let b = self.p.m.binding(p.var).ok_or("StorageBuffer without binding")?;
                if p.path.len() < 2 || p.path[0] != 0 {
                    return Err("unsupported storage-buffer access path".into());
                }
                let name = self.io.name(b);
                self.ev(
                    inv,
                    format!("\"k\":\"bufst\",\"buf\":\"{name}\",\"at\":{},\"val\":{}", path_str(&p.path[1..]), fmt_halves(&v)),
                );
                self.io.buf_store(b, &p.path[1..], &v, &mut self.diags)
            }
            s => Err(format!("store to storage class {s}")),
        }
    }

    fn coord(&self, v: &V) -> R<Vec<i32>> {
        match v {
            V::I(x) => Ok(vec![*x as i32]),
            V::C(xs) => xs.iter().map(|x| x.as_u32().map(|u| u as i32)).collect(),
            _ => Err(format!("symbolic image coordinate {}", v.show())),
        }
    }

    fn check_extent(&mut self, b: u32, c: &[i32], what: &str) {
        if let Some(ext) = self.io.extent(b) {
            if c.iter().zip(&ext).any(|(x, e)| (*x as i64) < 0 || (*x as i64) >= *e) {
                self.diags.push(format!("out-of-bounds {what} of {} at {c:?} (extent {ext:?})", self.io.name(b)));
            }
        }
    }

    fn coop_type(&self, t: Id) -> R<(u32, u32, u32, u32)> {
        match self.p.ty(t).clone() {
            Ty::Coop { comp, rows, cols, usage, .. } => {
                let bits = match self.p.ty(comp) { Ty::Float { w } | Ty::Int { w, .. } => *w, _ => 0 };
                Ok((self.p.const_u32(rows)?, self.p.const_u32(cols)?, self.p.const_u32(usage)?, bits))
            }
            _ => Err("not a cooperative-matrix type".into()),
        }
    }

    /// uvec4 elements of a row-major cooperative-matrix access (offset and stride in elements
    /// of the pointed-to array; 16-byte elements).
    fn coop_footprint(&self, at: u32, stride: u32, rows: u32, cols: u32, bits: u32) -> Vec<u32> {
        let per_row = (cols * bits / 8).div_ceil(16);
        let mut out = Vec::new();
        for r in 0..rows {
            for c in 0..per_row {
                out.push(at + r * stride + c);
            }
        }
        out
    }

    /// Execute until the invocation reaches a control barrier or returns.
    pub fn run(&mut self, inv: &mut Inv) -> R<()> {
        let m = self.p.m;
        loop {
            let k = inv.pc;
            let ins: &Inst = &m.insts[k];
            self.cov.exec[k] += 1;
            let w = &ins.w;
            inv.pc += 1;
            match ins.op {
                op::SELECTION_MERGE | op::LOOP_MERGE | op::LINE | op::NO_LINE | op::NOP => {}
                op::BRANCH => self.jump(inv, w[0])?,
                op::BRANCH_CONDITIONAL => {
                    self.use_ids(inv, &[w[0]]);
                    let c = self.val(inv, w[0])?.as_bool().map_err(|e| format!("branch at word {}: {e}", ins.word))?;
                    self.cov.br.entry(k).or_default()[if c { 0 } else { 1 }] += 1;
                    self.jump(inv, if c { w[1] } else { w[2] })?;
                }
                op::SWITCH => {
                    self.use_ids(inv, &[w[0]]);
                    let sel = self.val(inv, w[0])?.as_u32()?;
                    let mut target = w[1];
                    for pair in w[2..].chunks(2) {
                        if pair[0] == sel {
                            target = pair[1];
                        }
                    }
                    *self.cov.sw.entry((k, target)).or_default() += 1;
                    self.jump(inv, target)?;
                }
                op::RETURN | op::RETURN_VALUE => {
                    let rv = if ins.op == op::RETURN_VALUE { Some(self.val(inv, w[0])?) } else { None };
                    let rtag = if ins.op == op::RETURN_VALUE { self.tg(inv, w[0]) } else { None };
                    match inv.frames.pop() {
                        None => {
                            self.ev(inv, "\"k\":\"ret\"".into());
                            inv.status = Status::Done;
                            return Ok(());
                        }
                        Some(f) => {
                            if let (Some(r), Some(v)) = (f.result, rv) {
                                inv.vals.insert(r, v);
                                Self::set_tg(inv, r, rtag);
                            }
                            inv.pc = f.ret_pc;
                            inv.cur = f.ret_block;
                            inv.prev = f.ret_prev;
                        }
                    }
                }
                op::KILL | op::UNREACHABLE => return Err(format!("{} reached", op_name(ins.op))),
                op::FUNCTION_CALL => {
                    let callee = w[2];
                    let args: Vec<V> = w[3..].iter().map(|a| self.val(inv, *a)).collect::<R<_>>()?;
                    inv.frames.push(Frame { ret_pc: inv.pc, ret_block: inv.cur, ret_prev: inv.prev, result: Some(w[1]) });
                    let mut pc = self.p.func_start[&callee] + 1;
                    let mut ai = 0;
                    while m.insts[pc].op == op::FUNCTION_PARAMETER {
                        let t = self.tg(inv, w[3 + ai]);
                        Self::set_tg(inv, m.insts[pc].w[1], t);
                        inv.vals.insert(m.insts[pc].w[1], args[ai].clone());
                        ai += 1;
                        pc += 1;
                    }
                    if m.insts[pc].op != op::LABEL {
                        return Err("function body does not start with a label".into());
                    }
                    inv.prev = 0;
                    inv.cur = m.insts[pc].w[0];
                    inv.pc = pc + 1;
                }
                op::VARIABLE => {
                    // Function-storage variable
                    let Ty::Ptr { sc: s, t } = self.p.ty(w[0]).clone() else { unreachable!() };
                    let init = if w.len() > 3 { self.val(inv, w[3])? } else { self.p.fill(t, &V::Undef)? };
                    inv.private.insert(w[1], init);
                    inv.mtags.remove(&w[1]);
                    if w.len() > 3 {
                        if let Some(t) = self.tg(inv, w[3]) {
                            inv.mtags.insert(w[1], vec![(vec![], t)]);
                        }
                    }
                    inv.vals.insert(w[1], V::P(Ptr { var: w[1], sc: s, path: vec![], ty: t }));
                }
                op::ACCESS_CHAIN | op::IN_BOUNDS_ACCESS_CHAIN => {
                    let base = self.ptr(inv, w[2])?;
                    let mut path = base.path.clone();
                    for i in &w[3..] {
                        path.push(self.val(inv, *i)?.as_u32().map_err(|e| format!("access-chain index: {e}"))?);
                    }
                    let ty = self.p.walk(base.ty, &path[base.path.len()..])?;
                    // the pointer depends on its base's provenance and on the indices (a use of them)
                    let idx = self.use_ids(inv, &w[3..]);
                    let t = tunion(&[self.tg(inv, w[2]), idx]);
                    Self::set_tg(inv, w[1], t);
                    inv.vals.insert(w[1], V::P(Ptr { var: base.var, sc: base.sc, path, ty }));
                }
                op::LOAD => {
                    let p = self.ptr(inv, w[2])?;
                    let pt = self.use_ids(inv, &[w[2]]);
                    let v = self.load(inv, &p)?;
                    let t = tunion(&[pt, self.load_tags.take()]);
                    Self::set_tg(inv, w[1], t);
                    inv.vals.insert(w[1], v);
                }
                op::STORE => {
                    let p = self.ptr(inv, w[0])?;
                    let v = self.val(inv, w[1])?;
                    // a store into a Function / Private variable only moves the value (the variable
                    // keeps its tags); a store anywhere else, and the address, are uses
                    self.use_ids(inv, &[w[0]]);
                    let local = p.sc == sc::PRIVATE || p.sc == sc::FUNCTION;
                    let vt = if local { self.tg(inv, w[1]) } else { self.use_ids(inv, &[w[1]]) };
                    let st = tunion(&[vt, self.tg(inv, w[0])]);
                    self.store(inv, &p, v, st)?;
                }
                op::IMAGE | op::SAMPLED_IMAGE | op::COPY_OBJECT => {
                    let v = self.val(inv, w[2])?;
                    let t = self.tg(inv, w[2]);
                    Self::set_tg(inv, w[1], t);
                    inv.vals.insert(w[1], v);
                }
                op::IMAGE_FETCH => {
                    let V::Img(b) = self.val(inv, w[2])? else { return Err("OpImageFetch on a non-image".into()) };
                    self.use_ids(inv, &[w[3]]);
                    let c = self.coord(&self.val(inv, w[3])?)?;
                    if w.len() > 4 {
                        if w[4] != 2 || self.val(inv, w[5])? != V::I(0) {
                            return Err("OpImageFetch with operands other than Lod 0".into());
                        }
                    }
                    self.check_extent(b, &c, "fetch");
                    let name = self.io.name(b);
                    let v = self.io.fetch(b, &c, &mut self.diags)?;
                    let data = if self.log_data { format!(",\"data\":{}", fmt_halves(&v)) } else { String::new() };
                    self.ev(inv, format!("\"k\":\"fetch\",\"img\":\"{name}\",\"at\":{}{data}", ints_str(&c)));
                    let v = self.numify(&v, w[0])?;
                    inv.vals.insert(w[1], v);
                }
                op::IMAGE_WRITE => {
                    let V::Img(b) = self.val(inv, w[0])? else { return Err("OpImageWrite on a non-image".into()) };
                    self.use_ids(inv, &[w[1], w[2]]);
                    let c = self.coord(&self.val(inv, w[1])?)?;
                    if w.len() > 3 {
                        return Err("OpImageWrite with image operands".into());
                    }
                    let t = self.val(inv, w[2])?;
                    self.check_extent(b, &c, "write");
                    let name = self.io.name(b);
                    // the numeric pass: the permitted f16 bits of each lane after the conversion
                    // to the image's format (rgba16f)
                    let nm = if self.num.is_some() {
                        let lanes = t.comps()?.iter().map(|x| Ok(num::json(&num::fconvert(NTy::F16, &num::of(x, NTy::F32)?)?.v()))).collect::<R<Vec<_>>>()?;
                        format!(",\"num\":[{}]", lanes.join(","))
                    } else {
                        String::new()
                    };
                    self.ev(inv, format!("\"k\":\"imst\",\"img\":\"{name}\",\"at\":{},\"val\":{}{nm}", ints_str(&c), fmt_lanes(&t)));
                    self.io.image_write(b, &c, &t, &mut self.diags)?;
                }
                op::CONTROL_BARRIER | op::MEMORY_BARRIER => {
                    let (kind, n) = self.bar_ord[&k];
                    let ids: Vec<u32> = w.iter().map(|i| self.p.const_u32(*i)).collect::<R<_>>()?;
                    if ins.op == op::CONTROL_BARRIER {
                        self.ev(inv, format!("\"k\":\"bar\",\"b\":\"{kind}{n}\",\"ex\":{},\"mem\":{},\"sem\":{}", ids[0], ids[1], ids[2]));
                        inv.status = Status::Barrier(k);
                        return Ok(());
                    }
                    self.ev(inv, format!("\"k\":\"membar\",\"b\":\"{kind}{n}\",\"mem\":{},\"sem\":{}", ids[0], ids[1]));
                }
                op::COOPERATIVE_MATRIX_LOAD_KHR => {
                    self.use_ids(inv, &[w[2], w[4]]);
                    let p = self.ptr(inv, w[2])?;
                    let layout = self.val(inv, w[3])?.as_u32()?;
                    let stride = self.val(inv, w[4])?.as_u32()?;
                    let (rows, cols, usage, bits) = self.coop_type(w[0])?;
                    if p.sc != sc::WORKGROUP || p.path.len() != 1 {
                        return Err("coopMatLoad from other than an element of a Workgroup array".into());
                    }
                    if layout != 0 {
                        return Err("coopMatLoad with a layout other than RowMajor".into());
                    }
                    let at = p.path[0];
                    let len = self.shared[&p.var].comps()?.len() as u32;
                    for a in self.coop_footprint(at, stride, rows, cols, bits) {
                        if a >= len {
                            self.diags.push(format!("coopMatLoad reads %{}[{a}] past the end ({len})", p.var));
                        }
                        self.touch(p.var, a, Agent::Coop(inv.sg, inv.coop_seq), false);
                    }
                    let u = ["A", "B", "C"][usage.min(2) as usize];
                    if bits != 16 {
                        return Err("coopMatLoad of other than fp16 elements".into());
                    }
                    // element (r, c): half c % 8 of uvec4 at + r * stride + c / 8
                    let mut elems = Vec::new();
                    let mut nums: Option<Vec<u16>> = self.num.as_ref().map(|_| Vec::new());
                    for r in 0..rows {
                        for c in 0..cols {
                            let w = get_path(&self.shared[&p.var], &[at + r * stride + c / 8])?;
                            // a uvec4 that is not eight halves (uninitialized memory read through a race) has no labels
                            elems.push(half_labels(&w)?.get((c % 8) as usize).cloned().unwrap_or_else(|| "?uninit".to_string()));
                            if let Some(ns) = nums.as_mut() {
                                let word = match &w {
                                    V::C(xs) if xs.len() == 4 => match &xs[((c % 8) / 2) as usize] {
                                        V::I(b) => Some(*b),
                                        V::N(n) => n.single(),
                                        _ => None,
                                    },
                                    _ => None,
                                };
                                match word {
                                    Some(b) => ns.push((b >> (16 * (c % 2))) as u16),
                                    None => nums = None,
                                }
                            }
                        }
                    }
                    let data = if self.log_data {
                        format!(",\"data\":[{}]", elems.iter().map(|e| format!("\"{e}\"")).collect::<Vec<_>>().join(","))
                    } else {
                        String::new()
                    };
                    inv.coop_ops.push(format!(
                        "\"k\":\"cmld\",\"use\":\"{u}\",\"at\":{at},\"stride\":{stride},\"layout\":{layout},\"rows\":{rows},\"cols\":{cols}{data}"
                    ));
                    let name = format!("{u}{}.{at}", self.iv);
                    let num = nums.map(Rc::new);
                    inv.vals.insert(w[1], V::M(Rc::new(Coop::Load(Rc::new(Frag { name, usage, rows, cols, elems, num })))));
                    inv.coop_seq += 1;
                }
                op::COOPERATIVE_MATRIX_MUL_ADD_KHR => {
                    let (a, b, c) = (self.val(inv, w[2])?, self.val(inv, w[3])?, self.val(inv, w[4])?);
                    if w.len() > 5 && w[5] != 0 {
                        return Err("coopMatMulAdd with operands".into());
                    }
                    let (V::M(a), V::M(b), V::M(c)) = (&a, &b, &c) else { return Err("coopMatMulAdd on non-matrices".into()) };
                    let (Coop::Load(a), Coop::Load(b), Coop::Acc { name, init, steps, num: cnum }) = (&**a, &**b, &**c) else {
                        return Err("coopMatMulAdd operands are not (load, load, accumulator)".into());
                    };
                    if a.usage != 0 || b.usage != 1 || a.cols != b.rows {
                        return Err("coopMatMulAdd: first operand is not a MatrixA fragment or second not a MatrixB of matching K".into());
                    }
                    let mut steps = steps.clone();
                    steps.push((a.clone(), b.clone()));
                    let name = format!("{name}+{}*{}", a.name, b.name);
                    // the numeric pass: D = A * B + C by the given implementation, element by element
                    let num = match self.num.as_mut() {
                        None => None,
                        Some(nc) => {
                            let key = (cnum.as_ref().map(|v| Rc::as_ptr(v) as usize).unwrap_or(0), a.name.clone(), b.name.clone());
                            Some(match nc.cache.get(&key) {
                            Some(v) => v.clone(),
                            None => {
                                let (an, bn) = match (&a.num, &b.num) {
                                    (Some(x), Some(y)) => (x, y),
                                    _ => return Err(format!("coopMatMulAdd {name}: an operand element is not a single number")),
                                };
                                let (rows, cols, kk) = (a.rows as usize, b.cols as usize, a.cols as usize);
                                let cv: Rc<Vec<u32>> = match cnum {
                                    Some(v) => v.clone(),
                                    None if init == "0" && steps.len() == 1 => Rc::new(vec![0; rows * cols]),
                                    None => return Err(format!("coopMatMulAdd {name}: accumulator without values")),
                                };
                                let mut out = Vec::with_capacity(rows * cols);
                                for r in 0..rows {
                                    for c in 0..cols {
                                        let bcol: Vec<u16> = (0..kk).map(|k| bn[k * cols + c]).collect();
                                        out.push(nc.mma.eval(&an[r * kk..(r + 1) * kk], &bcol, cv[r * cols + c]));
                                    }
                                }
                                let v = Rc::new(out);
                                nc.cache.insert(key, v.clone());
                                v
                            }
                        })
                        }
                    };
                    inv.vals.insert(w[1], V::M(Rc::new(Coop::Acc { name, init: init.clone(), steps, num })));
                }
                op::COOPERATIVE_MATRIX_STORE_KHR => {
                    self.use_ids(inv, &[w[0], w[3]]);
                    let p = self.ptr(inv, w[0])?;
                    let obj = self.val(inv, w[1])?;
                    let layout = self.val(inv, w[2])?.as_u32()?;
                    let stride = self.val(inv, w[3])?.as_u32()?;
                    let V::M(mv) = &obj else { return Err("coopMatStore of a non-matrix".into()) };
                    let Coop::Acc { name: acc, init, steps, num: anum } = &**mv else { return Err("coopMatStore of a non-accumulator".into()) };
                    // the stored matrix's type is the type of the object operand
                    let t = self.result_type_of(inv, w[1])?;
                    let (rows, cols, _, bits) = self.coop_type(t)?;
                    if p.sc != sc::WORKGROUP || p.path.len() != 1 || layout != 0 || bits != 32 {
                        return Err("coopMatStore other than fp32 row-major into a Workgroup uvec4 array".into());
                    }
                    let at = p.path[0];
                    let len = self.shared[&p.var].comps()?.len() as u32;
                    for a in self.coop_footprint(at, stride, rows, cols, bits) {
                        if a >= len {
                            return Err(format!("coopMatStore writes %{}[{a}] past the end ({len})", p.var));
                        }
                        self.touch(p.var, a, Agent::Coop(inv.sg, inv.coop_seq), true);
                    }
                    for r in 0..rows {
                        for c in 0..cols {
                            let e = (at + r * stride) * 4 + c;
                            // the element's name and the digest of its content (`elem_body`): drain's reads
                            // carry both, the model's from `poolRead` of the actual `mainK` result
                            let h = fnv1a(FNV_BASIS, &elem_body(init, steps, r, c));
                            let val = match (&self.num, anum) {
                                (None, _) => V::atom(format!("acc({},{at},{r},{c})#{h}", inv.sg)),
                                (Some(_), Some(v)) => Num::one(NTy::I32, v[(r * cols + c) as usize]).v(),
                                (Some(_), None) => return Err("coopMatStore of an accumulator without values".into()),
                            };
                            set_path(self.shared.get_mut(&p.var).unwrap(), &[e / 4, e % 4], val)?;
                        }
                    }
                    let (res, resp) = acc_digests(init, steps, rows, cols);
                    let nm = match (&self.num, anum) {
                        (Some(_), Some(v)) => format!(",\"num\":[{}]", v.iter().map(|b| format!("\"{b:08x}\"")).collect::<Vec<_>>().join(",")),
                        _ => String::new(),
                    };
                    inv.coop_ops.push(format!(
                        "\"k\":\"cmst\",\"at\":{at},\"stride\":{stride},\"layout\":{layout},\"rows\":{rows},\"cols\":{cols},\"acc\":\"{acc}\",\"res\":{res},\"resp\":{resp}{nm}"
                    ));
                    inv.coop_seq += 1;
                }
                op::COMPOSITE_CONSTRUCT => {
                    let parts: Vec<V> = w[2..].iter().map(|i| self.val(inv, *i)).collect::<R<_>>()?;
                    let t = self.tg_ids(inv, &w[2..]);
                    Self::set_tg(inv, w[1], t);
                    let v = match self.p.ty(w[0]) {
                        Ty::Coop { .. } => V::M(Rc::new(Coop::zero(fmt_const(&parts[0])))),
                        Ty::Vec { .. } => {
                            let mut flat = Vec::new();
                            for x in parts {
                                match x {
                                    V::C(xs) => flat.extend(xs.iter().cloned()),
                                    s => flat.push(s),
                                }
                            }
                            V::vec(flat)
                        }
                        _ => V::vec(parts),
                    };
                    inv.vals.insert(w[1], v);
                }
                op::COMPOSITE_EXTRACT => {
                    let v = get_path(&self.val(inv, w[2])?, &w[3..])?;
                    let t = self.tg(inv, w[2]);
                    Self::set_tg(inv, w[1], t);
                    inv.vals.insert(w[1], v);
                }
                op::COMPOSITE_INSERT => {
                    let mut c = self.val(inv, w[3])?;
                    let t = self.tg_ids(inv, &[w[2], w[3]]);
                    Self::set_tg(inv, w[1], t);
                    set_path(&mut c, &w[4..], self.val(inv, w[2])?)?;
                    inv.vals.insert(w[1], c);
                }
                op::VECTOR_SHUFFLE => {
                    let t = self.tg_ids(inv, &[w[2], w[3]]);
                    Self::set_tg(inv, w[1], t);
                    let mut all = self.val(inv, w[2])?.comps()?.clone();
                    all.extend(self.val(inv, w[3])?.comps()?.iter().cloned());
                    let v: Vec<V> = w[4..]
                        .iter()
                        .map(|i| if *i == 0xffff_ffff { V::Undef } else { all[*i as usize].clone() })
                        .collect();
                    inv.vals.insert(w[1], V::vec(v));
                }
                op::EXT_INST => {
                    let args: Vec<V> = w[4..].iter().map(|i| self.val(inv, *i)).collect::<R<_>>()?;
                    let t = self.use_ids(inv, &w[4..]);
                    Self::set_tg(inv, w[1], t);
                    inv.vals.insert(w[1], ext_inst_lifted(w[3], &args)?);
                }
                op::SELECT => {
                    let t = self.use_ids(inv, &[w[2], w[3], w[4]]);
                    Self::set_tg(inv, w[1], t);
                    let c = self.val(inv, w[2])?;
                    let e = self.cov.sel.entry(k).or_default();
                    let mut count = |x: &V| match x {
                        V::B(true) => e[0] += 1,
                        V::B(false) => e[1] += 1,
                        _ => e[2] += 1,
                    };
                    match &c {
                        V::C(xs) => xs.iter().for_each(&mut count),
                        x => count(x),
                    }
                    let v = select(&c, &self.val(inv, w[3])?, &self.val(inv, w[4])?)?;
                    inv.vals.insert(w[1], v);
                }
                o => {
                    let (rt, _) = crate::spirv::result_layout(o);
                    if !rt {
                        return Err(format!("unsupported instruction {}", op_name(o)));
                    }
                    let args: Vec<V> = w[2..].iter().map(|i| self.val(inv, *i)).collect::<R<_>>()?;
                    let t = self.use_ids(inv, &w[2..]);
                    Self::set_tg(inv, w[1], t);
                    let v = self.p.pure(o, w[0], &args).map_err(|e| format!("{e} (word {})", ins.word))?;
                    inv.vals.insert(w[1], v);
                }
            }
        }
    }

    fn result_type_of(&self, _inv: &Inv, id: Id) -> R<Id> {
        self.p.m.inst(id).result_type().ok_or_else(|| "no result type".into())
    }
}

pub fn ints_str(c: &[i32]) -> String {
    format!("[{}]", c.iter().map(|x| x.to_string()).collect::<Vec<_>>().join(","))
}

fn path_str(p: &[u32]) -> String {
    if p.len() == 1 {
        p[0].to_string()
    } else {
        format!("[{}]", p.iter().map(|x| x.to_string()).collect::<Vec<_>>().join(","))
    }
}

/// An f16 value as it appears in the logs: `0` for zero, the atom for symbolic data.
pub fn fmt_half(v: &V) -> String {
    match v {
        V::F(f) if *f == 0.0 => "0".into(),
        V::F(f) => format!("h{f}"),
        V::S(s) => match &**s {
            Sym::Atom(a) => a.clone(),
            _ => lane_atoms(v),
        },
        _ => format!("?{}", v.show()),
    }
}

fn lane_atoms(v: &V) -> String {
    let mut set = BTreeSet::new();
    v.atoms(&mut set);
    if set.is_empty() { "?".into() } else { set.into_iter().collect::<Vec<_>>().join("+") }
}

/// The f16 halves of a uvec4 of packed halves (or a vector of halves), as they appear in the logs.
pub fn half_labels(v: &V) -> R<Vec<String>> {
    let mut out = Vec::new();
    let mut push_word = |x: &V| match x {
        V::I(b) => {
            for h in [*b & 0xffff, *b >> 16] {
                out.push(if h == 0 { "0".to_string() } else { format!("x{h:04x}") });
            }
        }
        V::S(s) => match &**s {
            Sym::Pair(a, b) => {
                out.push(fmt_half(a));
                out.push(fmt_half(b));
            }
            _ => out.push(fmt_half(x)),
        },
        other => out.push(fmt_half(other)),
    };
    match v {
        V::C(xs) => xs.iter().for_each(&mut push_word),
        x => push_word(x),
    }
    Ok(out)
}

/// A value as a JSON array of f16 halves.
pub fn fmt_halves(v: &V) -> String {
    let out = half_labels(v).unwrap_or_default();
    format!("[{}]", out.iter().map(|s| format!("\"{s}\"")).collect::<Vec<_>>().join(","))
}

/// A value as a JSON array of 32-bit lanes (shared loads of the fp32 pool).
pub fn fmt_words(v: &V) -> String {
    let one = |x: &V| match x {
        V::I(0) => "0".to_string(),
        V::I(b) => format!("u{b:08x}"),
        V::S(_) => lane_atoms(x),
        other => format!("?{}", other.show()),
    };
    let xs: Vec<String> = match v {
        V::C(xs) => xs.iter().map(one).collect(),
        x => vec![one(x)],
    };
    format!("[{}]", xs.iter().map(|s| format!("\"{s}\"")).collect::<Vec<_>>().join(","))
}

/// A float texel as a JSON array of lanes, each the sorted set of atoms it depends on.
pub fn fmt_lanes(v: &V) -> String {
    let one = |x: &V| match x {
        V::F(f) if *f == 0.0 => "0".to_string(),
        V::F(f) => format!("f{f}"),
        V::S(_) => lane_atoms(x),
        other => format!("?{}", other.show()),
    };
    let xs: Vec<String> = match v {
        V::C(xs) => xs.iter().map(one).collect(),
        x => vec![one(x)],
    };
    format!("[{}]", xs.iter().map(|s| format!("\"{s}\"")).collect::<Vec<_>>().join(","))
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn int_semantics() {
        assert_eq!(int_bin(op::I_ADD, u32::MAX, 2).unwrap(), 1);
        assert_eq!(int_bin(op::I_MUL, 1 << 31, 2).unwrap(), 0);
        assert_eq!(int_bin(op::S_DIV, (-7i32) as u32, 2).unwrap(), (-3i32) as u32);
        assert_eq!(int_bin(op::S_MOD, (-7i32) as u32, 2).unwrap(), 1);
        assert_eq!(int_bin(op::S_REM, (-7i32) as u32, 2).unwrap(), (-1i32) as u32);
        assert_eq!(int_bin(op::SHIFT_RIGHT_ARITHMETIC, (-8i32) as u32, 1).unwrap(), (-4i32) as u32);
        assert!(int_bin(op::U_DIV, 1, 0).is_err());
        assert!(int_bin(op::SHIFT_LEFT_LOGICAL, 1, 32).is_err());
    }
    #[test]
    fn mask_halves() {
        let pair = V::S(Rc::new(Sym::Pair(V::atom("a"), V::atom("b"))));
        assert_eq!(fmt_halves(&sym_and(&pair, &V::I(0xffff)).unwrap()), "[\"a\",\"0\"]");
        assert_eq!(fmt_halves(&sym_and(&pair, &V::I(0xffff_0000)).unwrap()), "[\"0\",\"b\"]");
        assert_eq!(fmt_halves(&sym_and(&V::I(0), &pair).unwrap()), "[\"0\",\"0\"]");
        assert!(sym_and(&pair, &V::I(0xff)).is_err());
    }
}
