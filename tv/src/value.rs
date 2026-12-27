//! Runtime values of the interpreter.
//!
//! Integers and booleans are concrete (32-bit, wrapping as in SPIR-V). Floating-point data
//! is symbolic: an `Atom` names the input element a value carries (e.g. `in(3,-1,5)`, input
//! element x = 3, y = -1, channel 5), arithmetic on symbolic values gives `Opq` (the set of
//! atoms it depends on), and a 32-bit word made of two f16 halves is a `Pair`, so that
//! `pack_f16x8` followed by the mask `&` keeps track of which half is zeroed. Float
//! constants are concrete (`F`). Cooperative matrices are descriptors (`Coop`).

use std::collections::BTreeSet;
use std::rc::Rc;

use crate::spirv::Id;

#[derive(Clone, Debug, PartialEq)]
pub enum V {
    I(u32),
    B(bool),
    F(f64),
    S(Rc<Sym>),
    C(Rc<Vec<V>>),
    P(Ptr),
    /// A descriptor-bound image or sampled image, by binding.
    Img(u32),
    M(Rc<Coop>),
    Undef,
    /// A numeric value (the numeric pass, `num.rs`): the set of results the SPIR-V permits.
    N(Rc<crate::num::Num>),
}

#[derive(Clone, Debug, PartialEq)]
pub enum Sym {
    Atom(String),
    Opq(BTreeSet<String>),
    /// A 32-bit word whose low and high 16 bits are the f16 values `.0` and `.1`.
    Pair(V, V),
    /// A boolean that depends on symbolic data.
    Bool(BTreeSet<String>),
}

#[derive(Clone, Debug, PartialEq)]
pub struct Ptr {
    pub var: Id,
    pub sc: u32,
    pub path: Vec<u32>,
    /// Pointee type.
    pub ty: Id,
}

/// A loaded fragment: its name (`A3.40`: the MatrixA fragment loaded in barrier interval 3 at
/// array element 40 (uvec4) of `sh`), its use, its shape and the label of each element as
/// the shared memory held it at the load (row-major, `rows * cols` labels; `0` is zero).
#[derive(Clone, Debug, PartialEq)]
pub struct Frag {
    pub name: String,
    pub usage: u32,
    pub rows: u32,
    pub cols: u32,
    pub elems: Vec<String>,
    /// The numeric pass: the f16 bits of each element (None outside the numeric pass, or when
    /// an element is not a single known value).
    pub num: Option<Rc<Vec<u16>>>,
}

#[derive(Clone, Debug, PartialEq)]
pub enum Coop {
    /// A loaded fragment.
    Load(Rc<Frag>),
    /// An accumulator: its initial value, and the (A, B) fragment pairs coopMatMulAdd added
    /// to it, in order (D = C + A * B: the operand roles are the position in the pair).
    Acc { name: String, init: String, steps: Vec<(Rc<Frag>, Rc<Frag>)>, num: Option<Rc<Vec<u32>>> },
}

impl Coop {
    pub fn zero(init: String) -> Coop {
        Coop::Acc { name: init.clone(), init, steps: Vec::new(), num: None }
    }
}

/// FNV-1a, 64 bits (the same function is in `Events.lean`).
pub fn fnv1a(h: u64, s: &str) -> u64 {
    s.bytes().fold(h, |h, b| (h ^ b as u64).wrapping_mul(1099511628211))
}
pub const FNV_BASIS: u64 = 14695981039346656037;

/// The probe elements of an accumulator with `n` rows or columns.
pub fn probes(n: u32) -> Vec<u32> {
    let mut v: Vec<u32> = [0, 1, 7, n.saturating_sub(1)].into_iter().filter(|x| *x < n).collect();
    v.sort();
    v.dedup();
    v
}

/// Digests of the products accumulator elements (r, c) of `acc` hold: the canonical string
/// `r,c:` followed by `a*b;` for each product of an A element and a B element (in the order the
/// MulAdds and their K index give them, products with a zero operand left out), `|` after each
/// element. A nonzero initial value is a leading `init=..;`. Returns (digest over every element,
/// digest over the probe elements only).
pub fn acc_digests(init: &str, steps: &[(Rc<Frag>, Rc<Frag>)], rows: u32, cols: u32) -> (u64, u64) {
    let canon = |r: u32, c: u32| format!("{r},{c}:{}|", elem_body(init, steps, r, c));
    let mut all = FNV_BASIS;
    for r in 0..rows {
        for c in 0..cols {
            all = fnv1a(all, &canon(r, c));
        }
    }
    let mut probe = FNV_BASIS;
    for &r in &probes(rows) {
        for &c in &probes(cols) {
            probe = fnv1a(probe, &canon(r, c));
        }
    }
    (all, probe)
}

/// The products accumulator element (r, c) holds, as `Events.lean` (`SPoly.body`) writes the
/// content of an element of `Variant.mainK`'s result: `a*b;` for each product of an A element
/// and a B element (in the order the MulAdds and their K index give them, products with a zero
/// operand left out); a nonzero initial value is a leading `init=..;`.
pub fn elem_body(init: &str, steps: &[(Rc<Frag>, Rc<Frag>)], r: u32, c: u32) -> String {
    let mut s = String::new();
    if init != "0" {
        s += &format!("init={init};");
    }
    for (a, b) in steps {
        for k in 0..a.cols {
            let la = &a.elems[(r * a.cols + k) as usize];
            let lb = &b.elems[(k * b.cols + c) as usize];
            if la != "0" && lb != "0" {
                s += &format!("{la}*{lb};");
            }
        }
    }
    s
}

