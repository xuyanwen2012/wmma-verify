//! Number domains of the attention check (item 11). The interpreter of `exec.rs` is generic in
//! what a floating-point value is:
//!
//! - `Formal`: exact arithmetic with an abstract exp. Every value is evaluated in two fields at
//!   once, at a random point: `b` in Z_P, and, as long as no exp went into it, `a` in Z_Q, where
//!   P = 2 Q + 1 and both are prime. exp maps `a` to `G^a` in Z_P, G of order Q, so
//!   exp(x - y) = exp(x) / exp(y) holds exactly and nothing else about exp is used. An input
//!   element is a pair of independent random numbers. Two expressions in the inputs that are
//!   equal by the field laws and that rule get the same value; two that are not get different
//!   values except with a probability of about (number of terms) / 2^60.
//!   The order of scores is not part of the arithmetic: `cmp` looks a value up in `rank`, which
//!   the scenario fills for the scores of the specification. Decided are only comparisons that come
//!   out alike for all fp16 scores in that order: two scores of one row, a score and a constant
//!   that is not between the ends of fp16. Any other gets an arbitrary outcome and is counted in
//!   `undecided`: nothing found or not found after it is a verdict. An undecided `max` has no
//!   arbitrary outcome, its result is `Bad::Order`.
//!   A conversion to fp16 is exact here, which is right only if the value fits. `to16` has a list of
//!   what is known to fit: constants of fp16, the inputs, the scores of the specification (the
//!   verdict assumes that they fit), exp(x) with x known to be at most 0, and the output of the
//!   specification (an average of V). Every other result is `Bad::Range` for whatever computes with it.
//!   Known to be at most 0 means that the shader compared the score with the reference, directly or
//!   over other scores (`over`). That the scenario happens to order them so is not enough: a maximum
//!   that leaves out a column would then pass in every order in which another column is larger.
//! - `Ieee`: fp32 operations rounded to nearest, fp16 conversions rounded to nearest even. For
//!   the concrete run shown with a counterexample and for the special-value calculations. Not a
//!   model of a driver's rounding.

use std::cmp::Ordering;
use std::collections::{HashMap, HashSet};

use crate::value::{f16_bits, f16_value};

/// Why a value is not a number of the domain.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Bad {
    /// Cache contents no step wrote: may be inf or NaN, so even 0 * x is not 0.
    Stale = 1,
    /// Result of an access outside its buffer or array.
    Oob = 2,
    /// Read of memory nothing wrote.
    Unwritten = 3,
    /// Bits of one float format read as another (not decided in `Formal`).
    Reinterpreted = 4,
    /// An operation the exact domain has no value for (exp of an exp, x / (inf or NaN)).
    Unsupported = 5,
    /// Made from an fp16 number that is not known to fit.
    Range = 6,
    /// Made from the larger of two values whose order is not known.
    Order = 7,
}

pub trait Dom {
    type F: Copy + PartialEq + std::fmt::Debug;
    /// Whether a value has bits, so that integer instructions can work on them.
    const BITS: bool = false;
    /// The bits in fp32. None: not known.
    fn bits(&self, _: Self::F) -> Option<u32> {
        None
    }
    fn konst(&mut self, x: f64) -> Self::F;
    fn bad(&self, why: Bad) -> Self::F;
    /// The two fp16 halves (low, high) of an fp32 word.
    fn split(&mut self, w: Self::F) -> (Self::F, Self::F);
    fn join(&mut self, lo: Self::F, hi: Self::F) -> Self::F;
    fn add(&mut self, x: Self::F, y: Self::F) -> Self::F;
    fn sub(&mut self, x: Self::F, y: Self::F) -> Self::F;
    fn mul(&mut self, x: Self::F, y: Self::F) -> Self::F;
    fn neg(&mut self, x: Self::F) -> Self::F {
        let zero = self.konst(0.0);
        self.sub(zero, x)
    }
    fn abs(&mut self, x: Self::F) -> Self::F {
        let y = self.neg(x);
        self.max(x, y)
    }
    fn div(&mut self, x: Self::F, y: Self::F) -> Self::F;
    fn exp(&mut self, x: Self::F) -> Self::F;
    fn max(&mut self, x: Self::F, y: Self::F) -> Self::F;
    /// None: unordered (NaN).
    fn cmp(&mut self, x: Self::F, y: Self::F) -> Option<Ordering>;
    /// Whether a `cmp` had an arbitrary outcome so far.
    fn undecided(&self) -> bool {
        false
    }
    fn to16(&mut self, x: Self::F) -> Self::F;
    /// c + a b, row-major, a: m x k, b: k x n.
    fn muladd(&mut self, a: &[Self::F], b: &[Self::F], c: &[Self::F], d: (usize, usize, usize)) -> Vec<Self::F>;
}

