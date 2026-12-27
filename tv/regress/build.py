#!/usr/bin/env python3
"""Wrong shaders that an earlier version of `tv spec` accepted (item 10):
uv run --no-project python tv/regress/build.py

Each is a small edit of a committed shader, listed here. The modules are written next to this file and
committed; `cases.txt` has the question and the expected answer of each, and tests/spec.rs runs them.
"""
import hashlib, os, re, subprocess
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
TV = os.path.dirname(HERE)
ROOT = os.path.dirname(TV)
REF = os.path.join(ROOT, 'ref/a6ac00794b/build')
AMD = f'{REF}/conv2d_wmma_t32x64k32g21s32f32a_half.glsl'
PACK = f'{REF}/pack_conv2d_wmma_weight_half.glsl'
SCALAR = f'{TV}/variants/scalar.glsl'
GLSLC = ['glslc', '-fshader-stage=compute', '-Werror', '-I', f'{TV}/variants/include']

SCALE = '      has_scale ? texelFetch(t_scale, ivec2(n4, 0), 0) : vec4(1);\n'
POOL = 'shared uvec4 sh[POOL_AB > POOL_C ? POOL_AB : POOL_C];\n'
A_STORE = '      sh[slice * ASH_SLICE + A_SH_IDX(map.a_m[p], map.a_col[p])] =\n          temp_a[p] & g_a_mask[p];\n'
B_STORE = '      sh[BSH_BASE + slice * BSH_SLICE + B_SH_IDX(map.b_k[p], map.b_col[p])] =\n          temp_b[p];\n'
A_LOAD = '          sh,\n          a_base + A_SH_IDX(row, k_start / FP16_PER_VEC4),\n          A_STRIDE_VEC4,\n          gl_CooperativeMatrixLayoutRowMajor);\n'
B_LOAD = '          sh,\n          b_base + B_SH_IDX(k_start, col),\n          B_STRIDE_VEC4,\n'
C_STORE = '          sh,\n          c_off / ACC_PER_VEC4,\n          C_ROW_VEC4,\n          gl_CooperativeMatrixLayoutRowMajor);\n'
SIZE = 'layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;'
DRAIN = 'uintBitsToFloat(sh[h / ACC_PER_VEC4])'
SG = 'uvec2(gl_SubgroupID % SG_GRID_X, gl_SubgroupID / SG_GRID_X)'
BIAS = '  vec4 acc = texelFetch(t_bias, ivec2(n4, 0), 0);\n'
C4_LOOP = '  for (uint c4 = 0; c4 < C4; ++c4) {\n'
STEPS = '  for (step = 0; step + 1u < num_k_steps; ++step) {\n'
MMA = '        result[i][j] = coopMatMulAdd(mat_a[i], mat_b, result[i][j]);\n'


def words(shift, pad):
    """The pool as uint[], everything `shift` words further, each A row `pad` words longer."""
    e = [(POOL, f'shared uint sw[4u * (POOL_AB > POOL_C ? POOL_AB : POOL_C) + {shift}u];\n'
                f'void put(const uint i, const uvec4 v) {{\n  sw[i + {shift}u] = v.x;\n  sw[i + {shift + 1}u] = v.y;\n  sw[i + {shift + 2}u] = v.z;\n  sw[i + {shift + 3}u] = v.w;\n}}\n'
                f'uvec4 get(const uint i) {{\n  return uvec4(sw[i + {shift}u], sw[i + {shift + 1}u], sw[i + {shift + 2}u], sw[i + {shift + 3}u]);\n}}\n'),
         (A_STORE, f'      put(4u * (slice * ASH_SLICE + A_SH_IDX(map.a_m[p], map.a_col[p])) + {pad}u * map.a_m[p], temp_a[p] & g_a_mask[p]);\n'),
         (B_STORE, '      put(4u * (BSH_BASE + slice * BSH_SLICE + B_SH_IDX(map.b_k[p], map.b_col[p])), temp_b[p]);\n'),
         (A_LOAD, f'          sw,\n          4u * (a_base + A_SH_IDX(row, k_start / FP16_PER_VEC4)) + {pad}u * row + {shift}u,\n          4u * A_STRIDE_VEC4 + {pad}u,\n          gl_CooperativeMatrixLayoutRowMajor);\n'),
         (B_LOAD, f'          sw,\n          4u * (b_base + B_SH_IDX(k_start, col)) + {shift}u,\n          4u * B_STRIDE_VEC4,\n'),
         (C_STORE, f'          sw,\n          c_off + {shift}u,\n          4u * C_ROW_VEC4,\n          gl_CooperativeMatrixLayoutRowMajor);\n'),
         (DRAIN, 'uintBitsToFloat(get(h))')]
    if pad:
        e.append(('const uint ASH_SLICE = WG_TILE_M * A_STRIDE_VEC4;', 'const uint ASH_SLICE = WG_TILE_M * A_STRIDE_VEC4 + 8u;'))
    return e


LAST = '  barrier();\n  mma_step(step % 2u, sg);\n'
ODD = '(gl_LocalInvocationID.x & 1u)'
ZZ = 'int zz = 0;\n'


def for_barrier(code, helper=''):
    # `code` in the place of the last barrier in the loop over K
    return AMD, [('void mma_step(', ZZ + helper + 'void mma_step('), (LAST, code + LAST.replace('  barrier();\n', ''))]


