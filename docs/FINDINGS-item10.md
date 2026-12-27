# Item 10 findings: a shader checked against the definition of conv2d

Written 2026-12-26 on branch `topic/item10`. No GPU, no Lean process inside the check. Saved
outputs are in `tv/results/2026-12-26/`; every number below comes from one of them, named in the
section.

## Summary

- `tv spec` takes a conv module, its pack module, the specialization constants, the dispatch size
  and a shape. It executes every work group of both shaders symbolically and answers ACCEPT, REJECT
  with a counterexample, or UNKNOWN with the reason. It compares the output image with the
  definition of conv2d (`tv/src/conv2d.rs`), not the inside of the shader with a model of it.
- The three shipped variants get ACCEPT on every shape of the set that the host admits: 171 of 171
  runs, every work group executed. Seven shaders with a changed structure: 504 of 504 runs ACCEPT.
- Item 7's event comparison matches the shipped variants and fails, or cannot run, on all seven
  changed shaders.
- 72 wrong shaders: 72 REJECT. 5 further changes get ACCEPT and are equivalent (reasons below).
- Earlier versions of the tool accepted wrong shaders. Three such faults were found before the review,
  five in the first review, three kinds in the second, three in the third, five in the fourth, two in
  the fifth, and more of the same kinds while fixing those ("Corrections" below). `tv/regress/` keeps 94
  questions that show them: none gets ACCEPT any more, and `cargo test` checks it.
- The sixth review found a gap in the shape set, not in the tool: epilogues ran in one work group only, so simple
  index mistakes there got ACCEPT. The set went from 41 to 76 shapes and now shows them.
- One epilogue of the definition is not covered, because the tool answers UNKNOWN: leaky ReLU with a multiplied and
  scaled residual.
- An ACCEPT covers three ways to number the invocations of the subgroups: linear, interleaved, and one
  fixed permutation. Other numberings are not shown.
- 700 random edits of SPIR-V modules: 37 ACCEPT, each looked at, all equivalent.
- A 28x28 layer with 256 input and output channels and a 3x3 kernel takes 14.8 to 18.5 s with 8 threads
  and at most 386 MiB, three subgroup numberings included, on a loaded machine.

**An answer holds for one shape.** A wrong shader gets ACCEPT on a shape that does not reach its
fault. Ten of the wrong shaders below are caught by only 1 to 7 of the shapes they ran on. "What ACCEPT does not
cover" lists the other known ways.

## The command

    tv spec --conv F.spv --pack F.spv --shape <14 fields> --groups X,Y,Z --subgroup N
            --packed-k4 P (--spec ID=V,.. | --wg N) [--epi act,op,res,scale,resop]
    tv spec --kernels tv/variants/kernels.txt --shapes tv/variants/shapes.txt [--kernel ..] [--only ..]

Both forms take `--pack-local X,Y`, `--threads N` and `--sgmap linear|interleaved|shuffled`, which asks
about one subgroup numbering instead of all three. An option that the form
does not know, or that is given twice, is a usage error.

The second form derives the constants, the dispatch size and `packed_k4` from the kernel's tile
sizes as the host code does; `host_plan_matches_lean` compares that with `Host.lean` for the shipped
variants. Exit code 0: all ACCEPT, 1: a REJECT, 3: an UNKNOWN and no REJECT, 2: usage error.

## What ACCEPT means

For the given modules, constants, dispatch and shape:

- **Every operand is accounted for.** The comment at the top of `tv/src/spec/operands.rs` lists every opcode
  the tool knows with all its operands: each is used, compared with a list of allowed values, a mere hint, or
  only a matter of form that `spirv-val` checks. An opcode or operand without an entry is UNKNOWN, also in
  code that is never executed. So a promise to the compiler that the interpreter does not check cannot pass
  unnoticed.
- **Loop, function and selection control.** Loops: None, Unroll and DontUnroll; functions: None, Inline and
  DontInline; selections: None, Flatten and DontFlatten. SPIR-V calls these performance hints. All others are
  UNKNOWN: DependencyInfinite and DependencyLength guarantee independent iterations, MinIterations,
  MaxIterations and IterationMultiple are assertions that nobody checks, and Pure and Const let the compiler
  merge or drop calls. (PeelCount and PartialCount are hints too, but UNKNOWN: no shader here has them.)
- **Memory operands.** The same list for every load and store, scalar or matrix, in every storage class:
  Volatile, Nontemporal, MakePointerAvailable, MakePointerVisible and NonPrivatePointer. None of them changes
  a value; the last three are read for shared memory ("Races"). Aligned is UNKNOWN, because the address
  includes the place where the host or the driver puts the memory.
- **Specialization.** Both modules are validated twice by `spirv-val`: as they are, and with the constants of
  the question written into them, because `spirv-val` looks only at the defaults. An array of length 0, and a
  composite whose number of constituents is not that of its type, are UNKNOWN.
- **Aliasing.** The memory models let the compiler assume that two variables or pointer parameters are
  different memory. A call that passes one variable through two pointers, or a pointer to a global variable,
  is UNKNOWN.
- **Pipeline.** A binding that the host does not have, a push constant block with a member past the range that
  the host passes, and subgroups in a work group whose size in x is not a multiple of the subgroup size are
  UNKNOWN, used or not: Vulkan does not allow such a pipeline.
- **Epilogue.** The definition has the activations clamp (0), leaky_relu (15) and relu (20) and the residual
  operations add, sub and mul (0, 1, 2). A question with another number is UNKNOWN before anything runs: the
  shader's header computes a clamp or an add for it, which is not the operation of that number.
- **Value.** Each output lane n < C_out is, in exact arithmetic,
  `epilogue(bias(n) + sum of in(ix, iy, c) * w(n, c, tap))`, with each product of the definition
  once and no other. Floats are expressions over the elements of the tensors. Expressions are
  compared as polynomials, so any order, tiling or splitting of the sum is allowed.
- **Padding lanes.** A lane n >= C_out of the last channel texel must be either the constant 0 or
  the definition with weight 0: the epilogue of that lane of the bias, residual and scale textures.
  A product, another element or an undefined value there is a REJECT.
- **Ownership.** Over all work groups every output texel is written exactly once. A second write is
  a REJECT, also by the same invocation with the same value. A write outside the image or to another
  resource is a REJECT.
