"""Wrong shaders for the conv2d_pw_coopmat kernels (item 12):

  uv run --no-project python tv/host_mutants.py JOBS OUT_FILE [NAME ...]

JOBS is the harness output for tv/host/shapes.txt. Mutants of the im2col route (_i2c) also run on
the file small_tiles.jobs beside it: the same shapes gathered in several row tiles. Each mutant is a changed copy of
ref/conv2d-pw-a96a98195d/conv2d_pw_coopmat_body.glslh, of a pack shader of the split-K merge
shader or of the im2col gather, compiled with glslc for the variant it names. `tv spec --jobs` then runs 28 of the
variant's 56 shapes. The unchanged source goes through the same path first and must get ACCEPT
on all of them. Files are written under .scratch/host-mutants/ and to OUT_FILE only.
"""
import os
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

TV = Path(__file__).resolve().parent
ROOT = TV.parent
REF = ROOT / 'ref/conv2d-pw-a96a98195d'
WORK = ROOT / '.scratch/host-mutants'
# TV_BIN: another build of `tv`, to compare two
BIN = os.environ.get('TV_BIN', TV / 'target/release/tv')
JOBS, OUT = sys.argv[1:3]
SHAPES = ','.join(f's{i}' for i in range(28))

WR_DG = 'amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr'
WR_MK = 'amd_t32x64_f32_alc_af_sd_mk_bt_wr'
WR_PW = 'amd_t32x64_f32_alc_af_sd_bt_wr'
DG = 'amd_t16x32_f16_alc_af_dg'
DG_TI = 'amd_t32x64_f32_alc_af_sd_dg_ti'
DG_BT = 'amd_t64x64_f32_alc_af_dg_tu_bt'
SK = 'amd_t16x32_f16_alc_af_sk2_dg'
I2C = 'amd_t16x32_f16_alc_i2c'
I2C_SK = 'amd_t16x32_f16_alc_sk2_i2c'
BASES = [WR_DG, WR_MK, WR_PW, DG, DG_TI, DG_BT, SK, I2C, I2C_SK]
PACK_WR = 'pack_conv2d_gemm_weight_padk_wr_buffer_half_half'
PACK_DG = 'pack_conv2d_gemm_weight_padk_buffer_half_half'
MERGE = 'conv2d_pw_coopmat_skn_merge_f16_half'
MERGE_2 = 'conv2d_pw_coopmat_sk2_merge_f16_half'
PACK_I2C = 'pack_conv2d_gemm_weight_buffer_half_half'
GATHER = 'conv2d_im2col_texture3d_half'
GATHER_SUB = 'conv2d_im2col_sub_texture3d_half'
INSIDE = '  if (oh < H_OUT && ih >= 0 && ih < in_sizes.y && iw >= 0 && iw < in_sizes.x) {'

LOOP_BAR = '    store_a(1u, temp_a, map);\n    memoryBarrierShared();\n    barrier();\n'
SG_BAR = '      subgroupMemoryBarrierShared();\n      subgroupBarrier();\n'
FETCH = '  const uint tap = k4 / DG_C4;\n  const uint c4 = k4 - tap * DG_C4;\n  const uint ty = tap / dg_taps_w;\n'
POS = '      ivec2((tap - ty * dg_taps_w) * dg_dilation_w, ty * dg_dilation_h);\n  // all()'

# half matrices in shared float words
FW = 'void w0_from_words() {\n'
FW_ADD = ('g_w[0][k][j][2u * e] = x.x;\n        g_w[0][k][j][2u * e + 1u] = x.y;', 'g_w[0][k][j][2u * e] = x.x + extra;\n        g_w[0][k][j][2u * e + 1u] = x.y;', None)
FW_BAR = '  memoryBarrierShared();\n  barrier();\n'
FW_PROBE = '  coopmat<float16_t, gl_ScopeSubgroup, MMA_K, MMA_N, gl_MatrixUseB> probe;\n'
FW_LOAD = FW_PROBE + '  coopMatLoad(probe, fw, 0u, 8u, gl_CooperativeMatrixLayoutRowMajor);\n' + FW_BAR + '  const float16_t extra = probe[0] - float16_t(1.0);\n'
FW_STORE = FW_PROBE.replace('probe;', 'probe =\n      coopmat<float16_t, gl_ScopeSubgroup, MMA_K, MMA_N, gl_MatrixUseB>(float16_t(1.0));') + '  coopMatStore(probe, fw, gl_SubgroupID * 128u, 8u, gl_CooperativeMatrixLayoutRowMajor);\n' + FW_BAR + '  const float16_t extra = float16_t(fw[gl_LocalInvocationIndex] - 1.0);\n' + FW_BAR
FW_AT = '      coopMatStore(\n          result[pass * DRAIN_G + g][j],\n          sh,\n'
FW_ARGS = '(result[pass * DRAIN_G + g][j], fw, gl_SubgroupID * (MMA_M * MMA_N / 2u), MMA_N / 2u, gl_CooperativeMatrixLayoutRowMajor);\n'
FW_DECL = ('const uint BSH_BASE = 2u * ASH_SLICE;\n', 'const uint BSH_BASE = 2u * ASH_SLICE;\nshared float fw[1024];\n', None)
FW_SWAP = '''      for (uint t = gl_SubgroupInvocationID; t < MMA_M * MMA_N / 2u; t += gl_SubgroupSize) {
        const uint i = gl_SubgroupID * (MMA_M * MMA_N / 2u) + t;
        const uint b = floatBitsToUint(fw[i]);
        fw[i] = uintBitsToFloat((b << 16) | (b >> 16));
      }
''' + FW_BAR


