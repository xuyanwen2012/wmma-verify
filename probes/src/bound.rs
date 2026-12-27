//! Item 4, done-criterion 3: property test of the error bound (Theorems 1-3 of
//! docs/FINDINGS-item4.md) against the emulator. Each case is a random conv2d shape the
//! device's variant accepts, random data from one class, and one random output element of it,
//! gathered and emulated exactly as for the device comparison (`conv::a_row`, `b_col`,
//! `emulate_acc`, `epilogue`). Checked per case:
//!   |acc - sum a_i b_i| <= Bound.acc  (Theorem 1 / 2, the fp32 accumulator)
//!   |y - y*|           <= Bound.out  (Theorem 3, the fp16 output), when y is finite.
use crate::conv::*;
use crate::fitted;
use crate::model::*;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Cls { D(Dist), Decay, NegZero, ZeroSum }
pub const CLASSES: [Cls; 10] = [Cls::D(Dist::Pos), Cls::D(Dist::ZeroMean), Cls::D(Dist::Normal), Cls::D(Dist::Wide), Cls::D(Dist::Cancel),
    Cls::D(Dist::CancelX), Cls::D(Dist::Sub), Cls::Decay, Cls::NegZero, Cls::ZeroSum];
impl Cls {
    pub fn name(&self) -> String { match self { Cls::D(d) => d.name().into(), Cls::Decay => "decay".into(), Cls::NegZero => "negzero".into(), Cls::ZeroSum => "zerosum".into() } }
}

#[derive(Clone, Debug, Default)]
pub struct Stats {
    pub cases: usize, pub overflow: usize, pub viol_acc: usize, pub viol_out: usize,
    /// max of |err| / bound
    pub max_acc: f64, pub max_out: f64,
    pub kmax: usize, pub ksum: usize,
    pub first_viol: Option<String>,
    /// the cases with the largest ratios
    pub worst_acc: Option<String>, pub worst_out: Option<String>,
}

/// Random shape for `dev`'s variant with about 2^lk products per output.
fn rand_shape(r: &mut fastrand::Rng, dev: Dev, lk: u32) -> Shape {
    loop {
        let kh = r.usize(1..8); let kw = r.usize(1..8);
        let taps = kh * kw;
        let mut cin = ((1usize << lk) / taps).max(1);
        if dev == Dev::Xe2 { cin = cin.div_ceil(16) * 16; }
        let dil = (r.usize(1..3), r.usize(1..3));
        let stride = (r.usize(1..3), r.usize(1..3));
        let pad = (r.usize(0..3), r.usize(0..3));
        let h = (dil.0 * (kh - 1) + 1 + r.usize(0..3)).saturating_sub(pad.0).max(1);
        let w = (dil.1 * (kw - 1) + 1 + r.usize(0..3)).saturating_sub(pad.1).max(1);
        let s = Shape { cin, cout: r.usize(1..9), kh, kw, h, w, stride, pad, dil };
        if s.valid() && s.c4() <= 2048 { return s; }
    }
}

