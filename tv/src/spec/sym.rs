//! Exact symbolic values for `tv spec`.
//!
//! A float is an expression (`E`) over atoms: input, weight, bias, residual and scale elements
//! and the float push constants. Rounding is not modelled: a conversion between fp16 and fp32 is
//! the identity, and so is the bit trick `round_to_f16` of the kernels, which is recognised only
//! when it is, node for node, the expression `round_template` builds. Any other computation on
//! the bits of a symbolic float stays an integer expression whose value is unknown; an output
//! that depends on one is never accepted.
//!
//! That is for tensor data. A known number, which can become an index, a comparison or a branch,
//! has to be a value of the type it is computed in, or the answer is unknown (`Prog::held`,
//! `Prog::narrow` in `exec.rs`). A constant converted to f16 may be data: it is rounded to nearest,
//! and unknown only where it becomes an integer or is compared (`Arena::firm`).
//!
//! Two expressions are compared as polynomials whose atoms may also be max, min, select and other
//! functions of polynomials (`Poly`). Equal polynomials are equal values. Different ones are
//! reported as different only with a numeric witness: an assignment of small integers to the
//! atoms on which the two evaluate, exactly, to different numbers.
//!
//! An undefined value is either poison or merely undefined (`Arena::poison`, `Arena::undefined`).
//! Every operation that consumes poison gives poison, so `poison & 0` is not 0, while
//! `undefined & 0` is. Two operands need not be consumed: the bound of a clamp (`Op::Guard`) and
//! the arm a select does not choose. Where that depends on data the expression is `open`: it is
//! never equal to the definition, and it is reported as wrong only with an assignment on which it
//! has another value or is undefined.

use std::collections::{HashMap, HashSet};
use std::rc::Rc;

use crate::conv2d::{self, EpiArgs, Ops};
use crate::kernel::{Epi, Shape};
use crate::value::{f16_bits, f16_value};

/// Why a value cannot be compared.
#[derive(Clone, Debug, PartialEq)]
pub enum Bad {
    /// The value is undefined in SPIR-V / Vulkan (uninitialized memory, OpUndef, ...); whether it
    /// is poison.
    Undef(String, bool),
    /// An instruction that was executed has undefined behaviour, whether or not its result is used.
    Behaviour(String),
    /// The tool cannot decide.
    Unknown(String),
}
pub type R<T> = Result<T, Bad>;

pub fn unk<T>(s: impl Into<String>) -> R<T> {
    Err(Bad::Unknown(s.into()))
}

// ---------------------------------------------------------------- atoms

pub const IN: u64 = 1;
pub const WT: u64 = 2;
pub const BIAS: u64 = 3;
pub const RES: u64 = 4;
pub const SCALE: u64 = 5;
pub const PAR: u64 = 6;
const FN: u64 = 7;
/// Stands for an undefined arm of a select in the polynomial of an open expression.
const UNDEFINED: u64 = 8;

/// The float push constants. The last three are the copies a kernel must not read: rounded to f16
/// for a kernel with fp32 accumulation, not rounded for one with fp16. Where the two copies have
/// the same value the host interface gives them the same atom.
const PARAMS: [&str; 6] = [
    "activation_a", "activation_b", "residual_alpha",
    "activation_a[other precision]", "activation_b[other precision]", "residual_alpha[other precision]",
];

pub fn atom(tag: u64, idx: u64) -> u64 {
    debug_assert!(idx < 1 << 60);
    tag << 60 | idx
}
fn tag(a: u64) -> u64 {
    a >> 60
}
fn idx(a: u64) -> u64 {
    a & ((1 << 60) - 1)
}

/// Atom numbers of the tensors of one shape. Channel coordinates include the padding lanes of
/// the last texel (c >= C_in, n >= C_out), which are atoms of their own.
#[derive(Clone, Copy)]
pub struct Atoms {
    pub s: Shape,
    /// whether the convolution has a bias
    pub bias: bool,
    /// the values of the float push constants, where the host's are known
    pub par: Option<Params>,
    /// where they are not: activation_a <= activation_b is part of the question, because the
    /// activation is a clamp
    pub ordered: bool,
    /// steps in fp16 where the definition has fp32 are taken as right, and `Arena::halved` says that there were any
    pub fp16_sums: bool,
    /// every variable starts at a multiple of 16 bytes, whatever its type: `tv linear` takes this as given too
    pub shared_at_16: bool,
    /// The input has a sampler that takes the nearest texel and gives zeros outside of the tensor, whose sizes are
    /// those of the image: ExecuTorch's condition for its `border` shaders (`samples_zero_outside_tensor`).
    pub border: bool,
}

/// Values of the atoms `PAR`, in the order of `PARAMS`. The atoms stay symbols where two
/// expressions are compared; the values are those of a counterexample.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Params {
    pub v: [f64; 6],
    /// the kernel's epilogue is fp16: the first three are the last three rounded to f16
    pub f16: bool,
}

impl Atoms {
    pub fn new(s: Shape) -> Self {
        Atoms { s, bias: true, par: None, ordered: false, fp16_sums: false, shared_at_16: false, border: false }
    }
    pub fn input(&self, x: u32, y: u32, c: u32) -> u64 {
        atom(IN, x as u64 + self.s.in_w as u64 * (y as u64 + self.s.in_h as u64 * c as u64))
    }
    fn taps(&self) -> u64 {
        self.s.kh as u64 * self.s.kw as u64
    }
    pub fn weight(&self, n: u32, c: u32, tap: u32) -> u64 {
        atom(WT, (n as u64 * self.s.cin as u64 + c as u64) * self.taps() + tap as u64)
    }
    pub fn bias(&self, n: u32) -> u64 {
        atom(BIAS, n as u64)
    }
    pub fn residual(&self, x: u32, y: u32, n: u32) -> u64 {
        atom(RES, x as u64 + self.s.wout as u64 * (y as u64 + self.s.hout as u64 * n as u64))
    }
    pub fn scale(&self, n: u32) -> u64 {
        atom(SCALE, n as u64)
    }
    pub fn name(&self, a: u64) -> String {
        let (i, s) = (idx(a), &self.s);
        let three = |w: u32, h: u32| (i % w as u64, i / w as u64 % h as u64, i / w as u64 / h as u64);
        match tag(a) {
            IN => {
                let (x, y, c) = three(s.in_w, s.in_h);
                format!("in({x},{y},{c}){}", if c >= s.cin as u64 { "[padding lane]" } else { "" })
            }
            WT => format!("w({},{},{})", i / self.taps() / s.cin as u64, i / self.taps() % s.cin as u64, i % self.taps()),
            BIAS => format!("bias({i})"),
            RES => {
                let (x, y, c) = three(s.wout, s.hout);
                format!("residual({x},{y},{c})")
            }
            SCALE => format!("scale({i})"),
            PAR => PARAMS.get(i as usize).unwrap_or(&"?").to_string(),
            FN => format!("fn#{i}"),
            UNDEFINED => "an undefined value".into(),
            _ => format!("atom{a:x}"),
        }
    }
}

// ---------------------------------------------------------------- expressions

/// A float value.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum E {
    /// A constant (f64 bits).
    C(u64),
    /// A zero that an operation computed. Its sign is not known: Vulkan assumes NSZ for every operation
    /// unless SignedZeroInfNanPreserve is declared (which the tool does not support). As a number it
    /// is 0; its bits are not known.
    Z,
    A(u64),
    /// Element (row, column) of a cooperative matrix (`Arena::mats`).
    M(u32, u16, u16),
    /// The definition's value before the epilogue: conv sum plus bias of output (pixel, channel).
    Q(u32, u32),
    /// A value another dispatch wrote to a buffer (`Expander::parts`).
    P(u32),
    /// A node of the arena.
    N(u32),
    /// Undefined (reason number).
    U(u32),
    /// A number computed from constants, known up to rounding (`Arena::near`). Good for the coordinates of a
    /// sampler and for nothing else.
    K(u32),
}
/// `E::K`: the value in exact arithmetic, what it would be without cancellation, and how many sums and how many
/// products lie on the way to it.
#[derive(Clone, Copy, Debug)]
struct Near {
    v: f64,
    size: f64,
    sums: u32,
    factors: u32,
}
const NOT_A_COORDINATE: &str = "float arithmetic on constants, whose rounding Vulkan leaves open, for more than the coordinate of a sampler";

pub const ZERO: E = E::C(0);

pub fn cst(v: f64) -> E {
    E::C(v.to_bits())
}

/// A scalar of the interpreter.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum S {
    I(u32),
    B(bool),
    F(E),
    /// A 32-bit word whose low and high halves are the bits of two f16 values.
    H(E, E),
    /// A 32-bit word that is the bits of an f32 value.
    FB(E),
    /// An integer / boolean that depends on data (arena node).
    X(u32),
    SB(u32),
    U(u32),
}

/// Operations of arena nodes. Float-valued unless stated otherwise.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash, PartialOrd, Ord)]
pub enum Op {
    Add, Sub, Mul, Div, Max, Min, Abs, Neg, Floor, RoundEven,
    /// select(cond, a, b), cond a boolean
    Sel,
    /// boolean: a > b, a >= b, a == b, is NaN, is Inf, and logic
    Gt, Ge, Eq, IsNan, IsInf, And, Or, Not,
    /// integer: the SPIR-V opcode applied to words
    Int(u16),
    /// boolean: an integer comparison (opcode)
    ICmp(u16),
    /// a float whose f32 bits are the word
    OfBits,
    /// f16 half (0 / 1) of a word that is not a pair of halves
    HalfOf(u8),
    /// a word used as one scalar, one of whose halves may be poison: then all of it is
    Word,
    /// the upper bound b of a clamp whose lower bound is a: b if a <= b, poison otherwise
    Guard,
}

#[derive(Clone, Copy, PartialEq, Eq, Hash, Debug)]
pub struct Node {
    pub op: Op,
    pub a: [S; 3],
}

pub enum Mat {
    /// Row-major elements.
    El(Vec<E>),
    Fill(E),
    /// a * b + c, with K = a's columns
    MulAdd { a: u32, b: u32, c: u32, k: u32 },
    Add(u32, u32),
    Sub(u32, u32),
    /// The result of one dynamic instance of OpPhi or OpSelect: a matrix, or poison.
    Copy(u32),
}
pub struct MatT {
    pub rows: u32,
    pub cols: u32,
    pub m: Mat,
    /// Why it is poison (`Arena::undef`), if it is. Set when a later invocation of the subgroup
    /// turns out to differ, so it is read only when values are compared.
    pub poison: Option<u32>,
    /// see `Arena::depth`
    depth: u32,
}

/// The deepest expression that is compared: `Expander` and its evaluation recurse, and `STACK` has room
/// for this many levels. (An overflow of the stack would end the process instead of giving UNKNOWN.)
pub const MAX_DEPTH: u32 = 50_000;
/// Stack of a thread that runs work groups (address space; only what is used is backed by memory).
pub const STACK: usize = 256 << 20;
/// What is known of an undefined value.
#[derive(Clone, Copy, PartialEq, Eq, Hash, Debug)]
pub enum Kind {
    /// any bits of its type
    Free,
    /// a float computed from undefined values, which is NaN for some of them. Nothing else is
    /// known: `undefined - undefined` can be NaN, but if it is a number it may have to be 0.
    Nan,
    Poison,
}

/// The value may be poison.
const POISON: u8 = 1;
/// The value may depend on an undefined value that is not poison.
const FREE: u8 = 2;
/// The value depends on the input, the weights or the bias.
const DATA: u8 = 4;

#[derive(Default)]
pub struct Arena {
    pub nodes: Vec<Node>,
    /// per node, the longest chain of nodes and matrices below it
    depths: Vec<u32>,
    ix: HashMap<Node, u32>,
    pub mats: Vec<MatT>,
    mat_ix: HashMap<(u8, [u32; 5], Option<E>), u32>,
    pub undef: Vec<String>,
    kinds: Vec<Kind>,
    undef_ix: HashMap<(String, Kind), u32>,
    /// `POISON`, `FREE`, `DATA` of nodes and matrices
    flags: Vec<u8>,
    mat_flags: Vec<u8>,
    /// the matrices up to this number are final (`settle`)
    settled: usize,
    /// Constants (bits) that a conversion to f16 rounded, and what was computed from them. The
    /// direction of rounding is up to the implementation; nearest is one choice (`firm`).
    rounded: HashSet<u64>,
    /// Results that are f16 values by the definition's own rounding (`round_template`) or by one f16
    /// operation on such results: `narrowing`, `narrow_op`. By expression, not by use.
    halves: HashSet<E>,
    /// `Atoms::par`, `Atoms::ordered`
    par: Option<Params>,
    ordered: bool,
    /// An operand was dropped that may be undefined for all this arena knows for sure. The values go on
    /// as computed, so that a fault is still found, but the answer is not ACCEPT.
    pub doubt: Option<String>,
    /// `Atoms::fp16_sums`
    fp16_sums: bool,
    /// `Atoms::border`: float arithmetic on constants is followed, for coordinates
    pub coordinates: bool,
    near: Vec<Near>,
    /// there was a step in fp16 that `fp16_sums` took as right; not reset by `clear`
    pub halved: bool,
    /// An image was read with a sampler, or its size was used, as `Atoms::border` allows. Not reset by `clear` either.
    pub sampled: bool,
    /// `tv linear` does not tell the kinds of undefined values apart: all of them go through every
    /// operation, as poison does, and the halves of a word are kept apart.
    pub one_kind: bool,
}

const DUMMY: S = S::I(0);

impl Arena {
    pub fn of(at: &Atoms) -> Self {
        Arena { par: at.par, ordered: at.ordered, fp16_sums: at.fp16_sums, coordinates: at.border, ..Default::default() }
    }

    /// The upper bound `hi` of a floating-point clamp, whose result is poison if lo > hi. Whether
    /// it is follows from the values of constants and of the host's push constants, or from what
    /// the question assumes of them; otherwise the bound is a node that says so.
    pub fn clamp_bound(&mut self, lo: E, hi: E) -> R<E> {
        if let Some(u) = self.poison_of(S::F(lo), S::F(hi)) {
            return Ok(E::U(u));
        }
        if (self.state(S::F(lo)) | self.state(S::F(hi))) & FREE != 0 {
            return unk("a clamp with an undefined bound");
        }
        match (self.known(lo), self.known(hi)) {
            (Some(a), Some(b)) if a <= b => Ok(hi),
            (Some(a), Some(b)) if a > b => Ok(E::U(self.poison(&format!("a clamp with minVal {a} > maxVal {b}")))),
            (Some(_), Some(_)) => unk("a clamp with a bound that is NaN"),
            _ if lo == hi || self.assumed(lo, hi) => Ok(hi),
            _ => Ok(E::N(self.node(Op::Guard, [S::F(lo), S::F(hi), DUMMY]))),
        }
    }

    /// The question assumes a <= b.
    fn assumed(&self, a: E, b: E) -> bool {
        self.ordered && self.par.is_none() && (a, b) == (E::A(atom(PAR, 0)), E::A(atom(PAR, 1)))
    }

    /// The value of an expression of constants and of the host's push constants. Only operations
    /// whose result is one of the operands, up to its sign: these do not round.
    fn known(&self, e: E) -> Option<f64> {
        let E::N(n) = e else {
            return match e {
                E::C(b) => Some(f64::from_bits(b)),
                E::Z => Some(0.0),
                E::A(a) if tag(a) == PAR => self.par.map(|p| p.v[idx(a) as usize]),
                _ => None,
            };
        };
        let nd = self.nodes[n as usize];
        let f = |i: usize| if let S::F(e) = nd.a[i] { self.known(e).filter(|v| !v.is_nan()) } else { None };
        match nd.op {
            Op::Max => Some(f(0)?.max(f(1)?)),
            Op::Min => Some(f(0)?.min(f(1)?)),
            Op::Abs => Some(f(0)?.abs()),
            Op::Neg => Some(-f(0)?),
            _ => None,
        }
    }

