//! Operations over the subgroup, without the values: which invocation gives its value to which, whose
//! values a reduction takes, and the arithmetic of ballots. `tv linear`, `tv conv2d` and `tv attn --passes` share this;
//! each of them brings its own numbers.
//!
//! Everything here is about a full subgroup of which every invocation takes part: the interpreters see to
//! that. An invocation is named by its number in the subgroup, SubgroupLocalInvocationId. Sources: SPIR-V, "Non-Uniform
//! Instructions"; the chapter "Shaders" of Vulkan (scopes, group operations); SPV_KHR_subgroup_rotate.
//!
//! - OpGroupNonUniformBroadcast, Rotate: Id and Delta have to be the same in the whole subgroup
//!   (VUID-RuntimeSpirv-subgroupBroadcastDynamicId-06277; "must be dynamically uniform within Execution"), and so has
//!   the Value of InverseBallot; the Index of QuadBroadcast in each quad (06276). If they are not, that is a fault.
//! - Shuffle, ShuffleXor, ShuffleUp, ShuffleDown: no such rule, each invocation has an operand of its own.
//! - A value from an invocation that does not exist is undefined, not a fault: a shader may have it and not use it.
//! - ClusterSize is a constant and a power of two; larger than the subgroup it is undefined behaviour.
//! - Quads are the invocations 4q to 4q + 3.
//! - A reduction combines its values in an order that nobody states. The interpreters say what they do about it.

use std::ops::Range;

use crate::spirv::{op::*, Id, Inst};

/// The scope Subgroup.
pub const SUBGROUP: u32 = 3;
/// SubgroupEqMask, GeMask, GtMask, LeMask, LtMask.
pub const MASKS: std::ops::RangeInclusive<u32> = 4416..=4420;

/// Whether the opcode is one of the operations over the subgroup.
pub fn is(o: u16) -> bool {
    matches!(o, GROUP_NON_UNIFORM_ELECT..=GROUP_NON_UNIFORM_QUAD_SWAP | GROUP_NON_UNIFORM_ROTATE_KHR)
}

/// Operations that hand on a value as it is.
pub fn moves(o: u16) -> bool {
    matches!(o, GROUP_NON_UNIFORM_BROADCAST | GROUP_NON_UNIFORM_BROADCAST_FIRST | GROUP_NON_UNIFORM_SHUFFLE..=GROUP_NON_UNIFORM_SHUFFLE_DOWN)
        || matches!(o, GROUP_NON_UNIFORM_QUAD_BROADCAST | GROUP_NON_UNIFORM_QUAD_SWAP | GROUP_NON_UNIFORM_ROTATE_KHR)
}

/// Reductions and scans.
pub fn reduces(o: u16) -> bool {
    matches!(o, GROUP_NON_UNIFORM_I_ADD..=GROUP_NON_UNIFORM_LOGICAL_XOR)
}

/// The operands by their meaning.
pub struct Form {
    pub scope: Id,
    /// the group operation, a literal
    pub how: Option<u32>,
    pub value: Option<Id>,
    /// which invocation, or how far: Id, Mask, Delta, Index, Direction
    pub by: Option<Id>,
    pub cluster: Option<Id>,
}

pub fn form(i: &Inst) -> Form {
    let w = &i.w;
    let at = |k: usize| w.get(k).copied();
    let (how, value, by, cluster) = match i.op {
        _ if reduces(i.op) || i.op == GROUP_NON_UNIFORM_BALLOT_BIT_COUNT => (at(3), at(4), None, at(5)),
        _ => (None, at(3), at(4), at(5)),
    };
    Form { scope: w[2], how, value, by, cluster }
}

/// An integer operand of one invocation.
#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Arg {
    Is(u32),
    Undefined,
    /// depends on tensor data
    Data,
}

/// Why an operation has no result.
#[derive(PartialEq, Debug)]
pub enum Fail {
    /// undefined behaviour, or an operand that breaks a rule
    Fault(String),
    Unknown(String),
}
use Fail::{Fault, Unknown};

fn power(cluster: Option<u32>, size: u32) -> Result<u32, Fail> {
    match cluster {
        None => Ok(size),
        Some(c) if !c.is_power_of_two() => Err(Fault(format!("a cluster of {c}, which is not a power of two"))),
        Some(c) if c > size => Err(Fault(format!("a cluster of {c} in a subgroup of {size}"))),
        Some(c) => Ok(c),
    }
}

