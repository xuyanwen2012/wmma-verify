//! Exact symbolic values for `tv linear`.
//!
//! Variables are the elements of the tensors (`Var`). Three kinds of value:
//! - **Float**: an expression `E` of `spec::sym` over variables and integer words. Float steps are
//!   exact: rounding is not modelled, conversions between f16, f32 and integers are the identity.
//! - **Integer word** (`Word`): 32 bits, exactly as the instructions compute them.
//!   `Bits` is a constant and functions of single variables, given as tables over the whole range
//!   of the variable (16 or 256 values), on disjoint bits. And, or, xor, shifts and carry-free
//!   sums of such words are again such words; nothing is assumed about sign or width.
//!   `Lin` is a sum of variables with integer coefficients that is proven to stay inside int32.
//!   Everything else is an `Op`. A sum, product or dot product that is proven to stay inside int32
//!   (`Ar::ranges`) is read as one when it is compared; any other can only be evaluated on numbers.
//! - **Cooperative matrix**: elements, or a product, sum or element-wise product of matrices.
//!   Integer matrices carry a bound; a bound above int32 is UNKNOWN, never an answer.
//!
//! Two values are compared as polynomials in the variables. Equal polynomials are equal values.
//! Different ones are reported as different only with a numeric witness.

use std::hash::{BuildHasherDefault, Hasher};
use std::sync::Mutex;

/// Hash maps are only looked up, never iterated: the hash does not influence a result.
type HashMap<K, V> = std::collections::HashMap<K, V, BuildHasherDefault<Mix>>;
type HashSet<K> = std::collections::HashSet<K, BuildHasherDefault<Mix>>;
#[derive(Default)]
pub struct Mix(u64);
impl Hasher for Mix {
    fn finish(&self) -> u64 {
        self.0 ^ self.0 >> 32
    }
    fn write(&mut self, b: &[u8]) {
        for c in b.chunks(8) {
            let mut x = [0; 8];
            x[..c.len()].copy_from_slice(c);
            self.write_u64(u64::from_le_bytes(x));
        }
    }
    fn write_u64(&mut self, x: u64) {
        self.0 = (self.0.rotate_left(23) ^ x).wrapping_mul(0x9e37_79b9_7f4a_7c15);
    }
    fn write_u32(&mut self, x: u32) {
        self.write_u64(x as u64);
    }
    fn write_u16(&mut self, x: u16) {
        self.write_u64(x as u64);
    }
    fn write_u8(&mut self, x: u8) {
        self.write_u64(x as u64);
    }
    fn write_usize(&mut self, x: usize) {
        self.write_u64(x as u64);
    }
}

use super::def::El;
use super::exec::V;
use crate::interp::int_bin;
use crate::spec::sym::{self, atom, cst, Arena, Bad, Op, E, R, ZERO};
use crate::spirv::op;
use crate::value::f16_value;

pub fn unk<T>(s: impl Into<String>) -> R<T> {
    Err(Bad::Unknown(s.into()))
}

// ---------------------------------------------------------------- variables

/// A variable: tag (4 bits) and two indices (30 bits each).
pub type Var = u64;
pub const X: u64 = 1;
pub const XQ: u64 = 2;
pub const SX: u64 = 3;
pub const ZP: u64 = 4;
pub const Q: u64 = 5;
pub const SC: u64 = 6;
/// weight w[n][k] of an fp16 layer
pub const FW: u64 = 7;
/// x[m][k] quantized with the scale of row a and the zero point of row b, not both m
/// (15 bits each: m, k, a, b).
const XQO: u64 = 8;
/// The value of an integer word (index in `Ar::words`), as a float.
const WORD: u64 = 9;

pub fn var(tag: u64, i: u32, j: u32) -> Var {
    assert!(i < 1 << 30 && j < 1 << 30);
    atom(tag, (i as u64) << 30 | j as u64)
}
fn tag(v: Var) -> u64 {
    v >> 60
}
fn ij(v: Var) -> (u32, u32) {
    ((v >> 30 & 0x3fff_ffff) as u32, (v & 0x3fff_ffff) as u32)
}
fn four(v: Var) -> [u32; 4] {
    [45, 30, 15, 0].map(|s| (v >> s & 0x7fff) as u32)
}

/// The variable of a tensor element of the definition.
pub fn var_of(e: &El) -> Var {
    match *e {
        El::X(m, k) => var(X, m, k),
        El::Xq(m, k) => var(XQ, m, k),
        El::Sx(m) => var(SX, m, 0),
        El::Zp(m) => var(ZP, m, 0),
        El::Q(n, k) => var(Q, n, k),
        El::S(n, g) => var(SC, g, n),
        El::W(n, k) => var(FW, n, k),
    }
}

/// Smallest value and number of values of an integer variable.
fn domain(v: Var) -> Option<(i32, usize)> {
    match tag(v) {
        XQ | XQO | ZP => Some((-128, 256)),
        Q => Some((-8, 16)),
        _ => None,
    }
}

pub fn var_name(v: Var) -> String {
    let (i, j) = ij(v);
    match tag(v) {
        X => format!("x[{i}][{j}]"),
        XQ => format!("xq[{i}][{j}]"),
        SX => format!("sx[{i}]"),
        ZP => format!("zp[{i}]"),
        Q => format!("q[{i}][{j}]"),
        SC => format!("s[{j}][{i}]"),
        FW => format!("w[{i}][{j}]"),
        XQO => {
            let [m, k, a, b] = four(v);
            format!("(x[{m}][{k}] quantized with sx[{a}], zp[{b}])")
        }
        _ => format!("integer#{j}"),
    }
}

// ---------------------------------------------------------------- tables

/// A function of one variable, entry i for its i-th value. Interned for the whole process, so
/// that words can pass from one shader to the next.
#[derive(Debug)]
pub struct TabT {
    v: Vec<u32>,
    or: u32,
    id: u32,
}
#[derive(Clone, Copy, Debug)]
pub struct Tab(&'static TabT);
impl PartialEq for Tab {
    fn eq(&self, o: &Tab) -> bool {
        self.0.id == o.0.id
    }
}
impl Eq for Tab {}
impl std::hash::Hash for Tab {
    fn hash<H: std::hash::Hasher>(&self, h: &mut H) {
        self.0.id.hash(h)
    }
}

static TABS: Mutex<Option<HashMap<Vec<u32>, Tab>>> = Mutex::new(None);

fn tab(v: Vec<u32>) -> R<Tab> {
    let mut g = TABS.lock().unwrap();
    let m = g.get_or_insert_with(HashMap::default);
    if let Some(t) = m.get(&v) {
        return Ok(*t);
    }
    if m.len() >= 1 << 18 {
        return unk("too many different functions of one variable");
    }
    let t = Tab(Box::leak(Box::new(TabT { v: v.clone(), or: v.iter().fold(0, |a, b| a | b), id: m.len() as u32 })));
    m.insert(v, t);
    Ok(t)
}

// ---------------------------------------------------------------- words

/// A scalar of the interpreter.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum S {
    I(u32),
    B(bool),
    F(E),
    /// a word whose halves are the bits of two f16 values
    H(E, E),
    /// a word that is the bits of an f32 value
    FB(E),
    /// a word / boolean computed from the bits of floats (node of `Ar::f`)
    X(u32),
    SB(u32),
    /// undefined (reason number)
    U(u32),
    /// a word that depends on integer data (index in `Ar::words`)
    W(u32),
    /// the word c | table(variable): the common case, kept out of `Ar::words`
    V(Var, Tab, u32),
}
impl S {
    pub fn is_data(self) -> bool {
        matches!(self, S::W(_) | S::V(..))
    }
}
impl From<sym::S> for S {
    fn from(s: sym::S) -> S {
        match s {
            sym::S::I(x) => S::I(x),
            sym::S::B(x) => S::B(x),
            sym::S::F(x) => S::F(x),
            sym::S::H(a, b) => S::H(a, b),
            sym::S::FB(x) => S::FB(x),
            sym::S::X(x) => S::X(x),
            sym::S::SB(x) => S::SB(x),
            sym::S::U(x) => S::U(x),
        }
    }
}
fn y(s: S) -> R<sym::S> {
    Ok(match s {
        S::I(x) => sym::S::I(x),
        S::B(x) => sym::S::B(x),
        S::F(x) => sym::S::F(x),
        S::H(a, b) => sym::S::H(a, b),
        S::FB(x) => sym::S::FB(x),
        S::X(x) => sym::S::X(x),
        S::SB(x) => sym::S::SB(x),
        S::U(x) => sym::S::U(x),
        S::W(_) | S::V(..) => return unk("an integer that depends on data where a float, a boolean or float bits are expected"),
    })
}

/// Operations of opaque words besides the SPIR-V binary opcodes.
const TO_INT: u16 = 60000;
const CLAMP: u16 = 60001;
/// The value of an element of an integer matrix, a float that is a whole number inside of int32.
const WHOLE: u16 = 60002;

#[derive(Clone, PartialEq, Eq, Hash, Debug)]
pub enum Word {
    /// c | t1(v1) | t2(v2) | ..: the bits of c and of the tables are disjoint; variables ascending.
    Bits { c: u32, t: Box<[(Var, Tab)]> },
    /// c + k1*v1 + ..., variables ascending; proven to be in int32.
    Lin { c: i64, t: Box<[(Var, i64)]> },
    Op(u16, S, S, S),
}
impl Word {
    /// Whether the word means the same in another run of a shader.
    pub fn portable(&self) -> bool {
        !matches!(self, Word::Op(..))
    }
}

/// c | the tables, if the bits are disjoint.
fn mk_bits(mut c: u32, t: Vec<(Var, Vec<u32>)>) -> R<Option<Word>> {
    let mut used = c;
    let mut m: Vec<(Var, Vec<u32>)> = Vec::with_capacity(t.len());
    for (v, x) in t {
        match m.iter_mut().find(|y| y.0 == v) {
            Some(y) => y.1.iter_mut().zip(x).for_each(|(a, b)| *a |= b),
            None => m.push((v, x)),
        }
    }
    let mut out = Vec::with_capacity(m.len());
    for (v, mut x) in m {
        let (or, and) = x.iter().fold((0, !0), |(o, a), b| (o | b, a & b));
        if or & used != 0 {
            return Ok(None);
        }
        used |= or;
        c |= and;
        if or != and {
            x.iter_mut().for_each(|b| *b &= !and);
            out.push((v, tab(x)?));
        }
    }
    out.sort_unstable_by_key(|x| x.0);
    Ok(Some(Word::Bits { c, t: out.into() }))
}

/// A word made of bit fields of variables.
#[cfg(test)]
pub fn fields(t: Vec<(Var, Vec<u32>)>) -> R<Word> {
    mk_bits(0, t)?.ok_or(Bad::Unknown("overlapping fields".into()))
}

fn lin_range(c: i64, t: &[(Var, i64)]) -> (i64, i64) {
    let (mut lo, mut hi) = (c, c);
    for (v, k) in t {
        let (a, n) = domain(*v).expect("integer variable");
        let (p, q) = (a as i64 * k, (a as i64 + n as i64 - 1) * k);
        lo += p.min(q);
        hi += p.max(q);
    }
    (lo, hi)
}

fn product_range(a: (i64, i64), b: (i64, i64)) -> (i64, i64) {
    let p = [a.0 * b.0, a.0 * b.1, a.1 * b.0, a.1 * b.1];
    (*p.iter().min().unwrap(), *p.iter().max().unwrap())
}
/// The range of k * v + c, or of c if there is no variable.
fn byte_range((k, v, c): (i64, Var, i64)) -> (i64, i64) {
    if k == 0 { (c, c) } else { lin_range(c, &[(v, k)]) }
}
/// Which operands of a dot product are signed.
fn dot_signs(o: u16) -> [bool; 2] {
    match o {
        op::S_DOT | op::S_DOT_ACC_SAT => [true, true],
        op::SU_DOT | op::SU_DOT_ACC_SAT => [true, false],
        _ => [false, false],
    }
}
fn name(o: u16) -> &'static str {
    crate::spirv::op_name(o).unwrap_or("a dot product")
}

/// A bound after `steps` more roundings: each may add half a unit in the last of 11 digits.
fn more(b: f64, steps: i32) -> f64 {
    b * (1.0 + 2f64.powi(-11)).powi(steps)
}

/// c + sum k*v as a word, if it cannot leave int32.
pub fn mk_lin(c: i64, mut t: Vec<(Var, i64)>) -> R<Word> {
    t.sort_unstable_by_key(|x| x.0);
    let mut o: Vec<(Var, i64)> = Vec::with_capacity(t.len());
    for (v, k) in t {
        match o.last_mut() {
            Some(l) if l.0 == v => l.1 += k,
            _ => o.push((v, k)),
        }
    }
    o.retain(|x| x.1 != 0);
    let (lo, hi) = lin_range(c, &o);
    if lo < i32::MIN as i64 || hi > i32::MAX as i64 {
        return unk(format!("an integer sum that may leave int32 (range {lo} to {hi})"));
    }
    Ok(Word::Lin { c, t: o.into() })
}

// ---------------------------------------------------------------- matrices

pub enum Mat {
    /// Row-major elements.
    El(Vec<E>),
    /// Row-major elements, each one variable (0 in front) or a product of two.
    Vars(Vec<[Var; 2]>),
    Fill(E),
    /// a * b + c, with k = a's columns
    MulAdd { a: u32, b: u32, c: u32, k: u32 },
    Add(u32, u32),
    Sub(u32, u32),
    /// element-wise
    Mul(u32, u32),
    /// The result of one dynamic instance of OpPhi or OpSelect: a matrix, or poison.
    Copy(u32),
}
pub struct MatT {
    pub rows: u32,
    pub cols: u32,
    pub m: Mat,
    /// Why it is poison (`Ar::why`), if it is. Set when a later invocation of the subgroup turns
    /// out to differ, so it is read only when values are compared.
    pub poison: Option<u32>,
    /// integer matrix: a bound on the magnitude of its elements
    pub bound: Option<i64>,
    /// integer matrix: an element may be negative
    pub minus: bool,
    /// some element may be a constant other than 0 (integer matrices too: they are converted to float ones)
    pub konst: bool,
    /// a bound on the magnitude of the elements if they come from integers and constants alone (`size`)
    pub size: Option<f64>,
}

