//! What Vulkan fixes about float steps on constants ("Precision and Operation of SPIR-V Instructions").
//!
//! The tool computes with exact numbers. For values that depend on tensor data, rounding is outside. A
//! constant can decide a branch, a loop or an address, so a step on constants counts only if every device
//! gets the number computed here; else the answer is UNKNOWN. Correctly rounded steps give an exact result
//! if there is one (`exec::representable` checks the result). What that does not cover is here:
//! - an operand that is denormal may be flushed to 0, and infinities and NaN need not be honoured
//!   (no module here has the modes DenormPreserve or SignedZeroInfNanPreserve): `usable`;
//! - OpFDiv may be off by 2.5 ULP, also when the quotient is a whole number: `quotient`;
//! - Fma and OpDot round products and partial sums, OpDot in an order nobody states: `sums`;
//! - Round (1) leaves the direction of a tie open: `tie`;
//! - without NoContraction a device may rearrange a chain of steps by the rules of exact arithmetic, so
//!   that other numbers are rounded on the way, also across a comparison, min, max or clamp; and the sign of
//!   a computed 0 is open: `Made`.
//!
//! A constant may come out of a matrix, for example through shared memory. The checks look through copies
//! (`Ar::peek`). A step that has such a constant and another one as operands is not computed: `behind`.

use super::exec::V;
use super::val::{exact, unk, Ar, Mat, S};
use crate::spec::sym::{cst, E, R};

/// How the value of an id came about.
#[derive(Clone, Copy, PartialEq, PartialOrd, Debug)]
pub enum Made {
    /// taken bit for bit from a constant, a uniform block, a push constant or an integer
    Bits,
    /// the result of a float step that is not rearranged with others: a conversion, or NoContraction
    Step,
    /// rounded to a whole number: round(x) + n is round(x + n), but no factor moves across it
    Rounded,
    /// a product without NoContraction
    Product,
    /// other arithmetic without NoContraction, or a value whose origin is not followed
    Chain,
}

/// Smallest normal number of a float type of `width` bits.
pub fn least(width: u32) -> f64 {
    2f64.powi(if width == 16 { -14 } else { -126 })
}

fn number(ar: &Ar, e: E) -> Option<f64> {
    if let E::C(b) = ar.peek(e) { Some(f64::from_bits(b)) } else { None }
}

/// Component i of a value if it is a float constant (a scalar or a uniform matrix: at every i).
fn at(ar: &Ar, v: &V, i: usize) -> Option<f64> {
    match v {
        V::S(S::F(e)) => number(ar, *e),
        V::C(xs) => at(ar, xs.get(i)?, 0),
        V::Mat(m) => match ar.behind(*m).m {
            Mat::Fill(e) => number(ar, e),
            _ => None,
        },
        _ => None,
    }
}

/// `f` on every float constant in a value, also on those in a matrix.
pub fn constants(ar: &Ar, v: &V, f: &mut dyn FnMut(f64) -> R<()>) -> R<()> {
    match v {
        V::S(S::F(e)) => number(ar, *e).map_or(Ok(()), f),
        V::C(xs) => xs.iter().try_for_each(|x| constants(ar, x, f)),
        V::Mat(m) => match &ar.behind(*m).m {
            Mat::Fill(e) => number(ar, *e).map_or(Ok(()), f),
            Mat::El(es) if ar.mats[*m as usize].konst => es.iter().filter_map(|e| number(ar, *e)).try_for_each(f),
            _ => Ok(()),
        },
        _ => Ok(()),
    }
}

/// Whether a value may have a constant in it whose number is not known here.
pub fn unknown(ar: &Ar, v: &V) -> bool {
    let of = |e: E| ar.konst(e) && number(ar, e).is_none();
    match v {
        V::S(S::F(e)) => of(*e),
        V::C(xs) => xs.iter().any(|x| unknown(ar, x)),
        V::Mat(m) => {
            ar.mats[*m as usize].konst
                && match &ar.behind(*m).m {
                    Mat::Fill(e) => of(*e),
                    Mat::El(es) => es.iter().any(|e| of(*e)),
                    _ => true,
                }
        }
        _ => false,
    }
}

