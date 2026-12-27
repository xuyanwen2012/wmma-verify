//! Item 4: the shipped conv2d kernel of `ref/a6ac00794b` on the CPU.
//!
//! Citations: G = `conv2d_wmma.glsl`, P = `pack_conv2d_wmma_weight.glsl`, D = `Conv2dWmma.cpp`,
//! F = `Conv2dWmmaFamily.cpp`, F.h = `Conv2dWmmaFamily.h`, all under `ref/a6ac00794b/`; the
//! generated GLSL of a variant is `ref/a6ac00794b/build/<variant>_half.glsl` (B:line, the
//! t32x64k16g42s16m8flf32au file unless stated).
//!
//! - `Shape`, `Var`, the host rules: what the host computes for a convolution (D, F).
//! - `a_row`, `b_col`: the GEMM operands as the kernel stages them, bit for bit (G:226-349,
//!   P:56-76), including the +0 the mask and the pack write for padding.
//! - `emulate`: the accumulator chain of G:456-492 (K steps, WG_TILE_K / MMA_K coopMatMulAdd
//!   per step, as `Variant.mainK` / `mmaStep` of `lean/WmmaVerify/Glue.lean`) with a fitted
//!   coopMatMulAdd model of item 2 (`fitted.rs`), then the epilogue of G:427-433 as generated
//!   (B:94-110: `round_to_f16`).
//! - `exact`: the exact conv2d value, `Bound`: the a-priori error bound of item 4
//!   (docs/FINDINGS-item4.md, Theorems 1-3).
use crate::model::*;

/// One variant row of F:53-58 (columns of F.h:61-78).
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Var {
    pub name: &'static str,
    pub mma_m: u32, pub mma_n: u32, pub mma_k: u32,
    pub tile_m: u32, pub tile_n: u32, pub tile_k: u32,
    pub sg_x: u32, pub sg_y: u32, pub sg: u32,
    pub frag: bool, pub tap_uniform: bool,
}
impl Var {
    /// F.h:75-77
    pub fn wg_size(&self) -> u32 { self.sg_x * self.sg_y * self.sg }
    /// F:166-176
    pub fn shared_bytes(&self) -> u32 {
        let a = if self.frag { self.tile_m * (self.tile_k / 8) } else { self.tile_m * ((self.tile_k + 8) / 8) };
        let b = if self.frag { self.tile_k * (self.tile_n / 8) } else { self.tile_k * ((self.tile_n + 8) / 8) };
        16 * (2 * a + 2 * b).max(self.tile_m * self.tile_n / 4)
    }
    pub fn spv(&self) -> String { format!("{}_half.spv", self.name) }
}
/// F:53-58
pub const AMD: Var = Var { name: "conv2d_wmma_t32x64k32g21s32f32a", mma_m: 16, mma_n: 16, mma_k: 16, tile_m: 32, tile_n: 64, tile_k: 32, sg_x: 2, sg_y: 1, sg: 32, frag: false, tap_uniform: false };
pub const AMDU: Var = Var { name: "conv2d_wmma_t32x64k32g21s32f32au", tap_uniform: true, ..AMD };
pub const XE2: Var = Var { name: "conv2d_wmma_t32x64k16g42s16m8flf32au", mma_m: 8, mma_n: 16, mma_k: 16, tile_m: 32, tile_n: 64, tile_k: 16, sg_x: 4, sg_y: 2, sg: 16, frag: true, tap_uniform: true };
pub fn var_by_name(n: &str) -> Option<Var> { [AMD, AMDU, XE2].into_iter().find(|v| v.name == n) }

/// A conv2d of the kind the kernel implements (batch 1, groups 1; D:72-143): NCHW sizes.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Shape {
    pub cin: usize, pub cout: usize, pub kh: usize, pub kw: usize,
    pub h: usize, pub w: usize,
    /// (h, w) as in the PyTorch lists; D:314-318 pushes stride[0], stride[1], padding[0], padding[1]
    pub stride: (usize, usize), pub pad: (usize, usize), pub dil: (usize, usize),
}
impl Shape {
    pub fn h_out(&self) -> usize { (self.h + 2 * self.pad.0 - self.dil.0 * (self.kh - 1) - 1) / self.stride.0 + 1 }
    pub fn w_out(&self) -> usize { (self.w + 2 * self.pad.1 - self.dil.1 * (self.kw - 1) - 1) / self.stride.1 + 1 }
    pub fn valid(&self) -> bool {
        self.cin >= 1 && self.cout >= 1 && self.kh >= 1 && self.kw >= 1 && self.h >= 1 && self.w >= 1
            && self.stride.0 >= 1 && self.stride.1 >= 1 && self.dil.0 >= 1 && self.dil.1 >= 1
            && self.h + 2 * self.pad.0 > self.dil.0 * (self.kh - 1) && self.w + 2 * self.pad.1 > self.dil.1 * (self.kw - 1)
    }
    /// output pixels M (G:441-442)
    pub fn m(&self) -> usize { self.h_out() * self.w_out() }
    pub fn c4(&self) -> usize { self.cin.div_ceil(4) }
    pub fn n4(&self) -> usize { self.cout.div_ceil(4) }
    pub fn taps(&self) -> usize { self.kh * self.kw }
    /// G:444
    pub fn k4(&self) -> usize { self.taps() * self.c4() }
    /// the GEMM K of the rules (F.h:90-92) = the number of products of one output element
    pub fn k(&self) -> usize { self.cin * self.kh * self.kw }
    /// F:183-190
    pub fn packed_k4(&self, v: &Var) -> usize { let st = v.tile_k as usize / 4; self.k4().div_ceil(st) * st }
    /// num_k_steps (G:454)
    pub fn nk(&self, v: &Var) -> usize { (4 * self.k4()).div_ceil(v.tile_k as usize) }
    /// K' = num_k_steps * WG_TILE_K: the products the K loop performs per output element
    pub fn kpad(&self, v: &Var) -> usize { self.nk(v) * v.tile_k as usize }
    /// F.h:99-101
    pub fn pointwise(&self) -> bool { self.kh == 1 && self.kw == 1 && self.stride == (1, 1) && self.pad == (0, 0) }
    pub fn label(&self) -> String {
        format!("in {}x{}x{} out {}x{}x{} k {}x{} s {},{} p {},{} d {},{}", self.cin, self.h, self.w, self.cout, self.h_out(), self.w_out(),
            self.kh, self.kw, self.stride.0, self.stride.1, self.pad.0, self.pad.1, self.dil.0, self.dil.1)
    }
}

