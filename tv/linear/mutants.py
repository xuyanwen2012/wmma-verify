#!/usr/bin/env python3
"""Wrong shaders for `tv linear`: each one is an edit of a shipped shader and must get REJECT.

    uv run --no-project python tv/linear/mutants.py [-j N] [OUT [NAME ..]]

The base modules are rebuilt first (unchanged source must give the shipped bytes and ACCEPT), then
every edit is compiled and run on SHAPES. EQUIVALENT lists the edits that are correct shaders, with
the reason: they must get ACCEPT and do not count. UNDECIDED are wrong shaders the tool has no
rule for, or that need more than the host checks: UNKNOWN. Sources: ref/linear-e21d1ed1c7 (templates and
bodies); tv/linear/include holds the upstream files they include (pytorch/executorch 89a46a18a11f,
backends/vulkan/runtime/graph/ops/glsl, BSD), common.glslh is the one in tv/variants/include.
Work files: .scratch/linear_mutants (ignored).
"""

import hashlib
import os
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REF = ROOT / "ref/linear-e21d1ed1c7"
INC = ROOT / "tv/linear/include"
WORK = ROOT / ".scratch/linear_mutants"
# TV_BIN: another build of `tv`, to compare two
TV = Path(os.environ.get("TV_BIN", ROOT / "tv/target/release/tv"))

W4 = "linear_q4gsw_wmma_t128x128k32g24s32btf32c_texture3d_texture2d_half"
DB = "linear_dq8ca_q4gsw_wmma_t128x64k32g22s32i_buffer_texture2d_half_zpint8"
DT = "linear_dq8ca_q4gsw_wmma_t128x64k32g22s32i_texture3d_texture2d_half_zpinherit"
QB = "quantize_and_pack_4h4w_with_group_sums_o4w16_buffer_buffer_half_zpint8"
Q2 = "quantize_and_pack_4h4w_with_group_sums_o2w32_buffer_buffer_half_zpint8"
PK = "pack_q4_linear_weight_texture2d"

BODY4 = "linear_q4gsw_wmma_body.glslh"
BODY8 = "linear_dq8ca_q4gsw_wmma_body.glslh"
BLK4 = "gemm/tile_utils/linear_int4_weight_block.glslh"
BLK8 = "gemm/tile_utils/linear_int8_input_block.glslh"
MAIN = "main.glsl"

SHAPES = """\
a1 4w    129 128  96  32 texture3d -
a2 4w    128 256 128  64 texture3d -
a3 4w    250 128 192  96 texture3d -
b1 8da4w 128  64 128  32 buffer    int8
b2 8da4w 256 128 256  64 buffer    int8
c1 8da4w 128 128 256 128 buffer    int8
t1 8da4w 128  64 128  32 texture3d inherit
t2 8da4w 256 128 256  64 texture3d inherit
"""
CASES = {W4: "a1,a2,a3", DB: "b1,b2,c1", DT: "t1,t2", QB: "b1,b2", Q2: "c1", PK: "a1,a2,b1,b2"}

BARRIER = "    memoryBarrierShared();\n    barrier();\n"