- **Bounds.** No access outside an image, buffer, array or shared variable, in either shader. An index
  outside an array or vector of known size is a REJECT where the pointer is formed, also if nothing is
  loaded through it: that is undefined behaviour in SPIR-V. A residual or scale texture that the
  question does not have is "bound to other tensors of the dispatch and never read"
  (`conv2d_epilogue.glslh`), so a read of it is UNKNOWN.
- **Integers.** A division by 0, or one that overflows, is a REJECT where it is executed, used or not.
  OpSRem and OpSMod with a negative operand are poison: Vulkan defines them only with the feature
  `maintenance8`, which the tool does not assume. OpSDiv with a negative operand and an inexact
  quotient is UNKNOWN, because the SPIR-V specification does not say how it is rounded.
- **Races.** No two conflicting accesses to a shared scalar by different agents without a barrier
  that orders them, by the rules of item 8. An agent is an invocation, or one dynamic instance of a
  cooperative-matrix load or store. A barrier orders only with execution scope Workgroup, memory
  scope Workgroup or wider, and AcquireRelease | WorkgroupMemory. An access must be NonPrivate and
  made available or visible to the work group. In the pack shader, two invocations must not write
  the same element.
- **Cooperative-matrix accesses.** Pointer (counted from the start of the shared variable) and stride
  are multiples of min(16 bytes, size of a row), as VUID-RuntimeSpirv-OpCooperativeMatrixLoadKHR-08986
  requires; otherwise REJECT ("alignment"). Where rows of one store overlap, the value is undefined,
  because the Vulkan memory model leaves open which write remains. An access to anything but an
  array of scalars, vec2 or vec4 is UNKNOWN. If the shared scalar and the matrix component have
  different widths, bits are reinterpreted, not values: known for packed fp16 pairs and constants,
  UNKNOWN for the bits of an fp32 value that depends on data.
- **Uniformity.** All invocations execute the same dynamic instances of the barriers, and all invocations of
  a subgroup the same ones of the cooperative-matrix instructions, with the same operands: load,
  store, multiply-add, and arithmetic on or construction of a matrix. Another instruction or loop iteration
  is a REJECT.
- **Reconvergence** (SPIR-V 2.2.5). The same instruction in the same iteration is not enough. Invocations
  share a dynamic instance if they took the same branches so far. Once the ways of the work group have
  parted, they are one again only at the merge block of a loop or selection that all of its invocations
  entered together and that all of them leave through that block. So a barrier or matrix instruction is
  UNKNOWN if invocations that parted reach it in the next case of a switch, in the iteration after a
  `continue`, after a return from inside a construct, or after an inner `if` within a branch that only a part
  of the work group took. The work group counts also for instructions that only a subgroup executes
  together: the tool does not assume subgroup uniform control flow (VK_KHR_shader_subgroup_uniform_control_flow)
  or maximal reconvergence. Drivers may well bring the invocations together at such places, so this is
  UNKNOWN and not REJECT.
- **Matrices in divergent control flow.** OpPhi of a matrix is undefined
  if the predecessor is not the same in the whole subgroup, even if the incoming matrices are; so is
  OpSelect with its condition (SPV_KHR_cooperative_matrix). If a subgroup does not execute a copy of a
  matrix together (function call, variable, composite), the answer is UNKNOWN.
- **Subgroup numbering.** Vulkan does not relate SubgroupId and SubgroupLocalInvocationId to the index of
  an invocation. So a module with a cooperative matrix, a subgroup built-in or a Subgroup scope runs with
  three numberings, and ACCEPT needs all three: linear (subgroup `lid / size`), interleaved (`lid % number`)
  and shuffled (a fixed permutation without a pattern, in which invocation 0 leads no subgroup). A
  violation in one of them is a REJECT that names it. A module with none of these runs once. The report
  line lists the numberings.
- **Float constants.** The tool computes exactly, a shader rounds. For values that depend on tensor data
  the difference is not judged. Constants that reach a condition or an address are judged: they must be
  the number that every implementation gets, by "Precision and Operation of SPIR-V Instructions", or the
  answer is UNKNOWN. Sums, differences, products, quotients, dot products and fma of constants are
  UNKNOWN, except of zeros without a division: OpFDiv has an error of 2.5 ULP, and the others may be
  evaluated in another order with other intermediate results. Conversions, negation, abs, floor,
  roundEven, min, max, clamp and comparisons are computed if the result is exact and normal in its type.
  An operand that is denormal, infinite or NaN is UNKNOWN, except where only bits are moved. The sign of a
  computed zero is not known, so an integer made from its bits is not either. The comment on `Prog::calc`
  in `exec.rs` has the reason for each operation.
- **RelaxedPrecision.** What such an id, or an access to such a variable, holds must be the same in 16 bits:
  integers in 0 to 2^15 - 1, signed or not, because a cut value is extended with the sign or with zeros, by
  the type of the result; float constants exact in fp16 and below 2^14. The bits of a float in an integer,
  OpBitcast, packHalf2x16 and unpackHalf2x16 are UNKNOWN, and so is a shift by 16 or more. This is checked for
  operands and results, in specialization constants, and in loads, stores, coopMatLoad and coopMatStore. The
  comment on `relaxed_operands` in `exec.rs` has the reason for each integer operation. For float data it is
  rounding and not judged.
- **Clamp.** FClamp, NClamp, UClamp and SClamp with minVal > maxVal are undefined. Float bounds must be
  constants, equal, or (activation_a, activation_b) of a clamp activation, for which the host's order
  is assumed; otherwise UNKNOWN.
- **Pack shader.** The host asks for no subgroup size and the question may not give a work-group size
  (`--pack-local`). A pack shader that can see what is not given is UNKNOWN: through a built-in, a
  constant, the initializer of a variable, shared memory or a control barrier. So is one that fixes its
  own work-group size, because the host derives the number of work groups from its size. Invocations
  past the grid (C_out / 4, packed_k4) exist only for some sizes, so they must do nothing: the tool runs
  those up to 127 past the grid in x and in y, and answers UNKNOWN if one writes or has a fault. With
  `--pack-local` the module must have that size.
- **Undefined values** may exist, but must not reach an output lane, a branch or an address.