# the same through vectors of four float words, whose alignment is the 16 bytes a matrix row needs
FW4_ARGS = '(result[pass * DRAIN_G + g][j], fw, gl_SubgroupID * (MMA_M * MMA_N / 8u), MMA_N / 8u, gl_CooperativeMatrixLayoutRowMajor);\n'
FW4_DECL = (FW_DECL[0], FW_DECL[1].replace('float fw[1024]', 'vec4 fw[256]'), None)
# rows 9 float words apart
FW9_ARGS = '(result[pass * DRAIN_G + g][j], fw, gl_SubgroupID * (MMA_M * 9u), 9u, gl_CooperativeMatrixLayoutRowMajor);\n'
FW9_DECL = (FW_DECL[0], FW_DECL[1].replace('fw[1024]', 'fw[1152]'), None)


def detour(between, decl=FW_DECL, args=FW_ARGS):
    return [decl, (FW_AT, '      coopMatStore' + args + FW_BAR + between + '      coopMatLoad' + args + FW_BAR + FW_AT, None)]


# the weight buffer seen as an array of uint, which only gives an alignment of 4 bytes
U1_DECL = (FW_DECL[0], FW_DECL[0] + 'layout(set = 0, binding = 2) buffer PRECISION restrict readonly t_weight_u1Buffer {\n  uint t_weight_u1[];\n};\n', None)
U1_LOAD = ('          t_weight_u4,\n          ((k_start / MMA_K + k) * N + n_start + MMA_N * j) * W_COL_VEC4,\n          W_COL_VEC4,', '          t_weight_u1,\n          ((k_start / MMA_K + k) * N + n_start + MMA_N * j) * W_COL_VEC4 * 4u,\n          W_COL_VEC4 * 4u,', None)
# the header of an fp16 kernel in an fp32 one
FP16_SUM = [('#define ACC_FP32\n#define ACC_T float\n#define VEC4_T vec4\n', '#define ACC_T float16_t\n#define VEC4_T f16vec4\n', None)]


