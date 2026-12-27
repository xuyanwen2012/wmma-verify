// REQUIRED_SUBGROUP_SIZE = 32
/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the BSD-style license found in the
 * LICENSE file in the root directory of this source tree.
 */

/*
 * FP16 conv2d (groups 1, batch 1) as a cooperative-matrix GEMM with
 * per-variant tile geometry, used by the architecture-family path
 * (impl/convolution/conv2d/wmma/Conv2dWmma.cpp):
 *
 *   out[m][n] = sum_k A[m][k] * B[k][n] + bias[n]
 *
 * m is the output pixel (row-major), n the output channel and k the gathered
 * input index: with C4 = ceil(in_channels / 4), k / 4 = tap * C4 + c4 is
 * channel texel c4 of kernel tap `tap` (row-major over kernel_h x kernel_w).
 * A is never materialized: each K step gathers its WG_TILE_M x WG_TILE_K block
 * from the input texture at
 *   (oy * stride_h - padding_h + ty * dilation_h,
 *    ox * stride_w - padding_w + tx * dilation_w)
 * with zeros outside the input, in channels at or above in_channels and past
 * the last tap. No branch or select tests a loaded input texel: the zeroing is
 * a mask computed from coordinates and applied when the texel is stored to
 * shared memory, so the matrix step does not wait for the fetch. B is the
 * weight prepacked by pack_conv2d_wmma_weight in whole K steps of that order,
 * zero past the last tap.
 *
 * Each work group computes a WG_TILE_M (pixels) x WG_TILE_N (channels) output
 * tile. gl_WorkGroupID.x is the channel tile; the pixel tile is
 * gl_WorkGroupID.y + gl_WorkGroupID.z * gl_NumWorkGroups.y, so planes with more
 * pixel tiles than the device's work group count in y still fit.
 *
 * Loop structure: double-buffered, prefetch-peeled. The prologue stages K step
 * 0 in shared memory; each iteration does barrier -> fetch(next) -> MMA(cur)
 * -> store(next). The accumulators are fp32. After the last MMA they are
 * stored to shared memory, and the work group reads them back to add the bias
 * in fp32, round the sum to f16 once, apply the epilogue and store the texels
 * inside the output. The epilogue computes in f16 on that f16 value, as in
 * the other fp16 conv2d shaders, so a fused residual or activation sees what
 * the output tensor of the unfused convolution holds.
 *
 * Rows past the last pixel read the last pixel, and weight texels past the
 * last output-channel texel read the last one, so the K loop has no bounds
 * test on M or N; the output stage does not store those rows and columns.
 *
 * Feature defines (yaml parameters, both default off):
 *   FRAG_LAYOUT  fragment-contiguous shared memory without padding, for
 *                MMA_M = 8 devices; requires MMA_K == MMA_N == 16
 *   TAP_UNIFORM  in_channels % WG_TILE_K == 0: every K step lies in one kernel
 *                tap and every channel is live, so the tap offset and validity
 *                are computed once per K step
 *
 * Preconditions (not checked in the shader), enforced by Conv2dWmma.cpp: batch
 * 1, groups 1, channels-packed texture3d input and output with the standard
 * axis map, and the tap positions fit int32.
 */

#version 450 core

// tv/variants (item 10): conv2d without cooperative matrices and without shared memory: each invocation sums one output texel.

#extension GL_KHR_memory_scope_semantics : require
#extension GL_KHR_shader_subgroup_basic : enable
#extension GL_EXT_shader_explicit_arithmetic_types : require
#extension GL_EXT_shader_explicit_arithmetic_types_float16 : require
#extension GL_EXT_control_flow_attributes : enable

// highp regardless of --auto-use-mediump (a DTYPE of half would select
// mediump): the kernels are validated at highp.
#define PRECISION highp

// The texel type of conv2d_epilogue.glslh.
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

layout(set = 0, binding = 2) buffer PRECISION restrict readonly t_weight_packedBuffer {
    f16vec4 t_weight_packed[];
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

// The epilogue params are rounded to f16 by the host (conv2d_epilogue.glslh).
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

layout(constant_id = 3) const bool has_activation = false;
layout(constant_id = 4) const int activation_op = 0;
layout(constant_id = 5) const bool has_residual = false;
layout(constant_id = 6) const bool has_scale = false;
layout(constant_id = 7) const int residual_op = 0;
layout(constant_id = 8) const uint in_channels = 4;
layout(constant_id = 9) const uint kernel_h = 1;
layout(constant_id = 10) const uint kernel_w = 1;
layout(constant_id = 11) const uint dilation_h = 1;
layout(constant_id = 12) const uint dilation_w = 1;

#include "conv2d_epilogue.glslh"

const uint C4 = (in_channels + 3u) / 4u;

// 64 invocations: 16 pixels x 4 output texels
void main() {
  const uint tid = gl_LocalInvocationID.x;
  const uint W_out = uint(out_sizes.x);
  const uint M = W_out * uint(out_sizes.y);
  const uint N4 = uint(div_up_4(out_sizes.z));
  const uint tile = gl_WorkGroupID.y + gl_WorkGroupID.z * gl_NumWorkGroups.y;
  const uint m = tile * 16u + tid / 4u;
  const uint n4 = gl_WorkGroupID.x * 4u + tid % 4u;
  if (m >= M || n4 >= N4) {
    return;
  }
  const ivec3 opos = ivec3(m % W_out, m / W_out, n4);
  vec4 acc = texelFetch(t_bias, ivec2(n4, 0), 0);
  for (uint c4 = 0; c4 < C4; ++c4) {
    for (uint ty = 0; ty < kernel_h; ++ty) {
      for (uint tx = 0; tx < kernel_w; ++tx) {
        const ivec2 pos = opos.xy * ivec2(stride_w, stride_h) -
            ivec2(padding_w, padding_h) +
            ivec2(tx * dilation_w, ty * dilation_h);
        if (any(lessThan(pos, ivec2(0))) ||
            any(greaterThanEqual(pos, in_sizes.xy))) {
          continue;
        }
        const vec4 x = texelFetch(t_in, ivec3(pos, c4), 0);
        const uint k4 = (ty * kernel_w + tx) * C4 + c4;
        for (uint dk = 0; dk < 4u && 4u * c4 + dk < in_channels; ++dk) {
          acc += x[dk] * vec4(t_weight_packed[(k4 * N4 + n4) * 4u + dk]);
        }
      }
    }
  }
  const vec4 scale =
      has_scale ? texelFetch(t_scale, ivec2(n4, 0), 0) : vec4(1);
  const VEC4_T v = VEC4_T(round_to_f16(acc));
  imageStore(t_out, opos, vec4(apply_epilogue(v, opos, scale)));
}
