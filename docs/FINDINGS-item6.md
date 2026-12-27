# Item 6: are the host checks of the conv2d coopmat path sound for the proofs?

Written 2026-12-15. Sources: `ref/a6ac00794b/Conv2dWmma.cpp` (D:line),
`Conv2dWmmaFamily.cpp` / `.h` (F:line, header lines marked F.h:), the shader (G:line), the
pack shader (P:line). Lean: `lean/WmmaVerify/Host.lean`, `lean/WmmaVerify/Resize.lean`.

## Result in short

- **Build time: sound.** For a graph satisfying four stated environment assumptions (E1-E4),
  if `conv2d_wmma_shape` returns a shape and `conv2d_wmma_variant_fits` accepts one of the
  three variants, then `add_conv2d_wmma_node` does not throw in a `safe_downcast`, the shape the
  shader reads satisfies `Shape.Ok` and `VOk`, and the arguments of both dispatches are the
  `packedK4` / `wgCount` the proofs use (`Host.host_sound`). No int64 operation on the way
  wraps. Every `Shape.Ok` / `VOk` field follows from a host check except four that come from
  E1/E2 (input extents). No field is a harmful build-time hole; `inW_pos` / `inH_pos` are
  accepted-but-benign (`ceE2`: kind (b) by the task's definition, with no harmful consequence).
- **E4 is load-bearing.** Without a bound on the weight's element count, `kernel_h * kernel_w *
  C4` (F:172-173) can wrap int64 to 0 and the host accepts a shape that violates
  `VOk.packed_le` (`ceE4`, weight 4 x 64 x 2^30 x 2^30, which cannot exist in memory).
- **E4 does not cover an empty weight.** With weight[0] = 0, E4 holds for any other weight
  sizes, and `select_conv2d_wmma_variant` evaluates `K() = in_channels * kernel_h * kernel_w`
  (F.h:99, F:99) before `variant_fits` rejects out_channels < 1: weight 0 x 4 x 2^31 x 2^31
  overflows int64 there (UB; `ceK`). Nothing is accepted, so this is UB on a rejected path,
  like `ceE3`, not a hole in `host_sound`.
- **Dynamic shapes: sound, because the framework rejects the resizes that would break it
  (read 2026-12-26).** The node itself does not re-run its build-time checks, but ExecuTorch, outside
  `ref/`, refuses a new output that does not fit the allocated texture or has an extent below 1
  (section 5, "What the framework rejects"). So the counterexamples `ce1`-`ce5` below cannot be
  reached through a graph; they show what the kernel relies on, not an open defect.
- **What the kernel relies on.** After `resize_conv2d_wmma_node`, `VOk` and the 14
  `Shape.Ok` fields about weight, stride, padding and dilation are preserved by construction,
  the four input-extent fields hold for the new input under E1/E2, and the other four (out_pixels >= 1,
  out_pixels <= INT32_MAX, the two D:124-131 position bounds) hold again iff re-checked
  (`resize_ok_iff`), and each can be broken by a resize that grows or shrinks the output
  (`ce1`-`ce4`, `ce5`). If the output never grows beyond the build-time extents (enforced by
  `virtual_resize`, outside `ref/`) and stays >= 1 (enforced by `calc_out_size`), everything is preserved,
  including the dispatch limits of F:235-238 (`resize_sound`). Consequences of the breaking
  resizes: no wrong output for the int32 tap bound (`mask_wide`). For out_pixels M in
  (INT32_MAX, 2^32) the uint32 output stage is exactly the unbounded `storeAt` (each texel
  stored once, nothing outside the output) as long as the y / z split's padded tile range
  z * y is at most 2^27 (`storeAtU_eq`, `storeAtU_once`); at maxComputeWorkGroupCount[1] =
  65535 that is M <= 4294901760 = 65536 * 65535 (`wrap_iff_M`). Above it, tile_m * WG_TILE_M
  wraps uint32 in padding work groups past the last tile; they do not return and store tiles
  0 .. 63486 a second time (`ce5`, output 65408 x 65664, a valid dispatch; the duplicate
  stores carry the same values, so this breaks "each texel stored once", not the values). (Corrected 2026-12-15: the first
  version of this file said nothing wraps up to M = 2^32 - 32.) Unwritten output when W*H
  wraps uint32 (65536 x 65536); an invalid dispatch for z > maxComputeWorkGroupCount[2]
  (needs more than 2^37 pixels) or a negative output size. All of the harmful ones need output extents of
  2^16 or more, or an input narrower than the kernel.

## 1. Transcription coverage

| C++ | Lines | Lean (`Host.lean` unless noted) | Notes |
|---|---|---|---|
| `int_pair` | D:56-68 | `intPair` | size check + `.at` as a pattern match on `[a, b]` |
| `conv2d_wmma_shape` | D:72-143 | `conv2dWmmaShape` | every test of D:80-131 in order; graph queries are fields of `Graph` |
| D:124-131 loop body | D:125-130 | `tapBad` | the loop over d = 0, 1 is `List.any` over (kh, outH, stride[0], dilation[0]), (kw, outW, stride[1], dilation[1]) |
| `Conv2dWmmaShape`, K/N/M/pointwise | F.h:88-110 | `HShape`, `ruleMatches` (Resize.lean) | |
| `Conv2dWmmaVariant`, `wg_size`, `shared_bytes` | F.h:61-80, F:144-154 | `HVariant`, `.wgSize`, `.sharedBytes` | uint32 arithmetic mod 2^32 |
| variant table | F:53-60 | `hostVariants` | `hostVariants_eq`: the same three variants as `variants` (yaml); `sharedBytes_eq`: wg_size and shared_bytes equal the shader's |
| `has_fp16_shape`, `subgroup_size_available` | F:18-42 | `hasFp16Shape`, `subgroupSizeAvailable` | `CoopmatDeviceKey` fields as a `Device` record |
| `conv2d_wmma_packed_k4` | F:169-176 | `packedK4H` | int64 with wrap; `tile_k / 4` uint32 |
| `conv2d_wmma_wg_count` | F:178-193 | `wgCountH` | int64 with wrap, `static_cast<uint32_t>` as mod 2^32 |
| `conv2d_wmma_variant_fits` | F:195-239 | `variantFits` | all checks incl. device/limits (H8), buffer bytes (uint64 product), prepack counts |
| `rule_matches`, `amd_rules`, `select_conv2d_wmma_variant` | F:70-104, F:256-272 | `ruleMatches`, `amdRules`, `selectVariant` (Resize.lean) | used only to show the counterexamples are selected; not part of acceptance in the theorem |
| `prepack_conv2d_wmma_weight` | D:229-264 | `launch` (packDims0, packDims1, packGrid) | `safe_downcast` as `i32?` / `u32?` (none = throw) |
| `add_conv2d_wmma_node` | D:281-362 | `launch` (push, spec, UBOs) | push `stride_padding` D:314-318; spec D:324-333 |
| `pick_conv2d_wmma_gwg` | D:156-174 | `launch` (grid, wgCount), `relaunch` (Resize.lean) | size_at(-3) = C, size_at(-2) * size_at(-1) = H * W; x * wg_size in uint32 |
| `resize_conv2d_wmma_node` | D:189-225 | `resizeOut` (Resize.lean) | VK_CHECK D:204-207 as `none`; `calc_out_sizes_hw` as `calcOut` (outside `ref/`) |
| shader output stage in uint32 | G:441-453, G:420-422 | `storeAtU` (Resize.lean) | every `uint` operation mod 2^32 (`u32m`); `Wmma.storeAt` is its unbounded model (`storeAtU_eq`) |
| shader reading | G:101-104, G:117-121, G:265, G:300, G:441-444 | `Launch.shape` | `uint(int)` as `toU`; spec order after the 5 epilogue constants |

Not transcribed: `conv2d_wmma_family` (vendor / driver IDs; the theorem takes any `Device`),
`try_add_conv2d_wmma_node`'s Winograd routing (D:381-398, outside `ref/`), the epilogue and bias
prepack, `max_workgroup_subgroups` (D:27-40, a value in `Limits`).

Arithmetic model: int64 operations wrap (`w64`, the semantics of -fwrapv; in ISO C++ an overflow
is undefined behaviour). `host_sound` proves that every int64 operation it depends on stays in
range under E1-E4 (`tapBad_eq` for D:125-127, `mul_pix` for D:138, `packedK4H_eq` for F:172-175,
`divUp_eq` / `wgCountH_eq` for F:183-187, `hn4` / `hlim` for F:225-227), so the wrap model and
the mathematical value agree on every accepted path. The two places evaluated only after a
short-circuit (D:127 after D:126, the F:228 product after F:227) do not overflow on the path
that evaluates them either (`tapBad_eq`, `a5`; F:228 after F:227 is <= 2^27). `/` and `%`
truncate (`Int.tdiv`, `Int.tmod`). One int64 product lies outside the theorem: `K()` of
`rule_matches` (F.h:99), evaluated by rule selection before `variant_fits`; under E4 it does
not overflow when weight[0] >= 1 (it is a factor of the weight's element count), but it can
when weight[0] = 0 (`ceK`; modelled with wrap in `ruleMatches`).

Trust points (ExecuTorch code outside `ref/`, not verified): `graph.sizes_ubo(t)` holds the
sizes as int32 in WHCN order; `utils::div_up_4(x) = (x + 3) / 4`;
`append_conv2d_epilogue_spec_vars` appends exactly the five epilogue constants the shader
declares first (G:112-116); `kTiledWorkGrid` divides the x extent by the local size (D:154-155);
`limits.max_wg_count[1]` and `max_compute_workgroup_count()[1]` are the same value (D:44-49,
D:168); `calc_out_sizes_hw`; `virtual_resize`. D:50 stores `adapter->max_buffer_numel()` in a
field documented as maxStorageBufferRange in bytes (F.h:119); which unit the adapter returns is
not in `ref/` (it affects only the F:228 buffer check, not `Shape.Ok` / `VOk`).

## 2. Environment assumptions (`Host.Env`)

| | Assumption | Used for | Where it comes from |
|---|---|---|---|
| E1 | every input and output size in [0, INT32_MAX] | `inW_lt`, `inH_lt`; no overflow in D:127, D:138; `toU` of the UBOs is the size | the sizes UBOs are `ivec4`; a texture extent is <= maxImageDimension3D (outside `ref/`) |
| E2 | input H, W >= 1 | `inW_pos`, `inH_pos` | an assumption on ExecuTorch tensors (outside `ref/`, unverified). Nothing in `ref/` rejects a 0 input extent: `ceE2` (input 1x128x12x0, padding (0, 1)) is accepted with inW = 0. The Vulkan rule "image extents >= 1" bounds the image, not the sizes UBO, so it does not give E2. Without E2 nothing goes wrong: every tap is masked, the output is the bias (the conv2d of an empty input), and the masked fetch reads texel (0, 0, c4) of whatever image is bound |
| E3 | every weight size in [0, 2^32) | no int64 overflow in D:125 | none in `ref/`; `ceE3`: weight 2 x 1 x 2^33 x 1 with dilation (INT32_MAX, 1), input 1 x 1 x 1 x 1, output 1 x 2 x 1 x 1: D:125 overflows (UB) and, wrapped, passes the D:124-131 test, so the shape is `some`; F:227 rejects it for every variant (decided), so this is UB, not acceptance |
| E4 | weight numel <= 2^62 | no int64 overflow in F:172-173 | the weight is serialized fp16 data (2^62 elements = 2^63 bytes); `ceE4` shows it is needed. It says nothing when weight[0] = 0 (0 elements): `ceK` (weight 0 x 4 x 2^31 x 2^31, input 1 x 4 x 1 x 1, output 1 x 0 x 1 x 1) satisfies E1-E4, the shape is `some`, and `K()` = 2^64 overflows in the kOther rules of `rule_matches` (UB); `variant_fits` then rejects every variant (F:215), so this is UB, not acceptance |

## 3. The theorem

```lean
theorem host_sound (g : Graph) (d : Device) (lim : Limits) (v : HVariant)
    (hv : v ∈ hostVariants) (E : Env g) (hY : lim.maxWgCount.2.1 ≤ U32max) (sh : HShape)
    (hs : conv2dWmmaShape g = some sh) (hf : variantFits d lim sh v = true) :
    ∃ l, launch g v lim.maxWgCount.2.1 = some l ∧ Corresponds g v lim.maxWgCount.2.1 l ∧
      l.shape.Ok ∧ VOk v.toVariant l.shape
```

`#print axioms Wmma.Host.host_sound`:
```
'Wmma.Host.host_sound' depends on axioms: [propext, Classical.choice, Quot.sound]
```
The resize results and counterexamples print the same: `resize_sound`, `storeAtU_once`,
`wrap_iff_M`, `ce1`-`ce5`, `ce2b`, `ceE2`, `ceE3`, `ceE4`, `ceK` each depend on
`[propext, Classical.choice, Quot.sound]`; `resize_ok_iff` on no axioms
(section 8; re-checked 2026-12-15 after a clean `lake clean && lake build`).
No `sorry`, no `axiom` (Host.lean and Resize.lean). `Shape.Ok` and `VOk` are the hypotheses
of `wg_conv`, `races`, `no_wrap`, `weight_reads_inBounds`, `src_inBounds` and `kAxis_no_wrap`.

Field correspondence (`Corresponds`, proven; NCHW indices of `sizes_of`, Int equalities so a
sign error would be caught):

| `Shape` field | graph value | shader reads |
|---|---|---|
| inW, inH | in_sizes[3], in_sizes[2] | `uvec2(in_sizes.xy)` (UBO = (W, H, C, N)) |
| cin | weight[1] = in_sizes[1] (D:100) | spec `in_channels` |
| wout, hout | out_sizes[3], out_sizes[2] | `uint(out_sizes.x / .y)` |
| cout | out_sizes[1] = weight[0] (D:101) | `out_sizes.z`; pack `dims0.x` = weight[0] |
| kh, kw | weight[2], weight[3] | spec `kernel_h`, `kernel_w` |
| sh, sw | stride[0], stride[1] | push `stride_h`, `stride_w` |
| ph, pw | padding[0], padding[1] | push `padding_h`, `padding_w` |
| dh, dw | dilation[0], dilation[1] | spec `dilation_h`, `dilation_w` |
| (pack) | `packed_k4` | `dims1.x` = `packedK4 v s`; dims0 = (cout, cin, kh, kw); grid (N4, packedK4, 1) |
| (dispatch) | `conv2d_wmma_wg_count` | = `wgCount v s maxY` of Dispatch.lean; grid x = wgCount.x * wg_size without uint32 wrap |

## 4. Gap table: every field of `Shape.Ok` and `VOk`

"Host" = proven from the cited check in `host_sound`. "Env (a)" = follows from an environment
assumption that is an invariant outside these files.

| Field | Status | Source |
|---|---|---|
| `cin_pos` | host | F:215 in_channels >= 1 |
| `cout_pos` | host | F:215 out_channels >= 1 (out_channels = weight[0] = out_sizes[1], D:101) |
| `pix_pos` | host + E1 | F:215 out_pixels >= 1; with out H, W >= 0 (E1) both are >= 1 |
| `kh_pos`, `kw_pos` | host | F:215 |
| `sw_pos`, `sh_pos`, `dw_pos`, `dh_pos` | host | `int_pair(stride, 1)`, `int_pair(dilation, 1)` D:115, D:117 |
| `pw_le`, `ph_le` | host | `int_pair(padding, 0)` D:116 (also >= 0, so the uint the shader would see is the int) |
| `tapw_le`, `taph_le` | host | D:126 |
| `posw_le`, `posh_le` | host | D:127 |
| `pix_le` | host | F:227 out_pixels <= INT32_MAX |
| `inW_pos`, `inH_pos` | (b) by the task's definition, benign; (a) only if ExecuTorch rejects 0 extents (E2, unverified) | an assumption on ExecuTorch's tensors (no 0 extent), outside `ref/`, unverified; not implied by Vulkan's image-extent rule (that bounds the image, not the UBO). A hole of kind (b) in the acceptance sense, with no harmful consequence: `ceE2` is accepted with inW = 0, but in the proofs the field is used only for the in-bounds dummy read at (0, 0) of a masked texel, which is in bounds of any image that exists, and the result (the bias) is the correct conv2d of an empty input |
| `inW_lt`, `inH_lt` | env (a), E1 | int32 sizes UBO; texture extent <= maxImageDimension3D; outside `ref/`, unverified |
| `VOk.tapUniform` | host | F:219 |
| `VOk.packed_le` | host + E4 | F:227 `packed_k4 > INT32_MAX / 16 / n4` rejects; E4 makes `packed_k4` the true value (`ceE4` without it) |

No field is a harmful build-time hole; `inW_pos` / `inH_pos` are accepted-but-benign (`ceE2`). Related observations, not `Shape.Ok` fields:
`out_sizes[0]` (output batch) is never checked at build time (D:98-103 checks only the input
batch); `resize_conv2d_wmma_node` sets it to the input batch, 1 (D:209). An output with batch > 1
at build would have planes the shader never writes; that the serialized output size has the
input's batch is an invariant of the exported graph (unverified). The host also does not check
that the build-time output size is the conv2d size of the input; the proofs do not need it.

## 5. Dynamic shapes

**What the framework rejects** (read 2026-12-26 in ExecuTorch at the PR head `a6ac00794b`; not part of
`ref/`, not modelled in Lean). `resize_conv2d_wmma_node` gets the new output size from
`calc_out_sizes_hw` and hands it to `ComputeGraph::virtual_resize`:

- `calc_out_size` (`KernelUtils.cpp`) ends with `VK_CHECK_COND(out_size >= 1)`: no empty or
  negative output, so `ce4` stops there.
- `vTensor::virtual_resize` calls `check_sizes` (`Tensor.cpp`), which throws when any extent of
  the new output is larger than that of the allocated image. The image is made for the build-time
  output, so the output cannot grow: the assumption of `resize_sound` holds, and `ce1`, `ce2`,
  `ce2b`, `ce3` and `ce5` stop there. Even an image larger than the built output is bounded by
  maxImageDimension3D per side.

Both rejections were also seen on a Radeon 780M with small sizes, in a test of the PR's kernel
outside this repository. The rest of this section says what would happen without them.

After a resize the shader sees the build-time shape with new `inW`, `inH`, `wout`, `hout`
(`relaunch_shape`; cout is weight[0] again, D:210; batch and C_in by the VK_CHECK D:204-207).
Push constants, spec constants and the packed weight do not change.

- `resize_vok`: `VOk` is preserved (it depends on cin, cout, kh, kw only).
- `resize_ok_iff`: for new input extents in [1, 2^31), `Shape.Ok` holds iff
  1 <= W'H', W'H' <= INT32_MAX and the two D:124-131 position bounds hold for the new output.
- `resize_sound`: if 1 <= W' <= W and 1 <= H' <= H (the output does not grow), `Shape.Ok` and
  `VOk` hold, the dispatch x count is unchanged and z does not grow, so F:235-238 still hold.
- `wgZ_small`: with maxComputeWorkGroupCount[1] >= 65535 (the Vulkan required minimum) and at
  most 2^32 output pixels, z <= 2049 < 65535, so the z limit cannot fail before 2^32 pixels.
- The padded tile range. The dispatch covers z * y >= m_tiles tiles; the shader computes
  tile_m = gl_WorkGroupID.y + gl_WorkGroupID.z * gl_NumWorkGroups.y (G:448) and
  tile_m * WG_TILE_M (G:449, G:452) in uint32, and WG_TILE_M = 32 in all three variants.
  `tile_wrap_iff`: tile_m * 32 < 2^32 for every work group iff z * y <= 2^27.
  `wrap_iff_M`: at maxComputeWorkGroupCount[1] = 65535 and M < 2^32, z * y > 2^27 iff
  M > 4294901760. `storeAtU_eq` / `storeAtU_once`: for M < 2^32 and z * y <= 2^27 the uint32
  output stage `storeAtU` equals `Wmma.storeAt` on every invocation of the grid, so each texel
  is stored at most once and only texels of the output are stored (whether or not `Shape.Ok`
  holds). `storeAtU_shift`: a work group with tile index t in [2^27, 2^28) stores exactly what
  the work group with tile index t - 2^27 stores. `wgCountH_eq` (now for any M < 2^32): the
  host's int64 dispatch arithmetic does not wrap and is `wgCount`, so these are statements
  about the host's own dispatch. Under `Shape.Ok` (M <= INT32_MAX) none of this arises
  (`Wmma.no_wrap`). The gather side after a resize with M in (INT32_MAX, 2^32) (G:237-241:
  m <= M - 1, `ivec2(m % W_out, m / W_out)`, both < 2^31) is an argument, not a theorem.

Counterexamples (sizes NCHW; each decided in `Resize.lean` on the transcribed functions:
`Env` holds, `accepted` = the AMD rules select the variant, `variant_fits`, `launch` is `some`;
then `resizeOut` and the violated check of the new shape). Device `devAmd`, limits `limMin`
(maxComputeWorkGroupCount = (65535, 65535, 65535)).

| | Precondition | Build-time sizes | New input | New output | Consequence in the shader | Realistic? |
|---|---|---|---|---|---|---|
| `ce1` | `posw_le` (D:124-131) | in 1x128x12x1, out 1x64x12x2, weight 64x128x1x1, stride (1, 2^30), padding (0, 2^30-1), dilation 1 (vSg32U, rule 3) | 1x128x12x3 | 1x64x12x3: (3-1)*2^30 = 2^31 | none: ox * stride_w wraps int32 for ox = 2, but the final position 2^30+1 has the right `uint` (`toU_mod`), and `mask_wide` shows that for a formula-consistent output every position lies in [-p, in+p-1], where uint(x) < in iff 0 <= x < in. Only the proofs' precondition fails | sizes tiny, but stride 2^30 and padding 2^30-1 are not used by real models |
| `ce2` | `pix_le` (F:227) | in 1x128x12x2, out 1x64x12x2, 1x1 kernel, stride 1, padding 0 (vSg32U, rule 1) | 1x128x46341x46341 | 2147488281 pixels | none in the output stage: dispatch (1, 65535, 1025), z * y = 67173375 <= 2^27 (`ce2_no_tile_wrap`), so `storeAtU_once` applies; gather by argument; only `no_wrap`'s precondition | needs a 46341-wide output texture and a resize past the build-time allocation |
| `ce5` | `pix_le` (F:227); F3 "once" in uint32 | as `ce2` | 1x128x65408x65664 | 1x64x65408x65664: M = 2^32 - 16384 (fits uint32) | duplicate stores: the dispatch (1, 65535, 2049) is valid on `limMin`, but z * y = 134281215 > 2^27. Work group (0, 2048, 2048) has tile_m = 2^27, tile_m * 32 wraps to 0 < M (G:449), so it does not return and stores tile 0 again (its invocation (lr, lc4) = (0, 0) stores texel (0, 0), as does work group (0, 0, 0)'s). The 63487 work groups with tile_m in [2^27, z * y) repeat tiles 0 .. 63486 (`storeAtU_shift`). The two stores of a texel come from different work groups with no synchronization between them; both hold the same bits (same inputs, same instructions), so in practice the output is right, but F3 "each texel once" fails and the result relies on the device tolerating the unsynchronized duplicate store. No access outside the image | needs a 65664-wide output texture (> 2^16) and a resize past the build-time allocation; any M in (4294901760, 2^32) does it (`ce5_threshold`) |
| `ce2b` | `pix_le` | as `ce2` | 1x128x65536x65536 | 2^32 pixels | wrong output: M = W_out * H_out wraps to 0 (G:442), every work group returns at G:449, the output is not written; host dispatch (1, 65535, 2049) is valid | needs 65536-wide extents |
| `ce3` | F:235-238 | as `ce2` | 1x128x524288x524288 | 2^38 pixels | invalid dispatch: z = 131075 > 65535 (and M wraps as in `ce2b`) | needs 2^19-wide extents; impossible below 2^32 pixels (`wgZ_small`) |
| `ce4` | `pix_pos` (F:215) | in 1x128x64x4, out 1x64x64x2, weight 64x128x1x3, stride 1, padding 0 (vSg32U, rule 3) | 1x128x64x2 | 1x64x64x0 | benign: z = 0, empty dispatch, nothing to write | an input narrower than the kernel |
| `ce4` | `pix_pos` | as above | 1x128x64x1 | 1x64x64x-1 (rejected by `calc_out_size`) | out_pixels = -64, m_tiles = -1, dispatch z = 2^32-1 (invalid dispatch); the shader reads W_out = 2^32-1 | as above; rejected by `calc_out_size` |

Realism note: every harmful case needs output extents of at least 2^16 (`ce2b`, `ce3`, `ce5`) or an
input smaller than the dilated kernel (`ce4`). The device limits (maxImageDimension3D) of the
three development GPUs were not queried here (no GPU runs); on any device reporting
maxImageDimension3D <= 16384 the output texture cannot have the extents of `ce2`, `ce2b`,
`ce3`, `ce5`.
Update 2026-12-26: `virtual_resize` does reject sizes that need a larger texture than the one
allocated at build time, so no resize can grow the output and `resize_sound` applies; `ce4` is
rejected by `calc_out_size` (start of this section).

## 6. Mutation check

Scratch copies of `lean/` (not committed), one edit of `Host.lean` each, then
`lake env lean WmmaVerify/Host.lean`. Re-run 2026-12-15 on a fresh copy after the `ce5`
changes (which widened `wgCountH_eq` to M < 2^32): each mutant fails in the step named below
and the witnesses give the values listed in section 8. Re-run once more 2026-12-15 (third
run, fresh scratch copies, with the script of section 8): the same ten failing steps
(M1/M5/M7 `shape_decode`, M2/M3/M6 `fits_decode`, M4/M8 `host_sound`, M9 `intPair_some`,
M10 `tapBad_eq`) and the same `#eval` values. "Witness": a graph the mutated host accepts
(`variant_fits` true, `launch` some) whose shader shape violates the named field, evaluated in
the mutated model; the unmutated host rejects each witness of M1-M3, M5-M7 (shape `none` or
`variant_fits` false) and accepts those of M4 and M8 with the precondition holding.

| # | Mutant | Breaks (step) | Witness (NCHW) |
|---|---|---|---|
| M1 | drop the D:124-131 loop | `shape_decode` (the D:124-131 facts no longer exist) | in 1x128x12x1, out 1x64x12x3, stride (1, 2^30): `posw_le` false |
| M2 | drop F:227 `out_pixels > INT32_MAX` | `fits_decode` | in/out 46341x46341, 1x1: `pix_le` false |
| M3 | F:215 `kernel_w < 1` -> `kernel_w < 0` | `fits_decode` | weight 64x128x1x0: `kw_pos` false |
| M4 | `sizes_ubo` gives (H, W, C, N) | `host_sound` (`Corresponds`, UBO and wgCount equations) | out 1x64x3x1, stride (1, 2^30): shader's wout = 3 with stride_w 2^30, `posw_le` false |
| M5 | `int_pair(padding, 0)` -> `int_pair(padding, -1)` | `shape_decode` (padding is no longer a natural number) | padding (0, -1): shader's padding_w = uint 2^32-1, `pw_le` false |
| M6 | F:227 `INT32_MAX / 16 / n4` -> `INT32_MAX / 16` | `fits_decode` | C_in 16384, C_out 262140 (N4 65535, packed_k4 4096), maxBufferBytes 2^40: `VOk.packed_le` false |
| M7 | D:124-131 loop pairs out W with weight H and out H with weight W | `shape_decode` | out 1x64x3x1, stride (2^30, 1): `posh_le` false |
| M8 | push constants stride_w, stride_h swapped | `host_sound` (`Corresponds`) | out 1x64x1x3, stride (2^30, 1): shader's stride_w = 2^30, `posw_le` false |
| M9 | `int_pair`: `v > INT32_MAX` -> `v > INT32_MAX + 1` | `intPair_some` | padding (0, 2^31): shape `some`, `variant_fits` true, but `launch` = `none`: the `safe_downcast<int32_t>` of D:318 throws, so the theorem's `launch g v maxY = some l` fails; no shader precondition is reached (the int32 bound of `int_pair` is backed up by the downcast) |
| M10 | D:126 `last_tap > INT32_MAX` -> `>=` (stricter) | `tapBad_eq` only (its equation is false at last_tap = INT32_MAX: kernel_h 2^31, dilation 1) | none: a stricter check; `host_sound`'s statement stays true. Recorded to show the no-overflow lemma tracks the exact C++ test |

## 7. Possible extra checks in the host code (text only; `ref/` is not edited)

Update 2026-12-26: none of these is needed for correctness. 1, 2 and 5 repeat what the framework already
rejects (section 5); 3 concerns weights that cannot exist in memory.

1. Re-check the output-size conditions on every resize, in `resize_conv2d_wmma_node` after
   D:221:
   ```cpp
   const int64_t out_h = new_out_sizes.at(ndim - 2), out_w = new_out_sizes.at(ndim - 1);
   VK_CHECK_COND(out_h >= 1 && out_w >= 1 && out_h * out_w <= INT32_MAX,
                 "conv2d_wmma: output size out of range after resize");
   // and the D:124-131 bound for both axes with the new out_h / out_w
   ```
   or, simpler, keep the build-time output H and W in the node and
   `VK_CHECK_COND(out_h <= built_h && out_w <= built_w)`, which makes `resize_sound` hold
   without relying on `virtual_resize` (it then also covers F:235-238). Either check also
   removes `ce5` (it bounds M by INT32_MAX, where `Wmma.no_wrap` holds).
2. In `pick_conv2d_wmma_gwg`, VK_CHECK the recomputed `wg_count` against
   `max_compute_workgroup_count()` (F:237-238 at dispatch time), and return an empty grid
   explicitly when out_pixels < 1 instead of relying on the int64 arithmetic of F:184-187
   (`ce4`: -64 pixels gives z = 2^32 - 1).
3. Bound the weight before multiplying: check `weight_sizes` in [1, INT32_MAX] before D:124
   (removes the D:125 overflow of `ceE3`), and compute `packed_k4` with an overflow check, e.g.
   reject when `kernel_h * kernel_w > INT32_MAX / div_up_4(in_channels)` before F:173 (removes
   `ceE4` without an assumption on the weight's size). Do these checks in `conv2d_wmma_shape`,
   with `weight_sizes.at(0) >= 1`, so that `rule_matches` never computes `K()` of a shape that
   overflows (`ceK`).
4. Check `out_sizes.at(0) == 1` in `conv2d_wmma_shape`, as the resize already requires for the
   input.
5. Independently of the host, the shader's early return (G:448-450) can test the tile index
   instead of the product, which cannot wrap for any M < 2^32:
   ```glsl
   if (M == 0u || tile_m > (M - 1u) / WG_TILE_M) { return; }
   ```
   (`(M + WG_TILE_M - 1u) / WG_TILE_M` would itself wrap for M > 2^32 - 32; the `M == 0u` test
   keeps the early return of the current code for an empty or wrapped M.) Then a work group
   that passes has tile_m * 32 <= M - 1 < 2^32, so `ce5`'s padding work groups return
   (an argument, not checked in Lean); `ce2b` (M wraps to 0) still needs fix 1.

## 8. Reproduce

From `wt/host/lean`, with `L=$HOME/tools/elan/toolchains/leanprover--lean4---v4.37.0/bin`:
```
$L/lake build                       # includes Host.lean and Resize.lean
cat > /tmp/ax.lean <<'EOF'
import WmmaVerify
#print axioms Wmma.Host.host_sound
#print axioms Wmma.Host.resize_sound
#print axioms Wmma.Host.storeAtU_once
#print axioms Wmma.Host.wrap_iff_M
#print axioms Wmma.Host.ce5
#print axioms Wmma.Host.ceE2
#print axioms Wmma.Host.ceK
EOF
$L/lake env $L/lean /tmp/ax.lean
```
Mutants: copy `lean/` (with `.lake`), apply one edit of the table to `WmmaVerify/Host.lean`,
append the witness block below to it and run `$L/lake env $L/lean WmmaVerify/Host.lean`: Lean
reports the failing proof step and still prints the `#eval`s (the line of the mutant's number
is the one that applies; on the unmutated file they give the "unmutated" column of section 6:
M1 `none`, M2 `some (false, false)`, M3 `some (false, false)`, M4 `some (true, true)`, M5
`none`, M6 `some (false, false)`, M7 `none`, M8 `some (true, true)`, M9 `none`, M10
`(false, false)`; on its mutant each of M1-M8 gives `some (true, false)`, M10 gives
`(true, false)`). For M9 the witness is `none` because `launch` throws; on the M9 copy,
`conv2dWmmaShape` of that graph is `some` and `variantFits` true (evaluated).
```lean
namespace Wmma.Host
def mg (inS outS wS st pd dl : List Int) : Graph :=
  { fp16Buffers := true, weightTref := true, inHalf := true, outHalf := true,
    weightHalf := true, transposed := false, groups := 1, inTex := true, outTex := true,
    inSizes := inS, outSizes := outS, wSizes := wS, biasPresent := false, biasTref := false,
    biasHalf := false, biasSizes := [], stride := st, padding := pd, dilation := dl }
def mdev : Device :=
  { shapes := [⟨16, 16, 16, .fp16, .fp32⟩], coopmat := true, subgroupSizeControl := true,
    computeRequiredSubgroupSize := true, fullSubgroups := true, vulkanMemoryModel := true,
    minSubgroupSize := 32, maxSubgroupSize := 64, maxSharedBytes := 65536 }
def mlim : Limits :=
  { maxWgInvocations := 1024, maxWgSizeX := 1024, maxWgSubgroups := 32,
    maxWgCount := (65535, 65535, 65535), maxBufferBytes := 1099511627776 }
def mv : HVariant := hostVariants[1]
/-- (accepted, the failing precondition as a Bool) -/
def wit (g : Graph) (pre : Shape → Bool) : Option (Bool × Bool) := do
  let sh ← conv2dWmmaShape g
  let l ← launch g mv 65535
  pure (variantFits mdev mlim sh mv, pre l.shape)
def posw (s : Shape) : Bool := decide ((s.wout - 1) * s.sw + (s.kw - 1) * s.dw ≤ I32max)
def posh (s : Shape) : Bool := decide ((s.hout - 1) * s.sh + (s.kh - 1) * s.dh ≤ I32max)
-- M1: out 12 x 3, stride (1, 2^30): posw_le
#eval ("M1", wit (mg [1,128,12,1] [1,64,12,3] [64,128,1,1] [1,1073741824] [0,0] [1,1]) posw)
-- M2: out 46341 x 46341: pix_le
#eval ("M2", wit (mg [1,128,46341,46341] [1,64,46341,46341] [64,128,1,1] [1,1] [0,0] [1,1])
  fun s => decide (s.wout * s.hout ≤ I32max))
-- M3: kernel 1 x 0: kw_pos
#eval ("M3", wit (mg [1,128,12,2] [1,64,12,2] [64,128,1,0] [1,1] [0,0] [1,1]) fun s => decide (1 ≤ s.kw))
-- M4: out H 3, W 1, stride (1, 2^30): the shader's wout is H, posw_le
#eval ("M4", wit (mg [1,128,3,1] [1,64,3,1] [64,128,1,1] [1,1073741824] [0,0] [1,1]) posw)
-- M5: padding (0, -1): the shader's padding_w is uint 2^32 - 1, pw_le
#eval ("M5", wit (mg [1,128,12,2] [1,64,12,2] [64,128,1,1] [1,1] [0,-1] [1,1])
  fun s => decide (s.pw ≤ I32max))
-- M6: C_in 16384, C_out 262140 (N4 65535, packed_k4 4096): VOk.packed_le
#eval ("M6", wit (mg [1,16384,12,2] [1,262140,12,2] [262140,16384,1,1] [1,1] [0,0] [1,1])
  fun s => decide (packedK4 mv.toVariant s ≤ I32max / 16 / s.n4))
-- M7: out H 3, W 1, stride (2^30, 1): posh_le
#eval ("M7", wit (mg [1,128,3,1] [1,64,3,1] [64,128,1,1] [1073741824,1] [0,0] [1,1]) posh)
-- M8: out H 1, W 3, stride (2^30, 1): the shader's stride_w is 2^30, posw_le
#eval ("M8", wit (mg [1,128,1,3] [1,64,1,3] [64,128,1,1] [1073741824,1] [0,0] [1,1]) posw)
-- M9: padding (0, 2^31): pw_le
#eval ("M9", wit (mg [1,128,12,2] [1,64,12,2] [64,128,1,1] [1,1] [0,2147483648] [1,1])
  fun s => decide (s.pw ≤ I32max))
-- M10 (stricter): kernel 2^31 x 1 rows, last tap = INT32_MAX: the original accepts the D:124-131
-- test, the mutant rejects it, so tapBad_eq's equation is false there
#eval ("M10", tapBad 2147483648 1 1 1, decide (((2147483648 : Int) - 1) * 1 > I32maxI))
end Wmma.Host
```