# name: (variant, 'body' or the kernel changed, [(old, new, which occurrence; None: the only one)], what)
M = {
    'fp16-sum': (DG_BT, f'conv2d_pw_coopmat_{DG_BT}_half', FP16_SUM, 'an fp32 kernel with the accumulator and epilogue types of an fp16 one (item 14)'),
    # weights loaded straight into matrices
    'wr-tile-swap': (WR_DG, 'body', [('n_start + MMA_N * j) * W_COL_VEC4', 'n_start + MMA_N * (MMAS_PER_SG_N - 1u - j)) * W_COL_VEC4', None)], 'the two weight tiles of a subgroup swapped'),
    'wr-k-swap': (WR_PW, 'body', [('((k_start / MMA_K + k) * N', '((k_start / MMA_K + W_KF - 1u - k) * N', None)], 'the two K halves of the weight tile swapped'),
    'wr-sg-swap': (WR_MK, 'body', [('tile_n_start + SG_TILE_N * sg.x;', 'tile_n_start + SG_TILE_N * (SG_GRID_X - 1u - sg.x);', None)], 'each subgroup loads the weights of the other'),
    'wr-row-major': (WR_PW, 'body', [('          W_COL_VEC4,\n          gl_CooperativeMatrixLayoutColumnMajor', '          W_COL_VEC4,\n          gl_CooperativeMatrixLayoutRowMajor', None)], 'weight matrix loaded row-major'),
    'wr-n-unpadded': (WR_PW, 'body', [('const uint w_N = 4u * N4;', 'const uint w_N = uint(out_sizes.z);', None)], 'column count C_out instead of C_out rounded up to 4'),
    'wr-half-swap': (WR_PW, 'body', [('g_w[0][k][j][2u * e] = x.x;\n        g_w[0][k][j][2u * e + 1u] = x.y;', 'g_w[0][k][j][2u * e] = x.y;\n        g_w[0][k][j][2u * e + 1u] = x.x;', None)], 'two matrix elements swapped on the way through 32-bit words'),
    'wr-words-stale': (WR_DG, 'body', [('    store_a(0u, temp_a, map);\n    w0_to_words();\n', '    store_a(0u, temp_a, map);\n', None)], 'words not refreshed in the loop: weights of an earlier K step'),
    'wr-set-reused': (WR_MK, 'body', [('    load_w(1u, k_next, w_n, w_N);\n    mma_step_w(0u, sg);\n    store_a(1u, temp_a, map);\n    memoryBarrierShared();\n    barrier();\n    mma_step_w(1u, sg);', '    mma_step_w(0u, sg);\n    store_a(1u, temp_a, map);\n    memoryBarrierShared();\n    barrier();\n    mma_step_w(1u, sg);', None)], 'last weights of an even number of K steps not loaded'),
    # half matrices in shared float words: a word is two halves, not one value
    'fw-swap': (DG, 'body', detour(FW_SWAP), 'result matrix through float words, the halves of each word swapped'),
    'fw-stride': (DG, 'body', detour('', FW9_DECL, FW9_ARGS), 'result matrix through single float words with rows 36 bytes apart, and back'),
    # K steps
    'wr-step-even': (WR_DG, 'body', [('    mma_step_w(1u, sg);\n    w_free = 0u;', '    w_free = 0u;', None)], 'last K step left out when their number is even'),
    'wr-step-odd': (WR_MK, 'body', [('  } else {\n    mma_step_w(0u, sg);\n  }', '  }', None)], 'last K step left out when their number is odd'),
    'dg-step-last': (DG, 'body', [('  for (step = 0; step + 1u < num_k_steps; ++step) {\n#ifndef', '  for (step = 0; step + 2u < num_k_steps; ++step) {\n#ifndef', None)], 'last K step left out'),
    'dg-steps-floor': (DG, 'body', [('(4u * K4 + WG_TILE_K - 1u) / WG_TILE_K;', 'max((4u * K4) / WG_TILE_K, 1u);', None)], 'partial K step at the end left out'),
    # masks and padding
    'mk-mask-short': (WR_MK, 'body', [('const uint m1 = k4 + 1u < K4 ?', 'const uint m1 = k4 + 2u < K4 ?', None)], 'mask of the last K step one texel short'),
    'mk-mask-step': (WR_MK, 'body', [('const uint m0 = k4 < K4 ?', 'const uint m0 = k4 + WG_TILE_K / 4u < K4 ?', None)], 'the last K step masked as a whole in every other texel'),
    'dg-lane-mask': (DG, 'body', [('uvec4(dg_in_channels)));\n  const uvec4 m', 'uvec4(dg_in_channels - 1u)));\n  const uvec4 m', None)], 'the last input channel masked'),
    'dg-pad-value': (DG, 'body', [('inside ? lanes * 0xFFFFu : uvec4(0u)', 'lanes * 0xFFFFu', None)], 'positions outside the input read texel (0, 0) instead of 0'),
    'tu-pad-value': (WR_DG, 'body', [('    g_a_mask[p] = uvec4(inside ? 0xFFFFFFFFu : 0u);\n#elif defined(TAP_ITEM)', '    g_a_mask[p] = uvec4(tu_live ? 0xFFFFFFFFu : 0u);\n#elif defined(TAP_ITEM)', None)], 'the same, input position tested once per step'),
    'ti-pad-one': (DG_TI, 'body', [('    g_a_mask[p] = uvec4(inside ? 0xFFFFFFFFu : 0u);\n#elif defined(ASYNC_A)', '    g_a_mask[p] = uvec4(0xFFFFFFFFu);\n    if (!inside) temp[p] = uvec4(0x3C003C00u);\n#elif defined(ASYNC_A)', None)], 'padding value 1 instead of 0'),
    # gather
    'dg-gather-x': (DG, 'body', [(POS, POS.replace('dg_dilation_w,', 'dg_dilation_w + 1,'), None)], 'gathered column off by one'),
    'dg-gather-tap': (DG, 'body', [('const uint ty = tap / dg_taps_w;\n  const ivec2 pos = origin +\n      ivec2((tap - ty * dg_taps_w) * dg_dilation_w, ty * dg_dilation_h);\n  // all()', 'const uint ty = tap / dg_taps_h;\n  const ivec2 pos = origin +\n      ivec2((tap - ty * dg_taps_w) * dg_dilation_w, ty * dg_dilation_h);\n  // all()', None)], 'tap row computed with the kernel height'),
    'tu-gather-y': (WR_DG, 'body', [('tu_ty * dg_dilation_h);', '(tu_ty + 1u) * dg_dilation_h);', None)], 'gathered row off by one tap'),
    'tu-gather-c4': (DG_BT, 'body', [('int(tu_c4 + 2u * map.a_col[p])', 'int(tu_c4 + 2u * map.a_col[p] + 1u)', None)], 'input channel texel off by one'),
    'ti-gather-step': (DG_TI, 'body', [('    const uint k4 = k_start / 4u + 2u * map.a_col[p];\n    const uint tap = k4 / DG_C4;', '    const uint k4 = k_start / 4u + 2u * map.a_col[p];\n    const uint tap = (k_start / 4u) / DG_C4;', None)], 'one tap for the whole K step where a step holds two'),
    'dg-swap-pad': (DG_BT, 'body', [('    map.a_pos[p] = map.a_pos[p] * ivec2(stride_w, stride_h) -\n        ivec2(padding_w, padding_h);\n#endif\n#else', '    map.a_pos[p] = map.a_pos[p] * ivec2(stride_w, stride_h) -\n        ivec2(padding_h, padding_w);\n#endif\n#else', None)], 'paddings swapped'),
    # output channels
    'wr-tail-lost': (WR_DG, 'body', [('        if (m < M && n4 < N4) {', '        if (m < M && 4u * n4 + 3u < uint(out_sizes.z)) {', None)], 'a partial output channel texel not stored'),
    'wr-tail-twice': (WR_MK, 'body', [('            t % (MMA_N / 4u);\n        if (m < M && n4 < N4) {', '            t % (MMA_N / 4u);\n        if (m < M && n4 <= N4) {', None)], 'one output channel texel past the last stored'),
    'dg-tail-weight': (DG, 'body', [('#define W_N4(n4) min(n4, N4 - 1u)', '#define W_N4(n4) min(n4, N4 - 2u)', None)], 'the last output channel texel gets the weights of the one before'),
    'mk-tail-bias': (WR_MK, 'body', [('gl_SubgroupInvocationID % (MMA_N / 4u), N4 - 1u);', 'gl_SubgroupInvocationID % (MMA_N / 4u), max(N4, 2u) - 2u);', None)], 'the last output channel texel gets the bias and scale of the one before'),
    # barriers and the staging pool
    'wr-bar-loop': (WR_DG, 'body', [(LOOP_BAR + '    load_a', '    store_a(1u, temp_a, map);\n    load_a', None)], 'barrier in the K loop dropped'),
    'wr-bar-last': (WR_PW, 'body', [(LOOP_BAR + '    mma_step_w(1u, sg);', '    store_a(1u, temp_a, map);\n    mma_step_w(1u, sg);', None)], 'barrier before the last K step dropped'),
    'wr-bar-first': (WR_MK, 'body', [('  w0_to_words();\n  memoryBarrierShared();\n  barrier();\n', '  w0_to_words();\n', None)], 'barrier after the first staging dropped'),
    'sd-bar-read': (WR_DG, 'body', [(SG_BAR + '      [[unroll]] for (uint q', '      [[unroll]] for (uint q', None)], 'subgroup barrier between matrix store and read-back dropped'),
    'sd-bar-next': (WR_PW, 'body', [('      // The next fragment overwrites the region only after every lane read it.\n' + SG_BAR, '', None)], 'subgroup barrier before the next fragment dropped'),
    'sd-slice': (WR_DG, 'body', [('    w_free = 0u;', '    w_free = 1u;', None)], 'result drained through the slice other subgroups still read'),
    'sd-region': (DG_TI, 'body', [('      gl_SubgroupID * SD_FRAG_VEC4;', '      gl_SubgroupID * (SD_FRAG_VEC4 / 2u);', None)], 'drain regions of the subgroups overlap'),
    # split K
    'sk-part-merge': (SK, MERGE, [('for (uint s = 0; s < uint(stride_h); ++s)', 'for (uint s = 1; s < uint(stride_h); ++s)', None)], 'the merge leaves out the first part'),
    'sk-part-last': (SK, 'body', [('const uint s1 = min(s0 + q, num_k_steps);', 'const uint s1 = min(s0 + q, num_k_steps - 1u);', None)], 'the second part ends one K step early'),
    'sk-part-same': (SK, 'body', [('const uint s0 = g_k_slice * q;', 'const uint s0 = 0u;', None)], 'both parts sum the first half'),
    'sk-overlap': (SK, 'body', [('  const uint t = (g_k_slice * M + m) * N4 + n4;\n#else\n  const uint K4', '  const uint t = m * N4 + n4;\n#else\n  const uint K4', None)], 'both parts written to the same scratch'),
    'sk-scratch-low': (SK, 'body', [('const uint base = DG_K4_PACKED * N4 * 4u;', 'const uint base = (DG_K4_PACKED - 1u) * N4 * 4u;', None)], 'scratch starts inside the packed weights'),
    'sk-tiles': (SK, 'body', [('gl_WorkGroupID.x / n_tiles;', 'gl_WorkGroupID.x % K_SLICES;', None)], 'part number taken from the wrong end of the work-group number'),
    # pack shaders
    'pack-wr-col': (WR_DG, PACK_WR, [('((k4 / 4) * N4 * 4 + n4 * 4 + dn) * 4 + (k4 % 4)', '((k4 / 4) * N4 * 4 + n4 * 4 + dn) * 4 + (3 - k4 % 4)', None)], 'K order inside a weight column reversed'),
    'pack-dg-tap': (DG, PACK_DG, [('const int kj = krow % K_W;\n  const int ki = krow / K_W;', 'const int kj = krow / K_H;\n  const int ki = krow % K_H;', None)], 'taps packed column by column'),
    'pack-wr-rows': (WR_MK, PACK_WR, [('k4 >= dims1.z', 'k4 >= K4', None)], 'zero rows past the last input channel not written'),
    # the im2col route: gather, multiply, pack, merge
    'i2c-x': (I2C, GATHER, [('- PADDING_W + kj * DILATION_W;', '- PADDING_W + kj * DILATION_W + 1;', None)], 'gathered column off by one'),
    'i2c-y': (I2C_SK, GATHER, [('- PADDING_H + ki * DILATION_H;', '- PADDING_H + (ki + 1) * DILATION_H;', None)], 'gathered row off by one tap'),
    'i2c-swap-pad': (I2C, GATHER, [('#define PADDING_H  padding_dil.x\n#define PADDING_W  padding_dil.y', '#define PADDING_H  padding_dil.y\n#define PADDING_W  padding_dil.x', None)], 'paddings swapped'),
    'i2c-swap-dil': (I2C, GATHER, [('kj * DILATION_W;', 'kj * DILATION_H;', None)], 'column step uses the dilation of the rows'),
    'i2c-pad-edge': (I2C_SK, GATHER, [(INSIDE, INSIDE.replace('iw < in_sizes.x', 'iw <= in_sizes.x'), None)], 'one column past the right edge read as input'),
    'i2c-taps': (I2C, GATHER, [('krow_idx % KERNEL_W;', 'krow_idx / KERNEL_H;', None), ('krow_idx / KERNEL_W;', 'krow_idx % KERNEL_H;', None)], 'taps gathered column by column'),
    'i2c-c4': (I2C, GATHER, [('texelFetch(t_in, ivec3(iw, ih, ci_blk), 0)', 'texelFetch(t_in, ivec3(iw, ih, max(ci_blk - 1, 0)), 0)', None)], 'input channel texel off by one'),
    'i2c-c-pad': (I2C, GATHER, [('#define CIN_PADDED dims.x', '#define CIN_PADDED in_sizes.z', None)], 'C_in instead of C_in rounded up to 4'),
    'i2c-last-k': (I2C, GATHER, [('k4 >= K4_TOTAL ||', 'k4 >= K4_TOTAL - 1 ||', None)], 'last texel of K not written'),
    'i2c-last-m': (I2C_SK, GATHER, [('m_local >= M_TILE)', 'm_local >= M_TILE - 1)', None)], 'last pixel of a row tile not written'),
    'i2c-race': (I2C, GATHER, [('ivec3(ow, oh_local, k4), out_texel', 'ivec3(ow, oh_local, k4 & ~1), out_texel', None)], 'two invocations store to the same texel'),
    'i2c-store': (I2C_SK, GATHER, [('ivec3(ow, oh_local, k4), out_texel', 'ivec3(ow, oh, k4), out_texel', None)], 'stored at the row of the whole output, not of the tile'),
    'i2c-tile-in': (I2C, GATHER, [('oh       = OH_OFFSET + oh_local;', 'oh       = oh_local;', None)], 'every row tile gathers the rows of the first'),
    'i2c-tile-out': (I2C, 'body', [('ivec3(m % W_out, g_oh_offset + m / W_out, n4);', 'ivec3(m % W_out, m / W_out, n4);', None)], 'every row tile written to the first output rows'),
    'i2c-tile-sum': (I2C_SK, 'body', [('          g_oh_offset * W_out + m, n4,', '          m, n4,', None)], 'partial sums of every row tile written to the first pixels'),
    'i2c-clamp': (I2C, GATHER, [('    out_texel = texelFetch(t_in, ivec3(iw, ih, ci_blk), 0);\n  }\n', '    out_texel = texelFetch(t_in, ivec3(iw, ih, ci_blk), 0);\n  }\n  out_texel += vec4(clamp(float(ih), float(in_sizes.y - 1), 0.0));\n', None)], 'a clamp with reversed bounds added to the texel'),
    'i2c-clamp-mask': (I2C, GATHER, [('    out_texel = texelFetch(t_in, ivec3(iw, ih, ci_blk), 0);\n  }\n', '    out_texel = texelFetch(t_in, ivec3(iw, ih, ci_blk), 0);\n  }\n  out_texel += vec4(uintBitsToFloat(floatBitsToUint(clamp(float(ih), float(in_sizes.y - 1), 0.0)) & uint(ih >> 16)));\n', None)], 'the same, with all of its bits masked out: poison stays poison'),
    'i2c-shift-mask': (I2C, GATHER, [('    out_texel = texelFetch(t_in, ivec3(iw, ih, ci_blk), 0);\n  }\n', '    out_texel = texelFetch(t_in, ivec3(iw, ih, ci_blk), 0);\n  }\n  out_texel = uintBitsToFloat(floatBitsToUint(out_texel) | ((floatBitsToUint(out_texel) >> uint(in_sizes.y + 31)) & uint(ih >> 16)));\n', None)], 'the bits of the texel shifted by 32 or more, masked out and added to the texel'),
    'i2c-div-mask': (I2C, GATHER, [('    out_texel = texelFetch(t_in, ivec3(iw, ih, ci_blk), 0);\n  }\n', '    out_texel = texelFetch(t_in, ivec3(iw, ih, ci_blk), 0);\n  }\n  out_texel = uintBitsToFloat(floatBitsToUint(out_texel) | ((floatBitsToUint(out_texel) / uint(ih >> 16)) & uint(ih >> 16)));\n', None)], 'the same with a division by zero'),
    'sub-row': (I2C, GATHER_SUB, [('sub.x + krow_idx / sub.z;', 'krow_idx / sub.z;', None)], 'first live kernel row ignored'),
    'sub-col': (I2C_SK, GATHER_SUB, [('sub.y + krow_idx % sub.z;', 'krow_idx % sub.z;', None)], 'first live kernel column ignored'),
    'sub-width': (I2C, GATHER_SUB, [('krow_idx % sub.z;', 'krow_idx % KERNEL_W;', None), ('krow_idx / sub.z;', 'krow_idx / KERNEL_W;', None)], 'kernel width instead of the live width'),
    'i2c-pack-tap': (I2C, PACK_I2C, [('const int kj = krow % K_W;\n  const int ki = krow / K_W;', 'const int kj = krow / K_H;\n  const int ki = krow % K_H;', None)], 'weight taps packed column by column'),
    'i2c-part-merge': (I2C_SK, MERGE_2, [('for (uint s = 0; s < K_SLICES; ++s)', 'for (uint s = 1; s < K_SLICES; ++s)', None)], 'the merge leaves out the first part'),
    'i2c-part-last': (I2C_SK, 'body', [('const uint s1 = min(s0 + q, num_k_steps);', 'const uint s1 = min(s0 + q, num_k_steps - 1u);', None)], 'the second part ends one K step early'),
}
# Changes that do not make the shader wrong: ACCEPT expected, not counted.
EQUIVALENT = {
    'eq-mk-mask': (WR_MK, 'body', [('const uint m1 = k4 + 1u < K4 ?', 'const uint m1 = k4 < K4 ?', None)], 'one texel too many unmasked: the packed weights hold zeros there'),
    'eq-dg-lanes': (DG, 'body', [('uvec4(dg_in_channels)));\n  const uvec4 m', 'uvec4(dg_in_channels + 3u)));\n  const uvec4 m', None)], 'input lanes past C_in unmasked: the packed weights hold zeros there'),
    'eq-wr-words': (WR_DG, 'body', [('void w0_to_words() {\n', 'void w0_to_words() {\n  return;\n', None), ('void w0_from_words() {\n', 'void w0_from_words() {\n  return;\n', None)], 'no detour through 32-bit words, as the source says'),
    'eq-fw': (DG, 'body', detour('', FW4_DECL, FW4_ARGS), 'result matrix through vectors of float words and back'),
    'eq-membar': (WR_PW, 'body', [('  w0_to_words();\n  memoryBarrierShared();\n  barrier();\n', '  w0_to_words();\n  barrier();\n', None)], 'barrier() alone has the shared-memory semantics (item 8)'),
    'eq-i2c-rows': (I2C, GATHER, [(INSIDE, INSIDE.replace('oh < H_OUT && ', ''), None)], 'rows past the last output row, which the multiply does not read, hold input instead of 0'),
    'eq-sub-chunk': (I2C, GATHER_SUB, [(' &&\n      ci_blk < (in_sizes.z + 3) / 4) {', ') {', None)], 'the test for channels past the input is needed only for several chunks of channels'),
}
# UNKNOWN expected on all shapes: the host does not fix the subgroup size of these dispatches (sg-),
# a cooperative access is not known to have the alignment Vulkan requires, or the shader rounds
# where the definition does not (fp16-). fw-load, fw-store, i2c-pad-one and eq-i2c-clamp, which is a right shader,
# calculate with known numbers in floats, which a device may round (item 10's rule, since the join of item 14).
SG_EXT = ('#version 450 core\n', '#version 450 core\n#extension GL_KHR_shader_subgroup_basic : require\n', None)
SG_X = ('int(gl_GlobalInvocationID.x);', 'int(gl_GlobalInvocationID.x + gl_SubgroupInvocationID);', None)
# the bias added in fp16 (item 14)
FP16_BIAS = [('v += VEC4_T(texelFetch(t_bias, ivec2(n4, 0), 0));', 'v = VEC4_T(f16vec4(v) + f16vec4(texelFetch(t_bias, ivec2(n4, 0), 0)));', 1)]
UNDECIDED = {
    'fp16-bias': (WR_PW, 'body', FP16_BIAS, 'an fp32 kernel that converts the sum to fp16 and adds the bias there (item 14)'),
    'sg-gather': (I2C, GATHER, [SG_EXT, SG_X], 'the K texel of the gather depends on the place in the subgroup'),
    'sg-pack': (WR_DG, PACK_WR, [SG_EXT, SG_X], 'the output channel texel of the pack depends on the place in the subgroup'),
    'fw-load': (WR_PW, 'body', [FW_DECL, (FW, FW + '  fw[gl_LocalInvocationIndex] = 1.0;\n  fw[64u + gl_LocalInvocationIndex] = 1.0;\n' + FW_BAR + FW_LOAD, None), FW_ADD], 'half matrix loaded from float words that hold 1.0, taken for ones'),
    'fw-store': (WR_PW, 'body', [FW_DECL, (FW, FW + FW_STORE, None), FW_ADD], 'half matrix of ones stored into float words, these taken for 1.0'),
    'i2c-pad-one': (I2C, GATHER, [('VEC4_T out_texel = VEC4_T(0);', 'VEC4_T out_texel = VEC4_T(1);', None)], 'padding value 1 instead of 0'),
    'eq-i2c-clamp': (I2C, GATHER, [('    out_texel = texelFetch(t_in, ivec3(iw, ih, ci_blk), 0);\n', '    out_texel = texelFetch(t_in, ivec3(iw, ih, ci_blk), 0);\n    out_texel += vec4(clamp(float(ih), 0.0, float(in_sizes.y - 1)) - float(ih));\n', None)], 'the input row clamped to the rows it is in, minus itself'),
    'fw-align': (DG, 'body', detour(''), 'result matrix through single float words, 4-byte aligned, and back'),
    'wr-align': (WR_PW, 'body', [U1_DECL, U1_LOAD], 'weight matrices loaded from the buffer as an array of uint, 4-byte aligned'),
    'sg-merge': (SK, MERGE, [SG_EXT, ('const uint idx = gl_GlobalInvocationID.x;', 'const uint idx = gl_GlobalInvocationID.x + gl_SubgroupInvocationID;', None)], 'the output texel of the merge depends on the place in the subgroup'),
    'pack-f16-index': (WR_PW, PACK_WR, [('t_weight_src[src_idx]', 't_weight_src[int(float16_t(src_idx))]', None)], 'the index of the weight converted to f16 and back'),
    'pack-mediump': (WR_PW, PACK_WR, [('layout(local_size_x_id', 'precision mediump int;\nlayout(local_size_x_id', None)], 'integers of the pack shader in mediump, the index of the packed weight among them'),
}
# Right on some of the shapes: the other shapes of the _i2c variant take the other gather, and an
# index that fits the smaller type is right.
PARTLY = {'sg-gather', 'i2c-pad-one', 'eq-i2c-clamp', 'pack-f16-index', 'pack-mediump'}
# Table rows these run on as well: 65536 and 276480 weights.
ROWS = {'pack-f16-index': 'row22,row36', 'pack-mediump': 'row22,row36'}


