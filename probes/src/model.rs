//! Exact reference and parametric MulAdd models (after MMA-Sim's T-FDPA family).
//!
//! All finite arithmetic is exact (`wide::W`); rounding to a floating-point format is done on the
//! exact value with integer operations only. Special values (inf, NaN) follow IEEE 754 for a sum
//! of products; the NaN that a device produces is a model parameter.
use crate::wide::{W, OFF};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Round { RZ, RNE, RNA, RD, RU }
pub const ROUNDS: [Round; 5] = [Round::RZ, Round::RNE, Round::RNA, Round::RD, Round::RU];

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Fmt { pub ebits: u32, pub mbits: u32 }
pub const F32: Fmt = Fmt { ebits: 8, mbits: 23 };
pub const F16: Fmt = Fmt { ebits: 5, mbits: 10 };
impl Fmt {
    pub fn bias(&self) -> i32 { (1 << (self.ebits - 1)) - 1 }
    pub fn emin(&self) -> i32 { 1 - self.bias() }
    pub fn emax(&self) -> i32 { self.bias() }
    pub fn p(&self) -> i32 { self.mbits as i32 + 1 }
    pub fn sign_bit(&self) -> u32 { 1 << (self.ebits + self.mbits) }
    pub fn inf(&self, neg: bool) -> u32 { (((1u32 << self.ebits) - 1) << self.mbits) | if neg { self.sign_bit() } else { 0 } }
    pub fn max_finite(&self, neg: bool) -> u32 { self.inf(neg) - 1 }
    pub fn is_nan(&self, bits: u32) -> bool { let e = (bits >> self.mbits) & ((1 << self.ebits) - 1); e == (1 << self.ebits) - 1 && bits & ((1 << self.mbits) - 1) != 0 }
    pub fn name(&self) -> &'static str { if self.ebits == 8 { "fp32" } else { "fp16" } }
}

/// A decoded operand: value = (-1)^neg * m * 2^lsb, with "field exponent" ef such that the
/// significand m * 2^(lsb - ef) is in [0, 2) (subnormals and zero use emin).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Op { Fin { neg: bool, m: u64, lsb: i32, ef: i32 }, Inf(bool), NaN }

pub fn decode(bits: u32, f: Fmt, ftz: bool) -> Op {
    let neg = bits & f.sign_bit() != 0;
    let e = ((bits >> f.mbits) & ((1 << f.ebits) - 1)) as i32;
    let frac = (bits & ((1 << f.mbits) - 1)) as u64;
    if e == (1 << f.ebits) - 1 { return if frac == 0 { Op::Inf(neg) } else { Op::NaN }; }
    if e == 0 {
        let m = if ftz { 0 } else { frac };
        Op::Fin { neg, m, lsb: f.emin() - f.mbits as i32, ef: f.emin() }
    } else {
        Op::Fin { neg, m: frac | (1 << f.mbits), lsb: e - f.bias() - f.mbits as i32, ef: e - f.bias() }
    }
}
impl Op {
    pub fn val(&self) -> W { match *self { Op::Fin { neg, m, lsb, .. } => W::term(neg, m, lsb), _ => W::ZERO } }
    pub fn is_zero(&self) -> bool { matches!(self, Op::Fin { m: 0, .. }) }
    pub fn neg_bit(&self) -> bool { match *self { Op::Fin { neg, .. } => neg, Op::Inf(n) => n, Op::NaN => false } }
}
/// Exact product of two operands (IEEE special-value rules), unnormalised: ef = efa + efb,
/// significand in [0, 4). With `renorm` the ef is the exponent of the product's leading bit.
pub fn mul(a: Op, b: Op, renorm: bool) -> Op {
    match (a, b) {
        (Op::NaN, _) | (_, Op::NaN) => Op::NaN,
        (Op::Inf(x), Op::Inf(y)) => Op::Inf(x ^ y),
        (Op::Inf(x), o @ Op::Fin { .. }) | (o @ Op::Fin { .. }, Op::Inf(x)) =>
            if o.is_zero() { Op::NaN } else { Op::Inf(x ^ o.neg_bit()) },
        (Op::Fin { neg: na, m: ma, lsb: la, ef: ea }, Op::Fin { neg: nb, m: mb, lsb: lb, ef: eb }) => {
            let m = ma * mb; let lsb = la + lb;
            let ef = if renorm && m != 0 { 63 - m.leading_zeros() as i32 + lsb } else { ea + eb };
            Op::Fin { neg: na ^ nb, m, lsb, ef }
        }
    }
}