def for_mma(code):
    # `code` in the place of the multiply-add, which is MMA in it
    return AMD, [('void mma_step(', ZZ + 'void mma_step('), (MMA, code.replace('MMA', MMA.strip()))]


def for_mma_live(code):
    # with BRANCH in it, which -O does not remove: what it stores is used later (0 is added to the output)
    code = '        keep[gl_LocalInvocationIndex] = 0u;\n' + code.replace('BRANCH', 'if ((gl_SubgroupInvocationID & 1u) == 0u) { keep[gl_LocalInvocationIndex] = 1u; }')
    return AMD, [('void mma_step(', 'shared uint keep[64];\nvoid mma_step('), (MMA, code.replace('MMA', MMA.strip())),
                 (DRAIN, DRAIN + ' + float(keep[gl_LocalInvocationIndex] / 2u)')]


HELP_IF = f'void help() {{\n  if ({ODD} == 0u) return;\n  zz += 1;\n}}\n'
HELP_LOOP = f'void help() {{\n  for (uint r = 0u; r < 2u; ++r) {{\n    if (r == {ODD}) return;\n    zz += 1;\n  }}\n}}\n'
WAYS = {
    # Invocations that took different branches execute a barrier or matrix instruction before all of them
    # met at a merge block: in the next case of a switch, in the iteration after a `continue`, after a
    # return from inside a selection, in a selection that not all of the work group entered
    'fall-barrier': for_barrier(f'  switch ({ODD}) {{\n    case 0u: zz += 1;\n    case 1u: barrier();\n  }}\n'),
    'cont-barrier': for_barrier(f'  for (uint r = 0u; r < 2u; ++r) {{\n    if (r == 0u && {ODD} == 0u) continue;\n    zz += 1;\n    if (r == 1u) barrier();\n  }}\n'),
    'fall-mma': for_mma(f'        switch ({ODD}) {{\n          case 0u: zz += 1;\n          case 1u: MMA\n        }}\n'),
    'sub-mma': for_mma('        if (gl_SubgroupID == 0u) {\n          if ((gl_SubgroupInvocationID & 1u) == 0u) { zz += 1; }\n          MMA\n        } else {\n          MMA\n        }\n'),
    'ret-barrier': for_barrier('  help();\n  barrier();\n', HELP_IF),
    # the control: all of them leave the switch through its merge block
    'merge-barrier': for_barrier(f'  switch ({ODD}) {{\n    case 0u: zz += 1;\n    case 1u: zz += 2;\n  }}\n  barrier();\n'),
}
# The same optimized. Nothing uses `zz`, so of sub-mma and ret-barrier nothing divergent is left: controls.
WAYS |= {f'{n}-O': x for n, x in WAYS.items()}
WAYS |= {
    # sub-mma-O with an inner branch that stays; and its control, the multiply-add after the merge block of
    # the outer selection, which all of the work group entered
    'sub-live-O': for_mma_live('        if (gl_SubgroupID == 0u) {\n          BRANCH\n          MMA\n        } else {\n          MMA\n        }\n'),
    'sub-merge-O': for_mma_live('        if (gl_SubgroupID == 0u) {\n          BRANCH\n        }\n        MMA\n'),
    # a barrier in the continue construct, which half of the invocations reach by `continue`
    'cont-target': for_barrier(f'  for (uint r = 0u; r < 1u; barrier(), ++r) {{\n    if ({ODD} == 0u) continue;\n    zz += 1;\n  }}\n'),
    # `continue` out of a switch; the control: `break`, which leads to the merge block of the switch
    'switch-cont': for_barrier(f'  for (uint r = 0u; r < 2u; ++r) {{\n    switch ({ODD} + 2u * r) {{\n      case 0u: continue;\n      case 1u: zz += 1; break;\n    }}\n    if (r == 1u) barrier();\n  }}\n'),
    'switch-break': for_barrier(f'  for (uint r = 0u; r < 2u; ++r) {{\n    switch ({ODD} + 2u * r) {{\n      case 0u: zz += 2; break;\n      case 1u: zz += 1; break;\n    }}\n    if (r == 1u) barrier();\n  }}\n'),
    # nested loops, the barrier in the inner one after a `continue`; the control: in the outer one, after an
    # inner loop with `continue`, `break` and another number of iterations, which all leave at its merge block
    'loop-inner': for_barrier(f'  for (uint r = 0u; r < 2u; ++r) {{\n    for (uint q = 0u; q < 2u; ++q) {{\n      if (q == 0u && {ODD} == 0u) continue;\n      zz += 1;\n      if (q + r == 2u) barrier();\n    }}\n  }}\n'),
    'loop-merge': for_barrier(f'  for (uint r = 0u; r < 2u; ++r) {{\n    for (uint q = 0u; q < 2u + {ODD}; ++q) {{\n      if (q == {ODD}) continue;\n      if (q + r == 2u) break;\n      zz += 1;\n    }}\n    if (r == 1u) barrier();\n  }}\n'),
    # a loop that all leave by returning, half of them one iteration later; the control for returns: the
    # call is in a selection that all enter and leave
    'loop-ret': for_barrier('  help();\n  barrier();\n', HELP_LOOP),
    'ret-merge': for_barrier('  if (gl_WorkGroupID.x < 1000u) {\n    help();\n  }\n  barrier();\n', HELP_IF),
    # a matrix store after a fallthrough
    'fall-store': (AMD, [('void mma_step(', ZZ + 'void mma_step('),
                         ('      coopMatStore(\n', f'      switch ({ODD}) {{\n        case 0u: zz += 1;\n        case 1u:\n      coopMatStore(\n'), (C_STORE, C_STORE + '      }\n')]),
    # build() makes the invocations that skip `zz` branch straight to the continue target
    'cont-edge': for_barrier(f'  for (uint r = 0u; r < 2u; ++r) {{\n    if (r == 1u) barrier();\n    if ({ODD} == 0u) {{ zz += 1; }}\n  }}\n'),
}

