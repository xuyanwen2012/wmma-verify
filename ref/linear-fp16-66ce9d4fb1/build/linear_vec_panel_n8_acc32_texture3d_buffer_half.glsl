/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the BSD-style license found in the
 * LICENSE file in the root directory of this source tree.
 */

#version 450 core

#define PRECISION highp
// Accumulates in the tensor dtype, also for texture tensors, unless
// ACCUM_FP32 is set.
#define VEC4_T f16vec4
#define T float16_t
#define LINEAR_FP_OUTPUT_TILE_VEC4_T vec4

#define WEIGHT_BUFFER
#define WEIGHT_PANEL
#define WEIGHT_TILE_N4 TILE_N4
// Weight panel variants always bind a bias; the apply_bias specialization
// constant says whether to add it.
#define HAS_BIAS

#define TILE_M4 1
#define TILE_K4 1
#define TILE_N4 2

#define TILE_M 2
#define TILE_K 4
#define TILE_N 8




#extension GL_EXT_shader_16bit_storage : require
#extension GL_EXT_shader_explicit_arithmetic_types_float16 : require


layout(std430) buffer;

#include "common.glslh"

layout(set = 0, binding = 0, rgba16f) uniform PRECISION restrict writeonly image3D t_output;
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
layout(set = 0, binding = 1) uniform PRECISION sampler3D t_mat1;

layout(set = 0, binding = 2) buffer PRECISION restrict readonly t_weight_packedBuffer {
    f16vec4 t_weight_packed[];
};

layout(set = 0, binding = 3) uniform PRECISION sampler3D t_bias;


layout(set = 0, binding = 4) uniform PRECISION restrict readonly mat1_sizes_UBO {
  ivec4 mat1_sizes;
};

layout(set = 0, binding = 5) uniform PRECISION restrict readonly out_sizes_UBO {
  ivec4 out_sizes;
};

layout(set = 0, binding = 6) uniform PRECISION restrict readonly bias_sizes_UBO {
  ivec4 bias_sizes;
};

layout(push_constant) uniform restrict Block {
  int weight_B;
  float alpha;
  float beta;
};

layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;

layout(constant_id = 3) const bool apply_bias = false;
// Whether the output has one batch, so the batch index is a constant.
layout(constant_id = 4) const bool single_batch = false;

#include "tile_utils/matmul_fp_mat1_tile_load.glslh"
#include "tile_utils/linear_fp_packed_weight_tile_load.glslh"
#include "tile_utils/linear_fp_output_tile_fp_compute.glslh"
#include "tile_utils/matmul_fp_out_tile_store.glslh"
#include "tile_utils/matmul_fp_bias_apply.glslh"