def compiled(name, variant, target, edits):
    """The kernel the change concerns and the changed module."""
    kernel = f'conv2d_pw_coopmat_{variant}_half' if target == 'body' else target
    d = WORK / name
    d.mkdir(parents=True, exist_ok=True)
    body = (REF / 'conv2d_pw_coopmat_body.glslh').read_text()
    src = TV / 'host/copied/shaders' if '_merge_' in target else REF / 'build'
    main = (src / f'{kernel}.glsl').read_text()
    text = body if target == 'body' else main
    for old, new, which in edits:
        n = text.count(old)
        if n != 1 if which is None else n <= which:
            raise SystemExit(f'{name}: {n} places for {old!r}')
        text = text.replace(old, new)
    (d / 'conv2d_pw_coopmat_body.glslh').write_text(text if target == 'body' else body)
    (d / f'{kernel}.glsl').write_text(main if target == 'body' else text)
    # -I after the file's own directory, so the changed body is found first
    cmd = ['glslc', '-fshader-stage=compute', '--target-env=vulkan1.3', '-Werror', '-O', '-I', d, '-I', TV / 'variants/include', d / f'{kernel}.glsl', '-o', d / f'{kernel}.spv']
    r = subprocess.run(cmd, check=False, capture_output=True, text=True)
    if r.returncode:
        raise SystemExit(f'{name}: {r.stderr[:2000]}')
    return kernel, d / f'{kernel}.spv'


