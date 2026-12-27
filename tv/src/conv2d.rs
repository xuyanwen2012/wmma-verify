//! The definition of conv2d that `tv spec` checks a shader against. Nothing here knows about
//! SPIR-V, work groups, tiles or the packed weight; `tests/spec.rs` compares `products` with
//! Lean's `Shape.conv` (`tvgen convdef`).
//!
//! Batch 1, groups 1, zero padding. Output pixel (x, y), output channel n:
//!
//!   out(x, y, n) = epilogue( bias(n) + sum over ty < K_h, tx < K_w, c < C_in of
//!                            in(ix, iy, c) * w(n, c, ty * K_w + tx) )
//!   ix = x * stride_w - pad_w + tx * dil_w,  iy = y * stride_h - pad_h + ty * dil_h,
//!   in(ix, iy, c) = 0 outside 0 <= ix < W_in, 0 <= iy < H_in.

use crate::kernel::{Epi, Shape};

/// Input element (x, y, channel).
pub type InEl = (u32, u32, u32);
/// Weight element (output channel, input channel, tap).
pub type WEl = (u32, u32, u32);

/// Calls `f` with every product of the sum for output element (x, y, n), once each; products
/// with an input element outside the input are zero and left out.
pub fn products(s: &Shape, x: u32, y: u32, n: u32, f: &mut dyn FnMut(InEl, WEl)) {
    for ty in 0..s.kh {
        for tx in 0..s.kw {
            let ix = x as i64 * s.sw as i64 - s.pw as i64 + tx as i64 * s.dw as i64;
            let iy = y as i64 * s.sh as i64 - s.ph as i64 + ty as i64 * s.dh as i64;
            if ix < 0 || ix >= s.in_w as i64 || iy < 0 || iy >= s.in_h as i64 {
                continue;
            }
            for c in 0..s.cin {
                f((ix as u32, iy as u32, c), (n, c, ty * s.kw + tx));
            }
        }
    }
}

/// The operations the epilogue is made of, over any value type.
pub trait Ops<T> {
    fn zero(&mut self) -> T;
    fn add(&mut self, a: T, b: T) -> T;
    fn sub(&mut self, a: T, b: T) -> T;
    fn mul(&mut self, a: T, b: T) -> T;
    fn max(&mut self, a: T, b: T) -> T;
    fn min(&mut self, a: T, b: T) -> T;
    /// `a > b ? t : f`
    fn select_gt(&mut self, a: T, b: T, t: T, f: T) -> T;
}

/// Whether this file defines the epilogue: clamp (0), leaky_relu (15) and relu (20), and add, sub and mul of
/// a residual (0, 1, 2; `binary_op.glslh`, `unary_op.glslh`). The shader's header computes another number
/// as clamp or add, which is not what the operation with that number is.
pub fn defined(e: &Epi) -> Result<(), String> {
    if e.has_act && !matches!(e.act_op, 0 | 15 | 20) {
        return Err(format!("activation_op {} (only 0 clamp, 15 leaky_relu and 20 relu are defined)", e.act_op));
    }
    if e.has_res && !matches!(e.res_op, 0..=2) {
        return Err(format!("residual_op {} (only 0 add, 1 sub and 2 mul are defined)", e.res_op));
    }
    Ok(())
}

/// Operands of the epilogue for one output lane: the residual element, the scale of the output
/// channel, and the push constants residual_alpha, activation_a, activation_b.
pub struct EpiArgs<T> {
    pub residual: T,
    pub scale: T,
    pub alpha: T,
    pub a: T,
    pub b: T,
}

/// conv2d_epilogue.glslh (`tv/variants/include/`):
/// `activation(residual_op(v, residual * scale, alpha))`. Only for an epilogue that is `defined`.
pub fn epilogue<T: Copy>(o: &mut dyn Ops<T>, e: &Epi, v: T, x: &EpiArgs<T>) -> T {
    let mut v = v;
    if e.has_res {
        let r = if e.has_scale { o.mul(x.residual, x.scale) } else { x.residual };
        v = match e.res_op {
            2 => o.mul(v, r), // BINARY_OP_MUL
            1 => {
                let t = o.mul(x.alpha, r); // BINARY_OP_SUB
                o.sub(v, t)
            }
            0 => {
                let t = o.mul(x.alpha, r); // BINARY_OP_ADD
                o.add(v, t)
            }
            k => panic!("residual_op {k} is not defined"),
        };
    }
    if e.has_act {
        let z = o.zero();
        v = match e.act_op {
            20 => o.max(v, z), // UNARY_OP_RELU
            15 => {
                let t = o.mul(v, x.a); // UNARY_OP_LEAKY_RELU
                o.select_gt(v, z, v, t)
            }
            0 => {
                let t = o.max(v, x.a); // UNARY_OP_CLAMP
                o.min(t, x.b)
            }
            k => panic!("activation_op {k} is not defined"),
        };
    }
    v
}