# name: (module, file, [(old, new[, occurrence | "all"])], what is wrong)
WRONG = {
    # --- 4w kernel
    "w-nibble-swap": (W4, BODY4, [("u + hf))) & 0xF", "u + (1u - hf)))) & 0xF", "all")], "high and low nibble swapped"),
    "w-offset-missing": (W4, BODY4, [(" + hf))) & 0xF) - 8", " + hf))) & 0xF)", "all")], "stored value q + 8 used as q (the sign of the 4-bit weight is lost)"),
    "w-k-reversed": (W4, BODY4, [("(0u + hf)", "(9u + hf)"), ("(2u + hf)", "(0u + hf)"), ("(9u + hf)", "(2u + hf)")], "two K values of a weight texel swapped"),
    "w-scale-group-next": (
        W4,
        BODY4,
        [("t_weight_scales[group_nxt * N4 + n8g", "t_weight_scales[(group_nxt - 1u) * N4 + n8g")],
        "scale of the neighbour group (the one before)",
    ),
    "w-scale-stale": (
        W4,
        BODY4,
        [("const bool new_group = group_nxt != cached_group;", "const bool new_group = false;")],
        "scale of group 0 kept for all groups",
    ),
    "w-scale-half": (
        W4,
        BODY4,
        [("group_nxt * N4 + n8g * 2u + bt_hf[p]", "group_nxt * N4 + n8g * 2u + (1u - bt_hf[p])")],
        "scales of the neighbour four output channels",
    ),
    "w-scale-column": (W4, BODY4, [("* sc[j];", "* sc[j ^ 1u];")], "scale of the neighbour output channel"),
    "w-chunk-left-out": (
        W4,
        BODY4,
        [("for (chunk = 0; chunk + 1u < num_chunks; ++chunk)", "for (chunk = 0; chunk + 2u < num_chunks; ++chunk)")],
        "a K step left out",
    ),
    "w-slab-left-out": (W4, BODY4, [("k < WG_TILE_K / MMA_K; ++k", "k + 1u < WG_TILE_K / MMA_K; ++k", 1)], "the last 16 K of the last chunk left out"),
    "w-a-not-advanced": (
        W4,
        BODY4,
        [("(chunkK_nxt + a_col * FP16_PER_VEC4) / 4u", "(a_col * FP16_PER_VEC4) / 4u")],
        "activations of chunk 0 used for every chunk",
    ),
    "w-slice-wrong": (
        W4,
        BODY4,
        [("const uint cur_base_A = (chunk % 2u) * ASH_SLICE;", "const uint cur_base_A = ((chunk + 1u) % 2u) * ASH_SLICE;", 1)],
        "last chunk multiplied with the other slice of A",
    ),
    "w-read-past-m": (W4, BODY4, [("min(row_in, uint(input_sizes.y) - 1u)", "row_in")], "last partial tile read past row M - 1"),
    "w-write-past-m": (
        W4,
        BODY4,
        [("      if (m >= uint(output_sizes.y)) {\n        continue;\n      }\n#ifdef CSH_IN_ASH", "#ifdef CSH_IN_ASH")],
        "last partial tile written past row M - 1",
    ),
    "w-skip-one-row": (W4, BODY4, [("m >= uint(output_sizes.y)", "m + 1u >= uint(output_sizes.y)", 2)], "last row not written"),
    "w-clamp-row": (W4, BODY4, [("min(row_in, uint(input_sizes.y) - 1u)", "min(row_in, uint(input_sizes.y) - 2u)")], "last row computed from row M - 2"),
    "w-barrier-loop": (W4, BODY4, [(BARRIER, "", 0)], "barrier at the start of the K loop dropped"),
    "w-barrier-last": (W4, BODY4, [(BARRIER, "", 1)], "barrier before the last chunk dropped"),
    "w-barrier-drain": (W4, BODY4, [(BARRIER + "\n    for (uint t = gl", "    for (uint t = gl")], "barrier between staging and image writes dropped"),
    "w-barrier-stage": (
        W4,
        BODY4,
        [
            (
                BARRIER + "    [[unroll]] for (uint j = 0; j < MMAS_PER_SG_N; ++j) {\n#ifdef CSH_IN_ASH",
                "    [[unroll]] for (uint j = 0; j < MMAS_PER_SG_N; ++j) {\n#ifdef CSH_IN_ASH",
            )
        ],
        "barrier before a band is staged dropped",
    ),
    "w-written-twice": (
        W4,
        BODY4,
        [("for (uint t = gl_LocalInvocationID.x; t < CSH_TEXELS; t += WG_SIZE)", "for (uint t = gl_LocalInvocationID.x % 128u; t < CSH_TEXELS; t += 128u)", 2)],
        "every texel written by two invocations with the same value",
    ),
    "w-half-texel": (
        W4,
        BODY4,
        [("vec4(unpackHalf2x16(hi ? q.z : q.x), unpackHalf2x16(hi ? q.w : q.y))", "vec4(unpackHalf2x16(hi ? q.x : q.z), unpackHalf2x16(hi ? q.y : q.w))", 1)],
        "the two texels of a staged word swapped",
    ),
    "w-band-row": (
        W4,
        BODY4,
        [("(lr / MMA_M) * SG_TILE_M + i * MMA_M + (lr % MMA_M);", "(lr / MMA_M) * MMA_M * MMAS_PER_SG_M + ((i + 1u) % MMAS_PER_SG_M) * MMA_M + (lr % MMA_M);")],
        "bands of 16 rows written to the wrong rows",
    ),
    # --- 8da4w kernel
    "d-nibble-swap": (DB, BODY8, [("b_par[si]     = par * 4u;", "b_par[si]     = (1u - par) * 4u;")], "high and low nibble swapped"),
    "d-sign-missing": (DB, BODY8, [("return p | (sgn * 0x1Eu);", "return p;", 1)], "sign extension of the 4-bit weight missing"),
    "d-sign-half": (DB, BODY8, [("return p | (sgn * 0x1Eu);", "return p | (sgn * 0x0Eu);", 1)], "sign extension stops one bit short"),
    "d-offset-missing": (DB, BODY8, [("nib ^ uvec4(0x08080808u)", "nib")], "stored value q + 8 read as two's complement"),
    "d-scale-group": (DB, BODY8, [("t_weight_scales[(group_i + 1u) * N4", "t_weight_scales[group_i * N4")], "scale of the neighbour group"),
    "d-scale-slice": (
        DB,
        BODY8,
        [("const uint wbase = (group_i % 2u) * WG_TILE_N;", "const uint wbase = ((group_i + 1u) % 2u) * WG_TILE_N;")],
        "the other slice of the group scales",
    ),
    "d-zp-left-out": (DB, BODY8, [("(result[i][j] - izpf_bcast[i] * wcorr_bcast)", "result[i][j]")], "zero-point correction left out"),
    "d-zp-sign": (DB, BODY8, [("(result[i][j] - izpf_bcast[i]", "(result[i][j] + izpf_bcast[i]")], "zero-point correction added"),
    "d-zp-row": (DT, BODY8, [("izp_sh[base + 0u] = zp.x;", "izp_sh[base + 0u] = zp.y;")], "zero point of the neighbour row"),
    "d-sx-row": (DT, BODY8, [("ifs_sh[base + 2u] = sc.z;", "ifs_sh[base + 2u] = sc.w;")], "activation scale of the neighbour row"),
    "d-corr-last-group": (
        DB,
        BODY8,
        [("for (uint g = 0; g < num_groups; ++g)", "for (uint g = 0; g + 1u < num_groups; ++g)")],
        "correction without the last group",
    ),
    "d-corr-sum-group": (DB, BODY8, [("t_weight_sums[g * N + n_idx]", "t_weight_sums[n_idx]")], "weight sum of group 0 for every group"),
    "d-corr-sum-column": (DB, BODY8, [("t_weight_sums[g * N + n_idx]", "t_weight_sums[g * N + (n_idx ^ 1u)]")], "weight sum of the neighbour output channel"),
    "d-acc-not-reset": (
        DB,
        BODY8,
        [("          accum_int32[i][j] = coopmat<int32_t, gl_ScopeSubgroup, MMA_M, MMA_N, gl_MatrixUseAccumulator>(0);\n", "")],
        "int32 sum not reset between groups",
    ),
    "d-slab-left-out": (DB, BODY8, [("k < NUM_K_SLABS; ++k", "k + 1u < NUM_K_SLABS; ++k")], "the second 16 K of each chunk left out"),
    "d-k-not-advanced": (
        DB,
        BODY8,
        [("t_packed_int8_input[a_glb[ai] + (chunkK_nxt >> 2u)]", "t_packed_int8_input[a_glb[ai]]")],
        "activations of chunk 0 used for every chunk",
    ),
    "d-prefetch-short": (
        DB,
        BODY8,
        [("const bool has_next = chunk + 1u < num_chunks;", "const bool has_next = chunk + 2u < num_chunks;")],
        "last chunk not loaded",
    ),
    "d-prefetch-long": (DB, BODY8, [("const bool has_next = chunk + 1u < num_chunks;", "const bool has_next = true;")], "one chunk read past the end of K"),
    "d-barrier-loop": (DB, BODY8, [("      memoryBarrierShared();\n      barrier();\n", "")], "barrier of the K loop dropped"),
    "d-barrier-drain": (DT, BODY8, [(BARRIER + "\n    for (uint t = gl", "    for (uint t = gl")], "barrier between staging and image writes dropped"),
    "d-barrier-stage": (DT, BODY8, [(BARRIER + "    [[unroll]] for (uint j", "    [[unroll]] for (uint j")], "barrier before a band is staged dropped"),
    "d-out-column": (
        DB,
        BODY8,
        [("tile_n_start + MMA_N * (MMAS_PER_SG_N * warpInTile.x + j);\n\n", "tile_n_start + MMA_N * (MMAS_PER_SG_N * warpInTile.x + (1u - j));\n\n")],
        "two 16-column blocks of the output swapped",
    ),
    "d-out-twice": (
        DB,
        BODY8,
        [("gi * N_out + gj, N_out,", "gi * N_out + tile_n_start + MMA_N * j, N_out,")],
        "half of the output written by two subgroups, half not written",
    ),
    "d-tile-repeat": (
        DB,
        BODY8,
        [("uvec2(ord_lin % ord_nx, ord_lin / ord_nx);", "uvec2(0u, ord_lin / ord_nx);")],
        "every work group of a row computes the first tile",
    ),
    # --- quantize and pack
    "q-sum-wrong-row": (
        QB,
        MAIN,
        [("packed_block.data[m], packed_ones, local_sum[m])", "packed_block.data[(m + 1) & 3], packed_ones, local_sum[m])")],
        "group sum of the wrong row",
    ),
    "q-sum-wrong-block": (
        QB,
        MAIN,
        [("t_int8_input_sums[group_idx * M4 + m4]", "t_int8_input_sums[m4 * num_groups + group_idx]")],
        "group sums stored with rows and groups exchanged",
    ),
    "q-sum-three-k": (QB, MAIN, [("packed_ones = 0x01010101", "packed_ones = 0x00010101")], "every fourth K left out of the group sum"),
    "q-sum-tree-short": (QB, MAIN, [("i > 0; i >>= 1", "i > 1; i >>= 1")], "last step of the sum reduction left out"),
    "q-pack-order": (
        QB,
        MAIN,
        [("write_block(packed_block, k4, m4, K4);", "packed_block.data = packed_block.data.yxzw; write_block(packed_block, k4, m4, K4);")],
        "two rows of a packed block swapped",
    ),
    "q-pack-k-step": (
        QB,
        MAIN,
        [("k4 < end_k4; k4 += NUM_WORKERS_PER_GROUP", "k4 < end_k4 - 1; k4 += NUM_WORKERS_PER_GROUP")],
        "last K block of a group not written",
    ),
    "q-zp-row": (QB, BLK8, [("zps.data[0][m];", "zps.data[0][m ^ 1];")], "row quantized with the zero point of the neighbour row"),
    "q-scale-row": (Q2, BLK8, [("scales.data[0][m]);", "scales.data[0][m ^ 1]);")], "row quantized with the scale of the neighbour row"),
    "q-barrier-first": (QB, MAIN, [("  memoryBarrierShared();\n  barrier();\n\n", "")], "barrier before the sum reduction dropped"),
    "q-barrier-tree": (QB, MAIN, [("    memoryBarrierShared();\n    barrier();\n", "")], "barrier in the sum reduction dropped"),
    # --- weight pack
    "p-nibble-swap": (
        PK,
        BLK4,
        [("((val1 & 0xF) << 4) | ((val0 & 0xF))", "((val0 & 0xF) << 4) | ((val1 & 0xF))")],
        "high and low nibble of the first byte swapped",
    ),
    "p-k-block": (PK, BLK4, [("row_idx_1], 4)", "row_idx_1], 0)")], "first K of the second block taken from the first"),
    "p-row": (PK, BLK4, [("const int row_idx_2 = row + 4;", "const int row_idx_2 = 7 - row;")], "output channels 4 to 7 in reverse order"),
    "p-written-twice": (
        PK,
        MAIN,
        [("write_packed_block(packed_block_2, k4 + 1, n8, K4);", "write_packed_block(packed_block_2, k4, n8, K4);")],
        "both blocks written to the same texel",
    ),
    "p-stride": (
        PK,
        MAIN,
        [("load_block_source_data_no_checks(src_data, k8, n, K8, N)", "load_block_source_data_no_checks(src_data, k8, n, K4, N)")],
        "source row stride twice as large",
    ),
}