/// F:192-207
pub fn wg_count(v: &Var, cout: usize, m: usize, max_y: u32) -> [u32; 3] {
    let n_tiles = cout.div_ceil(v.tile_n as usize) as i64;
    let m_tiles = m.div_ceil(v.tile_m as usize) as i64;
    let y = m_tiles.min(max_y as i64).max(1);
    let z = (m_tiles + y - 1) / y;
    [n_tiles.min(u32::MAX as i64) as u32, y as u32, z.min(u32::MAX as i64) as u32]
}

/// The shape and dispatch checks of `conv2d_wmma_variant_fits` (F:209-252) that do not depend on
/// the device key (the device-key checks, F:213-226, hold on both devices by construction:
/// each runs only its own variants, with the subgroup size and coopmat shape it reports).
pub fn variant_fits_shape(v: &Var, s: &Shape, max_count: [u32; 3], max_buffer: u64) -> Result<(), String> {
    if v.tap_uniform && s.cin % v.tile_k as usize != 0 { return Err(format!("TAP_UNIFORM needs in_channels % {} == 0 (F:231)", v.tile_k)); }
    let int32_max = i32::MAX as i64;
    let n4 = s.n4() as i64; let pk4 = s.packed_k4(v) as i64;
    if pk4 > int32_max / 16 / n4 || s.m() as i64 > int32_max || (pk4 * n4) as u64 * 32 > max_buffer { return Err("index/buffer bound (F:236-241)".into()); }
    if n4 > max_count[0] as i64 || pk4 > max_count[1] as i64 { return Err("prepack dispatch (F:243-245)".into()); }
    let wc = wg_count(v, s.cout, s.m(), max_count[1]);
    if wc[0] > max_count[0] || wc[2] > max_count[2] { return Err("wg count (F:246-249)".into()); }
    Ok(())
}