/// Round an exact value to `f` with `mode`; `negz` gives the sign of an exact zero.
pub fn round(x: &W, negz: bool, f: Fmt, mode: Round, ftz_out: bool) -> u32 {
    if x.is_zero() { return if negz { f.sign_bit() } else { 0 }; }
    let neg = x.is_neg();
    let a = x.abs();
    let e = a.bitlen() - 1 - OFF;
    let p = f.p();
    let mut q = (e - (p - 1)).max(f.emin() - (p - 1));
    let drop = q + OFF;
    let mut mant: u64 = if drop <= 0 { a.shl((-drop) as u32).low_u64() } else {
        let d = drop as u32;
        let tq = a.shr(d).low_u64();
        let half = a.bit(d - 1);
        let sticky = a.low_nonzero(d - 1);
        let inexact = half || sticky;
        let up = match mode {
            Round::RZ => false,
            Round::RNE => half && (sticky || tq & 1 == 1),
            Round::RNA => half,
            Round::RD => neg && inexact,
            Round::RU => !neg && inexact,
        };
        tq + up as u64
    };
    if mant == 1u64 << p { mant >>= 1; q += 1; }
    let sign = if neg { f.sign_bit() } else { 0 };
    if mant == 0 { return sign; }
    if mant >= 1u64 << (p - 1) && q + p - 1 > f.emax() {
        let to_inf = match mode { Round::RNE | Round::RNA => true, Round::RZ => false, Round::RD => neg, Round::RU => !neg };
        return if to_inf { f.inf(neg) } else { f.max_finite(neg) };
    }
    if mant < 1u64 << (p - 1) {
        if ftz_out { return sign; }
        return sign | mant as u32;
    }
    let bexp = (q + p - 1 + f.bias()) as u32;
    sign | (bexp << f.mbits) | (mant as u32 & ((1 << f.mbits) - 1))
}

/// Value of a finite bit pattern (for printing).
pub fn to_f64(bits: u32, f: Fmt) -> f64 {
    match decode(bits, f, false) {
        Op::Inf(n) => if n { f64::NEG_INFINITY } else { f64::INFINITY },
        Op::NaN => f64::NAN,
        Op::Fin { neg, m, lsb, .. } => { let v = m as f64 * 2f64.powi(lsb); if neg { -v } else { v } }
    }
}
/// f64 -> fp16 bits, RNE (host-side test construction only; asserts exactness where needed by callers).
pub fn f16_bits(v: f64) -> u16 {
    if v.is_nan() { return 0x7e00; }
    let w = f64_to_w(v);
    match w { Some((w, negz)) => round(&w, negz, F16, Round::RNE, false) as u16, None => F16.inf(v < 0.0) as u16 }
}
pub fn f32_bits(v: f64) -> u32 {
    if v.is_nan() { return 0x7fc00000; }
    match f64_to_w(v) { Some((w, negz)) => round(&w, negz, F32, Round::RNE, false), None => F32.inf(v < 0.0) }
}
fn f64_to_w(v: f64) -> Option<(W, bool)> {
    if v.is_infinite() { return None; }
    let b = v.to_bits(); let neg = b >> 63 == 1; let e = ((b >> 52) & 0x7ff) as i32; let fr = b & ((1 << 52) - 1);
    if e == 0 && fr == 0 { return Some((W::ZERO, neg)); }
    let (m, lsb) = if e == 0 { (fr, -1074) } else { (fr | 1 << 52, e - 1075) };
    // drop bits below the fixed-point range (only for host-side helpers with tiny values)
    let (m, lsb) = if lsb < -OFF { (m >> (-OFF - lsb).min(63), -OFF) } else { (m, lsb) };
    Some((W::term(neg, m, lsb), neg))
}

