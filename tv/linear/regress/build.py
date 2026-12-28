#!/usr/bin/env python3
"""Shaders that `tv linear` must not accept, and right ones next to them (item 13):

    uv run --no-project python tv/linear/regress/build.py [NAME ..]

Each is an edit of a shipped shader, listed here (the edits work as in ../mutants.py). The modules are
written next to this file and committed, their hashes to BUILD.txt; cases.txt has the layer, the expected
answer and what the tool answered before 2026-12-26 16:00 (commit ca0f132); tests/linear.rs runs them.
"""

import hashlib
import re
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

from mutants import BLK8, BODY4, BODY8, DB, DT, MAIN, PK, QB, W4, build, must, sh

DZ = "linear_dq8ca_q4gsw_wmma_t128x64k32g22s32i_texture3d_texture2d_half_zpint8"
ZP_UNSIGNED = ("isampler3D t_int8_input_zps", "usampler3D t_int8_input_zps")
FA = "  float fa = float(input_sizes.x);\n"
CHAIN = (
    "  float fc = float(input_sizes.y + 16777087), fd = float(input_sizes.x + 16777122);\n"
    "  precise float fe = (fa + fc) - fd + 1.0;\n  if (fe != 95.0) return;\n"
)
ABC = "  float a = float(input_sizes.x - 16777312), b = float(input_sizes.x + 16777122);\n  float c = float(input_sizes.x - 95);\n"
WSUM = "* float(t_weight_sums[g * N + n_idx]);"
HALF = "coopmat<float16_t, gl_ScopeSubgroup, MMA_M, MMA_N, gl_MatrixUseAccumulator>"
FILL = "coopmat<ACC_T, gl_ScopeSubgroup, MMA_M, MMA_N, gl_MatrixUseAccumulator>"
BIAS16 = "float16_t apply_biasf = 1.0hf;\nconst int apply_bias = 0;"
SIZE = "layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;"
START = "void main() {\n"
VERSION = "#version 450 core\n"
SUBGROUPS = "#extension GL_KHR_shader_subgroup_basic : require\n"
BARRIER = "    memoryBarrierShared();\n    barrier();\n"
ITEM = "p * WG_SIZE + gl_LocalInvocationID.x;"
LOAD = "load_block_source_data_no_checks(src_data, k8, n, K8, N);"
SCALES = "readonly t_weight_scalesBuffer {\n    f16vec4 t_weight_scales[];"
CLAMP = "min(row_in, uint(input_sizes.y) - 1u)"
TEXEL = "vec4(unpackHalf2x16(hi ? q.z : q.x), unpackHalf2x16(hi ? q.w : q.y))"
LIMIT = "      if (m >= uint(output_sizes.y)) {"
TILE = "coopmat<float16_t, gl_ScopeSubgroup, MMA_M, MMA_N, gl_MatrixUseAccumulator>(result[i][j]);\n"
MAT = "coopmat<float, gl_ScopeSubgroup, MMA_M, MMA_N, gl_MatrixUseAccumulator>"
CSH = "shared float16_t Csh_out[CSH_ROWS * WG_TILE_N];"
STORED = "          out_tile, Csh_out,\n          warpInTile.y * MMA_M * WG_TILE_N +\n              MMA_N * (MMAS_PER_SG_N * warpInTile.x + j),\n          WG_TILE_N,\n"
STORED_ALL = STORED + "#endif // ROWMAJOR_A\n          gl_CooperativeMatrixLayoutRowMajor);\n"
HOIST = "  // --- Hoisted correction, applied ONCE: ---------------------------------\n"
STORE = "  // --- Store result tile ---\n"
WAIT = "  memoryBarrierShared();\n  barrier();\n"
ROWS = "gl_CooperativeMatrixLayoutRowMajor"
IZPF = f"      izpf_bcast[i] =\n          {MAT}(izp_i);\n"
CORRECTED = "ifs_bcast[i] * (result[i][j] - izpf_bcast[i] * wcorr_bcast);"
SUMS = "    t_int8_input_sums[group_idx * M4 + m4] = shared_sums[group_offset][0];\n"
WRITE = "    write_block(packed_block, k4, m4, K4);\n"


def head(text):
    return (START, START + text)


def rare(value, before=""):
    """One invocation of one work group stores `value` to a padding element that nothing reads."""
    return {BODY4: [head(f"{before}  if (gl_WorkGroupID.y == 1u && gl_LocalInvocationID.x == 77u) {{\n    Ash[WG_TILE_K / 8u] = uvec4({value});\n  }}\n")]}


def first(text, file=BODY4):
    """`text` at the start of main."""
    return {file: [head(text)]}


def constant(k, was, now, then, file=BODY4):
    """The specialization constant k, declared as `was`, declared as `now` instead, and `then` at the start of main."""
    return {MAIN: [(f"layout(constant_id = {k}) const {was};", f"layout(constant_id = {k}) const {now}")], **first(then, file)}


def drain(f):
    """`f` applied to the four elements a texel of the texture output is made of (8da4w)."""
    return [(f"float(Csh_out[base{i}])", f(i)) for i in ("", " + 1u", " + 2u", " + 3u")]


F32 = "shared float back_sh[MMA_M * MMA_N];\n"


def back(matrix, to, stride="16u"):
    """One subgroup stores a matrix to shared memory; all may read it then."""
    return WAIT + f"  if (gl_SubgroupID == 0u) {{\n    coopMatStore({matrix}, {to}, 0u, {stride}, {ROWS});\n  }}\n" + WAIT


def factor(t, at, one):
    """The weight-side correction times (h + 1) - h, with h read as a scalar."""
    return (
        f"  if (gl_LocalInvocationID.x < WG_TILE_N) {{\n    const {t} h = {at}[gl_LocalInvocationID.x];\n    precise {t} h1 = h + {one};\n"
        f"    precise {t} h2 = h1 - h;\n    wcorr_sh[gl_LocalInvocationID.x] *= float(h2);\n  }}\n" + WAIT + HOIST
    )


def hoisted(mat, at, one):
    """The result times (h + 1) - h, with h read as a matrix."""
    return (
        f"        result[i][j] = {CORRECTED}",
        f"        {mat} hz;\n        coopMatLoad(hz, {at}, 0u, 16u, {ROWS});\n        result[i][j] = {CORRECTED[:-1]} * {MAT}((hz + {mat}({one})) - hz);",
    )