    pub fn clear(&mut self) {
        self.nodes.clear();
        self.near.clear();
        self.depths.clear();
        self.ix.clear();
        self.mats.clear();
        self.mat_ix.clear();
        self.undef.clear();
        self.kinds.clear();
        self.undef_ix.clear();
        self.flags.clear();
        self.mat_flags.clear();
        self.settled = 0;
        self.rounded.clear();
        self.halves.clear();
        self.doubt = None;
    }

    fn doubted(&mut self, why: &str) {
        self.doubt.get_or_insert_with(|| why.into());
    }

    /// A step in fp16 of tensor data where the definition has fp32.
    fn halve(&mut self, why: &str) {
        if self.fp16_sums {
            self.halved = true;
        } else {
            self.doubted(why);
        }
    }

    /// Whether a number was rounded on the way. By value: another constant that happens to be the
    /// same number counts as well.
    pub fn is_rounded(&self, e: E) -> bool {
        match e {
            E::C(b) => self.rounded.contains(&b),
            E::N(n) => {
                let nd = self.nodes[n as usize];
                matches!(nd.op, Op::Max | Op::Min | Op::Abs | Op::Neg) && nd.a.iter().any(|x| matches!(x, S::F(e) if self.is_rounded(*e)))
            }
            _ => false,
        }
    }
    pub fn any_rounded(&self) -> bool {
        !self.rounded.is_empty()
    }

    /// An operand of a conversion to integer or of a comparison, which can become an index or a
    /// branch: not a rounded number.
    pub fn firm(&self, e: E) -> R<E> {
        if self.is_rounded(e) {
            return unk("an index, comparison or branch on a constant that was rounded to f16: rounding is not modelled");
        }
        Ok(e)
    }

    /// The constant `v`, computed from `from`.
    fn made(&mut self, v: f64, from: &[E]) -> E {
        let e = cst(v);
        if let (E::C(b), true) = (e, from.iter().any(|x| self.is_rounded(*x))) {
            self.rounded.insert(b);
        }
        e
    }

    /// An undefined value that is not poison: each use has some value of the type.
    pub fn undefined(&mut self, why: &str) -> u32 {
        self.no_value(why, Kind::Free)
    }
    pub fn poison(&mut self, why: &str) -> u32 {
        self.no_value(why, Kind::Poison)
    }
    pub fn no_value(&mut self, why: &str, kind: Kind) -> u32 {
        let next = self.undef.len() as u32;
        let i = *self.undef_ix.entry((why.to_string(), kind)).or_insert(next);
        if i == next {
            self.undef.push(why.to_string());
            self.kinds.push(kind);
        }
        i
    }

    /// The constant OpUndef has no number.
    fn kind(&self, u: u32) -> Kind {
        if self.one_kind {
            return Kind::Poison;
        }
        self.kinds.get(u as usize).copied().unwrap_or(Kind::Free)
    }
    pub fn is_poison(&self, u: u32) -> bool {
        self.kind(u) == Kind::Poison
    }

    /// The result of an operation that gives poison for poison and can give NaN for NaN, on an
    /// undefined operand: any arithmetic, and `FMin`, `FMax`, `FClamp`, which may return either
    /// operand if one is NaN.
    fn passed(&mut self, u: u32) -> E {
        if self.is_poison(u) {
            return E::U(u);
        }
        let why = self.why(u).to_string();
        E::U(self.no_value(&why, Kind::Nan))
    }

    fn undefined_in(s: S) -> Option<u32> {
        if let S::U(u) | S::F(E::U(u)) = s { Some(u) } else { None }
    }

    /// An operand that is poison. Every operation gives poison for it.
    pub fn poison_of(&self, x: S, y: S) -> Option<u32> {
        [x, y].into_iter().filter_map(Self::undefined_in).find(|u| self.is_poison(*u))
    }

    /// Whether a value is or may be poison (`POISON`), so that an operation that consumes it must
    /// not be simplified to one that does not, and whether it may depend on an undefined value
    /// (`FREE`).
    fn state(&self, s: S) -> u8 {
        let e = |e: E| match e {
            E::U(u) => if self.is_poison(u) { POISON } else { FREE },
            E::N(n) => self.flags[n as usize],
            E::A(a) if matches!(tag(a), IN | WT | BIAS) => DATA,
            E::Q(..) | E::P(_) => DATA,
            // (`tv linear` keeps its matrices outside this arena, and what is undefined in them too)
            E::M(m, ..) if m as usize >= self.mats.len() => 0,
            E::M(m, r, c) => match (self.mat_flags[m as usize], &self.mats[m as usize]) {
                (0, _) => 0,
                // of this element only
                (_, MatT { cols, m: Mat::El(v), .. }) => match v[r as usize * *cols as usize + c as usize] {
                    x @ (E::U(_) | E::N(_)) => self.state(S::F(x)),
                    E::M(m, ..) => self.mat_flags[m as usize],
                    x => self.state(S::F(x)),
                },
                (f, _) => f,
            },
            _ => 0,
        };
        match s {
            S::F(x) | S::FB(x) => e(x),
            S::H(a, b) => e(a) | e(b),
            S::X(n) | S::SB(n) => self.flags[n as usize],
            S::U(u) => e(E::U(u)),
            S::I(_) | S::B(_) => 0,
        }
    }
    fn risky(&self, s: S) -> bool {
        self.state(s) & POISON != 0
    }
    pub fn loose(&self, s: S) -> bool {
        self.state(s) & FREE != 0
    }

    /// A scalar as an operand or as loaded from memory: a word with a poisoned half is poison, and
    /// one with a half that may be is kept as a whole, so that neither half loses the other.
    /// (In memory the two halves are separate.)
    pub fn scalar(&mut self, s: S) -> S {
        let word = match s {
            S::F(E::N(n)) if self.nodes[n as usize].op == Op::OfBits => self.nodes[n as usize].a[0],
            _ => s,
        };
        let S::H(a, b) = word else { return s };
        if self.one_kind {
            return s;
        }
        if let Some(u) = self.poison_of(S::F(a), S::F(b)) {
            return S::U(u);
        }
        if !self.risky(word) {
            return s;
        }
        let w = S::X(self.node(Op::Word, [word, DUMMY, DUMMY]));
        if let S::F(_) = s { S::F(E::N(self.node(Op::OfBits, [w, DUMMY, DUMMY]))) } else { w }
    }

    /// Why a value is undefined. (`u32::MAX`: a module-scope OpUndef inside a constant.)
    pub fn why(&self, u: u32) -> &str {
        self.undef.get(u as usize).map_or("OpUndef", |s| s)
    }

    /// How deep an expression is nested.
    pub fn depth(&self, e: E) -> u32 {
        match e {
            E::N(n) => self.depths[n as usize],
            // (`tv linear` keeps its matrices outside this arena)
            E::M(m, ..) => self.mats.get(m as usize).map_or(0, |t| t.depth),
            E::C(_) | E::Z | E::A(_) | E::Q(..) | E::P(_) | E::U(_) | E::K(_) => 0,
        }
    }
    fn depth_of(&self, s: S) -> u32 {
        match s {
            S::F(e) | S::FB(e) => self.depth(e),
            S::H(a, b) => self.depth(a).max(self.depth(b)),
            S::X(n) | S::SB(n) => self.depths[n as usize],
            S::I(_) | S::B(_) | S::U(_) => 0,
        }
    }

    pub fn node(&mut self, op: Op, a: [S; 3]) -> u32 {
        let n = Node { op, a };
        if let Some(i) = self.ix.get(&n) {
            return *i;
        }
        let d = a.iter().map(|x| self.depth_of(*x)).max().unwrap_or(0);
        self.depths.push(d + 1);
        self.nodes.push(n);
        // a shift by a number that depends on data is poison if that is 32 or more
        let shift = matches!(op, Op::Int(o) if is_shift(o)) && !matches!(a[1], S::I(_));
        let own = if op == Op::Guard || shift { POISON } else { 0 };
        let flags = a.iter().fold(own, |f, s| f | self.state(*s));
        self.flags.push(flags);
        let i = self.nodes.len() as u32 - 1;
        self.ix.insert(n, i);
        i
    }

    pub fn mat(&mut self, rows: u32, cols: u32, m: Mat) -> u32 {
        let key = match &m {
            Mat::El(_) | Mat::Copy(_) => None,
            Mat::Fill(e) => Some((0, [rows, cols, 0, 0, 0], Some(*e))),
            Mat::MulAdd { a, b, c, k } => Some((1, [rows, *a, *b, *c, *k], None)),
            Mat::Add(a, b) => Some((2, [rows, *a, *b, 0, 0], None)),
            Mat::Sub(a, b) => Some((3, [rows, *a, *b, 0, 0], None)),
        };
        if let Some(k) = &key {
            if let Some(i) = self.mat_ix.get(k) {
                return *i;
            }
        }
        let of = |m: u32| self.mats[m as usize].depth;
        let depth = 1 + match &m {
            Mat::El(v) => v.iter().map(|e| self.depth(*e)).max().unwrap_or(0),
            Mat::Fill(e) => self.depth(*e),
            Mat::MulAdd { a, b, c, .. } => of(*a).max(of(*b)).max(of(*c)),
            Mat::Add(a, b) | Mat::Sub(a, b) => of(*a).max(of(*b)),
            Mat::Copy(a) => of(*a),
        };
        // a copy may turn out to be poison later (`MatT::poison`, `settle`)
        let flags = self.flags_of(&m) | if let Mat::Copy(_) = m { POISON } else { 0 };
        self.mat_flags.push(flags);
        self.mats.push(MatT { rows, cols, m, poison: None, depth });
        let i = self.mats.len() as u32 - 1;
        if let Some(k) = key {
            self.mat_ix.insert(k, i);
        }
        i
    }

    fn flags_of(&self, m: &Mat) -> u8 {
        let of = |m: &u32| self.mat_flags[*m as usize];
        match m {
            Mat::El(v) => v.iter().fold(0, |f, e| f | self.state(S::F(*e))),
            Mat::Fill(e) => self.state(S::F(*e)),
            Mat::MulAdd { a, b, c, .. } => of(a) | of(b) | of(c),
            Mat::Add(a, b) | Mat::Sub(a, b) => of(a) | of(b),
            Mat::Copy(a) => of(a),
        }
    }

    /// Every invocation has reached every matrix instruction executed so far: which copies are poison and
    /// what the matrices of `unfilled` hold is final. (Nodes keep what was known when they were made.)
    pub fn settle(&mut self) {
        for m in self.settled..self.mats.len() {
            let t = &self.mats[m];
            self.mat_flags[m] = self.flags_of(&t.m) | if t.poison.is_some() { POISON } else { 0 };
        }
        self.settled = self.mats.len();
    }

    /// A matrix whose elements come later (`fill`). Until then they are `u`, and anything may be undefined.
    pub fn unfilled(&mut self, rows: u32, cols: u32, u: u32) -> u32 {
        let m = self.mat(rows, cols, Mat::El(vec![E::U(u); (rows * cols) as usize]));
        self.mat_flags[m as usize] = POISON | FREE | DATA;
        m
    }

    /// Elements of the matrix `m`, an operand of `res`, which were not known when the two were made. What
    /// was made from `res` since has the depth of before. Returns how deep the elements are nested.
    pub fn fill(&mut self, m: u32, res: u32, els: impl Iterator<Item = (u32, E)>) -> u32 {
        let (mut deep, mut flags) = (0, 0);
        for (i, e) in els {
            deep = deep.max(self.depth(e));
            flags |= self.state(S::F(e));
            let Mat::El(v) = &mut self.mats[m as usize].m else { unreachable!() };
            v[i as usize] = e;
        }
        for (k, x) in [m, res].into_iter().enumerate() {
            let t = &mut self.mats[x as usize];
            t.depth = t.depth.max(deep + 1 + k as u32);
            self.mat_flags[x as usize] |= flags;
        }
        deep
    }

    /// The conversion of a value to f16: the identity, but for a constant, for a push constant
    /// whose two copies are known, and for an expression of these whose value is known (`known`):
    /// rounding commutes with its operations.
    pub fn to_f16(&mut self, e: E) -> E {
        match (e, self.par) {
            (E::C(b), _) => {
                let v = f16_value(f16_bits(f64::from_bits(b)));
                if v != f64::from_bits(b) && !v.is_nan() {
                    self.rounded.insert(v.to_bits());
                }
                cst(v)
            }
            (E::A(a), Some(p)) if tag(a) == PAR => {
                // the rounded copies are the first three (`f16`) or the last three; a copy that is
                // the same number is the first one's atom
                let i = idx(a) as usize % 3;
                let rounded = if p.f16 || p.v[i + 3] == p.v[i] { i } else { i + 3 };
                E::A(atom(PAR, rounded as u64))
            }
            (E::N(n), Some(_)) if self.known(e).is_some() => {
                let nd = self.nodes[n as usize];
                let mut f = |i: usize| if let S::F(x) = nd.a[i] { self.to_f16(x) } else { ZERO };
                let (x, y) = (f(0), f(1));
                let r = if matches!(nd.op, Op::Max | Op::Min) { self.f2(nd.op, x, y) } else { self.f1(nd.op, x) };
                r.unwrap_or(e)
            }
            _ => e,
        }
    }

    // ---- fp16 where the definition has fp32

    /// Whether `e` is known to be an f16 value: one of `halves`, a constant or parameter, a tensor
    /// element if `leaf`, or one of these up to sign, a whole part or a choice.
    fn in_f16(&self, e: E, leaf: bool, fuel: u32) -> bool {
        if self.halves.contains(&e) || self.state(S::F(e)) & DATA == 0 {
            return true;
        }
        match e {
            E::A(_) => leaf,
            E::M(m, r, c) => match self.mats.get(m as usize) {
                Some(MatT { cols, m: Mat::El(v), .. }) if fuel > 0 => {
                    self.in_f16(v[r as usize * *cols as usize + c as usize], leaf, fuel - 1)
                }
                _ => false,
            },
            E::N(n) => match self.nodes[n as usize] {
                Node { op: Op::HalfOf(_), .. } => leaf,
                Node { op: Op::Max | Op::Min | Op::Abs | Op::Neg | Op::Floor | Op::RoundEven | Op::Sel | Op::Guard, a } if fuel > 0 => {
                    a.iter().all(|x| if let S::F(x) = x { self.in_f16(*x, leaf, fuel - 1) } else { true })
                }
                _ => false,
            },
            _ => false,
        }
    }

    /// The definition sums in fp32 and rounds once, with `round_to_f16`. Rounding is not modelled, so a
    /// shader that rounds elsewhere has the same expressions: its answer is not ACCEPT. Not for the
    /// host's fp16 kernels, which sum in fp16 by design.
    fn fp32(&self) -> bool {
        self.par.is_none_or(|p| !p.f16)
    }

    /// A conversion of `e` to f16: of a computed value only after `round_to_f16`.
    pub fn narrowing(&mut self, e: E) {
        if self.fp32() && !self.in_f16(e, true, 32) {
            self.halve("a value computed from tensor data becomes fp16 without round_to_f16: rounding is not modelled");
        }
    }

    /// An f16 sum, product or quotient `r` of `from`: only of what is rounded already.
    pub fn narrow_op(&mut self, from: &[E], r: &[E]) {
        if !self.fp32() || r.iter().all(|e| self.in_f16(*e, true, 32)) {
            return;
        }
        if from.iter().all(|e| self.in_f16(*e, false, 32)) {
            self.halves.extend(r);
        } else {
            self.halve("a sum or product of tensor data is computed in fp16, where the definition has fp32: rounding is not modelled");
        }
    }

