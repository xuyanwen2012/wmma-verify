//! Candidate and fitted models, by name. The fitted parameters come from the probe results
//! recorded in docs/FINDINGS-item2.md; `base` is the starting point (NVIDIA Ada-like T-FDPA).
use crate::model::*;

pub fn base() -> Model {
    Model { name: "base", l: 16, f: 24, trunc: Trunc::RZ, renorm: false, zero_in_emax: false,
        c_mode: CMode::First, inter: Some((F32, Round::RZ)), s_group_exp: false, final_f: None, out32: Round::RZ, out16: Round::RNE, via32: true,
        ftz_in: false, ftz_c: false, ftz_out: false, zero_sign: ZeroSign::Ieee, nan32: 0x7fc00000, nan16: 0x7e00, c_eadj: 0, ones: None, nan_prod: None, special_per_group: true }
}
/// NVIDIA Ada (MMA-Sim Table III): T-FDPA L = 8, F = 24, RZ to fp32; RNE to fp16. Literature only.
pub fn ada() -> Model { Model { name: "ada-lit", l: 8, ..base() } }

pub fn by_name(name: &str) -> Option<Model> {
    all().into_iter().find(|m| m.name == name)
}
/// Arc B580 (Xe2), Mesa ANV: fitted from probes 2-7 (docs/FINDINGS-item2.md).
pub fn xe2() -> Model {
    Model { name: "xe2", l: 4, f: 27, trunc: Trunc::Floor, renorm: false, zero_in_emax: false,
        c_mode: CMode::Last, inter: None, s_group_exp: true, final_f: None, out32: Round::RNE, out16: Round::RNE, via32: false,
        ftz_in: true, ftz_c: true, ftz_out: true, zero_sign: ZeroSign::AlwaysPos, nan32: 0xffc00000, nan16: 0xfe00, c_eadj: 0, ones: None, nan_prod: None, special_per_group: false }
}
/// Radeon 780M (RDNA3), Mesa RADV: fitted from probes 2-7 and targeted case files
/// (docs/FINDINGS-item2.md). Pairs of products are fused with the accumulator (C first) and
/// rounded to the accumulator format after every pair.
pub fn rdna3() -> Model {
    Model { name: "rdna3", l: 2, f: 24, trunc: Trunc::RZ, renorm: false, zero_in_emax: false,
        c_mode: CMode::First, inter: Some((F32, Round::RNE)), s_group_exp: false, final_f: None, out32: Round::RNE, out16: Round::RNE, via32: false,
        ftz_in: false, ftz_c: true, ftz_out: false, zero_sign: ZeroSign::PosAll, nan32: 0xffc00000, nan16: 0xfe00, c_eadj: -2, ones: Some((-1, 2)), nan_prod: Some((0xffc00a3d, 0xfe3d)), special_per_group: true }
}
/// The same datapath with the fp16 accumulator: rounded to fp16 (RNE) after every pair;
/// fp16 subnormal C kept (fp32 subnormal C is flushed).
pub fn rdna3_h() -> Model { Model { name: "rdna3-f16acc", inter: Some((F16, Round::RNE)), ftz_c: false, ..rdna3() } }
pub fn all() -> Vec<Model> { vec![base(), ada(), xe2(), Model { name: "xe2-via32", via32: true, ..xe2() }, rdna3(), rdna3_h()] }
/// The model used by probe 8 when --model is not given.
pub fn default_for(vendor: u32, acc16: bool) -> Model {
    match vendor { 0x8086 => xe2(), 0x1002 => if acc16 { rdna3_h() } else { rdna3() }, _ => base() }
}