// ---- exact domain ----

pub const P: u64 = 2305843009213691579;
pub const Q: u64 = 1152921504606845789;
/// A square without a meaning: with G = 4, exp(1) would be the number 4.
pub const G: u64 = 1062379987474071637;

/// x mod m for x < 2^127; P = 2^61 - 2373 and Q = 2^60 - 1187 are reduced by folding.
pub fn red(x: u128, m: u64) -> u64 {
    let (bits, k) = match m {
        P => (61, (1u64 << 61) - P),
        Q => (60, (1u64 << 60) - Q),
        _ => return (x % m as u128) as u64,
    };
    let mask = (1u128 << bits) - 1;
    let x = (x >> bits) * k as u128 + (x & mask); // < 2^80
    let x = ((x >> bits) * k as u128 + (x & mask)) as u64; // < 2^bits + 2^33
    if x >= m { x - m } else { x }
}
pub fn mulm(x: u64, y: u64, m: u64) -> u64 {
    red(x as u128 * y as u128, m)
}
pub fn addm(x: u64, y: u64, m: u64) -> u64 {
    let s = x + y;
    if s >= m { s - m } else { s }
}
pub fn subm(x: u64, y: u64, m: u64) -> u64 {
    if x >= y { x - y } else { x + m - y }
}
pub fn powm(mut x: u64, mut e: u64, m: u64) -> u64 {
    let mut r = 1;
    while e > 0 {
        if e & 1 == 1 {
            r = mulm(r, x, m);
        }
        x = mulm(x, x, m);
        e >>= 1;
    }
    r
}
pub fn invm(x: u64, m: u64) -> u64 {
    powm(x, m - 2, m)
}

const NO_A: u64 = u64::MAX;
const NEG_INF: u64 = u64::MAX;
const POS_INF: u64 = u64::MAX - 1;
const NAN: u64 = u64::MAX - 2;
/// inf of unknown sign, or NaN.
const NON_FIN: u64 = u64::MAX - 3;
const BAD0: u64 = u64::MAX - 100;
/// Added to `b` by a conversion to fp16 that is not known to fit.
const OPEN: u64 = 1 << 62;

/// A value of `Formal`: `b < P` for a finite value (with `a < Q`, or `NO_A` once an exp went into
/// it), `OPEN + b` for one that is `Bad::Range` (see `converted`), else one of the tags above.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct X {
    pub a: u64,
    pub b: u64,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    Fin,
    NegInf,
    PosInf,
    Nan,
    /// inf of unknown sign, or NaN
    NonFin,
    Bad(Bad),
}

impl X {
    pub const ZERO: X = X { a: 0, b: 0 };
    pub fn kind(self) -> Kind {
        match self.b {
            b if b < P => Kind::Fin,
            NEG_INF => Kind::NegInf,
            POS_INF => Kind::PosInf,
            NAN => Kind::Nan,
            NON_FIN => Kind::NonFin,
            b if b < OPEN + P => Kind::Bad(Bad::Range),
            b => Kind::Bad(match BAD0 - b {
                1 => Bad::Stale,
                2 => Bad::Oob,
                3 => Bad::Unwritten,
                4 => Bad::Reinterpreted,
                6 => Bad::Range,
                7 => Bad::Order,
                _ => Bad::Unsupported,
            }),
        }
    }
    fn tag(b: u64) -> X {
        X { a: NO_A, b }
    }
    fn is_zero(self) -> bool {
        self.b == 0 && (self.a == 0 || self.a == NO_A)
    }
    pub fn has_a(self) -> bool {
        self.a != NO_A
    }
    /// `b` before a conversion to fp16 that is not known to fit, if nothing was computed since. Where the
    /// value fits, the number is `b`; elsewhere it is inf.
    pub fn converted(self) -> Option<u64> {
        (OPEN..OPEN + P).contains(&self.b).then(|| self.b - OPEN)
    }
    /// The operand of an operation: only copies keep what `converted` returns.
    fn used(self) -> X {
        if self.converted().is_some() { X::tag(BAD0 - Bad::Range as u64) } else { self }
    }
}