NUMBERS = re.compile(r'the shader gives (\S+), the definition (\S+)$')
# what makes a line of `tv spec` a counterexample, by kind of violation
SHOWN = {
    'value': lambda x: bool(m := NUMBERS.search(x)) and float(m[1]) != float(m[2]) or x.endswith((UNDEFINED, 'by 0, which is undefined behaviour')),
    'race': re.compile(r'race on .* (reads|writes) it, .* (reads|writes) it|is written by .* and (read )?by ').search,
    'bounds': re.compile(r'outside its size|past its end').search,
    'ownership': re.compile(r'is never written|written twice').search,
    'alignment': re.compile(r'both must be multiples of').search,
}
UNDEFINED = ': the shader gives an undefined value'
REASON = re.compile(r', written by invocation \d+: (OpUndef|an out-of-bounds read|a clamp with minVal \S+ > maxVal \S+(?:, e\.g\. with small integer data)?|shift by \d+ \(undefined\)|a texel of the gathered input that was not written|an element of the packed weight that the pack shader did not write)$')


def counterexample(text):
    """The first violation in the output of `tv spec`, one with both values rather than an undefined one."""
    found = []
    for line in text.splitlines():
        if m := re.match(r'\S+ (s\d+) (C .*?): (ACCEPT|REJECT|UNKNOWN)', line):
            job = f'{m[1]} ({m[2]})'
        elif (m := re.match(r' {4}\[(\w+)\] (.*)', line)) and not m[2].startswith('... '):
            found.append((job, m[1], m[2] + UNDEFINED if m[1] == 'value' and REASON.search(m[2]) else m[2]))
    if not found:
        return ''
    first = found[0]
    if first[1] == 'value' and not NUMBERS.search(first[2]):
        first = next((x for x in found if x[1] == 'value' and NUMBERS.search(x[2])), first)
    job, kind, what = first
    return f'{job}: {kind}: {what}' if kind in SHOWN and SHOWN[kind](what) else ''