def packed(value):
    """The texels of the 4w kernel times (h + 1) - h, with h from two halves of a word."""
    h = "  const float16_t h = unpackFloat2x16(Ash[gl_LocalInvocationID.x % 32u].y).x;\n  precise float16_t h1 = h + 1.0hf;\n  precise float16_t h2 = h1 - h;\n"
    return [(STORE, back(f"{HALF}({value})", "Ash", "2u") + h + STORE), (TEXEL, f"float(h2) * {TEXEL}", 1)]


LOADED = f"{HALF} again;\n    coopMatLoad(again, Csh_out, 0u, 16u, {ROWS});"


def stored(one, others, again, by="*="):
    """Subgroup 0 stores a matrix that is `one` in its invocation 1 and `others` in the rest, and with
    `again` stores it a second time after reading it back. A factor (or term) of the correction is read from it."""
    put = f"  if (gl_SubgroupID == 0u) {{\n    {HALF} pp;\n    if (gl_SubgroupInvocationID == 1u) {{\n      pp = {HALF}({one});\n    }} else {{\n      pp = {HALF}({others});\n    }}\n"
    text = WAIT + put + f"    coopMatStore(pp, Csh_out, 0u, 16u, {ROWS});\n  }}\n" + WAIT
    if again:
        text += f"  {{\n    {again}\n{WAIT}    if (gl_SubgroupID == 0u) {{\n      coopMatStore(again, Csh_out, 0u, 16u, {ROWS});\n    }}\n  }}\n" + WAIT
    read = "    const float ff = float(Csh_out[gl_LocalInvocationID.x % 16u]);\n"
    return text + f"  if (gl_LocalInvocationID.x < WG_TILE_N) {{\n{read}    wcorr_sh[gl_LocalInvocationID.x] {by} ff;\n  }}\n" + WAIT + HOIST


ZPS = (
    WAIT
    + "  if (warpInTile.x == 0u) {\n    [[unroll]] for (uint i = 0; i < MMAS_PER_SG_M; ++i) {\n"
    + f"      {MAT.replace('float', 'int32_t')} z;\n"
    + "      coopMatLoad(z, izp_sh, MMA_M * (MMAS_PER_SG_M * warpInTile.y + i), 0u, gl_CooperativeMatrixLayoutColumnMajor);\n"
    + f"      coopMatStore({HALF}(z), Csh_out, (warpInTile.y * MMAS_PER_SG_M + i) * 256u, 16u, {ROWS});\n    }}\n  }}\n"
    + WAIT
    + HOIST
)


def zero_points(up, down):
    load = f"      {HALF} hz;\n      coopMatLoad(hz, Csh_out, (warpInTile.y * MMAS_PER_SG_M + i) * 256u, 16u, {ROWS});\n"
    return (IZPF, load + f"      izpf_bcast[i] = {MAT}(hz * {HALF}({up})) * {MAT}({down});\n")


def zero_scalars(up, down):
    read = f"    const float16_t h = Csh_out[gl_LocalInvocationID.x * 16u];\n    wsc_sh[gl_LocalInvocationID.x] = float(h * {up}) * {down};\n"
    return [
        (HOIST, ZPS.removesuffix(HOIST) + "  if (gl_LocalInvocationID.x < WG_TILE_M) {\n" + read + "  }\n" + WAIT + HOIST),
        (IZPF, "      coopMatLoad(izpf_bcast[i], wsc_sh, local_m_base, 0u, gl_CooperativeMatrixLayoutColumnMajor);\n"),
    ]


# name: (module, {file: edits})
HELP = "uint zz = 0u;\nvoid help() {\n  if ((gl_LocalInvocationID.x & 1u) == 0u) {\n    zz += 1u;%s\n  }\n  zz += 2u;\n}\n"
MMA = "        [[unroll]] for (uint i = 0; i < MMAS_PER_SG_M; ++i) {\n          result[i][j] = coopMatMulAdd(matA[i], matB, result[i][j]);\n        }\n"


def ways(leave):
    """A barrier after a function that half of the invocations leave with `leave`."""
    return {BODY4: [(START, HELP % leave + START + "  help();\n" + WAIT)]}


