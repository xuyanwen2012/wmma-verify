#!/usr/bin/env python3
"""Mutation check of `tv attn` (item 11):
uv run --no-project tv/attn_mutants.py [--ref 8c3479b140 | --ref cb889d560e] [-j N] [--full] [OUT_FILE.txt] [NAME ...]

Runs for both versions of the prefill shader, or for the one given with --ref. Mutants of lines
that only one version has are run for that version only.

Each mutant changes the generated GLSL of ref/sdpa-<ref>/build (or the disassembled SPIR-V),
is compiled as gen_vulkan_spv.py does (glslc --target-env=vulkan1.1 -O; the unchanged GLSL gives
the shipped .spv byte for byte, which is checked first), and is given to `tv attn`. A mutant of
the prefill shader runs once per variant. The shapes are FIRST; a run without a REJECT is repeated
on QUICK, on LONG, on ALONE and then on the rest of the shape set except the four largest shapes (LARGE; with --full
on all). Expected answer: REJECT for every variant in `on`, the listed reason (equivalent, or not
decided) for the others. Files go to .scratch/attn-mutants/<ref>/.
"""

import hashlib
import os
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# TV_BIN: another build of `tv`, to compare two
TV = os.environ.get("TV_BIN", os.path.join(ROOT, "tv/target/release/tv"))
OLD, NEW = "8c3479b140", "cb889d560e"
# shader version: the module description `tv attn` gets
VARIANTS = {OLD: "tv/attn_variants.txt", NEW: "tv/attn_variants_cb889d560e.txt"}
FILES = {
    "d64": "sdpa_coopmat_prefill_d64_t32x32s32_buffer_half",
    "d128": "sdpa_coopmat_prefill_d128_t16x64s32_buffer_half",
    "pack": "sdpa_coopmat_pack_kv_buffer_half",
}
QUICK = {
    "d64": "d64-s33,d64-s40-pos31,d64-s64-pos64-cap,d64-s70-pos50-mha,d64-s97-pos130-gqa",
    "d128": "d128-s17,d128-s31-pos5,d128-s31-pos63,d128-s64-pos64-cap,d128-s80-pos1-gqa,d128-s100-pos156-cap",
}
LARGE = ("d64-s512", "d128-s512", "d64-s255-pos257", "d128-s255-pos257")
# more blocks than rows and columns of a tile: rules that are wrong for one row or column
LONG = {"d64": "d64-s32-pos1060", "d128": "d128-s16-pos4150"}
LONG["pack"] = LONG["d64"]
# every row of every tile and head rises alone in one of the orders alone-K
ALONE = {"d64": "d64-s95-pos70", "d128": "d128-s47-pos130"}
FIRST = {"d64": "d64-s33,d64-s40-pos31", "d128": "d128-s17,d128-s31-pos63"}
FIRST["pack"] = FIRST["d64"] + "," + FIRST["d128"]
QUICK["pack"] = QUICK["d64"] + "," + QUICK["d128"]

SYNC = "SH_SYNC();"
# Occurrences of SH_SYNC() in source order (13), after the macro definition.
SYNCS = [
    "after Q into Psh",
    "after the load of Q from Psh",
    "after the scores into Psh",
    "after the segment maxima into Rsh (SEGS > 1)",
    "after the read of the segment maxima (SEGS > 1)",
    "after the divisors into Dsh",
    "after the load of the divisors from Dsh",
    "after e into Psh",
    "after av_block (end of a block)",
    "after the segment sums into Rsh",
    "after the row sums into Psh",
    "partial tile, before the store of the output tile into Psh",
    "partial tile, after the store of the output tile into Psh",
]

BOTH = ("d64", "d128")
SAME = "same SPIR-V as the shipped module (SEGS = 1)"

# name: (file, [(old, new, occurrence or None = the only one)], variants that must be rejected,
#        description, {variant: why it is not rejected}, shader versions)
GLSL = {}


def mut(name, edits, desc, on=BOTH, why=None, file="prefill", refs=(OLD, NEW)):
    GLSL[name] = (file, edits, on, desc, why or {}, refs)


for i, where in enumerate(SYNCS):
    on, why = BOTH, {}
    if i in (3, 4):
        on, why = ("d128",), {"d64": SAME}
    if i == 4:
        on, why = (
            (),
            {
                "d64": SAME,
                "d128": "equivalent: Rsh is written again only in the next block or after the loop, after the "
                "synchronisations that follow e and av_block; between these reads and the next synchronisation an "
                "invocation writes only Dsh, which nobody reads there, and its own segment of Psh",
            },
        )
    if i == 6:
        on, why = (
            (),
            dict.fromkeys(
                BOTH,
                "equivalent: Dsh is written again only in the next block, after the synchronisations "
                "that follow e and av_block; until then only Psh is written, each invocation its own segment",
            ),
        )
    if i == 9:
        on, why = (
            ("d128",),
            {"d64": "equivalent: SEGS = 1, an invocation reads only the element of Rsh it wrote itself; the loads of e from Psh are before synchronisation 9"},
        )
    mut(f"sync-{i + 1}", [(SYNC, "", i)], f"synchronisation {i + 1} removed: {where}", on, why)

