//! What a module declares besides its instructions (item 11): entry point, execution modes, work
//! group size, memory model, types, and the decorations of its variables. The interpreter uses the
//! values returned here (`Iface`); a declaration it would ignore is an error, so UNKNOWN.
//!
//! The rule is a list of what is known, not of what is forbidden: a decoration, execution mode or
//! type that is not named here has no verdict.
use std::collections::{HashMap, HashSet};

use super::exec::R;
use super::layout::{self, Lay};
use crate::groups;
use crate::interp::{sc, Prog, Ty};
use crate::spirv::{decode_string, op, Id};

/// Decorations (SPIR-V 3.20).
mod dec {
    pub const RELAXED_PRECISION: u32 = 0;
    pub const SPEC_ID: u32 = 1;
    pub const BLOCK: u32 = 2;
    pub const ARRAY_STRIDE: u32 = 6;
    pub const BUILT_IN: u32 = 11;
    pub const RESTRICT: u32 = 19;
    pub const ALIASED: u32 = 20;
    pub const COHERENT: u32 = 23;
    pub const NON_WRITABLE: u32 = 24;
    pub const NON_READABLE: u32 = 25;
    pub const BINDING: u32 = 33;
    pub const DESCRIPTOR_SET: u32 = 34;
    pub const OFFSET: u32 = 35;
    pub const NO_CONTRACTION: u32 = 42;
}

const WORKGROUP_SIZE: u32 = 25;
const SUBGROUP_LOCAL_INVOCATION_ID: u32 = 41;
/// SubgroupSize, NumSubgroups, SubgroupId
const SUBGROUPS: [u32; 3] = [36, 38, 40];
/// What only `tv attn --passes` takes besides: two views of one shared block, and `coherent`, which changes nothing where
/// no buffer is read and written in one dispatch.
const ALSO: [u32; 2] = [dec::ALIASED, dec::COHERENT];
/// The one configuration the host admits (SdpaCoopmat.cpp:66-72): 16x16x16, fp16 in, fp32 out.
const MMA: u32 = 16;
/// maxComputeSharedMemorySize that every Vulkan device has.
const SHARED_BYTES: u32 = 16384;

/// What is allowed besides what the shipped shaders need.
#[derive(Clone, Copy, Debug)]
pub struct Rules {
    /// The shared memory of the device in bytes.
    pub shared: u32,
    /// Integer arithmetic with RelaxedPrecision, where every number fits in 16 bits (`exec.rs` looks).
    pub relaxed: bool,
    /// Any kernel of `tv attn --passes`: also the memory model GLSL450 with shared memory, where a barrier alone makes
    /// writes visible, and sums of matrices in fp16.
    pub passes: bool,
}
impl Rules {
    pub const HOST: Rules = Rules { shared: SHARED_BYTES, relaxed: false, passes: false };
}

/// maxComputeWorkGroupInvocations of the devices this is for; the host asks for 32 and 64.
const INVOCATIONS: u64 = 1024;

/// Arithmetic of integers that `Rules::relaxed` allows with RelaxedPrecision.
const ARITHMETIC: [u16; 10] = [
    op::I_ADD, op::I_SUB, op::I_MUL, op::U_DIV, op::U_MOD, op::SHIFT_LEFT_LOGICAL, op::SHIFT_RIGHT_LOGICAL, op::BITWISE_AND, op::BITWISE_OR, op::BITWISE_XOR,
];

/// And what else `Rules::passes` allows: glslc marks everything that it computes from gl_SubgroupInvocationID.
const MORE: [u16; 22] = [
    op::S_DIV, op::S_REM, op::S_MOD, op::S_NEGATE, op::SHIFT_RIGHT_ARITHMETIC, op::BITCAST, op::SELECT, op::PHI, op::EXT_INST, op::COPY_OBJECT,
    op::COMPOSITE_CONSTRUCT, op::COMPOSITE_EXTRACT, op::VECTOR_SHUFFLE, op::NOT, op::U_CONVERT, op::S_CONVERT, op::BIT_FIELD_INSERT,
    op::BIT_FIELD_S_EXTRACT, op::BIT_FIELD_U_EXTRACT, op::BIT_REVERSE, op::BIT_COUNT, op::VECTOR_EXTRACT_DYNAMIC,
];

