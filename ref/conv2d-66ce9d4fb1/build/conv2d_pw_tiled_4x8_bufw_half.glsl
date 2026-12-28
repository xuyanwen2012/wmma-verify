/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the BSD-style license found in the
 * LICENSE file in the root directory of this source tree.
 */

// Only the wide tile texture weight Half variant can take the folded
// accumulation route.

#version 450 core

#define PRECISION highp
#define T float16_t
#define VEC4_T f16vec4

#define TILE_M4 1
#define TILE_K4 1
#define TILE_N4 2

#define TILE_M 4
#define TILE_H 2
#define TILE_W (TILE_M / TILE_H)
#define TILE_K 4
#define TILE_N 8



#extension GL_EXT_shader_explicit_arithmetic_types_float16 : require
#define HAS_FLOAT16_ACCUMULATION

#extension GL_EXT_shader_16bit_storage : require
#extension GL_EXT_shader_explicit_arithmetic_types_float16 : require


layout(std430) buffer;

#include "common.glslh"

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
// Foldable variants read Half data at mediump, which is exact. The folded
// accumulation is slower on Adreno with highp reads; buffer weight variants
// were slower on Adreno 840 with mediump reads.
layout(set = 0, binding = 1) uniform PRECISION sampler3D t_in;

layout(set = 0, binding = 2) buffer PRECISION restrict readonly t_weight_packedBuffer {
    f16vec4 t_weight_packed[];
};

#define WEIGHT_BUFFER
#define PIXEL_TILES_ON_X
layout(set = 0, binding = 3) uniform PRECISION sampler2D t_bias;
layout(set = 0, binding = 4) uniform PRECISION sampler3D t_residual;
layout(set = 0, binding = 5) uniform PRECISION sampler2D t_scale;


layout(set = 0, binding = 6) uniform PRECISION restrict readonly in_sizes_UBO {
  ivec4 in_sizes;
};

layout(set = 0, binding = 7) uniform PRECISION restrict readonly out_sizes_UBO {
  ivec4 out_sizes;
};

layout(push_constant) uniform restrict Block {
  int stride_h;
  int stride_w;
  int padding_h;
  int padding_w;
  float activation_a;
  float activation_b;
  float residual_alpha;
};

layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;

layout(constant_id = 3) const int stride_1_padding_0 = 0;
layout(constant_id = 4) const bool has_activation = false;
layout(constant_id = 5) const int activation_op = 0;
layout(constant_id = 6) const bool has_residual = false;
layout(constant_id = 7) const bool has_scale = false;
layout(constant_id = 8) const int residual_op = 0;
// Other variants fix it at false: branches on a specialization constant change
// their instruction scheduling on Adreno even when it is false.
const bool folded_accumulation = false;

#include "conv2d_epilogue.glslh"

#include "gemm/tile_utils/linear_fp_input_tile.glslh"
#include "gemm/tile_utils/linear_fp_packed_weight_tile_load.glslh"
#include "gemm/tile_utils/linear_fp_output_tile_fp_compute.glslh"

// Texel coordinates for the TILE_W x TILE_H block of output pixels this
// invocation covers.
//
// A block spanning two rows lets each warp read and write whole cache lines of
// the block-interleaved texture layout used by some GPUs.
//
// Locating the block costs a division and a modulo by a runtime uniform, so the
// coordinates are computed once per invocation to keep the K loop free of
// integer division.
struct InCoords {
  ivec2 pos[TILE_M];
  ivec2 out_pos[TILE_M];
  bool in_bounds[TILE_M];
  // 1 for pixels inside the input, 0 for padding.
  T in_scale[TILE_M];
};

void compute_in_coords(
    out InCoords coords,
    const int tile_idx_m,
    const int tiles_x,
    const int W_out,
    const int H_out,
    const ivec2 in_extents) {
  const int x0 = (tile_idx_m % tiles_x) * TILE_W;
  const int y0 = (tile_idx_m / tiles_x) * TILE_H;
  [[unroll]] for (int m = 0; m < TILE_M; ++m) {
    const int x = x0 + m % TILE_W;
    const int y = y0 + m / TILE_W;
    coords.in_bounds[m] = x < W_out && y < H_out;
    // Pixels outside the output reuse the nearest pixel inside it so the K loop
    // needs no bounds check for them; their results are never stored.
    const int out_x = min(x, W_out - 1);
    const int out_y = min(y, H_out - 1);
    coords.out_pos[m] = ivec2(out_x, out_y);
    if (stride_1_padding_0 != 0) {
      coords.pos[m] = ivec2(out_x, out_y);
      coords.in_scale[m] = T(1);
    } else {
      // Padding pixels read the nearest input pixel and are zeroed by a
      // multiply. Zeroing them with a branch or select instead dropped valid
      // pixels on Adreno 830 (Float) and PowerVR DXT (Half).
      const ivec2 pos =
          ivec2(out_x * stride_w - padding_w, out_y * stride_h - padding_h);
      coords.pos[m] = clamp(pos, ivec2(0), in_extents - 1);
      coords.in_scale[m] = T(all(equal(coords.pos[m], pos)) ? 1.0 : 0.0);
    }
  }
}