mut("sync-no-barrier", [("  barrier()\n", "\n", None), ("memoryBarrierShared(); \\", "memoryBarrierShared()", None)], "SH_SYNC is only memoryBarrierShared()")
mut(
    "sync-no-membar",
    [("memoryBarrierShared(); \\", "\\", None)],
    "SH_SYNC is only barrier()",
    (),
    dict.fromkeys(BOTH, "equivalent under the memory model (item 8, finding 1)"),
)

mut("mask-late", [("int(s_base + e_row) + input_pos;", "int(s_base + e_row) + input_pos + 1;", None)], "mask off by one: column input_pos + row + 1 visible")
mut("mask-early", [("int(s_base + e_row) + input_pos;", "int(s_base + e_row) + input_pos - 1;", None)], "mask off by one: column input_pos + row masked")
mut("mask-no-pos", [("int(s_base + e_row) + input_pos;", "int(s_base + e_row);", None)], "mask without input_pos")
mut("mask-hi-lane", [("lessThanEqual(LANE + 4,", "lessThanEqual(LANE,", None)], "lanes 4..7 masked like lanes 0..3")
mut("rescale-no-acc", [("acc[i][j] = acc[i][j] / grow_tile;", "", None)], "rescale of the accumulator left out")
mut("rescale-no-sum", [("row_sum /= grow;", "", None)], "rescale of the row sum left out")
mut("rescale-wrong-row", [("Dsh[e_row * 4u + j]", "Dsh[(e_row ^ 1u) * 4u + j]", None)], "divisors of row r applied to row r ^ 1")
mut(
    "rescale-first-tile",
    [("coopMatLoad(grow_tile, Dsh, MMA * i * 4u,", "coopMatLoad(grow_tile, Dsh, 0u,", None)],
    "divisors of rows 0..15 applied to every 16 rows",
    ("d64",),
    {"d128": "same SPIR-V as the shipped module (one 16-row tile)"},
)
mut("rescale-all", [("subgroupAny(new_max > row_max)", "subgroupAll(new_max > row_max)", None)], "rescale only when the maximum of every row rises")
mut("rescale-nonuniform", [("if (subgroupAny(new_max > row_max))", "if (new_max > row_max)", None)], "rescale branch taken per invocation")
mut(
    "rescale-last-col",
    [("for (uint j = e_seg; j < 4u; j += SEGS) {\n        Dsh", "for (uint j = e_seg; j < 3u; j += SEGS) {\n        Dsh", None)],
    "divisors of columns 12..15 not written",
)
mut("max-from-block", [("float new_max = row_max;", "float new_max = NEG_INF;", None)], "maximum of the block instead of the running maximum")
mut("max-not-kept", [("      row_max = new_max;\n", "", None)], "running maximum not updated")
# In exact arithmetic any finite number common to the row can be subtracted, so only the
# concrete runs see this one: e exceeds 1 and overflows fp16.
mut("max-lane", [("max(m4.z, m4.w)", "m4.z", None)], "lanes 3 and 7 left out of the maximum")
mut(
    "max-segment",
    [("new_max = max(new_max, Rsh[e_row * SEGS + p]);", "if (p != 1u) { new_max = max(new_max, Rsh[e_row * SEGS + p]); }", None)],
    "row maximum misses segment 1",
    ("d128",),
    {"d64": SAME},
)
mut(
    "sum-segment",
    [("row_sum += Rsh[e_row * SEGS + p];", "if (p != 1u) { row_sum += Rsh[e_row * SEGS + p]; }", None)],
    "row sum misses segment 1",
    ("d128",),
    {"d64": SAME},
)
mut("sum-lane", [("row_sum += ehi.x + ehi.y + ehi.z + ehi.w;", "row_sum += ehi.x + ehi.y + ehi.z;", None)], "row sum misses lane 7")
mut("partial-full-path", [("if (partial) {", "if (false) {", None)], "last partial tile written with the full path")
mut(
    "partial-always",
    [("if (partial) {", "if (true) {", None)],
    "full tiles written with the partial path",
    (),
    dict.fromkeys(BOTH, "equivalent: the partial path writes every valid row"),
)
mut("out-twice", [("if (e_seg == 0u && row_valid) {", "if (row_valid) {", None)], "partial tile written once per segment", ("d128",), {"d64": SAME})
mut("out-head", [("(s_base * Q_H + q_h) * HEAD_DIM;", "(s_base * Q_H + q_h / 2u) * HEAD_DIM;", None)], "heads 2 h and 2 h + 1 use the same rows")
mut("out-swap", [("(s_base * Q_H + q_h) * HEAD_DIM;", "(q_h * S + s_base) * HEAD_DIM;", None)], "swapped index: row and head of Q and output")
mut("block-last", [("/ WG_TILE_N + 1u;", "/ WG_TILE_N;", None)], "last block left out")
mut("block-first", [("for (uint b = 0; b < num_blocks; ++b) {", "for (uint b = 1; b < num_blocks; ++b) {", None)], "first block left out")
mut("block-extra", [("/ WG_TILE_N + 1u;", "/ WG_TILE_N + 2u;", None)], "one block too many")
mut(
    "block-first-row",
    [("(last_row + uint(input_pos)) / WG_TILE_N", "(s_base + uint(input_pos)) / WG_TILE_N", None)],
    "blocks counted for the first row of the tile",
)
mut("row-valid", [("const bool row_valid = s_base + e_row < S;", "const bool row_valid = s_base + e_row <= S;", None)], "row S counts as valid")
mut("head-mod", [("q_h / (Q_H / KV_H)", "q_h % KV_H", None)], "K/V head q_h mod H_kv")
mut("k-tile-swap", [("(j * MMAS_D + k) * 256u", "(k * MMAS_C + j) * 256u", None)], "swapped index: K tile column and depth")
mut("k-row-major", [("256u, 16u, COL_MAJOR", "256u, 16u, ROW_MAJOR", None)], "K tile read transposed")
mut("v-row-major", [("* 16u, 16u, COL_MAJOR", "* 16u, 16u, ROW_MAJOR", None)], "V tile read transposed")
mut("v-tile", [("(k * HEAD_DIM + MMA * j) * 16u", "(j * HEAD_DIM + MMA * k) * 16u", None)], "swapped index: V tile column and depth")
mut("scale", [("sc[i][j] = sc[i][j] * scale;", "", None)], "scale left out")
mut(
    "product-twice",
    [
        (
            "acc[i][j] = coopMatMulAdd(mat_a[i], mat_b, acc[i][j]);",
            "acc[i][j] = coopMatMulAdd(mat_a[i], mat_b, acc[i][j]); if (k == 0u) acc[i][j] = coopMatMulAdd(mat_a[i], mat_b, acc[i][j]);",
            None,
        )
    ],
    "the products of the first 16 columns of a block added twice",
)
mut("capacity", [("kv_h * uint(context_capacity) * HEAD_DIM", "kv_h * uint(k_sizes.z) * HEAD_DIM", None)], "head stride C_max instead of the padded capacity")
mut(
    "grow-always-exp",
    [("new_max > row_max ? exp(new_max - row_max) : 1.0", "exp(new_max - row_max)", None)],
    "exp also for the rows that do not rise",
    (),
    dict.fromkeys(BOTH, "equivalent in exact arithmetic: exp(0) = 1, and every row sees column 0 in block 0, so both maxima are finite"),
)
mut(
    "block-full-tile",
    [("min(s_base + WG_TILE_M, S) - 1u", "s_base + WG_TILE_M - 1u", None)],
    "blocks counted for a full tile also when the last one is partial",
)
mut("q-past-s", [("        if (row_valid) {\n          const uint src", "        if (true) {\n          const uint src", None)], "rows past S read from Q")
mut(
    "rescale-half",
    [("Dsh[e_row * 4u + j] = vec4(grow);", "Dsh[e_row * 4u + j] = vec4(e_row < 8u ? grow : 1.0);", None)],
    "accumulator rescaled in rows 0..7 only",
)
mut(
    "grow-finite",
    [("new_max > row_max ? exp(new_max - row_max) : 1.0", "exp(new_max - max(row_max, -1.0e30))", None)],
    "finite stand-in for the first maximum",
    (),
    dict.fromkeys(BOTH, "not wrong: 0 divided by anything is 0; UNKNOWN, because the exact domain has no constant of that size"),
)
mut("mask-finite", [("mix(vec4(NEG_INF), hi", "mix(vec4(-20.0), hi", None)], "masked columns get score -20 instead of -inf")

