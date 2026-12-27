/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the BSD-style license found in the
 * LICENSE file in the root directory of this source tree.
 */

/*
 * Im2col transformation for FP32 / FP16 conv2d.
 *
 * One dispatch materializes a tile of OH_TILE output-height rows (full W_out
 * each) of the im2col matrix, starting at output-height row OH_OFFSET. The full
 * matrix has logical shape [M, K_total] where
 *   M       = H_out * W_out                 (number of output spatial positions)
 *   K_total = Kh * Kw * align_up_4(C_in)    (flattened receptive field)
 *
 * Tiling by output-height rows bounds the scratch tensor to a fixed byte budget
 * regardless of resolution: the scratch holds OH_TILE * W_out rows, not M. In
 * the default layout a tile-local row m_local decodes to oh_local = m_local /
 * W_out, ow = m_local % W_out; the SOURCE spatial position uses the global
 * output row oh = OH_OFFSET + oh_local. Tiling by H rows (rather than flat M
 * rows) keeps this row->(oh,ow) decode exact for the spatial texture3d layout
 * too. When tiling is disabled the caller passes OH_OFFSET = 0 and
 * OH_TILE = H_out.
 *
 * The FAST_GATHER variant ("fast") instead dispatches one invocation per
 * (k4, tile-local output row, output column) - gl_GlobalInvocationID.(y,z) are
 * oh_local and ow directly - so the row->pixel decode needs no division, and
 * bakes the shape-independent kernel geometry and Cin_padded as specialization
 * constants so the K decode divides by compile-time divisors. H_out / W_out
 * still derive from the (refreshed-on-resize) in_sizes UBO. It also skips the
 * generic store-rounding emulation: every stored value is either a lossless
 * fp32 widening of an rgba16f texel or an exact zero.
 *
 * K layout (so a 4-tile in K — one vec4 — holds the same kernel position):
 *   K = (ki * Kw + kj) * Cin_padded + ci
 *
 * Three codegen'd storage variants of the output tensor:
 *   - texture2d, width-packed: texel at (k4, m_local) holds 4 K values for
 *     tile-local row m_local.  Extents = (K_total/4, OH_TILE * W_out).
 *   - texture3d, channels-packed: texel at (ow, oh_local, k4) holds 4 K values
 *     for output spatial position (OH_OFFSET + oh_local, ow).  Extents =
 *     (W_out, OH_TILE, K4).  Used as a fallback when the per-tile 2D extent
 *     (OH_TILE * W_out, K4) would exceed max_texture2d_dim.
 *   - buffer: vec4 at offset (m_local * K4 + k4), same K packing.
 *
 * The caller selects storage on the TILED scratch extent, not the full M.
 * Per device: Mali → buffer; others → texture2d when the per-tile 2D extent
 * (OH_TILE * W_out, K4) fits, texture3d when its 3D extents fit, else buffer.
 * Because OH_TILE is capped by the scratch byte budget, the tiled extent rarely
 * exceeds max_texture2d_dim, so texture2d is the common case.
 */

#version 450 core

#define PRECISION highp

#define VEC4_T vec4

#define OUTPUT_TEXTURE3D
#define SUB_RECT




layout(std430) buffer;

layout(set = 0, binding = 0, rgba16f) uniform PRECISION restrict writeonly image3D t_out;
#ifdef WRITES_RGBA32F_IMAGE
#error "A shader cannot write both rgba16f and rgba32f images"
#endif
#ifndef WRITES_RGBA16F_IMAGE
#define WRITES_RGBA16F_IMAGE
vec4 round_to_f16(const vec4 v) {
  const uvec4 u = floatBitsToUint(v);
  // Keep 10 mantissa bits: add just under half an f16 ulp, plus one when the
  // kept lowest bit is odd so ties go to even, then clear the 13 dropped bits.
  vec4 r = uintBitsToFloat((u + 0xFFFu + ((u >> 13) & 1u)) & ~0x1FFFu);
  // Below the smallest normal f16, round to a multiple of 2^-24.
  r = mix(r, roundEven(v * 16777216.0) * 5.9604644775390625e-8, lessThan(abs(v), vec4(6.103515625e-5)));
  r = mix(r, uintBitsToFloat((u & 0x80000000u) | 0x7F800000u), greaterThan(abs(r), vec4(65504.0)));
  return mix(r, v, isnan(v));
}
ivec4 round_to_f16(const ivec4 v) { return v; }
uvec4 round_to_f16(const uvec4 v) { return v; }
#ifdef HAS_FLOAT16_ACCUMULATION
vec4 round_to_f16(const f16vec4 v) { return vec4(v); }
#endif
#define imageStore(image, pos, texel) imageStore(image, pos, round_to_f16(texel))
#endif
layout(set = 0, binding = 1) uniform PRECISION sampler3D t_in;



layout(set = 0, binding = 2) uniform PRECISION restrict readonly in_sizes_UBO {
  ivec4 in_sizes;
};