/// The operand of some invocations that has to be the same in all of them.
fn same(by: &[Arg], what: &str, all: &str) -> Result<u32, Fail> {
    if by.contains(&Arg::Data) {
        return Err(Unknown(format!("{what} that depends on data")));
    }
    match by[0] {
        _ if by.contains(&Arg::Undefined) => Err(Fault(format!("{what} that is undefined"))),
        Arg::Is(x) if by.iter().all(|b| *b == by[0]) => Ok(x),
        _ => Err(Fault(format!("{what} that is not the same in the whole {all}"))),
    }
}

/// `moves`: for each invocation the one whose value it gets; None: an undefined value. `by`: the operand of each
/// invocation, empty for BroadcastFirst.
pub fn sources(o: u16, by: &[Arg], cluster: Option<u32>, size: u32) -> Result<Vec<Option<u32>>, Fail> {
    let all = |f: &dyn Fn(u32) -> Option<u32>| Ok((0..size).map(|k| f(k).filter(|x| *x < size)).collect());
    if matches!(o, GROUP_NON_UNIFORM_QUAD_BROADCAST | GROUP_NON_UNIFORM_QUAD_SWAP) && size % 4 != 0 {
        return Err(Unknown(format!("quads in a subgroup of {size}")));
    }
    match o {
        GROUP_NON_UNIFORM_BROADCAST_FIRST => all(&|_| Some(0)),
        GROUP_NON_UNIFORM_BROADCAST => {
            let id = same(by, "a broadcast from an invocation id", "subgroup")?;
            all(&|_| Some(id))
        }
        GROUP_NON_UNIFORM_SHUFFLE..=GROUP_NON_UNIFORM_SHUFFLE_DOWN => {
            if by.contains(&Arg::Data) {
                return Err(Unknown("a shuffle by an operand that depends on data".into()));
            }
            all(&|k| match (o, by[k as usize]) {
                (_, Arg::Undefined | Arg::Data) => None,
                (GROUP_NON_UNIFORM_SHUFFLE, Arg::Is(x)) => Some(x),
                (GROUP_NON_UNIFORM_SHUFFLE_XOR, Arg::Is(x)) => Some(k ^ x),
                (GROUP_NON_UNIFORM_SHUFFLE_UP, Arg::Is(x)) => k.checked_sub(x),
                (_, Arg::Is(x)) => k.checked_add(x),
            })
        }
        GROUP_NON_UNIFORM_ROTATE_KHR => {
            let d = same(by, "a rotation by a distance", "subgroup")?;
            let g = power(cluster, size)?;
            if !g.is_power_of_two() {
                return Err(Unknown(format!("a rotation in a subgroup of {size}")));
            }
            all(&|k| Some((k.wrapping_add(d) & (g - 1)) + (k & !(g - 1))))
        }
        GROUP_NON_UNIFORM_QUAD_BROADCAST => {
            let index = by.chunks(4).map(|q| same(q, "a broadcast in a quad from an index", "quad")).collect::<Result<Vec<_>, _>>()?;
            all(&|k| Some(index[k as usize / 4]).filter(|i| *i < 4).map(|i| k / 4 * 4 + i))
        }
        GROUP_NON_UNIFORM_QUAD_SWAP => match same(by, "a swap in a quad in a direction", "subgroup")? {
            d @ 0..=2 => all(&|k| Some(k ^ (d + 1))),
            d => Err(Fault(format!("a swap in a quad in direction {d}"))),
        },
        _ => Err(Unknown(format!("operation {o} over the subgroup"))),
    }
}

/// `reduces`: for each invocation those whose values it gets the sum of (or whatever the operation is). An empty range
/// gives the identity.
pub fn folded(how: u32, cluster: Option<u32>, size: u32) -> Result<Vec<Range<u32>>, Fail> {
    let c = match (how, cluster) {
        (3, Some(_)) => power(cluster, size)?,
        (0..=2, None) => size,
        _ => return Err(Unknown(format!("group operation {how} (a reduction over a partition?)"))),
    };
    Ok((0..size)
        .map(|k| match how {
            1 => 0..k + 1,
            2 => 0..k,
            _ => k / c * c..k / c * c + c,
        })
        .collect())
}