BUMP = [('void main() {\n', 'int seen = 0;\nint bump(const int by) {\n  seen += by;\n  return seen;\n}\nvoid main() {\n'),
        (BIAS, BIAS + '  int a1 = bump(1);\n  int a2 = bump(1);\n  acc += float(a2 - a1 - 1);\n')]

# name: (base, edits)
GLSL = {
    # fp32 values staged for an fp16 matrix load
    'ash': (AMD, [(POOL, POOL + 'shared vec4 ash[2u * ASH_SLICE];\n'),
                  (A_STORE, '      ash[slice * ASH_SLICE + A_SH_IDX(map.a_m[p], map.a_col[p])] =\n          vec4(unpackHalf2x16((temp_a[p] & g_a_mask[p]).x).x, 0, 0, 0);\n'),
                  (A_LOAD, A_LOAD.replace(' sh,', ' ash,'))]),
    # an fp16 matrix stored to a vec4 array, its first word used as if it were channel 1
    'ash-store': (AMD, [(POOL, POOL + 'shared vec4 fsh[NUM_SUBGROUPS * MMA_M * 2u];\n'),
                        (A_LOAD, A_LOAD + '      if (k == 0u && i == 0u) {\n        coopMatStore(mat_a[i], fsh, gl_SubgroupID * MMA_M * 2u, 2u, gl_CooperativeMatrixLayoutRowMajor);\n      }\n'),
                        (DRAIN, DRAIN + ' + (fsh[0].x - texelFetch(t_in, ivec3(0), 0).y)')]),
    # a pack shader that packs nothing unless the subgroup size is 1
    'sg': (PACK, [('#extension GL_EXT_control_flow_attributes : require\n', '#extension GL_EXT_control_flow_attributes : require\n#extension GL_KHR_shader_subgroup_basic : require\n'),
                  ('void main() {\n', 'void main() {\n  if (gl_SubgroupSize > 1u) return;\n')]),
    # pack shaders that are right only for the work-group size the tool happened to use
    'local-size': (PACK, [('void main() {\n', 'void main() {\n  if (gl_WorkGroupSize.x != 8u) return;\n')]),
    'local-id': (PACK, [('void main() {\n', 'void main() {\n  if (gl_LocalInvocationID.x >= 8u) return;\n')]),
    # twice the sum: x * 2^1100 * 2^-1100 is x
    'tiny': (SCALAR, [(SCALE, SCALE + '  precise vec4 delta = acc;\n  for (uint i = 0; i < 11; ++i) delta *= 1.2676506e30;\n  for (uint i = 0; i < 11; ++i) delta *= 7.88860905e-31;\n  acc += delta;\n')]),
    'fclamp': (SCALAR, [(SCALE, SCALE + '  acc += vec4(clamp(float(tid),1.0,0.0));\n')]),
    # an index of 90000, to which build() adds RelaxedPrecision (16 bits; glslc drops `mediump`)
    'relaxed': (SCALAR, [(SCALE, SCALE + '  int far = (opos.x + 300) * (opos.y + 300);\n  acc += float(far / (opos.x + 300) - (opos.y + 300));\n')]),
    'coop-pointer': (AMD, words(1, 0)),
    'coop-stride': (AMD, words(0, 1)),
    'word-pool': (AMD, words(0, 0)),
    # the last row of each accumulator read from a store with stride 0
    'coop-overlap': (AMD, [(POOL, 'shared uvec4 sh[(POOL_AB > POOL_C ? POOL_AB : POOL_C) + 32u];\n'),
                           (C_STORE, C_STORE + '      coopMatStore(\n          result[g][j],\n          sh,\n          POOL_C + (g * SG_GRID_Y + sg.y) * C_ROW_VEC4 + MMA_N * (MMAS_PER_SG_N * sg.x + j) / ACC_PER_VEC4,\n          0u,\n          gl_CooperativeMatrixLayoutRowMajor);\n'),
                           (DRAIN, 'uintBitsToFloat(sh[cr % MMA_M == MMA_M - 1u ? POOL_C + cr / MMA_M * C_ROW_VEC4 + lc4 : h / ACC_PER_VEC4])')]),
    # not optimized, so matrices are copied through variables: the control, and a divergent copy
    'plain': (AMD, []),
    'copy': (AMD, [(MMA, MMA + '        coopmat<float, gl_ScopeSubgroup, MMA_M, MMA_N, gl_MatrixUseAccumulator> t;\n        if (gl_LocalInvocationID.x == 0u) {\n          t = result[i][j];\n        } else {\n          t = result[i][j];\n        }\n        result[i][j] = t;\n')]),
    # an operand of the epilogue that the question does not have, read outside the tensor bound instead
    'residual': (SCALAR, [(SCALE, SCALE + '  precise vec4 t = texelFetch(t_residual, opos, 0);\n  acc += t - t;\n')]),
    'scale': (SCALAR, [(SCALE, SCALE + '  precise vec4 t = texelFetch(t_scale, ivec2(n4, 0), 0);\n  acc += t - t;\n')]),
    # a pack shader that is right only for some work-group sizes: the size in a variable's initializer
    # (build() edits the disassembly), fixed by the module, seen through the invocations past the grid
    'private-size': (PACK, [('void main() {\n', 'int size = 0;\nvoid main() {\n  if (size != 8) return;\n')]),
    'fixed-size': (PACK, [(SIZE, 'layout(local_size_x = 16, local_size_y = 16, local_size_z = 1) in;')]),
    'pack-tail': (PACK, [('n4 >= N4 || k4 >= PACKED_K4', 'n4 >= N4')]),
    'beyond': (PACK, [('  if (n4 >= N4 || k4 >= PACKED_K4) {\n', '  if (n4 == N4 + 1 && k4 == 0) {\n    t_weight_packed[0] = VEC4_T(load_weight(0, 0, 0), 0, 0, 0);\n    for (int i = 1; i < 4; i++) t_weight_packed[i] = VEC4_T(0);\n    return;\n  }\n  if (n4 >= N4 || k4 >= PACKED_K4 || (n4 == 0 && k4 == 0)) {\n')]),
    'barrier': (PACK, [('  const int tap = k4 / C4;\n', '  barrier();\n  const int tap = k4 / C4;\n')]),
    # every element written twice, through two variables that may alias
    'alias': (PACK, [('layout(push_constant)', 'layout(set = 0, binding = 0) buffer PRECISION restrict writeonly AliasBuffer {\n    f16vec4 t_alias[];\n};\n\nlayout(push_constant)'),
                     ('    const int ci = c4 * 4 + dk;\n', '    const int ci = c4 * 4 + dk;\n    t_alias[(k4 * N4 + n4) * 4 + dk] = VEC4_T(0);\n')]),
    # integer arithmetic that Vulkan or SPIR-V leaves open for negative operands or 0
    'smod': (SCALAR, [(SCALE, SCALE + '  if ((opos.x - 1) % 2 != 1) return;\n')]),
    'srem': (SCALAR, [(SCALE, SCALE + '  if ((opos.x - 1) % 2 != -1) return;\n')]),
    'sdiv': (SCALAR, [(SCALE, SCALE + '  if ((opos.x - 1) / 2 != 0) return;\n')]),
    'div-zero': (SCALAR, [(SCALE, SCALE + '  int z = 1 / opos.x;\n  acc += float(opos.y == 0 ? 0 : z);\n')]),
    # an access chain out of bounds, without a load (build() removes the load)
    'chain': (SCALAR, [('void main() {\n', 'int tab[4];\nvoid main() {\n  tab[0] = 0;\n'), (SCALE, SCALE + '  acc += float(tab[opos.x]);\n')]),
    # constants that are rounded in their type and then compared
    'round-int': (SCALAR, [(SCALE, SCALE + '  if (uint(float(16777217u + m)) != 16777217u + m) return;\n')]),
    'round-half': (SCALAR, [(SCALE, SCALE + '  if (int(float16_t(2049 + opos.x)) != 2049 + opos.x) return;\n')]),
    # float operations on constants whose result Vulkan leaves open: a quotient (2.5 ULP; the output row,
    # and in fp16), sums in another order (OpDot, Fma, OpFAdd), denormals, the sign of a zero
    'fdiv-row': (SCALAR, [('ivec3(m % W_out, m / W_out, n4)', 'ivec3(m % W_out, uint(float(m) / float(W_out)), n4)')]),
    'fdiv-half': (SCALAR, [(SCALE, SCALE + '  if (uint(float16_t(opos.x + 6) / float16_t(3.0)) != uint(opos.x + 6) / 3u) return;\n')]),
    'dot': (SCALAR, [(SCALE, SCALE + '  if (dot(vec3(16777216.0 + float(opos.x), 1.0, -16777216.0), vec3(1.0 + float(opos.y))) != 1.0) return;\n')]),
    'dot-int': (SCALAR, [(SCALE, SCALE + '  if (dot(vec3(float(16777216 + opos.x), 1.0, -16777216.0), vec3(float(1 + opos.y))) != 1.0) return;\n')]),
    'fma': (SCALAR, [(SCALE, SCALE + '  if (fma(4097.0 + float(opos.x), 4097.0, -16785408.0) != 1.0) return;\n')]),
    'fma-int': (SCALAR, [(SCALE, SCALE + '  if (fma(float(4097 + opos.x), 4097.0, -16785408.0) != 1.0) return;\n')]),
    'reorder': (SCALAR, [(SCALE, SCALE + '  if (float(opos.x - 16777216) + float(opos.y + 16777216) + float(opos.x + 1) != 1.0) return;\n')]),
    'denorm-cmp2': (SCALAR, [(SCALE, SCALE + '  acc += (1e-40 > float(opos.x) * float(opos.x)) ? vec4(0) : vec4(1);\n')]),
    'denorm-half': (SCALAR, [(SCALE, SCALE + '  if (unpackHalf2x16(uint(opos.x + 1)).x == 0.0) return;\n')]),
    'zero-sign2': (SCALAR, [(SCALE, SCALE + '  if (floatBitsToUint(max(-float(opos.x), float(opos.x))) != 0u) return;\n')]),
    'zero-neg': (SCALAR, [(SCALE, SCALE + '  if (floatBitsToUint(-float(opos.x)) != 0x80000000u) return;\n')]),
    # RelaxedPrecision (from build()) on shared words that hold f16 bits, on the result of a call, and on a
    # float beyond 2^14
    'relaxed-a': (AMD, [(POOL, 'shared uvec4 ash[2u * ASH_SLICE];\n' + POOL), (A_STORE, A_STORE.replace(' sh[', ' ash[')), (A_LOAD, A_LOAD.replace(' sh,', ' ash,'))]),
    'relaxed-call': (SCALAR, [('void main() {\n', 'int far(const int x) {\n  return (x + 300) * (x + 300);\n}\nvoid main() {\n'),
                              (SCALE, SCALE + '  acc += float(far(opos.x) - (opos.x + 300) * (opos.x + 300));\n')]),
    'relaxed-range': (SCALAR, [(SCALE, SCALE + '  if (float(opos.x + 20000) != 20000.0) return;\n')]),
    # the subgroup number computed from the invocation index: right if the numbers are linear, and right
    # if they are linear or interleaved
    'sg-from-lid': (AMD, [(SG, SG.replace('gl_SubgroupID', '(gl_LocalInvocationIndex / 32u)'))]),
    'sg-two': (AMD, [(SG, SG.replace('gl_SubgroupID', '(gl_SubgroupInvocationID == gl_LocalInvocationIndex / 2u ? gl_LocalInvocationIndex % 2u : gl_LocalInvocationIndex / 32u)'))]),
    # an expression too deep for the stack of the tool
    'deep': (SCALAR, [(SCALE, SCALE + '  for (uint i = 0; i < 400000u; ++i) acc = min(acc, acc + float(i + 1u));\n')]),
    # promises about a loop that do not hold, and the hint `unroll` as the control
    'unroll': (SCALAR, [(C4_LOOP, '  [[unroll]]\n' + C4_LOOP)]),
    'amd-dep': (AMD, [(STEPS, '  [[dependency_infinite]]\n' + STEPS)]),
    'amd-max': (AMD, [(STEPS, '  [[max_iterations(1)]]\n' + STEPS)]),
    'dep-inf': (SCALAR, [(C4_LOOP, '  [[dependency_infinite]]\n' + C4_LOOP)]),
    'dep-len': (SCALAR, [(C4_LOOP, '  [[dependency_length(4)]]\n' + C4_LOOP)]),
    'max-it': (SCALAR, [(C4_LOOP, '  [[max_iterations(1)]]\n' + C4_LOOP)]),
    'min-it': (SCALAR, [(C4_LOOP, '  [[min_iterations(100)]]\n' + C4_LOOP)]),
    'mult-it': (SCALAR, [(C4_LOOP, '  [[iteration_multiple(7)]]\n' + C4_LOOP)]),
    # a function that changes a counter: the control; build() declares it Const and Pure, and also `main`
    'bump': (SCALAR, BUMP),
    'bump-const': (SCALAR, BUMP),
    'bump-pure': (SCALAR, BUMP),
    'fn-const': (SCALAR, []),
    'fn-pure': (SCALAR, []),
    # build() adds the memory operand Aligned, which the address does not have
    'aligned-load': (SCALAR, []),
    'aligned-store': (AMD, []),
    'coop-aligned': (AMD, []),
    # RelaxedPrecision (from build()) on unsigned integers of more than 16 bits, on the shift by 20, and on
    # the operand of a specialization constant
    'uint-ext': (SCALAR, [(BIAS, BIAS + '  uint q = (n4 - gl_WorkGroupID.x * 4u - tid % 4u) - 1u;\n  if (q != 0xFFFFFFFFu) acc += 1.0;\n')]),
    'umod': (SCALAR, [(BIAS, BIAS + '  uint q = (n4 + 0xFFFFFFFFu - gl_WorkGroupID.x * 4u - tid % 4u) % 7u;\n  if (q != 3u) acc += 1.0;\n')]),
    'shift': (SCALAR, [(BIAS, BIAS + '  uint q = (tid + 5u) >> 20u;\n  if (q != 0u) acc += 1.0;\n')]),
    'relaxed-spec': (SCALAR, [(BIAS, BIAS + '  const uint far = (in_channels | 0x100000u) % 7u;\n  if (far != (gl_WorkGroupID.y * 7u + (in_channels | 0x100000u)) % 7u) acc += 1.0;\n')]),
    # build() makes the length of an array of one element the constant kernel_h, whose default is 1
    'arr-spec': (SCALAR, [(BIAS, '  int tab[1] = int[1](int(gl_LocalInvocationID.x));\n' + BIAS + '  acc += float(tab[0] - int(gl_LocalInvocationID.x));\n')]),
    # an array whose length is 1 with the default constants and 0 with those of the question
    'arr-zero': (SCALAR, [(BIAS, '  int tab[kernel_h % 3u];\n' + BIAS + '  if (gl_WorkGroupID.x > 1000u) acc += float(tab[0]);\n')]),
    # a push constant block that is larger than the range the host passes; the member is never read
    'push-conv': (SCALAR, [('  float residual_alpha;\n', '  float residual_alpha;\n  int more;\n')]),
    'push-pack': (PACK, [('  ivec4 dims1; // (packed K rows, _unused, _unused, _unused)\n', '  ivec4 dims1;\n  ivec4 dims2;\n')]),
    # cooperative matrices in a work group of 8 x 8: x has to be a multiple of the subgroup size
    'wg-8x8': (AMD, [(SIZE, 'layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;\n#define gl_LocalInvocationID uvec3(gl_LocalInvocationIndex, 0, 0)')]),
    # pointer parameters that alias (build() edits the call): one variable twice, and a global
    'alias-param': (SCALAR, [('void main() {\n', 'int two(inout int x, inout int y) {\n  x = 1;\n  y = 2;\n  return x;\n}\nvoid main() {\n'),
                             (BIAS, BIAS + '  int px = 0, py = 0;\n  acc += float(two(px, py) - 2);\n')]),
    'alias-global': (SCALAR, [('void main() {\n', 'int seen = 0;\nint two(inout int x) {\n  x = 1;\n  seen = 2;\n  return x;\n}\nvoid main() {\n'),
                              (BIAS, BIAS + '  int px = 0;\n  acc += float(two(px) - 2);\n')]),
    # build() makes the matrices empty
    'coop-empty': (AMD, []),
    # build() adds the decoration that the module contradicts
    'non-writable': (PACK, []),
    'non-readable': (SCALAR, []),
}
GLSL |= WAYS
# item 14: the exam's cases et-sum-fp16 and et-rounding, and the sum with RelaxedPrecision
ACC = 'acc += x[dk] * vec4(t_weight_packed[(k4 * N4 + n4) * 4u + dk]);'
GLSL |= {
    'half-acc': (SCALAR, [(BIAS, '  f16vec4 acc = f16vec4(texelFetch(t_bias, ivec2(n4, 0), 0));\n'),
                          (ACC, 'acc += float16_t(x[dk]) * t_weight_packed[(k4 * N4 + n4) * 4u + dk];'),
                          ('VEC4_T(round_to_f16(acc))', 'VEC4_T(round_to_f16(vec4(acc)))')]),
    'relaxed-acc': (SCALAR, [(BIAS, BIAS.replace('vec4 acc', 'mediump vec4 acc'))]),
    'direct-round': (AMD, [('const VEC4_T v = VEC4_T(round_to_f16(\n', 'const VEC4_T v = VEC4_T((\n')]),
}
PLAIN = {n for n in WAYS if not n.endswith('-O')} | {'relaxed-call', 'plain', 'copy', 'private-size', 'chain', 'residual', 'scale', 'bump', 'bump-const', 'bump-pure', 'arr-spec', 'arr-zero', 'alias-param', 'alias-global'}
V12 = {'amd-max', 'max-it', 'min-it', 'mult-it'}  # attributes that need SPIR-V 1.4