#[derive(Default)]
pub struct Ar {
    pub f: Arena,
    pub words: Vec<Word>,
    word_ix: HashMap<Word, u32>,
    /// words that are `Word::Op` and whose signed value is that of the operation over the integers, which
    /// lies in this range: `OpIAdd`, `OpISub`, `OpIMul`, and the dot products
    ranges: HashMap<u32, (i64, i64)>,
    pub mats: Vec<MatT>,
    mat_ix: HashMap<(u8, [u32; 5], Option<E>, bool), u32>,
    uni: HashMap<(u16, u32, u32, u32, u32, bool), (Option<Tab>, u32)>,
    /// products of two variables: `E::Q(i, 0)`, a value `spec::sym` treats as a unit
    prods: Vec<[Var; 2]>,
    nibs: Vec<Tab>,
    /// `size` of the nodes of `f`
    sizes: HashMap<u32, Option<f64>>,
    /// nodes of `f` that may be made of constants alone, some of them behind a matrix (`Ar::konst`)
    fixed: HashSet<u32>,
}

type Mono = [Var; 4];

/// How the reason of an undefined value begins if it is opaque (`Ar::opaque`).
const OPAQUE: &str = "not computed by the tool: ";

impl Ar {
    pub fn clear(&mut self) {
        self.f.clear();
        self.f.one_kind = true;
        self.words.clear();
        self.word_ix.clear();
        self.ranges.clear();
        self.mats.clear();
        self.mat_ix.clear();
        self.uni.clear();
        self.prods.clear();
        self.sizes.clear();
        self.fixed.clear();
    }

    // ---- floats and float bits: `spec::sym`

    /// The same scalar in `spec::sym`.
    pub fn sym(&self, s: S) -> R<sym::S> {
        y(s)
    }

    pub fn undefined(&mut self, why: &str) -> u32 {
        self.f.one_kind = true;
        self.f.undefined(why)
    }
    /// Why a value is undefined. (`u32::MAX`: a module-scope OpUndef inside a constant.)
    pub fn why(&self, u: u32) -> &str {
        self.f.why(u)
    }
    /// The result of an operation that is well defined but that the tool cannot compute. It behaves as an undefined
    /// value does, so whatever depends on it is seen to; what is a fault for an undefined value is then undecided.
    pub fn opaque(&mut self, what: &str) -> u32 {
        self.undefined(&format!("{OPAQUE}{what}"))
    }
    /// What a value is opaque because of; None: it is undefined.
    pub fn behind_opaque(&self, u: u32) -> Option<&str> {
        if u == u32::MAX { None } else { self.why(u).strip_prefix(OPAQUE) }
    }
    /// The result of an operation of `f` that may have dropped an operand (`Arena::doubt`).
    fn certain(&mut self, r: R<sym::S>) -> R<S> {
        match self.f.doubt.take() {
            Some(e) => unk(e),
            None => Ok(r?.into()),
        }
    }

    // The guards that item 10's `sym.rs` has since eebb3ce, in front of the version of this branch:
    // nothing is computed on a NaN constant, no product or quotient whose error may underflow is
    // taken as exact, and an operand that does not matter for the result (`false && x`, `x & 0`, a
    // select with equal arms) may hide an undefined value and is not decided.

    fn number(e: E) -> R<Option<f64>> {
        match e {
            E::C(b) if f64::from_bits(b).is_nan() => unk("arithmetic on a NaN constant"),
            E::C(b) => Ok(Some(f64::from_bits(b))),
            _ => Ok(None),
        }
    }
    pub fn f2(&mut self, o: Op, x: E, z: E) -> R<E> {
        if let (Some(a), Some(b)) = (Self::number(x)?, Self::number(z)?) {
            let small = match o {
                Op::Mul => a != 0.0 && b != 0.0 && (a * b).abs() < TINY,
                Op::Div => a != 0.0 && b != 0.0 && ((a / b).abs() < TINY || a.abs() < TINY),
                _ => false,
            };
            if small {
                return unk(format!("constant arithmetic {o:?}({a:e}, {b:e}) is not exact"));
            }
        }
        let r = self.f.f2(o, x, z)?;
        if let E::N(n) = r {
            // an element of a computed matrix is not known to be other than 0: added to a constant from a
            // matrix, the sum may be that constant
            let (p, q) = (self.peek(x), self.peek(z));
            let all = |e: E| matches!(e, E::C(_)) || self.konst(e);
            let behind = |a: E, b: E| !matches!(a, E::C(_)) && self.konst(a) && matches!(b, E::M(..));
            if all(p) && all(q) || matches!(o, Op::Add | Op::Sub | Op::Min | Op::Max) && (behind(p, q) || behind(q, p)) {
                self.fixed.insert(n);
            }
        }
        Ok(r)
    }
    pub fn f1(&mut self, o: Op, x: E) -> R<E> {
        Self::number(x)?;
        let r = self.f.f1(o, x)?;
        if let (E::N(n), true) = (r, matches!(self.peek(x), E::C(_)) || self.konst(x)) {
            self.fixed.insert(n);
        }
        Ok(r)
    }
    pub fn fcmp(&mut self, o: Op, x: E, z: E) -> R<S> {
        Self::number(x)?;
        Self::number(z)?;
        Ok(self.f.fcmp(o, x, z).into())
    }
    pub fn logic(&mut self, o: Op, a: S, b: S) -> R<S> {
        if o != Op::Not {
            match (a, b) {
                (S::U(_), _) => return Ok(a),
                (_, S::U(_)) => return Ok(b),
                (S::B(k), S::SB(_)) | (S::SB(_), S::B(k)) if k == (o == Op::Or) => {
                    return unk("a logical operation that ignores a condition on data");
                }
                _ => {}
            }
        }
        let r = self.f.logic(o, y(a)?, y(b)?);
        self.certain(r)
    }
    pub fn select(&mut self, c: S, a: S, b: S) -> R<S> {
        match c {
            S::B(true) => Ok(a),
            S::B(false) => Ok(b),
            S::SB(_) if a == b && !matches!(a, S::U(_)) => unk("a select that ignores a condition on data"),
            // an undefined arm counts, chosen or not
            S::SB(_) if matches!(a, S::U(_) | S::F(E::U(_))) => Ok(a),
            S::SB(_) if matches!(b, S::U(_) | S::F(E::U(_))) => Ok(b),
            _ => {
                let r = self.f.select(y(c)?, y(a)?, y(b)?);
                self.certain(r)
            }
        }
    }
    /// An integer operation on constants and the bits of floats.
    fn bits(&mut self, o: u16, a: S, b: S) -> R<S> {
        let sure = |es: &[E]| if es.iter().all(|e| matches!(e, E::A(_) | E::C(_))) { Ok(()) } else { unk("bits of a computed float are dropped") };
        match (o, a, b) {
            (_, S::U(_), _) => return Ok(a),
            (_, _, S::U(_)) => return Ok(b),
            (op::BITWISE_AND, S::I(m), w) | (op::BITWISE_AND, w, S::I(m)) => match (m, w) {
                (0, S::H(p, q)) => sure(&[p, q])?,
                (0, S::FB(e)) => sure(&[e])?,
                (0, S::X(_)) => return unk("bits of a computed word are dropped"),
                (0xffff, S::H(_, e)) | (0xffff_0000, S::H(e, _)) => sure(&[e])?,
                _ => {}
            },
            (op::SHIFT_LEFT_LOGICAL, S::H(_, e), S::I(16)) | (op::SHIFT_RIGHT_LOGICAL, S::H(e, _), S::I(16)) => sure(&[e])?,
            _ => {}
        }
        let r = self.f.int(o, y(a)?, y(b)?);
        let r = self.certain(r)?;
        let zero = |s: S| match s {
            S::H(p, q) => p == ZERO || q == ZERO || p == cst(-0.0) || q == cst(-0.0),
            S::FB(e) => e == ZERO || e == cst(-0.0),
            _ => false,
        };
        if matches!(r, S::I(_)) && (zero(a) || zero(b)) {
            return unk("the bits of a zero, whose sign is open");
        }
        Ok(r)
    }
    pub fn bits32(&mut self, x: E) -> R<S> {
        Ok(self.f.bits32(x)?.into())
    }
    pub fn of_bits32(&mut self, w: S) -> R<E> {
        if w.is_data() {
            return self.read_bits(w, 0, 32);
        }
        self.f.of_bits32(y(w)?)
    }
    pub fn pair(&mut self, a: E, b: E) -> R<S> {
        Ok(self.f.pair(a, b)?.into())
    }
    pub fn half(&mut self, w: S, k: u8) -> R<E> {
        if w.is_data() {
            return self.read_bits(w, 16 * k as u32, 16);
        }
        self.f.half(y(w)?, k)
    }

    /// The float whose bits are the `width` bits of a word from bit `at` on, if they depend on one variable and
    /// the float is a linear function of it: 0x6400 | w is 1024 + w for w < 1024.
    fn read_bits(&mut self, s: S, at: u32, width: u32) -> R<E> {
        let Word::Bits { c, t } = self.get(s)? else { return unk("the bits of a sum of integers as a float") };
        let mask = if width == 32 { u32::MAX } else { 0xffff };
        let value = |x: u32| {
            let x = x >> at & mask;
            let (f, least) = if width == 32 { (f32::from_bits(x) as f64, f32::MIN_POSITIVE as f64) } else { (f16_value(x as u16), 2f64.powi(-14)) };
            match f {
                _ if !f.is_finite() => unk("integer bits as a float that is not finite"),
                _ if x != 0 && f.abs() < least => unk(format!("integer bits as a float that is denormal in {width} bits or -0: a device may flush it to 0. An exponent in the bits avoids it, such as 0x6400 | w for 1024 + w")),
                _ => Ok(f),
            }
        };
        let live: Vec<&(Var, Tab)> = t.iter().filter(|x| x.1.0.or >> at & mask != 0).collect();
        let [(v, f)] = live[..] else {
            return if live.is_empty() { Ok(cst(value(c)?)) } else { unk("the bits of several integers as one float") };
        };
        let (low, _) = domain(*v).ok_or(Bad::Unknown("the bits of a float as another".into()))?;
        let y = f.0.v.iter().map(|x| value(x | c)).collect::<R<Vec<f64>>>()?;
        let step = y[1] - y[0];
        let first = y[0] - step * low as f64;
        // both ways round, so that a sum that f64 rounds does not pass for a line
        let line = |i: usize, x: f64| x == y[0] + step * i as f64 && y[0] == x - step * i as f64;
        if !y.iter().enumerate().all(|(i, x)| line(i, *x)) || first + step * low as f64 != y[0] {
            return unk("integer bits as a float that is no linear function of the integer");
        }
        let slope = self.mul(E::A(*v), cst(step))?;
        self.f2(Op::Add, slope, cst(first))
    }

    // ---- words

    pub fn word(&mut self, w: Word) -> S {
        if let Word::Bits { c, t } = &w {
            match t[..] {
                [] => return S::I(*c),
                [(v, f)] => return S::V(v, f, *c),
                _ => {}
            }
        }
        if let Word::Lin { c, t } = &w {
            if t.is_empty() {
                return S::I(*c as i32 as u32);
            }
        }
        S::W(self.intern(w))
    }
    fn intern(&mut self, w: Word) -> u32 {
        if let Some(i) = self.word_ix.get(&w) {
            return *i;
        }
        self.words.push(w.clone());
        self.word_ix.insert(w, self.words.len() as u32 - 1);
        self.words.len() as u32 - 1
    }

    /// x * y; a product of two variables is stored as such.
    pub fn mul(&mut self, x: E, y: E) -> R<E> {
        let v = |e: E| if let E::A(a) = e { (tag(a) != WORD).then_some(a) } else { None };
        if let (Some(a), Some(b)) = (v(x), v(y)) {
            self.prods.push([a.min(b), a.max(b)]);
            return Ok(E::Q(self.prods.len() as u32 - 1, 0));
        }
        self.f2(Op::Mul, x, y)
    }

    fn get(&self, s: S) -> R<Word> {
        match s {
            S::I(c) => Ok(Word::Bits { c, t: Box::new([]) }),
            S::W(i) => Ok(self.words[i as usize].clone()),
            S::V(v, f, c) => Ok(Word::Bits { c, t: Box::new([(v, f)]) }),
            _ => unk("integer arithmetic that mixes float bits and integer data"),
        }
    }

    /// The word as c + sum k*v over the integers (its signed value), if it has that form.
    fn lin(w: &Word) -> Option<(i64, Vec<(Var, i64)>)> {
        match w {
            Word::Lin { c, t } => Some((*c, t.to_vec())),
            Word::Bits { c, t } if t.is_empty() => Some((*c as i32 as i64, vec![])),
            Word::Bits { c, t } if t.len() == 1 => {
                let (v, f) = &t[0];
                let val = |i: usize| (f.0.v[i] | c) as i32 as i64;
                let k = val(1) - val(0);
                if (1..f.0.v.len()).any(|i| val(i) - val(i - 1) != k) {
                    return None;
                }
                Some((val(0) - k * domain(*v)?.0 as i64, vec![(*v, k)]))
            }
            _ => None,
        }
    }

    /// The range of the signed value of a word, if one is known.
    fn range(&self, s: S) -> Option<(i64, i64)> {
        let all = |c: u32, f: &Tab| {
            let v = f.0.v.iter().map(|b| (b | c) as i32 as i64);
            Some((v.clone().min()?, v.max()?))
        };
        match s {
            S::I(c) => Some((c as i32 as i64, c as i32 as i64)),
            S::V(_, f, c) => all(c, &f),
            S::W(i) => match &self.words[i as usize] {
                Word::Lin { c, t } => Some(lin_range(*c, t)),
                Word::Op(CLAMP, _, S::I(l), S::I(h)) => Some((*l as i32 as i64, *h as i32 as i64)),
                Word::Op(WHOLE, S::F(e), ..) => {
                    let E::M(m, ..) = e else { return None };
                    let t = &self.mats[*m as usize];
                    t.bound.map(|b| (if t.minus { -b } else { 0 }, b))
                }
                Word::Op(..) => self.ranges.get(&i).copied(),
                Word::Bits { c, t } if t.len() == 1 => all(*c, &t[0].1),
                Word::Bits { c, t } => {
                    // fields without the top bit: the sum of the least and of the most
                    let all = t.iter().fold(*c, |a, x| a | x.1.0.or);
                    (all >> 31 == 0).then_some((*c as i64, all as i64))
                }
            },
            _ => None,
        }
    }