/// The ranges of `folded` with what each invocation gets, in one pass: `add` is called for the values of a range in
/// their order, `start` gives the identity.
pub fn fold<T: Clone, X>(
    ranges: &[Range<u32>],
    values: &[T],
    start: &mut dyn FnMut() -> Result<T, X>,
    add: &mut dyn FnMut(&T, &T) -> Result<T, X>,
) -> Result<Vec<T>, X> {
    let mut out: Vec<T> = Vec::with_capacity(ranges.len());
    let mut last: (Range<u32>, Option<T>) = (0..0, None);
    for r in ranges {
        let (mut at, mut sum) = match last {
            (l, s) if l.start == r.start && l.end <= r.end => (l.end, s),
            _ => (r.start, None),
        };
        while at < r.end {
            let x = &values[at as usize];
            sum = Some(match sum {
                None => x.clone(),
                Some(s) => add(&s, x)?,
            });
            at += 1;
        }
        out.push(match &sum {
            None => start()?,
            Some(s) => s.clone(),
        });
        last = (r.clone(), sum);
    }
    Ok(out)
}

/// The ranges that no other one contains: what holds for the values of these in any order holds for all.
pub fn widest(ranges: &[Range<u32>]) -> Vec<Range<u32>> {
    let mut v: Vec<Range<u32>> = vec![];
    for r in ranges {
        match v.last_mut() {
            Some(l) if l.start == r.start => l.end = l.end.max(r.end),
            _ => v.push(r.clone()),
        }
    }
    v
}

/// The identity of an integer reduction in a type of `bits` bits, for a scan that has no value to take: the low bits of
/// the word that comes back. Booleans (32 bits): 0 is false, ~0 true.
pub fn identity(o: u16, bits: u32) -> Option<u32> {
    let up = 32 - bits;
    Some(match o {
        GROUP_NON_UNIFORM_I_ADD | GROUP_NON_UNIFORM_U_MAX | GROUP_NON_UNIFORM_BITWISE_OR | GROUP_NON_UNIFORM_BITWISE_XOR => 0,
        GROUP_NON_UNIFORM_LOGICAL_OR | GROUP_NON_UNIFORM_LOGICAL_XOR => 0,
        GROUP_NON_UNIFORM_I_MUL => 1,
        GROUP_NON_UNIFORM_S_MIN => (i32::MAX >> up) as u32,
        GROUP_NON_UNIFORM_S_MAX => (i32::MIN >> up) as u32,
        GROUP_NON_UNIFORM_U_MIN | GROUP_NON_UNIFORM_BITWISE_AND | GROUP_NON_UNIFORM_LOGICAL_AND => u32::MAX,
        _ => return None,
    })
}
/// The identity of a float reduction.
pub fn identity_f(o: u16) -> Option<f64> {
    Some(match o {
        GROUP_NON_UNIFORM_F_ADD => 0.0,
        GROUP_NON_UNIFORM_F_MUL => 1.0,
        GROUP_NON_UNIFORM_F_MIN => f64::INFINITY,
        GROUP_NON_UNIFORM_F_MAX => f64::NEG_INFINITY,
        _ => return None,
    })
}
/// An integer reduction of two numbers, or of two booleans as 0 and ~0.
pub fn add(o: u16, x: u32, y: u32) -> Option<u32> {
    Some(match o {
        GROUP_NON_UNIFORM_I_ADD => x.wrapping_add(y),
        GROUP_NON_UNIFORM_I_MUL => x.wrapping_mul(y),
        GROUP_NON_UNIFORM_S_MIN => (x as i32).min(y as i32) as u32,
        GROUP_NON_UNIFORM_S_MAX => (x as i32).max(y as i32) as u32,
        GROUP_NON_UNIFORM_U_MIN => x.min(y),
        GROUP_NON_UNIFORM_U_MAX => x.max(y),
        GROUP_NON_UNIFORM_BITWISE_AND | GROUP_NON_UNIFORM_LOGICAL_AND => x & y,
        GROUP_NON_UNIFORM_BITWISE_OR | GROUP_NON_UNIFORM_LOGICAL_OR => x | y,
        GROUP_NON_UNIFORM_BITWISE_XOR | GROUP_NON_UNIFORM_LOGICAL_XOR => x ^ y,
        _ => return None,
    })
}

// ---------------------------------------------------------------- shares of a cooperative matrix

/// How many elements of a cooperative matrix invocation `lane` of a subgroup of `size` holds, and which of `size * even`
/// places its element i is. SPIR-V leaves both to the device ("an implementation-dependent number of components"), so with
/// `uneven` one of two neighbours holds some of the other's: a kernel that counts on `even` elements goes wrong.
pub fn share(even: u32, lane: u32, size: u32, uneven: bool) -> u32 {
    let d = if uneven && size > 1 { (even / 2).max(1) } else { 0 };
    if lane % 2 == 0 { even + d } else { even - d }
}
pub fn place(even: u32, lane: u32, size: u32, uneven: bool, i: u32) -> u32 {
    if i < even { lane * even + i } else { (lane + 1) * even + share(even, lane + 1, size, uneven) + (i - even) }
}