/// Whether two operands (not matrices) may be constants other than 0 in the same component, and one of
/// them comes from a matrix, so that the step is not computed.
pub fn behind(ar: &Ar, a: &V, b: &V) -> bool {
    let of = |v: &V, i: usize| match v {
        V::S(S::F(e)) => Some(*e),
        V::C(xs) => if let Some(V::S(S::F(e))) = xs.get(i) { Some(*e) } else { None },
        _ => None,
    };
    (0..len(a).max(len(b))).any(|i| match (of(a, i), of(b, i)) {
        (Some(E::C(_)), Some(E::C(_))) => false,
        (Some(x), Some(y)) => ar.konst(x) && ar.konst(y),
        _ => false,
    })
}
fn len(v: &V) -> usize {
    if let V::C(xs) = v { xs.len() } else { 1 }
}

/// The constants in an operand of a float step, of `width` bits.
pub fn usable(ar: &Ar, v: &V, width: u32) -> R<()> {
    constants(ar, v, &mut |x| {
        if !x.is_finite() {
            return unk(format!("a float step on the constant {x}, which a device need not honour"));
        }
        if x != 0.0 && x.abs() < least(width) {
            return unk(format!("a float step on the constant {x:e}, which is denormal in {width} bits and may be flushed to 0"));
        }
        Ok(())
    })
}

/// Whether two operands are constants in the same component.
pub fn both(ar: &Ar, a: &V, b: &V) -> bool {
    (0..len(a).max(len(b))).any(|i| {
        let of = |v: &V| at(ar, v, if len(v) == 1 { 0 } else { i });
        of(a).is_some() && of(b).is_some()
    })
}

pub fn quotient(ar: &Ar, a: &V, b: &V) -> R<()> {
    if both(ar, a, b) { unk("a quotient of float constants, which may be off by 2.5 ULP") } else { Ok(()) }
}

pub fn tie(ar: &Ar, v: &V) -> R<()> {
    match (0..len(v)).filter_map(|i| at(ar, v, i)).find(|x| (x - x.trunc()).abs() == 0.5) {
        Some(x) => unk(format!("Round of the constant {x}, a tie, whose direction is left open")),
        None => Ok(()),
    }
}

/// The constant products a[i] * b[i] of one Fma or OpDot in `width` bits: each has to be exact, and so
/// has every partial sum in any order.
fn partial(ar: &Ar, p: &[f64], width: u32) -> R<()> {
    for set in 1..1u32 << p.len() {
        let mut s = 0.0;
        for (i, x) in p.iter().enumerate() {
            if set >> i & 1 == 1 {
                s = exact(false, s, *x)?;
            }
        }
        super::exec::representable(ar, &V::S(S::F(cst(s))), width)?;
    }
    Ok(())
}

/// Fma works component by component, OpDot (`dot`) adds the components up.
pub fn sums(ar: &Ar, a: &V, b: &V, width: u32, dot: bool) -> R<()> {
    let mut p = Vec::new();
    for i in 0..len(a) {
        if let (Some(x), Some(y)) = (at(ar, a, i), at(ar, b, i)) {
            p.push(exact(true, x, y)?);
        }
    }
    if dot { partial(ar, &p, width) } else { p.iter().try_for_each(|x| partial(ar, &[*x], width)) }
}