fn gen_case(s: &Shape, c: Cls, seed: u64) -> Data {
    match c {
        Cls::D(d) => gen_data(s, d, seed % 3 != 0, seed),
        // positive full-mantissa values decaying from 2^3 to 2^-14 along the channels: the
        // accumulator is large early and later products are cut against it (780M: g per pair)
        Cls::Decay => {
            let mut r = fastrand::Rng::with_seed(seed);
            let e = |c: usize| 3.0 - 17.0 * c as f64 / s.cin as f64;
            let inp = (0..s.cin * s.h * s.w).map(|i| { let c = i / (s.h * s.w); f16_bits(2f64.powf(e(c).floor()) * (2.0 - 2f64.powi(-10) * r.u32(0..4) as f64)) }).collect();
            let wt = (0..s.cout * s.cin * s.taps()).map(|_| f16_bits(2.0 - 2f64.powi(-10) * r.u32(0..4) as f64)).collect();
            Data { inp, wt, bias: None }
        }
        // Groups of 4 channels (one L = 4 group of the B580 and two pairs of the 780M) of four
        // kinds, chosen per group: (0) x w + x (-w), 0, 0: the group sum is exactly 0, so the
        // B580 model drops the carried exponent; (1) one tiny product 2^-14 * 2^-14 alone (the
        // next group then has exponent -28 after a group of exponent about 0); (2) two exact
        // cancelling pairs; (3) random. Zero weights are +0 or -0.
        Cls::ZeroSum => {
            let mut r = fastrand::Rng::with_seed(seed);
            let kind = |c: usize| fastrand::Rng::with_seed(seed ^ (c as u64 / 4 + 1).wrapping_mul(0x9E3779B97F4A7C15)).u32(0..4);
            let val = |r: &mut fastrand::Rng, e: i32| f16_bits((if r.bool() { -1.0 } else { 1.0 }) * 2f64.powi(e) * (1.0 + r.u32(0..1024) as f64 / 1024.0));
            let hw = s.h * s.w;
            let mut inp: Vec<u16> = Vec::with_capacity(s.cin * hw);
            for c in 0..s.cin { for pos in 0..hw {
                let v = match (kind(c), c % 4) {
                    (0, 1) | (2, 1) | (2, 3) => inp[(c - 1) * hw + pos],
                    (1, 0) => val(&mut r, -14) & 0x7fff,
                    _ => { let e = r.i32(-3..4); val(&mut r, e) }
                };
                inp.push(v);
            } }
            let t = s.taps();
            let mut wt: Vec<u16> = Vec::with_capacity(s.cout * s.cin * t);
            for _n in 0..s.cout { for c in 0..s.cin { for _tap in 0..t {
                let idx = wt.len();
                let v = match (kind(c), c % 4) {
                    (0, 1) | (2, 1) | (2, 3) => wt[idx - t] ^ 0x8000,
                    (0, 2) | (0, 3) | (1, 1) | (1, 2) | (1, 3) => if r.bool() { 0 } else { 0x8000 },
                    (1, 0) => val(&mut r, -14),
                    _ => { let e = r.i32(-3..4); val(&mut r, e) }
                };
                wt.push(v);
            } } }
            let bias = if r.bool() { Some((0..s.cout).map(|_| { let e = r.i32(-10..2); val(&mut r, e) }).collect()) } else { None };
            Data { inp, wt, bias }
        }
        // zero-mean data with half of the input -0 (780M: a -0 product adds -g) and bias -0
        Cls::NegZero => {
            let mut r = fastrand::Rng::with_seed(seed);
            let inp = (0..s.cin * s.h * s.w).map(|_| if r.bool() { 0x8000 } else { f16_bits(2.0 * r.f64() - 1.0) }).collect();
            let wt = (0..s.cout * s.cin * s.taps()).map(|_| f16_bits(2.0 * r.f64() - 1.0)).collect();
            Data { inp, wt, bias: Some(vec![0x8000; s.cout]) }
        }
    }
}

