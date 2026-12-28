/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the BSD-style license found in the
 * LICENSE file in the root directory of this source tree.
 */

#version 450 core

#define PRECISION highp

// Half tensors are stored as Float on devices without float16 arithmetic or
// 16-bit storage, so the half variants only run where float16 is supported.
#extension GL_EXT_shader_explicit_arithmetic_types_float16 : require
#define HAS_FLOAT16_ACCUMULATION
#extension GL_EXT_control_flow_attributes : require
#define VEC4_T f16vec4
#define SCALAR_T float16_t
#define TILE_X 2
#define TILE_Y 2
#define TILE_PIXELS (TILE_X * TILE_Y)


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
layout(set = 0, binding = 1) uniform mediump sampler3D t_in;

layout(set = 0, binding = 2) buffer PRECISION restrict readonly t_kernelBuffer {
    f16vec4 t_kernel[];
};

layout(set = 0, binding = 3) uniform PRECISION sampler2D t_bias;
layout(set = 0, binding = 4) uniform PRECISION sampler3D t_residual;
layout(set = 0, binding = 5) uniform PRECISION sampler2D t_scale;

layout(set = 0, binding = 6) uniform PRECISION restrict readonly out_limits_UBO {
  ivec3 out_limits;
};

layout(set = 0, binding = 7) uniform PRECISION restrict readonly in_sizes_UBO {
  ivec4 in_sizes;
};

layout(set = 0, binding = 8) uniform PRECISION restrict readonly kernel_size_stride_padding_dilation_UBO {
  ivec2 kernel_size;
  ivec2 stride;
  ivec2 padding;
  ivec2 dilation;
};

layout(set = 0, binding = 9) uniform PRECISION restrict readonly overlay_region_in_group_size_UBO {
  ivec2 overlay_region;
  int in_group_size;
};

layout(set = 0, binding = 10) uniform PRECISION restrict readonly activation_a_activation_b_residual_alpha_UBO {
  float activation_a;
  float activation_b;
  float residual_alpha;
};

layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;

layout(constant_id = 3) const int ngroups = 1;
layout(constant_id = 4) const int input_quads = 1;
layout(constant_id = 5) const int kernel_extent = 3;
#define IN_GROUP_SIZE (4 * input_quads)
#define KERNEL_SIZE ivec2(kernel_extent)

#define OUT_N4 2
#define ZERO_BORDER
#define WEIGHT_BUFFER
#define CONST_TEXTURE_OFFSETS
layout(constant_id = 7) const int in_group_channels = 1;
layout(constant_id = 8) const int out_group_channels = 1;
layout(constant_id = 6) const bool has_bias = false;
layout(constant_id = 9) const bool has_activation = false;
layout(constant_id = 10) const int activation_op = 0;
layout(constant_id = 11) const bool has_residual = false;
layout(constant_id = 12) const bool has_scale = false;
layout(constant_id = 13) const int residual_op = 0;
// Taps to skip: 0 keeps every tap, 1 skips taps that read only padding for
// every output pixel, 2 for every pixel of the tile. Single-pixel tiles always
// use 2, since their unchecked input reads rely on it.
layout(constant_id = 14) const int skip_taps_mode = 0;
#if TILE_PIXELS == 1
#define SKIP_TAPS_MODE 2
#else
#define SKIP_TAPS_MODE skip_taps_mode
#endif

#include "conv2d_epilogue.glslh"

#ifdef GATHER_GROUPS
SCALAR_T group_input(ivec2 p, int ci, int co) {
  if (co >= out_group_channels * ngroups) {
    return SCALAR_T(0);
  }
  const int channel = (co / out_group_channels) * in_group_channels + ci;
  const vec4 fetched = texelFetch(t_in, ivec3(p, channel / 4), 0);
  const int lane = channel % 4;
  return SCALAR_T(lane == 0 ? fetched.x
      : lane == 1 ? fetched.y : lane == 2 ? fetched.z : fetched.w);
}
#endif

VEC4_T sums[TILE_PIXELS][OUT_N4];
VEC4_T weights[OUT_N4][4];
VEC4_T inputs[TILE_PIXELS];

ivec2 ceil_div_signed(ivec2 n, ivec2 d) {
  const ivec2 q = n / d;
  return q + ivec2(greaterThan(n - q * d, ivec2(0)));
}

ivec2 floor_div_signed(ivec2 n, ivec2 d) {
  const ivec2 q = n / d;
  return q - ivec2(lessThan(n - q * d, ivec2(0)));
}