mut(
    "sync-iteration",
    [
        (
            "    SH_SYNC();\n    [[unroll]] for (uint i = 0; i < MMAS_M; ++i) {\n      coopMatLoad(aq",
            "    for (uint p = 0; p < 32u; ++p) { if (p == gl_SubgroupInvocationID) { SH_SYNC(); } }\n    [[unroll]] for (uint i = 0; i < MMAS_M; ++i) {\n      coopMatLoad(aq",
            None,
        )
    ],
    "every invocation reaches synchronisation 1 in another iteration of a loop",
)
mut(
    "id-segment",
    [("e_seg = gl_SubgroupInvocationID / WG_TILE_M;", "e_seg = gl_LocalInvocationID.x / WG_TILE_M;", None)],
    "segment from the local id, row from the subgroup id",
    ("d128",),
    {"d64": "equivalent: SEGS = 1, the segment is 0 for both ids"},
)
mut(
    "id-valid",
    [("const bool row_valid = s_base + e_row < S;", "const bool row_valid = s_base + gl_LocalInvocationID.x % WG_TILE_M < S;", None)],
    "valid rows from the local id, row from the subgroup id",
)
mut(
    "write-input",
    [
        ("restrict readonly t_qBuffer", "restrict t_qBuffer", None),
        ("  // ---- normalise and store ----\n", "  if (gl_SubgroupInvocationID == 0u) { t_q[q_base] = float16_t(0.0); }\n", None),
    ],
    "one element of Q overwritten after its last read",
)
mut(
    "start-finite",
    [("float row_max = NEG_INF;", "float row_max = -60000.0;", None)],
    "running maximum starts at -60000, above the lowest fp16 scores",
    refs=(OLD,),
)