A value is REJECTed only with a numeric witness: small integers for the tensor elements on which the
shader and the definition give different numbers. If the expressions differ and no witness is found,
the answer is UNKNOWN. UNKNOWN is also the answer for a module `spirv-val` rejects; an opcode,
capability, decoration, memory operand or barrier semantics outside the supported lists; control
flow or addresses that depend on tensor data; a division by something that may be 0; arithmetic on
constants whose exactness f64 cannot show, underflow included, or on NaN; an operation that ignores an
operand that may be undefined (`false && x`, `x & 0`); a cooperative matrix without rows or columns; an
expression nested deeper than 50,000; a fault of the tool itself (a panic); a write to something declared NonWritable or a read of something NonReadable; two variables for the output; bit
operations on floats other than the known `round_to_f16`; and more than 10^8 instructions in one work
group. A definite violation takes
precedence over UNKNOWN, UNKNOWN over ACCEPT.

### Corrections (2026-12-26)

**Found by reading the tool again before the review.** All are fixed.

| Fault | Effect | Evidence |
|---|---|---|
| alignment of cooperative-matrix pointers and strides was not checked | wrong ACCEPT on all 41 shapes | mutants `coop-pointer`, `coop-stride` |
| in a coopMatStore with overlapping rows the last row was taken to win | wrong ACCEPT on all 41 shapes | mutant `coop-overlap` |
| 0 times a stored matrix element was dropped without looking whether that element is undefined; x/0 - x/0 cancelled | possible wrong ACCEPT, seen by reading, no shader written | test `nothing_undefined_cancels` |
| a cooperative-matrix access across struct members or a vec3 array was taken as contiguous | possible wrong ACCEPT, seen by reading, no shader written | now UNKNOWN |
| a run with nothing to do (unknown name, all shapes skipped) ended with exit code 0 | looks like "all ACCEPT" to a script | now exit code 2 |

The shipped shaders index a `uvec4` array, so their pointers and strides are always aligned; their
answers did not change (`spec_shapes.txt` came out byte for byte the same).

**Found in the first review** (five shaders, all ACCEPT at 5bc0be9). `spec_regress.txt` has the answers of
702a5ee, 5bc0be9, 6e92e47, eebb3ce (the same tool as bbf1c9b), a298e7a, 3174c5b and da0d0f4 (the present tool) on all
cases of `tv/regress/`; `build.py` there has the sources as edits, `cases.txt` the questions and the expected answers with their reasons.

| Fault | Case | Now |
|---|---|---|
| an fp16 matrix loaded from a shared `vec4` array got the float value instead of half of its bits; the same in stores | `ash`, `ash-store` | UNKNOWN |
| the pack shader was shown a subgroup size of 1, which nobody asked for | `sg` | UNKNOWN |
| "exact" f64 products were certified after an underflow of the error term; the same for quotients | `tiny` | UNKNOWN |
| OpPhi of a matrix with divergent predecessors was taken as its value | `phi` | REJECT |
| FClamp with reversed bounds was computed as min(max()) | `fclamp` | REJECT |

**Of the same kinds, found while fixing those** (the shaders got ACCEPT at 5bc0be9 too; the last row
has unit tests only, no shader):

| Fault | Case | Now |
|---|---|---|
| the pack shader was shown a work-group size of 8 x 4, which item 7 had chosen for the shipped one | `local-size`, `local-id` | UNKNOWN, or judged with `--pack-local` |
| arithmetic on and construction of matrices in divergent control flow | `arith`, `construct` | REJECT |
| OpSelect with a divergent condition, here on an array of one matrix (`spirv-val` refuses the matrix itself) | `select` | UNKNOWN |
| copies of matrices in divergent control flow | `copy` | UNKNOWN |
| an integer with RelaxedPrecision was computed in 32 bits | `relaxed` | UNKNOWN |
| `false && x`, `x & 0`, a dropped half of a word and a select with equal arms hid an undefined x; NaN constants went into max, min and comparisons | test `nothing_undefined_is_masked` | UNKNOWN |

**Found in the second review** (ACCEPT at 6e92e47).

| Fault | Case | Now |
|---|---|---|
| a residual texture that the question does not have was taken to be there, with the size of the output. The host binds another tensor, for example the input, and the read is out of bounds | `residual` | UNKNOWN |
| a pack shader could read its work-group size from the initializer of a variable | `private-size` | UNKNOWN, or judged with `--pack-local` |
| the table form ignored `--pack-local`, so a pack shader without the guard on its rows got ACCEPT for 8 x 16 | `pack-tail` | REJECT with the size, UNKNOWN without |
| OpSMod and OpSRem of a negative number were computed | `smod`, `srem` | REJECT |

**Of the same kinds, found while fixing those** (ACCEPT at 6e92e47 too).

| Fault | Case | Now |
|---|---|---|
| the same for the scale texture | `scale` | UNKNOWN |
| an array index out of bounds without a load | `chain` | REJECT |
| a pack shader that fixes its work-group size | `fixed-size`, `fixed-8x4` | UNKNOWN |
| a pack shader that writes a needed element in an invocation past the grid | `beyond` | UNKNOWN |
| a barrier in a pack shader, which invocations past the grid may not reach | `barrier` | UNKNOWN |
| two output variables on one binding, each element written through both | `alias` | UNKNOWN |
| the rounding of OpSDiv with a negative operand was assumed | `sdiv` | UNKNOWN |
| a division by 0 whose result is not used | `div-zero` | REJECT |
| constants computed in f64 and compared, where fp32 or fp16 rounds them | `round-int`, `round-half` | UNKNOWN |
| a write to a NonWritable, a read of a NonReadable buffer (`spirv-val` accepts both) | `non-writable`, `non-readable` | UNKNOWN |

The answers on the shape set did not change with any of this: `spec_shapes.txt` and
`spec_shapes_interleaved.txt` came out byte for byte the same.

**Found in the third review** (ACCEPT at bbf1c9b, except `coop-empty`). In the first two reviews only the
result of a float operation on constants was checked, not whether Vulkan promises it.

| Fault | Case | Now |
|---|---|---|
| the quotient of two constants was taken as exact; here it gives the output row | `fdiv-row`, `fdiv-half` | UNKNOWN |
| a dot product and an fma of constants were taken as exact although partial results round | `dot`, `fma` | UNKNOWN |
| a denormal constant as an operand was not flushed | `denorm-cmp2` | UNKNOWN |
| max(-0, 0) had a known sign | `zero-sign2` | UNKNOWN |
| RelaxedPrecision on a shared variable was looked at in OpLoad only | `relaxed-a` | UNKNOWN |
| a subgroup number computed from the invocation index: only the linear numbering ran by default | `sg-from-lid` | REJECT |
| a cooperative matrix of size 0 made the tool panic (exit code 101) | `coop-empty` | UNKNOWN |