# Edits of the disassembly: the first coopMatStore of the accumulators, `store` = (pointer, matrix, rest).
BRANCH = ''' %loc2 = OpLoad %v3uint %gl_LocalInvocationID
 %lid2 = OpCompositeExtract %uint %loc2 0
 %odd2 = OpIEqual %bool %lid2 %uint_0
 OpSelectionMerge %merge2 None
 OpBranchConditional %odd2 %left2 %right2
 %left2 = OpLabel
 OpBranch %merge2
 %right2 = OpLabel
{right} OpBranch %merge2
 %merge2 = OpLabel
'''
ASM = {
    'phi': lambda p, x, rest, t: BRANCH.format(right='') + f' %sel2 = OpPhi {t} {x} %left2 {x} %right2\n OpCooperativeMatrixStoreKHR {p} %sel2{rest}\n',
    'arith': lambda p, x, rest, t: BRANCH.format(right=f' %sum2 = OpFAdd {t} {x} {x}\n') + f' OpCooperativeMatrixStoreKHR {p} {x}{rest}\n',
    'construct': lambda p, x, rest, t: BRANCH.format(right=f' %new2 = OpCompositeConstruct {t} %float_1\n') + f' OpCooperativeMatrixStoreKHR {p} {x}{rest}\n',
    'select': lambda p, x, rest, t: ' %loc2 = OpLoad %v3uint %gl_LocalInvocationID\n %lid2 = OpCompositeExtract %uint %loc2 0\n %odd2 = OpIEqual %bool %lid2 %uint_0\n'
                                    f' %in2 = OpCompositeConstruct %arr2 {x}\n %sel2 = OpSelect %arr2 %odd2 %in2 %in2\n %out2 = OpCompositeExtract {t} %sel2 0\n'
                                    f' OpCooperativeMatrixStoreKHR {p} %out2{rest}\n',
}