/// A row of F:67-93 (F.h:128-139).
#[derive(Clone, Copy, Debug)]
pub struct Rule { pub pointwise: bool, pub k: (i64, i64), pub n: (i64, i64), pub m: (i64, i64), pub div: i64, pub dil1: bool, pub var: &'static str }
const NOMAX: i64 = i64::MAX;
/// F:67-74
pub const AMD_RULES: [Rule; 4] = [
    Rule { pointwise: true, k: (32, 3072), n: (24, 1536), m: (0, 1536), div: 32, dil1: false, var: "conv2d_wmma_t32x64k32g21s32f32au" },
    Rule { pointwise: true, k: (32, 3072), n: (24, 768), m: (0, 1024), div: 1, dil1: false, var: "conv2d_wmma_t32x64k32g21s32f32a" },
    Rule { pointwise: false, k: (128, 12288), n: (48, 1536), m: (24, 65536), div: 32, dil1: false, var: "conv2d_wmma_t32x64k32g21s32f32au" },
    Rule { pointwise: false, k: (128, 1536), n: (64, 256), m: (512, 16384), div: 1, dil1: false, var: "conv2d_wmma_t32x64k32g21s32f32a" },
];
/// F:76-82
pub const XE2_RULES: [Rule; 2] = [
    Rule { pointwise: false, k: (64, 24576), n: (32, 3072), m: (24, 65536), div: 16, dil1: false, var: "conv2d_wmma_t32x64k16g42s16m8flf32au" },
    Rule { pointwise: true, k: (32, 3072), n: (24, 3072), m: (0, 6144), div: 16, dil1: false, var: "conv2d_wmma_t32x64k16g42s16m8flf32au" },
];
const _: i64 = NOMAX;
/// F:95-103
pub fn rule_matches(r: &Rule, s: &Shape) -> bool {
    let (k, n, m) = (s.k() as i64, s.cout as i64, s.m() as i64);
    r.pointwise == s.pointwise() && k >= r.k.0 && k < r.k.1 && n >= r.n.0 && n < r.n.1 && m >= r.m.0 && m < r.m.1
        && (s.cin as i64) % r.div == 0 && (!r.dil1 || s.dil == (1, 1))
}
/// `select_conv2d_wmma_variant` (F:268-284) over the transcribed rules: the first matching rule
/// whose variant fits. Winograd routing (D:381-398) is not modelled.
pub fn select(rules: &[Rule], s: &Shape, max_count: [u32; 3], max_buffer: u64) -> Option<(usize, Var)> {
    rules.iter().enumerate().find_map(|(i, r)| {
        if !rule_matches(r, s) { return None; }
        let v = var_by_name(r.var)?;
        variant_fits_shape(&v, s, max_count, max_buffer).ok().map(|_| (i, v))
    })
}

/// The data of one convolution, fp16 bit patterns: input NCHW (c, y, x), weight
/// [C_out][C_in][K_h][K_w] (the serialized layout P:56-62 reads), optional bias [C_out].
#[derive(Clone, Debug)]
pub struct Data { pub inp: Vec<u16>, pub wt: Vec<u16>, pub bias: Option<Vec<u16>> }
impl Data {
    pub fn inp_at(&self, s: &Shape, c: usize, y: usize, x: usize) -> u16 { self.inp[(c * s.h + y) * s.w + x] }
    pub fn wt_at(&self, s: &Shape, n: usize, c: usize, tap: usize) -> u16 { self.wt[(n * s.cin + c) * s.taps() + tap] }
    pub fn bias_at(&self, n: usize) -> u16 { match &self.bias { Some(b) if n < b.len() => b[n], _ => 0 } }
}

/// Row m (an output pixel, m < M) of the A operand over the padded K axis, as store_ab leaves
/// it in shared memory: gathered element k (k / 4 = tap * C4 + c4, channel 4 * c4 + k % 4;
/// G:15-19) of the input at the tap position (G:239-241, G:258-262), or +0 (0x0000, the AND
/// with the mask of G:263-269 / G:299-306 applied in G:339-340) outside the input, in
/// channels >= in_channels and past the last tap. Both paths (TAP_UNIFORM or not) give this
/// row for every shape the variant accepts (Gather.lean C1/C2).
pub fn a_row(s: &Shape, d: &Data, kpad: usize, m: usize) -> Vec<u16> {
    let (wo, c4n) = (s.w_out(), s.c4());
    let (ox, oy) = ((m % wo) as i64, (m / wo) as i64);
    let (bx, by) = (ox * s.stride.1 as i64 - s.pad.1 as i64, oy * s.stride.0 as i64 - s.pad.0 as i64);
    (0..kpad).map(|k| {
        let k4 = k / 4; let tap = k4 / c4n; let c4 = k4 - tap * c4n; let ch = 4 * c4 + k % 4;
        if tap >= s.taps() || ch >= s.cin { return 0; }
        let ty = tap / s.kw; let tx = tap - ty * s.kw;
        let (x, y) = (bx + (tx * s.dil.1) as i64, by + (ty * s.dil.0) as i64);
        if x < 0 || y < 0 || x >= s.w as i64 || y >= s.h as i64 { return 0; }
        d.inp_at(s, ch, y as usize, x as usize)
    }).collect()
}

/// Column n (an output channel, n < 4 * N4) of the B operand over the padded K axis: lane
/// n % 4 of the packed f16vec4 that fetch_w (G:276-279) reads for k, written by the pack
/// shader (P:63-76): weight (n, 4 * c4 + k % 4, tap) or T(0) = +0 for n >= C_out, channel >=
/// C_in or tap >= K_h * K_w (P:56-60). Weights.lean D2 `fetchW_reads`.
pub fn b_col(s: &Shape, d: &Data, kpad: usize, n: usize) -> Vec<u16> {
    let c4n = s.c4();
    (0..kpad).map(|k| {
        let k4 = k / 4; let tap = k4 / c4n; let c4 = k4 - tap * c4n; let ci = 4 * c4 + k % 4;
        if n >= s.cout || ci >= s.cin || tap >= s.taps() { 0 } else { d.wt_at(s, n, ci, tap) }
    }).collect()
}

/// The fp32 accumulator of one output element after the K loop (G:456-492): result starts at
/// 0.0 (G:458-463); K step `step` runs mma_step (G:351-381), WG_TILE_K / MMA_K chained
/// coopMatMulAdd on the MMA_K-wide slices of the step, in order (Glue.lean `mainK`, `mmaStep`).
/// `model` is one coopMatMulAdd of MMA_K = 16 products (fitted.rs).
pub fn emulate_acc(model: &Model, v: &Var, a: &[u16], b: &[u16]) -> u32 {
    let (tk, mk) = (v.tile_k as usize, v.mma_k as usize);
    assert_eq!(a.len() % tk, 0);
    let mut acc = 0u32;
    for step in 0..a.len() / tk {
        for kk in 0..tk / mk {
            let k0 = step * tk + kk * mk;
            acc = model.eval(&a[k0..k0 + mk], &b[k0..k0 + mk], acc, F32, mk);
        }
    }
    acc
}

/// A wrong K order, for the negative controls of the bit-exact comparison (`kmatch`
/// ablations): what the emulator would compute if the kernel's MMA steps or fragment
/// elements were taken in another order.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Perm {
    Id,
    /// K steps in reverse order
    RevSteps,
    /// the WG_TILE_K / MMA_K chunks of each K step in reverse order (780M: 2 chunks; B580: 1)
    RevChunks,
    /// element k of each MMA taken as 15 - k
    Rev16,
    /// element k of each MMA taken as (k + 1) % 16 (pair / group boundaries shifted by one)
    Rot1,
    /// element k of each MMA taken as k ^ 8 (the two halves of the fragment swapped)
    Swap8,
}
pub fn emulate_acc_perm(model: &Model, v: &Var, a: &[u16], b: &[u16], perm: Perm) -> u32 {
    if perm == Perm::Id { return emulate_acc(model, v, a, b); }
    let (tk, mk) = (v.tile_k as usize, v.mma_k as usize);
    let ns = a.len() / tk; let nc = tk / mk;
    let mut acc = 0u32;
    let (mut ca, mut cb) = (vec![0u16; mk], vec![0u16; mk]);
    for st in 0..ns {
        let step = if perm == Perm::RevSteps { ns - 1 - st } else { st };
        for c in 0..nc {
            let kk = if perm == Perm::RevChunks { nc - 1 - c } else { c };
            let k0 = step * tk + kk * mk;
            for k in 0..mk {
                let src = match perm { Perm::Rev16 => mk - 1 - k, Perm::Rot1 => (k + 1) % mk, Perm::Swap8 => k ^ 8, _ => k };
                ca[k] = a[k0 + src]; cb[k] = b[k0 + src];
            }
            acc = model.eval(&ca, &cb, acc, F32, mk);
        }
    }
    acc
}

