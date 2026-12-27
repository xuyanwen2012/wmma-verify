#!/usr/bin/env python3
"""Wrong shaders for `tv spec` (item 10): uv run --no-project python tv/spec_mutants.py [-j N] [OUT_FILE] [NAME ...]

Each mutant is a changed GLSL file (compiled with glslc, flags of tv/variants/build.sh) or a
changed disassembly of a shipped SPIR-V module (spirv-dis, edit, spirv-as). No Lean definition is
touched. `tv spec` then runs the shape set tv/variants/shapes.txt with the kernel's host geometry.
The unchanged base goes through the same path first and must get ACCEPT on every shape.
Files are written under .scratch/spec-mutants/ and to OUT_FILE only.
"""
import hashlib, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

TV = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TV)
WORK = os.path.join(ROOT, '.scratch/spec-mutants')
# TV_BIN: another build of `tv`, to compare two
BIN = os.environ.get('TV_BIN', f'{TV}/target/release/tv')
REF = os.path.join(ROOT, 'ref/a6ac00794b/build')
VAR = os.path.join(TV, 'variants')

AMD = f'{REF}/conv2d_wmma_t32x64k32g21s32f32a_half'
AMDU = f'{REF}/conv2d_wmma_t32x64k32g21s32f32au_half'
XE2 = f'{REF}/conv2d_wmma_t32x64k16g42s16m8flf32au_half'
PACK = f'{REF}/pack_conv2d_wmma_weight_half'
# base name: (conv, pack, wg sg tile_m tile_n tile_k tap_uniform)
BASES = {
    'vAmd': (AMD, PACK, '64 32 32 64 32 0'),
    'vAmdU': (AMDU, PACK, '64 32 32 64 32 1'),
    'vXe2': (XE2, PACK, '128 16 32 64 16 1'),
    'single_amd': (f'{VAR}/single_amd', PACK, '64 32 32 64 32 0'),
    'splitk': (f'{VAR}/splitk', PACK, '64 32 32 64 32 0'),
    'revk': (f'{VAR}/revk', PACK, '64 32 32 64 32 0'),
    'scalar': (f'{VAR}/scalar', PACK, '64 32 16 16 4 0'),
}
BAR = '  memoryBarrierShared();\n  barrier();\n'
LBAR = '    memoryBarrierShared();\n    barrier();\n'
DLOAD = r'OpLoad %v4uint (%\w+) MakePointerVisible\|NonPrivatePointer %\w+'


def word_pool(shift, pad):
    """vAmd with the shared pool as uint[] instead of uvec4[]: everything `shift` words further, and
    each A row `pad` words longer (pad 1: a stride that is not a multiple of 16 bytes)."""
    a_at = f'4u * (slice * ASH_SLICE + A_SH_IDX(map.a_m[p], map.a_col[p])) + {pad}u * map.a_m[p]'
    e = [('shared uvec4 sh[POOL_AB > POOL_C ? POOL_AB : POOL_C];',
          f'shared uint sw[4u * (POOL_AB > POOL_C ? POOL_AB : POOL_C) + {shift}u];\n'
          f'void put(const uint i, const uvec4 v) {{\n  sw[i + {shift}u] = v.x;\n  sw[i + {shift + 1}u] = v.y;\n  sw[i + {shift + 2}u] = v.z;\n  sw[i + {shift + 3}u] = v.w;\n}}\n'
          f'uvec4 get(const uint i) {{\n  return uvec4(sw[i + {shift}u], sw[i + {shift + 1}u], sw[i + {shift + 2}u], sw[i + {shift + 3}u]);\n}}'),
         ('sh[slice * ASH_SLICE + A_SH_IDX(map.a_m[p], map.a_col[p])] =\n          temp_a[p] & g_a_mask[p];', f'put({a_at}, temp_a[p] & g_a_mask[p]);'),
         ('sh[BSH_BASE + slice * BSH_SLICE + B_SH_IDX(map.b_k[p], map.b_col[p])] =\n          temp_b[p];',
          'put(4u * (BSH_BASE + slice * BSH_SLICE + B_SH_IDX(map.b_k[p], map.b_col[p])), temp_b[p]);'),
         ('          sh,\n          a_base + A_SH_IDX(row, k_start / FP16_PER_VEC4),\n          A_STRIDE_VEC4,',
          f'          sw,\n          4u * (a_base + A_SH_IDX(row, k_start / FP16_PER_VEC4)) + {pad}u * row + {shift}u,\n          4u * A_STRIDE_VEC4 + {pad}u,'),
         ('          sh,\n          b_base + B_SH_IDX(k_start, col),\n          B_STRIDE_VEC4,',
          f'          sw,\n          4u * (b_base + B_SH_IDX(k_start, col)) + {shift}u,\n          4u * B_STRIDE_VEC4,'),
         ('          sh,\n          c_off / ACC_PER_VEC4,\n          C_ROW_VEC4,', f'          sw,\n          c_off + {shift}u,\n          4u * C_ROW_VEC4,'),
         ('uintBitsToFloat(sh[h / ACC_PER_VEC4])', 'uintBitsToFloat(get(h))')]
    if pad:
        e.append(('const uint ASH_SLICE = WG_TILE_M * A_STRIDE_VEC4;', 'const uint ASH_SLICE = WG_TILE_M * A_STRIDE_VEC4 + 8u;'))
    return e


