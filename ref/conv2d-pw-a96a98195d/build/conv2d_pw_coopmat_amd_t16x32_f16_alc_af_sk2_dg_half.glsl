// REQUIRED_SUBGROUP_SIZE = 32
/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the BSD-style license found in the
 * LICENSE file in the root directory of this source tree.
 */

/*
 * FP16 1x1 convolution (stride 1, padding 0, batch 1) as a cooperative-matrix
 * GEMM: out[m][n] = sum_k in[m][k] * w[n][k] + bias[n], with m the output
 * pixel, n the output channel and k the input channel.
 *
 * Bindings, uniforms, push constants and specialization constants are those of
 * conv2d_pw_tiled, so one dispatch node can pick either shader on resize. This
 * file is the template header; the body is conv2d_pw_coopmat_body.glslh.
 */

#version 450 core

#extension GL_KHR_cooperative_matrix : require
#extension GL_KHR_memory_scope_semantics : require
#extension GL_KHR_shader_subgroup_basic : enable
#extension GL_EXT_shader_explicit_arithmetic_types : require
#extension GL_EXT_shader_explicit_arithmetic_types_float16 : require
#extension GL_EXT_control_flow_attributes : enable

#define PRECISION highp

// Accumulator type, also the type of the bias add and the epilogue: fp32
// accumulation keeps fp32 until the output store.
#define ACC_T float16_t
#define VEC4_T f16vec4

// The result tile is staged through shared memory in DRAIN_PASSES passes of
// DRAIN_G accumulator row blocks per subgroup, the fewest passes whose staged
// rows fit DRAIN_BUDGET_BYTES (32 KiB, so with the A/B pool every variant stays
// within the 48 KiB of the smallest measured device limit).
#define DRAIN_BUDGET_BYTES 32768
#define DRAIN_G 1
#define DRAIN_PASSES 1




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
// The packed weights followed by the split-K scratch, as uvec2: one element
// is one f16vec4 weight entry, or one fp16 (half an fp32) scratch texel.

layout(set = 0, binding = 2) buffer PRECISION restrict  t_weight_u2Buffer {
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

// The tiled shaders' block, then an unrounded copy of the epilogue params:
// fp32 accumulation computes the epilogue in fp32 and reads the copy, fp16
// accumulation reads the f16-rounded params as the tiled shaders do.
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

// stride_1_padding_0 is always 1 here; it is declared to keep the tiled
// shader's specialization constant IDs.
layout(constant_id = 3) const int stride_1_padding_0 = 0;
layout(constant_id = 4) const bool has_activation = false;
layout(constant_id = 5) const int activation_op = 0;
layout(constant_id = 6) const bool has_residual = false;
layout(constant_id = 7) const bool has_scale = false;
layout(constant_id = 8) const int residual_op = 0;
// Direct gather (_dg): input channels, the live kernel taps (rows x
// columns) and the dilation. stride_h, stride_w are the stride and
// padding_h, padding_w the padding less the first live tap's offset.
layout(constant_id = 9) const uint dg_in_channels = 4;
layout(constant_id = 10) const uint dg_taps_h = 1;
layout(constant_id = 11) const uint dg_taps_w = 1;
layout(constant_id = 12) const uint dg_dilation_h = 1;
layout(constant_id = 13) const uint dg_dilation_w = 1;

#include "conv2d_epilogue.glslh"


#define ALIGNED
#define CLAMP_N
#define ASYNC_A
#define DIRECT
#define SPLIT_K
const uint K_SLICES = 2;


const uint MMA_M = 16;
const uint MMA_N = 16;
const uint MMA_K = 16;

const uint WG_TILE_M = 16;
const uint WG_TILE_N = 32;
const uint WG_TILE_K = 32;

const uint SG_GRID_X = 1;
const uint SG_GRID_Y = 1;
const uint SUBGROUP_SIZE = 32;

#include "conv2d_pw_coopmat_body.glslh"
