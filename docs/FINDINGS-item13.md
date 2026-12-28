# Item 13 findings: 4-bit linear kernels against their definition

No GPU. Kernels: `ref/linear-e21d1ed1c7/`. Outputs: `tv/results/2026-12-26-linear-numberings/` (its `README.txt` has the commands).

**The nine kernels compute what the definition says** on every layer run: 56 of 56 ACCEPT, and 260 of 260 more layers with M from 20 to 127.
The quantize shader that runs before the 8da4w kernels returned early before a barrier in part of the work group; the correction is
pytorch/executorch#27335.

## Definition

`tv/src/linear/def.rs`, 79 lines with comments, without knowledge of tiles or packing:

- 4w: `y[m][n] = sum_k x[m][k] * q[n][k] * s[n][k / g]`. Source: `custom_ops_lib.py:283-338` and the C++
  reference `Q4gswLinearReference.cpp:13-48`.
- 8da4w: `y[m][n] = sum_k (xq[m][k] - zp[m]) * sx[m] * q[n][k] * s[n][k / g]`. Source:
  `Dq8caQ4gswReference.cpp:14-50`.
- Storage (`patterns/weight_packing_utils.py:13-51`): byte `n * K/2 + k/2`, even k in the low half, the
  four bits hold q + 8 without sign.

`definition_matches_the_reference_loops` compares `def.rs` with the C++ loops, written out again on
serialized bytes, on five random layers of each operator.

## What ACCEPT means

Pack shader, then quantize shader (8da4w), then linear shader are executed symbolically, with the
constants and dispatch sizes of the host.

- **Value.** Every output element is the sum of the definition as a polynomial. int8, int32 and 4-bit
  steps follow the instructions: shifts, masks, sign extension, wrapping. A nibble or byte is followed
  through words; a word whose form is not known is UNKNOWN.
- **Group sums.** Every sum the quantize shader writes is `sum_k xq[m][k]` over its group.
- **Quantization** is taken as one function: `clamp(round(x * (1 / sx)) + zp, -128, 127)` is recognized
  with the scale and zero point of the right row. Its rounding is outside.
- **Overflow.** Each int32 matrix sum carries a bound; past int32 the answer is UNKNOWN. In general one
  group gives at most 128 * 8 * g, so g < 2^21 is safe, and the accumulator is reset per group. The
  activation sums are at most 128 * g, the weight sums 8 * g. K is at most 4 times the largest texture
  extent, far below 2^21 on any device with an extent of 65536 or less.
- **Ownership, bounds, races, uniformity**: the rules of item 10. In modules without the Vulkan memory
  model (quantize, pack), shared variables are coherent as GLSL says.
- An invocation that returned while others wait at a barrier is a REJECT; the run goes on without it and
  the rest is reported separately.
- **Subgroups of the linear shader.** The host asks for subgroups of 32 and full ones (WL:59-68), but
  nothing says which invocations form a subgroup or in which order. Each layer runs with three
  numberings: consecutive, interleaved and shuffled. A fault in one of them is a REJECT.
- **What the host leaves open is not assumed.** It asks for no subgroup size for the pack and the quantize
  shader: one that uses subgroups in any way is UNKNOWN. The adapter picks the work-group size of the pack
  shader: one that can see it is UNKNOWN, and invocations past the grid (up to 127 in each direction) must
  do nothing. The shipped shaders use none of this.
- **What the host asks for must fit the module**, else UNKNOWN: work-group size from the constants 0 to 2,
  no more shared memory than the row declares, and only the cooperative matrices the host looks for on the
  device (CF:251-257: 16 x 16 x 16, fp16 to fp32 or int8 to int32).
- **A float step on constants counts only if Vulkan fixes its result.** Constants decide branches and
  addresses, so where a device may get another number than the exact one (a rounded result, a quotient, a
  denormal, a tie, steps that may be rearranged), the answer is UNKNOWN. The table under "Float steps on
  constants" has every operation. Rounding of tensor data stays outside.
