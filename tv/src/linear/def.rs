//! The definition the kernels are checked against. Nothing here knows about shaders, tiles,
//! packing or work groups.
//!
//! Sources, in pytorch/executorch, `backends/vulkan` (main at 89a46a18a1):
//! - 4w, `et_vk.linear_q4gsw`: `custom_ops_lib.py:283-338` (`unpack_4bit_weight_tensor`, then
//!   `F.linear(x, q * s)`) and the C++ reference of its test,
//!   `test/ops/benchmark_v2/operators/gemm/linear/qw/q4gsw/Q4gswLinearReference.cpp:13-48`.
//! - 8da4w, `et_vk.linear_dq8ca_q4gsw`: the C++ reference
//!   `.../dq8ca_q4gsw/Dq8caQ4gswReference.cpp:14-50`. The Python function of the same name
//!   (`custom_ops_lib.py:341-351`) ignores scale and zero point of the activations and returns
//!   the 4w result, so it is not the definition of what the host runs.
//! - fp16, `aten.linear` on half tensors: `F.linear(x, w)`; no quantization.
//! - storage of the 4-bit weight: `patterns/weight_packing_utils.py:13-51`.

/// Which operator.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum Kind {
    W4,
    Da8W4,
    Fp16,
}
impl Kind {
    pub fn name(self) -> &'static str {
        match self {
            Kind::W4 => "4w",
            Kind::Da8W4 => "8da4w",
            Kind::Fp16 => "fp16",
        }
    }
}

/// One linear layer: x is M x K, the weight N x K, the scales N x (K / g). (fp16 has no scales; g is K.)
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Shape {
    pub kind: Kind,
    pub m: u32,
    pub n: u32,
    pub k: u32,
    pub g: u32,
}

/// An element of a tensor of the layer.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Hash)]
pub enum El {
    /// float activation x[m][k]
    X(u32, u32),
    /// quantized activation xq[m][k], int8: clamp(round(x[m][k] / sx[m]) + zp[m], -128, 127)
    Xq(u32, u32),
    /// scale of row m of the activations
    Sx(u32),
    /// zero point of row m, int8
    Zp(u32),
    /// 4-bit weight q[n][k], -8 to 7
    Q(u32, u32),
    /// weight scale s[n][g] of output channel n, group g
    S(u32, u32),
    /// float weight w[n][k]
    W(u32, u32),
}
use El::*;

/// y[m][n] as a list of signed products.
///   4w:    y[m][n] = sum_k x[m][k] * q[n][k] * s[n][k / g]
///   8da4w: y[m][n] = sum_k (xq[m][k] - zp[m]) * sx[m] * q[n][k] * s[n][k / g]
///   fp16:  y[m][n] = sum_k x[m][k] * w[n][k]
pub fn y(s: &Shape, m: u32, n: u32, term: &mut dyn FnMut(f64, &[El])) {
    for k in 0..s.k {
        match s.kind {
            Kind::Fp16 => term(1.0, &[X(m, k), W(n, k)]),
            Kind::W4 => term(1.0, &[X(m, k), Q(n, k), S(n, k / s.g)]),
            Kind::Da8W4 => {
                term(1.0, &[Xq(m, k), Sx(m), Q(n, k), S(n, k / s.g)]);
                term(-1.0, &[Zp(m), Sx(m), Q(n, k), S(n, k / s.g)]);
            }
        }
    }
}

/// Number of groups that y reads.
pub fn groups(s: &Shape) -> u32 {
    s.k.div_ceil(s.g)
}

/// Where q[n][k] is stored in the serialized weight, [N, K / 2] bytes: (byte, shift). The four
/// bits hold q + 8, unsigned; the even k is in the low half of the byte.
pub fn weight_at(s: &Shape, n: u32, k: u32) -> (u64, u32) {
    (n as u64 * (s.k / 2) as u64 + (k / 2) as u64, 4 * (k % 2))
}

/// The k of a group: its terms in the sums of the weight (`compute_per_group_sums`,
/// `patterns/quantized_linear.py:407-432`) and of the quantized activations.
pub fn group(s: &Shape, g: u32) -> std::ops::Range<u32> {
    (g * s.g).min(s.k)..((g + 1) * s.g).min(s.k)
}