**Of the same kinds, found while fixing those** (ACCEPT at bbf1c9b, except `deep`).

| Fault | Case | Now |
|---|---|---|
| the same as `dot` and `fma`, with operands that are themselves exact | `dot-int`, `fma-int` | UNKNOWN |
| a sum that is exact as written, but not in another order, which Vulkan allows | `reorder` | UNKNOWN |
| unpackHalf2x16 of the bits of a denormal | `denorm-half` | UNKNOWN |
| the sign of a negated zero | `zero-neg` | UNKNOWN |
| RelaxedPrecision on the result of a function call | `relaxed-call` | UNKNOWN |
| a float with RelaxedPrecision between 2^14 and 65504, outside the guaranteed range | `relaxed-range` | UNKNOWN |
| a subgroup number that is right for the linear and for the interleaved numbering | `sg-two` | REJECT |
| an expression 400,000 levels deep overflowed the stack, which ends the process | `deep` | UNKNOWN |

**Found in the fourth review** (ACCEPT at a298e7a). A to C have one cause: operand words that the interpreter
accepted and never read. The table in `operands.rs` is the answer to that.

| Fault | Case | Now |
|---|---|---|
| A. false promises about a loop: independent iterations, or a number of iterations | `amd-dep`, `amd-max`, `dep-inf`, `dep-len`, `max-it`, `min-it`, `mult-it` | UNKNOWN |
| B. a function with side effects, or `main`, declared Const or Pure | `bump-const`, `bump-pure`, `fn-const`, `fn-pure` | UNKNOWN |
| C. a load or coopMatLoad that promises an alignment its address does not have | `aligned-load`, `coop-aligned` | UNKNOWN |
| D. RelaxedPrecision on unsigned integers of more than 15 bits, and on a shift by 20 | `uint-ext`, `umod`, `shift` | UNKNOWN |
| E. an array with one element for a length that is 1 by default and 3 in the question | `arr-spec` | UNKNOWN |

The controls `unroll` (the loop with `[[unroll]]`) and `bump` (the function without a promise) get ACCEPT.

**Of the same kinds, found while fixing those** (ACCEPT at a298e7a too).

| Fault | Case | Now |
|---|---|---|
| Aligned on a store to shared memory | `aligned-store` | UNKNOWN |
| RelaxedPrecision on an OpSpecConstantOp with a large operand | `relaxed-spec` | UNKNOWN |
| an array whose length is 0 with the constants of the question | `arr-zero` | UNKNOWN |
| one variable passed through two pointer parameters; a pointer to a global variable that the function also uses | `alias-param`, `alias-global` | UNKNOWN |
| a push constant block larger than the range the host passes, in either shader | `push-conv`, `push-pack` | UNKNOWN |
| cooperative matrices in a work group of 8 x 8 with subgroups of 32 (VUID-VkPipelineShaderStageCreateInfo-module-08987) | `wg-8x8` | UNKNOWN |

**Found in the fifth review** (ACCEPT at 3174c5b).

| Fault | Case | Now |
|---|---|---|
| F. a barrier or matrix instruction counted as executed together if instruction and loop iteration agreed, although the invocations had parted and nothing brings them together | `fall-barrier`, `cont-barrier`, `fall-mma` (each also `-O`), `sub-mma`, `ret-barrier` | UNKNOWN |
| G. an activation or residual operation that the definition does not have was judged as clamp or add, as the shader's `default:` does | test `undefined_epilogues_are_unknown` | UNKNOWN |

**Of the same kind as F, found while fixing it** (ACCEPT at 3174c5b too).

| Fault | Case | Now |
|---|---|---|
| `sub-mma` optimized, with an inner branch that the optimizer cannot remove | `sub-live-O` | UNKNOWN |
| a barrier in the continue construct, which some invocations reach by `continue` | `cont-target` | UNKNOWN |
| `continue` out of a switch; a barrier in an inner loop | `switch-cont`, `loop-inner` | UNKNOWN |
| a loop that all leave by returning, at different iterations | `loop-ret` | UNKNOWN |
| coopMatStore in the next case of a switch | `fall-store` | UNKNOWN |
| a SPIR-V edit that branches straight to the continue target | `cont-edge` | UNKNOWN |

Eight controls get ACCEPT: `merge-barrier` (also `-O`), `switch-break`, `loop-merge`, `ret-merge` and
`sub-merge-O` meet at a merge block that all entered and leave. `sub-mma-O` and `ret-barrier-O` are the optimized
modules of the cases above. The optimizer removed the unused counter and with it the branch that split the
invocations: the first keeps only `if (gl_SubgroupID == 0)`, which a subgroup takes as a whole, and the second has
nothing left of the helper.

One question of the shape set was wrong and hidden by G: `clampmul` is described as a clamp but asked for
activation 3, which is exp. It now asks for 0. The shader takes the same branch for both, and its answers are
ACCEPT as before. Item 7's own shapes `aepi3`, `uepi3` and `xepi3` have the same number; they compare events and
not values, and stay as they are.

The shipped variants and the seven changed shaders keep their ACCEPT on every shape.

**Found in the sixth review: a fault of the shape set, not of the tool.** Every shape with an epilogue had a single
work group, and only five combinations of residual, scale and activation were there. So plain mistakes got ACCEPT on all
41 shapes: the residual read at the channel texel or the pixel within the tile, the same for the scale, the residual
applied only with an activation, the scale lost for sub. The checker is unchanged. It gives REJECT as soon as a shape
has two tiles or the combination (`res-*` and `scale-*` in Point 4).

Two checks for the same kind of gap: a table of the features of every shape against its number of tiles, for each kernel,
and `tv/spec_sweep.py`, which replaces names in a shader by siblings, one at a time (Point 4). They showed

| Gap | Shape now | Mutants |
|---|---|---|
| vAmdU ran no shape with a horizontal dilation | `dilw96` | `no-dilation-u` |
| vAmdU and vXe2 ran no shape whose number of input channel texels is not a power of two | `dilw96` | `c4-mask-u`, `c4-mask-xe2` |
| z > 0 in the dispatch only together with one channel tile | `gridz` | `group-flat` |
| no shape whose last channel tile is full | `gridz` | none; the shipped shaders are right there |

