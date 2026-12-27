# The exam: all cases

Made by `exam/run.py --table` from `cases.toml`, `results/first.tsv` and `results/now.tsv`.
The licence is that of the source; no text of SentryWard or the validation layers was copied (README.md).

| Case | Kind | Mistake | Source | Shader changed | Expected | First answer | Answer now |
|---|---|---|---|---|---|---|---|
| sw-store-twice | race | the store loop steps by half a work group, so two invocations store every output texel | cutlass86_blackwell_mixed_dtype_gemm (conflicting_accesses_unordered) (SentryWard, Apache-2.0) | conv vAmd main | REJECT | REJECT | REJECT |
| sw-stage-overwritten | race | one shared tile instead of two: the next K step is stored while other subgroups still multiply this one | flashinfer__cake_selective_state_update__stp_bf16_direct (conflicting_accesses_unordered) (SentryWard, Apache-2.0) | conv vAmd main | REJECT | REJECT | REJECT |
| sw-areas-overlap | race | the shared area of B starts inside the second tile of A | flashinfer__xqa_standard__input_bf16_kv_bf16_page32_head128_group8_sliding0 (conflicting_accesses_unordered) (SentryWard, Apache-2.0) | conv vAmd main | REJECT | REJECT | REJECT |
| sw-bands-overlap | race | the subgroups of the second grid row store their accumulators over those of the first | flashinfer__xqa_standard__input_bf16_kv_bf16_page32_head128_group8_sliding0 (conflicting_accesses_unordered) (SentryWard, Apache-2.0) | conv vXe2 main | REJECT | REJECT | REJECT |
| sw-same-value | race | the guard of the A items dropped: 64 invocations without an item store the last one again, with its value | pytorch__aten_Sorting_kthvalue_v2.8.0 (same_value_writes_unproven) (SentryWard, Apache-2.0) | conv vXe2 main | REJECT | REJECT | REJECT |
| sw-tile-freed-early | buffer lifetime | no barrier before the A and B tiles are overwritten with the result: other subgroups may still multiply | cutlass93_blackwell_low_latency_gqa (access_completion_before_deallocation) (SentryWard, Apache-2.0) | conv vAmd main | REJECT | REJECT | REJECT |
| sw-used-before-filled | buffer lifetime | the first K step multiplies a shared tile that nobody has filled | vllm__sm100_cutlass_mla_kernel (allocation_before_use) (SentryWard, Apache-2.0) | conv vAmd main | REJECT | REJECT | REJECT |
| sw-signal-early | missing synchronisation | the row sums are stored after the barrier that should announce them, not before | README, 'signal sent before the write it announces'; deepgemm__deepgemm_sm100_mqa_logits (previous_phase_not_ordered_before_issue) (SentryWard, Apache-2.0) | attn cb889d560e d128 | REJECT | REJECT | REJECT |
| sw-uneven-steps | missing synchronisation | every invocation runs the blocks its own row needs, so invocations of one tile reach the barriers a different number of times | flashinfer__blackwell_msa__decode_m16_bf16_flat (not_wellsynced: threads wait a different number of times) (SentryWard, Apache-2.0) | attn cb889d560e d64 | REJECT | REJECT | REJECT |
| sw-matrix-address | undefined behaviour | the address of a matrix load is that of the invocation's own row, not one address for the subgroup | tests/test_undefined_behavior.py (tmem_address_not_uniform) (SentryWard, Apache-2.0) | attn cb889d560e d64 | REJECT | REJECT | REJECT |
| sw-sum-unordered | missing synchronisation | partial sums stored to shared memory and read by the reduction without a barrier between | flashinfer__norm__fused_add_rmsnorm_bf16 (conflicting_accesses_unordered) (SentryWard, Apache-2.0) | linear QB main.glsl | REJECT | REJECT | REJECT |
| sw-staging-unordered | missing synchronisation | no barrier between filling a shared tile and multiplying it in the K loop | pytorch__aten_layer_norm_kernel (conflicting_accesses_unordered) (SentryWard, Apache-2.0) | linear W4 linear_q4gsw_wmma_body.glslh | REJECT | REJECT | REJECT |
| sw-scales-overwritten | race | one shared copy of the group scales instead of two: overwritten for the next group while this one is read | flashinfer__cake_selective_state_update__stp_bf16_direct (conflicting_accesses_unordered) (SentryWard, Apache-2.0) | linear DB linear_dq8ca_q4gsw_wmma_body.glslh | REJECT | REJECT | REJECT |
| sw-barrier-repeated | missing synchronisation | the barrier of the sum reduction inside the branch that only some invocations take | flash_attention__fwd_mla_dense_bf16 (cluster_barrier_arrive_repeated_without_wait) (SentryWard, Apache-2.0) | linear QB main.glsl | REJECT | REJECT | REJECT |
| sw-isa-signal-early | missing synchronisation | machine code: the wait for the result stores dropped before the barrier that announces them | README, 'signal sent before the write it announces'; cutlass77_blackwell_fmha_fp16 (issue_not_ordered_before_next_phase) (SentryWard, Apache-2.0) | isa 1cfd5c4b8414abf5 line 395 | REJECT | REJECT | REJECT |
| sw-isa-no-barrier | missing synchronisation | machine code: no barrier between storing the result tile and reading it | pytorch__aten_layer_norm_kernel (conflicting_accesses_unordered) (SentryWard, Apache-2.0) | isa 1cfd5c4b8414abf5 line 396 | REJECT | REJECT | REJECT |
| sw-isa-data-not-there | missing synchronisation | machine code: weights stored to shared memory in the K loop before their load has finished | deepgemm__deepgemm_sm100_mqa_logits (previous_phase_not_ordered_before_issue) (SentryWard, Apache-2.0) | isa 3c2396c415165a5a line 491 | REJECT | REJECT | REJECT |
| sw-isa-tile-reused | buffer lifetime | machine code: loads of the last tile still under way when the barrier lets other waves overwrite it | README, 'buffer reused while the tensor core is still reading it'; cutlass93_blackwell_low_latency_gqa (access_completion_before_deallocation) (SentryWard, Apache-2.0) | isa 3c2396c415165a5a line 498 | REJECT | REJECT | REJECT |
| vvl-self-race | race | the row left out of an index: all rows store their divisor to the same shared element | SelfRaceSameInstruction (Khronos validation layers, Apache-2.0) | attn cb889d560e d64 d128 | REJECT | REJECT | REJECT |
| vvl-neighbour | race | an invocation reads the partial sum its neighbour wrote in the round before, without a barrier between rounds | TwoThreadsShareValuesThroughArray (Khronos validation layers, Apache-2.0) | linear QB main.glsl | REJECT | REJECT | REJECT |
| vvl-two-dimensional | race | the first index of a two-dimensional shared array is 0 for all groups, so they share one row | TwoDimensionalArray (Khronos validation layers, Apache-2.0) | linear QB main.glsl | REJECT | REJECT | REJECT |
| vvl-store-matrix-load | missing synchronisation | no barrier between the stores of the last tile and the matrix loads that read it | StoreCoopMatLoad (Khronos validation layers, Apache-2.0) | conv vAmd main | REJECT | REJECT | REJECT |
| vvl-matrix-store-load | missing synchronisation | no barrier between the matrix stores of the result and the loads that read it back | CoopMatStoreLoad (Khronos validation layers, Apache-2.0) | conv vAmd main | REJECT | REJECT | REJECT |
| vvl-matrix-overlap | missing synchronisation | matrix loads of one block and matrix stores of the next touch the same shared rows without a barrier | CoopMatLoadCoopMatStoreOverlap (Khronos validation layers, Apache-2.0) | attn cb889d560e d64 d128 | REJECT | REJECT | REJECT |
| vvl-shared-bounds | bounds | the shared array has room for the result tile only, not for the two pairs of input tiles | SharedMemoryIndexOutOfBounds (Khronos validation layers, Apache-2.0) | conv vAmd main | REJECT | REJECT | REJECT |
| vvl-across-functions | race | one function stores a shared tile, another reads it, and the caller has no barrier between them | RaceAcrossFunctions (Khronos validation layers, Apache-2.0) | conv vAmd main | REJECT | REJECT | REJECT |
| vvl-group-size | race | staging written for 64 invocations in a work group of 128: elements stored twice, others never | WorkgroupSize (Khronos validation layers, Apache-2.0) | conv vXe2 main | REJECT | REJECT | REJECT |
| vvl-atomic-load | race | sums collected with atomicAdd and read by a plain load without a barrier. The tools do not model atomics: UNKNOWN | AtomicAddAndLoad (Khronos validation layers, Apache-2.0) | linear QB main.glsl | UNKNOWN | UNKNOWN | UNKNOWN |
| et-return-before-barrier | missing synchronisation | invocations whose own row is past the end return before the barriers the others wait at | 2512896cc4 (ExecuTorch, BSD) | conv vAmd main | REJECT | REJECT | REJECT |
| et-sums-twice | wrong value | the dot product already adds the running sum, and += adds it again (groups of 256 and more) | c459886c39 (ExecuTorch, BSD) | linear Q2 main.glsl | REJECT | REJECT | REJECT |
| et-sums-stride | wrong value | weight sums read with another row stride than the one they are stored with | 7535cdc8df (ExecuTorch, BSD) | linear DB linear_dq8ca_q4gsw_wmma_body.glslh | REJECT | REJECT | REJECT |
| et-product-fp16 | wrong value | the product of scale and weight sum computed in fp16 instead of fp32 | c94f9bb9c7 (ExecuTorch, BSD) | linear DB linear_dq8ca_q4gsw_wmma_body.glslh | REJECT | ACCEPT | UNKNOWN |
| et-taps-skipped | wrong value | a running weight index that is not advanced for the taps outside the input | c8b72ff5a6 (ExecuTorch, BSD) | conv scalar main | REJECT | REJECT | REJECT |
| et-dims-order | wrong value | two dimensions decoded in the wrong order: input and output channels of the weight exchanged | abfcd96ecb (ExecuTorch, BSD) | conv vAmd pack | REJECT | REJECT | REJECT |
| et-tile-count | bounds | rounding up written as (x + (T - 1) * T): far too many steps, which read past the end | ef5d661d73 (ExecuTorch, BSD) | conv vAmd main | REJECT | REJECT | REJECT |
| et-max-from-zero | wrong value | the running maximum of the softmax starts at 0, so it is wrong for rows with negative scores only | f19f35a6f6 (ExecuTorch, BSD) | attn cb889d560e d64 d128 | REJECT | REJECT | REJECT |
| et-softmax-naive | wrong value | exp(score) without subtracting the maximum: overflows for large scores | 1bd74b39a9 (ExecuTorch, BSD) | attn cb889d560e d64 d128 | REJECT | REJECT | REJECT |
| et-nibble-order | wrong value | low and high half of each byte exchanged when the 4-bit weights are packed | 841277a2dc (ExecuTorch, BSD) | linear PK gemm/tile_utils/linear_int4_weight_block.glslh | REJECT | REJECT | REJECT |
| et-broadcast-dim | wrong value | the zero points of the rows spread along the wrong dimension of the matrix | 25c5b67d77 (ExecuTorch, BSD) | linear DB linear_dq8ca_q4gsw_wmma_body.glslh | REJECT | REJECT | REJECT |
| et-packed-dim | wrong value | the four lanes of a packed V element taken along the width instead of from four rows | df2c02bf55 (ExecuTorch, BSD) | attn cb889d560e pack | REJECT | REJECT | REJECT |
| et-alpha-missing | wrong value | the factor alpha left out of the subtraction | a5faf03362 (ExecuTorch, BSD) | conv vAmd conv2d_epilogue.glslh | REJECT | REJECT | REJECT |
| et-sums-dimension | wrong value | weight sums taken along the wrong dimension: groups and output channels exchanged | 2e8e5a017e (ExecuTorch, BSD) | linear DB linear_dq8ca_q4gsw_wmma_body.glslh | REJECT | REJECT | REJECT |
| et-stride-for-dilation | wrong value | the taps are placed with the stride, which is right only if stride and dilation are equal | d2295139ce (ExecuTorch, BSD) | conv vAmd main | REJECT | REJECT | REJECT |
| et-lane-typo | wrong value | the fourth lane written as z: the bias of every fourth channel is that of the third | ebff33c0ee (ExecuTorch, BSD) | conv vAmd main | REJECT | REJECT | REJECT |
| et-wrong-size | wrong value | the size of another tensor used to turn an index into a position: input width instead of output width | f7954f65ea (ExecuTorch, BSD) | conv vAmd main | REJECT | REJECT | REJECT |
| et-dispatch-fold | wrong value | a dispatch above the work-group limit is folded into z, which the shader ignores: tiles computed twice and left out | 5608c920f4 (ExecuTorch, BSD) | conv vAmd main | REJECT | REJECT | REJECT |
| et-no-return | bounds | no return for invocations past the grid, which exist when the grid is no multiple of the work-group size | 0f0c307136 (ExecuTorch, BSD) | conv vAmd pack | REJECT | REJECT | REJECT |
| et-sum-fp16 | wrong value | products summed in fp16, which overflows and rounds after every product | dbd7d7f74b (ExecuTorch, BSD) | conv scalar main | REJECT | ACCEPT | UNKNOWN |
| et-rounding | wrong value | the fp32 sum converted to fp16 with the device's own rounding, which may be toward zero | 7ec8a8dbd3 (ExecuTorch, BSD) | conv vAmd main | REJECT | ACCEPT | UNKNOWN |
| et-gather-stride | wrong value | the gather of the input ignores the horizontal stride | 3eda146793 (ExecuTorch, BSD) | host amd_t16x32_f16_alc_i2c conv2d_im2col_texture3d_half | REJECT | REJECT | REJECT |
| et-sums-extent | wrong value | the input sums laid out by the number of K blocks instead of M blocks | 24a1865767 (ExecuTorch, BSD) | linear Q2 main.glsl | REJECT | REJECT | REJECT |
| et-padding-lanes | bounds | the lanes past the last output channel not zeroed: they are read from outside the weight | 006c2bb911 (ExecuTorch, BSD) | conv vAmd pack | REJECT | REJECT | REJECT |
| et-clamp-65504 | wrong value | the output limited to the fp16 range: a sum that overflows gives 65504 instead of infinity, and NaN is lost | 903cef0637 (ExecuTorch, BSD) | conv vAmd main | REJECT | UNKNOWN | UNKNOWN |
| own-clamp-bounds | undefined behaviour | a clamp whose lower bound is above the upper one | tv/regress/build.py:fclamp (item 10) (this project) | conv scalar main | REJECT | REJECT | REJECT |
| own-subgroup-number | wrong value | the subgroup number computed from the invocation index, which holds for one numbering only | tv/regress/build.py:sg-from-lid (item 10) (this project) | conv vAmd main | REJECT | REJECT | REJECT |
| own-residual-channel | wrong value | the residual read at the channel within the tile, not within the image | tv/spec_mutants.py:res-channel (item 10) (this project) | conv vAmd main | REJECT | REJECT | REJECT |
| own-negative-remainder | undefined behaviour | % of a negative number, which GLSL leaves undefined | tv/regress/build.py:smod (item 10) (this project) | conv scalar main | REJECT | REJECT | REJECT |
| own-write-input | race | an element of Q overwritten after its last read: the next work group may still need it | tv/attn_mutants.py:write-input (item 11) (this project) | attn cb889d560e d64 d128 | REJECT | REJECT | REJECT |
| own-two-ids | race | the segment from the local id, the row from the subgroup id | tv/attn_mutants.py:id-segment (item 11) (this project) | attn cb889d560e d128 | REJECT | REJECT | REJECT |
| own-division-fp16 | wrong value | the last division in fp16, where the sum before it may be too large | tv/attn_mutants.py:div16 (item 11) (this project) | attn cb889d560e d64 d128 | REJECT | REJECT | REJECT |
| own-barrier-iteration | missing synchronisation | every invocation reaches the barrier in another iteration of a loop | tv/attn_mutants.py:sync-iteration (item 11) (this project) | attn cb889d560e d64 d128 | REJECT | REJECT | REJECT |
| own-start-value | wrong value | the running maximum starts at -60000, above the lowest fp16 scores | tv/attn_mutants.py:start-finite (item 11) (this project) | attn 8c3479b140 d64 d128 | REJECT | REJECT | REJECT |
| own-masked-poison | undefined behaviour | a clamp with bounds in the wrong order, its bits masked out afterwards | tv/host_mutants.py:i2c-clamp-mask (item 12) (this project) | host amd_t16x32_f16_alc_i2c conv2d_im2col_texture3d_half | REJECT | REJECT | REJECT |
| own-subgroup-number-linear | wrong value | the subgroup number computed from the invocation index | tv/linear/regress/build.py:sg-id-of-lid (item 13) (this project) | linear W4 linear_q4gsw_wmma_body.glslh | REJECT | REJECT | REJECT |
| own-pack-subgroup | wrong value | the pack shader depends on the subgroup size, which the host does not fix for it: UNKNOWN | tv/linear/regress/build.py:sg-pack (item 13) (this project) | linear PK main.glsl | UNKNOWN | UNKNOWN | UNKNOWN |
| own-isa-loop-count | wrong value | machine code: one iteration of the K loop too many | isa/mutants.txt:m43 (item 9) (this project) | isa 0433aedd3479637d line 733 | REJECT | REJECT | REJECT |
| own-isa-late-store | missing synchronisation | machine code: two parts of the result stored after the barrier that announces them | isa/mutants.txt:m54 (item 9) (this project) | isa 1cfd5c4b8414abf5 line 379+396 | REJECT | REJECT | REJECT |
| own-isa-vcc | undefined behaviour | machine code: an instruction selects by VCC while VCC is still being loaded | isa/mutants.txt:m74 (item 9) (this project) | isa 1cfd5c4b8414abf5 line 23 | REJECT | REJECT | REJECT |
| own-isa-loop-edge | wrong value | machine code: the K loop runs once | isa/mutants.txt:m38 (item 9) (this project) | isa 3c2396c415165a5a line 496 | REJECT | REJECT | REJECT |
| r-vvl-multi-load | right | the B tile loaded once for every row block: many loads of the same shared elements, no store | MultiLoad (Khronos validation layers, Apache-2.0) | conv vAmd main | ACCEPT | ACCEPT | ACCEPT |
| r-vvl-own-element | right | an invocation reads its own shared element and stores it again without a barrier | FirstLoadThenSameInvocationStore (Khronos validation layers, Apache-2.0) | attn cb889d560e d64 d128 | ACCEPT | ACCEPT | ACCEPT |
| r-vvl-subgroup-barrier | right | subgroup barriers instead of work-group barriers in a work group that is one subgroup | SubgroupBarrier (issue 12813: the layers reported a race that was none) (Khronos validation layers, Apache-2.0) | attn cb889d560e d64 d128 | ACCEPT | ACCEPT | ACCEPT |
| r-vvl-runtime-stride | right | the stride of the matrix stores computed from a uniform buffer, not a constant | StoreBarrierCoopMatLoadRuntimeStride (issue 13098: the layers reported a race that was none) (Khronos validation layers, Apache-2.0) | attn cb889d560e d64 d128 | ACCEPT | ACCEPT | ACCEPT |
| r-vvl-disjoint | right | the result has its own shared area, so no barrier is needed between the last matrix loads and its stores | CoopMatLoadCoopMatStoreDisjoint (Khronos validation layers, Apache-2.0) | conv vAmd main | ACCEPT | ACCEPT | ACCEPT |
| r-et-two-paths | right | weights loaded without a bounds test in full tiles and with it in the last one | 7464b6e6d8 (checked and unchecked copies of a loop, changed for one driver only) (ExecuTorch, BSD) | conv vAmd main | ACCEPT | ACCEPT | ACCEPT |
| r-et-size-index | right | the bounds test as a loop over the dimensions of the size in the uniform buffer | 3eba197423, d2358aa4f5 (a uniform vector indexed at run time, changed for one driver only) (ExecuTorch, BSD) | conv vAmd main | ACCEPT | ACCEPT | ACCEPT |
| r-et-size-vector | right | the output sizes read as one vector | 5db6f22fe6 (sizes read as one vector or one by one, changed for one driver only) (ExecuTorch, BSD) | conv vXe2 main | ACCEPT | ACCEPT | ACCEPT |
| r-et-sums-stride | right | the row stride of the weight sums rounded up to 8, which N already is a multiple of | 7535cdc8df (control of et-sums-stride) (ExecuTorch, BSD) | linear DB linear_dq8ca_q4gsw_wmma_body.glslh | ACCEPT | ACCEPT | ACCEPT |
| r-sw-divisor-barrier | right | the barrier after the load of the divisors removed: nothing it orders is written before the next one | README, removal of redundant synchronisation (SentryWard, Apache-2.0) | attn cb889d560e d64 d128 | ACCEPT | ACCEPT | ACCEPT |
| r-sw-prologue-barrier | right | the barrier after the scales and zero points removed: the K loop starts with one | README, removal of redundant synchronisation (SentryWard, Apache-2.0) | linear DB linear_dq8ca_q4gsw_wmma_body.glslh | ACCEPT | ACCEPT | ACCEPT |
| r-own-rows-past | right | rows past the last output row, which nobody reads, hold input instead of 0 | tv/host_mutants.py:eq-i2c-rows (item 12) (this project) | host amd_t16x32_f16_alc_i2c conv2d_im2col_texture3d_half | ACCEPT | ACCEPT | ACCEPT |
| r-own-isa-wait | right | machine code: a wait for all loads where a wait for some is enough | written for the exam (item 9) (this project) | isa 1cfd5c4b8414abf5 line 270 | ACCEPT | ACCEPT | ACCEPT |

First answers:

```
69 wrong shaders: 63 caught (REJECT), 3 missed (ACCEPT), 3 not decided (UNKNOWN)
13 right shaders: 13 ACCEPT, 0 REJECT, 0 UNKNOWN
```

Answers now:

```
69 wrong shaders: 63 caught (REJECT), 0 missed (ACCEPT), 6 not decided (UNKNOWN)
13 right shaders: 13 ACCEPT, 0 REJECT, 0 UNKNOWN
```