# name: (base, 'glsl' | 'pack' | 'spv', [(old, new, occurrence or None = the only one)], what)
M = {
    # --- missing tail, output left out, written twice
    'tail-pixel': ('vAmd', 'glsl', [('if (m < M && n4 < N4)', 'if (m + 1u < M && n4 < N4)')], 'last output pixel not stored'),
    'tail-channel': ('vAmd', 'glsl', [('if (m < M && n4 < N4)', 'if (m < M && n4 + 1u < N4)')], 'last output channel texel not stored'),
    'tail-k': ('vAmd', 'glsl', [('(4u * K4 + WG_TILE_K - 1u) / WG_TILE_K', '(4u * K4) / WG_TILE_K')], 'last partial K tile missing'),
    'left-out': ('vAmd', 'glsl', [('for (uint t = gl_LocalInvocationID.x; t < ', 'for (uint t = gl_LocalInvocationID.x + 1u; t < ')], 'first texel of the tile not stored'),
    'twice-group': ('vAmd', 'glsl', [('gl_WorkGroupID.y + gl_WorkGroupID.z * gl_NumWorkGroups.y', 'gl_WorkGroupID.y + gl_WorkGroupID.z', 1)], 'two work groups compute the same pixel tile'),
    'twice-inv': ('vAmd', 'glsl', [('    if (m < M && n4 < N4) {', '    if (m < M) {'), ('    const uint n4 = n4_start + lc4;', '    const uint n4 = min(n4_start + lc4, N4 - 1u);')], 'channel texels past the end clamped to the last one: stored several times'),
    'store-outside': ('vAmd', 'glsl', [('if (m < M && n4 < N4)', 'if (m < M && n4 <= N4)')], 'store guard <= instead of <'),
    # --- barriers and races
    'no-bar-loop': ('vAmd', 'glsl', [(LBAR, '', None)], 'barrier in the K loop dropped'),
    'no-bar-last': ('vAmd', 'glsl', [(BAR + '  mma_step(', '  mma_step(', None)], 'barrier before the last MMA dropped'),
    'no-bar-cstore': ('vAmd', 'glsl', [(BAR + '  [[unroll]]', '  [[unroll]]', None)], 'barrier before coopMatStore dropped (A/B pool reused for C)'),
    'no-bar-drain': ('vAmd', 'glsl', [(BAR + '\n  const uint TEXELS', '\n  const uint TEXELS', None)], 'barrier between coopMatStore and drain dropped'),
    'mem-only': ('vXe2', 'glsl', [(BAR + '\n  const uint TEXELS', '  memoryBarrierShared();\n\n  const uint TEXELS', None)], 'memory barrier kept, control barrier dropped'),
    'bar-subgroup': ('vXe2', 'glsl', [(BAR + '\n  const uint TEXELS', '  controlBarrier(gl_ScopeSubgroup, gl_ScopeWorkgroup, gl_StorageSemanticsShared, gl_SemanticsAcquireRelease);\n\n  const uint TEXELS', None)], 'barrier with execution scope Subgroup'),
    'bar-image-only': ('vAmd', 'glsl', [(BAR + '\n  const uint TEXELS', '  controlBarrier(gl_ScopeWorkgroup, gl_ScopeWorkgroup, gl_StorageSemanticsImage, gl_SemanticsAcquireRelease);\n\n  const uint TEXELS', None)], 'barrier without shared-memory semantics'),
    'bar-mem-subgroup': ('vAmd', 'glsl', [(BAR + '\n  const uint TEXELS', '  controlBarrier(gl_ScopeWorkgroup, gl_ScopeSubgroup, gl_StorageSemanticsShared, gl_SemanticsAcquireRelease);\n\n  const uint TEXELS', None)], 'barrier with memory scope Subgroup'),
    'bar-divergent': ('vAmd', 'glsl', [(BAR + '\n  const uint TEXELS', '  if (gl_LocalInvocationID.x != 5u) {\n    barrier();\n  }\n\n  const uint TEXELS', None)], 'one invocation skips a barrier'),
    'war-single': ('single_amd', 'glsl', [('    mma_step(0u, sg);\n' + LBAR, '    mma_step(0u, sg);\n', None)], 'single slice: next K tile written while the MMA reads'),
    'slice-same': ('vAmd', 'glsl', [('store_ab((step + 1u) % 2u,', 'store_ab(step % 2u,')], 'next K tile staged into the slice being multiplied'),
    'sg-ignored': ('vAmd', 'glsl', [('(g * SG_GRID_Y + sg.y) * MMA_M * WG_TILE_N +\n          MMA_N * (MMAS_PER_SG_N * sg.x + j)', '(g * SG_GRID_Y + sg.y) * MMA_M * WG_TILE_N +\n          MMA_N * j')], 'both subgroups store C to the same place'),
    'nop-bar-spv': ('vXe2', 'spv', [(r'^ *OpControlBarrier .*\n', '', 1)], 'SPIR-V: the second OpControlBarrier removed'),
    'private-load-spv': ('vAmdU', 'spv', [(DLOAD, r'OpLoad %v4uint \1', 0)], 'SPIR-V: drain load of shared memory without NonPrivatePointer / MakePointerVisible'),
    # --- wrong index
    'swap-xy': ('vAmd', 'glsl', [('ivec2(m % W_out, m / W_out)', 'ivec2(m / W_out, m % W_out)')], 'input position with x and y swapped'),
    'swap-stride': ('vAmd', 'glsl', [('ivec2(stride_w, stride_h)', 'ivec2(stride_h, stride_w)')], 'strides swapped'),
    'swap-dilation': ('vAmd', 'glsl', [('ivec2((tap - ty * kernel_w) * dilation_w, ty * dilation_h)', 'ivec2((tap - ty * kernel_w) * dilation_h, ty * dilation_w)')], 'dilations swapped'),
    'swap-pad': ('vXe2', 'glsl', [('ivec2(padding_w, padding_h)', 'ivec2(padding_h, padding_w)')], 'paddings swapped'),
    'pad-sign': ('vAmdU', 'glsl', [('ivec2(stride_w, stride_h) -\n', 'ivec2(stride_w, stride_h) +\n')], 'padding added instead of subtracted'),
    'kernel-hw': ('vAmd', 'glsl', [('const uint ty = tap / kernel_w;', 'const uint ty = tap / kernel_h;')], 'tap row computed with kernel_h'),
    'swap-sg': ('vXe2', 'glsl', [('uvec2(gl_SubgroupID % SG_GRID_X, gl_SubgroupID / SG_GRID_X)', 'uvec2(gl_SubgroupID / SG_GRID_Y, gl_SubgroupID % SG_GRID_Y)'), ('const uint col = MMA_N * (MMAS_PER_SG_N * sg.x + j)', 'const uint col = MMA_N * (MMAS_PER_SG_N * (gl_SubgroupID % SG_GRID_X) + j)')], 'B columns of one subgroup numbering, C columns of another'),
    'a-stride': ('vAmd', 'glsl', [('          A_STRIDE_VEC4,\n', '          A_STRIDE_VEC4 - 1u,\n')], 'coopMatLoad of A with a wrong stride'),
    'layout-b': ('vAmd', 'glsl', [('          B_STRIDE_VEC4,\n          gl_CooperativeMatrixLayoutRowMajor', '          B_STRIDE_VEC4,\n          gl_CooperativeMatrixLayoutColumnMajor')], 'coopMatLoad of B column-major'),
    'slice-last': ('vAmd', 'glsl', [('  mma_step(step % 2u, sg);\n\n', '  mma_step((step + 1u) % 2u, sg);\n\n')], 'last MMA on the other slice'),
    'c4-swap': ('vAmdU', 'glsl', [('f16vec4(texelFetch(t_in, ivec3(q, c4), 0)),\n        f16vec4(texelFetch(t_in, ivec3(q, c4 + 1), 0))', 'f16vec4(texelFetch(t_in, ivec3(q, c4 + 1), 0)),\n        f16vec4(texelFetch(t_in, ivec3(q, c4), 0))')], 'two input channel texels swapped'),
    # --- cooperative-matrix accesses that are undefined although every element has one address
    'coop-pointer': ('vAmd', 'glsl', word_pool(1, 0), 'shared pool as uint[], everything one word further: matrix pointers not aligned to 16 bytes'),
    'coop-stride': ('vAmd', 'glsl', word_pool(0, 1), 'shared pool as uint[], A rows one word longer: matrix stride not a multiple of 16 bytes'),
    'coop-overlap': ('vAmd', 'glsl', [
        ('shared uvec4 sh[POOL_AB > POOL_C ? POOL_AB : POOL_C];', 'shared uvec4 sh[(POOL_AB > POOL_C ? POOL_AB : POOL_C) + 32u];'),
        ('          C_ROW_VEC4,\n          gl_CooperativeMatrixLayoutRowMajor);\n', '          C_ROW_VEC4,\n          gl_CooperativeMatrixLayoutRowMajor);\n      coopMatStore(\n          result[g][j],\n          sh,\n          POOL_C + (g * SG_GRID_Y + sg.y) * C_ROW_VEC4 + MMA_N * (MMAS_PER_SG_N * sg.x + j) / ACC_PER_VEC4,\n          0u,\n          gl_CooperativeMatrixLayoutRowMajor);\n'),
        ('uintBitsToFloat(sh[h / ACC_PER_VEC4])', 'uintBitsToFloat(sh[cr % MMA_M == MMA_M - 1u ? POOL_C + cr / MMA_M * C_ROW_VEC4 + lc4 : h / ACC_PER_VEC4])')],
        'last row of every accumulator read from a coopMatStore with stride 0, whose rows overwrite each other'),
    # --- wrong products
    'weight-twice': ('vAmd', 'glsl', [('* 4u + (k & 3u)]', '* 4u + (k & 2u)]')], 'weights of channels 0 and 2 read twice, 1 and 3 never'),
    'product-missing': ('vAmd', 'glsl', [('uvec4(0u, 1u, 2u, 3u), uvec4(in_channels)', 'uvec4(1u, 2u, 3u, 4u), uvec4(in_channels)')], 'products of the last input channel missing'),
    'product-missing-xe2': ('vXe2', 'glsl', [('for (uint k = 0; k < WG_TILE_K / MMA_K; ++k)', 'for (uint k = 0; k < WG_TILE_K / MMA_K - uint(gl_SubgroupID == 7u && gl_WorkGroupID.x == 1u); ++k)')], 'one subgroup of the second channel tile skips its MMA'),
    'mma-twice': ('vAmd', 'glsl', [('  mma_step(step % 2u, sg);\n\n', '  mma_step(step % 2u, sg);\n  mma_step(step % 2u, sg);\n\n')], 'last K tile accumulated twice'),
    'acc-lost': ('vAmd', 'glsl', [('coopMatMulAdd(mat_a[i], mat_b, result[i][j])', 'coopMatMulAdd(mat_a[i], mat_b, coopmat<float, gl_ScopeSubgroup, MMA_M, MMA_N, gl_MatrixUseAccumulator>(0.0))')], 'accumulator overwritten'),
    'acc-undef': ('vAmd', 'glsl', [('          gl_MatrixUseAccumulator>(0.0);\n', '          gl_MatrixUseAccumulator>(1.0);\n')], 'accumulator starts at 1'),
    'split-lost': ('splitk', 'glsl', [('result[i][j] = result[i][j] + result2[i][j];', 'result[i][j] = result[i][j] + result[i][j];')], 'even K tiles added twice, odd ones lost'),
    'rev-skip': ('revk', 'glsl', [('step > 0; --step)', 'step > 1; --step)')], 'first K tile never multiplied'),
    'scalar-break': ('scalar', 'glsl', [('          continue;\n', '          break;\n')], 'row left at the first tap outside the input'),
    # --- padding and tail values
    'pad-value': ('vAmd', 'glsl', [('inside ? lanes * 0xFFFFu : uvec4(0u)', 'lanes * 0xFFFFu')], 'taps outside the input read texel (0,0) instead of 0'),
    'pad-replicate': ('vAmdU', 'glsl', [('const ivec2 q = inside ? pos : ivec2(0);', 'const ivec2 q = clamp(pos, ivec2(0), in_sizes.xy - 1);'), ('uvec4(inside ? 0xFFFFFFFFu : 0u)', 'uvec4(tu_live ? 0xFFFFFFFFu : 0u)')], 'replicate padding instead of zero padding'),
    'lane-mask': ('vAmd', 'glsl', [('uvec4 m = inside ? lanes * 0xFFFFu', 'uvec4 m = inside ? uvec4(0xFFFFu)')], 'channels past C_in of the last input texel not masked'),
    # --- out of bounds
    'past-weight': ('vAmd', 'glsl', [('min(n4, N4 - 1u)', 'n4')], 'weight row read past its end'),
    'past-input': ('vAmd', 'glsl', [('uvec3(TAPS, uvec2(in_sizes.xy))', 'uvec3(TAPS, uvec2(in_sizes.xy) + 1u)')], 'input read one past the edge'),
    'past-shared': ('vAmd', 'glsl', [('shared uvec4 sh[POOL_AB > POOL_C ? POOL_AB : POOL_C];', 'shared uvec4 sh[(POOL_AB > POOL_C ? POOL_AB : POOL_C) - 2u];')], 'shared array two elements short'),
    'past-bias': ('scalar', 'glsl', [('if (m >= M || n4 >= N4)', 'if (m >= M || n4 > N4)')], 'one channel texel too many'),
    # --- bias and epilogue
    'no-bias': ('vAmd', 'glsl', [('uintBitsToFloat(sh[h / ACC_PER_VEC4]) +\n          texelFetch(t_bias, ivec2(n4, 0), 0)', 'uintBitsToFloat(sh[h / ACC_PER_VEC4])')], 'bias missing'),
    'bias-lane': ('vAmd', 'glsl', [('texelFetch(t_bias, ivec2(n4, 0), 0)', 'texelFetch(t_bias, ivec2(n4, 0), 0).yxzw')], 'bias lanes 0 and 1 swapped'),
    'no-scale': ('vAmd', 'glsl', [('has_scale ? texelFetch(t_scale, ivec2(n4, 0), 0) : vec4(1)', 'vec4(1)')], 'residual scale ignored'),
    'no-epilogue': ('vXe2', 'glsl', [('vec4(apply_epilogue(v, pos, scale))', 'vec4(v)')], 'epilogue not applied'),
    # --- an index within the tile, or a condition, that only some epilogues or dispatches show
    'res-channel': ('vAmd', 'glsl', [('apply_epilogue(v, pos, scale)', 'apply_epilogue(v, ivec3(pos.xy, lc4), scale)')], 'residual read at the channel texel within the tile'),
    'res-channel-xe2': ('vXe2', 'glsl', [('apply_epilogue(v, pos, scale)', 'apply_epilogue(v, ivec3(pos.xy, lc4), scale)')], 'the same'),
    'res-channel-scalar': ('scalar', 'glsl', [('apply_epilogue(v, opos, scale)', 'apply_epilogue(v, ivec3(opos.xy, tid % 4u), scale)')], 'the same'),
    'res-pixel': ('vAmd', 'glsl', [('apply_epilogue(v, pos, scale)', 'apply_epilogue(v, ivec3(lr % W_out, lr / W_out, n4), scale)')], 'residual read at the pixel within the tile'),
    'res-pixel-row': ('vAmd', 'glsl', [('apply_epilogue(v, pos, scale)', 'apply_epilogue(v, ivec3(cr % W_out, cr / W_out, n4), scale)')], 'residual read at the row of the accumulator tile'),
    'scale-channel': ('vAmd', 'glsl', [('texelFetch(t_scale, ivec2(n4, 0), 0)', 'texelFetch(t_scale, ivec2(lc4, 0), 0)')], 'scale read at the channel texel within the tile'),
    'scale-channel-xe2': ('vXe2', 'glsl', [('texelFetch(t_scale, ivec2(n4, 0), 0)', 'texelFetch(t_scale, ivec2(lc4, 0), 0)')], 'the same'),
    'res-needs-act': ('vAmd', 'glsl', [('vec4(apply_epilogue(v, pos, scale))', 'vec4(has_activation ? apply_epilogue(v, pos, scale) : v)')], 'residual applied only with an activation'),
    'scale-lost-sub': ('vAmd', 'glsl', [('has_scale ? texelFetch', 'has_scale && residual_op != 1 ? texelFetch')], 'scale dropped for a subtracted residual'),
    'no-dilation-u': ('vAmdU', 'glsl', [('(tu_tap - tu_ty * kernel_w) * dilation_w', 'tu_tap - tu_ty * kernel_w')], 'horizontal dilation missing'),
    'c4-mask-u': ('vAmdU', 'glsl', [('tu_k4 - tu_tap * C4', 'tu_k4 & (C4 - 1u)')], 'channel texel of the K step masked as if their number were a power of two'),
    'c4-mask-xe2': ('vXe2', 'glsl', [('tu_k4 - tu_tap * C4', 'tu_k4 & (C4 - 1u)')], 'the same'),
    'group-flat': ('vAmd', 'glsl', [('gl_WorkGroupID.z * gl_NumWorkGroups.y;', 'gl_WorkGroupID.z * gl_NumWorkGroups.x * gl_NumWorkGroups.y;')], 'pixel tile numbered as if the channel tiles counted too'),
    # --- pack shader
    'pack-transposed': ('vAmd', 'pack', [('(n * C_IN + ci) * K_H * K_W + tap', '(ci * C_OUT + n) * K_H * K_W + tap')], 'weight read transposed'),
    'pack-tail': ('vAmd', 'pack', [('n >= C_OUT || ci >= C_IN || tap', 'n >= C_OUT || tap')], 'no zero for input channels past C_in'),
    'pack-left-out': ('vAmd', 'pack', [('n4 >= N4 || k4', 'n4 >= N4 - 1 || k4')], 'last output channel texel never packed'),
    'pack-overlap': ('vAmd', 'pack', [('t_weight_packed[(k4 * N4 + n4)', 't_weight_packed[(k4 * (N4 - 1) + n4)')], 'rows of the packed weight overlap'),
    'pack-dims': ('vAmd', 'pack', [('K_H * K_W + tap]', 'K_W * K_W + tap]')], 'K_h * K_w written as K_w * K_w'),
    # --- candidates for "equivalent"
    'eq-membar': ('vAmd', 'glsl', [('memoryBarrierShared();', '', 'all')], 'every memoryBarrierShared() dropped, barrier() kept'),
    'eq-word-pool': ('vAmd', 'glsl', word_pool(0, 0), 'shared pool as uint[] instead of uvec4[], same addresses'),
    'eq-early': ('vAmd', 'glsl', [('if (tile_m * WG_TILE_M >= M)', 'if (tile_m * WG_TILE_M > M)')], 'early return > instead of >='),
    'eq-mask-last': ('vAmdU', 'glsl', [('tu_live && all(', 'all(')], 'TAP_UNIFORM: taps past the kernel not masked'),
}