## Point 1: the definition

`tv/src/conv2d.rs` has 106 lines and knows nothing of SPIR-V, work groups, tiles or the packed
weight. `definition_matches_lean` compares its products, with their multiplicity, with Lean's
`Shape.conv` for every output element of 14 small shapes. The Lean side is the new subcommand
`tvgen convdef`. It evaluates `Shape.conv` itself on powers of two and reads the products off the
digits of the result; there are no new proofs. The epilogue is not in `Shape.conv`. It is written
from `conv2d_epilogue.glslh` (a copy is in `tv/variants/include/`).

## Point 2: the shipped variants (`spec_shapes.txt`)

76 shapes, `tv/variants/shapes.txt`. vAmd runs all 76; vAmdU and vXe2 run those whose C_in is a
multiple of 32 and 16, as the host requires.

| Variant | Shapes run | ACCEPT |
|---|---|---|
| vAmd | 76 | 76 |
| vAmdU | 47 | 47 |
| vXe2 | 48 | 48 |

The set covers padding (also larger than the kernel, and in one direction only), strides (3,2),
(1,2), (2,1) and (2,2), dilations (1,2), (2,1) and (3,1), a last pixel tile of 1 and of 3 pixels, C_out 1 to
130 with tails, C_in 1 to 96 with tails, all 16 pairs (C_in mod 4, C_out mod 4), one to 18 K tiles of
32, and work groups past the last tile.

The definition has 32 epilogues: residual none, add, sub, mul; scale off, on; activation none, clamp, leaky ReLU, ReLU.
31 are in the set, each on a shape with two pixel tiles and two channel tiles, the last ones not full. One is left
out: leaky ReLU of a product with residual and scale ("Not covered" below). `epiA`, `epiB` and `epiC` add three
of them with stride, padding, dilation and a larger kernel.

Each ACCEPT stands for all three subgroup numberings, except for `scalar`, which does not use subgroups.
The set was also run with one numbering at a time (`spec_shapes_linear.txt`, `spec_shapes_interleaved.txt`,
`spec_shapes_shuffled.txt`): ACCEPT in all runs.

**Not covered** (`spec_not_covered.txt`): item 7's nine limit shapes alim1-3, ulim1-3 and xlim1-3.
With 2^31-sized inputs or 67 to 134 million output channels they are too large to execute, and the
answer is UNKNOWN. So integer overflow near 2^31 is not shown by this check. Also not covered is the epilogue leaky
ReLU with the residual multiplied and scaled (`tv/variants/shapes_not_covered.txt`): a term
input * weight * residual * scale * negative slope has five factors, and the tool holds products of at most four. All
ten kernels get UNKNOWN there, with that reason. Its parts are covered: leaky ReLU with a multiplied residual, and
a multiplied and scaled residual with the other activations. Also not covered is every shape not in the set. Item 7's two cases that break the host's precondition (unoh3, xnoh3) are
not part of the set; run in the raw form they get REJECT, for reads outside `t_in`.

## Point 3: shaders with a changed structure (`spec_shapes.txt`, `variant_events.txt`)

Sources, modules, compiler version and hashes are in `tv/variants/` (`build.sh`, `BUILD.txt`).

| Shader | Change | `tv spec` | Item 7's comparison |
|---|---|---|---|
| single_amd | vAmd without double buffering of shared memory | 76 of 76 ACCEPT | mismatch |
| single_xe2 | vXe2 without double buffering | 48 of 48 ACCEPT | mismatch |
| tile16x32 | work-group tile 16 x 32 instead of 32 x 64 | 76 of 76 ACCEPT | mismatch |
| revk | K tiles from the last to the first | 76 of 76 ACCEPT | mismatch |
| splitk | K sum split over two accumulators, added at the end | 76 of 76 ACCEPT | cannot run (`OpFAdd` on matrices) |
| ntile | another layout of the packed weight, with its own pack shader | 76 of 76 ACCEPT | mismatch, pack shader too |
| scalar | no cooperative matrices, no shared memory | 76 of 76 ACCEPT | mismatch |

Item 7's comparison was run with `tv events` on work group (0,0,0) of up to three shapes. As a
control, the shipped variants match there with 0 differing events.

## Point 4: wrong shaders (`spec_mutants.txt`)

`tv/spec_mutants.py` changes GLSL, or the disassembly of a shipped module, and runs the whole shape
set. No Lean definition is changed. The unchanged bases go through the same path and get ACCEPT. The
file has the first counterexample and the sha256 of every module. "Shapes" is REJECT / run; the last
column is the part of the check that reported the fault, with the number of shapes.

Examples of counterexamples:

- tail-pixel: `output texel [3, 3, 0] (x 3, y 3, channels 0 to 3) is never written`
- twice-inv: `output texel [0, 0, 1] is written twice: by invocation 1 of work group [0, 0, 0] and
  by invocation 2 of work group [0, 0, 0]`
- no-bar-drain: `race on %639[0].x: subgroup 0 (OpCooperativeMatrixStoreKHR at word 5818, ...)
  writes it, invocation 0 (OpLoad at word 6036) reads it, in the same barrier interval`
- res-channel: `output element (x 0, y 0, channel 64), written by invocation 0: inside the epilogue: missing
  residual(0,0,64)*scale(64)*residual_alpha; extra residual(0,0,0)*scale(64)*residual_alpha`