/// Cases for `dev` until `n` of them have a finite fp16 output (the precondition of Theorem 3), so
/// `n` cases are checked against both bounds. Case i is seeded by i alone, so the first draws do not
/// depend on `n`; the cases with y = inf are drawn as well, counted, and replaced by further indices.
/// The classes rotate; K: 2^lk products with lk uniform in 0..=13, and lk in 14..=16 for one case in 256.
pub fn check(dev: Dev, n: usize, seed: u64) -> (Stats, Vec<(String, Stats)>) {
    let (model, v) = match dev { Dev::Rdna3 => (fitted::rdna3(), AMD), Dev::Xe2 => (fitted::xe2(), XE2) };
    type Row = (f64, f64, usize, Option<String>, Option<String>);
    let case = |i: usize| -> (usize, bool, Option<Row>) {
        let cs = seed.wrapping_mul(0x9E3779B97F4A7C15).wrapping_add(i as u64);
        let mut r = fastrand::Rng::with_seed(cs);
        let ci = i % CLASSES.len();
        let lk = if r.u32(0..256) == 0 { r.u32(14..17) } else { r.u32(0..14) };
        let s = rand_shape(&mut r, dev, lk);
        let d = gen_case(&s, CLASSES[ci], cs);
        let kp = s.kpad(&v);
        let (m, nn) = (r.usize(0..s.m()), r.usize(0..s.cout));
        let a = a_row(&s, &d, kp, m); let b = b_col(&s, &d, kp, nn);
        let bias = d.bias_at(nn);
        let acc = emulate_acc(&model, &v, &a, &b);
        let y = epilogue(acc, bias);
        let bd = Bound::new(dev, &a, &b, bias);
        let ex0 = exact48(&a, &b, 0);
        let ex = exact48(&a, &b, bias);
        // |acc - sum| exactly: acc as a W, the sum as a W
        let accw = match decode(acc, F32, false) { Op::Fin { .. } => Some(decode(acc, F32, false).val()), _ => None };
        let Some(accw) = accw else { return (ci, true, None) };
        let ea = accw.sub(&w_from_units48(ex0)).abs().to_f64_approx();
        if y & 0x7c00 == 0x7c00 { return (ci, true, None); } // y = inf: outside Theorem 3's precondition
        let eo = err48(y, ex).unsigned_abs() as f64 * P48;
        let (ra, ro) = (ea / bd.acc.max(f64::MIN_POSITIVE), eo / bd.out);
        let desc = (ra > 0.25 || ro > 0.98 || ea > bd.acc || eo > bd.out).then(|| format!("{} | {} | K' {kp} | m {m} n {nn} | acc {:08x} y {:04x} | |acc-sum| {ea:.6e} acc bound {:.6e} | |y-y*| {eo:.6e} out bound {:.6e} | S {:.6e} S_sub {:.6e} M {:.6e} |y*| {:.6e}",
            CLASSES[ci].name(), s.label(), acc, y, bd.acc, bd.out, bd.s, bd.s_sub, bd.m, bd.y_abs));
        let viol = if ea > bd.acc || eo > bd.out { desc.clone() } else { None };
        (ci, false, Some((ra, ro, kp, viol, desc)))
    };
    let mut per: Vec<(usize, bool, Option<Row>)> = par_map(n, &case);
    loop {
        let checked = per.iter().filter(|x| !x.1).count();
        if checked >= n { break; }
        let (start, more) = (per.len(), n - checked);
        per.extend(par_map(more, |j| case(start + j)));
    }
    let mut tot = Stats::default();
    let mut by: Vec<Stats> = vec![Stats::default(); CLASSES.len()];
    for (ci, ovf, x) in per {
        for st in [&mut tot, &mut by[ci]] {
            st.cases += 1;
            if ovf { st.overflow += 1; continue; }
            let (ra, ro, kp, viol, desc) = x.clone().unwrap();
            if ra > 1.0 { st.viol_acc += 1; }
            if ro > 1.0 { st.viol_out += 1; }
            if ra > st.max_acc { st.max_acc = ra; st.worst_acc = desc.clone(); }
            if ro > st.max_out { st.max_out = ro; st.worst_out = desc.clone(); }
            st.kmax = st.kmax.max(kp); st.ksum += kp;
            if st.first_viol.is_none() { st.first_viol = viol; }
        }
    }
    (tot, CLASSES.iter().map(|c| c.name()).zip(by).collect())
}

