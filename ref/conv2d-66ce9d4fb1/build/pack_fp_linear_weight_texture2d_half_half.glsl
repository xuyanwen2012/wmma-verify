/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the BSD-style license found in the
 * LICENSE file in the root directory of this source tree.
 */

#version 450 core

#define PRECISION highp
#define BUF_T float16_t
#define VEC4_T vec4
#define T float


#extension GL_EXT_control_flow_attributes : require


#extension GL_EXT_shader_16bit_storage : require
#extension GL_EXT_shader_explicit_arithmetic_types_float16 : require




layout(std430) buffer;

#include "common.glslh"

layout(set = 0, binding = 0, rgba16f) uniform PRECISION restrict writeonly image2D t_weight_packed;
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

layout(set = 0, binding = 1) buffer PRECISION restrict readonly t_weight_srcBuffer {
    float16_t t_weight_src[];
};


layout(push_constant) uniform restrict Block {
  int N;
  int K;
  int B;
  int is_transposed;
};

layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;

// When positive, buffer output is packed into panels: each group of tile_n4
// output blocks is stored contiguously over K, so a shader computing tile_n4
// blocks per invocation reads its panel sequentially. Output blocks past N4 in
// the last group are left unwritten.
layout(constant_id = 3) const int tile_n4 = 0;

// Packs fp linear weight into 4OC x 4IC blocked layout.
//
// Source data is contiguous row-major with no per-row padding, so scalar reads
// are used to correctly handle dimensions that are not multiples of 4.
//
// When is_transposed != 0, source is [B, N, K] row-major (transposed weight):
//   Scalar at (b, n, k) = t_weight_src[b * N * K + n * K + k]
//   Each 4x4 block is transposed so that:
//     packed[dk] = {w[k4*4+dk][n4*4+0..3]}
//
// When is_transposed == 0, source is [B, K, N] row-major (non-transposed):
//   Scalar at (b, k, n) = t_weight_src[b * K * N + k * N + n]
//   Already in the desired column grouping, no transpose needed.
//
// Output: batch-stacked blocked layout indexed by (b, k4, n4, dk), or with
// tile_n4 > 0, by (b, n4 / tile_n4, k4, n4 % tile_n4, dk).

int packed_buffer_index(
    const int b,
    const int k4,
    const int n4,
    const int dk,
    const int K4,
    const int N4) {
  if (tile_n4 > 0) {
    const int n4_tiles = div_up(N4, tile_n4);
    return (((b * n4_tiles + n4 / tile_n4) * K4 + k4) * tile_n4 +
            n4 % tile_n4) * 4 + dk;
  }
  return ((b * K4 + k4) * N4 + n4) * 4 + dk;
}

T load_scalar(const int idx) {
  return T(t_weight_src[idx]);
}

VEC4_T load_scalar_row(const int row_base, const int col, const int max_col) {
  return VEC4_T(
      load_scalar(row_base + col),
      (col + 1 < max_col) ? load_scalar(row_base + col + 1) : T(0),
      (col + 2 < max_col) ? load_scalar(row_base + col + 2) : T(0),
      (col + 3 < max_col) ? load_scalar(row_base + col + 3) : T(0));
}

void main() {
  const int n4 = int(gl_GlobalInvocationID.x);
  const int k4 = int(gl_GlobalInvocationID.y);
  const int b = int(gl_GlobalInvocationID.z);

  const int K4 = div_up_4(K);
  const int N4 = div_up_4(N);

  if (n4 >= N4 || k4 >= K4 || b >= B) {
    return;
  }

  if (is_transposed != 0) {
    // Source is [N, K] or [B, N, K].
    // Read 4 N-rows at the k4 column block, transpose into 4OC x 4IC block.
    const int batch_offset = b * N * K;
    VEC4_T src_rows[4];
    [[unroll]] for (int dn = 0; dn < 4; dn++) {
      int n = n4 * 4 + dn;
      if (n < N) {
        src_rows[dn] = load_scalar_row(batch_offset + n * K, k4 * 4, K);
      } else {
        src_rows[dn] = VEC4_T(0);
      }
    }
    [[unroll]] for (int dk = 0; dk < 4; dk++) {
      VEC4_T out_val = VEC4_T(
          src_rows[0][dk], src_rows[1][dk],
          src_rows[2][dk], src_rows[3][dk]);
#ifdef OUTPUT_BUFFER
      t_weight_packed[packed_buffer_index(b, k4, n4, dk, K4, N4)] = out_val;
#else
      imageStore(t_weight_packed, ivec2(n4 * 4 + dk, b * K4 + k4), out_val);
#endif
    }
  } else {
    // Source is [K, N] or [B, K, N].
    // Read 4 K-rows at the n4 column block. No transpose needed.
    const int batch_offset = b * K * N;
    [[unroll]] for (int dk = 0; dk < 4; dk++) {
      int k = k4 * 4 + dk;
      VEC4_T out_val;
      if (k < K) {
        out_val = load_scalar_row(batch_offset + k * N, n4 * 4, N);
      } else {
        out_val = VEC4_T(0);
      }
#ifdef OUTPUT_BUFFER
      t_weight_packed[packed_buffer_index(b, k4, n4, dk, K4, N4)] = out_val;
#else
      imageStore(t_weight_packed, ivec2(n4 * 4 + dk, b * K4 + k4), out_val);
#endif
    }
  }
}