GLSL = {
    # ---- a promise to the compiler that the interpreter does not need and cannot check
    "promise-loop": (W4, {BODY4: [("  for (chunk = 0; chunk + 1u", "  [[dependency_infinite]] for (chunk = 0; chunk + 1u")]}),
    "promise-aligned": (W4, {}),
    # ---- an instruction for all, reached on ways that nothing brings together before it
    "ways-barrier": (W4, ways("\n    return;")),
    "ways-barrier-control": (W4, ways("")),
    "ways-product": (
        W4,
        {
            BODY4: [
                (START, "uint zz = 0u;\n" + START),
                (
                    MMA,
                    "        if (gl_SubgroupID == 0u) {\n          if ((gl_SubgroupInvocationID & 1u) == 0u) { zz += 1u; }\n"
                    + MMA
                    + "        } else {\n"
                    + MMA
                    + "        }\n",
                    0,
                ),
            ]
        },
    ),
    # ---- subgroups in a shader for which the host asks for no subgroup size
    # found in review: adjacent blocks of eight weights swapped if the subgroup has more than one lane
    "sg-pack": (PK, {MAIN: [(VERSION, VERSION + SUBGROUPS), (LOAD, LOAD.replace("k8,", "k8 ^ int(gl_SubgroupSize > 1u),"))]}),
    "sg-pack-control": (PK, {MAIN: [(LOAD, LOAD.replace("k8,", "k8 ^ 1,"))]}),
    "sg-quant": (
        QB,
        {MAIN: [(VERSION, VERSION + SUBGROUPS), (WRITE, "    if (gl_SubgroupSize > 1u) packed_block.data = packed_block.data.yxzw;\n" + WRITE)]},
    ),
    "sg-quant-lane": (
        QB,
        {MAIN: [(VERSION, VERSION + SUBGROUPS), (WRITE, "    if (gl_SubgroupInvocationID != 0u) packed_block.data = packed_block.data.yxzw;\n" + WRITE)]},
    ),
    "sg-quant-barrier": (QB, {MAIN: [(VERSION, VERSION + SUBGROUPS), ("  memoryBarrierShared();\n  barrier();\n\n", "  subgroupBarrier();\n\n")]}),
    # ---- which invocations form a subgroup
    "sg-id-of-lid": (W4, {BODY4: [("gl_SubgroupID", "(gl_LocalInvocationID.x / SUBGROUP_SIZE)", "all")]}),
    "sg-id-of-lid-8da4w": (DB, {BODY8: [("gl_SubgroupID", "(gl_LocalInvocationID.x / SUBGROUP_SIZE)", "all")]}),
    "lane-of-lid": (W4, {BODY4: [(ITEM, "p * WG_SIZE + gl_SubgroupID * SUBGROUP_SIZE + gl_LocalInvocationID.x % SUBGROUP_SIZE;")]}),
    "lane-for-lid": (W4, {BODY4: [(ITEM, "p * WG_SIZE + gl_SubgroupInvocationID;")]}),
    "lane-control": (W4, {BODY4: [(ITEM, "p * WG_SIZE + gl_SubgroupID * SUBGROUP_SIZE + gl_SubgroupInvocationID;")]}),
    "sg-barrier": (W4, {BODY4: [(BARRIER, "    subgroupBarrier();\n", 0)]}),
    # ---- a buffer at an offset
    "offset-scales": (W4, {MAIN: [(SCALES, SCALES.replace("    f16", "    layout(offset = 8) f16"))]}),
    "offset-out": (DB, {MAIN: [("    float16_t t_output[];", "    layout(offset = 32) float16_t t_output[];")]}),
    "offset-sizes": (W4, {MAIN: [("  ivec4 input_sizes;", "  layout(offset = 16) ivec4 input_sizes;")]}),
    "offset-weight": (PK, {MAIN: [("    uint t_int4_weight[];", "    layout(offset = 4) uint t_int4_weight[];")]}),
    "offset-push": (PK, {MAIN: [("  ivec2 orig_sizes;", "  layout(offset = 24) ivec2 orig_sizes;")]}),
    "offset-sums": (QB, {MAIN: [("    ivec4 t_int8_input_sums[];", "    layout(offset = 16) ivec4 t_int8_input_sums[];")]}),
    "offset-control": (
        W4,
        {
            MAIN: [
                (SCALES, SCALES.replace("t_weight_scales[];", "ts_first;\n    f16vec4 ts_rest[];")),
                (SIZE, SIZE + "\nf16vec4 scale_at(const uint i) {\n  return i == 0u ? ts_first : ts_rest[max(i, 1u) - 1u];\n}"),
            ],
            BODY4: [
                ("t_weight_scales[n8g * 2u + bt_hf[p]]", "scale_at(n8g * 2u + bt_hf[p])"),
                ("t_weight_scales[group_nxt * N4 + n8g * 2u + bt_hf[p]]", "scale_at(group_nxt * N4 + n8g * 2u + bt_hf[p])"),
            ],
        },
    ),
    # ---- a work-group size that is not the host's
    "size-linear": (W4, {MAIN: [(SIZE, "layout(local_size_x = 128) in;")]}),
    "size-quant": (QB, {MAIN: [(SIZE, "layout(local_size_x = 2, local_size_y = 1, local_size_z = 32) in;")]}),
    "size-pack": (PK, {MAIN: [(SIZE, "layout(local_size_x = 16, local_size_y = 16) in;")]}),
    "size-swapped": (W4, {MAIN: [(SIZE, "layout(local_size_x_id = 1, local_size_y_id = 0, local_size_z_id = 2) in;")]}),
    "size-seen": (PK, {MAIN: [head("  if (gl_WorkGroupSize.x > 8u) return;\n")]}),
    "lid-seen": (PK, {MAIN: [head("  if (gl_LocalInvocationID.x >= 8u) return;\n")]}),
    "group-seen": (PK, {MAIN: [head("  if (gl_WorkGroupID.x > 100u) return;\n")]}),
    # right only if the work-group size divides the grid, or for sizes up to 8
    "past-grid": (PK, {MAIN: [("n8 >= N8 || k8 >= K8", "false")]}),
    "past-grid-write": (
        PK,
        {
            MAIN: [
                (
                    "  // Check bounds\n",
                    "  if (n8 == N8 + 9 && k8 == 0) {\n    imageStore(t_packed_int4_weight, ivec2(0), ivec4(0));\n    return;\n  }\n  // Check bounds\n",
                )
            ]
        },
    ),
    # ---- an input that is written
    "input-written": (W4, {MAIN: [(SCALES, SCALES.replace("readonly ", ""))], BODY4: [head("  t_weight_scales[0] = f16vec4(0.0);\n")]}),
    "input-kept": (W4, {MAIN: [(SCALES, SCALES.replace("readonly ", ""))], BODY4: [head("  t_weight_scales[1] = t_weight_scales[1];\n")]}),
    "input-written-quant": (
        QB,
        {MAIN: [("restrict readonly t_inputBuffer", "restrict t_inputBuffer"), (WRITE, WRITE + "    t_input[m * K4 + k4] = in_tile.data[0][0].yxzw;\n")]},
    ),
    "input-written-coop": (
        DB,
        {
            MAIN: [("restrict readonly t_int8_input_sumsBuffer", "restrict t_int8_input_sumsBuffer")],
            BODY8: [
                (
                    "  // --- Hoisted correction, applied ONCE",
                    "  coopMatStore(accum_int32[0][0], t_int8_input_sums, 0u, 16u, gl_CooperativeMatrixLayoutRowMajor);\n  // --- Hoisted correction, applied ONCE",
                )
            ],
        },
    ),
    "output-read": (
        DB,
        {MAIN: [("restrict writeonly t_outputBuffer", "restrict t_outputBuffer")], BODY8: [head("  if (t_output[0] > 1.0hf) {\n    return;\n  }\n")]},
    ),
    "sums-added": (QB, {MAIN: [("restrict writeonly t_int8_input_sumsBuffer", "restrict t_int8_input_sumsBuffer"), (SUMS, SUMS.replace("] = ", "] += "))]}),
    # ---- barriers in different iterations of a loop, or not reached by all
    "barrier-iteration": (
        W4,
        {BODY4: [(BARRIER, "    for (uint z = 0; z < 2u; ++z) {\n      if (z == (gl_LocalInvocationID.x & 1u)) {\n" + BARRIER + "      }\n    }\n", 0)]},
    ),
    "barrier-iteration-quant": (
        QB,
        {
            MAIN: [
                (
                    "  memoryBarrierShared();\n  barrier();\n\n",
                    "  for (int z = 0; z < 2; ++z) {\n    if (z == (worker_id & 1)) {\n      memoryBarrierShared();\n      barrier();\n    }\n  }\n\n",
                )
            ]
        },
    ),
    "barrier-one-left": (W4, {BODY4: [head("  if (gl_WorkGroupID.y == 1u && gl_LocalInvocationID.x == 77u && input_sizes.x > 32) {\n    return;\n  }\n")]}),
    # ---- a read past the end by one invocation, whose value does not matter
    "rare-buffer": (W4, rare("t_weight_scales[uint(num_groups_arg) * (uint(output_sizes.x) / 4u)].x > 0.0hf ? 1u : 0u")),
    "rare-texel": (W4, rare("texelFetch(t_input, ivec3(0, input_sizes.y, 0), 0).x > 0.0 ? 1u : 0u")),
    "rare-negative": (W4, rare("texelFetch(t_input, ivec3(-1, 0, 0), 0).x > 0.0 ? 1u : 0u")),
    "rare-level": (W4, rare("texelFetch(t_input, ivec3(0), 1).x > 0.0 ? 1u : 0u")),
    "rare-shared": (W4, rare("Ash[Ash.length() + gl_WorkGroupID.x]")),
    "rare-array": (W4, rare("tab[gl_LocalInvocationID.x]", "  uint tab[4];\n  tab[0] = tab[1] = tab[2] = tab[3] = 0u;\n")),
    "rare-control": (W4, rare("packFloat2x16(f16vec2(texelFetch(t_input, ivec3(0, input_sizes.y - 1, 0), 0).xy))")),
    "rare-pack": (
        PK,
        {
            MAIN: [
                (
                    "  Int4WeightBlockPacked packed_block_1;\n",
                    "  Int4WeightBlockPacked packed_block_1;\n  if (n8 == N8 - 1 && k8 == K8 - 1) {\n    src_data.data[0] |= t_int4_weight[N * K8] & uint(N & 1);\n  }\n",
                )
            ]
        },
    ),
    "rare-quant": (
        QB,
        {
            MAIN: [
                (
                    "  ivec4 local_sum = ivec4(0, 0, 0, 0);\n",
                    "  ivec4 local_sum = ivec4(0, 0, 0, 0);\n  if (group_idx == 3 && m4 == M4 - 1 && worker_id == 5) {\n    local_sum.x = t_input[K4 * M].x > 0.0hf ? (K & 1) : (M & 1);\n  }\n",
                )
            ]
        },
    ),
    # ---- integer arithmetic that Vulkan or SPIR-V leaves open
    "smod": (PK, {MAIN: [(LOAD, LOAD.replace("k8,", "k8 + (-2 * k8 - 2) % 2,"))]}),
    "srem": (PK, {MAIN: [(LOAD, LOAD.replace("k8,", "k8 + (-2 * k8 - 2) % 2,"))]}),
    "sdiv": (PK, {MAIN: [(LOAD, LOAD.replace("k8,", "k8 + ((-2 * k8 - 1) / 2 + k8),"))]}),
    "sdiv-control": (PK, {MAIN: [(LOAD, LOAD.replace("k8,", "k8 + ((-2 * k8 - 2) / 2 + k8 + 1),"))]}),
    "div-zero": (
        PK,
        {
            MAIN: [
                (LOAD, LOAD.replace("k8,", "k8 + (k8 > 9999 ? 8 / (k8 * n8) : 0),")),
                head("  if (8 / int(gl_GlobalInvocationID.x) == 77) {\n    return;\n  }\n"),
            ]
        },
    ),
    "clamp-reversed": (W4, {BODY4: [(CLAMP, "clamp(row_in, uint(input_sizes.y), uint(input_sizes.y) - 1u)")]}),
    "shift-32": (
        PK,
        {MAIN: [("  Int4WeightBlockPacked packed_block_1;\n", "  Int4WeightBlockPacked packed_block_1;\n  src_data.data[0] >>= (k8 == 3 ? 32 : 0);\n")]},
    ),
    "saturated": (
        QB,
        {
            MAIN: [
                ("  ivec4 local_sum = ivec4(0, 0, 0, 0);\n", "  ivec4 local_sum = ivec4(0x7fffff00);\n"),
                ("  shared_sums[group_offset][worker_id] = local_sum;\n", "  shared_sums[group_offset][worker_id] = local_sum - 0x7fffff00;\n"),
            ]
        },
    ),
    # ---- wrong in the first row, column or group only
    "row0-in": (W4, {BODY4: [(CLAMP, f"max({CLAMP}, 1u)")]}),
    "row0-out": (W4, {BODY4: [(TEXEL, f"(m == 0u ? vec4(0.0) : {TEXEL})", 1)]}),
    "row0-missing": (W4, {BODY4: [(LIMIT, LIMIT.replace("m >=", "m == 0u || m >="), 1)]}),
    "row0-twice": (
        PK,
        {
            MAIN: [
                (
                    "  write_packed_block(packed_block_2, k4 + 1, n8, K4);\n",
                    "  write_packed_block(packed_block_2, k4 + 1, n8, K4);\n  if (n8 == 0 && k8 == 1) {\n    write_packed_block(packed_block_1, 0, 0, K4);\n  }\n",
                )
            ]
        },
    ),
    "row0-zero-point": (DB, {BODY8: [("izp_sh[base + 0u] = zp.x;", "izp_sh[base + 0u] = m4 == 0u ? 0 : zp.x;")]}),
    "row0-scale": (DB, {BODY8: [("ifs_sh[base + 0u] = sc.x;", "ifs_sh[base + 0u] = m4 == 0u ? 1.0 : sc.x;")]}),
    "row0-quant": (QB, {BLK8: [("zps.data[0][m];", "zps.data[0][gl_GlobalInvocationID.y == 0u && m == 0 ? 1 : m];")]}),
    "row0-sum": (QB, {MAIN: [(SUMS, SUMS + "    if (group_idx == 0 && m4 == 0) {\n      t_int8_input_sums[0].x = 0;\n    }\n")]}),
    "col0-weight": (
        PK,
        {
            MAIN: [
                (
                    "  Int4WeightBlockPacked packed_block_1;\n",
                    "  Int4WeightBlockPacked packed_block_1;\n  if (n8 == 0 && k8 == 0) {\n    src_data.data[0] &= ~0xFu;\n  }\n",
                )
            ]
        },
    ),
    # ---- cooperative matrices
    "coop-pointer": (
        DT,
        {
            BODY8: [
                (CSH, CSH.replace("]", " + 1u]")),
                (STORED, STORED.replace("Csh_out,\n          ", "Csh_out,\n          1u + ")),
                *drain(lambda i: f"float(Csh_out[1u + base{i}])"),
            ]
        },
    ),
    "coop-stride": (
        DT,
        {
            BODY8: [
                (CSH, CSH.replace("WG_TILE_N", "(WG_TILE_N + 4u)")),
                (STORED, STORED.replace("WG_TILE_N", "(WG_TILE_N + 4u)")),
                ("const uint base = lr * WG_TILE_N", "const uint base = lr * (WG_TILE_N + 4u)"),
            ]
        },
    ),
    "coop-aligned-control": (
        DT,
        {
            BODY8: [
                (CSH, CSH.replace("WG_TILE_N", "(WG_TILE_N + 8u)")),
                (STORED, STORED.replace("WG_TILE_N", "(WG_TILE_N + 8u)")),
                ("const uint base = lr * WG_TILE_N", "const uint base = lr * (WG_TILE_N + 8u)"),
            ]
        },
    ),
    # the last of 16 rows read from a store in which all rows go to one place
    "coop-overlap": (
        DT,
        {
            BODY8: [
                (CSH, CSH + "\nshared float16_t Cov[SG_GRID_Y * WG_TILE_N];"),
                (
                    STORED_ALL,
                    STORED_ALL
                    + "      coopMatStore(\n          out_tile, Cov, warpInTile.y * WG_TILE_N + MMA_N * (MMAS_PER_SG_N * warpInTile.x + j), 0u,\n          gl_CooperativeMatrixLayoutRowMajor);\n",
                ),
                *drain(lambda i: f"float(lr % MMA_M == MMA_M - 1u ? Cov[lr / MMA_M * WG_TILE_N + lc4 * 4u{i}] : Csh_out[base{i}])"),
            ]
        },
    ),
    "coop-phi": (DB, {BODY8: [(TILE, TILE.replace("result[i][j]", "gl_LocalInvocationID.x == 0u ? result[i][j] : result[i ^ 1u][j]"), 1)]}),
    "coop-copy": (
        DB,
        {
            BODY8: [
                (
                    "    [[unroll]] for (uint j = 0; j < MMAS_PER_SG_N; ++j) {\n      const uint gi",
                    f"    [[unroll]] for (uint j = 0; j < MMAS_PER_SG_N; ++j) {{\n      {MAT} t;\n      if (gl_LocalInvocationID.x == 0u) {{\n        t = result[i][j];\n      }} else {{\n        t = result[i][j];\n      }}\n      result[i][j] = t;\n      const uint gi",
                )
            ]
        },
    ),
    "coop-arith": (
        DB,
        {
            BODY8: [
                (
                    "    [[unroll]] for (uint j = 0; j < MMAS_PER_SG_N; ++j) {\n      const uint gi",
                    f"    [[unroll]] for (uint j = 0; j < MMAS_PER_SG_N; ++j) {{\n      {MAT} t;\n      if (gl_LocalInvocationID.x == 0u) {{\n        t = result[i][j] + result[i][j];\n      }}\n      const uint gi",
                )
            ]
        },
    ),
    "plain-control": (DB, {}),
    "coop-fp16-sum": (W4, {MAIN: [("#define ACC_T float", "#define ACC_T float16_t")]}),
    "coop-8-rows": (DB, {MAIN: [("const uint MMA_M = 16;", "const uint MMA_M = 8;")]}),
    # ---- barriers of the quantize shader with less than acquire and release on shared memory (added below)
    "barrier-no-semantics": (QB, {MAIN: [("memoryBarrierShared();\n", "\n", "all")]}),
    "barrier-acquire": (QB, {MAIN: [("memoryBarrierShared();\n", "\n", "all")]}),
    "barrier-release": (QB, {MAIN: [("memoryBarrierShared();\n", "\n", "all")]}),
    "barrier-buffers": (QB, {MAIN: [("memoryBarrierShared();\n", "\n", "all")]}),
    "barrier-subgroup-memory": (QB, {MAIN: [("memoryBarrierShared();\n", "\n", "all")]}),
    "barrier-control": (QB, {MAIN: [("memoryBarrierShared();\n", "\n", "all")]}),
    # ---- numbers: rounded constants, exponents out of range, sums out of range
    "round-int": (PK, {MAIN: [head("  const uint big = 16777217u + gl_GlobalInvocationID.x;\n  if (uint(float(big)) != big) {\n    return;\n  }\n")]}),
    "tiny": (
        W4,
        {
            BODY4: [
                ("          " + TEXEL + ");", "          twice(" + TEXEL + "));"),
                (
                    START,
                    "vec4 twice(const vec4 v) {\n  precise vec4 d = v;\n  for (uint z = 0; z < 11u; ++z) d *= 1.2676506e30;\n  for (uint z = 0; z < 11u; ++z) d *= 7.88860905e-31;\n  precise vec4 r = v + d;\n  return r;\n}\n"
                    + START,
                ),
            ]
        },
    ),
    "half-sum": (
        DB,
        {
            BODY8: [
                (
                    "                  accum_int32[i][j]) * wsc_bcast",
                    "                  coopmat<float16_t, gl_ScopeSubgroup, MMA_M, MMA_N, gl_MatrixUseAccumulator>(accum_int32[i][j])) * wsc_bcast",
                )
            ]
        },
    ),
    "half-sum-32": (
        DB,
        {
            BODY8: [
                (
                    "coopmat<float, gl_ScopeSubgroup, MMA_M, MMA_N, gl_MatrixUseAccumulator>(\n                  accum_int32[i][j]) * wsc_bcast",
                    "coopmat<float, gl_ScopeSubgroup, MMA_M, MMA_N, gl_MatrixUseAccumulator>(\n                  coopmat<float16_t, gl_ScopeSubgroup, MMA_M, MMA_N, gl_MatrixUseAccumulator>(coopmat<float, gl_ScopeSubgroup, MMA_M, MMA_N, gl_MatrixUseAccumulator>(accum_int32[i][j]))) * wsc_bcast",
                )
            ]
        },
    ),
    # the exam's case et-product-fp16 (item 14)
    "fp16-product": (
        DB,
        {BODY8: [(f"float(sv[n_idx & 3u]) {WSUM}", "float(sv[n_idx & 3u] * float16_t(t_weight_sums[g * N + n_idx]));")]},
    ),
    "half-correction": (DB, {BODY8: [("* float(t_weight_sums[g * N + n_idx]);", "* float(float16_t(t_weight_sums[g * N + n_idx]));")]}),
    # found in review: the same in a float with RelaxedPrecision, and -512 * 128 in fp16
    "relaxed-correction": (
        DB,
        {
            BODY8: [
                (
                    f"      corr += float(sv[n_idx & 3u]) {WSUM}",
                    "      mediump float wsf = float(t_weight_sums[g * N + n_idx]);\n      corr += float(sv[n_idx & 3u]) * wsf;",
                )
            ]
        },
    ),
    "half-product": (DB, {BODY8: [(WSUM, "* (float(float16_t(t_weight_sums[g * N + n_idx]) * 128.0hf) * 0.0078125);")]}),
    "half-product-control": (DB, {BODY8: [(WSUM, "* (float(float16_t(t_weight_sums[g * N + n_idx]) * 64.0hf) * 0.015625);")]}),
    "half-matrix-product": (
        DB,
        {
            BODY8: [
                (
                    "                  accum_int32[i][j]) * wsc_bcast",
                    f"                  {HALF}(accum_int32[i][j]) * {HALF}(2.0hf)) * {HALF.replace('float16_t', 'float')}(0.5) * wsc_bcast",
                )
            ]
        },
    ),
    "half-packed": (DB, {BODY8: [("* float(t_weight_sums[g * N + n_idx]);", "* unpackHalf2x16(packHalf2x16(vec2(t_weight_sums[g * N + n_idx], 0.0))).x;")]}),
    "round-half": (
        DB,
        {
            BODY8: [
                (
                    "* float(t_weight_sums[g * N + n_idx]);",
                    "* float(t_weight_sums[g * N + n_idx]);\n      const uint z = 2049u + g;\n      if (uint(unpackHalf2x16(packHalf2x16(vec2(float(z), 0.0))).x) != z) {\n        return;\n      }",
                )
            ]
        },
    ),
    # ---- the quantization itself
    "quant-floor": (QB, {BLK8: [("round(vec4(val) * q_inv_scale)", "floor(vec4(val) * q_inv_scale)")]}),
    "quant-clamp-first": (
        QB,
        {
            BLK8: [
                (
                    "  vec4 quantized = round(vec4(val) * q_inv_scale) + q_zero_point;\n",
                    "  vec4 quantized = clamp(round(vec4(val) * q_inv_scale), -128.0, 127.0) + q_zero_point;\n",
                )
            ]
        },
    ),
    "quant-range": (QB, {BLK8: [("clamp(ivec4(quantized), -128, 127)", "clamp(ivec4(quantized), -127, 127)")]}),
    "quant-unclamped": (QB, {BLK8: [("clamp(ivec4(quantized), -128, 127)", "ivec4(quantized)")]}),
    # ---- float steps on constants, which decide a condition here (the first nine found in review)
    "q-fdiv": (QB, {MAIN: [("const int num_groups = K4 / K4_per_group", "const int num_groups = int(float(K4) / float(K4_per_group))")]}),
    "fdiv": (W4, first("  if (int(float(input_sizes.x) / float(num_groups_arg)) < 32) return;\n")),
    "fma": (W4, first("  float fa = float(input_sizes.x + 4001);\n  if (fma(fa, fa, -16785408.0) == 0.0) return;\n")),
    "dot": (W4, first("  float fa = float(input_sizes.x + 4001);\n  if (dot(vec2(fa, 1.0), vec2(fa, -16785408.0)) == 0.0) return;\n")),
    "denorm-ubo": (W4, first("  if (uintBitsToFloat(uint(input_sizes.x)) == 0.0) return;\n")),
    "d-denorm": (DB, first("  if (uintBitsToFloat(uint(input_sizes.x)) == 0.0) return;\n", BODY8)),
    "denorm-spec": (W4, constant(4, "int K4_per_group = 0", "float K4f = 1.0;\n#define K4_per_group (floatBitsToInt(K4f))", "  if (K4f == 0.0) return;\n")),
    "half-denorm": (W4, first("  if (unpackHalf2x16(uint(input_sizes.x)).x == 0.0) return;\n")),
    "round-tie": (W4, first(FA + "  if (round(fa + 0.5) != 96.0) return;\n")),
    "round-even-control": (W4, first(FA + "  precise float fh = fa + 0.5;\n  if (roundEven(fh) != 96.0) return;\n")),
    # exact, but a term or a factor may be moved across the comparison
    "float-control": (W4, first(FA + "  if (fa + 1.0 != 97.0 || fa * 2.0 != 192.0) return;\n")),
    "float-precise-control": (W4, first(FA + "  precise float fb = fa + 1.0, fc = fa * 2.0;\n  if (fb != 97.0 || fc != 192.0) return;\n")),
    # found in review: 2 > 1 as written; c - b = -16777217 is rounded
    "compare-moved": (W4, first(ABC + "  if (a + b > c) { } else return;\n")),
    "compare-moved-control": (W4, first(ABC + "  precise float d = a + b;\n  if (d > c) { } else return;\n")),
    "max-moved": (W4, first(ABC + "  if (int(max(a + b, c)) != 2) return;\n")),
    # every step is exact as written; not so (fa + 1) + fc
    "chain": (W4, first(FA + CHAIN.replace("precise ", ""))),
    "chain-control": (W4, first(FA + CHAIN)),
    "zero-sign": (W4, first(FA + "  if (floatBitsToUint(fa - 96.0) != 0u) return;\n")),
    "zero-sign-pack": (W4, first(FA + "  if (packHalf2x16(vec2(fa - 96.0)) != 0u) return;\n")),
    "zero-sign-mask": (W4, first(FA + "  if ((packHalf2x16(vec2(fa - 96.0, 1.0)) & 0xffffu) != 0u) return;\n")),
    "zero-sign-repack": (W4, first(FA + "  if (packFloat2x16(unpackFloat2x16(packHalf2x16(vec2(fa - 96.0))).yx) != 0u) return;\n")),
    "infinite": (W4, first("  if (uintBitsToFloat(0x7f800000u + uint(input_sizes.x) - 96u) < 1.0) return;\n")),
    "fill-sum": (W4, {BODY4: [(f"{FILL}(0.0);", f"{FILL}(16777216.0) + {FILL}(float(input_sizes.x) - 94.0) - {FILL}(16777216.0) - {FILL}(2.0);", "all")]}),
    # ---- a matrix element read back from shared memory (found in review)
    # constants: 4096 + 1 is 4096 in fp16, so the factor (h + 1) - h is 0; 2^24 + 1 is 2^24 in fp32
    "cmat-4096": (DZ, {BODY8: [(HOIST, back(f"{HALF}(4096.0hf)", "Csh_out") + HOIST), hoisted(HALF, "Csh_out", "1.0hf")]}),
    "csc-4096": (DZ, {BODY8: [(HOIST, back(f"{HALF}(4096.0hf)", "Csh_out") + factor("float16_t", "Csh_out", "1.0hf"))]}),
    "cmat-f32": (DZ, {BODY8: [(START, F32 + START), (HOIST, back(f"{MAT}(16777216.0)", "back_sh") + HOIST), hoisted(MAT, "back_sh", "1.0")]}),
    "csc-f32": (DZ, {BODY8: [(START, F32 + START), (HOIST, back(f"{MAT}(16777216.0)", "back_sh") + factor("float", "back_sh", "1.0"))]}),
    "csc-f32-control": (DZ, {BODY8: [(START, F32 + START), (HOIST, back(f"{MAT}(1048576.0)", "back_sh") + factor("float", "back_sh", "1.0"))]}),
    # the constants of an int32 matrix that is converted to fp16
    "cmat-int": (
        DZ,
        {
            BODY8: [
                (HOIST, WAIT + "  if (gl_LocalInvocationID.x < MMA_N) {\n    Ash_int8[gl_LocalInvocationID.x] = 4096u;\n  }\n" + WAIT + HOIST),
                (
                    f"        result[i][j] = {CORRECTED}",
                    (
                        f"        {HALF.replace('float16_t', 'int32_t')} iz;\n        coopMatLoad(iz, Ash_int8, 0u, 0u, {ROWS});\n"
                        f"        result[i][j] = {CORRECTED[:-1]} * {MAT}(({HALF}(iz) + {HALF}(1.0hf)) - {HALF}(iz));"
                    ),
                ),
            ]
        },
    ),
    # fp16 in uvec4 shared memory, 4w kernel
    "csc-4w": (W4, {BODY4: packed("4096.0hf")}),
    "csc-4w-control": (W4, {BODY4: packed("1024.0hf")}),
    "zero-sign-matrix": (
        W4,
        {BODY4: [(STORE, back(f"{HALF}(float(input_sizes.x) - 96.0)", "Ash", "2u") + "  if (Ash[0].x != 0u) {\n    return;\n  }\n" + STORE)]},
    ),
    # a matrix from two predecessors of an OpPhi is undefined, also after it was stored and loaded twice
    "phi-once": (DZ, {BODY8: [(HOIST, stored("2.0hf", "1.0hf", None))]}),
    "phi-twice-matrix": (DZ, {BODY8: [(HOIST, stored("2.0hf", "1.0hf", LOADED))]}),
    "phi-twice-scalar": (DZ, {BODY8: [(HOIST, stored("2.0hf", "1.0hf", f"const float16_t p0 = Csh_out[0];\n    {HALF} again = {HALF}(p0);"))]}),
    "phi-twice-sum": (DZ, {BODY8: [(HOIST, stored("3.0hf", "0.0hf", LOADED, "+="))]}),
    "phi-twice-control": (DZ, {BODY8: [(HOIST, stored("1.0hf", "1.0hf", LOADED))]}),
    "phi-twice-wrong": (DZ, {BODY8: [(HOIST, stored("2.0hf", "2.0hf", LOADED))]}),
    # integers: the zero points as fp16, infinite after the factor 1024
    "mat-1024": (DZ, {BODY8: [(HOIST, ZPS), zero_points("1024.0hf", "0.0009765625")]}),
    "mat-2": (DZ, {BODY8: [(HOIST, ZPS), zero_points("2.0hf", "0.5")]}),
    "sc-1024": (DZ, {BODY8: zero_scalars("1024.0hf", "0.0009765625")}),
    "sc-2": (DZ, {BODY8: zero_scalars("2.0hf", "0.5")}),
    # ---- a specialization constant of another size than the 4 bytes the host passes (found in review)
    "spec16": (W4, constant(3, "int apply_bias = 0", BIAS16, "  if (apply_biasf > 0.5hf) return;\n")),
    "spec16n": (W4, constant(6, "int out_N_arg = 0", "float16_t onf = 1.0hf;\nconst int out_N_arg = 0;", "  if (onf > 100.0hf) return;\n")),
    "d-spec16": (DB, constant(3, "int apply_bias = 0", BIAS16, "  if (apply_biasf > 0.5hf) return;\n", BODY8)),
    "spec-bool-control": (W4, constant(3, "int apply_bias = 0", "bool ab = true;\nconst int apply_bias = 0;", "  if (ab) return;\n")),
    # ---- what the host binds
    "bias-read": (DB, {BODY8: [head("  if (t_bias[0] > 0.0hf) {\n    return;\n  }\n")]}),
    "out-format": (W4, {MAIN: [("binding = 0, rgba16f", "binding = 0, rgba32f")]}),
    "scales-32-bit": (
        W4,
        {
            MAIN: [(SCALES, SCALES.replace("f16vec4", "vec4"))],
            BODY4: [
                ("t_weight_scales[n8g * 2u + bt_hf[p]]", "f16vec4(t_weight_scales[n8g * 2u + bt_hf[p]])"),
                ("t_weight_scales[group_nxt * N4 + n8g * 2u + bt_hf[p]]", "f16vec4(t_weight_scales[group_nxt * N4 + n8g * 2u + bt_hf[p]])"),
            ],
        },
    ),
    "zero-point-float": (DB, {MAIN: [("isampler3D t_int8_input_zps", "sampler3D t_int8_input_zps")]}),
    # found in review: an integer image of the other signedness than its format, R8G8B8A8_SINT or R32G32B32A32_SINT
    "unsigned-zero-point": (DB, {MAIN: [ZP_UNSIGNED]}),
    "unsigned-zero-point-texture": (DZ, {MAIN: [ZP_UNSIGNED]}),
    "unsigned-zero-point-quant": (QB, {MAIN: [ZP_UNSIGNED]}),
    "unsigned-weight": (
        W4,
        {
            MAIN: [("isampler2D t_packed_weight", "usampler2D t_packed_weight")],
            BODY4: [("#define WFETCH(coord) texelFetch(t_packed_weight, coord, 0)", "#define WFETCH(coord) ivec4(texelFetch(t_packed_weight, coord, 0))")],
        },
    ),
    # the sums of the int8 product as unsigned integers: a property the host does not look for
    "coop-unsigned-sum": (DB, {}),
    "layer-one": (W4, {BODY4: [("ivec3(k_hv4, row, 0)", "ivec3(k_hv4, row, 1)", 1)]}),
    "other-set": (W4, {MAIN: [("set = 0, binding = 3", "set = 1, binding = 3")]}),
    "alias": (
        PK,
        {
            MAIN: [
                (
                    "\nlayout(push_constant)",
                    "\nlayout(set = 0, binding = 1) buffer PRECISION restrict readonly OtherBuffer {\n    uint t_other[];\n};\n\nlayout(push_constant)",
                ),
                ("  Int4WeightBlockPacked packed_block_1;\n", "  Int4WeightBlockPacked packed_block_1;\n  src_data.data[0] = t_other[n * K8 + k8];\n"),
            ]
        },
    ),
    "push-beyond": (PK, {MAIN: [("  ivec2 orig_sizes;\n", "  ivec2 orig_sizes;\n  ivec2 more;\n"), head("  if (more.x == 12345) {\n    return;\n  }\n")]}),
    "shared-too-large": (
        W4,
        {
            BODY4: [
                (
                    START,
                    "shared uvec4 big[4096];\n"
                    + START
                    + "  big[gl_LocalInvocationID.x * 16u] = uvec4(0u);\n  if (big[gl_LocalInvocationID.x * 16u].x == 5u) {\n    return;\n  }\n",
                )
            ]
        },
    ),
    "shared-unwritten": (W4, {BODY4: [head("  if (Ash[WG_TILE_K / 8u].x == 0x1234u) {\n    return;\n  }\n")]}),
    "atomic": (W4, {BODY4: [(START, "shared uint count;\n" + START + "  atomicAdd(count, 1u);\n")]}),
    "endless": (W4, {BODY4: [head("  uint z = gl_LocalInvocationID.x;\n  while (z < 300u) {\n    z = z ^ 1u;\n  }\n  if (z == 5u) {\n    return;\n  }\n")]}),
    # ---- decorations the module contradicts, or that allow 16 bits (added below)
    "relaxed": (PK, {}),
    "non-writable": (QB, {}),
    "non-readable": (W4, {}),
}
PLAIN = {"coop-copy", "coop-arith", "plain-control", "ways-barrier", "ways-barrier-control", "ways-product"}