// Push constants are uploaded in 16-byte chunks (one ivec4 each) to comply
// with the per-entry size limit. All of these fields are shape-independent
// (they depend only on the conv kernel params and C_in), so they are safe to
// bake at build time even under dynamic shapes — W_out / H_out / M are derived
// at runtime from the refreshed in_sizes UBO below.
layout(push_constant) uniform restrict Block {
  ivec4 kernel_stride;  // (Kh, Kw, Sh, Sw)
  ivec4 padding_dil;    // (Ph, Pw, Dh, Dw)
  ivec4 dims;           // (Cin_padded, OH_OFFSET, OH_TILE, K4_total)
// conv2d_im2col_sub: the gathered matrix covers kernel rows KI0 onward and
// columns KJ0 to KJ0 + KW_LIVE - 1 (the taps that can read the input) and
// input channels from texel CI4_OFFSET on. kernel_stride and padding_dil
// stay those of the whole convolution; Cin_padded is the channel count of
// one chunk.
ivec4 sub;            // (KI0, KJ0, KW_LIVE, CI4_OFFSET)
};

#define KERNEL_H   kernel_stride.x
#define KERNEL_W   kernel_stride.y
#define STRIDE_H   kernel_stride.z
#define STRIDE_W   kernel_stride.w
#define PADDING_H  padding_dil.x
#define PADDING_W  padding_dil.y
#define DILATION_H padding_dil.z
#define DILATION_W padding_dil.w
#define CIN_PADDED dims.x
#define OH_OFFSET  dims.y
#define OH_TILE    dims.z
#define K4_TOTAL   dims.w

layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;


void main() {
  const int k4 = int(gl_GlobalInvocationID.x);
  // gl_GlobalInvocationID.y is the tile-local row m_local within this tile's
  // OH_TILE * W_out rows; it maps to the global output row via OH_OFFSET.
  const int m_local = int(gl_GlobalInvocationID.y);

  // Derive the spatial output extents from the (refreshed-on-resize) input
  // sizes UBO so the im2col mapping tracks dynamic input shapes. in_sizes is
  // (W_in, H_in, C_in, N). dilation == 1 is guaranteed by the C++ routing
  // heuristic, but the general formula is used for correctness.
  const int W_OUT =
      (in_sizes.x + 2 * PADDING_W - DILATION_W * (KERNEL_W - 1) - 1) / STRIDE_W +
      1;
  const int H_OUT =
      (in_sizes.y + 2 * PADDING_H - DILATION_H * (KERNEL_H - 1) - 1) / STRIDE_H +
      1;
  // Rows materialized by this tile (capped to the scratch extent).
  const int M_TILE = OH_TILE * W_OUT;

  if (k4 >= K4_TOTAL || m_local >= M_TILE) {
    return;
  }

  // Tile-local row m_local -> (oh_local, ow); global output row oh =
  // OH_OFFSET + oh_local. Rows past the real H_OUT (in a partial trailing
  // tile, or when a dynamic shape shrinks H_OUT below the build-time
  // OH_OFFSET) write zeros.
  const int oh_local = m_local / W_OUT;
  const int ow       = m_local % W_OUT;
  const int oh       = OH_OFFSET + oh_local;

  const int k_start = k4 * 4;

  // K = (ki * Kw + kj) * Cin_padded + ci ; since Cin_padded % 4 == 0, all 4
  // K values in this texel share the same (ki, kj) and span 4 consecutive
  // ci values starting at ci_start.
  const int krow_idx = k_start / CIN_PADDED; // ki * Kw + kj
  const int ci_start = k_start % CIN_PADDED;
  #ifdef SUB_RECT
  const int kj       = sub.y + krow_idx % sub.z;
  const int ki       = sub.x + krow_idx / sub.z;
  const int ci_blk   = sub.w + (ci_start >> 2);
  #else
  const int kj       = krow_idx % KERNEL_W;
  const int ki       = krow_idx / KERNEL_W;
  const int ci_blk   = ci_start >> 2;        // ci_start / 4
  #endif

  // Compute the input spatial position for this (oh, ow, ki, kj).
  const int ih = oh * STRIDE_H - PADDING_H + ki * DILATION_H;
  const int iw = ow * STRIDE_W - PADDING_W + kj * DILATION_W;

  VEC4_T out_texel = VEC4_T(0);
#ifdef SUB_RECT
  // The last chunk may extend past the input's channel texels.
  if (oh < H_OUT && ih >= 0 && ih < in_sizes.y && iw >= 0 && iw < in_sizes.x &&
      ci_blk < (in_sizes.z + 3) / 4) {
#else
  if (oh < H_OUT && ih >= 0 && ih < in_sizes.y && iw >= 0 && iw < in_sizes.x) {
#endif
    out_texel = texelFetch(t_in, ivec3(iw, ih, ci_blk), 0);
  }

#if defined(OUTPUT_BUFFER)
  t_out[m_local * K4_TOTAL + k4] = VEC4_BUF_T(out_texel);
#elif defined(OUTPUT_TEXTURE3D)
  imageStore(t_out, ivec3(ow, oh_local, k4), out_texel);
#else
  imageStore(t_out, ivec2(k4, m_local), out_texel);
#endif
}
