/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the BSD-style license found in the
 * LICENSE file in the root directory of this source tree.
 */

/*
 * Merge of the split-K conv2d_pw_coopmat variants (_sk<n>): one invocation per
 * output texel (pixel m, 4-channel texel n4, n4 fastest) sums the K_SLICES
 * partial accumulator tiles from the scratch after the packed weights, in the
 * accumulator's type, adds the bias, applies the epilogue once and stores the
 * texel. Bindings, uniforms, push constants and specialization constants are
 * those of conv2d_pw_tiled, so the dispatch node can take the tiled kernel
 * instead on a resize to a shape the split-K variant cannot run.
 *
 * K_SLICES 0 (conv2d_pw_coopmat_skn_merge_*, chunked im2col_coopmat runs):
 * the slice count is stride_h and the scratch starts after stride_w weight
 * rows.
 */

#version 450 core

#extension GL_EXT_shader_explicit_arithmetic_types : require
#extension GL_EXT_shader_explicit_arithmetic_types_float16 : require
#extension GL_EXT_control_flow_attributes : enable

#define PRECISION highp

#define VEC4_T f16vec4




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
layout(set = 0, binding = 1) uniform PRECISION sampler3D t_in;

layout(set = 0, binding = 2) buffer PRECISION restrict readonly t_weight_u2Buffer {
    uvec2 t_weight_u2[];
};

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
float activation_a_f32;
float activation_b_f32;
float residual_alpha_f32;
};

layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;

layout(constant_id = 3) const int stride_1_padding_0 = 0;
layout(constant_id = 4) const bool has_activation = false;
layout(constant_id = 5) const int activation_op = 0;
layout(constant_id = 6) const bool has_residual = false;
layout(constant_id = 7) const bool has_scale = false;
layout(constant_id = 8) const int residual_op = 0;

#include "conv2d_epilogue.glslh"

const uint K_SLICES = 2;

void main() {
  const uint W_out = uint(out_sizes.x);
  const uint M = W_out * uint(out_sizes.y);
  const uint N4 = uint(div_up_4(out_sizes.z));
#ifdef RUNTIME_SLICES
  const uint K4 = uint(stride_w);
#else
  const uint K4 = uint(div_up_4(in_sizes.z));
#endif
  const uint idx = gl_GlobalInvocationID.x;
  if (idx >= M * N4) {
    return;
  }
  const uint m = idx / N4;
  const uint n4 = idx % N4;
  const uint base = K4 * N4 * 4u;
  VEC4_T v = VEC4_T(0);
#ifdef RUNTIME_SLICES
  for (uint s = 0; s < uint(stride_h); ++s) {
#else
  [[unroll]] for (uint s = 0; s < K_SLICES; ++s) {
#endif
    const uint t = (s * M + m) * N4 + n4;
#ifdef ACC_FP32
    v += uintBitsToFloat(
        uvec4(t_weight_u2[base + 2u * t], t_weight_u2[base + 2u * t + 1u]));
#else
    const uvec2 u = t_weight_u2[base + t];
    v += VEC4_T(unpackFloat2x16(u.x), unpackFloat2x16(u.y));
#endif
  }
  v += VEC4_T(texelFetch(t_bias, ivec2(n4, 0), 0));
  const vec4 scale =
      has_scale ? texelFetch(t_scale, ivec2(n4, 0), 0) : vec4(1);
  const ivec3 pos = ivec3(m % W_out, m / W_out, n4);
  imageStore(t_out, pos, vec4(apply_epilogue(v, pos, scale)));
}