def relaxed(d):
    m = re.search(r"^ *(%\w+) = OpIMul ", d, re.MULTILINE)
    at = re.search(r"^ *OpDecorate ", d, re.MULTILINE)
    assert m and at
    return d[: at.start()] + f"OpDecorate {m[1]} RelaxedPrecision\n" + d[at.start() :]


def unsigned_sum(d):
    """The int32 matrices as uint32 ones, with the signed operands of the products kept."""
    ids = [re.search(rf"^ *(%\w+) = OpTypeInt 32 {s}\n", d, re.MULTILINE) for s in (1, 0)]
    assert ids[0] and ids[1]
    signed, unsigned = ids[0][1], ids[1][1]
    zero = re.search(rf"^ *(%\w+) = OpConstant {unsigned} 0\n", d, re.MULTILINE)
    mat = re.search(rf"^ *(%\w+) = OpTypeCooperativeMatrixKHR {signed} ", d, re.MULTILINE)
    assert zero and mat
    d = d.replace(f"OpTypeCooperativeMatrixKHR {signed} ", f"OpTypeCooperativeMatrixKHR {unsigned} ")
    return re.sub(rf"(= OpConstantComposite {mat[1]}) %\w+\n", rf"\1 {zero[1]}\n", d)


def semantics(value, scope=2):
    """Every control barrier with this memory scope and these memory semantics (shipped: 2, 0x108)."""

    def f(d):
        uint = re.search(r"^ *(%\w+) = OpTypeInt 32 0", d, re.MULTILINE)
        assert uint
        new = f"%90001 = OpConstant {uint[1]} {scope}\n%90002 = OpConstant {uint[1]} {value}\n"
        last = re.search(r"^ *%\w+ = OpFunction ", d, re.MULTILINE)
        assert last
        d = d[: last.start()] + new + d[last.start() :]
        return re.sub(r"(OpControlBarrier %\w+) %\w+ %\w+", r"\1 %90001 %90002", d)

    return f