pub struct Iface {
    /// Work group size of the module itself, with the specialization constants of the host. The
    /// host's own size only decides how many work groups are dispatched.
    pub local: [u32; 3],
    /// Byte offset of member 0 of a buffer block, by variable.
    pub offset: HashMap<Id, u32>,
    pub no_write: HashSet<Id>,
    pub no_read: HashSet<Id>,
    /// Results of integer arithmetic with RelaxedPrecision.
    pub relaxed: HashSet<Id>,
    /// Where the numbers of a type lie.
    pub lay: HashMap<Id, Lay>,
    /// Shared variables that are blocks with a layout of their own. Vulkan puts them all at the same place.
    pub blocks: Vec<Id>,
}

/// `scale_ids`: SpecIds of constants whose value the caller replaces by a formal one.
pub fn check(p: &Prog, scale_ids: &[u32], rules: Rules) -> R<Iface> {
    let m = p.m;
    let of = |o: u16| m.insts.iter().filter(move |i| i.op == o);

    let entry = match of(op::ENTRY_POINT).collect::<Vec<_>>()[..] {
        [e] => e,
        ref l => return Err(format!("{} entry points", l.len())),
    };
    let name = decode_string(&entry.w[2..]).0;
    if entry.w[0] != 5 || name != "main" {
        return Err(format!("entry point {name:?} of execution model {}, expected main of GLCompute", entry.w[0]));
    }
    let shared = of(op::VARIABLE).any(|i| i.w[2] == sc::WORKGROUP) || of(op::CONTROL_BARRIER).next().is_some();
    match m.memory_model() {
        (0, 3) => {}
        // The rules for shared memory and barriers are those of the Vulkan memory model.
        (0, 1) if !shared || rules.passes => {}
        (a, b) => return Err(format!("addressing model {a}, memory model {b}{}", if shared { " with shared memory or barriers" } else { "" })),
    }
    for i in of(op::EXT_INST_IMPORT) {
        let s = decode_string(&i.w[1..]).0;
        if s != "GLSL.std.450" {
            return Err(format!("extended instruction set {s}"));
        }
    }

    // Work group size: LocalSize or LocalSizeId, overridden by a constant decorated WorkgroupSize.
    let mut local = None;
    for i in of(op::EXECUTION_MODE) {
        match (i.w[1], &i.w[2..]) {
            (17, &[x, y, z]) if i.w[0] == entry.w[1] => local = Some([x, y, z]),
            // SignedZeroInfNanPreserve, RoundingModeRTE: what the domains assume anyway
            (4461 | 4462, _) => {}
            (k, _) => return Err(format!("execution mode {k}")),
        }
    }
    for i in of(op::EXECUTION_MODE_ID) {
        match (i.w[1], &i.w[2..]) {
            (38, &[x, y, z]) if i.w[0] == entry.w[1] => local = Some([p.const_u32(x)?, p.const_u32(y)?, p.const_u32(z)?]),
            (k, _) => return Err(format!("execution mode {k}")),
        }
    }

    let mut member: HashMap<Id, Vec<(u32, u32, u32)>> = HashMap::new();
    for i in of(op::MEMBER_DECORATE) {
        if !(rules.passes && ALSO.contains(&i.w[2])) && !matches!(i.w[2], dec::RESTRICT | dec::NON_WRITABLE | dec::NON_READABLE | dec::OFFSET) {
            return Err(format!("decoration {} of member {} of %{}", i.w[2], i.w[1], i.w[0]));
        }
        member.entry(i.w[0]).or_default().push((i.w[1], i.w[2], i.w.get(3).copied().unwrap_or(0)));
    }
    let builtin = |id: Id, b: u32| m.builtin(id) == Some(b);
    let mut relaxed = HashSet::new();
    for i in of(op::DECORATE) {
        let id = i.w[0];
        match i.w[1] {
            dec::SPEC_ID | dec::BLOCK | dec::ARRAY_STRIDE | dec::RESTRICT | dec::NON_WRITABLE | dec::NON_READABLE | dec::BINDING
            | dec::DESCRIPTOR_SET | dec::NO_CONTRACTION => {}
            dec::BUILT_IN if i.w[2] == WORKGROUP_SIZE => {
                let v = p.consts.get(&id).ok_or("WorkgroupSize is not a constant")?;
                let v = v.comps()?.iter().map(|x| x.as_u32()).collect::<R<Vec<u32>>>()?;
                local = Some(<[u32; 3]>::try_from(v).map_err(|_| "WorkgroupSize is not a vector of 3")?);
            }
            dec::BUILT_IN => {}
            k if rules.passes && ALSO.contains(&k) => {}
            // 16 bits are enough for the numbers of subgroups and lanes; anything else may lose bits.
            dec::RELAXED_PRECISION => {
                let d = m.inst(id);
                let var = if d.op == op::LOAD { d.w[2] } else { id };
                let integer = |t: Id| match p.ty(t) {
                    Ty::Vec { e, .. } => matches!(p.ty(*e), Ty::Int { .. }),
                    t => matches!(t, Ty::Int { .. }),
                };
                let known = rules.relaxed && ARITHMETIC.contains(&d.op) || rules.passes && (MORE.contains(&d.op) || groups::is(d.op));
                if known && integer(d.w[0]) {
                    relaxed.insert(id);
                } else if !(builtin(var, SUBGROUP_LOCAL_INVOCATION_ID) || rules.passes && SUBGROUPS.iter().any(|b| builtin(var, *b))) {
                    return Err(format!("RelaxedPrecision of %{id}"));
                }
            }
            k => return Err(format!("decoration {k} of %{id}")),
        }
    }
    let local = local.ok_or("no work group size")?;
    if local.contains(&0) || local.iter().map(|x| *x as u64).product::<u64>() > INVOCATIONS {
        return Err(format!("work group size {local:?}, supported are 1 to {INVOCATIONS} invocations"));
    }

    for (id, t) in &p.types {
        match t {
            Ty::Int { w: 32, .. } | Ty::Float { w: 16 | 32 } => {}
            Ty::Int { w: 8 | 16, .. } if rules.passes => {}
            Ty::Int { w, .. } | Ty::Float { w } => return Err(format!("type %{id} of {w} bits")),
            Ty::Coop { rows, cols, .. } => {
                let (r, c) = (p.const_u32(*rows)?, p.const_u32(*cols)?);
                if (r, c) != (MMA, MMA) {
                    return Err(format!("cooperative matrix of {r} x {c}, the host admits {MMA} x {MMA} only"));
                }
            }
            _ => {}
        }
    }
    let width = |id: Id| -> R<u32> {
        let t = m.inst(id).result_type().ok_or("matrix without a type")?;
        let Ty::Coop { comp, .. } = p.ty(t) else { return Err(format!("%{id} is not a cooperative matrix")) };
        let Ty::Float { w } = p.ty(*comp) else { return Err("cooperative matrix of integers".into()) };
        Ok(*w)
    };
    for i in of(op::COOPERATIVE_MATRIX_MUL_ADD_KHR) {
        let w = [width(i.w[2])?, width(i.w[3])?, width(i.w[4])?, width(i.w[1])?];
        if w != [16, 16, 32, 32] && !(rules.passes && w == [16; 4]) {
            return Err(format!("coopMatMulAdd of fp{} x fp{} + fp{} to fp{}, the host admits fp16 x fp16 + fp32 to fp32 only", w[0], w[1], w[2], w[3]));
        }
    }

    // The caller replaces the value of a scale constant only where it is used directly.
    let formal: HashSet<Id> = of(op::SPEC_CONSTANT).filter(|i| m.spec_id(i.w[1]).is_some_and(|s| scale_ids.contains(&s))).map(|i| i.w[1]).collect();
    for i in &m.insts {
        match i.op {
            op::SPEC_CONSTANT if !matches!(p.ty(i.w[0]), Ty::Int { w: 32, .. } | Ty::Float { w: 32 }) => {
                return Err(format!("specialization constant %{} is not of 32 bits", i.w[1]));
            }
            op::CONSTANT_COMPOSITE | op::SPEC_CONSTANT_COMPOSITE | op::SPEC_CONSTANT_OP if i.w[2..].iter().any(|x| formal.contains(x)) => {
                return Err(format!("constant %{} made from the scale", i.w[1]));
            }
            _ => {}
        }
    }

    let lay = layout::all(p)?;
    let (mut blocks, mut in_blocks) = (vec![], 0);
    let (mut offset, mut no_write, mut no_read, mut bytes) = (HashMap::new(), HashSet::new(), HashSet::new(), 0u32);
    for i in of(op::VARIABLE) {
        let (id, class) = (i.w[1], i.w[2]);
        let Ty::Ptr { t, .. } = *p.ty(i.w[0]) else { return Err("variable without pointer type".into()) };
        if class == sc::WORKGROUP && rules.passes {
            let size = lay.get(&t).ok_or_else(|| format!("shared variable %{id} of a type without a size"))?.size.min(u32::MAX as u64) as u32;
            if m.decoration(t, dec::BLOCK).is_some() {
                blocks.push(id);
                in_blocks = size.max(in_blocks);
            } else {
                bytes = bytes.saturating_add(size);
            }
        } else if class == sc::WORKGROUP {
            let Ty::Arr { e, len } = p.ty(t) else { return Err(format!("shared variable %{id} is not an array")) };
            let (n, e) = if let Ty::Vec { n, e } = p.ty(*e) { (*n, *e) } else { (1, *e) };
            let one = if matches!(p.ty(e), Ty::Float { w: 16 }) { 2 } else { 4 };
            bytes = bytes.saturating_add(p.const_u32(*len)?.saturating_mul(one * n));
        }
        if !matches!(class, sc::STORAGE_BUFFER | sc::UNIFORM) {
            continue;
        }
        if m.decoration(t, dec::BLOCK).is_none() {
            return Err(format!("buffer %{id} without Block"));
        }
        match m.decoration(id, dec::DESCRIPTOR_SET).map(|v| v[0]) {
            Some(0) => {}
            s => return Err(format!("buffer %{id} in descriptor set {s:?}, the host binds set 0")),
        }
        if m.binding(id).is_none() {
            return Err(format!("buffer %{id} without a binding"));
        }
        let ms = member.get(&t).map_or(&[][..], |v| v);
        let own = |d: u32| ms.iter().find(|x| (x.0 == 0 || rules.passes && d != dec::OFFSET) && x.1 == d);
        offset.insert(id, own(dec::OFFSET).ok_or_else(|| format!("buffer %{id} without an offset"))?.2);
        for (d, set) in [(dec::NON_WRITABLE, &mut no_write), (dec::NON_READABLE, &mut no_read)] {
            if own(d).is_some() || m.decoration(id, d).is_some() {
                set.insert(id);
            }
        }
    }
    if in_blocks > 0 && bytes > 0 {
        return Err("shared blocks with a layout beside shared variables without one".into()); // SPIR-V, WorkgroupMemoryExplicitLayoutKHR: all or none
    }
    bytes += in_blocks;
    if bytes > rules.shared {
        let has = if rules.shared == SHARED_BYTES { "every device has" } else { "the device has" };
        return Err(format!("{bytes} bytes of shared memory, more than the {} {has}", rules.shared));
    }
    // Every array in a buffer has a stride (its value is checked against the element size).
    for (id, t) in &p.types {
        if matches!(t, Ty::RtArr { .. }) && m.decoration(*id, dec::ARRAY_STRIDE).is_none() {
            return Err(format!("runtime array %{id} without a stride"));
        }
    }
    Ok(Iface { local, offset, no_write, no_read, relaxed, lay, blocks })
}