- **Integers in 16-bit floats.** A float that is computed from integers and constants alone (zero points, 4-bit
  weights, int8 activations, their sums; scalars and matrices, also read back from shared memory) has a bound
  from the ranges of these integers. If it is fp16 or has RelaxedPrecision and the bound reaches 65520, where fp16 becomes infinite,
  the answer is UNKNOWN. As soon as real data (x, sx, s) goes in there is no bound. Since item 14 a sum or product of
  such data in fp16, other than 4-bit weight times scale, is UNKNOWN too.
- **Undefined by SPIR-V or Vulkan counts as a fault**, also where drivers agree on a result: division by 0,
  the remainder of a negative number, an index outside an array even if nothing is loaded, a clamp
  with its bounds reversed, conversion of an undefined value, misaligned matrix strides.
- **What the shader promises the compiler, and what it leaves to the device, is not assumed** (since 2026-12-28; the
  tool accepted these before). The answer is UNKNOWN for a loop control other than Unroll and DontUnroll (for
  example `DependencyInfinite`), a function control Pure or Const, `Aligned` on an access, a pointer argument that
  may alias, a barrier or a cooperative-matrix instruction that invocations reach on different ways, and a
  work-group size in x that is not a multiple of the subgroup size. `tv spec` and `tv linear` share the code for
  this (`tv/src/rules.rs`, `tv/src/spec/operands.rs`). No shipped shader gets another answer than before.

## Variant by variant

Layers are M x N x K / group. `*`: the kernel was forced; the host gives that layer to another row. The
others are the host's own choice (`plan.txt`: constants and dispatches).

| Kernel | I/O | zero point | Layers | Verdict |
|---|---|---|---|---|
| t128x128k32g24 | texture3d | | 14: M 128, 129, 131, 133, 150, 200, 255, 256, 257, 383, 384; N 128 to 1024; K 32 to 3104; group 32 to 2048 | 14 ACCEPT |
| t256x128k32g18 | texture3d | | 256x1024x4096/32, 129x1152x4128/96, 256x128x32/32*, 257x256x96/32*, 129x128x320/64* | 5 ACCEPT |
| t256x128k32g24 | texture3d | | 256x2048x3072/32, 135x2176x3136/64, 256x128x32/32*, 300x384x96/96*, 511x128x320/64* | 5 ACCEPT |
| t256x128k32g28 | texture3d | | 256x8192x32/32, 129x8192x96/32, 511x8320x128/64, 256x8192x256/128, 256x128x64/32*, 130x256x160/32* | 6 ACCEPT |
| t128x256k32g42 | texture3d | | 128x1024x3072/64, 300x1280x3104/32, 128x256x32/32*, 383x512x96/32* | 4 ACCEPT |
| 8da4w t128x64k32g22 | buffer | int8 | 128x64x128/32, 256x128x256/64, 384x64x384/96, 128x192x256/128, 256x64x1024/256, 128x64x4096/2048 | 6 ACCEPT |
| 8da4w t128x64k32g22 | buffer | inherit | 128x64x128/32, 256x128x256/64, 128x192x256/128, 128x64x320/160, 128x320x1152/32 | 5 ACCEPT |
| 8da4w t128x64k32g22 | texture3d | int8 | as the row above | 5 ACCEPT |
| 8da4w t128x64k32g22 | texture3d | inherit | as buffer, int8 | 6 ACCEPT |

- **M from 20 to 127.** A later version of the host code (75ad216ef7) gives a 4w texture3d layer to
  these kernels from M = 20 on; the frozen version starts at 128. The shaders did not change. M is
  rounded up to 128, so only the two kernels with a 128-row tile can be chosen. Both were forced on
  every M from 20 to 127 (`tv/linear/shapes_partial_m.txt`; N 128 to 1024, K 32 to 1056, group 32 to
  160): 130 layers each, 260 of 260 ACCEPT (`partial_m.txt`). `host.rs`
  keeps the rule of e21d1ed1c7. The later host code itself was not compared line by line.
- These 8da4w layers have K / group a multiple of 4 or 2, so the early return
  does not show. The ten layers of `early_return.txt` have not.
- Every layer ran with the three subgroup numberings.
- **Batch.** The host refuses a batch other than 1 (CF:299). Leading dimensions of 1 give the shader the
  same sizes, so rank 3 and 4 are the same case as rank 2. A batch of 2 is not selected (n6).