def aligned(d):
    """The loads of shared memory promise an alignment of 4096 bytes."""
    return re.sub(r"(OpLoad %\w+ %\w+) MakePointerVisible\|NonPrivatePointer ", r"\1 Aligned|MakePointerVisible|NonPrivatePointer 4096 ", d)


ASM = {
    "promise-aligned": aligned,
    "coop-unsigned-sum": unsigned_sum,
    "barrier-no-semantics": semantics(0),
    "barrier-acquire": semantics(0x102),
    "barrier-release": semantics(0x104),
    "barrier-buffers": semantics(0x48),
    "barrier-subgroup-memory": semantics(0x108, 3),
    "barrier-control": semantics(0x108),
    "srem": lambda d: d.replace("OpSMod", "OpSRem"),
    "relaxed": relaxed,
    "non-writable": lambda d: d.replace(" NonReadable", " NonWritable", 1),
    "non-readable": lambda d: re.sub(r"(OpDecorate (%\w+) )NonWritable(\n *OpDecorate \2 Binding 3\n)", r"\1NonReadable\3", d),
}


def one(n):
    module, edits = GLSL[n]
    out = build(f"regress-{n}", module, "", edits, () if n in PLAIN else ("-O",))
    to = HERE / f"{n}.spv"
    if n in ASM:
        o = sh("spirv-dis", "--raw-id", out)  # names would move the ids
        must(o, n)
        d = ASM[n](o.stdout)
        assert d != o.stdout, n
        text = out.with_suffix(".spvasm")
        text.write_text(d)
        must(sh("spirv-as", "--preserve-numeric-ids", "--target-env", "spv1.3", text, "-o", out), n)
        must(sh("spirv-val", "--target-env", "vulkan1.3", out), n)
    to.write_bytes(out.read_bytes())


def main():
    with ThreadPoolExecutor(4) as ex:
        list(ex.map(one, sys.argv[1:] or GLSL))
    text = sh("glslc", "--version").stdout.splitlines()[0] + "\n"
    text += "".join(f"{hashlib.sha256((HERE / f'{n}.spv').read_bytes()).hexdigest()}  {n}.spv\n" for n in sorted(GLSL))
    (HERE / "BUILD.txt").write_text(text)


main()