// last_px is the offset of the tile's last in-bounds output pixel.
void kernel_range(
    ivec2 origin, ivec2 last_px, out ivec2 kstart, out ivec2 kend) {
  kstart = ivec2(0);
  kend = KERNEL_SIZE;
  if (SKIP_TAPS_MODE == 0) {
    return;
  }
#if TILE_PIXELS == 1
  // Pixels whose kernel footprint lies inside the input keep every tap; this
  // skips the range math for them.
  if (all(greaterThanEqual(origin, ivec2(0))) &&
      all(lessThanEqual(origin + overlay_region, in_sizes.xy))) {
    return;
  }
#endif
  const bool tile = SKIP_TAPS_MODE == 2;
  const ivec2 first = tile ? origin : -padding;
  const ivec2 last = tile ? last_px : out_limits.xy - ivec2(1);
  kstart = clamp(
      ceil_div_signed(-(first + last * stride), dilation),
      ivec2(0), KERNEL_SIZE);
  kend = clamp(
      floor_div_signed(in_sizes.xy - ivec2(1) - first, dilation) + ivec2(1),
      ivec2(0), KERNEL_SIZE);
}

highp vec3 input_scale() {
#ifdef ZERO_BORDER
  const highp ivec3 input_extent = textureSize(t_in, 0);
  const highp vec3 input_rcp = vec3(1.0) / vec3(input_extent);
  return input_rcp;
#else
  return vec3(0);
#endif
}

highp float input_start(int group_offset, highp vec3 input_rcp) {
#ifdef ZERO_BORDER
  return (float(group_offset) + 0.5) * input_rcp.z;
#else
  return 0.0;
#endif
}

void input_step(inout highp float input_z, highp vec3 input_rcp) {
#ifdef ZERO_BORDER
  input_z += input_rcp.z;
#endif
}

void load_weights(ivec3 pos, int z4, int kx, int ky) {
  const int weight_x = (z4 * KERNEL_SIZE.x + kx) * 4;
  [[unroll]] for (int slice = 0; slice < OUT_N4; ++slice) {
    [[unroll]] for (int lane = 0; lane < 4; ++lane) {
      const int weight_y = (pos.z + slice) * KERNEL_SIZE.y + ky;
#ifdef WEIGHT_BUFFER
      weights[slice][lane] =
          t_kernel[weight_y * (IN_GROUP_SIZE * KERNEL_SIZE.x) + weight_x + lane];
#else
      weights[slice][lane] =
          VEC4_T(texelFetch(t_kernel, ivec2(weight_x + lane, weight_y), 0));
#endif
    }
  }
}

void load_inputs(
    ivec3 pos, ivec2 tap, int z4, int group_offset,
    highp vec3 input_rcp, highp float input_z) {
#ifdef CONST_TEXTURE_OFFSETS
  // Constant texture offsets require unit stride.
  const highp vec3 tap_uv =
      vec3((vec2(tap) + vec2(0.5)) * input_rcp.xy, input_z);
  const highp vec4 fetched0 =
      textureLodOffset(t_in, tap_uv, 0.0, ivec3(0, 0, 0));
  const highp vec4 fetched1 =
      textureLodOffset(t_in, tap_uv, 0.0, ivec3(1, 0, 0));
  const highp vec4 fetched2 =
      textureLodOffset(t_in, tap_uv, 0.0, ivec3(0, 1, 0));
  const highp vec4 fetched3 =
      textureLodOffset(t_in, tap_uv, 0.0, ivec3(1, 1, 0));
  inputs[0] = VEC4_T(fetched0);
  inputs[1] = VEC4_T(fetched1);
  inputs[2] = VEC4_T(fetched2);
  inputs[3] = VEC4_T(fetched3);
#else
  [[unroll]] for (int i = 0; i < TILE_PIXELS; ++i) {
    const ivec2 offset = ivec2(i % TILE_X, i / TILE_X);
    const ivec2 p = tap + offset * stride;
#if TILE_PIXELS == 1
    // A single-pixel tile only keeps taps inside the input.
    const vec4 fetched = texelFetch(t_in, ivec3(p, z4 + group_offset), 0);
    inputs[i] = VEC4_T(fetched);
#elif defined(ZERO_BORDER)
    const highp vec4 fetched = textureLod(
        t_in, vec3((vec2(p) + vec2(0.5)) * input_rcp.xy, input_z), 0.0);
    inputs[i] = VEC4_T(fetched);
#else
    const bool valid = pos.x + offset.x < out_limits.x &&
        pos.y + offset.y < out_limits.y &&
        all(greaterThanEqual(p, ivec2(0))) &&
        all(lessThan(p, in_sizes.xy));
    const vec4 fetched = texelFetch(
        t_in, ivec3(clamp(p, ivec2(0), in_sizes.xy - ivec2(1)), z4 + group_offset), 0);
    inputs[i] = VEC4_T(mix(vec4(0), fetched, bvec4(valid)));
#endif
  }
#endif
}