- **Group size** must be a multiple of 32 (CF:349). **4w with buffer I/O** has no kernel in this family.

### Where the parameters come from

| Value | Lines |
|---|---|
| kernel row, tile, conditions | CF:175-225, CF:290-353 |
| M rounded up to 128 for 4w with textures | CF:341-346 |
| dispatch of the linear shader | `wmma_linear_gwg` in WL |
| K4 per group, number of groups | QL:495-502 (4w), DA:179-206 (8da4w) |
| weight pack: sizes, dispatch | QL:318-436 |
| quantize shader, local size, dispatch | QD:63-98, QD:179-187; o4w16 for group < 128, else o2w32 |
| weight storage | WL `predicted_q4_weight_storage`: texture2d unless an extent is too large |

All 18 modules of `build/` except the pack shader for a buffer weight are reached by the host's own choice
(`shape_set_covers_every_module`): nine linear, eight quantize, one pack.

## Holes found in the tool

Shaders that got ACCEPT although they are wrong or not decidable. All are in `tv/linear/regress/` (`cases.txt`: the
layer, the answer now and the answer of the earlier version, commit ca0f132) and run in the test
`regressions`: 163 cases, 70 of them holes of that version; the others are neighbours that were right already,
right controls, and the three holes of a later version named below the table.

| Kind | Old reason | Cases | Now |
|---|---|---|---|
| subgroups in the pack or quantize shader (found in review: `sg-pack`) | ran with a made-up subgroup size of 1 | sg-pack, sg-quant, sg-quant-lane | UNKNOWN |
| subgroup id or lane computed from the local id | only consecutive numbering by default | sg-id-of-lid, sg-id-of-lid-8da4w, lane-of-lid | REJECT |
| work-group size not the host's, or seen by the pack shader | not compared | size-pack, size-seen, lid-seen, group-seen | UNKNOWN |
| pack shader does something past its grid | only the size computed here was run | past-grid, past-grid-write | UNKNOWN |
| remainder or rounded quotient of a negative number | computed as in C | smod, srem; sdiv | REJECT; UNKNOWN |
| matrix stride or pointer not aligned, overlapping rows, matrix in divergent control flow | no rule | coop-pointer, coop-stride, coop-overlap, coop-arith; coop-copy | REJECT; UNKNOWN |
| signedness of an integer image not that of the format the host binds (found in review: all four) | both read as signed | unsigned-zero-point, unsigned-zero-point-texture, unsigned-zero-point-quant, unsigned-weight | UNKNOWN |
| matrix sizes or types the host does not look for | not compared | coop-fp16-sum, coop-8-rows, coop-unsigned-sum | UNKNOWN |
| an integer of 65520 or more as a 16-bit float (infinite) | range not checked | half-sum, half-sum-32, half-correction/large | UNKNOWN |
| the same in a float with RelaxedPrecision, and in arithmetic on integers in 16 bits (the first two found in review) | only constants, and only single integers, were looked at | relaxed-correction/large, half-product, half-matrix-product | UNKNOWN |
| constants that are rounded, or leave the range of f64 | taken as exact | round-int, tiny | UNKNOWN |
| a float step on constants whose result Vulkan does not fix (found in review: the first nine, and compare-moved) | only the exact final result was checked | q-fdiv, fdiv, fma, dot, denorm-ubo, d-denorm, denorm-spec, half-denorm, round-tie; chain, fill-sum, zero-sign, zero-sign-pack, infinite; compare-moved, max-moved, float-control | UNKNOWN |
| a constant or an integer that went through a matrix and shared memory (found in review: the first four) | a matrix element read back counted as tensor data: no bound, not a constant | cmat-4096, csc-4096, mat-1024, sc-1024; cmat-f32, csc-f32, csc-4w | UNKNOWN |
| constants of an integer matrix that is converted to a float one | not marked as constants | cmat-int | UNKNOWN |
| the bits of a zero whose sign is open, masked or unpacked and packed again | taken as those of +0 | zero-sign-mask, zero-sign-repack | UNKNOWN |
| a specialization constant set by the host whose type is not 4 bytes wide (found in review) | the low half of the word was used | spec16, spec16n, d-spec16 | UNKNOWN |
| access against a decoration, two variables on one binding, more shared memory than checked, 16-bit integers allowed | ignored | non-writable, non-readable, alias, shared-too-large, relaxed/large | UNKNOWN |