    /// The same for a cooperative matrix, whose element type is f16.
    pub fn narrow_mat(&mut self, m: u32) {
        if self.fp32() && self.mat_flags[m as usize] & DATA != 0 {
            self.halve("a cooperative-matrix sum or product of tensor data is computed in fp16, where the definition has fp32: rounding is not modelled");
        }
    }

    // ---- float operations

    pub fn konst(e: E) -> Option<f64> {
        match e {
            E::C(b) => Some(f64::from_bits(b)),
            E::Z => Some(0.0),
            _ => None,
        }
    }

    /// Exact constant arithmetic, or unknown. The error of a product or quotient is computed with
    /// one rounding (`mul_add`); it is exact, and 0 only if there is no error, as long as it cannot
    /// underflow. It has no bit below 2^-106 times the product, so products from `TINY` on are safe;
    /// smaller ones are not certified. (Sums have no such limit: f64 additions do not underflow.)
    fn exact(op: Op, x: f64, y: f64) -> R<f64> {
        const TINY: f64 = 1e-270;
        let (r, ok) = match op {
            Op::Add | Op::Sub => {
                let y = if op == Op::Sub { -y } else { y };
                let r = x + y;
                let bb = r - x;
                (r, (x - (r - bb)) + (y - bb) == 0.0)
            }
            Op::Mul => {
                let r = x * y;
                (r, x == 0.0 || y == 0.0 || r.abs() >= TINY && x.mul_add(y, -r) == 0.0)
            }
            Op::Div => {
                let r = x / y;
                (r, y != 0.0 && (x == 0.0 || r.abs() >= TINY && x.abs() >= TINY && r.mul_add(y, -x) == 0.0))
            }
            _ => return unk("constant operation"),
        };
        if ok && r.is_finite() { Ok(r) } else { unk(format!("constant arithmetic {op:?}({x:e}, {y:e}) is not exact")) }
    }

    /// Arithmetic on constants as a device may do it: `op` of two of `C`, `Z` and `K`, else None.
    pub fn near(&mut self, op: Op, x: E, y: E) -> Option<E> {
        let of = |e: E| match e {
            E::K(i) => Some(self.near[i as usize]),
            _ => Self::konst(e).filter(|v| v.is_finite()).map(|v| Near { v, size: v.abs(), sums: 0, factors: 0 }),
        };
        let (a, b) = (of(x)?, of(y)?);
        let n = match op {
            Op::Add | Op::Sub => Near {
                v: if op == Op::Add { a.v + b.v } else { a.v - b.v },
                size: a.size + b.size,
                sums: a.sums + b.sums + 1,
                factors: a.factors.max(b.factors),
            },
            Op::Mul => Near { v: a.v * b.v, size: a.size * b.size, sums: a.sums + b.sums, factors: a.factors + b.factors + 1 },
            // (a divisor that is itself inexact may be close to 0)
            Op::Div if matches!(y, E::C(_)) && b.v != 0.0 => Near { v: a.v / b.v, size: a.size / b.size, sums: a.sums, factors: a.factors + 1 },
            _ => return None,
        };
        // far from overflow and from the denormal numbers
        if !(n.size == 0.0 || (1e-20..1e20).contains(&n.size)) || n.sums > 1 << 20 || n.factors > 64 {
            return None;
        }
        self.near.push(n);
        Some(E::K(self.near.len() as u32 - 1))
    }

    /// The texel that a coordinate between 0 and 1 falls into, on an axis of `n` texels; it may lie outside.
    pub fn texel(&self, e: E, n: u32) -> R<i32> {
        let k = match e {
            E::K(i) => self.near[i as usize],
            _ => match Self::konst(e) {
                Some(v) => Near { v, size: v.abs(), sums: 0, factors: 0 },
                None => return unk("a coordinate of a sampler that depends on data"),
            },
        };
        // OpFDiv may be off by 2.5 ULP, sums and products by one; taken as 2.5 for each step. Twice that, because
        // a device may rearrange them.
        let error = 2.0 * (k.sums + k.factors) as f64 * 2.5 * 2f64.powi(-23) * k.size * n as f64;
        let at = k.v * n as f64;
        // a quarter of a texel is left for the precision of the sampler
        // (written so that a NaN fails)
        if !(at.abs() <= 1e6 && (at - at.floor() - 0.5).abs() + error <= 0.25) {
            return unk(format!("a coordinate of a sampler at {at:.3} texels, off by up to {error:.3}: too close to the edge of a texel"));
        }
        Ok(at.floor() as i32)
    }

    pub fn f2(&mut self, op: Op, x: E, y: E) -> R<E> {
        if matches!(x, E::K(_)) || matches!(y, E::K(_)) {
            return unk(NOT_A_COORDINATE);
        }
        if let Some(u) = self.poison_of(S::F(x), S::F(y)) {
            return Ok(E::U(u));
        }
        if let (E::U(u), _) | (_, E::U(u)) = (x, y) {
            return Ok(self.passed(u));
        }
        let (kx, ky) = (Self::konst(x), Self::konst(y));
        if kx.or(ky).is_some_and(f64::is_nan) || ky.is_some_and(f64::is_nan) {
            return unk("arithmetic on a NaN constant");
        }
        if let (Some(a), Some(b)) = (kx, ky) {
            let v = match op {
                Op::Max => a.max(b),
                Op::Min => a.min(b),
                _ => Self::exact(op, a, b)?,
            };
            return Ok(self.made(v, &[x, y]));
        }
        match op {
            Op::Add if kx == Some(0.0) => return Ok(y),
            Op::Add | Op::Sub if ky == Some(0.0) => return Ok(x),
            Op::Mul if kx == Some(1.0) => return Ok(y),
            Op::Mul | Op::Div if ky == Some(1.0) => return Ok(x),
            _ => {}
        }
        // commutative: a fixed operand order, so that equal expressions are the same node
        let (x, y) = if matches!(op, Op::Add | Op::Mul | Op::Max | Op::Min) && ekey(x) > ekey(y) { (y, x) } else { (x, y) };
        Ok(E::N(self.node(op, [S::F(x), S::F(y), DUMMY])))
    }

    pub fn f1(&mut self, op: Op, x: E) -> R<E> {
        if matches!(x, E::K(_)) {
            return unk(NOT_A_COORDINATE);
        }
        if let E::U(u) = x {
            return Ok(self.passed(u));
        }
        if let Some(a) = Self::konst(x) {
            if a.is_nan() {
                return unk("arithmetic on a NaN constant");
            }
            let v = match op {
                Op::Abs => a.abs(),
                Op::Neg => -a,
                Op::Floor => a.floor(),
                Op::RoundEven => a.round_ties_even(),
                _ => return unk(format!("{op:?} of a constant")),
            };
            return Ok(self.made(v, &[x]));
        }
        Ok(E::N(self.node(op, [S::F(x), DUMMY, DUMMY])))
    }

    /// Ordered comparison `x op y`, op Gt, Ge or Eq.
    pub fn fcmp(&mut self, op: Op, x: E, y: E) -> S {
        if let Some(u) = self.poison_of(S::F(x), S::F(y)) {
            return S::U(u);
        }
        match (self.known(x), self.known(y)) {
            (Some(a), Some(b)) if !a.is_nan() && !b.is_nan() => {
                return S::B(match op {
                    Op::Gt => a > b,
                    Op::Ge => a >= b,
                    _ => a == b,
                });
            }
            // with a NaN: a node, which no comparison with the definition can expand
            _ => {}
        }
        match op {
            Op::Ge if self.assumed(y, x) => S::B(true),
            Op::Gt if self.assumed(x, y) => S::B(false),
            _ => S::SB(self.node(op, [S::F(x), S::F(y), DUMMY])),
        }
    }

    pub fn fclass(&mut self, op: Op, x: E) -> S {
        match x {
            E::U(u) if self.is_poison(u) => S::U(u),
            E::Z => S::B(false),
            E::C(a) => S::B(if op == Op::IsNan { f64::from_bits(a).is_nan() } else { f64::from_bits(a).is_infinite() }),
            _ => S::SB(self.node(op, [S::F(x), DUMMY, DUMMY])),
        }
    }

    ///
    /// An operand on data that does not matter for the result (`false && x`) may hide an undefined
    /// value, which would make the result undefined: not decided. So in `int` and `select`.
    pub fn logic(&mut self, op: Op, x: S, y: S) -> R<S> {
        // poison goes through `false && poison`; an undefined boolean is one of the two values,
        // and what is computed from it is an expression
        if let Some(u) = self.poison_of(x, y) {
            return Ok(S::U(u));
        }
        let absorbing = S::B(op == Op::Or);
        Ok(match (op, x, y) {
            (Op::Not, S::B(a), _) => S::B(!a),
            (Op::Not, S::U(_) | S::SB(_), _) => S::SB(self.node(op, [x, DUMMY, DUMMY])),
            (Op::And | Op::Or, S::B(_), z) | (Op::And | Op::Or, z, S::B(_)) => match (x == absorbing || y == absorbing, z) {
                (true, S::B(_)) => absorbing,
                (true, _) => {
                    self.doubted("a logical operation that ignores a condition on data");
                    if self.risky(z) { S::SB(self.node(op, [absorbing, z, DUMMY])) } else { absorbing }
                }
                (false, _) => z,
            },
            (Op::And | Op::Or, S::U(_) | S::SB(_), S::U(_) | S::SB(_)) => S::SB(self.node(op, [x, y, DUMMY])),
            _ => return unk(format!("logical {op:?} on {x:?} and {y:?}")),
        })
    }

    /// `c ? a : b` on scalars; recognises the rounding template.
    pub fn select(&mut self, c: S, a: S, b: S) -> R<S> {
        match c {
            S::B(true) => return Ok(a),
            S::B(false) => return Ok(b),
            S::U(u) if self.is_poison(u) => return Ok(c),
            S::SB(_) | S::U(_) => {
                if a == b && !self.risky(c) {
                    self.doubted("a select that ignores a condition on data");
                    return Ok(a);
                }
                let of = Self::undefined_in;
                if let (Some(u), Some(v)) = (of(a), of(b)) {
                    // whichever is chosen
                    let float = matches!((a, b), (S::F(_), _) | (_, S::F(_)));
                    match (self.is_poison(u), self.is_poison(v)) {
                        (true, true) => return Ok(S::U(u)),
                        (false, false) if float && !self.risky(c) => return Ok(S::F(self.passed(u))),
                        _ => {}
                    }
                }
                // an undefined arm counts only if it is chosen
                let float = |s: S| of(s).map(|u| S::F(E::U(u))).unwrap_or(s);
                let (a, b) = (float(a), float(b));
                let (S::F(x), S::F(_)) = (a, b) else { return unk("select between non-float values on data") };
                if matches!(c, S::SB(n) if self.nodes[n as usize].op == Op::IsNan && self.nodes[n as usize].a[0] == a) {
                    // isnan(v) ? v : r with r the rest of round_to_f16(v): v up to rounding
                    if let Ok(r) = self.round_template(x) {
                        if r == b {
                            self.halves.insert(x);
                            return Ok(S::F(self.to_f16(x)));
                        }
                    }
                }
                Ok(S::F(E::N(self.node(Op::Sel, [c, a, b]))))
            }
            _ => unk("select on a non-boolean"),
        }
    }

    // ---- words

    /// The bits of a float as a 32-bit word.
    pub fn bits32(&mut self, x: E) -> R<S> {
        Ok(match x {
            // the bits of a NaN are not known
            E::U(u) if self.kind(u) != Kind::Nan => S::U(u),
            E::C(b) => {
                let v = f64::from_bits(b);
                if (v as f32) as f64 != v {
                    return unk(format!("bits of the constant {v}, which is not an f32"));
                }
                S::I((v as f32).to_bits())
            }
            E::N(n) if self.nodes[n as usize].op == Op::OfBits => self.nodes[n as usize].a[0],
            _ => S::FB(x),
        })
    }

    /// The f32 whose bits are the word.
    pub fn of_bits32(&mut self, w: S) -> R<E> {
        Ok(match w {
            S::U(u) => E::U(u),
            S::I(b) => cst(f32::from_bits(b) as f64),
            S::FB(e) => e,
            S::X(_) | S::H(..) => E::N(self.node(Op::OfBits, [w, DUMMY, DUMMY])),
            _ => return unk(format!("bits of {w:?} as a float")),
        })
    }

    /// Word with the halves `lo`, `hi`.
    pub fn pair(&mut self, lo: E, hi: E) -> R<S> {
        if let (E::U(u), E::U(v)) = (lo, hi) {
            if self.is_poison(u) && self.is_poison(v) {
                return Ok(S::U(u));
            }
        }
        if let (E::C(a), E::C(b)) = (lo, hi) {
            let half = |x: u64| {
                let v = f64::from_bits(x);
                let h = f16_bits(v);
                if f16_value(h) == v { Ok(h as u32) } else { unk(format!("f16 bits of the constant {v}")) }
            };
            return Ok(S::I(half(a)? | half(b)? << 16));
        }
        Ok(S::H(lo, hi))
    }

    /// The f16 value of half `k` of a word.
    pub fn half(&mut self, w: S, k: u8) -> R<E> {
        Ok(match w {
            S::U(u) => E::U(u),
            S::H(a, b) => if k == 0 { a } else { b },
            S::I(b) => {
                let v = f16_value((b >> (16 * k as u32)) as u16);
                if !v.is_finite() {
                    return unk("an f16 constant that is not finite");
                }
                cst(v)
            }
            S::FB(_) | S::X(_) => E::N(self.node(Op::HalfOf(k), [w, DUMMY, DUMMY])),
            _ => return unk(format!("f16 half of {w:?}")),
        })
    }

    /// Whether an integer division (or remainder) that is executed has defined behaviour: the
    /// divisor is not 0, and a signed one does not overflow.
    pub fn division(&self, o: u16, x: S, y: S) -> R<()> {
        use crate::spirv::{op, op_name};
        let signed = matches!(o, op::S_DIV | op::S_REM | op::S_MOD);
        if !signed && !matches!(o, op::U_DIV | op::U_MOD) {
            return Ok(());
        }
        let bad = |t: String| Err(Bad::Behaviour(format!("{} {t}", op_name(o).unwrap_or("?"))));
        match (x, y) {
            (_, S::I(0)) => bad("by zero".into()),
            (_, S::U(u)) => bad(format!("by an undefined value ({})", self.why(u))),
            (S::I(v), S::I(u32::MAX)) if signed && v == 1 << 31 => bad("of the smallest integer by -1".into()),
            (S::I(_), S::I(_)) => Ok(()),
            (_, S::I(u32::MAX)) if signed => unk("a signed division of data by -1, which may overflow"),
            (_, S::I(_)) => Ok(()),
            _ => unk("an integer division by a number that depends on data and may be zero"),
        }
    }

