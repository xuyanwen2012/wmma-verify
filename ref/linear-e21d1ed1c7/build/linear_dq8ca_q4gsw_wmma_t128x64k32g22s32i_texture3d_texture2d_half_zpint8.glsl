// REQUIRED_SUBGROUP_SIZE = 32
/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the BSD-style license found in the
 * LICENSE file in the root directory of this source tree.
 */

/*
 * 8da4w (dynamically quantized int8 activations, 4-bit group-symmetric
 * weights) int8 cooperative-matrix linear for subgroup-16 devices with an
 * 8x16x32 int8 MMA, used by the architecture-family path
 * (impl/gemm/linear/qw/dq8ca_q4gsw/wmma/Dq8caQ4gswLinearWmma.cpp). Reads
 * the 4h4w int8 activations of quantize_and_pack_4h4w_with_group_sums.
 * Texel-wise B staging, multi-block A staging and an optional workgroup
 * order (ORDER_NB_MAX). Template header only; the body is
 * linear_dq8ca_q4gsw_wmma_body.glslh.
 *
 * ROWMAJOR_A reads row-major int8 activations instead (utils::kPackedInt8_4W,
 * written by quantize_and_pack_4w_with_group_sums): the 4h4w layout is not
 * row-major, so no coopMatLoad can address it. That variant stages A as raw
 * 16-byte vectors (needs WG_TILE_M * WG_TILE_K / 16 to be a multiple of the
 * workgroup size), lets one weight texel fetch feed both nibble parities of a
 * component (output columns c and c + 4), and stages the texture3d drain band
 * in the A shared-memory tile.
 *
 * Preconditions (not checked in the shader), enforced by the selection in
 * CoopmatFamily.cpp: M % WG_TILE_M == 0 (ROWMAJOR_A: M is rounded up by the
 * grid), N % WG_TILE_N == 0, K % WG_TILE_K == 0, group_size % WG_TILE_K == 0,
 * no bias, batch 1.
 */

#version 450 core

#extension GL_KHR_cooperative_matrix : require
#extension GL_KHR_memory_scope_semantics : require
#extension GL_KHR_shader_subgroup_basic : enable
#extension GL_EXT_shader_explicit_arithmetic_types : require
#extension GL_EXT_shader_explicit_arithmetic_types_int8 : require
#extension GL_EXT_shader_explicit_arithmetic_types_float16 : require
#extension GL_EXT_control_flow_attributes : enable

// highp regardless of --auto-use-mediump (a DTYPE of half would select
// mediump): the kernels are validated at highp.
#define PRECISION highp

// When the A staging thread map exactly covers the workgroup
// (A_ACTIVE_THREADS == WG_SIZE) the `a_active` guard is always true, but the
// driver compiler may not fold it because gl_LocalInvocationID.x's bound comes
// from a spec constant. Set A_MAP_FULL only for tiles where the equality holds.
#define A_ALWAYS_ACTIVE

#define IO_TEXTURE


layout(std430) buffer;

#include "common.glslh"

// Bindings, in the argument order of the dispatch node:
//   output(0), fp_input(1), packed_int8_input(2), int_input_sums(3),
//   input_scales(4), input_zps(5), packed_weight(6), weight_sums(7),
//   weight_scales(8), bias(9).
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
// t_input is unread here -- the activations arrive already quantized in
// t_packed_int8_input -- but stays declared so the binding layout matches the
// dispatch site.
layout(set = 0, binding = 1) uniform PRECISION sampler3D t_input;
// ROWMAJOR_A: row-major (row stride = K int8), read as 16-byte vectors.

layout(set = 0, binding = 2) buffer PRECISION restrict readonly t_packed_int8_inputBuffer {
    ivec4 t_packed_int8_input[];
};


layout(set = 0, binding = 3) buffer PRECISION restrict readonly t_int8_input_sumsBuffer {
    int t_int8_input_sums[];
};

layout(set = 0, binding = 4) uniform PRECISION sampler3D t_int8_input_scales;
layout(set = 0, binding = 5) uniform PRECISION isampler3D t_int8_input_zps;
layout(set = 0, binding = 6) uniform PRECISION isampler2D t_packed_weight;

layout(set = 0, binding = 7) buffer PRECISION restrict readonly t_weight_sumsBuffer {
    int t_weight_sums[];
};


layout(set = 0, binding = 8) buffer PRECISION restrict readonly t_weight_scalesBuffer {
    f16vec4 t_weight_scales[];
};


layout(set = 0, binding = 9) buffer PRECISION restrict readonly t_biasBuffer {
    float16_t t_bias[];
};



layout(set = 0, binding = 10) uniform PRECISION restrict readonly output_sizes_UBO {
  ivec4 output_sizes;
};

layout(set = 0, binding = 11) uniform PRECISION restrict readonly input_sizes_UBO {
  ivec4 input_sizes;
};

layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;

layout(constant_id = 3) const int apply_bias = 0;
layout(constant_id = 4) const int K4_per_group = 0;
layout(constant_id = 5) const int num_groups_arg = 0;
layout(constant_id = 6) const int out_N_arg = 0;

// Tile geometry
const uint MMA_M = 16;
const uint MMA_N = 16;
const uint MMA_K = 16;

const uint WG_TILE_M = 128;
const uint WG_TILE_N = 64;
const uint WG_TILE_K = 32;

const uint SG_GRID_X = 2;
const uint SG_GRID_Y = 2;
const uint SUBGROUP_SIZE = 32;
#define A_MULTI_BLOCK
const uint A_BLOCKS = 2;

// Workgroup order: 0 = dispatch order; > 0 = blocks of at most ORDER_NB_MAX
// N tiles, all M tiles of a block before the next block.
#define ORDER_NB_MAX 0

#include "linear_dq8ca_q4gsw_wmma_body.glslh"
