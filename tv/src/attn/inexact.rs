//! Whether passes decide anything by a number that a device may compute with an error.
//!
//! Vulkan allows an error for divisions and for functions such as Exp and Log2 ("Precision and Operation of SPIR-V Instructions").
//! In a sum such an error is a matter of the tolerance. It is not where something is decided by the number: a comparison, a float
//! that becomes a whole number, arithmetic on its bits. `of` looks for such an instruction in the code, for `passes.rs` to run
//! the kernel with errors too. It follows results through instructions, variables and buffers, whatever their index is, so it may
//! find one that is none, never the other way round.

use std::collections::{HashMap, HashSet};

use crate::interp::sc;
use crate::spirv::{Id, Inst, Module, op};

/// Sin, Cos, Tanh, Pow, Exp, Log, Exp2, Log2, Sqrt, InverseSqrt of GLSL.std.450.
fn function(n: u32) -> bool {
    matches!(n, 13 | 14 | 21 | 26..=32)
}

fn source(i: &Inst) -> bool {
    matches!(i.op, op::F_DIV | op::F_MOD | op::F_REM) || i.op == op::EXT_INST && function(i.w[3])
}

/// Whether the instruction only moves the bits that it gets, or computes with a float.
fn moves(m: &Module, i: &Inst) -> bool {
    use op::*;
    let is = |id: Id, all: &[u32]| m.def.contains_key(&id) && {
        let c = m.inst(id);
        let c = if c.op == CONSTANT_COMPOSITE && c.w[2..].windows(2).all(|x| x[0] == x[1]) { m.inst(c.w[2]) } else { c };
        c.op == CONSTANT && all.contains(&c.w[2])
    };
    match i.op {
        // the halves of a word
        BITWISE_AND => i.w[2..4].iter().any(|x| is(*x, &[0xffff, 0xffff_0000])),
        SHIFT_LEFT_LOGICAL | SHIFT_RIGHT_LOGICAL => is(i.w[3], &[16]),
        BIT_FIELD_INSERT => is(i.w[4], &[0, 16]) && is(i.w[5], &[16]),
        BIT_FIELD_U_EXTRACT => is(i.w[3], &[0, 16]) && is(i.w[4], &[16]),
        // Round, RoundEven, Trunc, FSign, Floor, Ceil, Fract, Step, and those on integers
        EXT_INST => !matches!(i.w[3], 1..=3 | 5..=10 | 38 | 39 | 41 | 42 | 44 | 45 | 48 | 73..=75),
        F_MOD | F_REM | SWITCH | VECTOR_EXTRACT_DYNAMIC | CONVERT_F_TO_S | CONVERT_F_TO_U | CONVERT_S_TO_F | CONVERT_U_TO_F => false,
        I_ADD | I_SUB | I_MUL | U_DIV | S_DIV | U_MOD | S_REM | S_MOD | S_NEGATE | NOT | SHIFT_RIGHT_ARITHMETIC | BIT_FIELD_S_EXTRACT | BIT_REVERSE | BIT_COUNT => false,
        I_EQUAL..=F_UNORD_GREATER_THAN_EQUAL => false,
        S_DOT..=SU_DOT_ACC_SAT => false,
        GROUP_NON_UNIFORM_F_ADD | GROUP_NON_UNIFORM_F_MUL | GROUP_NON_UNIFORM_F_MIN | GROUP_NON_UNIFORM_F_MAX => true,
        GROUP_NON_UNIFORM_BROADCAST | GROUP_NON_UNIFORM_BROADCAST_FIRST | GROUP_NON_UNIFORM_QUAD_BROADCAST | GROUP_NON_UNIFORM_QUAD_SWAP => true,
        GROUP_NON_UNIFORM_SHUFFLE..=GROUP_NON_UNIFORM_SHUFFLE_DOWN | GROUP_NON_UNIFORM_ROTATE_KHR => true,
        GROUP_NON_UNIFORM_ELECT..=GROUP_NON_UNIFORM_LOGICAL_XOR => false,
        _ => true,
    }
}

/// How passes use numbers with an error.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Use {
    Not,
    /// Only in sums, products, the larger of two and the like. (A difference times a large number may still show the error.)
    Smooth,
    Decides,
}