    /// Integer operation with at least one symbolic operand.
    pub fn int(&mut self, o: u16, x: S, y: S) -> R<S> {
        use crate::spirv::op;
        let (x, y) = (self.scalar(x), self.scalar(y));
        self.division(o, x, y)?;
        if is_shift(o) {
            // poison for every base if the shift is, or may be, 32 or more
            match y {
                S::I(n) if n >= 32 => return Ok(S::U(self.poison(&format!("shift by {n} (undefined)")))),
                S::U(u) => {
                    let why = self.why(u).to_string();
                    return Ok(S::U(self.poison(&why)));
                }
                _ => {}
            }
        }
        if let Some(u) = self.poison_of(x, y) {
            return Ok(S::U(u));
        }
        // What is computed from an undefined word is not any word: `undefined | 1` is not 0. Such
        // an operation stays a node too, and what depends on it is not decided.
        // An operand that may be poison is not dropped: such an operation stays a node.
        let risky = self.risky(x) || self.risky(y);
        // Bits that are thrown away must not come from something undefined. `risky` knows of poison;
        // beyond that only elements of the tensors and constants are taken as surely defined, and the
        // answer is not ACCEPT if other bits are dropped (`doubt`).
        let sure = |ar: &mut Self, es: &[E]| {
            if !es.iter().all(|e| matches!(e, E::A(_) | E::C(_) | E::Z)) {
                ar.doubted("bits of a computed float are dropped");
            }
        };
        if o == op::BITWISE_AND && (x == S::I(0) || y == S::I(0)) {
            match if x == S::I(0) { y } else { x } {
                S::I(_) => {}
                S::H(a, b) => sure(self, &[a, b]),
                S::FB(e) => sure(self, &[e]),
                _ => self.doubted("bits of a computed or undefined word are dropped"),
            }
            if !risky {
                return Ok(S::I(0));
            }
        }
        // all bits 0: not so for a computed zero (`E::Z`)
        let zero = |e: E| e == ZERO;
        match (o, x, y) {
            (op::BITWISE_AND, w, S::I(m)) | (op::BITWISE_AND, S::I(m), w) => match (m, w) {
                (0xffff_ffff, _) => return Ok(w),
                (0xffff, S::H(a, b)) => {
                    sure(self, &[b]);
                    return self.pair(a, ZERO);
                }
                (0xffff_0000, S::H(a, b)) => {
                    sure(self, &[a]);
                    return self.pair(ZERO, b);
                }
                _ => {}
            },
            (op::BITWISE_OR | op::BITWISE_XOR | op::I_ADD, w, S::I(0)) | (op::BITWISE_OR | op::BITWISE_XOR | op::I_ADD, S::I(0), w) => {
                return Ok(w)
            }
            (op::BITWISE_OR, S::H(a, b), S::H(c, d)) => {
                let lo = if zero(a) { Some(c) } else if zero(c) { Some(a) } else { None };
                let hi = if zero(b) { Some(d) } else if zero(d) { Some(b) } else { None };
                if let (Some(l), Some(h)) = (lo, hi) {
                    return self.pair(l, h);
                }
            }
            (op::SHIFT_LEFT_LOGICAL, S::H(a, b), S::I(16)) => {
                sure(self, &[b]);
                return self.pair(ZERO, a);
            }
            (op::SHIFT_RIGHT_LOGICAL, S::H(a, b), S::I(16)) => {
                sure(self, &[a]);
                return self.pair(b, ZERO);
            }
            _ => {}
        }
        let com = matches!(o, op::I_ADD | op::I_MUL | op::BITWISE_AND | op::BITWISE_OR | op::BITWISE_XOR);
        let (x, y) = if com && skey(x) > skey(y) { (y, x) } else { (x, y) };
        Ok(S::X(self.node(Op::Int(o), [x, y, DUMMY])))
    }

    /// `round_to_f16(v)` of the kernels without its last step (`isnan(v) ? v : r`): the value r,
    /// built with the operations and constants of the GLSL
    /// (ref/a6ac00794b/build/conv2d_wmma_*.glsl, `round_to_f16(const vec4)`):
    ///   u = bits(v); r = float((u + 0xFFF + ((u >> 13) & 1)) & ~0x1FFF);
    ///   r = |v| < 2^-14 ? roundEven(v * 2^24) * 2^-24 : r;
    ///   r = |r| > 65504 ? float((u & 0x80000000) | 0x7F800000) : r
    /// `tests::round_template_rounds` evaluates it on constants against the nearest-even f16.
    pub fn round_template(&mut self, v: E) -> R<S> {
        use crate::spirv::op;
        let u = self.bits32(v)?;
        let int = |ar: &mut Arena, o: u16, x: S, y: S| -> R<S> {
            match (x, y) {
                (S::I(a), S::I(b)) => crate::interp::int_bin(o, a, b).map(S::I).map_err(Bad::Unknown),
                _ => ar.int(o, x, y),
            }
        };
        let t1 = int(self, op::I_ADD, u, S::I(0xfff))?;
        let t2 = int(self, op::SHIFT_RIGHT_LOGICAL, u, S::I(13))?;
        let t2 = int(self, op::BITWISE_AND, t2, S::I(1))?;
        let t3 = int(self, op::I_ADD, t1, t2)?;
        let t3 = int(self, op::BITWISE_AND, t3, S::I(!0x1fff))?;
        let s = int(self, op::BITWISE_AND, u, S::I(0x8000_0000))?;
        let s = int(self, op::BITWISE_OR, s, S::I(0x7f80_0000))?;
        let r = self.of_bits32(t3)?;
        let inf = self.of_bits32(s)?;
        let q = self.f2(Op::Mul, v, cst(16777216.0))?;
        let q = self.f1(Op::RoundEven, q)?;
        let q = self.f2(Op::Mul, q, cst(5.960_464_477_539_062_5e-8))?;
        let a = self.f1(Op::Abs, v)?;
        let c = self.fcmp(Op::Gt, cst(6.103_515_625e-5), a);
        let r = self.select(c, S::F(q), S::F(r))?;
        let S::F(re) = r else { return Ok(r) };
        let a = self.f1(Op::Abs, re)?;
        let c = self.fcmp(Op::Gt, a, cst(65504.0));
        self.select(c, S::F(inf), r)
    }
}

fn is_shift(o: u16) -> bool {
    use crate::spirv::op;
    matches!(o, op::SHIFT_LEFT_LOGICAL | op::SHIFT_RIGHT_LOGICAL | op::SHIFT_RIGHT_ARITHMETIC)
}

fn ekey(e: E) -> (u8, u64) {
    match e {
        E::C(x) => (0, x),
        E::A(x) => (1, x),
        E::M(m, r, c) => (2, (m as u64) << 32 | (r as u64) << 16 | c as u64),
        E::Q(m, n) => (3, (m as u64) << 32 | n as u64),
        E::N(x) => (4, x as u64),
        E::U(x) => (5, x as u64),
        E::Z => (6, 0),
        E::P(x) => (7, x as u64),
        E::K(x) => (8, x as u64),
    }
}
fn skey(s: S) -> (u8, u64, (u8, u64)) {
    let n = (0, 0);
    match s {
        S::I(x) => (0, x as u64, n),
        S::B(x) => (1, x as u64, n),
        S::F(e) => (2, 0, ekey(e)),
        S::H(a, b) => (3, ekey(a).1 ^ (ekey(a).0 as u64) << 56, ekey(b)),
        S::FB(e) => (4, 0, ekey(e)),
        S::X(x) => (5, x as u64, n),
        S::SB(x) => (6, x as u64, n),
        S::U(x) => (7, x as u64, n),
    }
}

/// The epilogue of the definition, on expressions.
pub struct EOps<'a> {
    pub ar: &'a mut Arena,
    pub err: Option<Bad>,
}
impl EOps<'_> {
    fn f2(&mut self, op: Op, a: E, b: E) -> E {
        self.ar.f2(op, a, b).unwrap_or_else(|e| {
            self.err = Some(e);
            ZERO
        })
    }
}
impl Ops<E> for EOps<'_> {
    fn zero(&mut self) -> E {
        ZERO
    }
    fn add(&mut self, a: E, b: E) -> E {
        self.f2(Op::Add, a, b)
    }
    fn sub(&mut self, a: E, b: E) -> E {
        self.f2(Op::Sub, a, b)
    }
    fn mul(&mut self, a: E, b: E) -> E {
        self.f2(Op::Mul, a, b)
    }
    fn max(&mut self, a: E, b: E) -> E {
        self.f2(Op::Max, a, b)
    }
    fn min(&mut self, a: E, b: E) -> E {
        self.f2(Op::Min, a, b)
    }
    fn select_gt(&mut self, a: E, b: E, t: E, f: E) -> E {
        let c = self.ar.fcmp(Op::Gt, a, b);
        match self.ar.select(c, S::F(t), S::F(f)) {
            Ok(S::F(e)) => e,
            Ok(_) => ZERO,
            Err(e) => {
                self.err = Some(e);
                ZERO
            }
        }
    }
}

// ---------------------------------------------------------------- polynomials

/// A monomial: its atoms in ascending order, 0 for unused places in front.
type Mono = [u64; 5];

/// constant + sum of pp (each a product of two atoms, coefficient 1) + sum of t.
/// Canonical (`canon`): pp sorted without repetition; t sorted, one entry per monomial, no zero
/// coefficient, and no product of two atoms with coefficient 1 (those are in pp).
#[derive(Clone, Default, PartialEq, Debug)]
pub struct Poly {
    c: f64,
    pp: Vec<(u64, u64)>,
    t: Vec<(Mono, f64)>,
}

#[derive(Clone, PartialEq, Eq, Hash, Debug)]
struct FnKey {
    op: Op,
    args: Vec<u32>,
}

fn addx(a: f64, b: f64) -> R<f64> {
    Arena::exact(Op::Add, a, b)
}

impl Poly {
    fn push(&mut self, m: Mono, k: f64) {
        if m[2] == 0 && m[3] != 0 && k == 1.0 { self.pp.push((m[3], m[4])) } else { self.t.push((m, k)) }
    }
    fn canon(&mut self) -> R<()> {
        self.pp.sort_unstable();
        if self.pp.windows(2).any(|w| w[0] == w[1]) || self.t.iter().any(|(m, _)| m[2] == 0 && m[3] != 0) {
            // general case: everything through t
            self.t.extend(self.pp.drain(..).map(|(a, b)| ([0, 0, 0, a, b], 1.0)));
        }
        if !self.t.is_empty() {
            self.t.sort_unstable_by_key(|x| x.0);
            let mut out: Vec<(Mono, f64)> = Vec::with_capacity(self.t.len());
            for (m, k) in self.t.drain(..) {
                match out.last_mut() {
                    Some(l) if l.0 == m => l.1 = addx(l.1, k)?,
                    _ => out.push((m, k)),
                }
            }
            for (m, k) in out {
                if k != 0.0 {
                    self.push(m, k);
                }
            }
        }
        Ok(())
    }
    fn len(&self) -> usize {
        self.pp.len() + self.t.len() + (self.c != 0.0) as usize
    }
    fn terms(&self) -> Vec<(Mono, f64)> {
        let mut v: Vec<(Mono, f64)> = Vec::with_capacity(self.len());
        if self.c != 0.0 {
            v.push(([0; 5], self.c));
        }
        v.extend(self.t.iter().copied());
        v.extend(self.pp.iter().map(|(a, b)| ([0, 0, 0, *a, *b], 1.0)));
        v
    }
    fn hash_key(&self) -> u64 {
        let mut h = self.c.to_bits() ^ 0x9e37;
        let mut mix = |x: u64| h = (h ^ x).wrapping_mul(0x9e37_79b9_7f4a_7c15).rotate_left(29);
        for (a, b) in &self.pp {
            mix(*a);
            mix(*b);
        }
        for (m, k) in &self.t {
            m.iter().for_each(|x| mix(*x));
            mix(k.to_bits());
        }
        h
    }
}

/// What an assignment shows: the values of the shader and of the definition, or why the shader's
/// is undefined.
enum Witness {
    Values(f64, f64),
    Undefined(String),
}

/// Outcome of comparing an output lane with the definition.
pub enum Cmp {
    Equal,
    Different(String),
    Undefined(String),
    Unknown(String),
}

/// Expands expressions to polynomials and compares them. Function atoms are numbered per
/// comparison (`reset`).
pub struct Expander<'a> {
    pub ar: &'a Arena,
    pub at: Atoms,
    /// values of earlier dispatches, `E::P(i)`
    parts: &'a [Poly],
    polys: Vec<Rc<Poly>>,
    poly_ix: HashMap<u64, Vec<u32>>,
    fns: Vec<FnKey>,
    fn_ix: HashMap<FnKey, u64>,
    memo: HashMap<u32, Rc<Poly>>,
    /// why the value of the expression expanded last is only its polynomial if some condition on
    /// the data holds
    open: Option<String>,
}

/// Why an expression has no value under an assignment.
enum Stop {
    /// not computable, or not surely exact
    Inexact,
    Undefined(u32),
    /// a clamp with these bounds
    Reversed(f64, f64),
}

const MAX_POLY: usize = 1 << 22;

impl<'a> Expander<'a> {
    pub fn new(ar: &'a Arena, at: Atoms) -> Self {
        Self::with_parts(ar, at, &[])
    }
    pub fn with_parts(ar: &'a Arena, at: Atoms, parts: &'a [Poly]) -> Self {
        Expander { ar, at, parts, polys: vec![], poly_ix: HashMap::new(), fns: vec![], fn_ix: HashMap::new(), memo: HashMap::new(), open: None }
    }
    fn reset(&mut self) {
        self.polys.clear();
        self.poly_ix.clear();
        self.fns.clear();
        self.fn_ix.clear();
        self.memo.clear();
        self.open = None;
    }

    fn undef<T>(&self, u: u32) -> R<T> {
        Err(Bad::Undef(self.ar.why(u).to_string(), self.ar.is_poison(u)))
    }

    /// Bias and products of the definition for output (pixel m, channel n).
    fn definition(&self, m: u32, n: u32, f: &mut dyn FnMut(u64, u64)) {
        let s = &self.at.s;
        if n < s.cout {
            conv2d::products(s, m % s.wout, m / s.wout, n, &mut |i, w| {
                f(self.at.input(i.0, i.1, i.2), self.at.weight(w.0, w.1, w.2))
            });
        }
    }

    /// The value as a polynomial that does not refer to the arena.
    pub fn portable(&mut self, e: E) -> R<Poly> {
        self.reset();
        let mut p = Poly::default();
        self.expand(e, 1.0, &mut p)?;
        p.canon()?;
        if let Some(why) = self.open.take() {
            return unk(why);
        }
        if p.t.iter().any(|(m, _)| m.iter().any(|a| tag(*a) == FN)) || p.pp.iter().any(|(a, b)| tag(*a) == FN || tag(*b) == FN) {
            return unk("a partial sum that is not a polynomial of the inputs");
        }
        Ok(p)
    }