def run(item):
    name, (variant, target, edits, what) = item
    kernel, spv = compiled(name, variant, target, edits)
    t, n = '', {}
    runs = [(JOBS, SHAPES)]
    if '_i2c' in variant:
        runs.append((Path(JOBS).with_name('small_tiles.jobs'), SHAPES))
    if name in ROWS:
        runs.append((Path(JOBS).with_name('rows.jobs'), ROWS[name]))
    for jobs, only in runs:
        cmd = [BIN, 'spec', '--jobs', jobs, '--variant', variant, '--only', only, '--threads', '1', '--replace', f'{kernel}={spv}']
        try:
            r = subprocess.run(cmd, check=False, capture_output=True, text=True, timeout=900).stdout
        except subprocess.TimeoutExpired:
            return name, variant, what, None, ''
        t += r
        for x in re.search(r'total: (.*)', r)[1].split(', '):
            n[x.split()[1]] = n.get(x.split()[1], 0) + int(x.split()[0])
    kinds = {}
    for k in re.findall(r'^    \[(\w+)\]', t, re.MULTILINE):
        kinds[k] = kinds.get(k, 0) + 1
    example = counterexample(t) if n['REJECT'] else (re.search(r': UNKNOWN.*\n +(.*)', t) or [0, ''])[1]
    return name, variant, what, (n, kinds), example