# Outside what the tool supports or the host checks: UNKNOWN, never ACCEPT. They do not count.
UNDECIDED = {
    "d-unsigned-a": (DB, "spv", [(r"(OpCooperativeMatrixMulAddKHR .*?)MatrixASignedComponentsKHR\|", r"\1", "all")], "int8 activations multiplied as unsigned"),
    "d-unsigned-b": (DB, "spv", [(r"(OpCooperativeMatrixMulAddKHR .*?)MatrixBSignedComponentsKHR\|", r"\1", "all")], "int8 weights multiplied as unsigned"),
    "q-pack-no-mask": (
        QB,
        "common.glslh",
        [("((quant_vals[0] & 0xFF) << 0)", "((quant_vals[0]) << 0)")],
        "sign bits of the first byte run into the other three",
    ),
    "w-acc-half": (
        W4,
        MAIN,
        [("#define ACC_T float", "#define ACC_T float16_t")],
        "fp16 sums: right in exact arithmetic, but a product fp16 -> fp16, which the host does not look for on this device",
    ),
}

# Correct shaders that differ from the shipped ones.
EQUIVALENT = {
    "e-row-limit": (W4, BODY4, [("m >= uint(output_sizes.y)", "m >= uint(input_sizes.y)", 2)], "input and output have the same M"),
    "e-memory-barrier": (W4, BODY4, [("    memoryBarrierShared();\n", "", "all")], "barrier() alone already has acquire-release semantics on shared memory"),
    "e-barrier-prologue": (
        DB,
        BODY8,
        [("  memoryBarrierShared();\n  barrier();\n\n  // izp/ifs", "\n  // izp/ifs")],
        "nothing written before this barrier is read before the next one, at the start of the K loop",
    ),
    "e-tile-order": (DB, MAIN, [("#define ORDER_NB_MAX 0", "#define ORDER_NB_MAX 1")], "the tiles in another order, each still once"),
    "e-corr-order": (
        DB,
        BODY8,
        [("for (uint g = 0; g < num_groups; ++g)", "for (uint g = num_groups; g-- > 0u;)")],
        "correction summed from the last group: the same sum in exact arithmetic",
    ),
    "e-pack-padding": (PK, BLK4, [("0x88888888", "0x00000000")], "padding for N not a multiple of 8, which these kernels never get"),
    "e-pack-checks": (PK, MAIN, [("if (N - n >= 8)", "if (N - n > 8)")], "the checked loader reads the same values"),
    "e-reduce-swap": (
        QB,
        MAIN,
        [
            (
                "          shared_sums[group_offset][worker_id] +\n          shared_sums[group_offset][worker_id + i];",
                "          shared_sums[group_offset][worker_id + i] +\n          shared_sums[group_offset][worker_id];",
            )
        ],
        "integer addition commutes",
    ),
}