    /// Byte k of a word as k1 * v + c, `signed` or not, or None. Without a variable, v is 0.
    fn byte(&self, s: S, k: u32, signed: bool) -> Option<(i64, Var, i64)> {
        let val = |b: u32| {
            let b = b >> (8 * k) & 0xff;
            if signed { b as u8 as i8 as i64 } else { b as i64 }
        };
        let one = |c: u32, v: Var, f: &Tab| {
            let (a, n) = (val(f.0.v[0] | c), val(f.0.v[1] | c));
            let even = f.0.v.windows(2).all(|w| val(w[1] | c) - val(w[0] | c) == n - a);
            even.then_some((n - a, v, a - (n - a) * domain(v)?.0 as i64))
        };
        match s {
            S::I(c) => Some((0, 0, val(c))),
            S::V(v, f, c) => one(c, v, &f),
            S::W(i) => match &self.words[i as usize] {
                Word::Bits { c, t } => {
                    let mut has = t.iter().filter(|x| x.1.0.or >> (8 * k) & 0xff != 0);
                    match (has.next(), has.next()) {
                        (None, _) => Some((0, 0, val(*c))),
                        (Some((v, f)), None) => one(*c, *v, f),
                        _ => None,
                    }
                }
                _ => None,
            },
            _ => None,
        }
    }

    /// The operation as a word that is read as one, if it cannot leave int32.
    fn proven(&mut self, w: Word, (lo, hi): (i64, i64)) -> R<S> {
        if lo < i32::MIN as i64 || hi > i32::MAX as i64 {
            return unk(format!("an integer sum that may leave int32 (range {lo} to {hi})"));
        }
        let s = self.word(w);
        if let S::W(i) = s {
            self.ranges.insert(i, (lo, hi));
        }
        Ok(s)
    }

    /// Integer operation `x o y` (a SPIR-V opcode), on any words.
    pub fn int(&mut self, o: u16, x: S, y_: S) -> R<S> {
        if let (S::I(a), S::I(b)) = (x, y_) {
            return Ok(match int_bin(o, a, b) {
                Ok(v) => S::I(v),
                // division by zero, overflowing division, shift by 32 or more
                Err(e) => S::U(self.undefined(&e)),
            });
        }
        if !x.is_data() && !y_.is_data() {
            return self.bits(o, x, y_);
        }
        if let S::U(_) = x {
            return Ok(x);
        }
        if let S::U(_) = y_ {
            return Ok(y_);
        }
        // one variable in all: apply the operation to every value it has
        let one = |s: S| match s {
            S::V(v, f, c) => Some((Some((v, f)), c)),
            S::I(c) => Some((None, c)),
            _ => None,
        };
        if let (Some((fa, ca)), Some((fb, cb))) = (one(x), one(y_)) {
            let v = fa.or(fb).expect("data").0;
            if fa.is_none_or(|f| f.0 == v) && fb.is_none_or(|f| f.0 == v) {
                let id = |f: Option<(Var, Tab)>| f.map_or(u32::MAX, |x| x.1.0.id);
                let n = domain(v).unwrap().1;
                let key = (o, id(fa), ca, id(fb), cb, n == 16);
                if let Some((f, c)) = self.uni.get(&key) {
                    return Ok(f.map_or(S::I(*c), |f| S::V(v, f, *c)));
                }
                let at = |f: Option<(Var, Tab)>, c: u32, i: usize| f.map_or(0, |x| x.1.0.v[i]) | c;
                let r: Result<Vec<u32>, String> = (0..n).map(|i| int_bin(o, at(fa, ca, i), at(fb, cb, i))).collect();
                let r = r.or_else(|e| unk(format!("{e} for some values of {}", var_name(v))))?;
                let w = mk_bits(0, vec![(v, r)])?.expect("one table");
                let w = self.word(w);
                match w {
                    S::V(_, f, c) => self.uni.insert(key, (Some(f), c)),
                    S::I(c) => self.uni.insert(key, (None, c)),
                    _ => unreachable!(),
                };
                return Ok(w);
            }
        }
        // and with a constant, of an or: on each side
        if let (op::BITWISE_AND, S::W(i), m @ S::I(_)) | (op::BITWISE_AND, m @ S::I(_), S::W(i)) = (o, x, y_) {
            if let Word::Op(op::BITWISE_OR, p, q, _) = self.words[i as usize] {
                let (p, q) = (self.int(o, p, m)?, self.int(o, q, m)?);
                return self.int(op::BITWISE_OR, p, q);
            }
        }
        // bits of floats and of integers in one word: kept as they are, for an and that takes them apart
        if o == op::BITWISE_OR && x.is_data() != y_.is_data() && !matches!((x, y_), (S::I(_), _) | (_, S::I(_))) {
            return Ok(self.word(Word::Op(o, x, y_, S::I(0))));
        }
        let (a, b) = (self.get(x)?, self.get(y_)?);
        if let (Word::Bits { c: ca, t: ta }, Word::Bits { c: cb, t: tb }) = (&a, &b) {
            if let Some(w) = self.bitwise(o, *ca, ta, *cb, tb)? {
                return Ok(self.word(w));
            }
        }
        // sums and multiples, proven to stay in int32
        if matches!(o, op::I_ADD | op::I_SUB | op::I_MUL) {
            if let (Some((ca, ta)), Some((cb, tb))) = (Self::lin(&a), Self::lin(&b)) {
                let scale = |k: i64, t: Vec<(Var, i64)>| t.into_iter().map(move |(v, x)| (v, x * k));
                let w = match o {
                    op::I_ADD => Some(mk_lin(ca + cb, ta.into_iter().chain(tb).collect())?),
                    op::I_SUB => Some(mk_lin(ca - cb, ta.into_iter().chain(scale(-1, tb)).collect())?),
                    _ if tb.is_empty() => Some(mk_lin(ca * cb, scale(cb, ta).collect())?),
                    _ if ta.is_empty() => Some(mk_lin(ca * cb, scale(ca, tb).collect())?),
                    _ => None,
                };
                if let Some(w) = w {
                    return Ok(self.word(w));
                }
            }
        }
        // a left shift of a sum is a multiple
        let (o, y_) = match (o, y_) {
            (op::SHIFT_LEFT_LOGICAL, S::I(n)) if n < 31 => (op::I_MUL, S::I(1 << n)),
            _ => (o, y_),
        };
        if matches!(o, op::I_ADD | op::I_SUB | op::I_MUL) {
            if let (Some(a), Some(b)) = (self.range(x), self.range(y_)) {
                let r = match o {
                    op::I_ADD => (a.0 + b.0, a.1 + b.1),
                    op::I_SUB => (a.0 - b.1, a.1 - b.0),
                    _ => product_range(a, b),
                };
                return self.proven(Word::Op(o, x, y_, S::I(0)), r);
            }
        }
        Ok(self.word(Word::Op(o, x, y_, S::I(0))))
    }

    /// Operations that act on the disjoint parts of the operands separately.
    fn bitwise(&mut self, o: u16, ca: u32, ta: &[(Var, Tab)], cb: u32, tb: &[(Var, Tab)]) -> R<Option<Word>> {
        let all = |c: u32, t: &[(Var, Tab)]| t.iter().fold(c, |a, x| a | x.1.0.or);
        // one operand is a constant: (parts, their constant, the constant)
        let by = if tb.is_empty() { Some((ta, ca, cb)) } else if ta.is_empty() { Some((tb, cb, ca)) } else { None };
        let mut parts = Vec::with_capacity(ta.len() + tb.len() + 1);
        match (o, by) {
            // a multiple of a sum of disjoint parts is the sum of the multiples
            (op::BITWISE_AND | op::I_MUL, Some((t, c, k))) => {
                parts.push(self.int(o, S::I(c), S::I(k))?);
                for (v, f) in t {
                    parts.push(self.int(o, S::V(*v, *f, 0), S::I(k))?);
                }
            }
            // xor / or with a constant: inside the bits of a table on the table, else on c
            (op::BITWISE_XOR | op::BITWISE_OR, Some((t, c, k))) => {
                parts.push(self.int(o, S::I(c), S::I(k & !all(0, t)))?);
                for (v, f) in t {
                    parts.push(self.int(o, S::V(*v, *f, 0), S::I(k & f.0.or))?);
                }
            }
            (op::SHIFT_LEFT_LOGICAL | op::SHIFT_RIGHT_LOGICAL | op::SHIFT_RIGHT_ARITHMETIC, _) if tb.is_empty() && cb < 32 => {
                parts.push(self.int(o, S::I(ca), S::I(cb))?);
                for (v, f) in ta {
                    parts.push(self.int(o, S::V(*v, *f, 0), S::I(cb))?);
                }
            }
            // no common bit: or, xor and the sum (no carry) are the union
            (op::BITWISE_XOR | op::BITWISE_OR | op::I_ADD, _) if all(ca, ta) & all(cb, tb) == 0 => {
                parts.push(S::I(ca | cb));
                parts.extend(ta.iter().chain(tb).map(|(v, f)| S::V(*v, *f, 0)));
            }
            _ => return Ok(None),
        }
        // the union of the parts, if they are disjoint
        let (mut c, mut used, mut t) = (0, 0, Vec::with_capacity(parts.len()));
        for p in parts {
            let (or, k) = match p {
                S::I(k) => (k, k),
                S::V(_, f, k) => (f.0.or | k, k),
                _ => return Ok(None),
            };
            if used & or != 0 {
                return Ok(None);
            }
            used |= or;
            c |= k;
            if let S::V(v, f, _) = p {
                t.push((v, f));
            }
        }
        t.sort_unstable_by_key(|x| x.0);
        for i in (1..t.len()).rev() {
            if t[i].0 == t[i - 1].0 {
                let S::V(v, f, k) = self.int(op::BITWISE_OR, S::V(t[i].0, t[i].1, 0), S::V(t[i].0, t[i - 1].1, 0))? else { return Ok(None) };
                c |= k;
                t[i - 1] = (v, f);
                t.remove(i);
            }
        }
        Ok(Some(Word::Bits { c, t: t.into() }))
    }

    /// Eight unsigned nibbles, the first in the low bits.
    pub fn nibbles(&mut self, v: [Var; 8]) -> R<S> {
        if self.nibs.is_empty() {
            for h in 0..8 {
                self.nibs.push(tab((0..16u32).map(|x| x << (4 * h)).collect())?);
            }
        }
        let mut t: Vec<(Var, Tab)> = v.into_iter().zip(self.nibs.iter().copied()).collect();
        t.sort_unstable_by_key(|x| x.0);
        assert!(t.windows(2).all(|w| w[0].0 < w[1].0));
        Ok(self.word(Word::Bits { c: 0, t: t.into() }))
    }

    /// The integer of `bits` bits that is in the low bits of a word, extended to 32 bits with its sign or with zeros.
    /// Of a sum it has to be proven that it fits, so that nothing is cut off.
    pub fn extend(&mut self, w: S, bits: u32, signed: bool) -> R<S> {
        let up = S::I(32 - bits);
        match w {
            S::U(_) => return Ok(w),
            _ if !w.is_data() => {
                if !signed && !matches!(w, S::I(_)) {
                    return self.int(op::BITWISE_AND, w, S::I((1 << bits) - 1));
                }
            }
            _ => {
                if self.fits(w, bits, signed) {
                    return Ok(w);
                }
                if let S::W(i) = w {
                    let sum = match &self.words[i as usize] {
                        Word::Lin { t, .. } if t.len() == 1 => {
                            // a function of one variable is cut off value by value
                            let w = self.canonical(self.words[i as usize].clone())?;
                            let w = self.word(w);
                            return self.extend(w, bits, signed);
                        }
                        Word::Lin { .. } => true,
                        Word::Op(..) => self.range(w).is_some(),
                        Word::Bits { .. } => false,
                    };
                    if sum {
                        let (l, h) = self.range(w).expect("a sum has a range");
                        return unk(format!("an integer sum that may leave {bits} bits (range {l} to {h})"));
                    }
                }
            }
        }
        let t = self.int(op::SHIFT_LEFT_LOGICAL, w, up)?;
        self.int(if signed { op::SHIFT_RIGHT_ARITHMETIC } else { op::SHIFT_RIGHT_LOGICAL }, t, up)
    }
    /// Whether a word is known to be an integer of `bits` bits, with a sign or without.
    pub fn fits(&self, w: S, bits: u32, signed: bool) -> bool {
        let (l, h) = if signed { (-(1i64 << (bits - 1)), (1i64 << (bits - 1)) - 1) } else { (0, (1i64 << bits) - 1) };
        self.range(w).is_some_and(|r| l <= r.0 && r.1 <= h)
    }
    /// Half k of a word as a 32-bit integer, `signed` or not.
    pub fn half_of(&mut self, w: S, k: u32, signed: bool) -> R<S> {
        let w = if k == 1 { self.int(op::SHIFT_RIGHT_LOGICAL, w, S::I(16))? } else { w };
        self.narrow(w, 16, signed)
    }
    /// A word as the content of a variable of `bits` bits: extended, but the bits of floats only with zeros. What
    /// needs the sign asks `extend` for it.
    pub fn narrow(&mut self, w: S, bits: u32, signed: bool) -> R<S> {
        let float = matches!(w, S::H(..) | S::FB(_) | S::X(_));
        self.extend(w, bits, signed && !float)
    }
    /// A word from two halves, of which only the low bits count.
    pub fn pack_halves(&mut self, a: S, b: S) -> R<S> {
        if let (S::H(x, _), S::H(z, _)) = (a, b) {
            return Ok(S::H(x, z));
        }
        for x in [a, b] {
            if let S::U(_) = x {
                return Ok(x);
            }
        }
        let a = self.int(op::BITWISE_AND, a, S::I(0xffff))?;
        let b = self.int(op::BITWISE_AND, b, S::I(0xffff))?;
        let b = self.int(op::SHIFT_LEFT_LOGICAL, b, S::I(16))?;
        self.int(op::BITWISE_OR, a, b)
    }