/// `round_to_f16(vec4)` of the generated GLSL (B:94-104), one lane, on IEEE fp32.
pub fn round_to_f16_glsl(v: f32) -> f32 {
    let u = v.to_bits();
    let mut r = f32::from_bits(u.wrapping_add(0xFFF).wrapping_add((u >> 13) & 1) & !0x1FFF);
    if v.abs() < 6.103515625e-5 { r = (v * 16777216.0).round_ties_even() * 5.9604644775390625e-8; }
    if r.abs() > 65504.0 { r = f32::from_bits((u & 0x8000_0000) | 0x7F80_0000); }
    if v.is_nan() { v } else { r }
}
/// fp32 -> fp16 for a value that is an fp16 value (OpFConvert after round_to_f16 is exact).
pub fn f32_to_f16_exact(v: f32) -> u16 {
    if v.is_nan() { return 0x7e00 | ((v.to_bits() >> 16) as u16 & 0x8000); }
    let o = decode(v.to_bits(), F32, false);
    let r = match o { Op::Fin { neg, .. } => round(&o.val(), neg, F16, Round::RNE, false) as u16, Op::Inf(n) => F16.inf(n) as u16, Op::NaN => unreachable!() };
    debug_assert!(to_f64(r as u32, F16) == v as f64 || v.is_infinite());
    r
}
/// The output texel lane of drain (G:427-433) with no activation, residual or scale:
/// v = f16(round_to_f16(acc + bias)) (one fp32 addition, IEEE RNE); the epilogue is the
/// identity (spec constants has_activation = has_residual = has_scale = false), and
/// imageStore's round_to_f16 (B:105) and the rgba16f store are exact on an fp16 value.
pub fn epilogue(acc: u32, bias: u16) -> u16 {
    let b = to_f64(bias as u32, F16) as f32; // exact: every fp16 value is an fp32 value
    let t = f32::from_bits(acc) + b;
    let v = f32_to_f16_exact(round_to_f16_glsl(t));
    let w = f32_to_f16_exact(round_to_f16_glsl(to_f64(v as u32, F16) as f32));
    debug_assert_eq!(v, w);
    w
}

/// The epilogue without the fp32 addition: RNE16 of the exact acc + bias (ablation only).
pub fn epilogue_exact(acc: u32, bias: u16) -> u16 {
    let w = decode(acc, F32, false).val().add(&decode(bias as u32, F16, false).val());
    round(&w, false, F16, Round::RNE, false) as u16
}
/// Value of an fp16 bit pattern in units of 2^-24 (exact).
pub fn f16_units(bits: u16) -> i64 {
    let e = ((bits >> 10) & 0x1f) as i64; let f = (bits & 0x3ff) as i64;
    assert!(e != 31, "inf/NaN");
    let m = if e == 0 { f } else { (1024 + f) << (e - 1) };
    if bits & 0x8000 != 0 { -m } else { m }
}
pub fn is_sub16(bits: u16) -> bool { bits & 0x7c00 == 0 && bits & 0x3ff != 0 }
/// Field exponent of a nonzero finite fp16 (subnormals: -14).
pub fn fexp16(bits: u16) -> i32 { let e = ((bits >> 10) & 0x1f) as i32; if e == 0 { -14 } else { e - 15 } }

/// Exact sum_i a_i b_i + bias in units of 2^-48 (products of fp16 values are multiples of
/// 2^-48 below 2^32, so i128 holds any K below 2^90).
pub fn exact48(a: &[u16], b: &[u16], bias: u16) -> i128 {
    let mut s: i128 = 0;
    for (&x, &y) in a.iter().zip(b) { s += f16_units(x) as i128 * f16_units(y) as i128; }
    s + ((f16_units(bias) as i128) << 24)
}
pub const P48: f64 = 1.0 / (1u64 << 48) as f64;
pub fn units48_to_f64(x: i128) -> f64 { x as f64 * P48 }
/// fp16 result minus the exact value, in units of 2^-48 (y finite).
pub fn err48(y: u16, exact48: i128) -> i128 { ((f16_units(y) as i128) << 24) - exact48 }

/// The device whose model the bound is for.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Dev { Rdna3, Xe2 }