pub fn splitmix(mut z: u64) -> u64 {
    z = z.wrapping_add(0x9e37_79b9_7f4a_7c15);
    z = (z ^ (z >> 30)).wrapping_mul(0xbf58_476d_1ce4_e5b9);
    z = (z ^ (z >> 27)).wrapping_mul(0x94d0_49bb_1331_11eb);
    z ^ (z >> 31)
}

/// The random point: input element `i` of tensor `t`.
pub fn atom(seed: u64, t: u64, i: u64) -> X {
    let h = splitmix(splitmix(seed ^ (t << 56)) ^ i);
    X { a: 1 + splitmix(h ^ 0xa5a5) % (Q - 1), b: 1 + splitmix(h ^ 0x5a5a) % (P - 1) }
}

/// What a value with a place in the order is.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Src {
    /// A score of the specification that its row sees, with the row.
    Score(u32),
    /// The same before the multiplication by scale: its size against a constant is not known.
    Dot(u32),
    Const,
    Inf,
}

/// Largest finite fp16 number.
pub const MAX16: f64 = 65504.0;

pub struct Formal {
    /// Order of the scores of the scenario, by `a`. Only the order inside a row means anything.
    pub rank: HashMap<u64, (f64, Src)>,
    /// `b` of values that are at least 1 in the reals, whatever the scores are: the sum of a row
    /// of the specification divided by exp of its largest score (that score adds exp(0) = 1, the
    /// others add positive numbers). Only `max(x, c)` with a constant c <= 1 uses it.
    pub ge1: HashSet<u64>,
    /// `a` of the inputs and `b` of the output of the specification, which fit fp16.
    pub inputs: HashSet<u64>,
    pub outs: HashSet<u64>,
    /// Comparisons with an arbitrary outcome, and the first `cmp` or `max` that is not decided.
    pub undecided: u64,
    pub why: Option<String>,
    /// By score: a larger score of the row it was last compared with.
    over: HashMap<u64, u64>,
    /// `a` of differences known to be at most 0, `b` of exp(x) for such x.
    fall: HashSet<u64>,
    weights: HashSet<u64>,
    pows: Vec<[u64; 256]>,
    last_inv: (u64, u64),
}

impl Default for Formal {
    fn default() -> Self {
        Self::new()
    }
}