pub fn report(dev: Dev, n: usize, seed: u64) -> Stats {
    let t0 = std::time::Instant::now();
    let (tot, by) = check(dev, n, seed);
    let line = |name: &str, s: &Stats| crate::say!("{:?} | {name} | cases drawn {} | y = inf (precondition fails, replaced) {} | violations acc {} out {} | max |acc-sum|/bound {:.4} | max |y-y*|/bound {:.4} | K' max {} mean {:.0}",
        dev, s.cases, s.overflow, s.viol_acc, s.viol_out, s.max_acc, s.max_out, s.kmax, s.ksum as f64 / (s.cases - s.overflow).max(1) as f64);
    for (name, s) in &by { line(name, s); }
    line("all", &tot);
    for (name, s) in by.iter().chain([("all".to_string(), tot.clone())].iter()) {
        if let Some(w) = &s.worst_acc { crate::say!("{:?} | {name} | largest |acc-sum|/bound ({:.6}): {w}", dev, s.max_acc); }
        if let Some(w) = &s.worst_out { crate::say!("{:?} | {name} | largest |y-y*|/bound ({:.6}): {w}", dev, s.max_out); }
    }
    if let Some(v) = &tot.first_viol { crate::say!("first violation: {v}"); }
    crate::say!("# {:?}: {:.1} s", dev, t0.elapsed().as_secs_f64());
    tot
}

#[cfg(test)]
mod tests {
    use super::*;
    /// The property test of done-criterion 3: 10^6 checked cases (finite output) per device model
    /// in release builds (10^4 in debug builds), zero violations.
    #[test]
    fn bound_holds() {
        let n = if cfg!(debug_assertions) { 10_000 } else { 1_000_000 };
        for dev in [Dev::Rdna3, Dev::Xe2] {
            let (t, _) = check(dev, n, 20261215);
            assert_eq!((t.viol_acc, t.viol_out), (0, 0), "{dev:?}: {:?}", t.first_viol);
            assert_eq!(t.cases - t.overflow, n);
        }
    }

    /// Random fp16 operand with exponent e (field), random sign, random significand.
    fn val(r: &mut fastrand::Rng, e: i32) -> u16 { f16_bits((if r.bool() { -1.0 } else { 1.0 }) * 2f64.powi(e) * (1.0 + r.u32(0..1024) as f64 / 1024.0)) }
    fn rand_c(r: &mut fastrand::Rng) -> u32 {
        if r.u32(0..4) == 0 { return if r.bool() { 0 } else { 0x8000_0000 }; }
        f32_bits(if r.bool() { -1.0 } else { 1.0 } * 2f64.powi(r.i32(-20..30)) * (1.0 + r.u32(0..(1 << 23)) as f64 / (1u64 << 23) as f64))
    }
    /// |out - exact| as f64, for out an fp32 pattern and exact a W.
    fn err(out: u32, exact: &crate::wide::W) -> f64 { decode(out, F32, false).val().sub(exact).abs().to_f64_approx() }