/// The data-dependent quantities of the bound for one output element (FINDINGS-item4.md,
/// "Notation"), exact in units of 2^-48, and the bound itself.
#[derive(Clone, Copy, Debug, Default)]
pub struct Bound {
    /// K': products the kernel performs (padded K)
    pub kpad: usize,
    /// S: sum |a_i b_i| over all products (true fp16 values)
    pub s: f64,
    /// S_sub: sum |a_i b_i| over products with a subnormal fp16 factor
    pub s_sub: f64,
    /// M: sum over groups (780M: pairs, B580: K = 16 steps) of the largest alignment weight
    /// w_i = 2^(ea_i + eb_i) of a product the device sees as nonzero
    pub m: f64,
    /// |y*|: the exact result (with bias)
    pub y_abs: f64,
    /// bound on |acc - sum a_i b_i| (fp32 accumulator after the K loop)
    pub acc: f64,
    /// bound on |y - y*| (the fp16 output)
    pub out: f64,
}
pub const U32: f64 = 1.0 / (1u64 << 24) as f64;
pub const U16: f64 = 1.0 / (1u64 << 11) as f64;
/// Relative guard on the f64 evaluation of the bound formula (a few roundings of 2^-53 each).
pub const GUARD: f64 = 1.0 + 1e-12;

impl Bound {
    pub fn new(dev: Dev, a: &[u16], b: &[u16], bias: u16) -> Bound {
        let kpad = a.len();
        let mut s: i128 = 0; let mut s_sub: i128 = 0; let mut m: i128 = 0;
        let glen = match dev { Dev::Rdna3 => 2, Dev::Xe2 => 16 };
        for g in 0..kpad.div_ceil(glen) {
            let mut wmax: i128 = 0;
            for i in g * glen..((g + 1) * glen).min(kpad) {
                let p = (f16_units(a[i]) as i128 * f16_units(b[i]) as i128).abs();
                if p == 0 { continue; }
                s += p;
                let sub = is_sub16(a[i]) || is_sub16(b[i]);
                if sub { s_sub += p; }
                // what the device sees: the 780M keeps fp16 subnormals, the B580 flushes them
                if dev == Dev::Xe2 && sub { continue; }
                let e = fexp16(a[i]) + fexp16(b[i]); // >= -28
                wmax = wmax.max(1i128 << (e + 48));
            }
            m += wmax;
        }
        let y = exact48(a, b, bias);
        let mut r = Bound { kpad, s: units48_to_f64(s), s_sub: units48_to_f64(s_sub), m: units48_to_f64(m), y_abs: units48_to_f64(y.abs()),
            acc: 0.0, out: 0.0 };
        r.acc = acc_bound(dev, kpad, r.s, r.s_sub, r.m);
        r.out = out_bound(r.acc, r.y_abs);
        r
    }
}
/// Theorems 1 (780M) and 2 (B580) of FINDINGS-item4.md.
pub fn acc_bound(dev: Dev, kpad: usize, s: f64, s_sub: f64, m: f64) -> f64 {
    let u = U32;
    match dev {
        Dev::Rdna3 => {
            let p = kpad.div_ceil(2) as f64;
            let g = (3.0 * p - 1.0) / 2.0 * u;
            assert!(g < 1.0);
            (g * s + 3.0 * u * m) / (1.0 - g) * GUARD
        }
        Dev::Xe2 => {
            let n = kpad.div_ceil(16) as f64;
            let g = n * u;
            assert!(g < 1.0);
            ((g * (s - s_sub) + 19.0 / 8.0 * u * m) / (1.0 - g) + s_sub) * GUARD
        }
    }
}
/// Theorem 3: the epilogue, one fp32 addition of the bias and one fp16 rounding (y finite).
pub fn out_bound(acc: f64, y_abs: f64) -> f64 {
    (acc + (U32 + U16) * (y_abs + acc) / (1.0 - U32) + 1.0 / (1u64 << 25) as f64) * GUARD
}
/// Plain fp32 sequential sum of the exact products in K order (Higham, Thm 4.4, the
/// gamma_(K-1) bound), for comparison.
pub fn seq32_acc(a: &[u16], b: &[u16]) -> f32 {
    let mut s = 0f32;
    for (&x, &y) in a.iter().zip(b) {
        let p = to_f64(x as u32, F16) * to_f64(y as u32, F16); // exact in f64
        let pf = p as f32; debug_assert_eq!(pf as f64, p); // and in f32 (22-bit significand, exponent >= -48)
        s += pf;
    }
    s
}
pub fn seq32_bound(k: usize, s: f64) -> f64 { let g = (k.saturating_sub(1)) as f64 * U32; g / (1.0 - g) * s }