    /// An element of an integer matrix as a word.
    pub fn whole(&mut self, e: E) -> R<S> {
        match e {
            E::M(i, r, c) => {
                // through a matrix of loaded elements, unless it may turn out to be poison
                let t = &self.mats[i as usize];
                let at = r as usize * t.cols as usize + c as usize;
                match &t.m {
                    Mat::El(v) => { let e = v[at]; self.whole(e) }
                    Mat::Vars(v) if v[at][0] == 0 => { let e = E::A(v[at][1]); self.whole(e) }
                    Mat::Fill(e) => { let e = *e; self.whole(e) }
                    _ if t.bound.is_some_and(|b| b <= i32::MAX as i64) => Ok(self.word(Word::Op(WHOLE, S::F(e), S::I(0), S::I(0)))),
                    _ => unk("an element of an integer matrix without a known range"),
                }
            }
            E::A(_) | E::C(_) | E::U(_) => self.to_int(e),
            _ => unk("an element of an integer matrix that is not an integer"),
        }
    }

    /// The smaller (or `most`: the larger) of two integers.
    pub fn least(&mut self, x: S, z: S, signed: bool, most: bool) -> R<S> {
        match (x, z) {
            (S::U(_), _) => return Ok(x),
            (_, S::U(_)) => return Ok(z),
            (S::I(a), S::I(b)) => {
                let first = if signed { (a as i32) < b as i32 } else { a < b };
                return Ok(if first != most { x } else { z });
            }
            _ => {}
        }
        let (x, c) = match (x, z) {
            (S::I(c), x) | (x, S::I(c)) if x.is_data() => (x, c),
            _ => return unk("the smaller or larger of two integers that depend on data"),
        };
        if !signed && !(c >> 31 == 0 && self.range(x).is_some_and(|r| r.0 >= 0)) {
            return unk("the smaller or larger of unsigned integers, one of which may be 2^31 or more");
        }
        let (lo, hi) = if most { (c, i32::MAX as u32) } else { (i32::MIN as u32, c) };
        self.clamp(x, S::I(lo), S::I(hi))
    }

    /// Byte k of a word as a 32-bit integer, `signed` or not.
    pub fn byte_of(&mut self, w: S, k: u32, signed: bool) -> R<S> {
        if let S::U(_) = w {
            return Ok(w);
        }
        if k == 0 {
            return self.extend(w, 8, signed);
        }
        let t = self.int(op::SHIFT_LEFT_LOGICAL, w, S::I(24 - 8 * k))?;
        self.int(if signed { op::SHIFT_RIGHT_ARITHMETIC } else { op::SHIFT_RIGHT_LOGICAL }, t, S::I(24))
    }

    /// A word from the low bytes of four, the first in the low bits.
    pub fn pack_bytes(&mut self, b: &[S]) -> R<S> {
        let mut w = S::I(0);
        for (k, x) in b.iter().enumerate() {
            if let S::U(_) = x {
                return Ok(*x);
            }
            let x = self.int(op::BITWISE_AND, *x, S::I(0xff))?;
            let x = self.int(op::SHIFT_LEFT_LOGICAL, x, S::I(8 * k as u32))?;
            w = self.int(op::BITWISE_OR, w, x)?;
        }
        Ok(w)
    }

    /// The integer dot products `o` (OpSDot .. OpSUDotAccSat) on packed 4 x 8 bit vectors, plus `acc`. The
    /// sum is exact and proven to stay in int32, so it does not saturate either.
    pub fn dot(&mut self, o: u16, a: S, b: S, acc: S) -> R<S> {
        for s in [a, b, acc] {
            if let S::U(_) = s {
                return Ok(s);
            }
        }
        let over = |_| Bad::Unknown(format!("{} that may {}", name(o), if o >= op::S_DOT_ACC_SAT { "saturate" } else { "leave int32" }));
        let signed = dot_signs(o);
        let Some(mut r) = self.range(acc) else { return unk("dot product added to a value that is not a sum") };
        if signed == [false; 2] && r.0 < 0 {
            return unk("an unsigned dot product added to a value that may be negative");
        }
        let (mut c, mut t, mut linear) = (0, vec![], true);
        for k in 0..4 {
            let (Some(x), Some(z)) = (self.byte(a, k, signed[0]), self.byte(b, k, signed[1])) else {
                return unk("dot product of bytes that are not elements");
            };
            let p = product_range(byte_range(x), byte_range(z));
            r = (r.0 + p.0, r.1 + p.1);
            c += x.2 * z.2;
            t.extend([(x.1, x.0 * z.2), (z.1, z.0 * x.2)].into_iter().filter(|x| x.1 != 0));
            linear &= x.0 == 0 || z.0 == 0;
        }
        if linear {
            if let Some((c0, t0)) = Self::lin(&self.get(acc)?) {
                t.extend(t0);
                let w = mk_lin(c + c0, t).map_err(over)?;
                return Ok(self.word(w));
            }
        }
        self.proven(Word::Op(o, a, b, acc), r).map_err(over)
    }

    /// OpConvertFToS. Only a whole-numbered variable gives a word with a known form.
    pub fn to_int(&mut self, e: E) -> R<S> {
        match e {
            E::U(u) => Ok(S::U(u)),
            E::C(b) => {
                let v = f64::from_bits(b).trunc();
                if (-2147483648.0..2147483648.0).contains(&v) { Ok(S::I(v as i32 as u32)) } else { unk("conversion of an out-of-range float") }
            }
            E::A(a) if domain(a).is_some() => {
                let w = mk_lin(0, vec![(a, 1)])?;
                let w = self.canonical(w)?;
                Ok(self.word(w))
            }
            E::A(a) if tag(a) == WORD => Ok(S::W(a as u32)),
            E::N(_) if self.line(e, 4).is_some_and(|(_, k, c)| k.fract() == 0.0 && c.fract() == 0.0) => {
                let (v, k, c) = self.line(e, 4).expect("a line");
                let w = mk_lin(c as i64, vec![(v, k as i64)])?;
                let w = self.canonical(w)?;
                Ok(self.word(w))
            }
            _ => Ok(self.word(Word::Op(TO_INT, S::F(e), S::I(0), S::I(0)))),
        }
    }

    /// A sum of one variable as a table, so that bit operations apply.
    fn canonical(&self, w: Word) -> R<Word> {
        if let Word::Lin { c, t } = &w {
            if let [(v, k)] = t[..] {
                let (lo, n) = domain(v).unwrap();
                let f = (0..n as i64).map(|i| (c + k * (lo as i64 + i)) as u32).collect();
                return Ok(mk_bits(0, vec![(v, f)])?.expect("one table"));
            }
        }
        Ok(w)
    }

    /// Signed clamp. `clamp(int(round(x * (1 / sx)) + zp), -128, 127)` is the quantized element.
    pub fn clamp(&mut self, x: S, lo: S, hi: S) -> R<S> {
        let (S::I(l), S::I(h)) = (lo, hi) else { return unk("clamp to bounds that depend on data") };
        if l as i32 > h as i32 {
            return unk("clamp with minVal > maxVal");
        }
        let S::W(i) = x else {
            return match x {
                S::I(v) => Ok(S::I((v as i32).clamp(l as i32, h as i32) as u32)),
                S::V(v, f, c) => {
                    let t = f.0.v.iter().map(|b| ((b | c) as i32).clamp(l as i32, h as i32) as u32).collect();
                    let w = mk_bits(0, vec![(v, t)])?.expect("one table");
                    Ok(self.word(w))
                }
                S::U(_) => Ok(x),
                _ => unk("clamp of float bits"),
            };
        };
        // inside already, or a clamp of a clamp
        if self.range(x).is_some_and(|r| l as i32 as i64 <= r.0 && r.1 <= h as i32 as i64) {
            return Ok(x);
        }
        if let Word::Op(CLAMP, y, S::I(l0), S::I(h0)) = self.words[i as usize] {
            let (a, b) = ((l0 as i32).max(l as i32), (h0 as i32).min(h as i32));
            if a <= b {
                return self.clamp(y, S::I(a as u32), S::I(b as u32));
            }
        }
        if (l as i32, h as i32) == (-128, 127) {
            if let Word::Op(TO_INT, S::F(e), ..) = self.words[i as usize] {
                if let Some(v) = self.quantized(e) {
                    let w = self.canonical(mk_lin(0, vec![(v, 1)])?)?;
                    return Ok(self.word(w));
                }
            }
        }
        Ok(self.word(Word::Op(CLAMP, x, lo, hi)))
    }

    /// The variable for round(x[m][k] * (1 / sx[a])) + zp[b].
    fn quantized(&self, e: E) -> Option<Var> {
        let node = |e: E| if let E::N(n) = e { Some(self.f.nodes[n as usize]) } else { None };
        let f = |s: sym::S| if let sym::S::F(e) = s { Some(e) } else { None };
        // a product or sum with its operands in either order
        let two = |e: E, o: Op| -> Option<[(E, E); 2]> {
            let n = node(e).filter(|n| n.op == o)?;
            let (a, b) = (f(n.a[0])?, f(n.a[1])?);
            Some([(a, b), (b, a)])
        };
        let is = |e: E, t: u64| if let E::A(a) = e { (tag(a) == t).then_some(a) } else { None };
        for (z, r) in two(e, Op::Add)? {
            let Some(zp) = is(z, ZP) else { continue };
            let r = node(r).filter(|n| n.op == Op::RoundEven)?;
            for (x, i) in two(f(r.a[0])?, Op::Mul)? {
                let Some(x) = is(x, X) else { continue };
                let d = node(i).filter(|n| n.op == Op::Div && n.a[0] == sym::S::F(cst(1.0)))?;
                let sx = is(f(d.a[1])?, SX)?;
                let ((m, k), a, b) = (ij(x), ij(sx).0, ij(zp).0);
                if m == a && m == b {
                    return Some(var(XQ, m, k));
                }
                if [m, k, a, b].iter().any(|v| *v >= 1 << 15) {
                    return None;
                }
                return Some(atom(XQO, (m as u64) << 45 | (k as u64) << 30 | (a as u64) << 15 | b as u64));
            }
        }
        None
    }

    /// The value of a word as a float: OpConvertSToF, or OpConvertUToF if `unsigned`.
    pub fn to_float(&mut self, s: S, unsigned: bool) -> R<E> {
        match s {
            S::I(v) => Ok(cst(if unsigned { v as f64 } else { v as i32 as f64 })),
            S::U(u) => Ok(E::U(u)),
            S::W(_) | S::V(..) => {
                let w = &self.get(s)?;
                if unsigned && !self.range(s).is_some_and(|r| r.0 >= 0) {
                    return unk("conversion of data as an unsigned integer");
                }
                if let Word::Op(WHOLE, S::F(e), ..) = w {
                    return Ok(*e);
                }
                if let Some((0, t)) = Self::lin(w) {
                    if let [(v, 1)] = t[..] {
                        return Ok(E::A(v));
                    }
                }
                let i = match s {
                    S::W(i) => i,
                    _ => self.intern(w.clone()),
                };
                Ok(E::A(atom(WORD, i as u64)))
            }
            _ => unk("conversion of float bits to float"),
        }
    }

    /// Bound on the magnitude of an integer-valued element.
    fn magnitude(&self, e: E) -> Option<i64> {
        match e {
            E::C(b) => Some(f64::from_bits(b).abs() as i64),
            E::A(a) if tag(a) == WORD => match &self.words[(a & 0xffff_ffff) as usize] {
                Word::Lin { c, t } => {
                    let (l, h) = lin_range(*c, t);
                    Some(l.abs().max(h.abs()))
                }
                Word::Bits { c, t } if t.len() == 1 => t[0].1.0.v.iter().map(|b| ((b | c) as i32 as i64).abs()).max(),
                _ => match self.ranges.get(&(a as u32)) {
                    Some((l, h)) => Some(l.abs().max(h.abs())),
                    None => Some(1 << 31),
                },
            },
            E::A(a) => domain(a).map(|(l, n)| (l as i64).abs().max(l as i64 + n as i64 - 1)),
            // undefined elements are reported when they reach an output
            E::U(_) => Some(0),
            _ => None,
        }
    }