impl Formal {
    pub fn new() -> Formal {
        let mut pows = Vec::new();
        let mut base = G;
        for _ in 0..8 {
            let mut t = [1u64; 256];
            for i in 1..256 {
                t[i] = mulm(t[i - 1], base, P);
            }
            base = mulm(t[255], base, P);
            pows.push(t);
        }
        let set = HashSet::new;
        Formal {
            // 1 is also exp(0), which no `konst` made
            rank: HashMap::from([(1, (1.0, Src::Const))]), ge1: set(), inputs: set(), outs: set(), undecided: 0, why: None,
            over: HashMap::new(), fall: set(), weights: set(), pows, last_inv: (1, 1),
        }
    }
    /// G^a mod P.
    pub fn gpow(&self, a: u64) -> u64 {
        let mut r = 1;
        for (i, t) in self.pows.iter().enumerate() {
            let d = (a >> (8 * i)) & 0xff;
            if d != 0 {
                r = mulm(r, t[d as usize], P);
            }
        }
        r
    }
    fn place(&self, x: X) -> Option<(f64, Src)> {
        match x.kind() {
            Kind::NegInf => Some((f64::NEG_INFINITY, Src::Inf)),
            Kind::PosInf => Some((f64::INFINITY, Src::Inf)),
            Kind::Fin if x.is_zero() => Some((0.0, Src::Const)),
            Kind::Fin if x.has_a() => self.rank.get(&x.a).copied(),
            _ => None,
        }
    }
    /// Whether the number fits fp16 for all inputs of the scenario. A list of what is known to; a
    /// constant that fp16 would round is not on it.
    fn fits(&self, x: X) -> bool {
        let place = if x.has_a() { self.place(x) } else { None };
        x.is_zero()
            || match place {
                Some((c, Src::Const)) => round16(c as f32) as f64 == c && c.abs() <= MAX16,
                Some((_, Src::Score(_))) => true,
                _ => false,
            }
            || x.has_a() && self.inputs.contains(&x.a)
            || !x.has_a() && self.weights.contains(&x.b)
            || self.outs.contains(&x.b)
    }
    /// The places of two values, and whether their order is the same for all inputs of the scenario.
    fn places(&self, x: X, y: X) -> (f64, f64, bool) {
        // Any order will do for a value without a place: `orders` returns None, and `cmp` counts it.
        let any = |x: X| ((splitmix(x.a ^ x.b) % 1000) as f64, Src::Inf);
        let (px, py) = (self.place(x), self.place(y));
        let known = px.is_some() && py.is_some();
        let ((i, s), (j, t)) = (px.unwrap_or_else(|| any(x)), py.unwrap_or_else(|| any(y)));
        let ok = match (s, t) {
            (Src::Inf, _) | (_, Src::Inf) | (Src::Const, Src::Const) => true,
            (Src::Score(r), Src::Score(q)) | (Src::Dot(r), Src::Dot(q)) => r == q,
            (Src::Score(_), Src::Const) => j.abs() >= MAX16,
            (Src::Const, Src::Score(_)) => i.abs() >= MAX16,
            _ => false,
        };
        (i, j, known && ok)
    }
    /// The order of two values: decided (Ok), or an arbitrary one (Err).
    fn orders(&mut self, x: X, y: X) -> Result<Ordering, Ordering> {
        let (i, j, ok) = self.places(x, y);
        let r = i.total_cmp(&j);
        // Equal reals must be equal values.
        if !ok || i == j {
            if self.why.is_none() {
                let show = |x: X| match (self.place(x), x.kind()) {
                    (Some((_, Src::Score(r))), _) => format!("a score of row {r}"),
                    (Some((_, Src::Dot(r))), _) => format!("a score of row {r} before scaling"),
                    (Some((c, _)), _) => format!("{c}"),
                    (_, Kind::Bad(w)) => format!("a value that is {w:?}"),
                    _ => "a value that is no score".into(),
                };
                self.why = Some(format!("comparison of {} with {}", show(x), show(y)));
            }
            return Err(r);
        }
        if let (Some((_, Src::Score(_))), Some((_, Src::Score(_)))) = (self.place(x), self.place(y)) {
            let (small, large) = if i < j { (x.a, y.a) } else { (y.a, x.a) };
            self.over.insert(small, large);
        }
        Ok(r)
    }
    /// Whether x - y <= 0 follows from the comparisons made so far, or from the numbers themselves.
    fn at_most(&self, x: X, y: X) -> bool {
        match (self.place(x), self.place(y)) {
            (Some((i, Src::Const)), Some((j, Src::Const))) => i <= j,
            (Some((_, Src::Score(_))), Some((_, Src::Score(_)))) => {
                // The scores on the way grow, so this ends.
                std::iter::successors(Some(x.a), |a| self.over.get(a).copied()).any(|a| a == y.a)
            }
            _ => false,
        }
    }
    fn inv(&mut self, b: u64) -> u64 {
        if self.last_inv.0 != b {
            self.last_inv = (b, invm(b, P));
        }
        self.last_inv.1
    }
    /// The result of an operation with a Bad or NaN operand, if there is one.
    fn poison(x: X, y: X) -> Option<X> {
        let r = |k: Kind| match k {
            Kind::Bad(w) => w as u8,
            _ => 0,
        };
        let (kx, ky) = (x.kind(), y.kind());
        match (r(kx), r(ky)) {
            (0, 0) if kx == Kind::Nan || ky == Kind::Nan => Some(X::tag(NAN)),
            (0, 0) => None,
            (i, j) => Some(if i >= j { x } else { y }.used()),
        }
    }
}