/// Truncation applied to every aligned term of a fused group.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Trunc { RZ, Floor, Exact }

/// How the sign of a zero result is chosen: IEEE rules; exact zeros +0 (zeros from
/// underflow keep the sign); every zero +0, also after rounding.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ZeroSign { Ieee, AlwaysPos, PosAll }

/// Where the accumulator input C enters a coopMatMulAdd step.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum CMode {
    /// T-FDPA (MMA-Sim): C is the initial running sum and is fused with the first group.
    First,
    /// The products are summed from 0 through the groups; C is added to that sum at the end.
    Last,
}

/// Parametric model of a chain of coopMatMulAdd steps (one dot product of the tile).
///
/// Per step (K products): the products are processed in groups of `l` in index order. Each
/// group is one fused sum of the running sum s and the group's products: every term is truncated
/// (`trunc`) to a multiple of 2^(emax - f), where emax is the largest exponent among the nonzero
/// terms (products: field exponent ea + eb, significand in [0, 4) unless `renorm`; s: exponent
/// of its leading bit, or the field exponent once rounded to a format), and the truncated terms
/// are added exactly. After each group s is rounded to `inter` if set, else kept exactly.
/// With CMode::Last, C is added at the end, as one more fused sum of {s, c} with `final_f`
/// fraction bits (None: exactly). The result is rounded to the accumulator format:
/// fp32 with `out32`; fp16 with `out16`, through fp32 first if `via32`.
#[derive(Clone, Copy, Debug)]
pub struct Model {
    pub name: &'static str,
    pub l: usize,
    pub f: i32,
    pub trunc: Trunc,
    pub renorm: bool,
    pub zero_in_emax: bool,
    pub c_mode: CMode,
    pub inter: Option<(Fmt, Round)>,
    /// Exponent the running sum s carries into the next group when it is kept exactly:
    /// false = its leading bit (renormalised), true = the emax of the group that produced it
    /// (unnormalised; an exact zero carries none).
    pub s_group_exp: bool,
    pub final_f: Option<i32>,
    pub out32: Round,
    pub out16: Round,
    pub via32: bool,
    pub ftz_in: bool,
    pub ftz_c: bool,
    pub ftz_out: bool,
    pub zero_sign: ZeroSign,
    pub nan32: u32,
    pub nan16: u32,
    /// Exponent offset of the accumulator term (C or the running sum) relative to the product
    /// convention (products use ea + eb, significand in [0, 4)); 0 except for RDNA3.
    pub c_eadj: i32,
    /// One's-complement adder artifacts, in units of 2^(emax - f): (added for every
    /// negative product including -0 products, added when the accumulator term has its sign bit
    /// set, including -0); only when the group has a nonzero term.
    /// Terms are truncated (`trunc`) by magnitude first. None: exact two's-complement sum.
    pub ones: Option<(i32, i32)>,
    /// NaN encodings with a per-group rule (chained models only): Some((fp32, fp16)) is the result
    /// of a group that has a product with a NaN input; otherwise an invalid operation in the group
    /// (inf x 0, opposite infinities) gives `nan32`/`nan16`, and a NaN accumulator passes through
    /// quieted (payload and sign kept). None: every NaN result is `nan32`/`nan16`.
    pub nan_prod: Option<(u32, u32)>,
    /// Where inf/NaN are resolved. true: group by group, in order (the running accumulator plays
    /// the role of C for later groups, so an intermediate overflow meets later infinities, and
    /// `nan_prod` applies). false: IEEE over the whole step, C and all products at once.
    /// Independent of `c_mode` and `inter`, so ablating those does not change special values.
    pub special_per_group: bool,
}