| Name | Base | Change | Shapes | Caught by |
|---|---|---|---|---|
| tail-pixel | vAmd | last output pixel not stored | 76 / 76 | ownership (76) |
| tail-channel | vAmd | last output channel texel not stored | 76 / 76 | ownership (76) |
| tail-k | vAmd | last partial K tile missing | 27 / 76 | value (27) |
| left-out | vAmd | first texel of the tile not stored | 76 / 76 | ownership (76) |
| twice-group | vAmd | two work groups compute the same pixel tile | 5 / 76 | ownership (5) |
| twice-inv | vAmd | channel texels past the end clamped to the last one: stored several times | 75 / 76 | ownership (75) |
| store-outside | vAmd | store guard <= instead of < | 75 / 76 | bounds (75) |
| no-bar-loop | vAmd | barrier in the K loop dropped | 41 / 76 | race (41) |
| no-bar-last | vAmd | barrier before the last MMA dropped | 76 / 76 | race (76) |
| no-bar-cstore | vAmd | barrier before coopMatStore dropped (A/B pool reused for C) | 76 / 76 | race (76) |
| no-bar-drain | vAmd | barrier between coopMatStore and drain dropped | 76 / 76 | race (76) |
| mem-only | vXe2 | memory barrier kept, control barrier dropped | 48 / 48 | race (48) |
| bar-subgroup | vXe2 | barrier with execution scope Subgroup | 48 / 48 | race (48) |
| bar-image-only | vAmd | barrier without shared-memory semantics | 76 / 76 | race (76) |
| bar-mem-subgroup | vAmd | barrier with memory scope Subgroup | 76 / 76 | race (76) |
| bar-divergent | vAmd | one invocation skips a barrier | 76 / 76 | uniformity (32), race (44) |
| war-single | single_amd | single slice: next K tile written while the MMA reads | 41 / 76 | race (41) |
| slice-same | vAmd | next K tile staged into the slice being multiplied | 41 / 76 | race (41) |
| sg-ignored | vAmd | both subgroups store C to the same place | 76 / 76 | race (76) |
| nop-bar-spv | vXe2, SPIR-V | the second OpControlBarrier removed | 48 / 48 | race (48) |
| private-load-spv | vAmdU, SPIR-V | drain load of shared memory without NonPrivatePointer / MakePointerVisible | 47 / 47 | race (47) |
| swap-xy | vAmd | input position with x and y swapped | 76 / 76 | value (76) |
| swap-stride | vAmd | strides swapped | 10 / 76 | value (10) |
| swap-dilation | vAmd | dilations swapped | 5 / 76 | value (5) |
| swap-pad | vXe2 | paddings swapped | 4 / 48 | value (4) |
| pad-sign | vAmdU | padding added instead of subtracted | 11 / 47 | value (11) |
| kernel-hw | vAmd | tap row computed with kernel_h | 11 / 76 | value (11) |
| swap-sg | vXe2 | B columns of one subgroup numbering, C columns of another | 40 / 48 | value (40) |
| a-stride | vAmd | coopMatLoad of A with a wrong stride | 76 / 76 | value (76) |
| layout-b | vAmd | coopMatLoad of B column-major | 76 / 76 | value (76) |
| slice-last | vAmd | last MMA on the other slice | 76 / 76 | value (76) |
| c4-swap | vAmdU | two input channel texels swapped | 47 / 47 | value (47) |
| coop-pointer | vAmd | shared pool as `uint[]`, everything one word further | 76 / 76 | alignment (76) |
| coop-stride | vAmd | shared pool as `uint[]`, A rows one word longer | 76 / 76 | alignment (76) |
| coop-overlap | vAmd | last row of each accumulator read from a coopMatStore with stride 0 | 60 / 76 | value (60) |
| weight-twice | vAmd | weights of channels 0 and 2 read twice, 1 and 3 never | 72 / 76 | value (72) |
| product-missing | vAmd | products of the last input channel missing | 76 / 76 | value (76) |
| product-missing-xe2 | vXe2 | one subgroup of the second channel tile skips its MMA | 2 / 48 | value (2) |
| mma-twice | vAmd | last K tile accumulated twice | 76 / 76 | value (76) |
| acc-lost | vAmd | accumulator overwritten | 76 / 76 | value (76) |
| acc-undef | vAmd | accumulator starts at 1 | 76 / 76 | value (76) |
| split-lost | splitk | even K tiles added twice, odd ones lost | 76 / 76 | value (76) |
| rev-skip | revk | first K tile never multiplied | 41 / 76 | value (41) |
| scalar-break | scalar | row left at the first tap outside the input | 33 / 76 | value (33) |
| pad-value | vAmd | taps outside the input read texel (0,0) instead of 0 | 37 / 76 | value (37) |
| pad-replicate | vAmdU | replicate padding instead of zero padding | 11 / 47 | value (11) |
| past-weight | vAmd | weight row read past its end | 75 / 76 | bounds (75) |
| past-input | vAmd | input read one past the edge | 18 / 76 | bounds (18), value (18) |
| past-shared | vAmd | shared array two elements short | 41 / 76 | bounds (41), value (8) |
| past-bias | scalar | one channel texel too many | 74 / 76 | bounds (74) |
| no-bias | vAmd | bias missing | 76 / 76 | value (76) |
| bias-lane | vAmd | bias lanes 0 and 1 swapped | 76 / 76 | value (76) |
| no-scale | vAmd | residual scale ignored | 16 / 76 | value (16) |
| no-epilogue | vXe2 | epilogue not applied | 37 / 48 | value (37) |
| res-channel | vAmd | residual read at the channel texel within the tile | 27 / 76 | value (27) |
| res-channel-xe2 | vXe2 | the same | 27 / 48 | value (27) |
| res-channel-scalar | scalar | the same | 27 / 76 | value (27) |
| res-pixel | vAmd | residual read at the pixel within the tile | 27 / 76 | value (27) |
| res-pixel-row | vAmd | residual read at the row of the accumulator tile | 27 / 76 | value (27) |
| scale-channel | vAmd | scale read at the channel texel within the tile | 14 / 76 | value (14) |
| scale-channel-xe2 | vXe2 | the same | 14 / 48 | value (14) |
| res-needs-act | vAmd | residual applied only with an activation | 7 / 76 | value (7) |
| scale-lost-sub | vAmd | scale dropped for a subtracted residual | 4 / 76 | value (4) |
| no-dilation-u | vAmdU | horizontal dilation missing | 1 / 47 | value (1) |
| c4-mask-u | vAmdU | channel texel of the K step masked as if their number were a power of two | 1 / 47 | value (1) |
| c4-mask-xe2 | vXe2 | the same | 1 / 48 | value (1) |
| group-flat | vAmd | pixel tile numbered as if the channel tiles counted too | 1 / 76 | ownership (1) |
| pack-transposed | pack | weight read transposed | 71 / 76 | value (71) |
| pack-tail | pack | no zero for input channels past C_in | 22 / 76 | bounds (22) |
| pack-left-out | pack | last output channel texel never packed | 76 / 76 | value (76) |
| pack-overlap | pack | rows of the packed weight overlap | 76 / 76 | race (76) |
| pack-dims | pack | K_h * K_w written as K_w * K_w | 11 / 76 | value (5), bounds (6) |

`coop-overlap` is right on the 16 shapes with fewer than 16 output pixels: they never read that row.

Five changes get ACCEPT on every shape. They are equivalent and do not count:

| Name | Change | Why it is equivalent |
|---|---|---|
| eq-membar | every `memoryBarrierShared()` dropped, `barrier()` kept | the control barrier has AcquireRelease and WorkgroupMemory itself (item 8) |
| eq-word-pool | shared pool as `uint[]` instead of `uvec4[]` | same addresses, all aligned (the control for `coop-pointer` and `coop-stride`) |
| eq-early | early return `>` instead of `>=` | the extra work group starts at M; it stores nothing and reads nothing out of bounds |
| eq-mask-last | vAmdU: taps past the kernel not masked | C_in is a multiple of 32, so the K tiles end exactly at the last tap |
| lane-mask | vAmd: input lanes past C_in not masked | the pack shader writes weight 0 there. With a NaN or an infinity in an input padding lane the result would differ (see "What remains trusted") |

`lane-mask` was written as a wrong shader and turned out equivalent.

### Random edits (`spec_fuzz.txt`)

`tv/spec_fuzz.py` makes one random edit that `spirv-val` accepts, in a shipped module or in one of
three changed ones: another operand of the same type, swapped operands, a related opcode, a changed
constant, or a removed store or barrier.

**Present result** (the tool at da0d0f4, seeds 5000 to 5699): 37 ACCEPT on all 76 shapes, 506 REJECT, 145 UNKNOWN,
12 stopped by the script's time limit. Edits that make a loop endless end in the time limit or in UNKNOWN,
depending on the load of the machine. The 37 were looked at in the disassembly, and all are equivalent:

| Number | Kind of edit | Why it is equivalent |
|---|---|---|
| 11 | size or offset of a shared region changed | the pool is larger, or the overlap is a padding column that nobody uses |
| 8 | the constant 1.0 used as scale when `has_scale` is false | the epilogue does not read it then |
| 6 | second operand of a shuffle | the shuffle selects only from the first |
| 4 | a factor or offset that takes part only as `x * 0`, or is lost in a division by 4 | the other factor is always 0 for that kernel's tile sizes |
| 4 | a clamp of a row or item index changed | the clamped rows are never stored |
| 1 | another constant with the same value | same index |
| 3 | mask or zero for channels past C_in | mask and zero weight are redundant, as in `lane-mask` |

The same 37 got ACCEPT on the 41 shapes before the sixth review; none changed. One edit with an endless loop (seed
5540) went from UNKNOWN to the time limit.

Earlier rounds: at 5bc0be9, 39 edits got ACCEPT. The other two were edits of the pack shader that read the
constant of its work-group size, UNKNOWN since the first review. The later corrections left the 37 as they
were. In the 60 seeds from 91000 that the third reviewer used (`spec_fuzz_91000.txt`, run again on the 76 shapes)
nothing panics any more: 45 REJECT, 11 UNKNOWN, 4 ACCEPT.

Writing the mutants and an earlier fuzz run showed gaps in the shape set, not in the checker: wrong
shaders whose fault needs C_out >= 128, C_out < K_h, a large kernel with few input channels, or one
pair of residues of C_in and C_out. The shapes `wide`, `thin`, `thin2`, `manytaps`, `manytaps3` and
`r15` to `r48` were added for them. The sixth review added the epilogue shapes, `dilw96` and `gridz` ("Corrections").

### Names replaced by a sibling (`spec_sweep.txt`)

`tv/spec_sweep.py` has a list of names (positions, sizes, strides, conditions) and replaces each of their uses
in the GLSL of the pack shader, scalar and the three shipped shaders, and in the epilogue header, by a sibling:
the other axis, no factor, the index within the tile, another condition. It runs the shape set with the linear
numbering. 695 different modules: 640 REJECT, 32 UNKNOWN, 23 ACCEPT. On the 41 shapes of d119c50, 66 of the same
modules got ACCEPT; the 43 others now get REJECT. The 23 are equivalent:

| Number | Edit | Why it is equivalent |
|---|---|---|
| 8 | `has_scale` replaced by `has_residual` or `true` in the header | the shaders pass a scale of 1 when `has_scale` is false |
| 6 | mask of the input lanes past C_in changed | the pack shader writes weight 0 there, as in `lane-mask` |
| 4 | z of a position set to 0 | only x and y are used |
| 2 | vAmdU, vXe2: `K4 - 1` in the number of K steps | K4 is a multiple of the K tile there, so the number is the same |
| 2 | vAmd, vAmdU: row of the output tile `lr` replaced by `cr` | the same number when the subgroups lie side by side in N |
| 1 | vAmd: bound on the tap uses the column of the tap | taps past the kernel meet weight 0 from the pack shader; the bounds of the input stay checked |

## Point 5: time and memory (`spec_timing.txt`)

The tool at da0d0f4, one process per line, `spirv-val` included, on an AMD Ryzen 5 9600X (12 hardware threads).
Kernels with subgroups run in three numberings, scalar in one. With one thread the table has the CPU time of one
run, with 8 threads the elapsed time, the better of two runs. Other jobs were running (load average 14.9 at the
start), so the times are upper estimates and not exact. Shapes as W x H, C_in to C_out, kernel.

| Shape | Kernel | Work groups | 1 thread, CPU | 8 threads, elapsed | Peak memory, 8 threads |
|---|---|---|---|---|---|
| strided32: 30x20 to 11x9, 32 to 70, 3x2 | vAmd | 8 | 1.10 s | 0.50 s | 196 MiB |
| | vXe2 | 8 | 1.25 s | 0.64 s | 201 MiB |
| | scalar | 35 | 2.30 s | 0.73 s | 278 MiB |
| deepk64: 6x5, 64 to 21, 3x3 | vAmd | 1 | 0.41 s | 0.46 s | 44 MiB |
| | vXe2 | 1 | 0.47 s | 0.57 s | 30 MiB |
| | scalar | 4 | 0.78 s | 0.49 s | 168 MiB |
| c128x28: 28x28, 128 to 128, 3x3 | vAmd | 50 | 27.00 s | 5.11 s | 303 MiB |
| | vXe2 | 50 | 29.61 s | 5.18 s | 330 MiB |
| c64x56to256: 56x56, 64 to 256, 1x1 | vAmd | 392 | 46.83 s | 7.99 s | 311 MiB |
| | vXe2 | 392 | 51.33 s | 8.78 s | 306 MiB |
| | scalar | 3136 | 99.38 s | 14.81 s | 134 MiB |
| c64x112: 112x112, 64 to 64, 3x3 | vAmd | 392 | 106.99 s | 19.04 s | 307 MiB |
| | vXe2 | 392 | 122.31 s | 21.69 s | 315 MiB |
| c256x28: 28x28, 256 to 256, 3x3 | vAmd | 100 | 78.04 s | 14.82 s | 341 MiB |
| | vXe2 | 100 | 99.56 s | 18.50 s | 386 MiB |
| c512x14: 14x14, 512 to 512, 3x3 | vAmd | 56 | 87.73 s | 17.00 s | 414 MiB |
| | vXe2 | 56 | 107.95 s | 22.24 s | 515 MiB |