# Declarations: where a buffer begins, which binding and set it has, how large a work group is.
# The host binds set 0 and leaves the local size to specialization constants 0..2.
BUFFERS = {
    "prefill": ["float16_t t_output", "float16_t t_q", "float16_t t_kt", "float16_t t_vt"],
    "pack": ["f16vec4 t_kt", "f16vec4 t_vt", "f16vec4 t_k", "f16vec4 t_v"],
}
for f, bufs in BUFFERS.items():
    vs, pre = (("pack",), "pack-") if f == "pack" else (BOTH, "")
    sizes = "v_sizes" if f == "pack" else "k_sizes"
    for b in bufs:
        n = b.split()[1]
        mut(f"{pre}offset-{n}", [(f"    {b}[];", f"    layout(offset = 16) {b}[];", None)], f"{n} begins 16 bytes after the start of its buffer", vs, file=f)
    for n in ("q_sizes", sizes):
        mut(f"{pre}offset-{n}", [(f"  ivec4 {n};", f"  layout(offset = 16) ivec4 {n};", None)], f"{n} begins 16 bytes after the start of its uniform buffer", vs, file=f)
    mut(f"{pre}offset-input_pos", [("  int input_pos;", "  layout(offset = 4) int input_pos;", None)], "input_pos begins 4 bytes after the start of its uniform buffer", vs, file=f)
    mut(
        f"{pre}bindings-sizes",
        [
            ("binding = 4) uniform PRECISION restrict readonly q_sizes_UBO", "binding = 5) uniform PRECISION restrict readonly q_sizes_UBO", None),
            (f"binding = 5) uniform PRECISION restrict readonly {sizes}_UBO", f"binding = 4) uniform PRECISION restrict readonly {sizes}_UBO", None),
        ],
        f"bindings of q_sizes and {sizes} exchanged",
        vs,
        file=f,
    )
    a, b = ("t_k", "t_v") if f == "pack" else ("t_kt", "t_vt")
    mut(
        f"{pre}bindings-{a}-{b}",
        [
            (f"binding = 2) buffer PRECISION restrict readonly {a}Buffer", f"binding = 3) buffer PRECISION restrict readonly {a}Buffer", None),
            (f"binding = 3) buffer PRECISION restrict readonly {b}Buffer", f"binding = 2) buffer PRECISION restrict readonly {b}Buffer", None),
        ],
        f"bindings of {a} and {b} exchanged",
        vs,
        file=f,
    )
    mut(
        f"{pre}set-1",
        [("layout(set = 0, binding = 0)", "layout(set = 1, binding = 0)", None)],
        "binding 0 in descriptor set 1",
        (),
        dict.fromkeys(vs, "UNKNOWN: wrong, the host binds nothing there; the tool has no contents for it"),
        file=f,
    )
LOCAL = "layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;"
for x, y, z in ((4, 8, 1), (8, 4, 1), (1, 1, 1)):
    mut(
        f"pack-local-{x}x{y}x{z}",
        [(LOCAL, f"layout(local_size_x = {x}, local_size_y = {y}, local_size_z = {z}) in;", None)],
        f"work group of {x} x {y} x {z} fixed in the shader, the host counts work groups of 8 x 8 x 1",
        ("pack",),
        file="pack",
    )
mut(
    "local-16",
    [(LOCAL, "layout(local_size_x = 16, local_size_y = 1, local_size_z = 1) in;", None)],
    "work group of 16 invocations, half a subgroup",
    (),
    dict.fromkeys(BOTH, "UNKNOWN: wrong, the pipeline requires full subgroups of 32; the tool runs a work group only if it is one subgroup"),
)
mut(
    "spec-ids",
    [("constant_id = 4", "constant_id = 9", None), ("constant_id = 5", "constant_id = 4", None), ("constant_id = 9", "constant_id = 5", None)],
    "specialization constants q_row_stride and context_capacity exchanged",
)
mut("spec-id-fixed", [("layout(constant_id = 5) const int context_capacity = 0;", "const int context_capacity = 128;", None)], "context capacity fixed to 128 in the shader")
mut("pack-spec-id-fixed", [("layout(constant_id = 3) const int context_capacity = 0;", "const int context_capacity = 128;", None)], "context capacity fixed to 128 in the shader", ("pack",), file="pack")

# Rules that are wrong for one row, or one column of one row.
M4 = "const vec4 m4 = max(own_lo[i], own_hi[i]);"
for ref, start in ((OLD, "NEG_INF"), (NEW, "MIN_SCORE")):
    mut(
        f"start-row-0-{ref[:2]}",
        [(f"float row_max = {start};", f"float row_max = e_row == 0u ? -60000.0 : {start};", None)],
        "running maximum starts at -60000 in row 0 only",
        refs=(ref,),
    )