#[cfg(test)]
mod tests {
    use super::*;
    /// d for c and products p_k = a[k] * b[k] (k < 16), one 16-deep step.
    fn d(m: &Model, c: u32, prods: &[(usize, u16, u16)], out: Fmt) -> u32 {
        let (mut a, mut b) = (vec![0u16; 16], vec![0u16; 16]);
        for &(k, x, y) in prods { a[k] = x; b[k] = y; }
        m.eval(&a, &b, c, out, 16)
    }
    /// Device outputs saved in probes/results/780m/2026-12-15/p5.txt and p7.txt.
    #[test]
    fn rdna3_reproduces_saved_rows() {
        let (m, h) = (rdna3(), rdna3_h());
        assert_eq!(d(&m, 0x3f800000, &[(0, 0xbc00, 0x3c00)], F32), 0xb3800000); // 1 - 1 = -2^-24
        assert_eq!(d(&m, 0xbf800000, &[(0, 0x3c00, 0x3c00)], F32), 0x34000000); // -1 + 1 = +2^-23
        assert_eq!(d(&m, 0x00000000, &[(0, 0x3c00, 0x3c00), (1, 0xbc00, 0x3c00)], F32), 0xb3800000);
        assert_eq!(d(&m, 0x80000000, &[(0, 0x3c00, 0x3c00), (1, 0xbc00, 0x3c00)], F32), 0x33800000);
        let big: Vec<(usize, u16, u16)> = (0..16).map(|k| (k, 0x7bff, 0x7bff)).collect();
        assert_eq!(d(&m, 0, &big, F32), 0x517fc002); // 16 x 65504^2, 8 roundings
        assert_eq!(d(&h, 0x3c00, &[(0, 0x7800, 0x7800), (1, 0xf800, 0x7800)], F16), 0xd400); // 1 + 2^30 - 2^30 = -64
        assert_eq!(d(&m, 0x00000001, &[], F32), 0); // fp32 subnormal C flushed
        assert_eq!(d(&h, 0x0001, &[], F16), 0x0001); // fp16 subnormal C kept
    }
    /// Device outputs saved in probes/results/b580/2026-12-15/p5.txt and p7.txt.
    #[test]
    fn xe2_reproduces_saved_rows() {
        let m = xe2();
        assert_eq!(d(&m, 0x3f800000, &[(0, 0xbc00, 0x3c00)], F32), 0);
        assert_eq!(d(&m, 0x3c00, &[(0, 0x7800, 0x7800), (1, 0xf800, 0x7800)], F16), 0x3c00);
        assert_eq!(d(&m, 0, &[(0, 0x0001, 0x3c00)], F32), 0); // fp16 subnormal input flushed
    }
    /// The C-placement and running-sum ablations of the 780M model change only the finite
    /// arithmetic: the per-group NaN rule stays (p7 rows: NaN product input, inf x 0, C NaN).
    #[test]
    fn rdna3_ablations_keep_special_values() {
        for v in [Model { c_mode: CMode::Last, ..rdna3() }, Model { inter: None, ..rdna3() }] {
            assert_eq!(d(&v, 0x3f800000, &[(0, 0x7e01, 0x3c00)], F32), 0xffc00a3d);
            assert_eq!(d(&v, 0x3f800000, &[(0, 0x7c00, 0x0000)], F32), 0xffc00000);
            assert_eq!(d(&v, 0x7f800001, &[(0, 0x3c00, 0x3c00)], F32), 0x7fc00001);
        }
    }
    /// A pair without a nonzero product returns a normal fp32 C unchanged, even with -0
    /// products (-g each) or a negative C (+2g): |offset| <= ulp(C)/4 (FINDINGS, subnormal note).
    #[test]
    fn rdna3_c_only_pairs_return_c() {
        let m = rdna3();
        let negz: Vec<(usize, u16, u16)> = (0..16).map(|k| (k, 0x8000, 0x3c00)).collect();
        for c in [0x00800000u32, 0x80800000, 0x3f800000, 0xbf800000, 0x00ffffff, 0x7f7fffff, 0xff7fffff] {
            assert_eq!(d(&m, c, &negz, F32), c, "c={c:08x} with -0 products");
            assert_eq!(d(&m, c, &[], F32), c, "c={c:08x} with +0 products");
        }
    }
    /// The 780M C-last ablation: C is added once, exactly, after the pairs, with no group
    /// offsets; the pairs sum the products alone at first, and later pairs treat their running
    /// sum as the accumulator (c_eadj alignment, +2g when negative).
    #[test]
    fn rdna3_c_last_ablation_finite() {
        let v = Model { c_mode: CMode::Last, ..rdna3() };
        // all products +0, C = -1: nothing to offset, d = C
        assert_eq!(d(&v, 0xbf800000, &[], F32), 0xbf800000);
        assert_eq!(d(&rdna3(), 0xbf800000, &[], F32), 0xbf800000);
        // pair 0: p0 = -1 alone, -1 - g (g = 2^-24) rounds (tie, even) to -1;
        // pair 1: running sum -1 is the accumulator (+2g, g = 2^(10-24)), p2 = 2^10:
        // 1023 + 2^-13 exactly; C = +0 added last
        let r = d(&v, 0x00000000, &[(0, 0xbc00, 0x3c00), (2, 0x5000, 0x5000)], F32);
        assert_eq!(r, f32_bits(1023.0 + 2f64.powi(-13)));
        // the same with C = 0.5 added exactly at the end
        let r = d(&v, f32_bits(0.5), &[(0, 0xbc00, 0x3c00), (2, 0x5000, 0x5000)], F32);
        assert_eq!(r, f32_bits(1023.5 + 2f64.powi(-13)));
    }
}