/// `passes`: each with the names of the buffers at its bindings.
pub fn of(passes: &[(&Module, &[String])]) -> Use {
    const BLOCK: u32 = 2;
    // what holds such a number: a variable of a pass, one of all shared blocks, a buffer
    #[derive(Clone, Copy, PartialEq, Eq, Hash)]
    enum At<'a> {
        Var(usize, Id),
        Shared(usize),
        Buffer(&'a str),
    }
    let mut held: HashSet<At> = HashSet::new();
    let mut ids: Vec<HashSet<Id>> = vec![HashSet::new(); passes.len()];
    let mut roots: Vec<HashMap<Id, At>> = vec![HashMap::new(); passes.len()];
    for (n, (m, bound)) in passes.iter().enumerate() {
        let block = |v: &Inst| m.inst(v.w[0]).w.get(2).is_some_and(|t| m.decoration(*t, BLOCK).is_some());
        let blocks = m.insts.iter().any(|i| i.op == op::VARIABLE && i.w[2] == sc::WORKGROUP && block(i));
        for i in &m.insts {
            let at = match i.op {
                op::VARIABLE => match m.binding(i.w[1]).and_then(|b| bound.get(b as usize)) {
                    Some(name) => At::Buffer(name),
                    None if i.w[2] == sc::WORKGROUP && blocks => At::Shared(n),
                    None => At::Var(n, i.w[1]),
                },
                op::ACCESS_CHAIN | op::IN_BOUNDS_ACCESS_CHAIN | op::COPY_OBJECT if roots[n].contains_key(&i.w[2]) => roots[n][&i.w[2]],
                _ => continue,
            };
            roots[n].insert(i.w[1], at);
        }
    }
    // a pointer that a select or a phi chose may point to any of them
    let lost = passes.iter().zip(&roots).any(|((m, _), roots)| {
        m.insts.iter().any(|i| matches!(i.op, op::LOAD | op::COOPERATIVE_MATRIX_LOAD_KHR) && !roots.contains_key(&i.w[2]))
    });
    loop {
        let before = held.len() + ids.iter().map(HashSet::len).sum::<usize>();
        for (n, (m, _)) in passes.iter().enumerate() {
            for i in &m.insts {
                let has = |id: &Id| ids[n].contains(id);
                match i.op {
                    op::STORE | op::COOPERATIVE_MATRIX_STORE_KHR => {
                        if has(&i.w[1]) {
                            held.extend(roots[n].get(&i.w[0]));
                        }
                    }
                    op::LOAD | op::COOPERATIVE_MATRIX_LOAD_KHR => {
                        if roots[n].get(&i.w[2]).is_some_and(|r| held.contains(r)) {
                            ids[n].insert(i.w[1]);
                        }
                    }
                    op::ACCESS_CHAIN | op::IN_BOUNDS_ACCESS_CHAIN => {
                        if i.w[3..].iter().any(has) {
                            return Use::Decides;
                        }
                    }
                    _ => {
                        let gets = i.args().iter().any(has);
                        // (OpFMod may be off by the whole divisor)
                        if gets && !moves(m, i) || matches!(i.op, op::F_MOD | op::F_REM) {
                            return Use::Decides;
                        }
                        if let (true, Some(id)) = (gets || source(i), i.result()) {
                            ids[n].insert(id);
                        }
                    }
                }
            }
        }
        if before == held.len() + ids.iter().map(HashSet::len).sum::<usize>() {
            let any = ids.iter().any(|x| !x.is_empty());
            return if any && lost { Use::Decides } else if any { Use::Smooth } else { Use::Not };
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// The pass of more.comp named so. `chosen`: every load goes through an OpSelect of its pointer.
    fn used(name: &str, chosen: bool) -> Use {
        let file = format!("{}/attn/passes/{name}.spv", env!("CARGO_MANIFEST_DIR"));
        let mut m = Module::parse_with(&std::fs::read(file).unwrap(), true).unwrap();
        if chosen {
            let mut insts = vec![];
            for mut i in m.insts.drain(..) {
                if i.op == op::LOAD {
                    insts.push(Inst { op: op::SELECT, w: vec![0, m.bound, 0, i.w[2], i.w[2]], word: i.word });
                    i.w[2] = m.bound;
                    m.bound += 1;
                }
                insts.push(i);
            }
            m.def = insts.iter().enumerate().filter_map(|(n, i)| Some((i.result()?, n))).collect();
            m.insts = insts;
        }
        of(&[(&m, &["weights_b".into(), "weights_a".into()])])
    }

    #[test]
    fn what_decides() {
        for f in [16, 17, 18, 19, 20, 21, 23] {
            assert_eq!(used(&format!("more-f{f}"), false), Use::Decides, "{f}");
        }
        // no function in them
        for name in ["more-1", "more-3", "scores"] {
            assert_eq!((used(name, false), used(name, true)), (Use::Not, Use::Not), "{name}");
        }
        assert_eq!((used("softmax", false), used("softmax", true)), (Use::Smooth, Use::Decides));
    }
}