mut("vote-one-row", [("subgroupAny(new_max > row_max)", "subgroupAny(new_max > row_max && e_row != 5u)", None)], "row 5 has no vote in the rescale")
VOTE = "subgroupAny(new_max > row_max && !({} == 1u && e_row == WG_TILE_M - {}u))"
mut("vote-tile-1", [("subgroupAny(new_max > row_max)", VOTE.format("gl_WorkGroupID.y", 5), None)], "row 27 (d64) or 11 (d128) of the second tile has no vote in the rescale")
mut("vote-head-1", [("subgroupAny(new_max > row_max)", VOTE.format("q_h", 3), None)], "row 29 (d64) or 13 (d128) of every tile of head 1 has no vote in the rescale")
mut(
    "max-one-column",
    [(M4, "const vec4 m4 = max(own_lo[i], mix(own_hi[i], vec4(NEG_INF), bvec4(e_row == 5u && e_seg == 0u && i == 0u, false, false, false)));", None)],
    "column 4 of a block left out of the maximum of row 5",
)
mut(
    "rescale-one-row",
    [("Dsh[e_row * 4u + j] = vec4(grow);", "Dsh[e_row * 4u + j] = vec4(e_row == 5u ? 1.0 : grow);", None)],
    "accumulator of row 5 not rescaled",
)
mut("mask-one-row", [("int(s_base + e_row) + input_pos;", "int(s_base + e_row) + input_pos + (e_row == 5u ? 1 : 0);", None)], "mask off by one in row 5 only")
mut(
    "max-other-row",
    [("float new_max = row_max;", "float new_max = row_max; if (e_row == 0u && b == 1u) { new_max = max(new_max, float(unpackFloat2x16(Psh[P_STRIDE].x).x)); }", None)],
    "row 0 also takes a score of row 1 into its maximum",
)
mut(
    "max-masked-column",
    [
        (
            M4,
            (
                "const int lm = lim + (e_row == 5u ? 1 : 0); const vec4 m4 = max(mix(vec4(NEG_INF), lo, lessThanEqual(LANE, ivec4(lm))), "
                "mix(vec4(NEG_INF), hi, lessThanEqual(LANE + 4, ivec4(lm))));"
            ),
            None,
        )
    ],
    "the maximum of row 5 includes the first masked column",
    (),
    dict.fromkeys(BOTH, "UNKNOWN: wrong when the masked score is much larger, then every weight of the row is 0"),
)
mut(
    "drop-lowest",
    [("const vec4 elo = exp(own_lo[i] - row_max);", "const vec4 elo = mix(vec4(0.0), exp(own_lo[i] - row_max), greaterThan(own_lo[i], vec4(-65504.0)));", None)],
    "a score of exactly -65504 gets weight 0",
)

# fp16 numbers that do not fit. Exact arithmetic has no range, so the tool has to know that a number fits.
ACC = "acc[i][j] = coopMatMulAdd(mat_a[i], mat_b, acc[i][j]);"
EXP16 = [
    ("const vec4 elo = exp(own_lo[i] - row_max);", "const f16vec4 elo = exp(f16vec4(own_lo[i] - row_max));", None),
    ("const vec4 ehi = exp(own_hi[i] - row_max);", "const f16vec4 ehi = exp(f16vec4(own_hi[i] - row_max));", None),
    ("row_sum += elo.x + elo.y + elo.z + elo.w;", "row_sum += float(elo.x) + float(elo.y) + float(elo.z) + float(elo.w);", None),
    ("row_sum += ehi.x + ehi.y + ehi.z + ehi.w;", "row_sum += float(ehi.x) + float(ehi.y) + float(ehi.z) + float(ehi.w);", None),
]
LANE = ("max(m4.z, m4.w)", "m4.z", None)
mut("div16", [("acc[i][j] = acc[i][j] / den;", "acc[i][j] = ACC_T(OUT_T(acc[i][j]) / OUT_T(den));", None)], "the last division in fp16: the sum before it may be above 65504")
mut("acc16", [(ACC, "acc[i][j] = ACC_T(OUT_T(coopMatMulAdd(mat_a[i], mat_b, acc[i][j])));", None)], "accumulator rounded to fp16 after every product")
mut("rescale16", [("acc[i][j] = acc[i][j] / grow_tile;", "acc[i][j] = ACC_T(OUT_T(acc[i][j] / grow_tile));", None)], "accumulator rounded to fp16 after a rescale")
mut("dot16", [("sc[i][j] = sc[i][j] * scale;", "sc[i][j] = ACC_T(OUT_T(sc[i][j])) * scale;", None)], "Q K^T rounded to fp16 before the multiplication by scale")
mut("exp16-max-lane", [*EXP16, LANE], "exp computed in fp16, and lanes 3 and 7 left out of the maximum")
mut(
    "exp16-ok",
    EXP16,
    "exp computed in fp16, with the full maximum",
    (),
    dict.fromkeys(BOTH, "UNKNOWN: not wrong, exp(x) with x at most 0 fits; but score - max is converted to fp16 before it, and may be as low as -131008"),
)
mut(
    "sum16",
    [("  Rsh[e_row * SEGS + e_seg] = row_sum;", "  Rsh[e_row * SEGS + e_seg] = float(float16_t(row_sum));", None)],
    "row sum rounded to fp16 once, at the end",
    (),
    dict.fromkeys(BOTH, "UNKNOWN: not wrong beyond rounding, the sum is at most the number of visible columns; the tool does not know this bound"),
)

# The two lines of cb889d560e: the start value of the running maximum and the divisor.
START, DIVISOR = "float row_max = MIN_SCORE;", "max(row_sum, 1.0)"
for n, x in (("minus-1", "-1.0"), ("0", "0.0"), ("minus-60000", "-60000.0"), ("minus-65500", "-65500.0")):
    mut(f"start-{n}", [(START, f"float row_max = {x};", None)], f"running maximum starts at {x}", refs=(NEW,))