#[derive(Clone, Copy, Debug)]
enum Acc { Fin, Inf(bool), NaN }

fn add_special(acc: Acc, p: Op) -> Acc {
    match (acc, p) {
        (Acc::NaN, _) | (_, Op::NaN) => Acc::NaN,
        (Acc::Inf(x), Op::Inf(y)) => if x == y { Acc::Inf(x) } else { Acc::NaN },
        (Acc::Inf(x), _) => Acc::Inf(x),
        (_, Op::Inf(y)) => Acc::Inf(y),
        (a, _) => a,
    }
}

/// A term of a fused sum: exact value, its exponent for alignment (None for zero), and
/// whether it is a negative zero (for the IEEE zero-sign rule).
#[derive(Clone, Copy, Debug)]
struct T { w: W, e: Option<i32>, negz: bool }

impl Model {
    /// One fused sum; `acc_first`: terms[0] is the accumulator term (C or the running sum) and
    /// gets the accumulator offset of `ones`; every other term is a product. `offsets`: apply
    /// `ones` at all (false for the plain final addition of C in CMode::Last).
    fn fused(&self, terms: &[T], f: i32, trunc: Trunc, acc_first: bool, offsets: bool) -> (W, bool, Option<i32>) {
        let emax = terms.iter().filter_map(|t| t.e).max();
        let mut s = W::ZERO;
        for (i, t) in terms.iter().enumerate() {
            let w = match (trunc, emax) {
                (Trunc::Exact, _) | (_, None) => t.w,
                (Trunc::RZ, Some(e)) => t.w.trunc_rz(e - f),
                (Trunc::Floor, Some(e)) => t.w.trunc_floor(e - f),
            };
            s = s.add(&w);
            if let (Some((bp, bc)), Some(e), true) = (self.ones, emax, offsets) {
                let is_acc = acc_first && i == 0;
                let k = if is_acc { if t.w.is_neg() || t.negz { bc } else { 0 } } else if t.w.is_neg() || t.negz { bp } else { 0 };
                if k != 0 { s = s.add(&W::term(k < 0, k.unsigned_abs() as u64, e - f)); }
            }
        }
        let negz = match self.zero_sign { ZeroSign::Ieee => terms.iter().all(|t| t.negz), _ => false };
        (s, negz, emax)
    }
    fn prod_term(&self, p: &Op) -> T {
        match *p {
            Op::Fin { neg, m, ef, .. } => T { w: p.val(), e: if m != 0 || self.zero_in_emax { Some(ef) } else { None }, negz: neg && m == 0 },
            _ => unreachable!(),
        }
    }
    /// Round an exact value to the accumulator format.
    fn to_out(&self, w: &W, negz: bool, out: Fmt) -> u32 {
        let r = if out == F32 { round(w, negz, F32, self.out32, self.ftz_out) }
        else if !self.via32 { round(w, negz, F16, self.out16, self.ftz_out) }
        else {
            let o = decode(round(w, negz, F32, self.out32, false), F32, false);
            match o { Op::Fin { neg, .. } => round(&o.val(), neg, F16, self.out16, self.ftz_out), Op::Inf(n) => F16.inf(n), Op::NaN => unreachable!() }
        };
        self.fix_zero(r, out)
    }
    fn fix_zero(&self, r: u32, f: Fmt) -> u32 {
        if self.zero_sign == ZeroSign::PosAll && r == f.sign_bit() { 0 } else { r }
    }
    fn nan(&self, out: Fmt) -> u32 { if out == F32 { self.nan32 } else { self.nan16 } }