    /// Bound on the magnitude of a float that is computed from integers and constants alone; none if
    /// tensor data goes in, or an operation without a rule.
    pub fn size(&mut self, e: E) -> Option<f64> {
        // the arguments first, without recursion: sums may be thousands of nodes deep
        let mut todo = vec![e];
        while let Some(e) = todo.last().copied() {
            let E::N(n) = e else {
                todo.pop();
                continue;
            };
            if self.sizes.contains_key(&n) {
                todo.pop();
                continue;
            }
            let node = self.f.nodes[n as usize];
            let args: &[sym::S] = match node.op {
                Op::Add | Op::Sub | Op::Mul | Op::Div | Op::Min | Op::Max => &node.a[..2],
                Op::Neg | Op::Abs | Op::Floor | Op::RoundEven => &node.a[..1],
                Op::Sel => &node.a[1..],
                _ => &[],
            };
            let mut v = Vec::with_capacity(2);
            let mut wait = None;
            for a in args {
                match a {
                    sym::S::F(E::N(m)) if !self.sizes.contains_key(m) => wait = Some(E::N(*m)),
                    sym::S::F(x) => v.push(self.known(*x)),
                    _ => v.push(None),
                }
                // one operand without a bound: the others do not matter
                if v.last() == Some(&None) {
                    wait = None;
                    break;
                }
            }
            if let Some(w) = wait {
                todo.push(w);
                continue;
            }
            let all: Option<Vec<f64>> = v.into_iter().collect();
            // (1024 + w) - 1032 is a small number again
            let line = self.line(E::N(n), 4).and_then(|(v, k, c)| {
                let (low, count) = domain(v)?;
                let at = |x: f64| (k * x + c).abs();
                Some(at(low as f64).max(at(low as f64 + count as f64 - 1.0)))
            });
            let b = line.or(all.and_then(|v| {
                Some(match (node.op, &v[..]) {
                    (Op::Add | Op::Sub, [a, b]) => more(a + b, 1),
                    (Op::Mul, [a, b]) => more(a * b, 1),
                    // a divisor that is not a constant can be 0
                    (Op::Div, [a, _]) => match node.a[1] {
                        sym::S::F(E::C(c)) => more(a / f64::from_bits(c).abs(), 1),
                        _ => f64::INFINITY,
                    },
                    (Op::Min | Op::Max | Op::Sel, [a, b]) => a.max(*b),
                    (Op::Neg | Op::Abs, [a]) => *a,
                    (Op::Floor | Op::RoundEven, [a]) => a.ceil(),
                    _ => return None,
                })
            }));
            self.sizes.insert(n, b);
            todo.pop();
        }
        self.known(e)
    }
    /// (v, k, c) if the float is k * v + c for an integer variable v, by at most `depth` steps with constants
    /// that f64 computes exactly.
    fn line(&self, e: E, depth: u32) -> Option<(Var, f64, f64)> {
        let n = match e {
            E::A(v) => return domain(v).map(|_| (v, 1.0, 0.0)),
            E::N(n) if depth > 0 => self.f.nodes[n as usize],
            _ => return None,
        };
        let (sym::S::F(x), sym::S::F(y)) = (n.a[0], n.a[1]) else { return None };
        let small = |x: f64| x == 0.0 || (2f64.powi(-20)..2f64.powi(20)).contains(&x.abs()) && (x * 2f64.powi(20)).fract() == 0.0;
        let (v, k, c) = match (n.op, x, y) {
            (Op::Add, E::C(b), e) | (Op::Add, e, E::C(b)) => self.line(e, depth - 1).map(|(v, k, c)| (v, k, c + f64::from_bits(b)))?,
            (Op::Sub, e, E::C(b)) => self.line(e, depth - 1).map(|(v, k, c)| (v, k, c - f64::from_bits(b)))?,
            _ => return None,
        };
        (small(k) && small(c)).then_some((v, k, c))
    }
    /// `size` of a leaf or of a node that has been looked at.
    fn known(&self, e: E) -> Option<f64> {
        match e {
            E::C(b) => Some(f64::from_bits(b).abs()),
            E::N(n) => self.sizes[&n],
            E::Q(i, _) => self.pair_size(self.prods[i as usize]),
            E::M(i, ..) => self.mats[i as usize].size,
            e => self.magnitude(e).map(|b| b as f64),
        }
    }
    /// `size` of the product of two variables (0 in front: of one).
    fn pair_size(&self, v: [Var; 2]) -> Option<f64> {
        let of = |v: Var| self.magnitude(E::A(v)).map(|b| b as f64);
        if v[0] == 0 { of(v[1]) } else { Some(more(of(v[0])? * of(v[1])?, 1)) }
    }

    /// Whether the floats that come from integers and constants alone can be 16-bit floats: from 65520 on
    /// they round to infinity. (Real data has no such bound here: its rounding and range are outside.)
    pub fn in_half_range(&mut self, v: &V) -> bool {
        let small = |b: Option<f64>| b.is_none_or(|b| b < 65520.0);
        match v {
            V::S(S::F(e)) => small(self.size(*e)),
            V::S(S::H(a, b)) => small(self.size(*a)) && small(self.size(*b)),
            V::Mat(i) => small(self.mats[*i as usize].size),
            V::C(xs) => xs.iter().all(|x| self.in_half_range(x)),
            _ => true,
        }
    }

    /// Whether a value `v` of 16-bit floats, a sum or (if `mul`) product of `a`, is what the definition
    /// has: a 4-bit weight times its scale, a tensor element itself, a whole number that 16 bits hold, or
    /// one times a power of two; or it is one of `a` unchanged. Any other sum or product is one of fp32 values there, and rounding is not
    /// modelled. Without `a`: a value that is only kept in 16 bits.
    pub fn half_step(&mut self, mul: bool, a: &[V], v: &V) -> bool {
        let whole = |b: Option<f64>| b.is_some_and(|b| b <= 2048.0);
        // (too large a product is `in_half_range`'s)
        let shift = |e: E| matches!(e, E::C(b) if f64::from_bits(b).abs() >= 2f64.powi(-14) && b << 12 == 0);
        match v {
            V::S(S::F(E::A(_) | E::C(_) | E::Z)) | V::S(S::U(_) | S::F(E::U(_))) => true,
            // plus 0, times 1
            V::S(S::F(e)) if a.iter().any(|x| matches!(x, V::S(S::F(x)) if x == e)) => true,
            V::S(S::F(e)) => {
                let (small, scale) = (|b: Option<f64>| b.is_some_and(|b| b <= 8.0), |e: E| matches!(e, E::A(x) if tag(x) == SC));
                whole(self.size(*e))
                    || match a {
                        [V::S(S::F(x)), V::S(S::F(y))] if mul => {
                            let (p, q) = (self.size(*x), self.size(*y));
                            scale(*y) && small(p) || scale(*x) && small(q) || shift(*y) && whole(p) || shift(*x) && whole(q)
                        }
                        _ => false,
                    }
            }
            V::C(xs) => (0..xs.len()).all(|i| {
                let of: Vec<V> = a.iter().map(|x| if let V::C(ys) = x { ys.get(i).cloned().unwrap_or(V::None) } else { x.clone() }).collect();
                self.half_step(mul, &of, &xs[i])
            }),
            V::Mat(i) => whole(self.mats[*i as usize].size),
            _ => true,
        }
    }

    // ---- constants behind matrices

    /// What an element of a matrix was made of, through copies. Only to look at: the copy may turn out
    /// to be poison, so the value of the element stays `E::M` there.
    pub fn peek(&self, mut e: E) -> E {
        while let E::M(i, r, c) = e {
            let t = &self.mats[i as usize];
            e = match &t.m {
                Mat::Copy(a) => E::M(*a, r, c),
                Mat::Fill(x) => *x,
                Mat::El(v) => v[r as usize * t.cols as usize + c as usize],
                _ => break,
            };
        }
        e
    }
    /// The matrix behind copies, to look at like `peek`.
    pub fn behind(&self, mut i: u32) -> &MatT {
        while let Mat::Copy(a) = self.mats[i as usize].m {
            i = a;
        }
        &self.mats[i as usize]
    }
    /// Element (r, c) of a matrix as a value in memory: a constant element is that constant, if there is
    /// no copy at any depth on the way to it. A copy may turn out to be poison later, also one that an
    /// element of this matrix was read from, so the value has to keep the link to it.
    pub fn element(&self, i: u32, r: u32, c: u32) -> E {
        let e = E::M(i, r as u16, c as u16);
        let mut x = e;
        while let E::M(i, r, c) = x {
            let t = &self.mats[i as usize];
            x = match &t.m {
                Mat::Fill(x) => *x,
                Mat::El(v) => v[r as usize * t.cols as usize + c as usize],
                _ => return e,
            };
        }
        if let E::C(_) = x { x } else { e }
    }
    /// Whether a float may be a constant other than 0, that is, made without tensor data. False for
    /// `E::A` and `E::Q` (data), and for nodes with data in them. (A node that chooses by data or takes
    /// bits apart is not followed: `expand` never accepts one in an output.)
    pub fn konst(&self, e: E) -> bool {
        match self.peek(e) {
            E::C(b) => f64::from_bits(b) != 0.0,
            E::M(i, ..) => self.mats[i as usize].konst,
            E::N(n) => self.fixed.contains(&n),
            E::A(_) | E::Q(..) | E::U(_) => false,
            // `tv spec` alone makes this value (`Prog::calc`); a zero here keeps its bits (`Ar::bits`)
            E::Z => true,
            // nor this one (`tv spec --jobs`)
            E::P(_) | E::K(_) => true,
        }
    }

    // ---- matrices

    pub fn mat(&mut self, rows: u32, cols: u32, int: bool, m: Mat) -> R<u32> {
        let key = match &m {
            Mat::El(_) | Mat::Vars(_) | Mat::Copy(_) => None,
            Mat::Fill(e) => Some((0, [rows, cols, 0, 0, 0], Some(*e), int)),
            Mat::MulAdd { a, b, c, k } => Some((1, [rows, *a, *b, *c, *k], None, int)),
            Mat::Add(a, b) => Some((2, [rows, *a, *b, 0, 0], None, int)),
            Mat::Sub(a, b) => Some((3, [rows, *a, *b, 0, 0], None, int)),
            Mat::Mul(a, b) => Some((4, [rows, *a, *b, 0, 0], None, int)),
        };
        if let Some(k) = &key {
            if let Some(i) = self.mat_ix.get(k) {
                return Ok(*i);
            }
        }
        let mut bound = None;
        if int {
            let of = |i: u32| self.mats[i as usize].bound.ok_or(Bad::Unknown("integer matrix arithmetic on a float matrix".into()));
            let mag = |e: E| self.magnitude(e).ok_or(Bad::Unknown("an integer matrix element that is not an integer".into()));
            let b = match &m {
                Mat::Vars(v) => {
                    if v.iter().any(|x| x[0] != 0) {
                        return unk("an integer matrix of products");
                    }
                    let mut b = 0;
                    for x in v {
                        b = b.max(mag(E::A(x[1]))?);
                    }
                    b
                }
                Mat::El(v) => {
                    let mut b = 0;
                    for e in v {
                        b = b.max(mag(*e)?);
                    }
                    b
                }
                Mat::Fill(e) => mag(*e)?,
                Mat::MulAdd { a, b, c, k } => of(*c)?.saturating_add((*k as i64).saturating_mul(of(*a)?.saturating_mul(of(*b)?))),
                Mat::Add(a, b) | Mat::Sub(a, b) => of(*a)?.saturating_add(of(*b)?),
                Mat::Mul(a, b) => of(*a)?.saturating_mul(of(*b)?),
                Mat::Copy(a) => of(*a)?,
            };
            if b > i32::MAX as i64 && !matches!(m, Mat::El(_) | Mat::Vars(_) | Mat::Fill(_)) {
                return unk(format!("an int32 cooperative-matrix sum that may overflow (bound {b})"));
            }
            bound = Some(b);
        }
        let c = |e: &E| self.konst(*e);
        let of = |i: &u32| self.mats[*i as usize].konst;
        let konst = match &m {
            Mat::El(v) => v.iter().any(c),
            Mat::Fill(e) => c(e),
            Mat::Vars(_) => false,
            // (two float factors with constants are refused before)
            Mat::MulAdd { a, b, c, .. } => of(c) || of(a) && of(b),
            Mat::Add(a, b) | Mat::Sub(a, b) => of(a) || of(b),
            Mat::Mul(a, b) => of(a) && of(b),
            Mat::Copy(a) => of(a),
        };
        let size = match (&m, bound) {
            (_, Some(b)) => Some(b as f64),
            (Mat::El(v), _) => v.iter().try_fold(0f64, |b, e| Some(b.max(self.size(*e)?))),
            (Mat::Vars(v), _) => v.iter().try_fold(0f64, |b, x| Some(b.max(self.pair_size(*x)?))),
            (Mat::Fill(e), _) => self.size(*e),
            _ => {
                let of = |i: &u32| self.mats[*i as usize].size;
                let two = |a: &u32, b: &u32, f: fn(f64, f64) -> f64| Some(more(f(of(a)?, of(b)?), 1));
                match &m {
                    Mat::MulAdd { a, b, c, k } => two(a, b, |x, y| x * y).and_then(|p| Some(more(p * *k as f64 + of(c)?, *k as i32 + 1))),
                    Mat::Add(a, b) | Mat::Sub(a, b) => two(a, b, |x, y| x + y),
                    Mat::Mul(a, b) => two(a, b, |x, y| x * y),
                    Mat::Copy(a) => of(a),
                    _ => None,
                }
            }
        };
        let below = |e: &E| match e {
            E::C(b) => f64::from_bits(*b) < 0.0,
            E::A(a) if tag(*a) == WORD => !self.range(S::W(*a as u32)).is_some_and(|r| r.0 >= 0),
            E::A(a) => domain(*a).is_none_or(|d| d.0 < 0),
            E::M(i, ..) => self.mats[*i as usize].minus,
            E::U(_) => false,
            _ => true,
        };
        let neg = |i: &u32| self.mats[*i as usize].minus;
        let minus = match &m {
            Mat::El(v) => v.iter().any(below),
            Mat::Vars(v) => v.iter().any(|x| x[0] != 0 || below(&E::A(x[1]))),
            Mat::Fill(e) => below(e),
            Mat::MulAdd { a, b, c, .. } => neg(a) || neg(b) || neg(c),
            Mat::Add(a, b) | Mat::Mul(a, b) => neg(a) || neg(b),
            Mat::Sub(..) => true,
            Mat::Copy(a) => neg(a),
        };
        self.mats.push(MatT { rows, cols, m, poison: None, bound, minus, konst, size });
        let i = self.mats.len() as u32 - 1;
        if let Some(k) = key {
            self.mat_ix.insert(k, i);
        }
        Ok(i)
    }

    /// Row-major elements as a matrix.
    pub fn elements(&mut self, rows: u32, cols: u32, int: bool, el: Vec<E>) -> R<u32> {
        let v: Option<Vec<[Var; 2]>> = el
            .iter()
            .map(|e| match e {
                E::A(a) if tag(*a) != WORD => Some([0, *a]),
                E::Q(i, _) => Some(self.prods[*i as usize]),
                _ => None,
            })
            .collect();
        self.mat(rows, cols, int, v.map_or(Mat::El(el), Mat::Vars))
    }
}

// ---------------------------------------------------------------- polynomials

/// Sum of products of up to four variables (ascending, 0 in unused places in front).
#[derive(Default)]
pub struct Poly(pub Vec<(Mono, f64)>);

const MAX_POLY: usize = 1 << 22;

/// The rounding error of a product is computed with one rounding (`mul_add`). It has no bit below
/// 2^-106 times the product, so it cannot underflow for products from here on; smaller ones are not
/// certified. (f64 additions do not underflow.)
const TINY: f64 = 1e-270;

/// a + b or a * b, exactly.
pub fn exact(mul: bool, a: f64, b: f64) -> R<f64> {
    let r = if mul { a * b } else { a + b };
    let ok = if mul {
        a == 0.0 || b == 0.0 || r.abs() >= TINY && a.mul_add(b, -r) == 0.0
    } else {
        let bb = r - a;
        (a - (r - bb)) + (b - bb) == 0.0
    };
    if ok && r.is_finite() { Ok(r) } else { unk("a constant that is not exact in f64") }
}