void load_input_tile_with_checks(
    out FPInputTile tile,
    const InCoords coords,
    const int k4_start,
    const int K4) {
  [[unroll]] for (int m = 0; m < TILE_M; ++m) {
    [[unroll]] for (int k4 = 0; k4 < TILE_K4; ++k4) {
      // The k4 check is redundant when TILE_K4 == 1, but with no branch left in
      // the K loop the Adreno compiler reads the weight buffer through a much
      // slower path.
      if (k4_start + k4 < K4) {
        tile.data[m][k4] =
            VEC4_T(texelFetch(t_in, ivec3(coords.pos[m], k4_start + k4), 0));
        if (stride_1_padding_0 == 0) {
          tile.data[m][k4] *= coords.in_scale[m];
        }
      } else {
        tile.data[m][k4] = VEC4_T(0.0);
      }
    }
  }
}

void store_output_tile_with_checks(
    const FPOutTile out_tile,
    const InCoords coords,
    const int n4_start,
    const int N4) {
  vec4 scale[TILE_N4];
  [[unroll]] for (int n4 = 0; n4 < TILE_N4; ++n4) {
    scale[n4] = has_scale && n4_start + n4 < N4
        ? texelFetch(t_scale, ivec2(n4_start + n4, 0), 0)
        : vec4(1);
  }
  // Reuse the coordinates computed for this invocation rather than dividing by
  // W_out again per output texel.
  [[unroll]] for (int m = 0; m < TILE_M; ++m) {
    [[unroll]] for (int n4 = 0; n4 < TILE_N4; ++n4) {
      if (coords.in_bounds[m] && n4_start + n4 < N4) {
        const ivec3 pos = ivec3(coords.out_pos[m], n4_start + n4);
        imageStore(
            t_out,
            pos,
            apply_epilogue(out_tile.data[m][n4], pos, scale[n4]));
      }
    }
  }
}

void main() {
#ifdef PIXEL_TILES_ON_X
  const int tile_idx_m = int(gl_GlobalInvocationID.x);
  const int tile_idx_n = int(gl_GlobalInvocationID.y);
#else
  const int tile_idx_n = int(gl_GlobalInvocationID.x);
  const int tile_idx_m = int(gl_GlobalInvocationID.y);
#endif

  const int n4_start = tile_idx_n * TILE_N4;

  const int K = in_sizes.z;
  const int K4 = div_up_4(K);

  const int W_out = out_sizes.x;
  const int H_out = out_sizes.y;
  const int tiles_x = div_up(W_out, TILE_W);
  const int N = out_sizes.z;
  const int N4 = div_up_4(N);

  if (n4_start >= N4 || tile_idx_m >= tiles_x * div_up(H_out, TILE_H)) {
    return;
  }

  FPOutTile out_tile;
  if (folded_accumulation) {
    // Accumulators start from the bias, so no bias pass follows the K loop.
    // Texture biases are padded to an even number of texels, which covers the
    // tile's channels.
    [[unroll]] for (int n4 = 0; n4 < TILE_N4; ++n4) {
      const VEC4_T bias =
          VEC4_T(texelFetch(t_bias, ivec2(n4_start + n4, 0), 0));
      [[unroll]] for (int m = 0; m < TILE_M; ++m) {
        out_tile.data[m][n4] = bias.wzyx;
      }
    }
  } else {
    initialize(out_tile);
  }

  FPInputTile in_tile;
  FPWeightTile w_tile;

  InCoords in_coords;
  compute_in_coords(
      in_coords, tile_idx_m, tiles_x, W_out, H_out, in_sizes.xy);

  for (int k4 = 0; k4 < K4; k4++) {
    load_input_tile_with_checks(in_tile, in_coords, k4, K4);
    load_packed_weight_tile_clamped(w_tile, n4_start, k4, 0, N4, K4);
    if (folded_accumulation) {
      fp_accumulate_with_fp_weight_folded(out_tile, in_tile, w_tile);
    } else {
      fp_accumulate_with_fp_weight(out_tile, in_tile, w_tile);
    }
  }

  if (folded_accumulation) {
    [[unroll]] for (int m = 0; m < TILE_M; ++m) {
      [[unroll]] for (int n4 = 0; n4 < TILE_N4; ++n4) {
        out_tile.data[m][n4] = out_tile.data[m][n4].wzyx;
      }
    }
  } else {
    // Apply bias
    [[unroll]] for (int m = 0; m < TILE_M; ++m) {
      [[unroll]] for (int n4 = 0; n4 < TILE_N4; ++n4) {
        if (n4_start + n4 < N4) {
          out_tile.data[m][n4] +=
              VEC4_T(texelFetch(t_bias, ivec2(n4_start + n4, 0), 0));
        }
      }
    }
  }

  store_output_tile_with_checks(out_tile, in_coords, n4_start, N4);
}