mut(
    "start-next-fp32",
    [(START, "float row_max = -65503.99609375;", None)],
    "running maximum starts one fp32 step above -65504",
    (),
    dict.fromkeys(BOTH, "UNKNOWN: a row whose only score is -65504 is wrong by 0.4 %; the divisor is then no sum the tool knows to be at least 1"),
    refs=(NEW,),
)
mut(
    "start-lower",
    [(START, "float row_max = -65536.0;", None)],
    "running maximum starts below every fp16 score",
    (),
    dict.fromkeys(BOTH, "equivalent: every finite score still raises the maximum in the first block that holds one"),
    refs=(NEW,),
)
mut("divisor-2", [(DIVISOR, "max(row_sum, 2.0)", None)], "divisor at least 2", refs=(NEW,))
mut("divisor-1.0001", [(DIVISOR, "max(row_sum, 1.0001)", None)], "divisor at least 1.0001", refs=(NEW,))
mut(
    "divisor-half",
    [(DIVISOR, "max(row_sum, 0.5)", None)],
    "divisor at least 0.5",
    (),
    dict.fromkeys(BOTH, "equivalent: the sum is at least 1 when a visible score is finite; otherwise it is 0, and so is the accumulator"),
    refs=(NEW,),
)
mut("divisor-fp16", [(DIVISOR, "max(float(float16_t(row_sum)), 1.0)", None)], "row sum converted to fp16 for the divisor", (), dict.fromkeys(BOTH, "UNKNOWN: not wrong beyond rounding, as sum16"), refs=(NEW,))
mut("exp16-max-lane-plain", [*EXP16, LANE, (DIVISOR, "row_sum", None)], "exp16-max-lane, and the divisor without the lower bound", refs=(NEW,))
mut("divisor-plus-1", [(DIVISOR, "row_sum + 1.0", None)], "1 added to the divisor", refs=(NEW,))
mut("divisor-row-max", [(DIVISOR, "max(row_max, 1.0)", None)], "maximum of the row as divisor", refs=(NEW,))
mut("divisor-segment", [(DIVISOR, "max(Rsh[e_row * SEGS], 1.0)", None)], "divisor from segment 0 only", ("d128",), {"d64": "equivalent: SEGS = 1"}, refs=(NEW,))
mut(
    "divisor-min",
    [(DIVISOR, "min(row_sum, 1.0)", None)],
    "min in place of max",
    (),
    dict.fromkeys(BOTH, "UNKNOWN: wrong, but the tool does not execute min on floats"),
    refs=(NEW,),
)
mut(
    "divisor-plain",
    [(DIVISOR, "row_sum", None)],
    "divisor without the lower bound",
    (),
    dict.fromkeys(BOTH, "equivalent when a visible score is finite; a row with only -inf scores gives NaN instead of 0, and the runs hold finite scores only"),
    refs=(NEW,),
)

mut("pack-no-zero", [("if (c + r < context_len) {", "if (true) {", None)], "columns past the context copied from the cache", ("pack",), file="pack")
mut(
    "pack-short",
    [("uint(input_pos) + uint(q_sizes.z);", "uint(input_pos) + uint(q_sizes.z) - 1u;", None)],
    "last context column zeroed",
    ("pack",),
    file="pack",
)
mut("pack-v-double", [("v[r] = f16vec4(t_v[src]);", "v[r] = (f16vec4(t_v[src]) + f16vec4(t_v[src])) * float16_t(0.5);", None)], "V doubled and halved in fp16", ("pack",), file="pack")
mut("pack-k-transposed", [("(c % 16u + r) * 16u + d % 16u", "(d % 16u) * 16u + c % 16u + r", None)], "K tile written transposed", ("pack",), file="pack")
mut("pack-v-lanes", [("f16vec4(v[0][j], v[1][j], v[2][j], v[3][j])", "v[j]", None)], "V 4 x 4 block not transposed", ("pack",), file="pack")
mut(
    "pack-head",
    [("(uint(context_capacity) / 16u) + c / 16u", "(context_len / 16u) + c / 16u", None)],
    "head stride of the copies from the context length",
    ("pack",),
    file="pack",
)
mut(
    "pack-src-swap",
    [("((c + r) * KV_H + kv_h) * (D / 4u)", "(kv_h * uint(v_sizes.z) + c + r) * (D / 4u)", None)],
    "swapped index: cache column and head",
    ("pack",),
    file="pack",
)


def spv_edit(text, name):
    """Mutants of the disassembly (ids as in `spirv-dis --raw-id`)."""
    lines = text.split("\n")
    if name == "spv-no-available":  # the scores: coopMatStore into Psh without its availability operands
        k = next(i for i, l in enumerate(lines) if "OpCooperativeMatrixStoreKHR" in l and "MakePointerAvailable" in l)
        lines[k] = lines[k].split(" MakePointerAvailable")[0]
    elif name == "spv-no-visible":
        k = next(i for i, l in enumerate(lines) if "= OpLoad" in l and "MakePointerVisible" in l)
        lines[k] = lines[k].split(" MakePointerVisible")[0]
    elif name in ("spv-weak-barrier", "spv-weak-barrier-no-membar"):
        zero = next(l.split()[0] for l in lines if l.strip().endswith("OpConstant %8 0"))
        for i, l in enumerate(lines):
            w = l.split()
            if w and w[0] == "OpControlBarrier":
                lines[i] = " ".join(w[:3] + [zero])
        if name.endswith("no-membar"):
            lines = [l for l in lines if l.split()[:1] != ["OpMemoryBarrier"]]
    elif name == "spv-loop-le":  # partial tile loop runs once more: j <= MMAS_D
        k = [i for i, l in enumerate(lines) if "OpULessThan" in l][-1]
        lines[k] = lines[k].replace("OpULessThan", "OpULessThanEqual")
    elif name == "spv-relaxed":  # the first integer product is an index
        k = next(l.split()[0] for l in lines if "= OpIMul " in l)
        at = next(i for i, l in enumerate(lines) if " RelaxedPrecision" in l)
        lines.insert(at, f"OpDecorate {k} RelaxedPrecision")
    else:
        raise KeyError(name)
    return "\n".join(lines)