fn undefined(why: String) -> Cmp {
    match why.strip_prefix(OPAQUE) {
        Some(what) => Cmp::Unknown(what.into()),
        None => Cmp::Undefined(why),
    }
}
fn times(a: &Mono, b: &[Var]) -> R<Mono> {
    let mut m = *a;
    for v in b {
        if *v == 0 {
            continue;
        }
        if m[0] != 0 {
            return unk("a product of more than four elements");
        }
        // insert in ascending order
        let mut i = 0;
        while i < 3 && m[i + 1] < *v {
            m[i] = m[i + 1];
            i += 1;
        }
        m[i] = *v;
    }
    Ok(m)
}

impl Poly {
    pub fn canon(&mut self) -> R<()> {
        let v = &mut self.0;
        if v.len() > 1 && v[0].0 > v[1].0 && v.windows(2).all(|w| w[0].0 >= w[1].0) {
            v.reverse();
        } else if !v.windows(2).all(|w| w[0].0 <= w[1].0) {
            v.sort_unstable_by_key(|x| x.0);
        }
        let mut n = 0;
        for i in 0..v.len() {
            if n > 0 && v[n - 1].0 == v[i].0 {
                v[n - 1].1 = exact(false, v[n - 1].1, v[i].1)?;
            } else {
                if n > 0 && v[n - 1].1 == 0.0 {
                    n -= 1;
                }
                v[n] = v[i];
                n += 1;
            }
        }
        if n > 0 && v[n - 1].1 == 0.0 {
            n -= 1;
        }
        v.truncate(n);
        Ok(())
    }
}

pub enum Cmp {
    Equal,
    Different(String),
    Undefined(String),
    Unknown(String),
}

/// Terms of the definition: a coefficient and its factors.
pub type Terms<'a> = &'a dyn Fn(&mut dyn FnMut(f64, &[El]));

#[derive(Default)]
pub struct Scratch {
    p: Poly,
    q: Poly,
}

impl Ar {
    fn undef<T>(&self, u: u32) -> R<T> {
        Err(Bad::Undef(self.why(u).to_string(), true))
    }

    /// The matrix behind copies.
    fn operand(&self, mut i: u32) -> R<&MatT> {
        loop {
            let t = &self.mats[i as usize];
            match (t.poison, &t.m) {
                (Some(u), _) => return self.undef(u),
                (None, Mat::Copy(a)) => i = *a,
                _ => return Ok(t),
            }
        }
    }

    /// out += k * mono * e
    fn expand(&self, e: E, m: &Mono, k: f64, out: &mut Poly) -> R<()> {
        if out.0.len() > MAX_POLY {
            return unk("expression too large");
        }
        match e {
            E::C(b) => {
                let v = f64::from_bits(b);
                if v != 0.0 {
                    out.0.push((*m, exact(true, v, k)?));
                }
                Ok(())
            }
            E::U(u) => self.undef(u),
            E::K(_) => unk("a float known up to rounding"),
            E::Z => unk("a computed zero without a known sign"),
            E::P(_) => unk("a value of another dispatch"),
            E::A(a) if tag(a) == WORD => {
                let w = &self.words[(a & 0xffff_ffff) as usize];
                if let Word::Op(..) = w {
                    return self.expand_word(S::W(a as u32), m, k, out);
                }
                match Self::lin(w) {
                    Some((c, t)) => {
                        if c != 0 {
                            out.0.push((*m, exact(true, k, c as f64)?));
                        }
                        for (v, x) in t {
                            out.0.push((times(m, &[v])?, exact(true, k, x as f64)?));
                        }
                    }
                    None => out.0.push((times(m, &[a])?, k)),
                }
                Ok(())
            }
            E::A(a) => {
                out.0.push((times(m, &[a])?, k));
                Ok(())
            }
            E::M(i, r, c) => self.expand_mat(i, r as u32, c as u32, m, k, out),
            E::Q(i, _) => {
                out.0.push((times(m, &self.prods[i as usize])?, k));
                Ok(())
            }
            E::N(n) => {
                let nd = self.f.nodes[n as usize];
                let fe = |i: usize| if let sym::S::F(e) = nd.a[i] { Ok(e) } else { unk("a non-float operand") };
                match nd.op {
                    Op::Add => {
                        self.expand(fe(0)?, m, k, out)?;
                        self.expand(fe(1)?, m, k, out)
                    }
                    Op::Sub => {
                        self.expand(fe(0)?, m, k, out)?;
                        self.expand(fe(1)?, m, -k, out)
                    }
                    Op::Neg => self.expand(fe(0)?, m, -k, out),
                    Op::Mul => self.product(fe(0)?, fe(1)?, m, k, out),
                    o => unk(format!("{o:?} in an output")),
                }
            }
        }
    }

    /// out += k * mono * s, for a sum, product or dot product that stays in int32
    fn expand_word(&self, mut s: S, m: &Mono, k: f64, out: &mut Poly) -> R<()> {
        // along the chain of sums without recursion
        loop {
            if out.0.len() > MAX_POLY {
                return unk("expression too large");
            }
            let e = match s {
                S::I(v) => return self.expand(cst(v as i32 as f64), m, k, out),
                S::V(v, f, c) => {
                    let w = Word::Bits { c, t: Box::new([(v, f)]) };
                    let Some((c, t)) = Self::lin(&w) else { return unk("an integer without a known form in an output") };
                    out.0.push((*m, exact(true, k, c as f64)?));
                    for (v, x) in t {
                        out.0.push((times(m, &[v])?, exact(true, k, x as f64)?));
                    }
                    return Ok(());
                }
                S::W(i) => i,
                _ => return unk("an integer without a known form in an output"),
            };
            match &self.words[e as usize] {
                Word::Op(WHOLE, S::F(x), ..) => return self.expand(*x, m, k, out),
                Word::Op(o, x, y, acc) if self.ranges.contains_key(&e) => match *o {
                    op::I_ADD | op::I_SUB => {
                        self.expand_word(*y, m, if *o == op::I_SUB { -k } else { k }, out)?;
                        s = *x;
                    }
                    op::I_MUL => {
                        let mut p = Poly::default();
                        self.expand_word(*x, &[0; 4], 1.0, &mut p)?;
                        p.canon()?;
                        for (a, c) in &p.0 {
                            self.expand_word(*y, &times(m, a)?, exact(true, k, *c)?, out)?;
                        }
                        return Ok(());
                    }
                    o => {
                        let signed = dot_signs(o);
                        for b in 0..4 {
                            let (x, y) = (self.byte(*x, b, signed[0]), self.byte(*y, b, signed[1]));
                            let ((p, v, c), (q, u, d)) = (x.expect("checked in `dot`"), y.expect("checked in `dot`"));
                            for (f, v) in [(p * q, [v, u]), (p * d, [0, v]), (c * q, [0, u]), (c * d, [0, 0])] {
                                if f != 0 {
                                    out.0.push((times(m, &v)?, exact(true, k, f as f64)?));
                                }
                            }
                        }
                        s = *acc;
                    }
                },
                // it may hide an undefined value, which a difference would cancel
                Word::Op(..) => return unk("an integer without a known form in an output"),
                _ => return self.expand(E::A(atom(WORD, e as u64)), m, k, out),
            }
        }
    }

    /// out += k * mono * x * y
    fn product(&self, x: E, y: E, m: &Mono, k: f64, out: &mut Poly) -> R<()> {
        let mut p = Poly::default();
        self.expand(x, &[0; 4], 1.0, &mut p)?;
        p.canon()?;
        for (a, c) in &p.0 {
            self.expand(y, &times(m, a)?, exact(true, k, *c)?, out)?;
        }
        if p.0.is_empty() {
            // 0 * y is 0 unless y is undefined
            self.expand(y, &[0; 4], 0.0, &mut Poly::default())?;
        }
        Ok(())
    }

    fn expand_mat(&self, mut i: u32, r: u32, c: u32, m: &Mono, k: f64, out: &mut Poly) -> R<()> {
        loop {
            let t = self.operand(i)?;
            match &t.m {
                Mat::Copy(_) => unreachable!(),
                Mat::Fill(e) => return self.expand(*e, m, k, out),
                Mat::El(v) => return self.expand(v[(r * t.cols + c) as usize], m, k, out),
                Mat::Vars(v) => {
                    out.0.push((times(m, &v[(r * t.cols + c) as usize])?, k));
                    return Ok(());
                }
                Mat::Add(a, b) => {
                    self.expand_mat(*b, r, c, m, k, out)?;
                    i = *a;
                }
                Mat::Sub(a, b) => {
                    self.expand_mat(*b, r, c, m, -k, out)?;
                    i = *a;
                }
                Mat::Mul(a, b) => return self.product(E::M(*a, r as u16, c as u16), E::M(*b, r as u16, c as u16), m, k, out),
                Mat::MulAdd { a, b, c: acc, k: kk } => {
                    let (ma, mb) = (self.operand(*a)?, self.operand(*b)?);
                    if let (Mat::Vars(va), Mat::Vars(vb)) = (&ma.m, &mb.m) {
                        // from the last k down, as the chain goes from the last chunk down: `canon`
                        for j in (0..*kk).rev() {
                            let (p, q) = ((r * ma.cols + j) as usize, (j * mb.cols + c) as usize);
                            out.0.push((times(&times(m, &va[p])?, &vb[q])?, k));
                        }
                    } else {
                        let el = |i: u32, r: u32, c: u32| E::M(i, r as u16, c as u16);
                        for j in 0..*kk {
                            self.product(el(*a, r, j), el(*b, j, c), m, k, out)?;
                        }
                    }
                    if out.0.len() > MAX_POLY {
                        return unk("expression too large");
                    }
                    i = *acc;
                }
            }
        }
    }

    /// Is `got` the sum of the terms `want`?
    pub fn compare(&self, got: E, want: Terms, sc: &mut Scratch) -> Cmp {
        let (p, q) = (&mut sc.p, &mut sc.q);
        p.0.clear();
        q.0.clear();
        let r = self.expand(got, &[0; 4], 1.0, p).and_then(|_| p.canon());
        if let Err(Bad::Undef(u, _)) = r {
            return undefined(u);
        }
        want(&mut |k, f| {
            let mut m = [0; 4];
            for e in f {
                m = times(&m, &[var_of(e)]).expect("at most four factors");
            }
            q.0.push((m, k));
        });
        if let Err(e) = q.canon() {
            return Cmp::Unknown(format!("the definition: {e:?}"));
        }
        if r.is_ok() && p.0 == q.0 {
            return Cmp::Equal;
        }
        let why = match &r {
            Ok(()) => Self::diff(p, q),
            Err(e) => format!("{e:?}"),
        };
        match self.witness(got, want) {
            Some((x, y, t)) => Cmp::Different(format!("{why}; e.g. with integer data (trial {t}) the shader gives {x}, the definition {y}")),
            None => Cmp::Unknown(format!("differs in form from the definition, no numeric witness found: {why}")),
        }
    }

    /// The same for an integer word.
    pub fn compare_word(&mut self, got: S, want: Terms, sc: &mut Scratch) -> Cmp {
        match self.to_float(got, false) {
            Ok(e) => self.compare(e, want, sc),
            Err(Bad::Undef(u, _)) => undefined(u),
            Err(Bad::Unknown(u) | Bad::Behaviour(u)) => Cmp::Unknown(u),
        }
    }

    fn diff(p: &Poly, q: &Poly) -> String {
        let name = |m: &Mono, k: f64| {
            let n: Vec<String> = m.iter().filter(|v| **v != 0).map(|v| var_name(*v)).collect();
            match (n.is_empty(), k) {
                (true, k) => format!("{k}"),
                (_, 1.0) => n.join("*"),
                (_, -1.0) => format!("-{}", n.join("*")),
                _ => format!("{k}*{}", n.join("*")),
            }
        };
        let (mut i, mut j) = (0, 0);
        let (mut missing, mut extra, mut times): (Vec<String>, Vec<String>, Vec<String>) = Default::default();
        let mut n = [0usize; 3];
        while i < p.0.len() || j < q.0.len() {
            let (a, b) = (p.0.get(i), q.0.get(j));
            match (a, b) {
                (Some(a), Some(b)) if a.0 == b.0 => {
                    if a.1 != b.1 {
                        n[2] += 1;
                        if n[2] <= 2 {
                            times.push(format!("{} {} times instead of {}", name(&a.0, 1.0), a.1, b.1));
                        }
                    }
                    i += 1;
                    j += 1;
                }
                (Some(a), b) if b.is_none_or(|b| a.0 < b.0) => {
                    n[1] += 1;
                    if n[1] <= 2 {
                        extra.push(name(&a.0, a.1));
                    }
                    i += 1;
                }
                (_, Some(b)) => {
                    n[0] += 1;
                    if n[0] <= 2 {
                        missing.push(name(&b.0, b.1));
                    }
                    j += 1;
                }
                _ => unreachable!(),
            }
        }
        let part = |w: &str, l: Vec<String>, n: usize| {
            (n > 0).then(|| format!("{w}{}{}", l.join(", "), if n > l.len() { format!(", ... ({n} terms)") } else { String::new() }))
        };
        [part("missing ", missing, n[0]), part("extra ", extra, n[1]), part("", times, n[2])].into_iter().flatten().collect::<Vec<_>>().join("; ")
    }

    // ---- numbers

    /// Whole-numbered data on which the shader's value and the definition differ.
    fn witness(&self, got: E, want: Terms) -> Option<(f64, f64, u64)> {
        for t in 0..64 {
            let mut ev = Eval { ar: self, trial: t, memo: HashMap::default(), words: HashMap::default() };
            let Some(x) = ev.float(got) else { continue };
            let mut s = Some(0.0);
            want(&mut |k, f| {
                let p = f.iter().fold(k, |a, e| a * value(var_of(e), t));
                s = s.map(|s| s + p).filter(|v| v.abs() < LIMIT && p.abs() < LIMIT);
            });
            if let Some(w) = s {
                if x != w {
                    return Some((x, w, t));
                }
            }
        }
        None
    }
}

/// Values stay multiples of 1/4 below this, so that f64 sums and products are exact.
const LIMIT: f64 = 1e14;