def run(cmd, **kw):
    o = subprocess.run(cmd, capture_output=True, text=True, **kw)
    if o.returncode:
        raise SystemExit(f'{" ".join(cmd)}: {o.stderr}')
    return o.stdout


def glsl(name, env, opt):
    base, edits = GLSL[name]
    s = open(base).read()
    for old, new in edits:
        assert s.count(old) == 1, (name, s.count(old), old)
        s = s.replace(old, new)
    run(GLSLC + [f'--target-env={env}', *opt, '-', '-o', f'{HERE}/{name}.spv'], input=s)


with ThreadPoolExecutor(8) as pool:
    list(pool.map(lambda n: glsl(n, 'vulkan1.2' if n in V12 else 'vulkan1.1', [] if n in PLAIN else ['-O']), GLSL))
for n, f in ASM.items():
    # OpSelect of an array (here of one matrix) needs SPIR-V 1.4; spirv-val refuses the matrix itself
    env, v = ('vulkan1.2', 'spv1.5') if n == 'select' else ('vulkan1.1', 'spv1.3')
    base = f'{HERE}/{n}.spv'
    run(GLSLC + [f'--target-env={env}', '-O', AMD, '-o', base])
    d = run(['spirv-dis', base])
    m = re.search(r'^ *OpCooperativeMatrixStoreKHR (%\w+) (%\w+)( .*)\n', d, re.M)
    t = re.search(r'^ *' + m[2] + r' = Op\w+ (%\w+)', d, re.M)[1]
    new, rest = f(m[1], m[2], m[3], t), d[m.end():]
    if '%merge2' in new:  # the rest of the block now comes from %merge2
        block = re.findall(r'^ *(%\w+) = OpLabel', d[:m.start()], re.M)[-1]
        rest = re.sub(r'^.* = OpPhi .*$', lambda x: re.sub(re.escape(block) + r'\b', '%merge2', x[0]), rest, flags=re.M)
    d = d[:m.start()] + new + rest
    if n == 'select':
        at = re.search(r'^.* = OpFunction ', d, re.M).start()
        d = d[:at] + f' %arr2 = OpTypeArray {t} %uint_1\n' + d[at:]
    run(['spirv-as', '--preserve-numeric-ids', '--target-env', v, '-', '-o', base], input=d)