/// Data classes of the item-4 runs.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Dist { Normal, Wide, Cancel, CancelX, CancelFar, CancelStep, Sub, Pos, ZeroMean }
impl Dist {
    pub fn name(&self) -> &'static str {
        match self { Dist::Normal => "normal", Dist::Wide => "wide", Dist::Cancel => "cancel", Dist::CancelX => "cancel-x", Dist::CancelFar => "cancel-far", Dist::CancelStep => "cancel-step", Dist::Sub => "subnormal",
            Dist::Pos => "U(0,1]", Dist::ZeroMean => "U[-1,1]" }
    }
}
fn gauss(r: &mut fastrand::Rng) -> f64 { let u1 = r.f64().max(1e-300); let u2 = r.f64(); (-2.0 * u1.ln()).sqrt() * (std::f64::consts::TAU * u2).cos() }
fn rand_sub(r: &mut fastrand::Rng) -> u16 { r.u16(1..1024) | if r.bool() { 0x8000 } else { 0 } }
/// Random data for `s`. Normal: N(0,1) input, N(0,1)/sqrt(K) weight. Wide: sign * 2^U[-14,3) *
/// U[1,2) for both, weight scaled by 2^-ceil(log2 sqrt K). Cancel: channels 2j and 2j+1 of the
/// input equal, weights of channel 2j+1 = -(weight of 2j) * (1 + 2^-10 * U{-2..2}), so products
/// cancel in pairs (k, k+1) of one coopMatMulAdd group; CancelX: the same with channel pairs
/// (2j+1, 2j+2), across groups. CancelFar: channel c + C_in/2 repeats the input of channel c
/// (c < C_in/2) with weight -(weight of c) * (1 + 2^-10 * U{-1..1}), magnitudes 2^U[2,6), so the
/// large products cancel across K steps and y* is small against the running accumulator (the
/// fp16 output then shows the accumulator's cut and rounding residues). CancelStep: in every
/// block of 16 channels (one MMA of a tap when C_in % 16 == 0), channels 0 and 10 are large
/// (2^U[3,6)), channels 5 and 15 repeat their input with the weight negated, the other channels
/// are small (2^-U[6,18) of large): the large products cancel inside one coopMatMulAdd, across
/// its groups, so the order and grouping inside the MMA show in the output. Sub: Normal with 4% subnormals. Every class except Pos and
/// ZeroMean also gets 2% signed zeros (+0 or -0). Pos: U(0,1], ZeroMean: U[-1,1], rounded to fp16.
pub fn gen_data(s: &Shape, dist: Dist, with_bias: bool, seed: u64) -> Data {
    let mut r = fastrand::Rng::with_seed(seed);
    let k = s.k() as f64;
    let wscale = 1.0 / k.sqrt();
    let wide = |r: &mut fastrand::Rng, sc: f64| { let e = r.i32(-14..3) as f64; let v = 2f64.powf(e) * (1.0 + r.f64()) * sc; if r.bool() { -v } else { v } };
    let wsc = 2f64.powi(-((k.sqrt().log2()).ceil() as i32));
    let zeros = !matches!(dist, Dist::Pos | Dist::ZeroMean);
    let fin = |r: &mut fastrand::Rng, v: f64| -> u16 {
        if zeros && r.f64() < 0.02 { return if r.bool() { 0x8000 } else { 0 }; }
        if dist == Dist::Sub && r.f64() < 0.04 { return rand_sub(r); }
        f16_bits(v)
    };
    let ni = s.cin * s.h * s.w; let nw = s.cout * s.cin * s.taps();
    let (inp, wt) = match dist {
        Dist::Normal | Dist::Sub => ((0..ni).map(|_| { let v = gauss(&mut r); fin(&mut r, v) }).collect(),
            (0..nw).map(|_| { let v = gauss(&mut r) * wscale; fin(&mut r, v) }).collect()),
        Dist::Wide => ((0..ni).map(|_| { let v = wide(&mut r, 1.0); fin(&mut r, v) }).collect(),
            (0..nw).map(|_| { let v = wide(&mut r, wsc); fin(&mut r, v) }).collect()),
        Dist::Pos => ((0..ni).map(|_| f16_bits(1.0 - r.f64())).collect(), (0..nw).map(|_| f16_bits(1.0 - r.f64())).collect()),
        Dist::ZeroMean => ((0..ni).map(|_| f16_bits(2.0 * r.f64() - 1.0)).collect(), (0..nw).map(|_| f16_bits(2.0 * r.f64() - 1.0)).collect()),
        Dist::CancelFar => {
            let hlf = s.cin / 2;
            let big = |r: &mut fastrand::Rng| { let v = 2f64.powf(2.0 + 4.0 * r.f64()); if r.bool() { -v } else { v } };
            let mut inp = vec![0u16; ni];
            for c in 0..s.cin { for y in 0..s.h { for x in 0..s.w {
                let i = (c * s.h + y) * s.w + x;
                inp[i] = if c >= hlf && c - hlf < hlf { inp[((c - hlf) * s.h + y) * s.w + x] } else { let v = big(&mut r); f16_bits(v) };
            } } }
            let mut wt = vec![0u16; nw];
            for n in 0..s.cout { for c in 0..s.cin { for t in 0..s.taps() {
                let i = (n * s.cin + c) * s.taps() + t;
                wt[i] = if c >= hlf && c - hlf < hlf { let w0 = to_f64(wt[(n * s.cin + c - hlf) * s.taps() + t] as u32, F16); f16_bits(-w0 * (1.0 + 2f64.powi(-10) * r.i32(-1..2) as f64)) }
                    else { let v = big(&mut r) * wscale; f16_bits(v) };
            } } }
            (inp, wt)
        }
        Dist::CancelStep => {
            let lead = |c: usize| -> Option<usize> { match c % 16 { 5 => Some(c - 5), 15 => Some(c - 5), _ => None } };
            let mut inp = vec![0u16; ni];
            for c in 0..s.cin { for y in 0..s.h { for x in 0..s.w {
                let i = (c * s.h + y) * s.w + x;
                inp[i] = match lead(c) { Some(l) => inp[(l * s.h + y) * s.w + x], None => {
                    let big = 2f64.powf(3.0 + 3.0 * r.f64());
                    let v = if c % 16 == 0 || c % 16 == 10 { big } else { big * 2f64.powf(-6.0 - 12.0 * r.f64()) };
                    f16_bits(if r.bool() { -v } else { v }) } };
            } } }
            let mut wt = vec![0u16; nw];
            for n in 0..s.cout { for c in 0..s.cin { for t in 0..s.taps() {
                let i = (n * s.cin + c) * s.taps() + t;
                wt[i] = match lead(c) { Some(l) => { let w0 = to_f64(wt[(n * s.cin + l) * s.taps() + t] as u32, F16); f16_bits(-w0) }
                    None => { let v = (1.0 + r.f64()) * if r.bool() { 1.0 } else { -1.0 }; f16_bits(v) } };
            } } }
            (inp, wt)
        }
        Dist::Cancel | Dist::CancelX => {
            let off = if dist == Dist::Cancel { 0 } else { 1 };
            let partner = |c: usize| -> Option<usize> { if c >= off && (c - off) % 2 == 1 { Some(c - 1) } else { None } };
            let mut inp = vec![0u16; ni];
            for c in 0..s.cin { for y in 0..s.h { for x in 0..s.w {
                let i = (c * s.h + y) * s.w + x;
                inp[i] = match partner(c) { Some(p) => inp[(p * s.h + y) * s.w + x], None => { let v = (1.0 + 63.0 * r.f64()) * if r.bool() { 1.0 } else { -1.0 }; fin(&mut r, v) } };
            } } }
            let mut wt = vec![0u16; nw];
            for n in 0..s.cout { for c in 0..s.cin { for t in 0..s.taps() {
                let i = (n * s.cin + c) * s.taps() + t;
                wt[i] = match partner(c) {
                    Some(p) => { let w0 = to_f64(wt[(n * s.cin + p) * s.taps() + t] as u32, F16); f16_bits(-w0 * (1.0 + 2f64.powi(-10) * r.i32(-2..3) as f64)) }
                    None => { let v = (1.0 + 63.0 * r.f64()) * if r.bool() { 1.0 } else { -1.0 } * wscale; fin(&mut r, v) }
                };
            } } }
            (inp, wt)
        }
    };
    let bias = with_bias.then(|| (0..s.cout).map(|_| match r.u32(0..20) { 0 => 0x8000, 1 => 0, 2 => rand_sub(&mut r), _ => f16_bits(gauss(&mut r)) }).collect());
    Data { inp, wt, bias }
}