/// The number a variable has in a trial. Quantized activations follow from x, sx and zp.
pub fn value(v: Var, trial: u64) -> f64 {
    let h = |v: u64| {
        let mut h = (v ^ trial.wrapping_mul(0x9e37_79b9_7f4a_7c15)).wrapping_mul(0xff51_afd7_ed55_8ccd);
        h ^= h >> 33;
        h = h.wrapping_mul(0xc4ce_b9fe_1a85_ec53);
        h ^ h >> 29
    };
    let quant = |m: u32, k: u32, a: u32, b: u32| {
        let r = value(var(X, m, k), trial) / value(var(SX, a, 0), trial);
        (r.round_ties_even() + value(var(ZP, b, 0), trial)).clamp(-128.0, 127.0)
    };
    let (i, j) = ij(v);
    let r = h(v);
    match tag(v) {
        // a multiple of every scale, so no rounding; every fourth trial is large enough to clamp
        X => 4.0 * ((r % 7) as f64 - 3.0) * if trial % 4 == 3 { 150.0 } else { 1.0 },
        XQ => quant(i, j, i, i),
        XQO => {
            let [m, k, a, b] = four(v);
            quant(m, k, a, b)
        }
        SX => [1.0, 2.0, 4.0][(r % 3) as usize],
        ZP => (r % 256) as f64 - 128.0,
        Q => (r % 16) as f64 - 8.0,
        SC => [1.0, 2.0, 3.0, 5.0][(r % 4) as usize],
        _ => (r % 7) as f64 - 3.0,
    }
}

struct Eval<'a> {
    ar: &'a Ar,
    trial: u64,
    memo: HashMap<E, f64>,
    words: HashMap<u32, u32>,
}
impl Eval<'_> {
    fn float(&mut self, e: E) -> Option<f64> {
        let fin = |v: f64| (v.abs() < LIMIT && (v * 4.0).fract() == 0.0).then_some(v);
        match e {
            E::C(b) => return fin(f64::from_bits(b)),
            E::A(a) if tag(a) == WORD => return Some(self.word(S::W(a as u32))? as i32 as f64),
            E::A(a) => return Some(value(a, self.trial)),
            E::Q(i, _) => return Some(self.ar.prods[i as usize].iter().map(|v| value(*v, self.trial)).product()),
            E::U(_) => return None,
            _ => {}
        }
        if let Some(v) = self.memo.get(&e) {
            return Some(*v);
        }
        let v = match e {
            E::M(i, r, c) => {
                let t = &self.ar.mats[i as usize];
                let el = |i: u32| E::M(i, r, c);
                if t.poison.is_some() {
                    return None;
                }
                match &t.m {
                    Mat::Copy(a) => self.float(el(*a))?,
                    Mat::Fill(e) => self.float(*e)?,
                    Mat::El(v) => self.float(v[r as usize * t.cols as usize + c as usize])?,
                    Mat::Vars(v) => {
                        let v = &v[r as usize * t.cols as usize + c as usize];
                        v.iter().filter(|x| **x != 0).map(|x| value(*x, self.trial)).product()
                    }
                    Mat::Add(a, b) => self.float(el(*a))? + self.float(el(*b))?,
                    Mat::Sub(a, b) => self.float(el(*a))? - self.float(el(*b))?,
                    Mat::Mul(a, b) => self.float(el(*a))? * self.float(el(*b))?,
                    Mat::MulAdd { a, b, c: acc, k } => {
                        let mut s = self.float(el(*acc))?;
                        for j in 0..*k {
                            s = fin(s + self.float(E::M(*a, r, j as u16))? * self.float(E::M(*b, j as u16, c))?)?;
                        }
                        s
                    }
                }
            }
            E::N(n) => {
                let nd = self.ar.f.nodes[n as usize];
                let mut f = |i: usize| if let sym::S::F(e) = nd.a[i] { self.float(e) } else { None };
                match nd.op {
                    Op::Add => f(0)? + f(1)?,
                    Op::Sub => f(0)? - f(1)?,
                    Op::Mul => f(0)? * f(1)?,
                    Op::Neg => -f(0)?,
                    Op::Max => f(0)?.max(f(1)?),
                    Op::Min => f(0)?.min(f(1)?),
                    Op::RoundEven => {
                        let v = f(0)?;
                        // the direction of a tie is not fixed by the specification of round()
                        if (v.abs().fract() - 0.5).abs() < 1e-9 {
                            return None;
                        }
                        v.round()
                    }
                    Op::Div => {
                        let (a, b) = (f(0)?, f(1)?);
                        let r = a / b;
                        if b == 0.0 || r * b != a {
                            return None;
                        }
                        r
                    }
                    _ => return None,
                }
            }
            _ => unreachable!(),
        };
        let v = fin(v)?;
        self.memo.insert(e, v);
        Some(v)
    }

    fn word(&mut self, s: S) -> Option<u32> {
        let i = match s {
            S::I(v) => return Some(v),
            S::W(i) => i,
            S::V(v, f, c) => return Some(c | f.0.v[(value(v, self.trial) as i32 - domain(v).unwrap().0) as usize]),
            _ => return None,
        };
        if let Some(v) = self.words.get(&i) {
            return Some(*v);
        }
        let t = self.trial;
        let v = match &self.ar.words[i as usize] {
            Word::Bits { c, t: f } => f.iter().fold(*c, |a, (v, f)| {
                let i = value(*v, t) as i32 - domain(*v).unwrap().0;
                a | f.0.v[i as usize]
            }),
            Word::Lin { c, t: l } => l.iter().fold(*c, |a, (v, k)| a + k * value(*v, t) as i64) as u32,
            Word::Op(TO_INT, S::F(e), ..) => {
                let v = self.float(*e)?.trunc();
                (-2147483648.0..2147483648.0).contains(&v).then_some(v as i32 as u32)?
            }
            Word::Op(WHOLE, S::F(e), ..) => self.float(*e)? as i64 as u32,
            Word::Op(CLAMP, x, lo, hi) => {
                let (x, l, h) = (self.word(*x)? as i32, self.word(*lo)? as i32, self.word(*hi)? as i32);
                x.clamp(l, h) as u32
            }
            Word::Op(o @ op::S_DOT..=op::SU_DOT_ACC_SAT, a, b, acc) => {
                let (a, b, sign) = (self.word(*a)?.to_le_bytes(), self.word(*b)?.to_le_bytes(), dot_signs(*o));
                let val = |b: u8, s: bool| if s { b as i8 as i64 } else { b as i64 };
                let p: i64 = (0..4).map(|k| val(a[k], sign[0]) * val(b[k], sign[1])).sum();
                (self.word(*acc)? as i32 as i64 + p) as u32
            }
            Word::Op(o, a, b, _) => int_bin(*o, self.word(*a)?, self.word(*b)?).ok()?,
        };
        self.words.insert(i, v);
        Some(v)
    }
}