def sh(*cmd):
    return subprocess.run([str(c) for c in cmd], check=False, capture_output=True, text=True)


def must(o, what):
    if o.returncode:
        raise SystemExit(f"{what}: {o.stderr or o.stdout}")


def edit(s, edits):
    for old, new, *occ in edits:
        n = s.count(old)
        if occ == ["all"]:
            assert n, old
            s = s.replace(old, new)
            continue
        assert n > (occ[0] if occ else 0) and (occ or n == 1), (n, old)
        p = -1
        for _ in range(occ[0] + 1 if occ else 1):
            p = s.index(old, p + 1)
        s = s[:p] + new + s[p + len(old) :]
    return s


def source(file, module):
    if file == MAIN:
        return REF / f"build/{module}.glsl"
    if file == "common.glslh":
        return ROOT / "tv/variants/include/common.glslh"
    return REF / file if (REF / file).exists() else INC / file


def build(name, module, file, edits, flags=("-O",)):
    """Compile an edit. `edits` belongs to `file`, or is a dict of file: edits."""
    todo = edits if isinstance(edits, dict) else {file: edits}
    d = WORK / name
    shutil.rmtree(d, ignore_errors=True)
    # a copy of the include tree: an include is looked up next to the including file first
    shutil.copytree(INC, d)
    out = d / "out.spv"
    if file == "spv":
        o = sh("spirv-dis", REF / f"build/{module}.spv")
        must(o, name)
        s = o.stdout
        for old, new, _ in edits:
            s, n = re.subn(old, new, s)
            assert n, old
        (d / "out.spvasm").write_text(s)
        must(sh("spirv-as", "--preserve-numeric-ids", "--target-env", "spv1.3", d / "out.spvasm", "-o", out), name)
    else:
        for f in {MAIN, "common.glslh", *filter(None, todo)}:
            s = source(f, module).read_text()
            (d / f).parent.mkdir(parents=True, exist_ok=True)
            (d / f).write_text(edit(s, todo[f]) if f in todo else s)
        inc = [x for p in (d, d / "gemm", REF) for x in ("-I", p)]
        opts = ["-fshader-stage=compute", "--target-env=vulkan1.1", "-Werror", *flags]
        must(sh("glslc", *opts, *inc, d / MAIN, "-o", out), name)
    # a module the validator refuses says nothing about the check
    must(sh("spirv-val", "--target-env", "vulkan1.3", out), f"{name}: spirv-val")
    return out