    /// out += k * e
    pub fn expand(&mut self, e: E, k: f64, out: &mut Poly) -> R<()> {
        if out.len() > MAX_POLY {
            return unk("expression too large");
        }
        match e {
            E::C(b) => {
                let v = f64::from_bits(b);
                if !v.is_finite() {
                    return unk("an infinite or NaN constant");
                }
                out.c = addx(out.c, Arena::exact(Op::Mul, v, k)?)?;
                Ok(())
            }
            E::A(a) => {
                out.push([0, 0, 0, 0, a], k);
                Ok(())
            }
            E::Z => Ok(()),
            E::K(_) => unk(NOT_A_COORDINATE),
            E::U(u) => self.undef(u),
            E::Q(m, n) => {
                self.definition(m, n, &mut |a, b| out.push([0, 0, 0, a, b], k));
                if self.at.bias {
                    out.push([0, 0, 0, 0, self.at.bias(n)], k);
                }
                Ok(())
            }
            E::M(m, r, c) => self.expand_mat(m, r as u32, c as u32, k, out),
            E::P(i) => {
                let p = &self.parts[i as usize];
                out.c = addx(out.c, Arena::exact(Op::Mul, p.c, k)?)?;
                p.pp.iter().for_each(|(a, b)| out.push([0, 0, 0, *a, *b], k));
                for (m, c) in &p.t {
                    out.push(*m, Arena::exact(Op::Mul, *c, k)?);
                }
                Ok(())
            }
            E::N(n) => {
                let nd = self.ar.nodes[n as usize];
                let fe = |i: usize| if let S::F(e) = nd.a[i] { Ok(e) } else { unk("a non-float operand") };
                match nd.op {
                    Op::Add => {
                        self.expand(fe(0)?, k, out)?;
                        self.expand(fe(1)?, k, out)
                    }
                    Op::Sub => {
                        self.expand(fe(0)?, k, out)?;
                        self.expand(fe(1)?, -k, out)
                    }
                    Op::Neg => self.expand(fe(0)?, -k, out),
                    Op::Mul => {
                        let (x, y) = (fe(0)?, fe(1)?);
                        if let Some(c) = Arena::konst(x) {
                            return self.expand(y, Arena::exact(Op::Mul, k, c)?, out);
                        }
                        if let Some(c) = Arena::konst(y) {
                            return self.expand(x, Arena::exact(Op::Mul, k, c)?, out);
                        }
                        let (px, py) = (self.poly(x)?, self.poly(y)?);
                        self.product(&px, &py, k, out)
                    }
                    Op::Div if Arena::konst(fe(1)?).is_none_or(|c| c == 0.0) => {
                        // infinite or NaN then: not a value this comparison is about
                        self.open.get_or_insert_with(|| "a division by a value that may be zero".into());
                        let a = self.fn_atom(n)?;
                        out.push([0, 0, 0, 0, a], k);
                        Ok(())
                    }
                    Op::Div | Op::Max | Op::Min | Op::Abs | Op::Floor | Op::RoundEven | Op::Sel => {
                        let a = self.fn_atom(n)?;
                        out.push([0, 0, 0, 0, a], k);
                        Ok(())
                    }
                    Op::Guard => {
                        self.open.get_or_insert_with(|| "a clamp whose bounds are not known to be ordered".into());
                        // the lower bound is an operand too
                        self.poly(fe(0)?)?;
                        self.expand(fe(1)?, k, out)
                    }
                    Op::HalfOf(_) if matches!(nd.a[0], S::X(w) if self.ar.nodes[w as usize].op == Op::Word) => {
                        let S::X(w) = nd.a[0] else { unreachable!() };
                        let S::H(a, b) = self.ar.nodes[w as usize].a[0] else { unreachable!() };
                        for e in [a, b] {
                            // poison whatever the data are
                            if let Err(Bad::Undef(why, true)) = self.poly(e) {
                                return Err(Bad::Undef(why, true));
                            }
                        }
                        unk("a half of a packed word whose other half may be poison")
                    }
                    Op::OfBits | Op::HalfOf(_) => unk("computation on the bits of a float that is not the known f16 rounding"),
                    _ => unk(format!("{:?} used as a float", nd.op)),
                }
            }
        }
    }

    fn product(&self, px: &Poly, py: &Poly, k: f64, out: &mut Poly) -> R<()> {
        if px.len().saturating_mul(py.len()) > MAX_POLY {
            return unk("product of large expressions");
        }
        for (ma, ka) in px.terms() {
            for (mb, kb) in py.terms() {
                let mut v: Vec<u64> = ma.iter().chain(&mb).copied().filter(|a| *a != 0).collect();
                if v.len() > 5 {
                    return unk("a product of more than five elements");
                }
                v.sort_unstable();
                let c = Arena::exact(Op::Mul, Arena::exact(Op::Mul, ka, kb)?, k)?;
                if v.is_empty() {
                    out.c = addx(out.c, c)?;
                } else {
                    let mut m = [0; 5];
                    m[5 - v.len()..].copy_from_slice(&v);
                    out.push(m, c);
                }
            }
        }
        Ok(())
    }

    /// The polynomial of an arena node or other expression, canonical.
    fn poly(&mut self, e: E) -> R<Rc<Poly>> {
        if let E::N(n) = e {
            if let Some(p) = self.memo.get(&n) {
                return Ok(p.clone());
            }
        }
        let mut p = Poly::default();
        self.expand(e, 1.0, &mut p)?;
        p.canon()?;
        let p = Rc::new(p);
        if let E::N(n) = e {
            self.memo.insert(n, p.clone());
        }
        Ok(p)
    }

    fn poly_id(&mut self, e: E) -> R<u32> {
        let p = self.poly(e)?;
        self.intern(p)
    }

    fn intern(&mut self, p: Rc<Poly>) -> R<u32> {
        let v = self.poly_ix.entry(p.hash_key()).or_default();
        if let Some(i) = v.iter().find(|i| *self.polys[**i as usize] == *p) {
            return Ok(*i);
        }
        self.polys.push(p);
        v.push(self.polys.len() as u32 - 1);
        Ok(self.polys.len() as u32 - 1)
    }

    /// A function application as an atom: the operation and the canonical polynomials of its
    /// arguments determine its number. `Gt` etc. are applied only through `Sel`.
    fn fn_atom(&mut self, n: u32) -> R<u64> {
        let nd = self.ar.nodes[n as usize];
        if let (Op::Sel, [_, S::F(a), S::F(b)]) = (nd.op, nd.a) {
            // both arms undefined: so is the value, whatever the condition is
            if let (Err(Bad::Undef(why, p)), Err(Bad::Undef(_, q))) = (self.poly_id(a), self.poly_id(b)) {
                return Err(Bad::Undef(why, p && q));
            }
        }
        let mut args = Vec::new();
        for (i, s) in nd.a.into_iter().enumerate() {
            match s {
                S::F(e) if nd.op == Op::Sel && i > 0 => match self.poly_id(e) {
                    Err(Bad::Undef(why, _)) => {
                        self.open.get_or_insert_with(|| format!("a select on data, one of whose operands is undefined ({why})"));
                        let arm = Poly { t: vec![([0, 0, 0, 0, atom(UNDEFINED, 0)], 1.0)], ..Default::default() };
                        args.push(self.intern(Rc::new(arm))?)
                    }
                    p => args.push(p?),
                },
                S::F(e) => match self.poly_id(e) {
                    // NaN goes through the other functions, but decides no comparison
                    Err(Bad::Undef(why, false)) if matches!(nd.op, Op::Gt | Op::Ge | Op::Eq | Op::IsNan | Op::IsInf) => {
                        return unk(format!("a condition on an undefined value ({why})"));
                    }
                    p => args.push(p?),
                },
                S::SB(b) => {
                    let a = self.fn_atom(b)?;
                    args.push(1 << 31 | idx(a) as u32);
                }
                S::I(0) => {}
                S::U(u) if self.ar.is_poison(u) => return self.undef(u),
                S::U(u) => return unk(format!("a condition on an undefined value ({})", self.ar.why(u))),
                _ => return unk("a function of integer data"),
            }
        }
        if matches!(nd.op, Op::Int(_) | Op::ICmp(_) | Op::OfBits | Op::HalfOf(_) | Op::IsNan | Op::IsInf) {
            return unk("a condition on the bits or class of a float");
        }
        if matches!(nd.op, Op::Max | Op::Min | Op::And | Op::Or | Op::Eq) {
            args.sort_unstable();
        }
        let key = FnKey { op: nd.op, args };
        let next = self.fns.len() as u64;
        let i = *self.fn_ix.entry(key.clone()).or_insert(next);
        if i == next {
            self.fns.push(key);
        }
        Ok(atom(FN, i))
    }