def asm(name, f):
    old = run(['spirv-dis', f'{HERE}/{name}.spv'])
    new = f(old)
    assert new != old, name
    run(['spirv-as', '--preserve-numeric-ids', '--target-env', 'spv1.3', '-', '-o', f'{HERE}/{name}.spv'], input=new)


def initializer(d):
    # %size gets the first constant of the work-group size as its initializer, its store goes
    size = re.search(r'^ *(%\w+) = OpSpecConstant %uint .*\n', d, re.M)
    var = re.search(r'^ *%size = OpVariable .*\n', d, re.M)
    d = d.replace(var[0], '')
    d = re.sub(r'^ *OpStore %size .*\n', '', d, flags=re.M)
    d = re.sub(r'(%\w+) = OpLoad %int %size\n', r'%size_u = OpLoad %uint %size\n \1 = OpBitcast %int %size_u\n', d)
    return d.replace(size[0], size[0] + f'%ptr_size = OpTypePointer Private %uint\n%size = OpVariable %ptr_size Private {size[1]}\n')


def chain(d):
    m = list(re.finditer(r'^( *(%\w+) = OpAccessChain %_ptr_Private_int %tab )%\w+\n *(%\w+) = OpLoad %int \2\n', d, re.M))[-1]
    d = re.sub(re.escape(m[3]) + r'\b', '%int_0', d.replace(m[0], m[1] + '%int_100\n'))
    return re.sub(r'^( *%int_0 = OpConstant %int 0\n)', r'\1%int_100 = OpConstant %int 100\n', d, count=1, flags=re.M)