impl V {
    pub fn atom(s: impl Into<String>) -> V {
        V::S(Rc::new(Sym::Atom(s.into())))
    }
    pub fn vec(xs: Vec<V>) -> V {
        V::C(Rc::new(xs))
    }
    pub fn is_concrete_scalar(&self) -> bool {
        matches!(self, V::I(_) | V::B(_) | V::F(_))
    }
    pub fn as_u32(&self) -> Result<u32, String> {
        match self {
            V::I(x) => Ok(*x),
            _ => Err(format!("expected a concrete integer, got {}", self.show())),
        }
    }
    pub fn as_bool(&self) -> Result<bool, String> {
        match self {
            V::B(x) => Ok(*x),
            _ => Err(format!("expected a concrete boolean, got {}", self.show())),
        }
    }
    pub fn comps(&self) -> Result<&Vec<V>, String> {
        match self {
            V::C(xs) => Ok(xs),
            _ => Err(format!("expected a composite, got {}", self.show())),
        }
    }

    /// Short human-readable form (diagnostics only).
    pub fn show(&self) -> String {
        match self {
            V::I(x) => format!("{x}"),
            V::B(b) => format!("{b}"),
            V::F(f) => format!("{f}f"),
            V::S(s) => match &**s {
                Sym::Atom(a) => a.clone(),
                Sym::Opq(set) => format!("opq{{{}}}", set.iter().cloned().collect::<Vec<_>>().join(",")),
                Sym::Pair(a, b) => format!("pair({},{})", a.show(), b.show()),
                Sym::Bool(set) => format!("sbool{{{}}}", set.iter().cloned().collect::<Vec<_>>().join(",")),
            },
            V::C(xs) => format!("[{}]", xs.iter().map(|x| x.show()).collect::<Vec<_>>().join(",")),
            V::P(p) => format!("ptr(%{} {:?})", p.var, p.path),
            V::Img(b) => format!("img(binding {b})"),
            V::M(m) => format!("{m:?}"),
            V::Undef => "undef".into(),
            V::N(n) => format!("num{:?}{:x?}", n.ty, n.c),
        }
    }

    /// The atoms a value depends on.
    pub fn atoms(&self, out: &mut BTreeSet<String>) {
        match self {
            V::S(s) => match &**s {
                Sym::Atom(a) => {
                    out.insert(a.clone());
                }
                Sym::Opq(set) | Sym::Bool(set) => out.extend(set.iter().cloned()),
                Sym::Pair(a, b) => {
                    a.atoms(out);
                    b.atoms(out);
                }
            },
            V::C(xs) => xs.iter().for_each(|x| x.atoms(out)),
            _ => {}
        }
    }

    pub fn opq(parts: &[&V]) -> V {
        let mut set = BTreeSet::new();
        for p in parts {
            p.atoms(&mut set);
        }
        V::S(Rc::new(Sym::Opq(set)))
    }
    pub fn sbool(parts: &[&V]) -> V {
        let mut set = BTreeSet::new();
        for p in parts {
            p.atoms(&mut set);
        }
        V::S(Rc::new(Sym::Bool(set)))
    }
}

/// f16 bits of a float constant (round to nearest even; constants in these shaders are exact).
pub fn f16_bits(x: f64) -> u16 {
    let f = x as f32;
    let b = f.to_bits();
    let sign = ((b >> 16) & 0x8000) as u16;
    let exp = ((b >> 23) & 0xff) as i32;
    let man = b & 0x7f_ffff;
    if exp == 0xff {
        return sign | 0x7c00 | if man != 0 { 0x200 } else { 0 };
    }
    let e = exp - 127 + 15;
    if e >= 0x1f {
        return sign | 0x7c00;
    }
    if e <= 0 {
        if e < -10 {
            return sign;
        }
        let m = man | 0x80_0000;
        let shift = (14 - e) as u32;
        let half = 1u32 << (shift - 1);
        let mut r = m >> shift;
        let rem = m & ((1 << shift) - 1);
        if rem > half || (rem == half && (r & 1) == 1) {
            r += 1;
        }
        return sign | r as u16;
    }
    let mut r = ((e as u32) << 10) | (man >> 13);
    let rem = man & 0x1fff;
    if rem > 0x1000 || (rem == 0x1000 && (r & 1) == 1) {
        r += 1;
    }
    sign | r as u16
}

pub fn f16_value(h: u16) -> f64 {
    let sign = if h & 0x8000 != 0 { -1.0 } else { 1.0 };
    let e = ((h >> 10) & 0x1f) as i32;
    let m = (h & 0x3ff) as f64;
    if e == 0 {
        sign * m * 2f64.powi(-24)
    } else if e == 0x1f {
        if m == 0.0 { sign * f64::INFINITY } else { f64::NAN }
    } else {
        sign * (1.0 + m / 1024.0) * 2f64.powi(e - 15)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn f16_roundtrip() {
        for x in [0.0, 1.0, -2.0, 65504.0, 6.103515625e-5, 5.960464477539063e-8, 0.5, 3.140625] {
            assert_eq!(f16_value(f16_bits(x)), x);
        }
        assert_eq!(f16_bits(1.0), 0x3c00);
        assert_eq!(f16_bits(-0.0), 0x8000);
    }
}