SPV = {
    "spv-no-available": (BOTH, "first coopMatStore into Psh without MakePointerAvailable | NonPrivatePointer", {}),
    "spv-no-visible": (BOTH, "first OpLoad from Psh without MakePointerVisible | NonPrivatePointer", {}),
    "spv-weak-barrier-no-membar": (BOTH, "every OpControlBarrier without memory semantics, no OpMemoryBarrier", {}),
    "spv-weak-barrier": (
        (),
        "every OpControlBarrier without memory semantics, OpMemoryBarrier kept",
        dict.fromkeys(BOTH, "UNKNOWN: the tool does not decide synchronisation through separate memory barriers"),
    ),
    "spv-loop-le": (BOTH, "SPIR-V: the last loop of the partial path runs once more", {}),
    "spv-relaxed": (
        (),
        "SPIR-V: an index into a buffer has RelaxedPrecision, 16 bits are enough for a driver",
        dict.fromkeys(BOTH, "UNKNOWN: wrong above 65535; the tool supports the decoration only on the subgroup invocation id"),
    ),
}


def wide(full):
    with open(os.path.join(ROOT, "tv/attn_shapes.txt")) as f:
        names = [w[0] for w in (line.split("#")[0].split() for line in f) if w]
    return ",".join(n for n in names if full or n not in LARGE)


def run(cmd):
    r = subprocess.run(cmd, check=False, capture_output=True, text=True)
    return r.returncode, r.stdout, r.stderr


def build_of(ref):
    return os.path.join(ROOT, f"ref/sdpa-{ref}/build")


def tmp_of(ref):
    return os.path.join(ROOT, ".scratch/attn-mutants", ref)


def compile_glsl(src, out):
    inc = os.path.dirname(out)
    code, o, e = run(["glslc", "-fshader-stage=compute", "--target-env=vulkan1.1", "-O", "-I", inc, src, "-o", out])
    if code:
        raise RuntimeError(f"{src}: {o}{e}")