impl Dom for Formal {
    type F = X;
    fn konst(&mut self, x: f64) -> X {
        if x.is_nan() {
            return X::tag(NAN);
        }
        if x.is_infinite() {
            return X::tag(if x > 0.0 { POS_INF } else { NEG_INF });
        }
        if x == 0.0 {
            return X::ZERO;
        }
        // x = m 2^e with |m| < 2^53
        let (mut m, mut e) = (x.abs(), 0i32);
        while m.fract() != 0.0 {
            m *= 2.0;
            e -= 1;
        }
        if m >= 9007199254740992.0 {
            return self.bad(Bad::Unsupported);
        }
        let f = |md: u64| {
            let half = invm(2, md);
            let v = mulm(m as u64 % md, powm(half, (-e) as u64, md), md);
            if x < 0.0 { subm(0, v, md) } else { v }
        };
        let v = X { a: f(Q), b: f(P) };
        self.rank.insert(v.a, (x, Src::Const));
        v
    }
    fn bad(&self, why: Bad) -> X {
        X::tag(BAD0 - why as u64)
    }
    fn split(&mut self, w: X) -> (X, X) {
        if w.is_zero() {
            return (X::ZERO, X::ZERO);
        }
        let v = if let Kind::Bad(_) = w.kind() { w.used() } else { self.bad(Bad::Reinterpreted) };
        (v, v)
    }
    fn join(&mut self, lo: X, hi: X) -> X {
        if lo.is_zero() && hi.is_zero() {
            return X::ZERO;
        }
        match (lo.kind(), hi.kind()) {
            (Kind::Bad(_), _) => lo.used(),
            (_, Kind::Bad(_)) => hi.used(),
            _ => self.bad(Bad::Reinterpreted),
        }
    }
    fn add(&mut self, x: X, y: X) -> X {
        if let Some(p) = Formal::poison(x, y) {
            return p;
        }
        match (x.kind(), y.kind()) {
            (Kind::Fin, Kind::Fin) => {
                let a = if x.has_a() && y.has_a() { addm(x.a, y.a, Q) } else { NO_A };
                X { a, b: addm(x.b, y.b, P) }
            }
            (Kind::Fin, _) => y,
            (_, Kind::Fin) => x,
            (Kind::NonFin, _) | (_, Kind::NonFin) => X::tag(NON_FIN),
            (k, l) if k == l => x,
            _ => X::tag(NAN),
        }
    }
    fn sub(&mut self, x: X, y: X) -> X {
        let ny = match y.kind() {
            Kind::Fin => X { a: if y.has_a() { subm(0, y.a, Q) } else { NO_A }, b: subm(0, y.b, P) },
            Kind::NegInf => X::tag(POS_INF),
            Kind::PosInf => X::tag(NEG_INF),
            _ => y,
        };
        let r = self.add(x, ny);
        if r.kind() == Kind::Fin && r.has_a() && r.a != 0 && self.at_most(x, y) {
            self.fall.insert(r.a);
        }
        r
    }
    fn mul(&mut self, x: X, y: X) -> X {
        if let Some(p) = Formal::poison(x, y) {
            return p;
        }
        match (x.kind(), y.kind()) {
            (Kind::Fin, Kind::Fin) => {
                let a = if x.has_a() && y.has_a() { mulm(x.a, y.a, Q) } else { NO_A };
                X { a, b: mulm(x.b, y.b, P) }
            }
            _ if x.is_zero() || y.is_zero() => X::tag(NAN),
            // the sign of a formal value is not known
            _ => X::tag(NON_FIN),
        }
    }
    fn div(&mut self, x: X, y: X) -> X {
        if let Some(p) = Formal::poison(x, y) {
            return p;
        }
        match (x.kind(), y.kind()) {
            (Kind::Fin, Kind::Fin) => {
                if y.is_zero() {
                    return X::tag(if x.is_zero() { NAN } else { NON_FIN });
                }
                if x.is_zero() {
                    return X::ZERO;
                }
                let a = if x.has_a() && y.has_a() && y.a != 0 { mulm(x.a, invm(y.a, Q), Q) } else { NO_A };
                let i = self.inv(y.b);
                X { a, b: mulm(x.b, i, P) }
            }
            // 0 or NaN
            (Kind::Fin, Kind::NonFin) => self.bad(Bad::Unsupported),
            (Kind::Fin, _) => X::ZERO,
            (_, Kind::Fin) => X::tag(NON_FIN),
            _ => X::tag(NAN),
        }
    }
    fn exp(&mut self, x: X) -> X {
        match x.kind() {
            Kind::Fin if x.has_a() => {
                if x.a == 0 {
                    X { a: 1, b: 1 }
                } else {
                    let b = self.gpow(x.a);
                    if self.fall.contains(&x.a) || matches!(self.place(x), Some((c, Src::Const)) if c <= 0.0) {
                        self.weights.insert(b);
                    }
                    X { a: NO_A, b }
                }
            }
            Kind::Fin => self.bad(Bad::Unsupported),
            Kind::NegInf => X::ZERO,
            Kind::NonFin => self.bad(Bad::Unsupported),
            _ => x.used(),
        }
    }
    fn max(&mut self, x: X, y: X) -> X {
        if let Some(p) = Formal::poison(x, y) {
            return p;
        }
        if x == y {
            return x;
        }
        for (u, c) in [(x, y), (y, x)] {
            // A small positive `b` is the integer itself: a sum that depends on an input is such a
            // number with probability 2^-41 only. Rows past S have it, all their scores are 0.
            let ge1 = (1..1 << 20).contains(&u.b) || self.ge1.contains(&u.b);
            let low = matches!(self.place(c), Some((c, Src::Const)) if c <= 1.0);
            if low && u.kind() == Kind::Fin && ge1 {
                return u;
            }
        }
        match self.orders(x, y) {
            Ok(Ordering::Less) => y,
            Ok(_) => x,
            Err(_) => self.bad(Bad::Order),
        }
    }
    fn cmp(&mut self, x: X, y: X) -> Option<Ordering> {
        if Formal::poison(x, y).is_some_and(|p| p.kind() == Kind::Nan) {
            return None;
        }
        if x == y && !matches!(x.kind(), Kind::NonFin | Kind::Bad(_)) {
            return Some(Ordering::Equal);
        }
        Some(self.orders(x, y).unwrap_or_else(|any| {
            self.undecided += 1;
            any
        }))
    }
    fn undecided(&self) -> bool {
        self.undecided > 0
    }
    fn to16(&mut self, x: X) -> X {
        if x.kind() == Kind::Fin && !self.fits(x) { X { a: x.a, b: OPEN + x.b } } else { x }
    }
    fn muladd(&mut self, a: &[X], b: &[X], c: &[X], (m, k, n): (usize, usize, usize)) -> Vec<X> {
        let mut out = Vec::with_capacity(m * n);
        for i in 0..m {
            for j in 0..n {
                let z = c[i * n + j];
                let (mut sa, mut sb) = (z.a as u128, z.b as u128);
                let (mut fin, mut has_a) = (z.b < P, z.a != NO_A);
                for t in 0..k {
                    let (x, y) = (a[i * k + t], b[t * n + j]);
                    fin &= x.b < P && y.b < P;
                    has_a &= x.a != NO_A && y.a != NO_A;
                    if !fin {
                        break;
                    }
                    sb += x.b as u128 * y.b as u128;
                    if has_a {
                        sa += x.a as u128 * y.a as u128;
                    }
                }
                if fin {
                    let ra = if has_a { red(sa, Q) } else { NO_A };
                    out.push(X { a: ra, b: red(sb, P) });
                } else {
                    let mut s = z;
                    for t in 0..k {
                        let p = self.mul(a[i * k + t], b[t * n + j]);
                        s = self.add(s, p);
                    }
                    out.push(s);
                }
            }
        }
        out
    }
}