    /// The step lemma of Theorem 2 (B580), one coopMatMulAdd step of 16 products on its own, with
    /// groups that sum to exactly 0 (the model then drops the carried exponent, so the cut
    /// exponents of a step are not monotone) and tiny groups after large ones, among random ones:
    ///   |RNE32(.) result - (c + sum)| <= (19/8) u w + u |result|,  w = largest 2^(ea+eb) over
    /// the products whose factors are both nonzero normal, and the result is finite.
    /// The first case is the witness (1,-1,0,0) then (2^-28,0,0,0) with exponents 0 and -28.
    #[test]
    fn xe2_step_lemma_nonmonotone_exponents() {
        let m = fitted::xe2();
        let h = f16_bits;
        let (mut a, mut b) = (vec![0u16; 16], vec![0u16; 16]);
        a[0] = h(1.0); b[0] = h(1.0); a[1] = h(-1.0); b[1] = h(1.0);
        a[4] = h(2f64.powi(-14)); b[4] = h(2f64.powi(-14));
        let out = m.eval(&a, &b, 0, F32, 16);
        assert_eq!(out, f32_bits(2f64.powi(-28)), "witness");
        let mut r = fastrand::Rng::with_seed(7);
        let n = if cfg!(debug_assertions) { 20_000 } else { 1_000_000 };
        let (mut worst, mut zero_drop) = (0f64, 0usize);
        for _ in 0..n {
            let (mut a, mut b) = (vec![0u16; 16], vec![0u16; 16]);
            for g in 0..4 {
                let k = 4 * g;
                match r.u32(0..5) {
                    0 => { let e = r.i32(-14..16); a[k] = val(&mut r, e); b[k] = val(&mut r, 0); a[k + 1] = a[k]; b[k + 1] = b[k] ^ 0x8000; }
                    1 => { a[k] = val(&mut r, -14); b[k] = val(&mut r, -14); }
                    2 => for j in 0..4 { let (e1, e2) = (r.i32(-14..16), r.i32(-14..16)); a[k + j] = val(&mut r, e1); b[k + j] = val(&mut r, e2); },
                    3 => for j in 0..4 { if r.bool() { let e = r.i32(-14..3); a[k + j] = val(&mut r, e); b[k + j] = val(&mut r, e); } },
                    _ => { let (e1, e2) = (r.i32(-14..16), r.i32(-14..16)); a[k] = val(&mut r, e1); b[k] = val(&mut r, e2); a[k + 2] = a[k]; b[k + 2] = b[k] ^ 0x8000; a[k + 3] = val(&mut r, -14); b[k + 3] = val(&mut r, 0); }
                }
                if r.u32(0..8) == 0 { let j = r.usize(0..4); a[k + j] = r.u32(1..1024) as u16; } // a subnormal factor (flushed)
            }
            let c = rand_c(&mut r);
            let out = m.eval(&a, &b, c, F32, 16);
            if out & 0x7f80_0000 == 0x7f80_0000 { continue; }
            // the kept products only: the model flushes the subnormal factors
            let (fa, fb): (Vec<u16>, Vec<u16>) = a.iter().zip(&b).map(|(&x, &y)| if is_sub16(x) || is_sub16(y) { (0, 0) } else { (x, y) }).unzip();
            let (ex, _) = exact(&fa, &fb, c, F32).ok().expect("finite");
            let mut w = 0f64;
            for (&x, &y) in fa.iter().zip(&fb) { if x & 0x7fff != 0 && y & 0x7fff != 0 { w = w.max(2f64.powi(fexp16(x) + fexp16(y))); } }
            let e = err(out, &ex);
            let bound = 19.0 / 8.0 * U32 * w + U32 * decode(out, F32, false).val().to_f64_approx().abs();
            assert!(e <= bound, "step violates: err {e:e} bound {bound:e} a {a:04x?} b {b:04x?} c {c:08x}");
            worst = worst.max(if bound > 0.0 { e / bound } else { 0.0 });
            // a group with nonzero kept products whose exact sum is 0
            if (0..4).any(|g| { let (ga, gb) = (&fa[4 * g..4 * g + 4], &fb[4 * g..4 * g + 4]);
                ga.iter().zip(gb).any(|(&x, &y)| x & 0x7fff != 0 && y & 0x7fff != 0) && exact(ga, gb, 0, F32).ok().is_some_and(|(e, _)| e.is_zero()) }) { zero_drop += 1; }
        }
        assert!(zero_drop > n / 4, "too few zero-sum groups: {zero_drop}");
        eprintln!("xe2 step lemma: {n} steps, worst err/bound {worst:.4}, steps with a zero-sum group {zero_drop}");
    }