def one(job):
    group, name, (module, file, edits, what) = job
    out = build(name, module, file, edits)
    b = out.read_bytes()
    if group == "base" and file != "spv" and b != (REF / f"build/{module}.spv").read_bytes():
        raise SystemExit(f"{name}: the rebuilt module is not the shipped one")
    o = sh(TV, "linear", "--threads", 1, "--shapes", WORK / "shapes.txt", "--only", CASES[module], "--replace", f"{module}={out}")
    runs = re.findall(r"^(\S+) .*?: (ACCEPT|REJECT|UNKNOWN)[^\n]*\n((?:    .*\n)*)", o.stdout, re.MULTILINE)
    if o.returncode not in (0, 1, 3) or len(runs) != len(CASES[module].split(",")):
        raise SystemExit(f"{name}: tv linear failed: {o.returncode} {o.stderr[:500]} {o.stdout[:500]}")
    v = [r[1] for r in runs]
    word = next(w for w in ("REJECT", "UNKNOWN", "ACCEPT") if w in v)
    first = next(r for r in runs if r[1] == word)
    kinds = {k: None for r in runs if r[1] == "REJECT" for k in re.findall(r"^    \[([\w -]+)\]", r[2], re.MULTILINE)}
    text = f"{name}  {word}  {what}\n  {module}, module sha256 {hashlib.sha256(b).hexdigest()}\n"
    text += "  " + ", ".join(f"{r[0]} {r[1]}" for r in runs) + "\n"
    text += "".join(f"  {first[0]}: {x.strip()}\n" for x in first[2].splitlines()[:3] if word != "ACCEPT")
    return group, name, word, f"{name:<20} {word:<8} {v.count('REJECT')}/{len(v)}  {', '.join(kinds)}", text