def sha(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def replace(text, old, new, n, name):
    at, k = [], text.find(old)
    while k >= 0:
        at.append(k)
        k = text.find(old, k + 1)
    if n is None and len(at) != 1:
        raise RuntimeError(f"{name}: {len(at)} matches of {old!r}")
    k = at[n or 0]
    return text[:k] + new + text[k + len(old) :]


def make(ref, name, which):
    """Build one mutant; returns its path."""
    out = os.path.join(tmp_of(ref), f"{name}.{which}.spv")
    base = os.path.join(build_of(ref), FILES[which])
    if name in SPV:
        code, text, e = run(["spirv-dis", "--raw-id", base + ".spv"])
        if code:
            raise RuntimeError(e)
        asm = out[:-4] + ".spvasm"
        with open(asm, "w") as f:
            f.write(spv_edit(text, name))
        code, o, e = run(["spirv-as", "--preserve-numeric-ids", "--target-env", "vulkan1.1", asm, "-o", out])
        if code:
            raise RuntimeError(f"{name}: {o}{e}")
        return out
    with open(base + ".glsl") as f:
        text = f.read()
    for old, new, n in GLSL[name][1]:
        text = replace(text, old, new, n, name)
    src = out[:-4] + ".glsl"
    with open(src, "w") as f:
        f.write(text)
    compile_glsl(src, out)
    return out


def points(text):
    """Worst answer per point over the cases, and the first REJECT / UNKNOWN line of each."""
    worst, first = {}, {}
    if text.startswith("UNKNOWN"):
        return {p: "UNKNOWN" for p in ("races", "bounds", "coverage", "value", "numeric")}, {"races": text.strip()}
    shape = ""
    for line in text.split("\n"):
        w = line.split()
        if len(w) > 2 and w[0].endswith(":") and "C_max=" in line:
            shape = line.strip()
        if line.startswith("  ") and len(w) >= 2 and w[1] in ("ACCEPT", "REJECT", "UNKNOWN"):
            rank = ("ACCEPT", "UNKNOWN", "REJECT")
            if rank.index(w[1]) > rank.index(worst.get(w[0], "ACCEPT")) or w[0] not in worst:
                worst[w[0]] = w[1]
                if w[1] != "ACCEPT":
                    first[w[0]] = f"{shape}\n        {line.strip()}"
    return worst, first


def job(arg):
    ref, name, which = arg
    try:
        spv = make(ref, name, which)
    except RuntimeError as e:
        return name, which, None, {}, str(e), 0.0
    same = sha(spv) == sha(os.path.join(build_of(ref), FILES[which] + ".spv"))
    opt = ["--variants", os.path.join(ROOT, VARIANTS[ref])]
    opt += ["--pack", spv] if which == "pack" else ["--prefill", f"{which}={spv}"]
    t = time.time()
    why = GLSL[name][4] if name in GLSL else SPV[name][2]
    # One UNKNOWN is the expected answer; that a shader that is not wrong gets no REJECT needs all shapes.
    undecided = "UNKNOWN" in why.get(which, "") and "not wrong" not in why[which]
    text, done = "", set()
    for shapes in (FIRST[which], QUICK[which], LONG[which], ALONE.get(which, ""), wide("--full" in sys.argv)):
        todo = [x for x in shapes.split(",") if x not in done and (which == "pack" or x.startswith(which + "-"))]
        done |= set(todo)
        if not todo:
            continue
        # The pack pass knows no scores, and the long shapes are there for the orders that need them.
        # ALONE has all its orders without being asked.
        orders = ["--orders", "random"] if which == "pack" else ["--orders", "one-row,peaks"] if shapes == LONG[which] else []
        code, more, err = run([TV, "attn", *opt, *orders, "--jobs", "1", "--only", ",".join(todo)])
        if code not in (0, 1, 3) or not more:
            return name, which, None, {}, f"tv failed ({code}): {err}", time.time() - t
        text += more
        if code == 1 or same or more.startswith("UNKNOWN") or (code == 3 and undecided):
            break
    worst, first = points(text)
    return name, which, worst, first, "same" if same else "", time.time() - t


def check(ref, only, n):
    """All mutants of one shader version: (report, number of unexpected answers)."""
    os.makedirs(tmp_of(ref), exist_ok=True)
    with open(os.path.join(tmp_of(ref), "common.glslh"), "w") as f:
        f.write("// nothing of common.glslh is used by these shaders\n")
    for w, base in FILES.items():
        shipped, own = os.path.join(build_of(ref), base), os.path.join(tmp_of(ref), f"unchanged.{w}.spv")
        compile_glsl(shipped + ".glsl", own)
        if sha(own) != sha(shipped + ".spv"):
            sys.exit(f"{ref} {base}: glslc does not give the shipped module")
    out = [f"shader version {ref}: unchanged GLSL compiles to the shipped modules (3 of 3, sha256 equal)"]

    info = {k: (v[2], v[3], v[4], ("pack",) if v[0] == "pack" else BOTH) for k, v in GLSL.items() if ref in v[5]}
    info |= {k: (*v, BOTH) for k, v in SPV.items()}
    names = [k for k in info if not only or k in only]
    work = [(ref, k, w) for k in names for w in info[k][3]]
    # those that run on the whole shape set first, so that none of them is left alone at the end
    work.sort(key=lambda x: x[2] in info[x[1]][0])
    with ThreadPoolExecutor(n) as ex:
        res = {(r[0], r[1]): r for r in ex.map(job, work)}

    bad = caught = wrong = 0
    other = []
    for k in names:
        on, desc, why, vs = info[k]
        out.append(f"\n{k}: {desc}")
        for w in vs:
            _, _, worst, first, note, _ = res[(k, w)]
            if worst is None:
                bad += 1
                out.append(f"  {w}: ERROR {note}")
                continue
            rej = [p for p, x in worst.items() if x == "REJECT"]
            unk = [p for p, x in worst.items() if x == "UNKNOWN"]
            ans = f"REJECT ({', '.join(rej)})" if rej else f"UNKNOWN ({', '.join(unk)})" if unk else "ACCEPT"
            # A reason that starts with UNKNOWN is about a wrong or undecided shader: ACCEPT is an error.
            ok = bool(rej) if w in on else not rej and (bool(unk) or "UNKNOWN" not in why.get(w, ""))
            if not ok:
                bad += 1
            out.append(f"  {w}: {ans}{'' if ok else '  <-- NOT EXPECTED'}{'; ' + why[w] if w in why else ''}")
            for p in (rej or unk)[:1]:
                if p in first:
                    out.append(f"      {first[p]}")
        if on:
            wrong += 1
            caught += all("REJECT" in (res[(k, w)][2] or {}).values() for w in on)
        else:
            other.append(k)
    out.append(
        f"\n{ref}: {caught} of {wrong} wrong shaders rejected on every variant they change; not counted: {len(other)} ({', '.join(other)}); unexpected answers: {bad}"
    )
    return "\n".join(out) + "\n", bad


def main():
    args = [a for a in sys.argv[1:] if a != "--full"]
    n, refs = 4, list(VARIANTS)
    if "-j" in args:
        k = args.index("-j")
        n = min(4, int(args[k + 1]))
        del args[k : k + 2]
    if "--ref" in args:
        k = args.index("--ref")
        refs = [args[k + 1]]
        if refs[0] not in VARIANTS:
            sys.exit(f"unknown shader version {refs[0]}; known: {', '.join(VARIANTS)}")
        del args[k : k + 2]
    out_file = next((a for a in args if a.endswith(".txt")), None)
    only = [a for a in args if a != out_file]
    if unknown := [a for a in only if a not in GLSL and a not in SPV]:
        sys.exit(f"unknown mutant {', '.join(unknown)}")
    done = [check(ref, only, n) for ref in refs]
    text = "\n".join(t for t, _ in done)
    print(text, end="")
    if out_file:
        with open(out_file, "w") as f:
            f.write(text)
    sys.exit(1 if any(bad for _, bad in done) else 0)


if __name__ == "__main__":
    main()