    /// d = c + sum_k a[k] * b[k], computed as coopMatMulAdd steps of `kstep` products each.
    pub fn eval(&self, a: &[u16], b: &[u16], c: u32, out: Fmt, kstep: usize) -> u32 {
        let mut cbits = c;
        let prods: Vec<Op> = a.iter().zip(b).map(|(&x, &y)| mul(decode(x as u32, F16, self.ftz_in), decode(y as u32, F16, self.ftz_in), self.renorm)).collect();
        // `special_per_group`: special values enter group by group, so an intermediate overflow
        // meets later infinities; otherwise any inf/NaN in the step decides the step's result
        // on its own (IEEE).
        let chain = self.special_per_group;
        let nan_in: Vec<bool> = a.iter().zip(b).map(|(&x, &y)| F16.is_nan(x as u32) || F16.is_nan(y as u32)).collect();
        let quiet = |c: u32| if out == F32 { c | 0x0040_0000 } else { c | 0x0200 };
        for (si, step) in prods.chunks(kstep).enumerate() {
            let cop = decode(cbits, out, self.ftz_c);
            let mut sp = match cop { Op::NaN => Acc::NaN, Op::Inf(n) => Acc::Inf(n), _ => Acc::Fin };
            let mut nanb = if self.nan_prod.is_some() && matches!(cop, Op::NaN) { quiet(cbits) } else { self.nan(out) };
            if !chain {
                for &p in step { sp = add_special(sp, p); }
                match sp {
                    Acc::NaN => { cbits = self.nan(out); continue; }
                    Acc::Inf(n) => { cbits = out.inf(n); continue; }
                    _ => {}
                }
            }
            let ct = match cop {
                Op::Fin { neg, ef, m, .. } => T { w: cop.val(), e: if m != 0 { Some(ef) } else { None }, negz: neg && m == 0 },
                _ => T { w: W::ZERO, e: None, negz: false },
            };
            // The running accumulator: C itself (CMode::First), or nothing until the first
            // group has been summed (CMode::Last: the product-only sum starts empty, so no
            // synthetic term enters the alignment, the offsets or the zero sign).
            let mut s: Option<T> = match self.c_mode { CMode::First => Some(ct), CMode::Last => None };
            for (gi, g) in step.chunks(self.l).enumerate() {
                if chain {
                    if let Some((p32, p16)) = self.nan_prod {
                        let k0 = si * kstep + gi * self.l;
                        if nan_in[k0..k0 + g.len()].iter().any(|&x| x) { sp = Acc::NaN; nanb = if out == F32 { p32 } else { p16 }; continue; }
                        let mut inf = if let Acc::Inf(n) = sp { Some(n) } else { None };
                        let mut invalid = false;
                        for &p in g { match p {
                            Op::NaN => invalid = true,
                            Op::Inf(y) => match inf { Some(x) if x != y => invalid = true, _ => inf = Some(y) },
                            _ => {}
                        } }
                        if invalid { sp = Acc::NaN; nanb = self.nan(out); continue; }
                        if matches!(sp, Acc::NaN) { continue; }
                        if let Some(n) = inf { sp = Acc::Inf(n); continue; }
                    } else {
                        for &p in g { sp = add_special(sp, p); }
                        if !matches!(sp, Acc::Fin) { continue; }
                    }
                }
                // the accumulator alignment (c_eadj) and sign offset apply to the running
                // accumulator whatever the C placement
                let mut terms = vec![];
                if let Some(mut s0) = s { s0.e = s0.e.map(|e| e + self.c_eadj); terms.push(s0); }
                terms.extend(g.iter().map(|p| self.prod_term(p)));
                let (w, negz, emax) = self.fused(&terms, self.f, self.trunc, s.is_some(), true);
                let prev = s.unwrap_or(T { w: W::ZERO, e: None, negz: false });
                s = Some(match self.inter {
                    None => T { w, e: if w.is_zero() { None } else if self.s_group_exp { emax } else { w.msb_exp() }, negz },
                    Some((fmt, mode)) => {
                        let o = decode(self.fix_zero(round(&w, negz, fmt, mode, false), fmt), fmt, false);
                        match o {
                            Op::Fin { neg, m, ef, .. } => T { w: o.val(), e: if m != 0 { Some(ef) } else { None }, negz: neg && m == 0 },
                            Op::Inf(n) => { sp = Acc::Inf(n); prev }
                            Op::NaN => unreachable!(),
                        }
                    }
                });
                // without per-group special values, the first intermediate overflow decides the
                // step (the stale running sum is not summed further)
                if !chain && matches!(sp, Acc::Inf(_)) { break; }
            }
            match sp {
                Acc::NaN => { cbits = nanb; continue; }
                Acc::Inf(n) => { cbits = out.inf(n); continue; }
                _ => {}
            }
            let (w, negz, _) = match (self.c_mode, s) {
                (CMode::First, Some(s)) => (s.w, s.negz, None),
                (CMode::First, None) => unreachable!(),
                // C last: one plain addition of the product sum and C, without group offsets
                (CMode::Last, None) => (ct.w, ct.negz, None),
                (CMode::Last, Some(s)) => match self.final_f {
                    None => self.fused(&[s, ct], 0, Trunc::Exact, false, false),
                    Some(f2) => self.fused(&[s, ct], f2, self.trunc, false, false),
                },
            };
            cbits = self.to_out(&w, negz, out);
        }
        cbits
    }
}