/// The constant 0.
pub fn zero() -> E {
    ZERO
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Which fp16 results are the definition's (item 14).
    #[test]
    fn steps_in_fp16() {
        let mut ar = Ar::default();
        let (zp, x, sc) = (E::A(var(ZP, 0, 0)), E::A(var(X, 0, 0)), E::A(var(SC, 0, 0)));
        let q = E::A(var(Q, 0, 0));
        let mul = |ar: &mut Ar, a: E, b: E| {
            let p = ar.mul(a, b).unwrap();
            let v = |e| V::S(S::F(e));
            ar.half_step(true, &[v(a), v(b)], &v(p))
        };
        assert!(mul(&mut ar, q, sc) && mul(&mut ar, sc, q)); // the weight
        assert!(mul(&mut ar, zp, q)); // a whole number up to 1024
        assert!(mul(&mut ar, zp, cst(64.0)) && !mul(&mut ar, zp, cst(63.0)));
        assert!(!mul(&mut ar, zp, sc) && !mul(&mut ar, x, q) && !mul(&mut ar, x, sc));
        // a sum, and a value that is only kept
        let s = ar.f2(Op::Add, x, sc).unwrap();
        assert!(!ar.half_step(false, &[], &V::S(S::F(s))));
        assert!(ar.half_step(false, &[], &V::S(S::F(x))) && ar.half_step(false, &[], &V::S(S::I(7))));
    }

    #[test]
    fn sizes_of_integers_as_floats() {
        let mut ar = Ar::default();
        let (zp, q, x) = (E::A(var(ZP, 0, 0)), E::A(var(Q, 0, 0)), E::A(var(X, 0, 0)));
        let ok = |ar: &mut Ar, e: E| ar.in_half_range(&V::S(S::F(e)));
        // zp * q is at most 1024; times 63 it fits, times 64 it does not
        let p = ar.mul(zp, q).unwrap();
        assert!(matches!(p, E::Q(..)));
        let (a, b) = (ar.mul(p, cst(63.0)).unwrap(), ar.mul(p, cst(64.0)).unwrap());
        assert!(ok(&mut ar, a) && !ok(&mut ar, b));
        // a fraction is not cut off, and a quotient grows
        let (c, d) = (ar.mul(b, cst(0.5)).unwrap(), ar.f2(Op::Div, zp, cst(0.001)).unwrap());
        assert!(ok(&mut ar, c) && !ok(&mut ar, d));
        // tensor data has no bound
        let (e, f) = (ar.mul(b, x).unwrap(), ar.f2(Op::Add, x, b).unwrap());
        assert!(ok(&mut ar, e) && ok(&mut ar, f));
        // a deep sum
        let mut s = zp;
        for i in 0..100_000 {
            s = ar.f2(Op::Add, s, if i < 400 { zp } else { cst(1e-9) }).unwrap();
        }
        assert!(!ok(&mut ar, s));
        // matrices
        let m = ar.mat(16, 16, false, Mat::Fill(zp)).unwrap();
        let k = ar.mat(16, 16, false, Mat::Fill(cst(512.0))).unwrap();
        let z = ar.mat(16, 16, false, Mat::Fill(ZERO)).unwrap();
        let (t, u) = (ar.mat(16, 16, false, Mat::Mul(m, k)).unwrap(), ar.mat(16, 16, false, Mat::MulAdd { a: m, b: m, c: z, k: 16 }).unwrap());
        assert!(ar.in_half_range(&V::Mat(m)) && !ar.in_half_range(&V::Mat(t)) && !ar.in_half_range(&V::Mat(u)));
        let r = ar.mat(16, 16, false, Mat::El(vec![x; 256])).unwrap();
        let v = ar.mat(16, 16, false, Mat::Add(t, r)).unwrap();
        assert!(ar.in_half_range(&V::Mat(v)));
    }

    /// An element of a matrix, as coopMatStore puts it into shared memory, keeps the bound of the matrix
    /// and stays a constant if it is one.
    #[test]
    fn elements_of_matrices() {
        use crate::linear::exec::representable;
        use crate::linear::floats::{behind, both, tie, unknown, usable};
        let mut ar = Ar::default();
        let s = |e: E| V::S(S::F(e));
        let (zp, x, sx) = (E::A(var(ZP, 0, 0)), E::A(var(X, 0, 0)), E::A(var(SX, 0, 0)));
        // the bound: of a scalar, of the halves of a word, of a matrix made of such elements
        let a = ar.mat(16, 16, false, Mat::Fill(zp)).unwrap();
        let k = ar.mat(16, 16, false, Mat::Fill(cst(4.0))).unwrap();
        let z4 = ar.mat(16, 16, false, Mat::Mul(a, k)).unwrap();
        let e = ar.element(z4, 1, 2);
        assert_eq!(e, E::M(z4, 1, 2));
        let (p, q) = (ar.mul(e, cst(127.0)).unwrap(), ar.mul(e, cst(128.0)).unwrap());
        assert!(ar.in_half_range(&s(p)) && !ar.in_half_range(&s(q)));
        assert!(ar.in_half_range(&V::S(S::H(x, p))) && !ar.in_half_range(&V::S(S::H(x, q))));
        let (m, n) = (ar.elements(16, 16, false, vec![p; 256]).unwrap(), ar.elements(16, 16, false, vec![q; 256]).unwrap());
        assert!(ar.in_half_range(&V::Mat(m)) && !ar.in_half_range(&V::Mat(n)));
        let d = ar.elements(16, 16, false, vec![x; 256]).unwrap();
        let d = ar.mat(16, 16, false, Mat::Mul(d, a)).unwrap();
        let e = ar.element(d, 0, 0);
        assert!(ar.in_half_range(&s(e)) && !ar.konst(e) && !unknown(&ar, &s(e)));
        // a constant: that of a uniform matrix and of a mixed one, but not in front of a copy
        let h = ar.mat(16, 16, false, Mat::Fill(cst(4096.0))).unwrap();
        assert_eq!(ar.element(h, 3, 4), cst(4096.0));
        let mut v = vec![x; 256];
        v[17] = cst(4097.0);
        let mix = ar.elements(16, 16, false, v).unwrap();
        assert!(ar.mats[mix as usize].konst && ar.element(mix, 1, 1) == cst(4097.0) && !ar.konst(ar.peek(E::M(mix, 0, 0))));
        assert!(representable(&ar, &V::Mat(mix), 32).is_ok() && representable(&ar, &V::Mat(mix), 16).is_err());
        let c = ar.mat(16, 16, false, Mat::Copy(h)).unwrap();
        let e = ar.element(c, 3, 4);
        assert_eq!(e, E::M(c, 3, 4));
        assert!(ar.konst(e) && behind(&ar, &s(e), &s(cst(1.0))) && !behind(&ar, &s(e), &s(x)) && !behind(&ar, &s(cst(1.0)), &s(cst(1.0))));
        assert!(both(&ar, &s(e), &s(cst(1.0))) && !both(&ar, &s(e), &s(sx)));
        // nor behind one: a matrix of elements of the copy, or filled with one, keeps the link to its poison
        let el = ar.elements(16, 16, false, (0..256).map(|n| E::M(c, n / 16, n % 16)).collect()).unwrap();
        let fill = ar.mat(16, 16, false, Mat::Fill(e)).unwrap();
        let far = ar.mat(16, 16, false, Mat::Fill(E::M(el, 5, 6))).unwrap();
        for m in [el, fill, far] {
            let e = ar.element(m, 3, 4);
            assert!(e == E::M(m, 3, 4) && ar.konst(e) && ar.peek(e) == cst(4096.0));
        }
        let el = ar.elements(16, 16, false, vec![cst(4096.0); 256]).unwrap();
        let fill = ar.mat(16, 16, false, Mat::Fill(E::M(el, 5, 6))).unwrap();
        assert!(ar.element(el, 3, 4) == cst(4096.0) && ar.element(fill, 3, 4) == cst(4096.0));
        let u = ar.undefined("poison");
        ar.mats[c as usize].poison = Some(u);
        for m in [c, fill, far] {
            let r = ar.expand(ar.element(m, 3, 4), &[0; 4], 1.0, &mut Poly::default());
            assert_eq!(matches!(r, Err(Bad::Undef(..))), m != fill);
        }
        // the checks see its number
        let odd = ar.mat(16, 16, false, Mat::Fill(cst(1e-6))).unwrap();
        let odd = ar.mat(16, 16, false, Mat::Copy(odd)).unwrap();
        assert!(usable(&ar, &s(E::M(odd, 0, 0)), 32).is_ok() && usable(&ar, &s(E::M(odd, 0, 0)), 16).is_err());
        let half = ar.mat(16, 16, false, Mat::Fill(cst(2.5))).unwrap();
        let half = ar.mat(16, 16, false, Mat::Copy(half)).unwrap();
        assert!(tie(&ar, &s(E::M(half, 0, 0))).is_err());
        // nodes: the negative of a constant is one, a product with data is not
        let (g, w) = (ar.f1(Op::Neg, e).unwrap(), ar.mul(e, x).unwrap());
        assert!(ar.konst(g) && !ar.konst(w) && unknown(&ar, &s(g)) && !unknown(&ar, &s(e)));
        // a sum that may be a constant, and a matrix built from its elements
        let zero = ar.mat(16, 16, false, Mat::Fill(ZERO)).unwrap();
        let sum = ar.mat(16, 16, false, Mat::Add(mix, zero)).unwrap();
        let e = ar.element(sum, 1, 1);
        assert!(ar.konst(e) && unknown(&ar, &s(e)));
        let again = ar.elements(16, 16, false, vec![e; 256]).unwrap();
        assert!(ar.mats[again as usize].konst && unknown(&ar, &V::Mat(again)));
        // an integer matrix, which a conversion makes a float one
        let i = ar.elements(16, 16, true, vec![cst(4096.0); 256]).unwrap();
        assert!(ar.mats[i as usize].konst);
        // the bits of a zero with an open sign are not taken apart
        assert!(ar.int(op::BITWISE_AND, S::H(ZERO, x), S::I(0xffff)).is_err());
    }

    /// Every integer operation on symbolic words gives, for the numbers of a trial, what the
    /// operation gives on the numbers: random programs over nibbles and bytes.
    #[test]
    fn words_agree_with_numbers() {
        let ops = [
            op::BITWISE_AND, op::BITWISE_OR, op::BITWISE_XOR, op::SHIFT_LEFT_LOGICAL, op::SHIFT_RIGHT_LOGICAL,
            op::SHIFT_RIGHT_ARITHMETIC, op::I_ADD, op::I_SUB, op::I_MUL,
        ];
        let mut seed = 7u64;
        let mut rnd = |n: u64| {
            seed = seed.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
            (seed >> 33) % n
        };
        let consts = [0, 1, 4, 8, 16, 24, 0xf, 0xff, 0x0f0f_0f0f, 0x0808_0808, 0x1e, 0xffff_ffff, 0x8000_0000, 7];
        let (mut known, mut all) = (0, 0);
        for _ in 0..3000 {
            let mut ar = Ar::default();
            let mut vs: Vec<S> = Vec::new();
            for i in 0..2u32 {
                let w = fields((0..8).map(|k| (var(Q, i, k), (0..16u32).map(|x| x << (4 * k)).collect())).collect()).unwrap();
                vs.push(ar.word(w));
            }
            let b = |i: u32| (var(XQ, 0, i), (0..256u32).map(|x| ((x as i32 - 128) as u8 as u32) << (8 * i)).collect::<Vec<u32>>());
            let w = fields((0..4).map(b).collect()).unwrap();
            vs.push(ar.word(w));
            for _ in 0..6 {
                let o = ops[rnd(9) as usize];
                let x = vs[rnd(vs.len() as u64) as usize];
                let shift = (3..6).contains(&ops.iter().position(|p| *p == o).unwrap());
                let z = if shift {
                    S::I(rnd(32) as u32)
                } else if rnd(3) > 0 {
                    S::I(consts[rnd(14) as usize])
                } else {
                    vs[rnd(vs.len() as u64) as usize]
                };
                let Ok(r) = ar.int(o, x, z) else { continue };
                all += 1;
                known += !matches!(r, S::W(i) if matches!(ar.words[i as usize], Word::Op(..))) as u32;
                for t in 0..4 {
                    let mut e = Eval { ar: &ar, trial: t, memo: HashMap::default(), words: HashMap::default() };
                    let (a, b, c) = (e.word(x).unwrap(), e.word(z).unwrap(), e.word(r).unwrap());
                    assert_eq!(int_bin(o, a, b).unwrap(), c, "op {o} {x:?} {z:?}");
                }
                vs.push(r);
            }
        }
        // the test means little if most results are opaque
        assert!(known * 2 > all, "{known} of {all}");
    }

    /// The dot products of packed bytes agree with numbers, and are the polynomial that they should be.
    #[test]
    fn integer_bits_as_floats() {
        let mut ar = Ar::default();
        // nibble k of a word, moved to bit 0, and another one at bit 16
        let w = fields((0..8).map(|k| (var(Q, 0, k), (0..16u32).map(|x| x << (4 * k)).collect())).collect()).unwrap();
        let w = ar.word(w);
        let mask = |ar: &mut Ar, x: S, m: u32| ar.int(op::BITWISE_AND, x, S::I(m)).unwrap();
        // (p << 8 | p) & 0x000F000F of p = w & 0x0F0F: the or has common bits, the mask takes them away
        let p = mask(&mut ar, w, 0x0f0f);
        let l = ar.int(op::SHIFT_LEFT_LOGICAL, p, S::I(8)).unwrap();
        let o = ar.int(op::BITWISE_OR, l, p).unwrap();
        assert!(matches!(o, S::W(i) if matches!(ar.words[i as usize], Word::Op(..))));
        let two = mask(&mut ar, o, 0x000f_000f);
        let b = ar.int(op::BITWISE_OR, two, S::I(0x6400_6400)).unwrap();
        for (half, k) in [(0, 0), (1, 2)] {
            let e = ar.half(b, half).unwrap();
            let e = ar.f2(Op::Sub, e, cst(1032.0)).unwrap();
            let want = |f: &mut dyn FnMut(f64, &[El])| f(1.0, &[El::Q(0, k)]);
            assert!(matches!(ar.compare(e, &want, &mut Scratch::default()), Cmp::Equal), "{half}");
            assert_eq!(ar.size(e), Some(8.0));
            assert!(ar.half_step(false, &[], &V::S(S::F(e))));
            let e = ar.f2(Op::Sub, e, cst(1.0)).unwrap();
            assert!(!matches!(ar.compare(e, &want, &mut Scratch::default()), Cmp::Equal));
        }
        // as f32: 2^23 + w
        let n = mask(&mut ar, w, 15);
        let b = ar.int(op::BITWISE_OR, n, S::I(0x4b00_0000)).unwrap();
        let e = ar.of_bits32(b).unwrap();
        let want = |f: &mut dyn FnMut(f64, &[El])| {
            f(8388616.0, &[]);
            f(1.0, &[El::Q(0, 0)]);
        };
        assert!(matches!(ar.compare(e, &want, &mut Scratch::default()), Cmp::Equal));
        // denormal; not finite; several integers; across a power of two; no line (the bits of an exponent); a sum
        let all = |ar: &mut Ar, x: S, c: u32| { let b = ar.int(op::BITWISE_OR, x, S::I(c)).unwrap(); ar.half(b, 0).is_err() };
        assert!(ar.half(n, 0).is_err() && all(&mut ar, n, 0x7c00) && all(&mut ar, p, 0x6000));
        let e = mask(&mut ar, w, 0xf00);
        assert!(all(&mut ar, e, 0x3000));
        let s = ar.int(op::I_ADD, w, S::I(3)).unwrap();
        assert!(ar.half(s, 0).is_err());
        // bits of floats and of integers in one word, and nothing of them
        let h = ar.pair(E::A(var(X, 0, 0)), E::A(var(X, 0, 1))).unwrap();
        let o = ar.int(op::BITWISE_OR, h, w).unwrap();
        assert_eq!(ar.int(op::BITWISE_AND, o, S::I(0)).unwrap(), S::I(0));
        assert!(ar.half(o, 0).is_err() && ar.int(op::BITWISE_AND, o, S::I(1)).map_or(true, |x| ar.to_float(x, false).is_err() || matches!(x, S::W(_))));
    }
    #[test]
    fn dot_products_agree_with_numbers() {
        for o in op::S_DOT..=op::SU_DOT_ACC_SAT {
            let mut ar = Ar::default();
            let x = fields((0..4u32).map(|i| (var(XQ, 0, i), (0..256u32).map(|x| ((x as i32 - 128) as u8 as u32) << (8 * i)).collect())).collect()).unwrap();
            let x = ar.word(x);
            let w = fields((0..4u32).map(|i| (var(Q, 0, i), (0..16u32).map(|x| x << (8 * i)).collect())).collect()).unwrap();
            let w = ar.word(w);
            let signed = o == op::S_DOT || o == op::S_DOT_ACC_SAT;
            // as an unsigned byte, xq is no sum of elements: xq + 128 is one
            let flip = ar.int(op::BITWISE_XOR, x, S::I(0x8080_8080)).unwrap();
            assert_eq!(ar.dot(o, x, w, S::I(5)).is_ok(), signed || dot_signs(o) == [true, false]);
            let first = if dot_signs(o)[0] { x } else { flip };
            let one = ar.dot(o, first, w, S::I(5)).unwrap();
            let two = ar.dot(o, first, w, one).unwrap();
            for t in 0..32 {
                let mut e = Eval { ar: &ar, trial: t, memo: HashMap::default(), words: HashMap::default() };
                let add = if dot_signs(o)[0] { 0.0 } else { 128.0 };
                let sum: f64 = (0..4).map(|k| (value(var(XQ, 0, k), t) + add) * (value(var(Q, 0, k), t) + 8.0)).sum();
                assert_eq!((e.word(one).unwrap() as i32 as f64, e.word(two).unwrap() as i32 as f64), (sum + 5.0, 2.0 * sum + 5.0));
            }
            // 2 * sum over k of (xq + add) * (q + 8), + 5
            let add = if dot_signs(o)[0] { 0.0 } else { 128.0 };
            let want = |f: &mut dyn FnMut(f64, &[El])| {
                f(5.0, &[]);
                for k in 0..4 {
                    f(2.0, &[El::Xq(0, k), El::Q(0, k)]);
                    f(16.0, &[El::Xq(0, k)]);
                    f(2.0 * add, &[El::Q(0, k)]);
                    f(16.0 * add, &[]);
                }
            };
            assert!(matches!(ar.compare_word(two, &want, &mut Scratch::default()), Cmp::Equal));
            assert!(matches!(ar.compare_word(one, &want, &mut Scratch::default()), Cmp::Different(_)));
            // the sum may leave int32
            assert!(ar.dot(o, first, w, S::I(i32::MAX as u32 - 1000)).is_err());
        }
    }

    /// Products of sums: the range decides whether the word has a form.
    #[test]
    fn products_of_integers() {
        let mut ar = Ar::default();
        let lin = |ar: &mut Ar, t: u64, k: i64| { let w = mk_lin(0, vec![(var(t, 0, 0), k)]).unwrap(); ar.word(w) };
        let (z, q) = (lin(&mut ar, ZP, 1), lin(&mut ar, Q, 8));
        let p = ar.int(op::I_MUL, z, q).unwrap();
        assert_eq!(ar.range(p), Some((-8128, 8192)));
        let s = ar.int(op::SHIFT_LEFT_LOGICAL, p, S::I(3)).unwrap();
        let d = ar.int(op::I_SUB, S::I(1), s).unwrap();
        let want = |f: &mut dyn FnMut(f64, &[El])| {
            f(1.0, &[]);
            f(-64.0, &[El::Zp(0), El::Q(0, 0)]);
        };
        assert!(matches!(ar.compare_word(d, &want, &mut Scratch::default()), Cmp::Equal));
        assert!(ar.int(op::SHIFT_LEFT_LOGICAL, p, S::I(18)).is_err() && ar.int(op::SHIFT_LEFT_LOGICAL, p, S::I(17)).is_ok());
        assert!(ar.int(op::I_MUL, p, S::I(1 << 18)).is_err());
        // no form, so no answer: and with a constant is not a sum
        let a = ar.int(op::BITWISE_AND, d, S::I(0xff)).unwrap();
        assert!(ar.range(a).is_none() && matches!(ar.compare_word(a, &want, &mut Scratch::default()), Cmp::Unknown(_) | Cmp::Different(_)));
    }

    #[test]
    fn sums_near_int32_are_unknown() {
        let v = |k: i64| mk_lin(0, vec![(var(Q, 0, 0), k)]);
        assert!(v(1 << 28).is_ok());
        assert!(v((1 << 28) + 1).is_err()); // -8 * (2^28 + 1) < -2^31
        let mut ar = Ar::default();
        let a = ar.elements(1, 1, true, vec![E::A(var(XQ, 0, 0))]).unwrap();
        let b = ar.elements(1, 1, true, vec![E::A(var(Q, 0, 0))]).unwrap();
        let c = ar.mat(1, 1, true, Mat::Fill(cst(2147483647.0 - 1023.0))).unwrap();
        assert!(ar.mat(1, 1, true, Mat::MulAdd { a, b, c, k: 1 }).is_err());
        let c = ar.mat(1, 1, true, Mat::Fill(cst(2147483647.0 - 1024.0))).unwrap();
        assert!(ar.mat(1, 1, true, Mat::MulAdd { a, b, c, k: 1 }).is_ok());
    }
}