// Branches once, outside the unrolled loops. Implementations that do not fold
// specialization constants (e.g. SwiftShader) would otherwise keep a branch
// per multiply-add, and SwiftShader's pipeline creation time grows
// exponentially with the number of branches in a loop.
void accumulate() {
  if (ngroups > 1) {
    [[unroll]] for (int lane = 0; lane < 4; ++lane) {
      [[unroll]] for (int i = 0; i < TILE_PIXELS; ++i) {
        [[unroll]] for (int s = 0; s < OUT_N4; ++s) {
          sums[i][s] =
              mul_add(weights[s][lane], VEC4_T(inputs[i][lane]), sums[i][s]);
        }
      }
    }
  } else {
    [[unroll]] for (int lane = 0; lane < 4; ++lane) {
      [[unroll]] for (int i = 0; i < TILE_PIXELS; ++i) {
        [[unroll]] for (int s = 0; s < OUT_N4; ++s) {
          sums[i][s] += weights[s][lane] * inputs[i][lane];
        }
      }
    }
  }
}

void store_tile(ivec3 pos) {
  vec4 scale[OUT_N4];
  [[unroll]] for (int s = 0; s < OUT_N4; ++s) {
    scale[s] = has_scale ? texelFetch(t_scale, ivec2(pos.z + s, 0), 0) : vec4(1);
  }
#if OUT_N4 == 2
  const bool second_slice = pos.z + 1 < out_limits.z;
#endif
  [[unroll]] for (int i = 0; i < TILE_PIXELS; ++i) {
    const ivec2 offset = ivec2(i % TILE_X, i / TILE_X);
    if (pos.x + offset.x < out_limits.x && pos.y + offset.y < out_limits.y) {
      const ivec3 p0 = pos + ivec3(offset, 0);
      imageStore(t_out, p0, apply_epilogue(sums[i][0], p0, scale[0]));
#if OUT_N4 == 2
      if (second_slice) {
        const ivec3 p1 = pos + ivec3(offset, 1);
        imageStore(t_out, p1, apply_epilogue(sums[i][1], p1, scale[1]));
      }
#endif
    }
  }
}

#ifdef GATHER_GROUPS
void gather_accumulate(ivec3 pos, ivec2 tap, int z4) {
  for (int lane = 0;
       lane < 4 && z4 * 4 + lane < in_group_channels; ++lane) {
    [[unroll]] for (int i = 0; i < TILE_PIXELS; ++i) {
      const ivec2 offset = ivec2(i % TILE_X, i / TILE_X);
      const ivec2 p = tap + offset * stride;
      if (all(lessThan(pos.xy + offset, out_limits.xy)) &&
          all(greaterThanEqual(p, ivec2(0))) && all(lessThan(p, in_sizes.xy))) {
        const int co = pos.z * 4;
        const int ci = z4 * 4 + lane;
        const VEC4_T x = VEC4_T(
            group_input(p, ci, co), group_input(p, ci, co + 1),
            group_input(p, ci, co + 2), group_input(p, ci, co + 3));
        sums[i][0] = mul_add(weights[0][lane], x, sums[i][0]);
      }
    }
  }
}
#endif

/*
 * Direct 2D convolution with activation-dtype accumulation. Each invocation
 * computes a spatial output tile for OUT_N4 consecutive texel slices (4 output
 * channels per slice), reusing each input texel across the tile.
 *
 * ZERO_BORDER variants read padding taps through the input sampler, which
 * returns zero outside the image, instead of bounds checking every tap. They
 * require the input image extents to match the logical input sizes exactly.
 */
void main() {
  const ivec3 pos = ivec3(gl_GlobalInvocationID) * ivec3(TILE_X, TILE_Y, OUT_N4);
  if (any(greaterThanEqual(pos, out_limits))) {
    return;
  }

  const int group_offset = ngroups == 1 ? 0
      : (pos.z * 4 / out_group_channels) * (in_group_channels / 4);

  const highp vec3 input_rcp = input_scale();

  VEC4_T bias[OUT_N4];
  [[unroll]] for (int s = 0; s < OUT_N4; ++s) {
    bias[s] = has_bias
        ? VEC4_T(texelFetch(t_bias, ivec2(pos.z + s, 0), 0)) : VEC4_T(0);
  }
  [[unroll]] for (int i = 0; i < TILE_PIXELS; ++i) {
    [[unroll]] for (int s = 0; s < OUT_N4; ++s) {
      sums[i][s] = bias[s];
    }
  }

  const ivec2 origin = pos.xy * stride - padding;
  ivec2 kstart, kend;
  const ivec2 last_px = min(
      ivec2(TILE_X - 1, TILE_Y - 1), out_limits.xy - pos.xy - ivec2(1));
  kernel_range(origin, last_px, kstart, kend);
  for (int ky = kstart.y; ky < kend.y; ++ky) {
    for (int kx = kstart.x; kx < kend.x; ++kx) {
      highp float input_z = input_start(group_offset, input_rcp);
      int z4 = 0;
      do {
        const ivec2 tap = origin + ivec2(kx, ky) * dilation;
        load_weights(pos, z4, kx, ky);

#ifdef GATHER_GROUPS
        gather_accumulate(pos, tap, z4);
#else
        load_inputs(pos, tap, z4, group_offset, input_rcp, input_z);
        accumulate();
#endif
        input_step(input_z, input_rcp);
      } while (++z4 < IN_GROUP_SIZE / 4);
    }
  }

  store_tile(pos);
}