/// Per-thread map over 0..n.
pub fn par_map<T: Send, F: Fn(usize) -> T + Sync>(n: usize, f: F) -> Vec<T> {
    let th = std::thread::available_parallelism().map(|x| x.get()).unwrap_or(4).min(32).max(1);
    let chunk = n.div_ceil(th).max(1);
    let mut out: Vec<Vec<T>> = Vec::new();
    std::thread::scope(|sc| {
        let hs: Vec<_> = (0..n.div_ceil(chunk)).map(|t| { let f = &f; sc.spawn(move || (t * chunk..((t + 1) * chunk).min(n)).map(f).collect::<Vec<T>>()) }).collect();
        for h in hs { out.push(h.join().unwrap()); }
    });
    out.into_iter().flatten().collect()
}

/// Emulated output image in the layout of `run_conv`, plus the fp32 accumulators.
pub fn emulate(model: &Model, v: &Var, s: &Shape, d: &Data) -> (Vec<u16>, Vec<u32>) {
    let kp = s.kpad(v); let (wo, ho, n4) = (s.w_out(), s.h_out(), s.n4());
    let cols: Vec<Vec<u16>> = (0..4 * n4).map(|n| b_col(s, d, kp, n)).collect();
    let per_m: Vec<Vec<(u16, u32)>> = par_map(s.m(), |m| {
        let a = a_row(s, d, kp, m);
        (0..4 * n4).map(|n| { let acc = emulate_acc(model, v, &a, &cols[n]); (epilogue(acc, d.bias_at(n)), acc) }).collect()
    });
    let mut out = vec![0u16; wo * ho * n4 * 4]; let mut acc = vec![0u32; out.len()];
    for m in 0..s.m() { for n in 0..4 * n4 {
        let i = ((n / 4 * ho + m / wo) * wo + m % wo) * 4 + n % 4;
        out[i] = per_m[m][n].0; acc[i] = per_m[m][n].1;
    } }
    (out, acc)
}