**A hole of commit 1fc8f1e only (found in review).** The version with the correction for elements read back from
shared memory (rows cmat-4096 and following) took such an element for a plain constant if its matrix was not
itself the result of an OpPhi or OpSelect, and did not look further in:

| Kind | Reason | Cases | ca0f132 | 5e90369 | 1fc8f1e | Now |
|---|---|---|---|---|---|---|
| a matrix that is undefined, because the invocations of a subgroup reach its OpPhi from different blocks, stored, loaded and stored again | the constant no longer knew that it may be undefined | phi-twice-matrix, phi-twice-scalar, phi-twice-sum | REJECT | REJECT | **ACCEPT** | REJECT |

They are not among the 70, which the answer of ca0f132 defines. phi-once (stored once) was REJECT in every
version, like the wrong control phi-twice-wrong; the right control phi-twice-control was always ACCEPT. Now an
element is a plain constant only if there is no OpPhi or OpSelect of a matrix at any depth on the way to it. The
other functions that look through such a matrix only check the number and never use it as a value.

**Signedness and width of types at the interface to the host.** The host binds the int8 zero point as
`R8G8B8A8_SINT` and the packed weight as `R32G32B32A32_SINT`. Vulkan (VUID-vkCmdDispatch-format-07753): "the numeric
type of the view's format and the Sampled Type operand of the OpTypeImage must match", and SINT is a
signed integer. The interpreter keeps one type for int and uint, because the instruction says how it
reads the bits. Every place where that type, or the float type, meets the host was looked at once:

| Place | Compared | Result |
|---|---|---|
| sampled type of an image | float, or integer of either sign | **hole**, closed: float or signed, 32 bits wide |
| component type of a cooperative matrix | width, not the sign of int32 | **hole**, closed (coop-unsigned-sum): a uint32 matrix is not the one the host looks for (`kSint32`, CF:254). Signed operand bits on it had hidden this; plain GLSL with uint sums has other operand bits and was UNKNOWN already |
| format of a storage image, texel written | Rgba16f with float, Rgba32i with signed int | right; `spirv-val`, which runs on every module, refuses a fetch result or a texel of another type than the sampled one |
| elements of storage buffers | the width of every load and store; 8- and 16-bit integers and stores of another type are UNKNOWN | right; int and uint are the same bits |
| uniform blocks, push constants | 32-bit words; an fp16 member is UNKNOWN | right, same reason |
| built-in variables | 32-bit integers | right, same reason |
| specialization constants | not compared | **hole**, closed (spec16, spec16n, d-spec16): the host passes 4 bytes, and "size must match the byte size of the constantID" (VUID-VkSpecializationMapEntry-constantID-00776). One of another width that the host sets is UNKNOWN; bool counts as VkBool32; one the host does not set keeps its default |

**Float steps on constants.** A constant can decide a branch, a loop or an address, so it counts only if every
device computes the same number. The rules are those of the Vulkan specification, "Precision and Operation of
SPIR-V Instructions"; "correctly rounded" gives the exact result if the type has it. Every operation of the
interpreter that takes or gives a float constant (`tv/src/linear/floats.rs`, `representable` in `exec.rs`):