// ---- fp16 / fp32 ----

/// See the module comment. `Bad` values are NaN here.
#[derive(Default)]
pub struct Ieee;

pub fn round16(x: f32) -> f32 {
    if x.is_nan() { f32::NAN } else { f16_value(f16_bits(x as f64)) as f32 }
}

impl Dom for Ieee {
    type F = f32;
    const BITS: bool = true;
    /// NaN stands for a number that nobody knows.
    fn bits(&self, x: f32) -> Option<u32> {
        (!x.is_nan()).then(|| x.to_bits())
    }
    fn konst(&mut self, x: f64) -> f32 {
        x as f32
    }
    fn bad(&self, _: Bad) -> f32 {
        f32::NAN
    }
    fn split(&mut self, w: f32) -> (f32, f32) {
        let b = w.to_bits();
        (f16_value(b as u16) as f32, f16_value((b >> 16) as u16) as f32)
    }
    fn join(&mut self, lo: f32, hi: f32) -> f32 {
        f32::from_bits(f16_bits(lo as f64) as u32 | (f16_bits(hi as f64) as u32) << 16)
    }
    fn add(&mut self, x: f32, y: f32) -> f32 {
        x + y
    }
    fn sub(&mut self, x: f32, y: f32) -> f32 {
        x - y
    }
    fn mul(&mut self, x: f32, y: f32) -> f32 {
        x * y
    }
    // the sign of a zero counts where its bits are read
    fn neg(&mut self, x: f32) -> f32 {
        -x
    }
    fn abs(&mut self, x: f32) -> f32 {
        x.abs()
    }
    fn div(&mut self, x: f32, y: f32) -> f32 {
        x / y
    }
    fn exp(&mut self, x: f32) -> f32 {
        (x as f64).exp() as f32
    }
    fn max(&mut self, x: f32, y: f32) -> f32 {
        if x.is_nan() || y.is_nan() { f32::NAN } else { x.max(y) }
    }
    fn cmp(&mut self, x: f32, y: f32) -> Option<Ordering> {
        x.partial_cmp(&y)
    }
    fn to16(&mut self, x: f32) -> f32 {
        round16(x)
    }
    fn muladd(&mut self, a: &[f32], b: &[f32], c: &[f32], (m, k, n): (usize, usize, usize)) -> Vec<f32> {
        let mut out = Vec::with_capacity(m * n);
        for i in 0..m {
            for j in 0..n {
                let mut s = c[i * n + j];
                for t in 0..k {
                    s += a[i * k + t] * b[t * n + j];
                }
                out.push(s);
            }
        }
        out
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn prime(n: u64) -> bool {
        let (mut d, mut s) = (n - 1, 0);
        while d % 2 == 0 {
            d /= 2;
            s += 1;
        }
        // deterministic for 64 bits with these bases
        [2u64, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37].iter().all(|&a| {
            let mut x = powm(a, d, n);
            if x == 1 || x == n - 1 {
                return true;
            }
            for _ in 1..s {
                x = mulm(x, x, n);
                if x == n - 1 {
                    return true;
                }
            }
            false
        })
    }

    #[test]
    fn fields() {
        assert!(prime(P) && prime(Q) && P == 2 * Q + 1);
        assert_eq!(powm(G, Q, P), 1);
        assert_ne!(G, 1);
    }

    #[test]
    fn folding_is_mod() {
        for i in 0..2000u64 {
            let x = ((splitmix(i) as u128) << 64 | splitmix(!i) as u128) >> (1 + i % 90);
            assert_eq!(red(x, P) as u128, x % P as u128);
            assert_eq!(red(x, Q) as u128, x % Q as u128);
        }
        for m in [P, Q] {
            for x in [0, m as u128 - 1, m as u128, m as u128 * m as u128 - 1, (1 << 127) - 1] {
                assert_eq!(red(x, m) as u128, x % m as u128);
            }
        }
    }

    #[test]
    fn exp_is_a_homomorphism() {
        let mut d = Formal::new();
        for i in 0..50 {
            let (x, y) = (atom(1, 0, i), atom(1, 1, i));
            assert_eq!(d.gpow(x.a), powm(G, x.a, P));
            let s = d.sub(x, y);
            let l = d.exp(s);
            let (ex, ey) = (d.exp(x), d.exp(y));
            assert_eq!(l.b, d.div(ex, ey).b);
        }
        let (x, ninf) = (atom(1, 0, 0), d.konst(f64::NEG_INFINITY));
        let s = d.sub(ninf, x);
        assert_eq!(d.exp(s), X::ZERO);
        // the first rescale: 0 / exp(x - (-inf)) = 0, and exp(-inf - (-inf)) is not a number
        let g = d.sub(x, ninf);
        let g = d.exp(g);
        assert_eq!(d.div(X::ZERO, g), X::ZERO);
        let n = d.sub(ninf, ninf);
        assert_eq!(d.exp(n).kind(), Kind::Nan);
        // stale data survives a multiplication by 0
        let st = d.bad(Bad::Stale);
        assert_eq!(d.mul(X::ZERO, st).kind(), Kind::Bad(Bad::Stale));
    }

    #[test]
    fn constants_and_order() {
        let mut d = Formal::new();
        let (h, two) = (d.konst(0.5), d.konst(2.0));
        assert_eq!(d.mul(h, two), d.konst(1.0));
        let m = d.konst(-3.0);
        assert_eq!(d.cmp(m, h), Some(Ordering::Less));
        assert_eq!(d.undecided, 0);
        let (x, y) = (atom(1, 0, 0), atom(1, 0, 1));
        d.cmp(x, y);
        assert_eq!(d.undecided, 1);
        // Scores: decided inside a row and against numbers that are not inside fp16.
        for (v, r, row) in [(x, 1.0, 0), (y, 2.0, 0), (atom(1, 0, 2), 3.0, 1)] {
            d.rank.insert(v.a, (r, Src::Score(row)));
        }
        let (z, lo, inf) = (atom(1, 0, 2), d.konst(-MAX16), d.konst(f64::NEG_INFINITY));
        assert_eq!(d.cmp(x, y), Some(Ordering::Less));
        assert_eq!(d.cmp(x, lo), Some(Ordering::Greater));
        assert_eq!(d.cmp(inf, x), Some(Ordering::Less));
        assert_eq!(d.undecided, 1);
        let near = d.konst(-65503.5);
        for (i, v) in [near, m, X::ZERO, z].into_iter().enumerate() {
            d.cmp(x, v);
            assert_eq!(d.undecided, 2 + i as u64);
        }
    }

    #[test]
    fn only_what_is_known_fits_fp16() {
        let mut d = Formal::new();
        let (x, y) = (atom(1, 0, 0), atom(1, 0, 1));
        d.rank.insert(x.a, (1.0, Src::Score(0)));
        d.rank.insert(y.a, (2.0, Src::Score(0)));
        let weight = |d: &mut Formal, s, m| {
            let t = d.sub(s, m);
            let e = d.exp(t);
            d.to16(e).kind() == Kind::Fin
        };
        assert!(weight(&mut d, y, y));
        // x < y in this scenario, but nothing compared them
        assert!(!weight(&mut d, x, y));
        let mut d = Formal::new();
        let z = atom(1, 0, 2);
        for (v, r) in [(x, 1.0), (y, 2.0), (z, 3.0)] {
            d.rank.insert(v.a, (r, Src::Score(0)));
        }
        let m = d.max(x, y);
        let m = d.max(m, z);
        assert_eq!(m, z);
        assert!(weight(&mut d, x, z));
        assert!(!weight(&mut d, y, x));
        // a reference that is no score
        let one = d.konst(1.0);
        let r = d.sub(y, one);
        assert!(!weight(&mut d, y, r));

        // constants, inputs, outputs of the specification; not a sum or product of them
        let (v, w) = (atom(1, 3, 0), atom(1, 3, 1));
        d.inputs.extend([v.a, w.a]);
        let sum = d.add(v, w);
        for (c, ok) in [(1.0, true), (-MAX16, true), (65536.0, false), (1.0 / 1024.0 + 1.0, true), (1.0 / 4096.0 + 1.0, false)] {
            let c = d.konst(c);
            assert_eq!(d.to16(c) == c, ok, "{c:?}");
        }
        assert_eq!((d.to16(v), d.to16(x), d.to16(X::ZERO)), (v, x, X::ZERO));
        let s = d.to16(sum);
        assert_eq!((s.kind(), s.converted(), d.to16(s)), (Kind::Bad(Bad::Range), Some(sum.b), s));
        // the identity is gone as soon as something computes with it
        for r in [d.add(s, X::ZERO), d.mul(X::ZERO, s), d.exp(s), d.max(s, v), d.split(s).0, d.join(s, v)] {
            assert_eq!((r.kind(), r.converted()), (Kind::Bad(Bad::Range), None));
        }
        d.outs.insert(sum.b);
        assert_eq!(d.to16(sum), sum);
        // a comparison with it has no outcome
        assert_eq!(d.undecided, 0);
        d.cmp(s, v);
        assert_eq!(d.undecided, 1);
    }

    #[test]
    fn max_without_an_order() {
        let mut d = Formal::new();
        let (x, y) = (atom(1, 0, 0), atom(1, 0, 1));
        assert_eq!(d.max(x, y).kind(), Kind::Bad(Bad::Order));
        d.ge1.insert(x.b);
        for (c, ok) in [(0.5, true), (1.0, true), (1.0001, false)] {
            let c = d.konst(c);
            assert_eq!(d.max(x, c) == x, ok);
        }
        let (one, c) = (X { a: 1, b: 1 }, d.konst(1.5));
        assert_eq!(d.max(one, c), c);
    }

    #[test]
    fn formal_muladd_is_the_sum_of_products() {
        let mut d = Formal::new();
        let mk = |t: u64, n: u64| -> Vec<X> { (0..n).map(|i| atom(3, t, i)).collect() };
        let (a, b, c) = (mk(0, 6), mk(1, 12), mk(2, 8));
        let r = d.muladd(&a, &b, &c, (2, 3, 4));
        for i in 0..2 {
            for j in 0..4 {
                let mut s = c[i * 4 + j];
                for k in 0..3 {
                    let p = d.mul(a[i * 3 + k], b[k * 4 + j]);
                    s = d.add(s, p);
                }
                assert_eq!(r[i * 4 + j], s);
            }
        }
    }

    #[test]
    fn half_rounding() {
        assert_eq!(round16(65519.0), 65504.0);
        assert_eq!(round16(65520.0), f32::INFINITY);
        assert_eq!(round16(-65520.0), f32::NEG_INFINITY);
    }
}