/// Whether the sum (`mul`: the product) of any of these numbers is exact in `width` bits, whatever the order: all are
/// whole multiples of one power of two, and the largest that a sum can be is one that the mantissa holds.
pub fn any_order(xs: &[f64], width: u32, mul: bool) -> bool {
    let (digits, most) = if width == 16 { (2f64.powi(11), 65504.0) } else { (2f64.powi(24), f32::MAX as f64) };
    if mul && xs.contains(&0.0) {
        // a product that overflows on the way would not come back to 0
        return xs.iter().all(|x| x.abs() <= 1.0);
    }
    let xs: Vec<f64> = xs.iter().copied().filter(|x| *x != if mul { 1.0 } else { 0.0 }).collect();
    if xs.len() < 2 {
        return true;
    }
    if xs.iter().any(|x| !x.is_finite()) {
        return false;
    }
    // x = odd * low(x); no number here is denormal in f64
    let low = |x: f64| {
        let m = x.to_bits() & (1 << 52) - 1 | 1 << 52;
        2f64.powi((x.to_bits() >> 52 & 0x7ff) as i32 - 1075 + m.trailing_zeros() as i32)
    };
    let small = xs.iter().map(|x| low(*x)).fold(f64::INFINITY, f64::min);
    if mul {
        let odd: f64 = xs.iter().map(|x| (x / low(*x)).abs()).product();
        let up: f64 = xs.iter().map(|x| x.abs().max(1.0)).product();
        let down: f64 = xs.iter().map(|x| x.abs().min(1.0)).product();
        odd <= digits && up <= most && down >= least(width)
    } else {
        let sum: f64 = xs.iter().map(|x| x.abs()).sum();
        sum / small <= digits && sum <= most && small >= least(width)
    }
}

/// Whether the float constant is a zero, whose sign is open if a float step gave it.
pub fn zero(e: E) -> bool {
    matches!(e, E::C(b) if f64::from_bits(b) == 0.0)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn v(x: &[f64]) -> V {
        V::C(x.iter().map(|x| V::S(S::F(cst(*x)))).collect())
    }

    #[test]
    fn sums_in_any_order() {
        let big = 16777216.0;
        assert!(any_order(&[big, -big, 1.0], 32, false) == false && any_order(&[1.0, 2.0, 3.0, -6.0], 16, false));
        assert!(any_order(&[1024.0, 1024.0], 16, false) && !any_order(&[1024.0, 1024.0, 1.0], 16, false));
        assert!(any_order(&[0.5, 0.25, 0.0], 16, false) && !any_order(&[1024.0, 0.5, 2.0], 16, false));
        assert!(any_order(&[big], 16, false) && any_order(&[0.0, 0.0], 32, false));
        assert!(any_order(&[3.0, 0.5, 5.0, 1.0], 16, true) && !any_order(&[45.0, 47.0], 16, true) && any_order(&[45.0, 45.0], 16, true));
        assert!(!any_order(&[256.0, 512.0, 0.5], 16, true) && !any_order(&[0.0, 4.0], 32, true));
        assert!(!any_order(&[2f64.powi(-10), 0.125, 0.25], 16, true));
        assert!(!any_order(&[1.0, 2f64.powi(-15)], 16, false) && !any_order(&[f64::INFINITY, 1.0], 32, false));
    }

    #[test]
    fn steps_on_constants() {
        let ar = Ar::default();
        let big = 16777216.0;
        // a dot product is exact only if it is in every order
        assert!(sums(&ar, &v(&[big, 2.0, 3.0]), &v(&[1.0, 1.0, 2.0]), 32, true).is_ok());
        assert!(sums(&ar, &v(&[big, -big, 1.0]), &v(&[1.0, 1.0, 1.0]), 32, true).is_err());
        assert!(sums(&ar, &v(&[big, -big, 1.0]), &v(&[1.0, 1.0, 1.0]), 32, false).is_ok());
        assert!(sums(&ar, &v(&[4097.0]), &v(&[4097.0]), 32, false).is_err());
        assert!(sums(&ar, &v(&[65.0]), &v(&[63.0]), 16, false).is_err());
        assert!(tie(&ar, &v(&[1.25, -2.5])).is_err() && tie(&ar, &v(&[1.25, 2.0])).is_ok());
        assert!(usable(&ar, &v(&[0.0, 2f64.powi(-14)]), 16).is_ok() && usable(&ar, &v(&[2f64.powi(-15)]), 16).is_err());
        assert!(usable(&ar, &v(&[2f64.powi(-127)]), 32).is_err() && usable(&ar, &v(&[f64::NAN]), 32).is_err());
        assert!(quotient(&ar, &v(&[6.0]), &v(&[3.0])).is_err());
        // a scalar meets every component of a vector
        assert!(both(&ar, &v(&[1.0, 2.0]), &V::S(S::F(cst(1.0)))));
        assert!(!both(&ar, &v(&[1.0]), &V::S(S::F(E::A(1)))));
    }
}