**The three subgroup numberings** (`spec_timing_round3.txt`, the shapes of `spec_timing_round2.txt`, before =
bbf1c9b with one numbering, after = a298e7a, on a loaded machine). A shader that uses subgroups takes about three times as
long; the scalar one still runs once. Asked for one numbering, the tool at a298e7a needs 6 to 14 % more CPU
time than bbf1c9b.

| Shape | Kernel | Before | One numbering | Default (three) |
|---|---|---|---|---|
| strided32, 1 thread, CPU | vAmd | 0.34 s | 0.36 s | 0.94 s |
| | vXe2 | 0.38 s | 0.42 s | 1.14 s |
| deepk64, 1 thread, CPU | scalar | 0.60 s | 0.68 s | 0.64 s (one run) |
| c128x28, 1 thread, CPU | vAmd | 6.77 s | 7.37 s | 21.37 s |
| | vXe2 | 7.97 s | 8.50 s | 25.30 s |
| c256x28, 8 threads, elapsed | vAmd | 4.86 s, 276 MiB | 5.01 s, 300 MiB | 15.37 s, 333 MiB |
| | vXe2 | 5.32 s, 360 MiB | 6.17 s, 383 MiB | 18.09 s, 386 MiB |

What the corrections cost, each measured side by side with the version before it on a loaded machine: those before
the review nothing (`spec_timing_fix.txt`), the first review 8 and 12 % CPU time on c128x28
(`spec_timing_round1.txt`), the second nothing (`spec_timing_round2.txt`), the third the two additional numberings
and 6 to 14 % (above), the fourth and the fifth nothing beyond the noise (`spec_timing_round4.txt`,
`spec_timing_round5.txt`).

The scalar shader executes far more instructions and was not timed on the larger 3x3 shapes.

## Point 6: tests and item 7

- `cargo test --locked --release` in `tv/` passes: 33 tests (`cargo_test.txt`). Eleven are new in
  `tv/tests/spec.rs`, seven in `tv/src/spec/sym.rs`, two in `tv/src/spec/operands.rs`.
- `tv check` and `tv barriers` give item 7's and item 8's saved `summary.txt`, `coverage.txt` and
  `barriers.txt` byte for byte (`item7_rerun.txt`). Item 7's Lean mutants were not run again.
- `isa/` is unchanged and still compiles against `tv`.

## What ACCEPT does not cover

The tool executes every work group and every invocation of the question and compares every output lane, so a fault
in a single row, tile, channel or invocation of a tested shape is found. A shader that is wrong elsewhere gets
ACCEPT. These are the ways that are known; they are left open, and a shader has to be built for most of them:

- **A shape that was not run.** A fault keyed to other sizes, strides, paddings, dilations or epilogues, or to
  dispatches near the limits of 32-bit integers, is not seen. One epilogue is UNKNOWN and so not tested: leaky ReLU
  with a multiplied and scaled residual. A developer can make this mistake without intent
  (a tail or a tile boundary that no tested shape has), so the shape set has to fit the shader; the table of Point 4
  shows how few shapes catch some faults.
- **A subgroup numbering other than the three,** for example a shader that tests for one certain relation between
  SubgroupLocalInvocationId and the invocation index.
- **Rounding.** A shader that is right on paper and loses the result in fp32 (or in the fp16 epilogue): a large
  term added and subtracted again, overflow, a NaN or an infinity in an input (`lane-mask` in Point 4).
- **A pack shader that depends on its work-group size** in an invocation further than 127 past the grid, if the
  question does not give the size.
- **The device and the host:** limits, features, and bindings, constants or push constants other than those of the
  question.

If a wrong shader gets ACCEPT for a reason that is not in this list, that is a fault of the tool.

## What remains trusted

- **Floating point.** Values that depend on tensor data are taken as exact; constants that reach a condition
  or an address are not (see "Float constants" above). fp16 and fp32 rounding, the order of the additions, overflow,
  NaN and infinities are not judged. Since item 14 a shader that sums in fp16, or converts its sum to fp16 other than
  with `round_to_f16`, gets UNKNOWN instead of ACCEPT; the host's fp16 kernels (`--jobs`), which sum in fp16 by
  design, are not asked for it. `0 * x = 0` is used for every x.
- **The driver** and the hardware: the check ends at the SPIR-V.
- **The tool itself:** the parser, about 5,900 lines in `tv/src/spec/` with their reading of the
  SPIR-V and Vulkan specifications, the 106 lines of the definition, and `spirv-val`. The interpreter
  is separate from item 7's, except for the parser, the integer arithmetic and a few small helpers,
  which they share.
- **The device:** that it supports the matrix sizes and types, the subgroup size, the shared memory
  and the work-group size the module uses. Limits and features are not looked up.
- **The pack dispatch:** work groups of depth 1, and without `--pack-local` a size of at most 128 in x
  and in y. A pack shader that does something only further past the grid is not found.
- **The question asked:** that the host binds the tensors as in `tv/src/spec/mod.rs` (channels-packed
  textures, weight in the order (C_out, C_in, K_h, K_w)), and passes these constants, push constants
  and dispatch size. For the shipped variants the dispatch size and `packed_k4` are compared with
  Lean's transcription of the host code.
- **Subgroups:** full subgroups of the requested size. An ACCEPT covers the linear, the interleaved and one
  shuffled numbering. A shader that is right for these three and wrong for another one gets ACCEPT.
- **Reconvergence:** the driver brings invocations together where SPIR-V 2.2.5 says so, at the merge block of a
  construct that the whole work group entered and leaves there. Nothing more is assumed.
- **Barriers:** the Vulkan memory model as item 8 reads it. A pair of accesses in an unordered
  interval counts as a race whatever the driver does with it.