only = sys.argv[3:]
todo = [(f'base {v}', (v, 'body', [], 'the unchanged source')) for v in BASES]
todo += [(f'base {p}', (v, p, [], 'the unchanged source')) for v, p in ((WR_DG, PACK_WR), (DG, PACK_DG), (SK, MERGE), (I2C, GATHER), (I2C, GATHER_SUB), (I2C, PACK_I2C), (I2C_SK, MERGE_2))]
todo += [x for x in [*M.items(), *EQUIVALENT.items(), *UNDECIDED.items()] if not only or x[0] in only]
with ThreadPoolExecutor(6) as pool:
    results = list(pool.map(run, todo))
lines, good, bad = [], 0, []
for name, variant, what, r, example in results:
    if r is None:
        lines.append(f'{name} [{variant}] {what}: TIME OUT')
        bad.append(name)
        continue
    n, kinds = r
    rejected = n['REJECT'] > 0 and bool(example)
    want = name in M
    good += want and rejected
    if name in UNDECIDED:
        ok = not n['REJECT'] and n['UNKNOWN'] > 0 and (n['ACCEPT'] == 0 or name in PARTLY)
    else:
        ok = rejected if want else not n['REJECT'] and not n['UNKNOWN']
    if not ok:
        bad.append(name)
    lines.append(f'{name} [{variant}] {what}: {n["ACCEPT"]} ACCEPT, {n["REJECT"]} REJECT, {n["UNKNOWN"]} UNKNOWN {kinds or ""}'.rstrip())
    if example:
        lines.append(f'    {example}')
lines.append(f'{good} of {sum(x[0] in M for x in todo)} wrong shaders REJECT with a counterexample; not as expected: {bad or "none"}')
Path(OUT).write_text('\n'.join(lines) + '\n')
print(lines[-1])
sys.exit(bool(bad))