def sh(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)


def edit(s, edits, regex):
    for old, new, *occ in edits:
        occ = occ[0] if occ else None
        if regex:
            hits = list(re.finditer(old, s, re.M))
            h = hits[occ or 0]
            s = s[:h.start()] + h.expand(new) + s[h.end():]
        elif occ == 'all':
            assert old in s, old
            s = s.replace(old, new)
        elif occ is None:
            assert s.count(old) == 1, (s.count(old), old)
            s = s.replace(old, new)
        else:
            p = -1
            for _ in range(occ + 1):
                p = s.index(old, p + 1)
            s = s[:p] + new + s[p + len(old):]
    return s


def must(o, what):
    if o.returncode:
        raise RuntimeError(f'{what}: {o.stderr or o.stdout}')


def build(name, base, kind, edits):
    conv, pack, geo = BASES[base]
    src = pack if kind == 'pack' else conv
    out = f'{WORK}/{name}.spv'
    if kind == 'spv':
        d = sh(['spirv-dis', src + '.spv'])
        must(d, name)
        open(f'{WORK}/{name}.spvasm', 'w').write(edit(d.stdout, edits, True))
        must(sh(['spirv-as', '--preserve-numeric-ids', '--target-env', 'spv1.3', f'{WORK}/{name}.spvasm', '-o', out]), name)
    else:
        open(f'{WORK}/{name}.glsl', 'w').write(edit(open(src + '.glsl').read(), edits, False))
        must(sh(['glslc', '-fshader-stage=compute', '--target-env=vulkan1.1', '-Werror', '-I', f'{VAR}/include', '-O',
                 f'{WORK}/{name}.glsl', '-o', out]), name)
    c, p = (conv + '.spv', out) if kind == 'pack' else (out, pack + '.spv')
    open(f'{WORK}/{name}.kernel', 'w').write(f'{name} {c} {p} {geo}\n')
    return hashlib.sha256(open(out, 'rb').read()).hexdigest()