/// How an exact zero sum came about, for the IEEE 754 sign of a zero result (clause 6.3): a
/// sum of terms that are all -0 is -0 and a sum of terms that are all +0 is +0 in every mode;
/// any other exact zero (cancellation of nonzero terms, or +0 mixed with -0) is +0, except -0
/// under round toward negative.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct ZeroTerms { pub all_neg_zero: bool, pub all_pos_zero: bool }
impl ZeroTerms {
    /// Sign of an exact zero result rounded with `mode`.
    pub fn negz(&self, mode: Round) -> bool {
        if self.all_neg_zero { true } else if self.all_pos_zero { false } else { mode == Round::RD }
    }
}

/// The ideal result: the exact sum and how a zero sum came about.
pub fn exact(a: &[u16], b: &[u16], c: u32, out: Fmt) -> Result<(W, ZeroTerms), Op> {
    let cop = decode(c, out, false);
    let mut sp = match cop { Op::NaN => Acc::NaN, Op::Inf(n) => Acc::Inf(n), _ => Acc::Fin };
    let mut s = cop.val();
    let mut z = ZeroTerms { all_neg_zero: cop.neg_bit() && cop.is_zero(), all_pos_zero: !cop.neg_bit() && cop.is_zero() };
    for (&x, &y) in a.iter().zip(b) {
        let p = mul(decode(x as u32, F16, false), decode(y as u32, F16, false), false);
        sp = add_special(sp, p);
        s = s.add(&p.val());
        z.all_neg_zero &= p.neg_bit() && p.is_zero();
        z.all_pos_zero &= !p.neg_bit() && p.is_zero();
    }
    match sp { Acc::NaN => Err(Op::NaN), Acc::Inf(n) => Err(Op::Inf(n)), _ => Ok((s, z)) }
}
/// The exact sum rounded once to `out` with `mode`, subnormals kept (the IEEE reference).
pub fn exact_round(a: &[u16], b: &[u16], c: u32, out: Fmt, mode: Round) -> u32 {
    match exact(a, b, c, out) {
        Ok((s, z)) => round(&s, z.negz(mode), out, mode, false),
        Err(Op::Inf(n)) => out.inf(n),
        Err(_) => if out == F32 { 0x7fc00000 } else { 0x7e00 },
    }
}