def member(at, new):
    # the block of binding `at`
    def f(d):
        var = re.search(rf'^ *OpDecorate (%\w+) Binding {at}\n', d, re.M)[1]
        ptr = re.search(rf'^ *{re.escape(var)} = OpVariable (%\w+) ', d, re.M)[1]
        block = re.search(rf'^ *{re.escape(ptr)} = OpTypePointer \w+ (%\w+)', d, re.M)[1]
        return re.sub(rf'^ *OpDecorate {re.escape(block)} Block\n', rf'\g<0>OpMemberDecorate {block} 0 {new}\n', d, count=1, flags=re.M)
    return f


def relax(pattern):
    # the id that `pattern` finds
    def f(d):
        i, at = re.search(pattern, d, re.M)[1], re.search(r'^ *OpDecorate ', d, re.M).start()
        return d[:at] + f'OpDecorate {i} RelaxedPrecision\n' + d[at:]
    return f


def empty(d):
    # the constant that is the number of columns of the first matrix type
    n = re.search(r'OpTypeCooperativeMatrixKHR %\w+ %\w+ %\w+ (%\w+)', d)[1]
    return re.sub(rf'^( *{re.escape(n)} = OpConstant %uint) \d+$', r'\1 0', d, flags=re.M)


def control(name, new):
    # the control of the function `name` (without a name: the only function)
    return lambda d: re.sub(rf'^( *%{name}\w* = OpFunction %\w+) None', rf'\1 {new}', d, flags=re.M)


def aligned(op, new=r'\g<0> Aligned 4096'):
    return lambda d: re.sub(op, new, d, count=1, flags=re.M)


