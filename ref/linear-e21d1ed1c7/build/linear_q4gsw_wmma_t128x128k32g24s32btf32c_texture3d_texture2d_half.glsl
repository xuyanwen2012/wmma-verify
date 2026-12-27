// REQUIRED_SUBGROUP_SIZE = 32
/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the BSD-style license found in the
 * LICENSE file in the root directory of this source tree.
 */

/*
 * fp16 q4gsw (4-bit group-symmetric weight) cooperative-matrix linear with
 * per-variant tile geometry, used by the architecture-family path
 * (impl/gemm/linear/qw/q4gsw/wmma/Q4gswLinearWmma.cpp).
 *
 * This file is the template header: bindings, spec constants and the tile
 * geometry. The kernel body is linear_q4gsw_wmma_body.glslh.
 *
 * Loop structure: double-buffered, prefetch-peeled. The prologue prefetches
 * chunk 0; each iteration does barrier -> prefetch(next) -> MMA(cur) ->
 * store(next).
 *
 * Feature defines (yaml parameters, all default off):
 *   ACC_FP32     fp32 accumulator (long K, where fp16 accumulation loses
 *                accuracy)
 *   B_COLMAJOR   B staged N-major in shared memory, ColumnMajor B coopMatLoad
 *   B_TEXEL      texel-wise B staging: one packed-weight texel feeds every B
 *                pass of a thread
 *   CSH_BAND     texture3d drain one SG_GRID_Y band at a time
 *   CSH_IN_ASH   texture3d drain staged in the A shared-memory tile, which is
 *                dead after the last MMA
 *   CSH_POOL     texture3d drain of the whole tile in one pass, staged in one
 *                array shared with A and B
 *   FRAG_LAYOUT  fragment-contiguous shared memory, no padding
 *   IMG_A        storage-image loads for A (texture3d IO only)
 *   MMA_M = 8    for devices whose fp16 cooperative matrix is 8x16x16 only
 *
 * Preconditions (not checked in the shader), enforced by the selection in
 * CoopmatFamily.cpp: M % WG_TILE_M == 0, N % WG_TILE_N == 0,
 * K % WG_TILE_K == 0, group_size % WG_TILE_K == 0, no bias, batch 1.
 */

#version 450 core

#extension GL_KHR_cooperative_matrix : require
#extension GL_KHR_memory_scope_semantics : require
#extension GL_KHR_shader_subgroup_basic : enable
#extension GL_EXT_shader_explicit_arithmetic_types : require
#extension GL_EXT_shader_explicit_arithmetic_types_float16 : require
#extension GL_EXT_control_flow_attributes : enable

// highp regardless of --auto-use-mediump (a DTYPE of half would select
// mediump): the kernels are validated at highp.
#define PRECISION highp

#define IO_TEXTURE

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
layout(set = 0, binding = 1) uniform PRECISION sampler3D t_input;
layout(set = 0, binding = 2) uniform PRECISION isampler2D t_packed_weight;

layout(set = 0, binding = 3) buffer PRECISION restrict readonly t_weight_scalesBuffer {
    f16vec4 t_weight_scales[];
};


layout(set = 0, binding = 4) buffer PRECISION restrict readonly t_biasBuffer {
    float16_t t_bias[];
};



layout(set = 0, binding = 5) uniform PRECISION restrict readonly output_sizes_UBO {
  ivec4 output_sizes;
};

layout(set = 0, binding = 6) uniform PRECISION restrict readonly input_sizes_UBO {
  ivec4 input_sizes;
};

layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;

layout(constant_id = 3) const int apply_bias = 0;
layout(constant_id = 4) const int K4_per_group = 0;
layout(constant_id = 5) const int num_groups_arg = 0;
layout(constant_id = 6) const int out_N_arg = 0;

#define ACC_T float

#define B_COLMAJOR


#define CSH_IN_ASH





// Tile geometry
const uint MMA_M = 16;
const uint MMA_N = 16;
const uint MMA_K = 16;

const uint WG_TILE_M = 128;
const uint WG_TILE_N = 128;
const uint WG_TILE_K = 32;

const uint SG_GRID_X = 2;
const uint SG_GRID_Y = 4;
const uint SUBGROUP_SIZE = 32;

#include "linear_q4gsw_wmma_body.glslh"