/// Bit equality used by every comparison with the device: raw bits, so NaN encodings, payloads
/// and the sign of zero all count.
pub fn same(x: u32, y: u32, _f: Fmt) -> bool { x == y }
/// Equality up to the NaN encoding (both NaN), only to classify strict mismatches.
pub fn same_up_to_nan(x: u32, y: u32, f: Fmt) -> bool { x == y || (f.is_nan(x) && f.is_nan(y)) }

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn round_basics() {
        for &v in &[1.0f64, -2.5, 1.2345678f32 as f64 * 2f64.powi(-15), 65504.0, 2f64.powi(-23), 3.0 * 2f64.powi(-25), 65519.0, 1.0 + 2f64.powi(-11), 1.0 + 3.0 * 2f64.powi(-12)] { assert_eq!(f16_bits(v), half_ref(v)); }
        assert_eq!(f32_bits(1.0), 0x3f800000);
        assert_eq!(f32_bits(f32::MIN_POSITIVE as f64 / 4.0), 0x00200000);
        // 2 - 2^-40 under RZ is 2 - 2^-23
        let x = W::term(false, 1, 1).sub(&W::term(false, 1, -40));
        assert_eq!(round(&x, false, F32, Round::RZ, false), 0x3fffffff);
        assert_eq!(round(&x, false, F32, Round::RNE, false), 0x40000000);
        // fp16 overflow
        assert_eq!(round(&W::term(false, 65520, 0), false, F16, Round::RNE, false), 0x7c00);
        assert_eq!(round(&W::term(false, 65519, 0), false, F16, Round::RNE, false), 0x7bff);
        assert_eq!(round(&W::term(false, 65520, 0), false, F16, Round::RZ, false), 0x7bff);
    }
    fn half_ref(v: f64) -> u16 {
        // independent reference via f32 -> f16 conversion by bit manipulation (RNE)
        let f = v as f32; assert_eq!(f as f64, v);
        let b = f.to_bits(); let s = ((b >> 16) & 0x8000) as u16; let e = ((b >> 23) & 0xff) as i32 - 127; let m = b & 0x7fffff;
        if e >= -14 { let mm = m >> 13; let r = m & 0x1fff; let mut o = (((e + 15) as u32) << 10) | mm; if r > 0x1000 || (r == 0x1000 && mm & 1 == 1) { o += 1; } s | o as u16 }
        else { let full = (m | 0x800000) as u64; let sh = (-14 - e) as u32 + 13; let q = full >> sh; let r = full & ((1 << sh) - 1); let half = 1u64 << (sh - 1); let mut o = q; if r > half || (r == half && q & 1 == 1) { o += 1; } s | o as u16 }
    }
    /// IEEE 754 clause 6.3: an exact zero from cancellation or from mixed-sign zeros is +0,
    /// except -0 under round toward negative; all -0 terms give -0 and all +0 terms give +0.
    #[test]
    fn exact_zero_sign() {
        let one = 0x3c00u16; let m1 = 0xbc00u16;
        let modes = [Round::RNE, Round::RZ, Round::RNA, Round::RU, Round::RD];
        for &mode in &modes {
            let rd = mode == Round::RD;
            // 1 + (1 x -1): cancellation
            assert_eq!(exact_round(&[m1], &[one], 0x3f800000, F32, mode), if rd { 0x80000000 } else { 0 }, "{mode:?}");
            assert_eq!(exact_round(&[m1], &[one], 0x3c00, F16, mode), if rd { 0x8000 } else { 0 }, "{mode:?}");
            // +0 + (+0 x 1): all +0
            assert_eq!(exact_round(&[0], &[one], 0, F32, mode), 0, "{mode:?}");
            // -0 + (+0 x 1): mixed zeros
            assert_eq!(exact_round(&[0], &[one], 0x80000000, F32, mode), if rd { 0x80000000 } else { 0 }, "{mode:?}");
            // -0 + (-0 x 1): all -0
            assert_eq!(exact_round(&[0x8000], &[one], 0x80000000, F32, mode), 0x80000000, "{mode:?}");
            assert_eq!(exact_round(&[0x8000], &[one], 0x8000, F16, mode), 0x8000, "{mode:?}");
        }
    }
    #[test]
    fn exact_dot() {
        let h = f16_bits;
        let a = [h(1.0), h(-1.0), h(2f64.powi(-24))];
        let b = [h(1.0), h(1.0), h(1.0)];
        assert_eq!(exact_round(&a, &b, 0, F32, Round::RNE), f32_bits(2f64.powi(-24)));
    }
}
