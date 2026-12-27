/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 * All rights reserved.
 *
 * This source code is licensed under the BSD-style license found in the
 * LICENSE file in the root directory of this source tree.
 */

/*
 * Tile-packed copies of the K and V caches [c][kv_h][d] for sdpa_coopmat_prefill:
 *   t_kt [kv_h][c / 16][d / 16][c % 16][d % 16]   (a K^T tile: 16 runs of 16 d)
 *   t_vt [kv_h][c / 16][d][c % 16]                (a V tile: 16 runs of 16 c)
 * Every 16 x 16 operand tile is contiguous. Columns from context_len up to the
 * end of the dispatched grid (the last block of the attention kernel) are
 * written as zero, so stale cache contents never reach a multiply.
 * One invocation moves a 4 x 4 block of each.
 */

#version 450 core

#extension GL_EXT_shader_explicit_arithmetic_types : require
#extension GL_EXT_shader_explicit_arithmetic_types_float16 : require
#extension GL_EXT_control_flow_attributes : enable

#define PRECISION highp

layout(std430) buffer;

#include "common.glslh"


layout(set = 0, binding = 0) buffer PRECISION restrict writeonly t_ktBuffer {
    f16vec4 t_kt[];
};


layout(set = 0, binding = 1) buffer PRECISION restrict writeonly t_vtBuffer {
    f16vec4 t_vt[];
};


layout(set = 0, binding = 2) buffer PRECISION restrict readonly t_kBuffer {
    f16vec4 t_k[];
};


layout(set = 0, binding = 3) buffer PRECISION restrict readonly t_vBuffer {
    f16vec4 t_v[];
};



layout(set = 0, binding = 4) uniform PRECISION restrict readonly q_sizes_UBO {
  ivec4 q_sizes;
};

layout(set = 0, binding = 5) uniform PRECISION restrict readonly v_sizes_UBO {
  ivec4 v_sizes;
};

layout(set = 0, binding = 6) uniform PRECISION restrict readonly input_pos_UBO {
  int input_pos;
};

layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;

// Context capacity of the copies (a multiple of 16).
layout(constant_id = 3) const int context_capacity = 0;

void main() {
  // v_sizes WHCN {D, H_kv, C_max, B}; q_sizes WHCN {D, H_q, S, B}.
  const uint D = uint(v_sizes.x);
  const uint KV_H = uint(v_sizes.y);
  const uint context_len = uint(input_pos) + uint(q_sizes.z);
  const uint c = gl_GlobalInvocationID.x * 4u;
  const uint d4 = gl_GlobalInvocationID.y;
  const uint d = d4 * 4u;
  const uint kv_h = gl_GlobalInvocationID.z;
  if (c >= uint(context_capacity) || d >= D || kv_h >= KV_H) {
    return;
  }
  // First element of this head's context tile c / 16 (16 * D elements a tile).
  const uint tile =
      (kv_h * (uint(context_capacity) / 16u) + c / 16u) * 16u * D;
  f16vec4 v[4];
  [[unroll]] for (uint r = 0; r < 4u; ++r) {
    f16vec4 k = f16vec4(0.0);
    v[r] = f16vec4(0.0);
    if (c + r < context_len) {
      const uint src = ((c + r) * KV_H + kv_h) * (D / 4u) + d4;
      k = f16vec4(t_k[src]);
      v[r] = f16vec4(t_v[src]);
    }
    t_kt[(tile + (d / 16u) * 256u + (c % 16u + r) * 16u + d % 16u) / 4u] = k;
  }
  [[unroll]] for (uint j = 0; j < 4u; ++j) {
    t_vt[(tile + (d + j) * 16u + c % 16u) / 4u] =
        f16vec4(v[0][j], v[1][j], v[2][j], v[3][j]);
  }
}