def spec_length(d):
    kernel_h = re.search(r'^ *OpDecorate (%\w+) SpecId 9\n', d, re.M)[1]
    arr = re.search(r'^( *(%\w+) = OpTypeArray %int) %\w+\n', d, re.M)
    ptr = re.search(rf'^.* = OpTypePointer Function {re.escape(arr[2])}\n', d, re.M)[0]
    d = d.replace(arr[0], '').replace(ptr, '')
    return re.sub(rf'^ *{re.escape(kernel_h)} = OpSpecConstant .*\n', lambda m: f'{m[0]}{arr[1]} {kernel_h}\n{ptr}', d, flags=re.M)


def alias_param(d):
    return re.sub(r'(OpFunctionCall %int %two\w* (%\w+)) %\w+', r'\1 \2', d)


def alias_global(d):
    f = re.search(r'^ *(%two\w*) = OpFunction %int None (%\w+)\n *%x = OpFunctionParameter %_ptr_Function_int\n', d, re.M)
    d = d.replace(f[0], f[0].replace('%_ptr_Function_int', '%_ptr_Private_int'))
    d = re.sub(rf'^ *{re.escape(f[2])} = OpTypeFunction .*\n', '', d, flags=re.M)
    d = re.sub(r'^.*%_ptr_Private_int = OpTypePointer .*\n', rf'\g<0>{f[2]} = OpTypeFunction %int %_ptr_Private_int\n', d, flags=re.M)
    return re.sub(rf'(OpFunctionCall %int {f[1]}) %\w+', r'\1 %seen', d)


def cont_edge(d):
    # `if` in a loop, whose merge block only branches to the continue target
    conts = set(re.findall(r'OpLoopMerge %\w+ (%\w+) ', d))
    for m in re.finditer(r'(OpSelectionMerge (%\w+) None\n *OpBranchConditional %\w+ %\w+ )\2\n', d):
        to = re.search(rf'^ *{re.escape(m[2])} = OpLabel\n *OpBranch (%\w+)\n', d, re.M)
        if to and to[1] in conts and 'zz' in d[m.end():m.end() + 200]:
            return d[:m.start()] + f'{m[1]}{to[1]}\n' + d[m.end():]
    raise SystemExit('cont-edge')


asm('cont-edge', cont_edge)
asm('bump-const', control('bump', 'Const'))
asm('bump-pure', control('bump', 'Pure'))
asm('fn-const', control('', 'Const'))
asm('fn-pure', control('', 'Pure'))
asm('aligned-load', aligned(r'^.* = OpLoad %v4half .*$'))
asm('aligned-store', aligned(r'(^ *OpStore .*) MakePointerAvailable\|NonPrivatePointer ', r'\1 Aligned|MakePointerAvailable|NonPrivatePointer 4096 '))
asm('coop-aligned', aligned(r'(= OpCooperativeMatrixLoadKHR .*) MakePointerVisible\|NonPrivatePointer ', r'\1 Aligned|MakePointerVisible|NonPrivatePointer 65536 '))
asm('uint-ext', relax(r'^ *(%\w+) = OpISub %uint %\w+ %uint_1$'))
asm('umod', relax(r'^ *(%\w+) = OpUMod %uint %\w+ %uint_7$'))
asm('shift', relax(r'^ *(%\w+) = OpShiftRightLogical %uint %\w+ %(?:u?int)_20$'))
asm('relaxed-spec', relax(r'^ *(%\w+) = OpSpecConstantOp %uint UMod %\w+ %uint_7$'))
asm('arr-spec', spec_length)
asm('alias-param', alias_param)
asm('alias-global', alias_global)
asm('relaxed-a', relax(r'^ *(%\w+) = OpVariable %_ptr_Workgroup__arr_v4uint_uint_320 Workgroup'))
asm('relaxed-call', relax(r'^ *(%\w+) = OpFunctionCall %int '))
asm('relaxed-range', relax(r'^ *(%\w+) = OpConvertSToF %float '))
asm('coop-empty', empty)
asm('private-size', initializer)
asm('chain', chain)
asm('srem', lambda d: d.replace('OpSMod', 'OpSRem'))
asm('non-writable', member(0, 'NonWritable'))
asm('non-readable', member(2, 'NonReadable'))
d = run(['spirv-dis', f'{HERE}/relaxed.spv'])
m = re.search(r'^ *(%\w+) = OpIMul %int (%\w+) (%\w+)\n(?=.*OpSDiv)', d, re.M)
at = re.search(r'^ *OpDecorate ', d, re.M).start()
run(['spirv-as', '--preserve-numeric-ids', '--target-env', 'spv1.3', '-', '-o', f'{HERE}/relaxed.spv'], input=d[:at] + f'OpDecorate {m[1]} RelaxedPrecision\n' + d[at:])
out = run(['glslc', '--version']).splitlines()[0] + '\n'
for n in sorted([*GLSL, *ASM]):
    run(['spirv-val', '--target-env', 'vulkan1.3', f'{HERE}/{n}.spv'])
    out += f'{hashlib.sha256(open(f"{HERE}/{n}.spv", "rb").read()).hexdigest()}  {n}.spv\n'
open(f'{HERE}/BUILD.txt', 'w').write(out)