| Operation | What Vulkan fixes | On constants |
|---|---|---|
| any step on a denormal operand | it "may be flushed to zero" | UNKNOWN, by the width of the operand; a value from `unpackHalf2x16` by the limit of fp16. Moves, bit casts, loads and stores must not flush and are allowed |
| any step on an infinity or NaN | assumed absent without SignedZeroInfNanPreserve, a mode the tool refuses | UNKNOWN |
| add, subtract, multiply, vector times scalar | correctly rounded | the exact result, UNKNOWN if the type does not have it |
| several of these in a row | without NoContraction they may be rearranged "using any of the mathematical properties", so other numbers are rounded | UNKNOWN; also a sum after a rounding to a whole number (`round(x) + n` is `round(x + n)`), not a factor after one. With NoContraction (`precise`) each step counts as written. |
| a comparison, Min, Max or Clamp of two constants, one of them such a sum or product | `a + b > c` is `a > c - b` in exact arithmetic, so a term or a factor may be moved across it | UNKNOWN, also if every form is exact (float-control). An operand computed with NoContraction, converted, or rounded to a whole number from such an operand is allowed |
| divide | 2.5 ULP | UNKNOWN, also for a whole-numbered quotient and for 0 / x |
| Fma | multiply, then add | the product and the result exact, else UNKNOWN |
| dot product | products and sums, order not stated | every product and every partial sum in any order exact, else UNKNOWN |
| negate, Abs, Min, Max, Clamp, comparisons, IsNan, IsInf | correct result | the exact result |
| Floor, RoundEven | correctly rounded | the exact result |
| Round | the direction of a tie is open | UNKNOWN on a tie, else exact |
| integer to float, float to float, `packHalf2x16` | correctly rounded, direction open | the exact result, UNKNOWN if the type does not have it |
| float to integer | the fraction is dropped | the exact result; out of range UNKNOWN |
| the bits of a zero that a step gave (bit cast, `packHalf2x16`, a matrix stored to an integer array) | its sign is open | kept as the bits of a float: a condition on them is UNKNOWN, and so is an integer step that would leave only such bits |
| matrices with constant elements | as for scalars; the order inside a product is open | two uniform ones as scalars; else UNKNOWN where both operands have such an element. A conversion checks every constant element |
| a matrix element in shared memory | the store and the load move the value | that constant again, if the matrix element is one and no OpPhi or OpSelect of a matrix lies on the way to it, however often it was stored. Where its number is not known (a sum of matrices with constant elements, or a matrix that came through OpPhi or OpSelect and may turn out undefined) it still counts as a constant: a step with a second constant is UNKNOWN, a conversion to fewer bits too unless its number can be checked |

Where only a rearrangement is in doubt, the run goes on as written, because a device may do that too: a fault it
finds is a REJECT, and without one the answer is UNKNOWN.

The same rules hold for `OpSpecConstantOp`. On tensor data nothing changed: rounding there is outside, `1 / sx`
and Round included. No shipped shader becomes UNKNOWN by these rules, on any layer.


The faults that gave wrong ACCEPTs in the sister tools, each tried here:

| Fault | Cases | Earlier version |
|---|---|---|
| a buffer bound or written at an offset | offset-* (6) | REJECT already |
| a work-group size that is not the host's | size-* | **hole** for the pack shader |
| an input buffer that is written | input-* | REJECT, or UNKNOWN for a matrix store |
| a barrier reached in different loop iterations | barrier-iteration, barrier-iteration-quant | REJECT already |
| the subgroup invocation id for the local id | lane-for-lid; the reverse: lane-of-lid | REJECT; **hole** |
| a read out of bounds by few invocations | rare-* (one invocation of one work group) | REJECT, one UNKNOWN |
| a signed remainder of a negative number | smod, srem | **hole** |
| a fault in row zero only | row0-*, col0-weight | REJECT already |

## Wrong shaders (`mutants.txt`)

`tv/linear/mutants.py` edits GLSL or the disassembly and compiles it. Unchanged sources give the
shipped bytes and ACCEPT. **61 of 61 wrong shaders get REJECT with a counterexample.** The ones the
task names:

| Fault | Edits |
|---|---|
| high and low nibble swapped | w-nibble-swap, d-nibble-swap, p-nibble-swap |
| sign extension missing | d-sign-missing, d-sign-half, w-offset-missing, d-offset-missing |
| scale of the neighbour group | w-scale-group-next, d-scale-group, w-scale-stale |
| zero-point correction left out | d-zp-left-out; also d-zp-sign, d-zp-row, d-corr-last-group |
| group sum of the wrong row | q-sum-wrong-row, q-sum-wrong-block |
| partial tile read or written past its end | w-read-past-m, w-write-past-m |
| a barrier dropped | w-barrier-*, d-barrier-*, q-barrier-* (9 edits) |
| a K step left out | w-chunk-left-out, w-slab-left-out, d-slab-left-out, d-prefetch-short, q-pack-k-step |
| an output written twice | w-written-twice, d-out-twice, d-tile-repeat |