void main() {
#ifdef WEIGHT_PANEL
  // Row tiles on x, so the invocations of a warp share the weight panels of
  // one or two output tiles.
  const int tile_idx_m = int(gl_GlobalInvocationID.x);
  const int tile_idx_n = int(gl_GlobalInvocationID.y);
#else
  const int tile_idx_n = int(gl_GlobalInvocationID.x);
  const int tile_idx_m = int(gl_GlobalInvocationID.y);
#endif

  const int n4_start = tile_idx_n * TILE_N4;
#ifdef INTERLEAVED_ROWS
  // The rows of an invocation are one work group width apart, so each input
  // fetch of a work group reads consecutive rows, and work group y spans
  // several output tiles that share those fetches.
  const int m_step = int(gl_WorkGroupSize.x);
  const int m_start =
      int(gl_WorkGroupID.x) * m_step * TILE_M + int(gl_LocalInvocationID.x);
#else
  const int m_step = 1;
  const int m_start = tile_idx_m * TILE_M;
#endif

  const int K = mat1_sizes.x;
  const int M = mat1_sizes.y; // mat1 [M, K] in WHCN = {K, M, 1, 1}
  const int K4 = div_up_4(K);
  const int N = out_sizes.x;
  const int N4 = div_up_4(N);

  if (n4_start >= N4 || m_start >= M) {
    return;
  }

  FPOutTile out_tile;
  initialize(out_tile);

  FPInputTile in_tile;
  FPWeightTile w_tile;

#ifdef WEIGHT_PANEL
  // A constant batch index makes texel addressing in the K loop cheaper.
  const int b = single_batch ? 0 : int(gl_GlobalInvocationID.z);
#else
  const int b = int(gl_GlobalInvocationID.z);
#endif

  const int K4_full = div_4(K);
#ifdef WEIGHT_PANEL
  // Rows past M are clamped instead of zeroed, which keeps branches out of the
  // K loop; their results are never stored. Stepping one weight index along
  // the panel, instead of recomputing it from k4, halves the register
  // footprint on Mali.
  int w_idx = packed_weight_panel_start(tile_idx_n, b % weight_B, N4, K4);
  for (int k4 = 0; k4 < K4_full; k4++) {
    load_mat1_tile_clamped(in_tile, k4, m_start, m_step, b, K4, M);
    load_packed_weight_tile_from_panel(w_tile, w_idx);
    fp_accumulate_with_fp_weight(out_tile, in_tile, w_tile);
    w_idx += TILE_N4 * 4;
  }
  // Padding lanes of the last mat1 vec4 may be non-finite; mask them.
  if (K4_full < K4) {
    load_mat1_tile_clamped(in_tile, K4_full, m_start, m_step, b, K4, M);
    mask_mat1_tile_k_tail(in_tile, K4_full, K);
    load_packed_weight_tile_from_panel(w_tile, w_idx);
    fp_accumulate_with_fp_weight(out_tile, in_tile, w_tile);
  }
#else
  for (int k4 = 0; k4 < K4_full; k4++) {
    load_mat1_tile_with_checks(in_tile, k4, m_start, b, K4, M);
    load_packed_weight_tile_with_checks(w_tile, n4_start, k4, b % weight_B, N4, K4);
    fp_accumulate_with_fp_weight(out_tile, in_tile, w_tile);
  }
  // Padding lanes of the last mat1 vec4 may be non-finite; mask them.
  if (K4_full < K4) {
    load_mat1_tile_with_checks(in_tile, K4_full, m_start, b, K4, M);
    mask_mat1_tile_k_tail(in_tile, K4_full, K);
    load_packed_weight_tile_with_checks(
        w_tile, n4_start, K4_full, b % weight_B, N4, K4);
    fp_accumulate_with_fp_weight(out_tile, in_tile, w_tile);
  }
#endif

#if defined(HAS_BIAS) && !defined(WEIGHT_PANEL)
  apply_bias_vec(out_tile, n4_start, m_start, N4, N);
#endif

#ifdef WEIGHT_PANEL
#ifdef INTERLEAVED_ROWS
  // On Adreno 750, loading the bias before the store loop made this variant up
  // to 1.35x faster for long K.
  FPPerOutChannelParams bias_tile;
  if (apply_bias) {
    load_bias_params(bias_tile, n4_start, N4);
  }
#endif
  // On Mali-G715, this loop, which stops at the first block past N4, made the
  // weight panel variants up to 9% faster than the generic tile store.
  [[unroll]] for (int n4 = 0; n4 < TILE_N4; ++n4) {
    if (n4_start + n4 >= N4) {
      break;
    }
    // Adding the bias after the K loop, rather than accumulating onto it,
    // halves the FP16 accumulation error for long K. Loading it here, rather
    // than before this loop, made long-K Float shapes up to 1.45x faster on
    // Mali-G715.
    VEC4_T bias = VEC4_T(0);
    if (apply_bias) {
#if defined(INTERLEAVED_ROWS)
      bias = bias_tile.data[n4];
#elif defined(BIAS_BUFFER)
      bias = t_bias[n4_start + n4];
#else
      bias = VEC4_T(texelFetch(t_bias, ivec3(n4_start + n4, 0, 0), 0));
#endif
    }
    [[unroll]] for (int m = 0; m < TILE_M; ++m) {
      const int row = m_start + m * m_step;
      if (row < M) {
        store_matmul_output_x4(
            VEC4_T(out_tile.data[m][n4]) + bias,
            n4_start + n4,
            row,
            b,
            N4,
            M);
      }
    }
  }
#else
  store_matmul_out_tile_with_checks(out_tile, n4_start, m_start, b, N4, M);
#endif
}