// ---------------------------------------------------------------- ballots

fn words(x: u128) -> [u32; 4] {
    [0, 32, 64, 96].map(|s| (x >> s) as u32)
}
/// The bits below n.
fn below(n: u32) -> u128 {
    if n >= 128 { u128::MAX } else { (1 << n) - 1 }
}

/// The value of one of the built-ins `MASKS` for an invocation.
pub fn mask(builtin: u32, me: u32, size: u32) -> [u32; 4] {
    let one = 1u128 << me;
    words(match builtin {
        4416 => one,
        4417 => below(size) & !below(me),
        4418 => below(size) & !below(me + 1),
        4419 => below(me + 1),
        _ => below(me),
    })
}

/// The ballot of the invocations that said yes.
pub fn ballot(yes: &[bool]) -> [u32; 4] {
    words(yes.iter().enumerate().fold(0, |a, (k, b)| a | (*b as u128) << k))
}

#[derive(Clone, Copy, PartialEq, Debug)]
pub enum Out {
    I(u32),
    B(bool),
    Undefined(&'static str),
}

/// InverseBallot, BallotBitExtract, BallotBitCount, BallotFindLSB and BallotFindMSB of the ballot `x` in invocation
/// `me`. `index`: the operand of BitExtract; `how`: the group operation of BitCount.
pub fn read(o: u16, x: [u32; 4], me: u32, size: u32, index: Option<Arg>, how: Option<u32>) -> Result<Out, Fail> {
    let x = x.iter().rev().fold(0u128, |a, w| a << 32 | *w as u128) & below(size);
    Ok(match o {
        GROUP_NON_UNIFORM_INVERSE_BALLOT => Out::B(x >> me & 1 == 1),
        GROUP_NON_UNIFORM_BALLOT_BIT_EXTRACT => match index {
            Some(Arg::Is(i)) if i < size => Out::B(x >> i & 1 == 1),
            Some(Arg::Data) => return Err(Unknown("a bit of a ballot chosen by data".into())),
            _ => Out::Undefined("a bit of a ballot past the end of the subgroup"),
        },
        GROUP_NON_UNIFORM_BALLOT_BIT_COUNT => Out::I(match how {
            Some(0) => x,
            Some(1) => x & below(me + 1),
            Some(2) => x & below(me),
            _ => return Err(Unknown(format!("group operation {how:?} of a count of bits"))),
        }
        .count_ones()),
        GROUP_NON_UNIFORM_BALLOT_FIND_LSB | GROUP_NON_UNIFORM_BALLOT_FIND_MSB if x == 0 => Out::Undefined("the first bit of an empty ballot"),
        GROUP_NON_UNIFORM_BALLOT_FIND_LSB => Out::I(x.trailing_zeros()),
        GROUP_NON_UNIFORM_BALLOT_FIND_MSB => Out::I(127 - x.leading_zeros()),
        _ => return Err(Unknown(format!("operation {o} on a ballot"))),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn from(o: u16, by: u32, cluster: Option<u32>, size: u32) -> Vec<Option<u32>> {
        sources(o, &vec![Arg::Is(by); size as usize], cluster, size).unwrap()
    }

    /// Every place is held once.
    #[test]
    fn shares_are_a_partition() {
        for (even, size) in [(1, 256), (4, 64), (8, 32), (256, 1), (128, 2)] {
            for uneven in [false, true] {
                let mut at: Vec<u32> = (0..size).flat_map(|l| (0..share(even, l, size, uneven)).map(move |i| place(even, l, size, uneven, i))).collect();
                at.sort();
                assert!(at.into_iter().eq(0..even * size), "{even} {size}");
            }
        }
    }

    #[test]
    fn identities_fit_their_type() {
        assert_eq!(identity(GROUP_NON_UNIFORM_S_MIN, 8), Some(127));
        assert_eq!(identity(GROUP_NON_UNIFORM_S_MAX, 16), Some(-32768i32 as u32));
        assert_eq!(identity(GROUP_NON_UNIFORM_S_MAX, 32), Some(1 << 31));
    }

    #[test]
    fn values_come_from_the_right_place() {
        let s = |x: &[i32]| x.iter().map(|x| u32::try_from(*x).ok()).collect::<Vec<_>>();
        assert_eq!(from(GROUP_NON_UNIFORM_BROADCAST, 5, None, 8), vec![Some(5); 8]);
        assert_eq!(from(GROUP_NON_UNIFORM_BROADCAST, 8, None, 8), vec![None; 8]);
        assert_eq!(from(GROUP_NON_UNIFORM_SHUFFLE_XOR, 3, None, 8), s(&[3, 2, 1, 0, 7, 6, 5, 4]));
        assert_eq!(from(GROUP_NON_UNIFORM_SHUFFLE_XOR, 8, None, 8), vec![None; 8]);
        assert_eq!(from(GROUP_NON_UNIFORM_SHUFFLE_UP, 2, None, 8), s(&[-1, -1, 0, 1, 2, 3, 4, 5]));
        assert_eq!(from(GROUP_NON_UNIFORM_SHUFFLE_DOWN, 2, None, 8), s(&[2, 3, 4, 5, 6, 7, -1, -1]));
        assert_eq!(from(GROUP_NON_UNIFORM_SHUFFLE_DOWN, u32::MAX, None, 8), vec![None; 8]);
        assert_eq!(from(GROUP_NON_UNIFORM_ROTATE_KHR, 3, None, 8), s(&[3, 4, 5, 6, 7, 0, 1, 2]));
        assert_eq!(from(GROUP_NON_UNIFORM_ROTATE_KHR, 1, Some(4), 8), s(&[1, 2, 3, 0, 5, 6, 7, 4]));
        assert_eq!(from(GROUP_NON_UNIFORM_ROTATE_KHR, u32::MAX, Some(4), 8), s(&[3, 0, 1, 2, 7, 4, 5, 6]));
        assert_eq!(from(GROUP_NON_UNIFORM_QUAD_BROADCAST, 2, None, 8), s(&[2, 2, 2, 2, 6, 6, 6, 6]));
        assert_eq!(from(GROUP_NON_UNIFORM_QUAD_SWAP, 0, None, 4), s(&[1, 0, 3, 2]));
        assert_eq!(from(GROUP_NON_UNIFORM_QUAD_SWAP, 1, None, 4), s(&[2, 3, 0, 1]));
        assert_eq!(from(GROUP_NON_UNIFORM_QUAD_SWAP, 2, None, 4), s(&[3, 2, 1, 0]));
        let by: Vec<Arg> = [7, 0, 8, 1].map(Arg::Is).to_vec();
        assert_eq!(sources(GROUP_NON_UNIFORM_SHUFFLE, &by, None, 4).unwrap(), s(&[-1, 0, -1, 1]));
    }

    #[test]
    fn operands_that_break_a_rule() {
        let by: Vec<Arg> = (0..8).map(Arg::Is).collect();
        for o in [GROUP_NON_UNIFORM_BROADCAST, GROUP_NON_UNIFORM_ROTATE_KHR, GROUP_NON_UNIFORM_QUAD_BROADCAST] {
            assert!(matches!(sources(o, &by, None, 8), Err(Fault(_))));
            assert!(matches!(sources(o, &[Arg::Undefined; 8], None, 8), Err(Fault(_))));
            assert!(matches!(sources(o, &[Arg::Data; 8], None, 8), Err(Unknown(_))));
        }
        // those of a shuffle may differ, and those of quads between the quads
        let s = |o, by: &[u32]| sources(o, &by.iter().map(|x| Arg::Is(*x)).collect::<Vec<_>>(), None, by.len() as u32).unwrap();
        assert_eq!(s(GROUP_NON_UNIFORM_SHUFFLE_XOR, &[0, 1, 1, 4]), [Some(0), Some(0), Some(3), None]);
        assert_eq!(s(GROUP_NON_UNIFORM_SHUFFLE_UP, &[0, 0, 3, 3]), [Some(0), Some(1), None, Some(0)]);
        assert_eq!(s(GROUP_NON_UNIFORM_SHUFFLE_DOWN, &[3, 3, 0, 0]), [Some(3), None, Some(2), Some(3)]);
        assert_eq!(s(GROUP_NON_UNIFORM_QUAD_BROADCAST, &[1, 1, 1, 1, 3, 3, 3, 3])[3..5], [Some(1), Some(7)]);
        assert_eq!(sources(GROUP_NON_UNIFORM_SHUFFLE, &[Arg::Undefined, Arg::Is(0)], None, 2).unwrap(), [None, Some(0)]);
        for c in [0, 3, 16] {
            assert!(matches!(folded(3, Some(c), 8), Err(Fault(_))), "{c}");
            assert!(matches!(sources(GROUP_NON_UNIFORM_ROTATE_KHR, &[Arg::Is(1); 8], Some(c), 8), Err(Fault(_))), "{c}");
        }
        // PartitionedReduceNV
        assert!(matches!(folded(6, Some(1), 8), Err(Unknown(_))));
    }

    #[test]
    fn sums() {
        let v: Vec<u32> = vec![1, 10, 100, 1000];
        let run = |how, c| {
            let r = folded(how, c, 4).unwrap();
            fold(&r, &v, &mut || Ok::<_, ()>(0), &mut |x, y| Ok(x + y)).unwrap()
        };
        assert_eq!(run(0, None), [1111; 4]);
        assert_eq!(run(1, None), [1, 11, 111, 1111]);
        assert_eq!(run(2, None), [0, 1, 11, 111]);
        assert_eq!(run(3, Some(2)), [11, 11, 1100, 1100]);
        assert_eq!(run(3, Some(1)), [1, 10, 100, 1000]);
        assert_eq!(widest(&folded(2, None, 4).unwrap()), [0..3]);
        assert_eq!(widest(&folded(3, Some(2), 4).unwrap()), [0..2, 2..4]);
        for o in GROUP_NON_UNIFORM_I_ADD..=GROUP_NON_UNIFORM_LOGICAL_XOR {
            assert!(identity(o, 32).is_some() != identity_f(o).is_some());
            if let Some(e) = identity(o, 32) {
                for x in [0, u32::MAX, 5, 0x8000_0001] {
                    if o < GROUP_NON_UNIFORM_LOGICAL_AND || x == 0 || x == u32::MAX {
                        assert_eq!(add(o, e, x), Some(x), "{o}");
                    }
                }
            }
        }
    }

    #[test]
    fn ballots() {
        // 40 invocations, those with an odd number
        let b = ballot(&(0..40).map(|k| k % 2 == 1).collect::<Vec<_>>());
        assert_eq!(b, [0xaaaa_aaaa, 0xaa, 0, 0]);
        let get = |o, me, index, how| read(o, b, me, 40, index, how).unwrap();
        assert_eq!(get(GROUP_NON_UNIFORM_INVERSE_BALLOT, 33, None, None), Out::B(true));
        assert_eq!(get(GROUP_NON_UNIFORM_INVERSE_BALLOT, 34, None, None), Out::B(false));
        assert_eq!(get(GROUP_NON_UNIFORM_BALLOT_BIT_EXTRACT, 0, Some(Arg::Is(39)), None), Out::B(true));
        assert!(matches!(get(GROUP_NON_UNIFORM_BALLOT_BIT_EXTRACT, 0, Some(Arg::Is(40)), None), Out::Undefined(_)));
        assert_eq!(get(GROUP_NON_UNIFORM_BALLOT_BIT_COUNT, 5, None, Some(0)), Out::I(20));
        assert_eq!(get(GROUP_NON_UNIFORM_BALLOT_BIT_COUNT, 5, None, Some(1)), Out::I(3));
        assert_eq!(get(GROUP_NON_UNIFORM_BALLOT_BIT_COUNT, 5, None, Some(2)), Out::I(2));
        assert_eq!(get(GROUP_NON_UNIFORM_BALLOT_FIND_LSB, 0, None, None), Out::I(1));
        assert_eq!(get(GROUP_NON_UNIFORM_BALLOT_FIND_MSB, 0, None, None), Out::I(39));
        // bits past the end of the subgroup do not count
        let high = [0, 0, 1, 0];
        assert!(matches!(read(GROUP_NON_UNIFORM_BALLOT_FIND_LSB, high, 0, 40, None, None).unwrap(), Out::Undefined(_)));
        assert_eq!(read(GROUP_NON_UNIFORM_BALLOT_FIND_LSB, high, 0, 128, None, None).unwrap(), Out::I(64));
        assert_eq!(mask(4416, 33, 64), [0, 2, 0, 0]);
        assert_eq!(mask(4417, 33, 64), [0, !1, 0, 0]);
        assert_eq!(mask(4418, 33, 64), [0, !3, 0, 0]);
        assert_eq!(mask(4419, 33, 64), [u32::MAX, 3, 0, 0]);
        assert_eq!(mask(4420, 33, 64), [u32::MAX, 1, 0, 0]);
        assert_eq!(mask(4417, 127, 128), [0, 0, 0, 1 << 31]);
    }
}