/// An exact value in units of 2^-48 as a wide fixed-point W.
pub fn w_from_units48(x: i128) -> crate::wide::W {
    let neg = x < 0; let a = x.unsigned_abs();
    let lo = crate::wide::W::term(false, a as u64, -48);
    let hi = crate::wide::W::term(false, (a >> 64) as u64, 16);
    let w = lo.add(&hi);
    if neg { w.neg() } else { w }
}
pub fn rne16_of_units48(x: i128) -> u16 { round(&w_from_units48(x), false, F16, Round::RNE, false) as u16 }

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fitted;

    /// round_to_f16 of the GLSL is RNE to fp16 with gradual underflow and overflow to inf, on
    /// every fp32 value of a dense sample (all exponents, mantissas near the rounding points).
    #[test]
    fn round_to_f16_is_rne() {
        let mut r = fastrand::Rng::with_seed(4);
        let mut check = |bits: u32| {
            let v = f32::from_bits(bits);
            if v.is_nan() { return; }
            let g = round_to_f16_glsl(v);
            let want = if v.is_infinite() { if v > 0.0 { 0x7c00 } else { 0xfc00 } } else {
                let o = decode(bits, F32, false);
                match o { Op::Fin { neg, .. } => round(&o.val(), neg, F16, Round::RNE, false), _ => unreachable!() } } as u16;
            let wantf = to_f64(want as u32, F16) as f32;
            assert!(g.to_bits() == wantf.to_bits(), "{bits:08x}: glsl {:08x} rne {:08x}", g.to_bits(), wantf.to_bits());
        };
        for e in 0..255u32 { for _ in 0..2000 {
            let lo = match r.u32(0..4) { 0 => r.u32(0..1 << 23), 1 => (r.u32(0..1 << 10) << 13) | 0x1000, 2 => (r.u32(0..1 << 10) << 13) | r.u32(0xff0..0x1010), _ => (r.u32(0..1 << 10) << 13) };
            let b = (e << 23) | (lo & 0x7fffff);
            check(b); check(b | 0x8000_0000);
        } }
        for b in [0u32, 0x8000_0000, 0x477fefff, 0x477ff000, 0x477fe000, 0x38800000, 0x387fffff, 0x33000000, 0x33000001, 0x7f800000, 0xff800000] { check(b); }
    }

    /// The emulator's K order equals one Model::eval over the whole padded K axis (the chain of
    /// steps is the chain of MMAs), for both models.
    #[test]
    fn k_order_is_one_chain() {
        let mut r = fastrand::Rng::with_seed(5);
        for v in [AMD, XE2] {
            for _ in 0..200 {
                let k = v.tile_k as usize * r.usize(1..20);
                let a: Vec<u16> = (0..k).map(|_| f16_bits(r.f64() * 4.0 - 2.0)).collect();
                let b: Vec<u16> = (0..k).map(|_| f16_bits(r.f64() * 4.0 - 2.0)).collect();
                for m in [fitted::rdna3(), fitted::xe2()] {
                    assert_eq!(emulate_acc(&m, &v, &a, &b), m.eval(&a, &b, 0, F32, 16));
                }
            }
        }
    }

    /// The gather equals a direct conv2d evaluation: sum over (tap, channel) of the padded
    /// input times the weight, in exact arithmetic (E1 `gemm_eq_conv` of Conv.lean, here on data).
    #[test]
    fn gather_is_conv() {
        let mut r = fastrand::Rng::with_seed(6);
        for _ in 0..300 {
            let s = Shape { cin: r.usize(1..13), cout: r.usize(1..9), kh: r.usize(1..4), kw: r.usize(1..4), h: r.usize(1..7), w: r.usize(1..7),
                stride: (r.usize(1..3), r.usize(1..3)), pad: (r.usize(0..3), r.usize(0..3)), dil: (r.usize(1..3), r.usize(1..3)) };
            if !s.valid() { continue; }
            let d = Data { inp: (0..s.cin * s.h * s.w).map(|_| f16_bits(r.f64() * 8.0 - 4.0)).collect(),
                wt: (0..s.cout * s.cin * s.taps()).map(|_| f16_bits(r.f64() * 8.0 - 4.0)).collect(), bias: None };
            for v in [AMD, XE2] {
                let kp = s.kpad(&v);
                assert_eq!(kp, 4 * s.packed_k4(&v));
                for m in 0..s.m() { for n in 0..4 * s.n4() {
                    let got = exact48(&a_row(&s, &d, kp, m), &b_col(&s, &d, kp, n), 0);
                    let (oy, ox) = ((m / s.w_out()) as i64, (m % s.w_out()) as i64);
                    let mut want: i128 = 0;
                    if n < s.cout { for ty in 0..s.kh { for tx in 0..s.kw { for c in 0..s.cin {
                        let y = oy * s.stride.0 as i64 - s.pad.0 as i64 + (ty * s.dil.0) as i64;
                        let x = ox * s.stride.1 as i64 - s.pad.1 as i64 + (tx * s.dil.1) as i64;
                        if y < 0 || x < 0 || y >= s.h as i64 || x >= s.w as i64 { continue; }
                        want += f16_units(d.inp_at(&s, c, y as usize, x as usize)) as i128 * f16_units(d.wt_at(&s, n, c, ty * s.kw + tx)) as i128;
                    } } } }
                    assert_eq!(got, want, "{s:?} m {m} n {n}");
                } }
            }
        }
    }

    /// The transcribed rules pick what F:67-82 says for a few hand-checked shapes.
    #[test]
    fn rules() {
        let big = [u32::MAX, 65535, 65535];
        let s = Shape { cin: 64, cout: 64, kh: 1, kw: 1, h: 16, w: 16, stride: (1, 1), pad: (0, 0), dil: (1, 1) };
        assert_eq!(select(&AMD_RULES, &s, big, u64::MAX).map(|x| x.0), Some(0));
        assert_eq!(select(&XE2_RULES, &s, big, u64::MAX).map(|x| x.0), Some(1));
        let s3 = Shape { cin: 40, cout: 64, kh: 3, kw: 3, h: 32, w: 32, stride: (1, 1), pad: (1, 1), dil: (1, 1) };
        assert_eq!(select(&AMD_RULES, &s3, big, u64::MAX).map(|x| x.0), Some(3));
        assert_eq!(select(&XE2_RULES, &s3, big, u64::MAX), None);
    }
}