    /// The matrix behind copies.
    fn operand(&self, mut m: u32) -> R<&'a MatT> {
        let ar = self.ar;
        loop {
            let mt = &ar.mats[m as usize];
            match (mt.poison, &mt.m) {
                (Some(u), _) => return self.undef(u),
                (None, Mat::Copy(a)) => m = *a,
                _ => return Ok(mt),
            }
        }
    }

    fn expand_mat(&mut self, mut m: u32, r: u32, c: u32, k: f64, out: &mut Poly) -> R<()> {
        loop {
            let ar = self.ar;
            let mt = &ar.mats[m as usize];
            if let Some(u) = mt.poison {
                return self.undef(u);
            }
            match &mt.m {
                Mat::Copy(a) => m = *a,
                Mat::Fill(e) => return self.expand(*e, k, out),
                Mat::El(v) => return self.expand(v[(r * mt.cols + c) as usize], k, out),
                Mat::Add(a, b) => {
                    self.expand_mat(*b, r, c, k, out)?;
                    m = *a;
                }
                Mat::Sub(a, b) => {
                    self.expand_mat(*b, r, c, -k, out)?;
                    m = *a;
                }
                Mat::MulAdd { a, b, c: acc, k: kk } => {
                    let (ma, mb) = (self.operand(*a)?, self.operand(*b)?);
                    for j in 0..*kk {
                        let get = |x: &MatT, i: u32| match &x.m {
                            Mat::El(v) => Ok(v[i as usize]),
                            Mat::Fill(e) => Ok(*e),
                            _ => unk("coopMatMulAdd on a computed operand"),
                        };
                        let (x, y) = (get(ma, r * ma.cols + j)?, get(mb, j * mb.cols + c)?);
                        match (x, y) {
                            (E::U(u), _) | (_, E::U(u)) => return self.undef(u),
                            (E::A(x), E::A(y)) if k == 1.0 => out.pp.push(if x <= y { (x, y) } else { (y, x) }),
                            // 0 * element; anything else is expanded, it may hide an undefined value
                            (E::C(0) | E::Z, E::A(_) | E::C(0) | E::Z) | (E::A(_), E::C(0) | E::Z) => {}
                            _ => {
                                let (px, py) = (self.poly(x)?, self.poly(y)?);
                                self.product(&px, &py, k, out)?;
                            }
                        }
                    }
                    if out.len() > MAX_POLY {
                        return unk("expression too large");
                    }
                    m = *acc;
                }
            }
        }
    }

    /// Is `got` the value `want`? `want` is built from the definition.
    pub fn compare(&mut self, got: E, want: E, scratch: &mut Scratch) -> Cmp {
        if self.ar.depth(got) > MAX_DEPTH {
            return Cmp::Unknown(format!("an expression nested deeper than {MAX_DEPTH}"));
        }
        self.reset();
        let mut p = Poly::default();
        match self.expand(got, 1.0, &mut p) {
            Err(Bad::Undef(u, _)) => return Cmp::Undefined(u),
            Err(Bad::Unknown(u) | Bad::Behaviour(u)) => return Cmp::Unknown(u),
            Ok(()) => {}
        }
        let open = self.open.take();
        // no epilogue: compare the products with those of the definition without sorting
        if let (E::Q(m, n), None) = (want, &open) {
            let bias = [([0, 0, 0, 0, self.at.bias(n)], 1.0)];
            if p.c == 0.0 && p.t == bias[..self.at.bias as usize] && self.same_products(m, n, &p.pp, scratch) {
                return Cmp::Equal;
            }
        }
        let mut q = Poly::default();
        let r = p.canon().and_then(|_| self.expand(want, 1.0, &mut q)).and_then(|_| q.canon());
        if let Err(e) = r {
            return Cmp::Unknown(format!("{e:?}"));
        }
        if p == q && open.is_none() {
            return Cmp::Equal;
        }
        match self.witness(got, want, &p, &q) {
            Some(Witness::Undefined(why)) => Cmp::Undefined(format!("{why}, e.g. with small integer data")),
            Some(Witness::Values(x, y)) => {
                let par = if self.at.par.is_some() { " and the host's push constants" } else { "" };
                Cmp::Different(format!("{}; e.g. with small integer data{par} the shader gives {x}, the definition {y}", self.diff(&p, &q)))
            }
            None if open.is_some() => Cmp::Unknown(open.unwrap()),
            None => Cmp::Unknown(format!("the expression differs in form from the definition, no numeric witness found: {}", self.diff(&p, &q))),
        }
    }

    /// `pp` is exactly the set of products of the definition for (m, n): every product of the
    /// definition has its weight element's slot in a table holding its input element; every
    /// product of `pp` must find its input element there, no slot twice, and the counts agree.
    /// (The weight element determines the tap and the input channel, so the products of one
    /// output element have different weight elements.)
    fn same_products(&self, m: u32, n: u32, pp: &[(u64, u64)], sc: &mut Scratch) -> bool {
        let per = self.at.s.cin as u64 * self.at.taps();
        let base = atom(WT, n as u64 * per);
        sc.table.clear();
        sc.table.resize(per as usize, 0);
        let (mut count, mut ok) = (0usize, true);
        self.definition(m, n, &mut |a, b| {
            let i = b.wrapping_sub(base);
            if i >= per || sc.table[i as usize] != 0 {
                ok = false;
                return;
            }
            sc.table[i as usize] = a;
            count += 1;
        });
        if !ok || pp.len() != count {
            return false;
        }
        for (a, b) in pp {
            let i = b.wrapping_sub(base);
            // input atoms are not 0, so a slot that was used (0) or never filled does not match
            if i >= per || sc.table[i as usize] != *a {
                return false;
            }
            sc.table[i as usize] = 0;
        }
        true
    }

    // ---- counterexamples

    fn mono_name(&self, m: &Mono, k: f64) -> String {
        let names: Vec<String> = m
            .iter()
            .filter(|a| **a != 0)
            .map(|a| if tag(*a) == FN { format!("{:?}(..)", self.fns[idx(*a) as usize].op) } else { self.at.name(*a) })
            .collect();
        let s = if names.is_empty() { format!("{k}") } else { names.join("*") };
        if k == 1.0 || names.is_empty() { s } else { format!("{k}*{s}") }
    }

    /// The terms one polynomial has and the other does not. If the only difference is one
    /// application of the same function, the difference of its arguments.
    fn diff(&self, p: &Poly, q: &Poly) -> String {
        let mut d: HashMap<Mono, (f64, f64)> = HashMap::new();
        for (m, k) in p.terms() {
            d.entry(m).or_default().0 = k;
        }
        for (m, k) in q.terms() {
            d.entry(m).or_default().1 = k;
        }
        let mut v: Vec<(Mono, (f64, f64))> = d.into_iter().filter(|(_, (a, b))| a != b).collect();
        v.sort_unstable_by_key(|x| x.0);
        let single = |i: usize| (v[i].0[3] == 0 && tag(v[i].0[4]) == FN).then(|| idx(v[i].0[4]) as usize);
        if v.len() == 2 {
            if let (Some(a), Some(b)) = (single(0), single(1)) {
                let (a, b) = if v[0].1.0 != 0.0 { (a, b) } else { (b, a) };
                return format!("inside the epilogue: {}", self.fn_diff(&self.fns[a], &self.fns[b]));
            }
        }
        let list = |l: Vec<String>| {
            let n = l.len();
            let mut s = l.into_iter().take(3).collect::<Vec<_>>().join(", ");
            if n > 3 {
                s += &format!(", ... ({n} in total)");
            }
            s
        };
        let missing = list(v.iter().filter(|(_, (a, b))| *a == 0.0 && *b != 0.0).map(|(m, (_, b))| self.mono_name(m, *b)).collect());
        let extra = list(v.iter().filter(|(_, (a, b))| *b == 0.0 && *a != 0.0).map(|(m, (a, _))| self.mono_name(m, *a)).collect());
        let mult = list(
            v.iter()
                .filter(|(_, (a, b))| *a != 0.0 && *b != 0.0)
                .map(|(m, (a, b))| format!("{} {a} times instead of {b}", self.mono_name(m, 1.0)))
                .collect(),
        );
        let mut out = Vec::new();
        for (w, l) in [("missing ", missing), ("extra ", extra), ("", mult)] {
            if !l.is_empty() {
                out.push(format!("{w}{l}"));
            }
        }
        out.join("; ")
    }

    fn fn_diff(&self, a: &FnKey, b: &FnKey) -> String {
        if a.op != b.op || a.args.len() != b.args.len() {
            return format!("{:?} instead of {:?}", a.op, b.op);
        }
        let only = |x: &FnKey, y: &FnKey| x.args.iter().copied().filter(|i| !y.args.contains(i)).collect::<Vec<u32>>();
        let (x, y) = (only(a, b), only(b, a));
        match (x.first(), y.first()) {
            (Some(x), Some(y)) if x >> 31 == 1 && y >> 31 == 1 => {
                self.fn_diff(&self.fns[(x & 0x7fff_ffff) as usize], &self.fns[(y & 0x7fff_ffff) as usize])
            }
            (Some(x), Some(y)) if x >> 31 == 0 && y >> 31 == 0 => self.diff(&self.polys[*x as usize], &self.polys[*y as usize]),
            _ => format!("the arguments of {:?}", a.op),
        }
    }

    /// Coefficients of the monomials of `p` and, for its function atoms, of their arguments.
    fn flat(&self, p: &Poly, out: &mut HashMap<Mono, f64>, seen: &mut HashSet<u64>) {
        for (m, k) in p.terms() {
            let mut rest = m;
            for a in rest.iter_mut().filter(|a| tag(**a) == FN) {
                if seen.insert(*a) {
                    let mut args = self.fns[idx(*a) as usize].args.clone();
                    while let Some(i) = args.pop() {
                        if i >> 31 == 1 {
                            args.extend(&self.fns[(i & 0x7fff_ffff) as usize].args);
                        } else {
                            self.flat(&self.polys[i as usize], out, seen);
                        }
                    }
                }
                *a = 0;
            }
            *out.entry(rest).or_default() += k;
        }
    }

    /// The atoms of the monomials in which the two values differ, epilogue included.
    fn focus(&self, p: &Poly, q: &Poly) -> HashSet<u64> {
        let (mut a, mut b) = (HashMap::new(), HashMap::new());
        self.flat(p, &mut a, &mut HashSet::new());
        self.flat(q, &mut b, &mut HashSet::new());
        let only = |x: &HashMap<Mono, f64>, y: &HashMap<Mono, f64>| {
            x.iter().filter(|(m, k)| y.get(*m) != Some(*k)).flat_map(|(m, _)| *m).collect::<Vec<u64>>()
        };
        only(&a, &b).into_iter().chain(only(&b, &a)).filter(|a| *a != 0).collect()
    }

    /// An assignment of small integers to the atoms on which the two values differ, or on which
    /// `got` has none. The assignments are those the question is about: activation_a is below
    /// activation_b, or both have the host's values. The push
    /// constants have the host's values where these are known (`Atoms::par`). A narrow clamp hides
    /// most differences, so then many trials set inputs and biases to 0 outside of the terms in
    /// which the two polynomials `p` and `q` differ.
    fn witness(&self, got: E, want: E, p: &Poly, q: &Poly) -> Option<Witness> {
        let mut focus = None;
        let (first, narrow) = if self.at.par.is_some() { (4, 64) } else { (96, 0) };
        for trial in 0..96u64 + narrow {
            let narrow = (first..first + narrow).contains(&trial);
            if narrow && focus.is_none() {
                focus = Some(self.focus(p, q));
            }
            let val = |a: u64| -> f64 {
                let mut h = (a ^ trial.wrapping_mul(0x9e37_79b9_7f4a_7c15)).wrapping_mul(0xff51_afd7_ed55_8ccd);
                h ^= h >> 33;
                h = h.wrapping_mul(0xc4ce_b9fe_1a85_ec53);
                h ^= h >> 29;
                if let (PAR, Some(p)) = (tag(a), self.at.par) {
                    return p.v[idx(a) as usize];
                }
                if narrow && !focus.as_ref().is_some_and(|f| f.contains(&a)) && (matches!(tag(a), IN | BIAS) || tag(a) == RES && trial % 2 == 0) {
                    return 0.0;
                }
                if tag(a) == PAR {
                    // activation_a < activation_b, wide or narrow
                    let w = if trial % 2 == 0 { 1000.0 } else { 8.0 };
                    return [-w, w, 2.0, 1.0 - w, w + 1.0, 3.0][idx(a) as usize % 6];
                }
                // dense, and sparse data for sums that a clamp would hide
                if trial % 3 == 2 && h >> 40 & 7 != 0 && tag(a) == IN {
                    return 0.0;
                }
                [-3.0, -2.0, -1.0, 1.0, 2.0, 3.0][(h % 6) as usize]
            };
            let mut memo = HashMap::new();
            match (self.eval(got, &val, &mut memo), self.eval(want, &val, &mut memo)) {
                (Ok(x), Ok(y)) if x != y => {
                    // + 0.0: no negative zero
                    return Some(if self.at.par.is_some() { Witness::Values(x + 0.0, y + 0.0) } else { Witness::Values(x, y) });
                }
                (Err(Stop::Undefined(u)), Ok(_)) => return Some(Witness::Undefined(self.ar.why(u).to_string())),
                (Err(Stop::Reversed(a, b)), Ok(_)) => return Some(Witness::Undefined(format!("a clamp with minVal {a} > maxVal {b}"))),
                _ => {}
            }
        }
        None
    }

    /// Exact value under an assignment of integers (an error: undefined, not computable or not surely exact).
    /// Without values for the push constants every value returned is a multiple of 2^-10 of
    /// magnitude at most 2^16, so a product of two is a multiple of 2^-20 below 2^32, and sums of
    /// these below 2^32 are exact in f64. With them (`Atoms::par`) every operation is checked.
    fn eval(&self, e: E, val: &dyn Fn(u64) -> f64, memo: &mut HashMap<S, f64>) -> Result<f64, Stop> {
        let checked = self.at.par.is_some();
        let fin = |v: f64| if checked { v.is_finite() } else { v.abs() <= 65536.0 && (v * 1024.0).fract() == 0.0 }.then_some(v).ok_or(Stop::Inexact);
        let part = |v: f64| (checked || v.abs() < 4294967296.0).then_some(v).ok_or(Stop::Inexact);
        let sum = |a: f64, b: f64| if checked { Arena::exact(Op::Add, a, b).map_err(|_| Stop::Inexact) } else { Ok(a + b) };
        let prod = |a: f64, b: f64| if checked { Arena::exact(Op::Mul, a, b).map_err(|_| Stop::Inexact) } else { Ok(a * b) };
        match e {
            E::C(b) => fin(f64::from_bits(b)),
            E::Z => Ok(0.0),
            E::K(_) => Err(Stop::Inexact),
            E::A(a) => Ok(val(a)),
            E::U(u) => Err(Stop::Undefined(u)),
            E::P(i) => {
                if let Some(v) = memo.get(&S::F(e)) {
                    return Ok(*v);
                }
                let mut s = 0.0;
                for (m, k) in self.parts[i as usize].terms() {
                    let mut x = k;
                    for a in m.iter().filter(|a| **a != 0) {
                        x = fin(prod(x, val(*a))?)?;
                    }
                    s = part(sum(s, x)?)?;
                }
                memo.insert(S::F(e), fin(s)?);
                Ok(s)
            }
            E::Q(m, n) => {
                let mut s = Ok(if self.at.bias { val(self.at.bias(n)) } else { 0.0 });
                self.definition(m, n, &mut |a, b| {
                    if let Ok(x) = s {
                        s = prod(val(a), val(b)).and_then(|y| sum(x, y));
                    }
                });
                fin(s?)
            }
            E::M(m, r, c) => {
                if let Some(v) = memo.get(&S::F(e)) {
                    return Ok(*v);
                }
                let mt = &self.ar.mats[m as usize];
                let el = |m: u32, r: u32, c: u32| E::M(m, r as u16, c as u16);
                let (r, c) = (r as u32, c as u32);
                if let Some(u) = mt.poison {
                    return Err(Stop::Undefined(u));
                }
                let v = match &mt.m {
                    Mat::Copy(a) => self.eval(el(*a, r, c), val, memo)?,
                    Mat::Fill(e) => self.eval(*e, val, memo)?,
                    Mat::El(v) => self.eval(v[(r * mt.cols + c) as usize], val, memo)?,
                    Mat::Add(a, b) => sum(self.eval(el(*a, r, c), val, memo)?, self.eval(el(*b, r, c), val, memo)?)?,
                    Mat::Sub(a, b) => sum(self.eval(el(*a, r, c), val, memo)?, -self.eval(el(*b, r, c), val, memo)?)?,
                    Mat::MulAdd { a, b, c: acc, k } => {
                        let mut s = self.eval(el(*acc, r, c), val, memo)?;
                        for j in 0..*k {
                            let x = prod(self.eval(el(*a, r, j), val, memo)?, self.eval(el(*b, j, c), val, memo)?)?;
                            s = part(sum(s, x)?)?;
                        }
                        s
                    }
                };
                memo.insert(S::F(e), fin(v)?);
                Ok(v)
            }
            E::N(n) => {
                if let Some(v) = memo.get(&S::F(e)) {
                    return Ok(*v);
                }
                let nd = self.ar.nodes[n as usize];
                let mut f = |i: usize| if let S::F(e) = nd.a[i] { self.eval(e, val, memo) } else { Err(Stop::Inexact) };
                let v = match nd.op {
                    Op::Add => sum(f(0)?, f(1)?)?,
                    Op::Sub => sum(f(0)?, -f(1)?)?,
                    Op::Mul => prod(f(0)?, f(1)?)?,
                    Op::Max => f(0)?.max(f(1)?),
                    Op::Min => f(0)?.min(f(1)?),
                    Op::Abs => f(0)?.abs(),
                    Op::Neg => -f(0)?,
                    Op::Floor => f(0)?.floor(),
                    Op::RoundEven => f(0)?.round_ties_even(),
                    Op::Div => {
                        let (a, b) = (f(0)?, f(1)?);
                        Arena::exact(Op::Div, a, b).map_err(|_| Stop::Inexact)?
                    }
                    Op::Sel => {
                        let arms = [f(1), f(2)];
                        let [chosen, other] = if self.eval_bool(nd.a[0], val, memo)? { arms } else { let [a, b] = arms; [b, a] };
                        if let Err(Stop::Inexact) = other {
                            return Err(Stop::Inexact);
                        }
                        chosen?
                    }
                    Op::Guard => {
                        let (a, b) = (f(0)?, f(1)?);
                        if a > b {
                            return Err(Stop::Reversed(a, b));
                        }
                        b
                    }
                    _ => return Err(Stop::Inexact),
                };
                let v = fin(v)?;
                memo.insert(S::F(e), v);
                Ok(v)
            }
        }
    }

    fn eval_bool(&self, s: S, val: &dyn Fn(u64) -> f64, memo: &mut HashMap<S, f64>) -> Result<bool, Stop> {
        match s {
            S::B(b) => Ok(b),
            S::SB(n) => {
                let nd = self.ar.nodes[n as usize];
                let fl = |i: usize, memo: &mut HashMap<S, f64>| match nd.a[i] {
                    S::F(e) => match self.eval(e, val, memo) {
                        // a condition on an undefined value that is not poison is not known
                        Err(Stop::Undefined(u)) if !self.ar.is_poison(u) => Err(Stop::Inexact),
                        r => r,
                    },
                    _ => Err(Stop::Inexact),
                };
                Ok(match nd.op {
                    Op::Gt => fl(0, memo)? > fl(1, memo)?,
                    Op::Ge => fl(0, memo)? >= fl(1, memo)?,
                    Op::Eq => fl(0, memo)? == fl(1, memo)?,
                    // both operands are consumed
                    Op::And => self.eval_bool(nd.a[0], val, memo)? & self.eval_bool(nd.a[1], val, memo)?,
                    Op::Or => self.eval_bool(nd.a[0], val, memo)? | self.eval_bool(nd.a[1], val, memo)?,
                    Op::Not => !self.eval_bool(nd.a[0], val, memo)?,
                    _ => return Err(Stop::Inexact),
                })
            }
            _ => Err(Stop::Inexact),
        }
    }

    /// Whether the value is the constant 0 (allowed in padding lanes).
    pub fn is_zero(&mut self, e: E) -> bool {
        if self.ar.depth(e) > MAX_DEPTH {
            return false;
        }
        self.reset();
        let mut p = Poly::default();
        self.expand(e, 1.0, &mut p).is_ok() && p.canon().is_ok() && p.len() == 0 && self.open.is_none()
    }
}

#[derive(Default)]
pub struct Scratch {
    table: Vec<u64>,
}