def main():
    a = sys.argv[1:]
    j = 4
    if a[:1] == ["-j"]:
        j, a = int(a[1]), a[2:]
    WORK.mkdir(parents=True, exist_ok=True)
    (WORK / "shapes.txt").write_text(SHAPES)
    jobs = [("base", f"base-{i}", (m, "", [], "unchanged")) for i, m in enumerate(CASES)]
    jobs += [("base", "base-spv", (DB, "spv", [("OpCapability Shader", "OpCapability Shader", "all")], "disassembled and assembled again"))]
    jobs += [("wrong", n, m) for n, m in WRONG.items() if not a[1:] or n in a[1:]]
    jobs += [("undecided", n, m) for n, m in UNDECIDED.items() if not a[1:] or n in a[1:]]
    jobs += [("equivalent", n, m) for n, m in EQUIVALENT.items() if not a[1:] or n in a[1:]]
    with ThreadPoolExecutor(j) as ex:
        rs = list(ex.map(one, jobs))
    want = {"base": "ACCEPT", "wrong": "REJECT", "undecided": "UNKNOWN", "equivalent": "ACCEPT"}
    tail = "summary (name, verdict, shapes with REJECT / shapes run, part of the check)\n"
    for g, w in want.items():
        mine = [r for r in rs if r[0] == g]
        tail += f"{g}: {sum(r[2] == w for r in mine)} of {len(mine)} {w}\n"
        tail += "".join(f"  {r[3]}{'' if r[2] == w else '   <-- NOT EXPECTED'}\n" for r in mine)
    if a:
        Path(a[0]).write_text("shapes\n" + SHAPES + "\n" + "\n".join(r[4] for r in rs) + "\n" + tail)
    print(tail, end="")
    sys.exit(any(r[2] != want[r[0]] for r in rs))


if __name__ == "__main__":
    main()