def one(name, base, kind, edits, what):
    sha = build(name, base, kind, edits)
    o = sh([BIN, 'spec', '--threads', '2', '--kernels', f'{WORK}/{name}.kernel', '--shapes', f'{VAR}/shapes.txt'])
    runs = re.findall(r'^' + re.escape(name) + r' (\S+) shape .*?: (ACCEPT|REJECT|UNKNOWN)[^\n]*\n((?:    .*\n)*)', o.stdout, re.M)
    if o.returncode not in (0, 1, 3) or not runs:
        raise SystemExit(f'{name}: tv spec failed: {o.stderr[:500]}')
    return dict(name=name, base=base, kind=kind, what=what, sha=sha, runs=runs)


def main():
    a = sys.argv[1:]
    j = 5
    if a[:1] == ['-j']:
        j, a = int(a[1]), a[2:]
    out = a[0] if a else None
    names = a[1:] or list(M)
    os.makedirs(WORK, exist_ok=True)
    jobs = [('base-' + b, b, 'glsl', [], 'unchanged base') for b in sorted({M[n][0] for n in names})]
    jobs += [('base-pack', 'vAmd', 'pack', [], 'unchanged pack shader'), ('base-spv', 'vXe2', 'spv', [], 'disassembled and assembled again')]
    jobs += [(n, *M[n]) for n in names]
    with ThreadPoolExecutor(j) as ex:
        rs = list(ex.map(lambda x: one(*x), jobs))
    text, table, count = '', [], {}
    for r in rs:
        v = [x[1] for x in r['runs']]
        rej = [x for x in r['runs'] if x[1] == 'REJECT']
        kinds = []
        for x in rej:
            kinds += [k for k in dict.fromkeys(re.findall(r'^    \[(\w+)\]', x[2], re.M)) if k not in kinds]
        word = 'REJECT' if rej else 'UNKNOWN' if 'UNKNOWN' in v else 'ACCEPT'
        first = rej[0] if rej else next((x for x in r['runs'] if x[1] == word), None)
        by = ' '.join(f'{k}:{sum(1 for x in rej if f"[{k}]" in x[2])}' for k in kinds)
        r['word'] = word
        group = 'base' if r['name'].startswith('base-') else 'mutant'
        count[(group, word)] = count.get((group, word), 0) + 1
        text += f"{r['name']}  {word}  ({r['base']}, {r['kind']}: {r['what']})\n  module sha256 {r['sha']}\n"
        text += f"  shapes: {len(v)} run, {v.count('REJECT')} REJECT, {v.count('ACCEPT')} ACCEPT, {v.count('UNKNOWN')} UNKNOWN; caught by {by or '-'}\n"
        if first and first[2]:
            text += f'  first, shape {first[0]}:\n' + ''.join(f'  {l}\n' for l in first[2].splitlines()[:2])
        table.append(f"{r['name']:<20} {word:<8} {v.count('REJECT'):>2}/{len(v):<2}  {by}")
    text += '\nsummary (name, verdict, shapes with REJECT / shapes run, part of the check: shapes it reported on)\n' + '\n'.join(table) + '\n'
    text += 'total: ' + ', '.join(f'{g} {w} {n}' for (g, w), n in sorted(count.items())) + '\n'
    print(text if not out else text[text.index('\nsummary'):])
    if out:
        open(out, 'w').write(text)


if __name__ == '__main__':
    main()