/// The value the definition gives lane (x, y, n) of the output, epilogue included.
pub fn wanted(ar: &mut Arena, at: &Atoms, epi: &Epi, x: u32, y: u32, n: u32) -> R<E> {
    let m = y as u64 * at.s.wout as u64 + x as u64;
    if m > u32::MAX as u64 {
        return unk("output plane too large");
    }
    let args = EpiArgs {
        residual: E::A(at.residual(x, y, n)),
        scale: E::A(at.scale(n)),
        alpha: E::A(atom(PAR, 2)),
        a: E::A(atom(PAR, 0)),
        b: E::A(atom(PAR, 1)),
    };
    let mut o = EOps { ar, err: None };
    let e = conv2d::epilogue(&mut o, epi, E::Q(m as u32, n), &args);
    match o.err {
        Some(e) => Err(e),
        None => Ok(e),
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn shape() -> Shape {
        Shape::from_fields(&[5, 4, 3, 3, 4, 5, 3, 2, 2, 1, 1, 1, 1, 1])
    }

    /// On constants, the recognised rounding template is rounding to the nearest f16, ties to
    /// even (overflow to infinity): every f16 value, every midpoint of neighbours and the f32s
    /// next to them, and pseudo-random f32 bits.
    #[test]
    fn round_template_rounds() {
        let mut ar = Arena::default();
        let mut check = |v: f32| {
            if !v.is_finite() {
                return;
            }
            ar.clear();
            let S::F(E::C(r)) = ar.round_template(cst(v as f64)).unwrap() else { panic!("not a constant") };
            assert_eq!(f64::from_bits(r), f16_value(f16_bits(v as f64)), "{v:e}");
        };
        for h in 0..0x7bffu16 {
            let (a, b) = (f16_value(h), f16_value(h + 1));
            let mid = ((a + b) / 2.0) as f32;
            for sign in [1.0f32, -1.0] {
                for d in [-1i32, 0, 1] {
                    check(sign * f32::from_bits((mid.to_bits() as i32 + d) as u32));
                    check(sign * f32::from_bits(((a as f32).to_bits() as i32 + d).max(0) as u32));
                }
            }
        }
        let mut x = 0x1234_5678u32;
        for _ in 0..2_000_000 {
            x ^= x << 13;
            x ^= x >> 17;
            x ^= x << 5;
            check(f32::from_bits(x));
        }
    }

    /// The sum has to be rounded by `round_to_f16`, once; the epilogue may be fp16 after it.
    #[test]
    fn sums_in_fp16_are_doubted() {
        let at = Atoms::new(shape());
        let (a, w, b, r) = (E::A(at.input(1, 1, 1)), E::A(at.weight(0, 0, 0)), E::A(at.bias(0)), E::A(at.residual(0, 0, 0)));
        let sum = |ar: &mut Arena| {
            let p = ar.f2(Op::Mul, a, w).unwrap();
            ar.f2(Op::Add, b, p).unwrap()
        };
        // tensor elements, their sign and the larger of two are f16 values; a sum is not
        let mut ar = Arena::of(&at);
        let m = ar.f2(Op::Max, a, w).unwrap();
        let m = ar.f1(Op::Neg, m).unwrap();
        ar.narrowing(a);
        ar.narrowing(m);
        assert_eq!(ar.doubt, None);
        let s = sum(&mut ar);
        ar.narrowing(s);
        assert!(ar.doubt.is_some());
        // rounded by the template: it may be converted, and the epilogue may go on in fp16
        let mut ar = Arena::of(&at);
        let s = sum(&mut ar);
        let t = ar.round_template(s).unwrap();
        let c = ar.fclass(Op::IsNan, s);
        ar.select(c, S::F(s), t).unwrap();
        ar.narrowing(s);
        let e = ar.f2(Op::Add, s, r).unwrap();
        ar.narrow_op(&[s, r], &[e]);
        let e2 = ar.f2(Op::Mul, e, r).unwrap();
        ar.narrow_op(&[e, r], &[e2]);
        assert_eq!(ar.doubt, None);
        // a second fp32 sum of the rounded one is no f16 value
        let f = ar.f2(Op::Add, s, w).unwrap();
        ar.narrowing(f);
        assert!(ar.doubt.is_some());
        // a product in fp16
        let mut ar = Arena::of(&at);
        let p = ar.f2(Op::Mul, a, w).unwrap();
        ar.narrow_op(&[a, w], &[p]);
        assert!(ar.doubt.is_some());
        // the host's kernels: not with fp16 sums, which are meant, but with fp32 sums
        for f16 in [true, false] {
            let mut ar = Arena::of(&Atoms { par: Some(Params { v: [0.0; 6], f16 }), ..at });
            let p = ar.f2(Op::Mul, a, w).unwrap();
            ar.narrow_op(&[a, w], &[p]);
            assert_eq!(ar.doubt.is_none(), f16);
        }
        // residual and scale are the epilogue's
        let mut ar = Arena::of(&at);
        let p = ar.f2(Op::Mul, r, E::A(at.scale(0))).unwrap();
        ar.narrow_op(&[r, E::A(at.scale(0))], &[p]);
        ar.narrowing(p);
        assert_eq!(ar.doubt, None);
        // a matrix product
        let (x, y) = (ar.mat(1, 1, Mat::Fill(a)), ar.mat(1, 1, Mat::Fill(w)));
        let z = ar.mat(1, 1, Mat::Fill(ZERO));
        let p = ar.mat(1, 1, Mat::MulAdd { a: x, b: y, c: z, k: 1 });
        ar.narrow_mat(p);
        assert!(ar.doubt.is_some());
    }

    #[test]
    fn rounding_is_erased_and_near_misses_are_not() {
        let mut ar = Arena::default();
        let v = E::A(atom(BIAS, 0));
        let r = ar.round_template(v).unwrap();
        let c = ar.fclass(Op::IsNan, v);
        assert_eq!(ar.select(c, S::F(v), r).unwrap(), S::F(v));
        // another value in the NaN arm, or the rounding of another value
        let w = E::A(atom(BIAS, 1));
        assert_ne!(ar.select(c, S::F(w), r).unwrap(), S::F(v));
        let r2 = ar.round_template(w).unwrap();
        let x = ar.select(c, S::F(v), r2).unwrap();
        assert!(matches!(x, S::F(E::N(_))));
    }

    fn cmp(ar: &Arena, got: E, want: E) -> Cmp {
        Expander::new(ar, Atoms::new(shape())).compare(got, want, &mut Scratch::default())
    }

    #[test]
    fn epilogue_forms() {
        let (s, mut ar) = (shape(), Arena::default());
        let at = Atoms::new(s);
        let epi = Epi { has_act: true, act_op: 15, has_res: true, has_scale: true, res_op: 1 };
        let want = wanted(&mut ar, &at, &epi, 1, 2, 3).unwrap();
        // the same value written another way: (q - (res*alpha)*scale), leaky relu as a select
        let q = E::Q(2 * 3 + 1, 3);
        let (r, sc, al, a) = (E::A(at.residual(1, 2, 3)), E::A(at.scale(3)), E::A(atom(PAR, 2)), E::A(atom(PAR, 0)));
        let t = ar.f2(Op::Mul, r, al).unwrap();
        let t = ar.f2(Op::Mul, t, sc).unwrap();
        let v = ar.f2(Op::Sub, q, t).unwrap();
        let av = ar.f2(Op::Mul, a, v).unwrap();
        let c = ar.fcmp(Op::Gt, v, ZERO);
        let S::F(got) = ar.select(c, S::F(v), S::F(av)).unwrap() else { panic!() };
        assert!(matches!(cmp(&ar, got, want), Cmp::Equal));
        // sign of the residual term
        let v = ar.f2(Op::Add, q, t).unwrap();
        let av = ar.f2(Op::Mul, a, v).unwrap();
        let c = ar.fcmp(Op::Gt, v, ZERO);
        let S::F(bad) = ar.select(c, S::F(v), S::F(av)).unwrap() else { panic!() };
        assert!(matches!(cmp(&ar, bad, want), Cmp::Different(_)));
        // equal as a function but not in form (select on the opposite condition): not decided
        let v = ar.f2(Op::Sub, q, t).unwrap();
        let av = ar.f2(Op::Mul, a, v).unwrap();
        let c = ar.fcmp(Op::Ge, ZERO, v);
        let S::F(other) = ar.select(c, S::F(av), S::F(v)).unwrap() else { panic!() };
        assert!(matches!(cmp(&ar, other, want), Cmp::Unknown(_)));
    }

    /// Undefined values and divisions by 0 do not vanish in a product with 0 or a difference.
    #[test]
    fn nothing_undefined_cancels() {
        let mut ar = Arena::default();
        let q = E::Q(2 * 3 + 1, 3);
        let u = ar.undefined("test");
        let one = |ar: &mut Arena, e: E| ar.mat(1, 1, Mat::El(vec![e]));
        let mu = one(&mut ar, E::U(u));
        let (a, b, c) = (one(&mut ar, ZERO), one(&mut ar, E::M(mu, 0, 0)), one(&mut ar, q));
        let m = ar.mat(1, 1, Mat::MulAdd { a, b, c, k: 1 });
        assert!(matches!(cmp(&ar, E::M(m, 0, 0), q), Cmp::Undefined(_)));
        let b = one(&mut ar, E::A(atom(IN, 0)));
        let m = ar.mat(1, 1, Mat::MulAdd { a, b, c, k: 1 });
        assert!(matches!(cmp(&ar, E::M(m, 0, 0), q), Cmp::Equal));
        for d in [ZERO, E::A(atom(IN, 1))] {
            let x = ar.f2(Op::Div, E::A(atom(IN, 0)), d).unwrap();
            let z = ar.f2(Op::Sub, x, x).unwrap();
            let e = ar.f2(Op::Add, q, z).unwrap();
            assert!(matches!(cmp(&ar, e, q), Cmp::Unknown(_)));
        }
    }

    /// A product or quotient is certified only if its error cannot have underflowed.
    #[test]
    fn exact_means_exact() {
        let p = |k: i32| 2f64.powi(k);
        let ok = |op: Op, x: f64, y: f64, r: f64| assert_eq!(Arena::exact(op, x, y).unwrap(), r, "{op:?} {x:e} {y:e}");
        let no = |op: Op, x: f64, y: f64| assert!(Arena::exact(op, x, y).is_err(), "{op:?} {x:e} {y:e}");
        ok(Op::Mul, p(-400), p(-400), p(-800));
        ok(Op::Mul, 0.0, p(-1000), 0.0);
        no(Op::Mul, 3.0, 0.1);
        no(Op::Mul, p(-600), p(-600)); // the product underflows to 0, its error too
        no(Op::Mul, p(-500) * (1.0 + p(-52)), p(-500) * (1.0 + p(-52))); // only the error underflows
        no(Op::Mul, p(600), p(600));
        ok(Op::Div, 1.0, 8.0, 0.125);
        ok(Op::Div, 0.0, 3.0, 0.0);
        no(Op::Div, 1.0, 3.0);
        no(Op::Div, p(-600), p(600)); // the quotient underflows to 0
        no(Op::Div, p(-1040), 3.0);
        no(Op::Div, 1.0, 0.0);
        ok(Op::Add, p(-1074), p(-1074), p(-1073));
        no(Op::Add, 1.0, p(-60));
        no(Op::Sub, p(1023), -p(1023));
    }

    /// An undefined or unknown operand is not lost where the result does not depend on its value.
    #[test]
    fn nothing_undefined_is_masked() {
        use crate::spirv::op;
        let mut ar = Arena::default();
        let u = ar.undefined("test");
        let el = ar.mat(1, 1, Mat::El(vec![E::U(u)]));
        let (hidden, a) = (E::M(el, 0, 0), E::A(atom(IN, 0)));
        let cond = ar.fcmp(Op::Gt, hidden, a);
        // the value goes on, the answer is not ACCEPT any more
        let mut doubted = |f: &dyn Fn(&mut Arena) -> R<S>, v: S| {
            assert_eq!(f(&mut ar), Ok(v));
            assert!(ar.doubt.take().is_some(), "{v:?}");
        };
        for (o, b) in [(Op::And, false), (Op::Or, true)] {
            doubted(&|ar| ar.logic(o, S::B(b), S::U(u)), S::B(b));
            doubted(&|ar| ar.logic(o, S::B(b), cond), S::B(b));
        }
        for w in [S::U(u), S::FB(hidden), S::H(a, hidden)] {
            doubted(&|ar| ar.int(op::BITWISE_AND, w, S::I(0)), S::I(0));
        }
        doubted(&|ar| ar.int(op::BITWISE_AND, S::H(a, hidden), S::I(0xffff)), S::H(a, ZERO));
        doubted(&|ar| ar.int(op::SHIFT_RIGHT_LOGICAL, S::H(hidden, a), S::I(16)), S::H(a, ZERO));
        // both arms the same, the condition undefined
        let q = E::Q(2 * 3 + 1, 3);
        doubted(&|ar| ar.select(cond, S::F(q), S::F(q)), S::F(q));
        assert_eq!(ar.int(op::BITWISE_AND, S::H(a, a), S::I(0)), Ok(S::I(0)));
        assert!(ar.doubt.is_none());
        // NaN constants
        let nan = cst(f64::NAN);
        assert!(ar.f2(Op::Max, cst(1.0), nan).is_err() && ar.f2(Op::Add, nan, a).is_err() && ar.f1(Op::Neg, nan).is_err());
        assert!(!matches!(ar.fcmp(Op::Eq, nan, cst(1.0)), S::B(_)));
    }

    #[test]
    fn products_are_a_multiset() {
        let (s, mut ar) = (shape(), Arena::default());
        let at = Atoms::new(s);
        let mut terms = Vec::new();
        conv2d::products(&s, 1, 2, 3, &mut |i, w| terms.push((at.input(i.0, i.1, i.2), at.weight(w.0, w.1, w.2))));
        let build = |ar: &mut Arena, ts: &[(u64, u64)]| {
            let mut e = E::A(at.bias(3));
            for (a, b) in ts {
                let p = ar.f2(Op::Mul, E::A(*b), E::A(*a)).unwrap();
                e = ar.f2(Op::Add, p, e).unwrap();
            }
            e
        };
        let want = E::Q(2 * 3 + 1, 3);
        let e = build(&mut ar, &terms);
        assert!(matches!(cmp(&ar, e, want), Cmp::Equal));
        let e = build(&mut ar, &terms[1..]);
        assert!(matches!(cmp(&ar, e, want), Cmp::Different(d) if d.starts_with("missing in(")));
        let mut twice = terms.clone();
        twice.push(terms[4]);
        let e = build(&mut ar, &twice);
        assert!(matches!(cmp(&ar, e, want), Cmp::Different(d) if d.contains("2 times instead of 1")));
        let mut swapped = terms.clone();
        let t = swapped[0].0;
        swapped[0].0 = swapped[1].0;
        swapped[1].0 = t;
        let e = build(&mut ar, &swapped);
        assert!(matches!(cmp(&ar, e, want), Cmp::Different(_)));
    }

    /// Poison goes through every operation that consumes it; an undefined value does not go
    /// through one whose result does not depend on it.
    #[test]
    fn poison_is_not_masked() {
        use crate::spirv::op::{BITWISE_AND, BITWISE_OR, SHIFT_LEFT_LOGICAL, SHIFT_RIGHT_LOGICAL};
        let mut ar = Arena::default();
        let (u, p) = (ar.undefined("u"), ar.poison("p"));
        let (x, y) = (E::A(atom(IN, 0)), E::A(atom(IN, 1)));
        assert_eq!(ar.int(BITWISE_AND, S::U(u), S::I(0)), Ok(S::I(0)));
        assert_eq!(ar.int(BITWISE_AND, S::I(0), S::U(p)), Ok(S::U(p)));
        assert_eq!(ar.int(BITWISE_AND, S::U(u), S::U(p)), Ok(S::U(p)));
        for (op, absorbing) in [(Op::And, false), (Op::Or, true)] {
            for (a, b) in [(S::B(absorbing), S::U(p)), (S::U(p), S::B(absorbing)), (S::U(u), S::U(p)), (S::B(!absorbing), S::U(p))] {
                assert_eq!(ar.logic(op, a, b), Ok(S::U(p)));
            }
            assert_eq!(ar.logic(op, S::U(u), S::B(absorbing)), Ok(S::B(absorbing)));
            assert_eq!(ar.logic(op, S::B(!absorbing), S::U(u)), Ok(S::U(u)));
            assert!(matches!(ar.logic(op, S::U(u), S::U(u)), Ok(S::SB(_))));
            // a comparison of data, and one with a clamp that may be reversed
            let c = ar.fcmp(Op::Gt, x, y);
            assert_eq!(ar.logic(op, c, S::B(absorbing)), Ok(S::B(absorbing)));
            let g = ar.clamp_bound(x, y).unwrap();
            let c = ar.fcmp(Op::Gt, g, x);
            assert!(matches!(ar.logic(op, S::B(absorbing), c), Ok(S::SB(_))));
        }
        // a word one half of which is poison, or may be
        let g = ar.clamp_bound(x, y).unwrap();
        for (o, m) in [(BITWISE_AND, 0xffff), (BITWISE_AND, 0), (SHIFT_LEFT_LOGICAL, 16), (BITWISE_OR, 0)] {
            assert_eq!(ar.int(o, S::H(x, E::U(p)), S::I(m)), Ok(S::U(p)));
        }
        for (o, m) in [(BITWISE_AND, 0xffff), (BITWISE_AND, 0), (SHIFT_LEFT_LOGICAL, 16)] {
            assert!(matches!(ar.int(o, S::H(x, g), S::I(m)), Ok(S::X(_))));
            assert!(!matches!(ar.int(o, S::H(x, y), S::I(m)), Ok(S::X(_))));
        }
        for (o, m) in [(BITWISE_AND, 0xffff_0000), (SHIFT_RIGHT_LOGICAL, 16)] {
            assert!(matches!(ar.int(o, S::H(g, x), S::I(m)), Ok(S::X(_))));
        }
        assert_eq!(ar.int(BITWISE_AND, S::H(x, E::U(u)), S::I(0xffff)), Ok(S::H(x, ZERO)));
        // a shift by 32 or more is poison whatever is shifted; by a number from data it may be
        let w = S::FB(x);
        let data = ar.int(BITWISE_AND, S::FB(y), S::I(63)).unwrap();
        for o in [SHIFT_LEFT_LOGICAL, SHIFT_RIGHT_LOGICAL, crate::spirv::op::SHIFT_RIGHT_ARITHMETIC] {
            for (base, n) in [(w, 32), (w, 4095), (S::H(x, y), 32), (S::U(u), 40)] {
                let r = ar.int(o, base, S::I(n)).unwrap();
                assert!(matches!(r, S::U(k) if ar.is_poison(k)), "{r:?}");
                assert_eq!(ar.int(BITWISE_AND, r, S::I(0)), Ok(r));
            }
            let r = ar.int(o, w, S::I(31)).unwrap();
            assert_eq!(ar.int(BITWISE_AND, r, S::I(0)), Ok(S::I(0)));
            let r = ar.int(o, S::I(1), S::U(u)).unwrap();
            assert!(matches!(r, S::U(k) if ar.is_poison(k)), "{r:?}");
            let r = ar.int(o, S::I(1), data).unwrap();
            assert!(matches!(ar.int(BITWISE_AND, r, S::I(0)), Ok(S::X(_))));
        }
        // loaded as one scalar
        assert_eq!(ar.scalar(S::H(E::U(p), x)), S::U(p));
        assert_eq!(ar.scalar(S::H(E::U(u), x)), S::H(E::U(u), x));
        // neither half of a word is decided if the other one may be poison
        let q = E::Q(2 * 3 + 1, 3);
        for (h, k) in [(S::H(q, g), 0), (S::H(g, q), 1)] {
            let w = ar.scalar(h);
            assert!(matches!(w, S::X(_)));
            let e = ar.half(w, k).unwrap();
            assert!(matches!(cmp(&ar, e, q), Cmp::Unknown(t) if t.contains("other half may be poison")));
            // one that is poison for all data, seen only in the expression
            let m = ar.mat(1, 1, Mat::Fill(E::U(p)));
            let m = ar.mat(1, 1, Mat::Add(m, m));
            let bad = E::M(m, 0, 0);
            let w2 = ar.scalar(if k == 0 { S::H(q, bad) } else { S::H(bad, q) });
            let e = ar.half(w2, k).unwrap();
            assert!(matches!(cmp(&ar, e, q), Cmp::Undefined(t) if t == "p"));
            let f = ar.of_bits32(h).unwrap();
            let S::F(f) = ar.scalar(S::F(f)) else { panic!() };
            assert_eq!(ar.bits32(f), Ok(w));
        }
    }

    /// What is computed from an undefined value is not any value, and it may be poison.
    #[test]
    fn undefined_operands_are_not_decided() {
        use crate::spirv::op::*;
        let mut ar = Arena::default();
        let (u, p) = (ar.undefined("u"), ar.poison("p"));
        let (x, q) = (E::A(atom(IN, 0)), E::Q(2 * 3 + 1, 3));
        let (w, z) = (S::FB(x), S::I(0));
        for o in [BITWISE_OR, BITWISE_AND, BITWISE_XOR, I_ADD, I_SUB, I_MUL] {
            for y in [S::I(1), w, S::U(u)] {
                let r = ar.int(o, S::U(u), y).unwrap();
                assert!(matches!(r, S::X(_)));
                // not poison, but no divisor known to be 0 or not to be
                assert_eq!(ar.int(BITWISE_AND, r, z), Ok(z));
                assert!(matches!(ar.int(U_DIV, S::I(1), r), Err(Bad::Unknown(_))));
                // a shift by it may be poison, one of 0 too
                let r = ar.int(SHIFT_RIGHT_LOGICAL, z, r).unwrap();
                assert!(matches!(ar.int(BITWISE_AND, r, z), Ok(S::X(_))));
            }
            // a shift by data, combined with an undefined value
            let r = ar.int(SHIFT_RIGHT_LOGICAL, S::U(u), w).unwrap();
            let r = ar.int(o, r, S::U(u)).unwrap();
            assert!(matches!(ar.int(BITWISE_AND, r, z), Ok(S::X(_))));
            assert_eq!(ar.int(o, S::U(u), S::U(p)), Ok(S::U(p)));
        }
        // NaN goes through arithmetic: the sum with any value is undefined
        let mut n = E::U(u);
        for (o, y) in [(Op::Add, x), (Op::Mul, ZERO), (Op::Sub, E::U(u)), (Op::Max, x), (Op::Min, q)] {
            n = ar.f2(o, n, y).unwrap();
            assert!(matches!(cmp(&ar, n, q), Cmp::Undefined(t) if t == "u"));
        }
        // the bits of that are not any bits, and it decides no comparison
        assert_eq!(ar.bits32(E::U(u)), Ok(S::U(u)));
        assert_eq!(ar.bits32(n), Ok(S::FB(n)));
        for y in [E::U(u), n] {
            let c = ar.fcmp(Op::Ge, y, x);
            let S::F(e) = ar.select(c, S::F(q), S::F(ZERO)).unwrap() else { panic!() };
            assert!(matches!(cmp(&ar, e, q), Cmp::Unknown(t) if t.contains("undefined value (u)")));
            assert_eq!(ar.select(c, S::F(q), S::F(q)), Ok(S::F(q)));
            assert!(matches!(ar.clamp_bound(y, x), Err(Bad::Unknown(_))));
            assert!(matches!(ar.clamp_bound(x, y), Err(Bad::Unknown(_))));
            assert_eq!(ar.clamp_bound(y, E::U(p)), Ok(E::U(p)));
        }
        // leaky relu of an undefined matrix element: undefined whichever arm is chosen
        let v = E::M(ar.mat(1, 1, Mat::Fill(E::U(u))), 0, 0);
        let (c, av) = (ar.fcmp(Op::Gt, v, ZERO), ar.f2(Op::Mul, v, x).unwrap());
        let S::F(e) = ar.select(c, S::F(v), S::F(av)).unwrap() else { panic!() };
        assert!(matches!(cmp(&ar, e, q), Cmp::Undefined(t) if t == "u"));
        let S::F(e) = ar.select(c, S::F(v), S::F(q)).unwrap() else { panic!() };
        assert!(matches!(cmp(&ar, e, q), Cmp::Unknown(_)));
        let S::F(e) = ar.select(S::U(u), S::F(q), S::F(ZERO)).unwrap() else { panic!() };
        assert!(matches!(cmp(&ar, e, q), Cmp::Unknown(_)));
        // a select that may be undefined, in a comparison and times 0
        let c = ar.fcmp(Op::Gt, x, ZERO);
        let S::F(v) = ar.select(c, S::F(x), S::F(E::U(u))).unwrap() else { panic!() };
        let d = ar.fcmp(Op::Ge, v, ZERO);
        let S::F(e) = ar.select(d, S::F(q), S::F(ZERO)).unwrap() else { panic!() };
        assert!(!matches!(cmp(&ar, e, q), Cmp::Equal | Cmp::Undefined(_)));
        let (a, b, c) = (ar.mat(1, 1, Mat::Fill(ZERO)), ar.mat(1, 1, Mat::Fill(v)), ar.mat(1, 1, Mat::Fill(q)));
        let m = ar.mat(1, 1, Mat::MulAdd { a, b, c, k: 1 });
        assert!(matches!(cmp(&ar, E::M(m, 0, 0), q), Cmp::Undefined(_)));
    }

    /// A division that is executed: the numerator does not matter if the divisor is 0.
    #[test]
    fn divisions_by_zero_are_undefined_behaviour() {
        use crate::spirv::op::{S_DIV, S_MOD, S_REM, U_DIV, U_MOD};
        let mut ar = Arena::default();
        let (u, p) = (S::U(ar.undefined("u")), S::U(ar.poison("p")));
        let w = S::FB(E::A(atom(IN, 0)));
        for o in [U_DIV, U_MOD, S_DIV, S_MOD, S_REM] {
            for x in [w, S::H(ZERO, E::A(atom(IN, 1))), u, p] {
                assert!(matches!(ar.int(o, x, S::I(0)), Err(Bad::Behaviour(t)) if t.ends_with("by zero")));
            }
            for y in [u, p] {
                assert!(matches!(ar.int(o, w, y), Err(Bad::Behaviour(_))));
                assert!(matches!(ar.int(o, S::I(1), y), Err(Bad::Behaviour(_))));
            }
            assert!(matches!(ar.int(o, S::I(1), w), Err(Bad::Unknown(_))));
            assert!(matches!(ar.int(o, w, S::I(3)), Ok(S::X(_))));
            let signed = [S_DIV, S_MOD, S_REM].contains(&o);
            assert_eq!(matches!(ar.int(o, w, S::I(u32::MAX)), Err(Bad::Unknown(_))), signed);
            assert_eq!(matches!(ar.division(o, S::I(1 << 31), S::I(u32::MAX)), Err(Bad::Behaviour(_))), signed);
            assert_eq!(ar.division(o, S::I(7), S::I(u32::MAX)), Ok(()));
        }
    }

    /// The two operands that count only under a condition: bounds in the wrong order and the arm
    /// that a select does not choose.
    #[test]
    fn open_expressions() {
        let at = Atoms::new(shape());
        let q = E::Q(2 * 3 + 1, 3);
        let v = E::A(at.input(0, 0, 0));
        let mut ar = Arena::default();
        let clamp = |ar: &mut Arena, x: E, lo: E, hi: E| {
            let hi = ar.clamp_bound(lo, hi).unwrap();
            let t = ar.f2(Op::Max, x, lo).unwrap();
            ar.f2(Op::Min, t, hi).unwrap()
        };
        // q + clamp(0, -|v|, |v|) is q, and the bounds are ordered; that is not proved
        let abs = ar.f1(Op::Abs, v).unwrap();
        let neg = ar.f1(Op::Neg, abs).unwrap();
        let t = clamp(&mut ar, ZERO, neg, abs);
        let e = ar.f2(Op::Add, q, t).unwrap();
        assert!(matches!(cmp(&ar, e, q), Cmp::Unknown(t) if t.contains("not known to be ordered")));
        // 0 * clamp(0, v, 0) is 0 only if v <= 0, also as a matrix product and in a difference
        let g = clamp(&mut ar, ZERO, v, ZERO);
        let z = ar.f2(Op::Mul, ZERO, g).unwrap();
        let e = ar.f2(Op::Add, q, z).unwrap();
        assert!(matches!(cmp(&ar, e, q), Cmp::Undefined(t) if t.contains("> maxVal 0")));
        assert!(!Expander::new(&ar, at).is_zero(z));
        let d = ar.f2(Op::Sub, g, g).unwrap();
        let e = ar.f2(Op::Add, q, d).unwrap();
        assert!(matches!(cmp(&ar, e, q), Cmp::Undefined(_)));
        let (a, b, c) = (ar.mat(1, 1, Mat::Fill(ZERO)), ar.mat(1, 1, Mat::Fill(g)), ar.mat(1, 1, Mat::Fill(q)));
        let m = ar.mat(1, 1, Mat::MulAdd { a, b, c, k: 1 });
        assert!(matches!(cmp(&ar, E::M(m, 0, 0), q), Cmp::Undefined(_)));
        // 0 times a quotient is not known to be 0
        let t = ar.f2(Op::Div, v, v).unwrap();
        let t = ar.f2(Op::Mul, ZERO, t).unwrap();
        let e = ar.f2(Op::Add, q, t).unwrap();
        assert!(matches!(cmp(&ar, e, q), Cmp::Unknown(t) if t.contains("may be zero")));
        // an undefined arm: chosen for some data, for none, and with another value beside it
        let p = E::U(ar.poison("p"));
        let c = ar.fcmp(Op::Gt, v, ZERO);
        let S::F(e) = ar.select(c, S::F(q), S::F(p)).unwrap() else { panic!() };
        assert!(matches!(cmp(&ar, e, q), Cmp::Undefined(t) if t.starts_with("p, e.g.")));
        let c = ar.fcmp(Op::Ge, abs, ZERO);
        let S::F(e) = ar.select(c, S::F(q), S::F(p)).unwrap() else { panic!() };
        assert!(matches!(cmp(&ar, e, q), Cmp::Unknown(t) if t.contains("is undefined (p)")));
        let twice = ar.f2(Op::Add, q, q).unwrap();
        let S::F(e) = ar.select(c, S::F(twice), S::F(p)).unwrap() else { panic!() };
        assert!(matches!(cmp(&ar, e, q), Cmp::Different(_)));
        // both arms undefined, and a condition that is
        assert!(matches!(ar.select(c, S::F(p), S::U(0)), Ok(S::U(_))));
        let S::F(E::U(n)) = S::F(p) else { panic!() };
        assert_eq!(ar.select(S::U(n), S::F(q), S::F(q)), Ok(S::U(n)));
    }

    /// Comparisons and clamps of the host's push constants, and of those a question orders.
    /// Coordinates of a sampler: the error grows with the steps, and what is not a number is not a texel.
    #[test]
    fn texels() {
        let mut ar = Arena::default();
        let step = ar.near(Op::Div, cst(1.0), cst(20.0)).unwrap();
        let mut at = ar.near(Op::Mul, cst(0.5), step).unwrap();
        for i in 0..24 {
            assert_eq!(ar.texel(at, 20), Ok(i));
            at = ar.near(Op::Add, at, step).unwrap();
        }
        assert_eq!(ar.texel(cst(-0.5), 1), Ok(-1));
        for x in [f64::NAN, f64::INFINITY, 0.0, 1.0, 0.2] {
            assert!(ar.texel(cst(x), 1).is_err(), "{x}");
        }
        let mut far = step;
        for _ in 0..1 << 16 {
            far = ar.near(Op::Add, far, cst(0.0)).unwrap();
        }
        assert!(ar.texel(step, 210) == Ok(10) && ar.texel(far, 210).is_err());
        assert!(ar.f2(Op::Add, step, E::A(atom(IN, 0))).is_err() && ar.f1(Op::Neg, step).is_err());
    }

    #[test]
    fn parameters_are_compared() {
        let (a, b) = (E::A(atom(PAR, 0)), E::A(atom(PAR, 1)));
        for (lo, hi) in [(0.0, 1.0), (1.0, 0.0), (1.0, 1.0)] {
            let par = Params { v: [lo, hi, 0.0, lo, hi, 0.0], f16: true };
            let mut ar = Arena::of(&Atoms { par: Some(par), ..Atoms::new(shape()) });
            assert_eq!(ar.fcmp(Op::Ge, b, a), S::B(hi >= lo));
            assert_eq!(ar.fcmp(Op::Gt, a, b), S::B(lo > hi));
            assert_eq!(ar.fcmp(Op::Eq, a, cst(1.0)), S::B(lo == 1.0));
            assert_eq!(matches!(ar.clamp_bound(a, b), Ok(E::U(_))), lo > hi);
            let (x, y) = (ar.f2(Op::Min, a, b).unwrap(), ar.f2(Op::Max, a, b).unwrap());
            assert_eq!(ar.clamp_bound(x, y), Ok(y));
        }
        // a constant is compared as rounded to f16, like the bound it is compared with
        let tenth = f16_value(f16_bits(0.1f32 as f64));
        let par = Params { v: [tenth, 1.0, 0.0, 0.1f32 as f64, 1.0, 0.0], f16: true };
        let mut ar = Arena::of(&Atoms { par: Some(par), ..Atoms::new(shape()) });
        let c = ar.to_f16(cst(0.1f32 as f64));
        assert_eq!(ar.clamp_bound(c, a), Ok(a));
        assert_eq!(ar.fcmp(Op::Eq, c, a), S::B(true));
        // an epilogue in fp32: the unrounded copies come first, and f16 of one is the other, of the
        // alpha the same atom; rounding goes through min, max and the sign
        let par = Params { v: [0.1f32 as f64, 0.7f32 as f64, 0.5, tenth, f16_value(f16_bits(0.7f32 as f64)), 0.5], f16: false };
        let mut ar = Arena::of(&Atoms { par: Some(par), ..Atoms::new(shape()) });
        let (ha, hb, alpha) = (E::A(atom(PAR, 3)), E::A(atom(PAR, 4)), E::A(atom(PAR, 2)));
        assert_eq!((ar.to_f16(a), ar.to_f16(ha), ar.to_f16(alpha)), (ha, ha, alpha));
        assert_eq!(ar.fcmp(Op::Eq, a, ha), S::B(false));
        let (n, m) = (ar.f1(Op::Neg, a).unwrap(), ar.f2(Op::Max, a, b).unwrap());
        let (hn, hm) = (ar.to_f16(n), ar.to_f16(m));
        assert_eq!((ar.f1(Op::Neg, ha), ar.f2(Op::Max, ha, hb)), (Ok(hn), Ok(hm)));
        assert_eq!(ar.fcmp(Op::Eq, n, hn), S::B(false));
        let mut ar = Arena::of(&Atoms { ordered: true, ..Atoms::new(shape()) });
        assert_eq!(ar.fcmp(Op::Ge, b, a), S::B(true));
        assert_eq!(ar.fcmp(Op::Gt, a, b), S::B(false));
        assert!(matches!(ar.fcmp(Op::Gt, b, a), S::SB(_)));
        assert_eq!(ar.clamp_bound(a, b), Ok(b));
        assert!(matches!(ar.clamp_bound(b, a), Ok(E::N(_))));
        let mut ar = Arena::of(&Atoms::new(shape()));
        assert!(matches!((ar.clamp_bound(a, b), ar.fcmp(Op::Ge, b, a)), (Ok(E::N(_)), S::SB(_))));
    }
}