Four more get UNKNOWN and are not counted: matrices multiplied as unsigned (d-unsigned-a, d-unsigned-b) and
bytes packed without a mask (q-pack-no-mask), for which the tool has no rule, and fp16 instead of fp32
sums (w-acc-half), a matrix product the host does not look for on this device.

Eight edits are correct shaders and get ACCEPT: the row limit taken from the input,
`memoryBarrierShared()` dropped (`barrier()` alone orders shared memory), the first 8da4w barrier
dropped, tiles in another order, the correction summed backwards, another padding value for N not a
multiple of 8 and the checked loader (never needed here), and a swapped integer addition.

**Random edits (`fuzz.txt`).** 1000 random single edits that `spirv-val` accepts: 640 REJECT, 328 UNKNOWN,
32 ACCEPT. Each ACCEPT was looked at:

- 13 in the pack shader: `|` and `^` on disjoint bits (4); a logical for an arithmetic shift before `& 0xF`
  (2); the loader for N not a multiple of 8, which does not run (7).
- 11 in the quantize shaders: an array longer than needed (5); `|` and `^` on disjoint bits; a logical shift
  of a number that is not negative; the test `m4 >= M4` dropped, which never holds in the host's dispatch
  (seed 586); and seeds 483, 549 and 588, below.
- 8 in the linear shaders: the same shift change (2), an unused padding element at the end of an array
  (2), an offset moved by one with no change after the division (2), two equal indices swapped (1), a
  hint about caching (`Nontemporal`, 1).
- Seeds 483, 549 and 588 are wrong shaders that are right on the layers they ran on (K / group a multiple
  of 4 or 2; M / 4 equal to group / 4). On another layer all three get REJECT (`fuzz_other_layers.txt`).

## Not covered

- **What ACCEPT does not cover.** A wrong shader that is right on every layer it ran on gets ACCEPT. That is so
  for a fault that needs a certain shape, whether by accident (seeds 483, 549 and 588 of the random edits:
  group sums stored with a wrong stride, a missing return when K / group is odd) or because a shader is
  built that way, for example one that tests `input_sizes` for a size outside the set. A fault in a
  single row, tile, subgroup or invocation of a layer that was run is not of this kind: all work groups run
  and every element is compared (`row0-*`, `rare-*`). No attempt was made to close this.
- **Layers not in the set.** ACCEPT holds for one layer. The set is chosen by hand to cross the tile,
  chunk and group borders. The largest are 511x8320x128, 256x1024x4096 and 300x1280x3104.
- The weight as a buffer (`pack_q4_linear_weight_buffer`): used when an extent of the packed weight is
  over the texture limit. The family has no kernel for it, so the host falls back.
- The older kernels the host falls back to, and the gemv kernels.
- Rounding and range of real data: the fp16 product of weight and scale (it may overflow for large scales), the
  conversion of the int32 sums to float, the division and rounding inside the quantize shader, ties, and
  float to int conversion of values out of range. Float steps on data are exact here also where their
  result is turned back into an integer.
- Rows of other device families in the `CoopmatFamily` tables.
- The exporter: that the scales and weight sums it writes are the ones the definition means.

## Trusted

- The interpreter `tv/src/linear/exec.rs`, `val.rs` and `floats.rs`. It is a second version of item 10's with the
  same rules, brought up to topic/item10 eebb3ce, so a mistake in those rules would be in both. It accepted
  70 of the shaders above wrongly, and three more for one version, so more such holes may be left. The wrong
  shaders, the random edits and `words_agree_with_numbers` are the evidence for it.
- The transcription of the host code in `host.rs`.
- The device: subgroup size 32 and full subgroups for the linear shaders, and the cooperative-matrix shapes
  it reports. (`recommended_lwg_nthreads` = 64, `vk_api/Adapter.h:573`, gives the work-group size the pack
  shader runs with here; the answer does not depend on it.)
- `x * (1 / sx)` standing for `x / sx`, and the driver compiling the SPIR-V as written.
- glslc, spirv-as and spirv-dis for the wrong shaders only.