    /// The pair lemma (1) of Theorem 1 (780M), one fused pair on its own with a random
    /// accumulator: |s' - (s + pi)| <= 3 u w + (u/2)|s| + u|s'| (s' finite), subnormal factors kept.
    #[test]
    fn rdna3_pair_lemma() {
        let m = fitted::rdna3();
        let mut r = fastrand::Rng::with_seed(11);
        let n = if cfg!(debug_assertions) { 20_000 } else { 1_000_000 };
        let mut worst = 0f64;
        for _ in 0..n {
            let mut a = [0u16; 2]; let mut b = [0u16; 2];
            for j in 0..2 {
                match r.u32(0..6) {
                    0 => {}
                    1 => { a[j] = r.u32(1..1024) as u16 | if r.bool() { 0x8000 } else { 0 }; b[j] = { let e = r.i32(-14..16); val(&mut r, e) }; }
                    _ => { let (e1, e2) = (r.i32(-14..16), r.i32(-14..16)); a[j] = val(&mut r, e1); b[j] = val(&mut r, e2); }
                }
            }
            if r.u32(0..5) == 0 { a[1] = a[0]; b[1] = b[0] ^ 0x8000; }
            let c = rand_c(&mut r);
            let out = m.eval(&a, &b, c, F32, 2);
            if out & 0x7f80_0000 == 0x7f80_0000 { continue; }
            let (ex, _) = exact(&a, &b, c, F32).ok().expect("finite");
            let mut w = 0f64;
            for j in 0..2 { if a[j] & 0x7fff != 0 && b[j] & 0x7fff != 0 { w = w.max(2f64.powi(fexp16(a[j]) + fexp16(b[j]))); } }
            let e = err(out, &ex);
            let bound = 3.0 * U32 * w + U32 / 2.0 * to_f64(c, F32).abs() + U32 * to_f64(out, F32).abs();
            assert!(e <= bound, "pair violates: err {e:e} bound {bound:e} a {a:04x?} b {b:04x?} c {c:08x}");
            worst = worst.max(if bound > 0.0 { e / bound } else { 0.0 });
        }
        eprintln!("rdna3 pair lemma: {n} pairs, worst err/bound {worst:.4}");
    }

    /// Section 5.0 of FINDINGS-item4.md: with rounding the 780M accumulator can exceed
    /// K' * 65504^2 (32,832 products, all 65504 * 65504; the fp16 output would overflow, which
    /// is why the proofs use finiteness of the accumulator and not that ceiling).
    #[test]
    fn rdna3_accumulator_exceeds_naive_ceiling() {
        let m = fitted::rdna3();
        let kp = 32_832usize;
        let (a, b) = (vec![0x7bffu16; kp], vec![0x7bffu16; kp]);
        let out = m.eval(&a, &b, 0, F32, 2);
        let acc = to_f64(out, F32);
        let ceiling = kp as f64 * 65504f64 * 65504f64;
        eprintln!("rdna3: acc {acc:.0} naive ceiling {ceiling:.0}");
        assert!(acc.is_finite() && acc > ceiling);
        // fp32 infinity persists through the fitted models with finite fp16 inputs
        let (a, b) = (vec![0x7bffu16, 0xfbff, 0x3c00, 0, 0x3c00, 0x3c00, 0x8000, 0x3c00], vec![0x3c00u16, 0x3c00, 0xbc00, 0, 0x3c00, 0xfbff, 0x3c00, 0x3c00]);
        for (m, kstep) in [(fitted::rdna3(), 2usize), (fitted::xe2(), 16)] {
            let (mut a, mut b) = (a.clone(), b.clone()); a.resize(16, 0); b.resize(16, 0);
            for inf in [0x7f800000u32, 0xff800000] { assert_eq!(m.eval(&a, &b, inf, F32, kstep), inf, "{}", m.name); }
            // two steps in a row: the first overflows nothing, the second starts from inf
            let (a2, b2) = ([a.clone(), a.clone()].concat(), [b.clone(), b.clone()].concat());
            assert_eq!(m.eval(&a2, &b2, 0x7f800000, F32, kstep), 0x7f800000, "{}", m.name);
        }
    }
}
