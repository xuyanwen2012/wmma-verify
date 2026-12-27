# Item 4 findings: error bound of the shipped conv2d kernel, checked on the Radeon 780M and the Arc B580

Measured 2026-12-15 with the item-4 harness in `probes/` (`src/kernel.rs`, `src/conv.rs`,
`src/bound.rs`). Raw outputs: `probes/results/780m/2026-12-15-item4/` and
`probes/results/b580/2026-12-15-item4/` (`kmatch.txt`, `p10.txt`, `kbound.txt`, the stderr files
the run record `RUNS.txt`, the host and compiler record `SYSTEM.txt` and, for the unit tests, `b580/.../cargo-test.txt`). Figure: `docs/item4-p10.svg`.

Three kinds of statement, labelled where they occur:
- **measured**: read directly off a saved output (device bits, or counts over them);
- **proven**: follows from the fitted per-device models of `FINDINGS-item2.md` by the proofs in
  section 5 (the proofs are on paper; the Rust property test of section 6 checks them against
  the emulator, not the device);
- **inferred**: an explanation consistent with the data, not checked separately.

Citations: G = `conv2d_wmma.glsl`, P = `pack_conv2d_wmma_weight.glsl`, D = `Conv2dWmma.cpp`,
F = `Conv2dWmmaFamily.cpp`, F.h = `Conv2dWmmaFamily.h`, all under `ref/a6ac00794b/`; B = the
generated GLSL `ref/a6ac00794b/build/conv2d_wmma_t32x64k16g42s16m8flf32au_half.glsl` (the
epilogue helpers are the same text in all three generated files); ET = ExecuTorch at the same
commit a6ac00794b, read outside `ref/` and not frozen here.

u = 2^-24 (fp32 unit roundoff), u16 = 2^-11 (fp16). For a product a_i b_i of fp16 values,
ŵ_i = 2^(ea+eb) with ea, eb the field exponents (subnormals use -14), so |a_i b_i| ∈ [ŵ_i, 4ŵ_i)
for normal inputs. S = Σ|a_i b_i| (over the real, unpadded K), y* = Σ a_i b_i + bias (exact).

## Summary

| | Radeon 780M (RADV) | Arc B580 (ANV) |
|---|---|---|
| Driver (measured) | Mesa 26.1.1; host Rocky Linux 10.3, Linux 6.12.0-264.25.1.el10_3 (`SYSTEM.txt`) | Mesa 26.2.8; host Fedora Linux 45, Linux 7.3.8-300.fc45 (`SYSTEM.txt`) |
| Shipped variants run | `t32x64k32g21s32f32a` (general) and `t32x64k32g21s32f32au` (TAP_UNIFORM), subgroup 32 | `t32x64k16g42s16m8flf32au` (TAP_UNIFORM), subgroup 16 |
| Bit-exact check (measured) | 56 cases, 359,432 outputs, **0 mismatches**, 0 unwritten | 42 cases, 167,388 outputs, **0 mismatches**, 0 unwritten |
| Validation layer, saved runs (measured) | 0 errors, 0 warnings | 0 errors, 0 warnings |
| Accumulation (model) | one chain of K'/2 fused pairs, RNE to fp32 after every pair, one's-complement cut, C first | one RNE to fp32 per K step of 16 products, groups of 4 cut at 2^(emax-27) (floor), C added exactly last |
| Accumulator bound (proven, no subnormal inputs) | \|acc - Σ\| ≤ (γ + 3u) S / (1 - γ), γ = (3K'/2 - 1) u / 2 ≈ 0.75 K' u | \|acc - Σ\| ≤ (K'/16 + 19/8) u S / (1 - K'u/16) ≈ K' u / 16 |
| Output bound (proven) | \|y - y*\| ≤ E_acc + (u + u16)(\|y*\| + E_acc)/(1 - u) + 2^-25, y finite | same |
| Property test (10^6 checked cases per model, 10 data classes) | 0 violations, max \|y - y*\| / bound 0.9994 | 0 violations, max 0.9924 |
| Probe 10, max \|y - y*\| / bound (measured output / proven bound) | 0.946 (K = 2^9) .. 0.003 | 0.987 (K = 2^10) .. 0.027 |
| Sweep points outside the PR's selection table (direct kernel runs, section 7) | K = 2^14..2^16 (rules end at K < 12,288) | K = 2^15, 2^16 (rules end at K < 24,576) |
| Accumulator error growth, U(0,1] (emulated; fp16 outputs device-matched) | K^0.95: linear, one-sided cut | K^0.51: consistent with a random walk, about 4x below plain fp32 (4.3x max, 4.0x mean at 2^16) |

The B580 bound grows as K'/16 and the 780M bound as 3K'/4, a factor of 12. On positive data
the emulated accumulator error behaves the same way (the device exposes only fp16 outputs; the
emulator matches them): at K = 2^16 on U(0,1] the largest emulated error over the 4096 outputs is
1.7e-4 S on the 780M and 3.1e-6 S on the B580. Plain fp32 sequential summation gives 1.3e-5 S
and the published Ada model (emulated) 7.4e-4 S.

## 1. Devices, runs and rules

- B580: local, `Intel(R) Arc(tm) B580 Graphics (BMG G21)`, driver `Intel open-source Mesa
  driver`, `Mesa 26.2.8`; OS, kernel and compilers as in `SYSTEM.txt` (Fedora Linux 45,
  Linux 7.3.8-300.fc45.x86_64; rustc and cargo 1.100.1). The machine has a second GPU (Raphael iGPU), not used;
  the harness selects the device by name (`--dev B580`).
- 780M: host `amd-host` (reachable throughout),
  `AMD Radeon 780M Graphics (RADV PHOENIX)`, `radv`, `Mesa 26.1.1`; OS, kernel and compilers
  as in `SYSTEM.txt` (Rocky Linux 10.3, Linux 6.12.0-264.25.1.el10_3.x86_64; rustc and cargo 1.100.1 on the host); built there with `cargo build --release --locked --offline`.
- `SYSTEM.txt` (in both result directories) holds the output of `uname -a`, the
  `/etc/os-release` excerpt, `rustc -V`, `cargo -V` and `uptime -s` of each machine (the host's
  over ssh, read-only commands). It was collected at 16:41-16:48Z, after the saved GPU runs
  (16:10-16:22Z); the boot times (B580 machine 2026-12-09, `amd-host` 2026-12-12) precede
  every run, so the kernel is the one the runs used. The Mesa versions are those the harness
  printed from the Vulkan driver properties (first lines of `kmatch.txt`, `p10.txt`).
- Every GPU process: `MESA_SHADER_CACHE_DISABLE=true`, validation layer on (`--validate`), a
  `TMPDIR` inside the writable area. On the host, every GPU process ran under
  `flock ~/.cache/gpu-lab/lock-00000000-c400-0000-0000-000000000000` through the wrapper
  `probes/tools/run_item4_780m.sh` (copied to `~/wmma-verify-probes/item4/run_780m.sh`). The lock
  file held `3800487` before each run, a PID that was not ours; the lock itself was free and
  was acquired in 14 to 25 ms. No tracing or profiling variables were set, nothing was
  installed, and nothing was written on the host outside `~/wmma-verify-probes/item4/`.
- Local scratch was in the ignored `probes/.scratch/item4/`. Trial runs (B580 `try1`-`try4`,
  780M `scratch/try1`) used the same code paths and are not cited; every number here comes
  from the saved runs below.

Saved runs (full invocations, binary checksums, exit codes, lock wait, stderr checksums and
summary lines in each `RUNS.txt`):

| Device | Command (from `probes/`) | Source | Time |
|---|---|---|---|
| B580 | `tools/run_item4_b580.sh .scratch/item4/b580-final --validate kmatch` | 17bdd37 | 23.0 s |
| B580 | `tools/run_item4_b580.sh .scratch/item4/b580-final --validate p10` | 17bdd37 | 21.4 s |
| B580 (CPU only) | `tools/run_item4_b580.sh .scratch/item4/b580-final --n 1000000 kbound` | 17bdd37 (superseded) | 69 s |
| 780M | `../run_780m.sh ~/wmma-verify-probes/item4/results/780m-final --validate p10` | 17bdd37 | 18.0 s |
| 780M (CPU only, no lock) | `./target/release/probes --out ... --n 1000000 kbound` | 17bdd37 (superseded by the 536d7aa runs below) | 83 s |
| 780M | `../run_780m.sh ~/wmma-verify-probes/item4/results/780m-final --validate kmatch` | 54cc749 | 47.8 s |
| B580 (CPU only) | `tools/run_item4_b580.sh results/b580/2026-12-15-item4 --n 1000000 kbound` | 536d7aa (superseded) | 73 s |
| 780M (CPU only, no lock) | `./target/release/probes --out ... --n 1000000 kbound` | 536d7aa (superseded) | 78 s |
| B580 (CPU only) | `./target/release/probes --dev B580 --out results/b580/2026-12-15-item4 --n 1000000 kbound` | 66aa3f6 | 75 s |
| 780M (CPU only, no lock) | `./target/release/probes --out ... --n 1000000 kbound` | 66aa3f6 | 78 s |
| B580 host, both device models (CPU only) | `cargo test --locked --release -- --nocapture` | 66aa3f6 | `cargo-test.txt` |

The wrappers run `MESA_SHADER_CACHE_DISABLE=true TMPDIR=<scratch> [flock <lock>] [timeout 3000]
./target/release/probes --dev <dev> --out <dir> [--validate] [--n N] <cmd> > /dev/null 2> <cmd>.stderr`.
The output files were copied unchanged into `probes/results/<dev>/2026-12-15-item4/`. The 780M
`kmatch` ran twice. The first run, at 17bdd37 (binary `fe367f50...`), had 52 cases, 228,424
outputs and 0 mismatches. Its summary is the first entry of that `RUNS.txt`. Its output file
was then replaced by the second run, at 54cc749 (binary `24d87c24...`), which adds four cases
(section 4). The `p10` code is the same at both commits. The two `kbound.txt` files (local and
host binary) are identical except for the timing lines. The B580 `kmatch` and `p10` ran at
17bdd37; from there to the final commit only the 780M case list of `kernel.rs` (54cc749, the
780M `kmatch` rerun) and `bound.rs` (tests, data class) changed. The `kbound` runs of 17bdd37
and 536d7aa are superseded by the 66aa3f6 runs (the earlier entries of each `RUNS.txt` remain as
a record). The 536d7aa runs drew 10^6 cases and skipped the 131 with y = inf, so 999,869 were
checked; 66aa3f6 replaces those draws, so exactly 10^6 are checked (section 6).

## 2. Harness: the shipped SPIR-V, set up as Conv2dWmma.cpp does

`probes/src/kernel.rs`. The module comment lists each setting with the line it follows.

- **SPIR-V**: `pack_conv2d_wmma_weight_half.spv` and the conv2d variant, read from
  `ref/a6ac00794b/build/` and used unmodified. Before use, each file's sha256 is compared
  with the table in that README; a mismatch stops the run. Every saved output prints the
  digests and "README match". The host copy was checked the same way (`sha256sum`, equal).
- **Weight pack** (D:229-264): `pack_conv2d_wmma_weight` over the grid (N4, packed_k4, 1), push
  constants dims0 = (C_out, C_in, K_h, K_w), dims1 = (packed_k4, 0, 0, 0). The source is the
  fp16 weight [C_out][C_in][K_h][K_w]; the output is packed_k4 x N4 x 16 fp16, pre-filled with
  0xA5 so that an unwritten element would show. Local size (8, 8, 1). ET's `create_lwg` may
  choose another; that changes which invocations exist, not what they write (P:66 returns
  out of range).
- **Bias** (D:299-305, ET `prepack_biases`): a width-packed rgba16f 2D image of
  align_up(C_out, 8)/4 texels, with zeros past C_out. Without a bias it is all zeros, as ET
  prepacks it.
- **Epilogue off**: spec constants has_activation = false, activation_op = 0 (kClamp),
  has_residual = false, has_scale = false, residual_op = 0 (kAdd) (D:323). The residual
  binding gets the input and the scale binding the packed bias (D:306-309). Push constants
  activation_a = 0, activation_b = 0, residual_alpha = 1.0 (D:319-320).
- **Spec constants**: ids 0..2 = local size (wg_size, 1, 1) (ET `get_descriptor_set`), then
  ids 3..12 in D:322-333 order: the five epilogue values, in_channels, kernel_h, kernel_w,
  dilation_h, dilation_w. The values are printed per case (`spec [...]`).
- **Push constants**: ivec4(stride_h, stride_w, padding_h, padding_w), then the three epilogue
  floats; 28 bytes from offset 0 (D:314-318, D:353-355). Printed per case (`push [...]`).
- **UBOs**: input and output sizes, WHCN int32 (D:352).
- **Bindings** (D:343-350, layout B:85-128): 0 output image3D rgba16f (storage), 1 input
  sampler3D, 2 packed weight (storage buffer), 3 bias sampler2D, 4 residual sampler3D,
  5 scale sampler2D, 6 and 7 the UBOs. Sampled images are combined image samplers in
  SHADER_READ_ONLY_OPTIMAL. The shader reads them only with `texelFetch`, so the sampler
  state (nearest, clamp to border) does not enter.
- **Subgroup size**: taken from the `// REQUIRED_SUBGROUP_SIZE` line of the generated GLSL
  (32 on the 780M variants, 16 on the B580 variant) and chained as
  `VkPipelineShaderStageRequiredSubgroupSizeCreateInfo`, with REQUIRE_FULL_SUBGROUPS because
  wg_size % subgroup == 0 (ET Pipeline.cpp `full_subgroups_flag`).
- **Dispatch** (D:156-174, F:192-207): `vkCmdDispatch(wg_count)` with
  wg_count = conv2d_wmma_wg_count(variant, C_out, M, maxComputeWorkGroupCount[1]).
- **Images**: rgba16f, input and output 3D (W, H, C4) channels-packed; texel (x, y, c4) holds
  channels 4c4..4c4+3, with zeros past C_in (D:89-94). The output is pre-filled with the
  sentinel 0x7d5a; a lane still holding it after the run counts as unwritten.
- **Host checks**: every case satisfies the shape checks of `conv2d_wmma_variant_fits`
  (F:209-252, `conv::variant_fits_shape`) and the device limits (shared memory, workgroup
  size). The selection rules of F:67-82 (`conv::select`) are evaluated and reported per case
  (section 4).

Not reproduced: ET's own command buffer, descriptor pool and memory allocation (the harness
uses one command buffer with explicit barriers), and the fp16 conversion of the epilogue
floats (no effect when the epilogue is off).

## 3. Emulator

`probes/src/conv.rs`:
- **Operands** `a_row`, `b_col`: the GEMM operands as the kernel stages them, bit for bit
  (G:226-349, P:56-76). The K index is k = 4 (tap · C4 + c4) + j, for channel 4c4 + j and tap
  ty · K_w + tx (Glue.lean `kBody`). Out-of-image taps and channels ≥ C_in read +0, and the
  pack writes +0 for padding. K is padded to K' = num_k_steps · WG_TILE_K = 4 · packed_k4
  (G:454).
- **Accumulation** `emulate_acc`: num_k_steps steps, each WG_TILE_K / 16 chained
  coopMatMulAdd of 16 products in k order (G:377, G:456-492). The steps are 32 deep (2 MMAs)
  on the 780M and 16 deep (1 MMA) on the B580. This is the order of `Variant.mainK` /
  `mmaStep` in `lean/WmmaVerify/Glue.lean`. Each MMA is `Model::eval` of the fitted model
  (`fitted::rdna3` or `fitted::xe2`), starting from C = +0.
- **Epilogue** (G:424-433, B:98-107): `v = round_to_f16(acc + bias)` (one fp32 addition, then
  the GLSL bit trick, which is RNE to fp16 with gradual underflow and overflow to ±inf),
  identity epilogue, then imageStore's own `round_to_f16` (B:113), which is exact on an fp16
  value. All epilogue spec constants are false (read off the SPIR-V disassembly: no
  activation, residual or scale code is live). `round_to_f16_glsl` transcribes the bit
  trick literally. The test `round_to_f16_is_rne` compares it with an exact RNE on fp32
  inputs covering every fp16 binade, the subnormals, ties and the overflow threshold; a
  round-half-up mutant fails it.
- **Exact reference**: y* is an i128 in units of 2^-48. Each fp16 value is an integer in units
  of 2^-24, so products and their sums are exact. The test `gather_is_conv` checks that the
  emulator's GEMM operands give the direct conv2d exactly.

## 4. Bit-exact check against the device (`kmatch`)

**Measured.** Each case is run twice on the device. Both runs must give the same bits, and
every output lane is compared with the emulator: 4 lanes per texel, up to C_out channels.

| | 780M | B580 |
|---|---|---|
| Cases | 56 (39 f32a, 17 f32au) | 42 |
| Outputs compared | 359,432 | 167,388 |
| Mismatches | 0 | 0 |
| Unwritten lanes (sentinel) | 0 | 0 |
| Deterministic over 2 runs | 56 / 56 | 42 / 42 |
| Device = RNE16(y*) (correctly rounded) | 320,316 (89.1 %) | 145,460 (86.9 %) |
| Cases the rules select for this variant | 15 (11 f32au, 4 f32a) | 25 |

No mismatch, so none to explain.

Coverage (per device; the shape tables are below):
- kernels 1x1 (pointwise, and with stride or padding), 2x2, 2x3, 3x1, 3x3, 4x4, 5x5, 7x7; stride 1
  and 2 (also mixed 2,1 and 1,2); padding 0 to 3, asymmetric; dilation 2 (also 3,1 and 2,1);
- C_in not a multiple of 4 or of the K tile: 780M only (1, 2, 3, 5, 6, 7, 9, 11, 13, 31, 33, 37, 1023,
  ...). The B580 ships only the TAP_UNIFORM variant, which requires C_in % 16 == 0
  (F:231). On that device the general path and odd C_in cannot be run;
- C_out not a multiple of the N tile (64): 3, 4, 8, 16, 17, 24, 33, 40, 61, 72, 100, 130, 200, 250;
- M not a multiple of the M tile (32): e.g. 25, 35, 49, 81, 121, 196, 616;
- TAP_UNIFORM and general path: both on the 780M (f32au, f32a); TAP_UNIFORM on the B580;
- K up to 18,432: K ≥ 2^14 in 2 cases on the 780M (plus 2 with K' = 2^14 and 2 with K = 16,000) and in 4 cases on
  the B580;
- data: normal (Gaussian input, weight scaled by 1/sqrt(K)); wide (exponents 2^-14..2^2
  times a random significand, both signs); cancel and cancel-x (channel pairs with equal
  input and negated weight, up to 2 ulp apart, adjacent pairs at two offsets); cancel-far
  (channels c and c + C_in/2 cancel, i.e. across K steps, magnitudes 2^2..2^6); cancel-step
  (two large products cancel inside one coopMatMulAdd, the rest 2^-6..2^-18 smaller);
  subnormal (normal plus 4 % fp16 subnormals). Every class except U(0,1] and U[-1,1] has 2 %
  signed zeros; bias on and off alternate.

Rule selection. 41 of the 780M cases and 17 of the B580 cases are outside the ranges of the
rule table (F:67-82): "none" means no row matches, "no: i picks f32au" means row i gives the
shape to the other variant. The host checks still pass for these shapes, the kernel is the
same SPIR-V, and the run tests the variant's numerics on them. Whether ExecuTorch's operator
dispatch sends a shape to this kernel before the table applies is not modelled here.

### Negative controls (ablations)

Mismatches over all outputs when one part of the emulator is changed (measured device bits
against the modified emulator; the lists are in `kmatch.txt`, per case and in total):

| Change | 780M (of 359,432) | B580 (of 167,388) |
|---|---|---|
| fitted model of the other device | 81,328 | 31,066 |
| Ada literature model | 36,644 | 24,000 |
| 780M: C added after the pairs / no RNE between pairs / F 23 / F 25 / L 4 / no offsets / C at ec-1 / fp16 subnormal inputs flushed | 37,794 / 6,840 / 39,008 / 24,720 / 43,331 / 38,440 / 8,901 / 44,357 | |
| B580: L 2 / L 8 / F 26 / F 28 / cut toward zero / C first / subnormals kept | | 12 / 2 / 392 / 179 / 297 / 554 / 20,794 |
| K steps reversed | 42,416 | 1,302 |
| the two MMAs of a K step swapped | 15,659 | (one MMA per step) |
| k → 15 - k / (k + 1) mod 16 / k xor 8 inside each MMA | 13,849 / 32,581 / 12,836 | 25 / 71 / 23 |
| bias added exactly (RNE16(acc + bias), no fp32 addition) | 7 | 3 |
| bias ignored | 144,811 | 72,017 |
| output lanes j and j xor 1 of a texel swapped | 359,092 | 166,940 |

What these show (inferred from the counts):
- On the 780M every model parameter and every order change is detected thousands of times.
- On the B580 the kernel's output is only weakly sensitive to the group length and to the order
  inside a K step (L = 8: 2 mismatches, L = 2: 12, in-MMA permutations 23-71). The step sum is
  rounded once to fp32 and then to fp16, and the cut at 2^(emax-27) is 3 bits below fp32, so
  a change in grouping rarely moves the fp16 result (inferred explanation). The cancel-step class was added to make
  it move. The B580 parameters themselves come from the item-2 probes, which isolate a single
  MMA (FINDINGS-item2.md, probe 8 ablations); here they are confirmed, not newly fitted.
- The fp32 addition of the bias before the fp16 rounding (G:427-429) is visible in only a few
  double-rounding cases (7 and 3). The emulator with the fp32 addition matches them all.

### What the full match confirms for item 5, and what it does not

Confirmed (measured, for the shapes run, on these drivers):
- The data path staging → coopMatLoad → coopMatMulAdd → coopMatStore → drain → imageStore
  gives every output element the value the emulator computes under the textbook mapping. The
  mapping is element (r, c) of a row-major fragment at off + r·stride + c, A row r = output
  pixel, B column = output channel, D element (r, c) = output (pixel r, channel c). A
  transposed or shifted mapping of rows or columns would put another output's value there.
  The lane-swap ablation (below) replaces channel n of every output texel by channel n xor 1,
  i.e. it swaps both adjacent lane pairs (0 with 1, 2 with 3) in every texel, and it
  mismatches 359,092 of 359,432 outputs on the 780M (99.91 %) and 166,940 of 167,388 on the
  B580 (99.73 %) (`kmatch.txt`, "drain lanes swapped").
- The composed pairing of A's and B's K index: A element k is multiplied by B element k. A
  mismatch would change the products, not only the rounding (not isolated per stage).
- The composed channel mapping, from the weight source through the pack, the shared-memory
  staging, the coopmat load and store and the drain to the output texel lane: output lane j
  of texel n4 holds channel 4n4 + j. The swapped-lane ablation (`probes/src/kernel.rs:509`,
  `emu[idx(n ^ 1)]`) permutes the final emulator output, so it tests this composition only. It cannot isolate the
  pack, the coopmat load or store, or the drain, and a compensating pair of errors in two stages
  would pass.
- The order of the K reduction, at the granularity the models resolve. On the 780M the order
  of pairs and of steps is resolved (every reordering above fails thousands of outputs). On
  the B580, the order of steps is resolved, and the order inside a step only weakly.
- Every output texel inside (M, N4) is written: no sentinel survives. The bias texel n4
  supplies channels 4n4..4n4+3 to output texel n4 (ablation "bias ignored").

Source-level mappings (read from the code, not established by the device comparison): the
prepack shader writes the packed weight as `f16vec4` elements (`build/pack_conv2d_wmma_weight_half.glsl:28`),
lane j of an element being channel 4n4 + j of the weight source; the main shader's `pack_f16x8`
combines two such `f16vec4` into one shared-memory `uvec4` of 8 fp16 values
(`conv2d_wmma.glsl:206`). The drain writes four output lanes per texel. The emulator
transcribes these (section 3); the device match shows that the composition of all of them
agrees with the emulator, not that each stage does.

Not confirmed:
- Each of the stages above on its own (pack, staging, coopmat load/store, drain), unless
  stage-isolating ablations are added; none were run.
- Permutations of k within one fused group (a pair on the 780M, a group of 4 on the B580)
  that are the same for A and B. The fitted models are symmetric inside a group, so such a
  permutation gives the same bits; the test cannot see it. The same holds for any layout
  difference whose only effect is such a permutation.
- The register-level layout of the coopmat fragments (which lane holds which element). It is
  implementation-defined and only the composed effect is observed.
- Shapes, variants and drivers not run; the result is a test, not a proof for all shapes.
  The index proofs of item 1 (`Gather.lean`, `Glue.lean`) cover all shapes symbolically.
  This check shows that the device agrees with the composition they assume.
- Absence of data races (item 8). Two runs per case agree bit for bit, which is evidence, not
  proof.

### Case tables

Columns: variant suffix (f32a / f32au on the 780M, f32au = the B580's flf32au); shape; K (padded K'); data class; bias; the rule table's choice; outputs compared; mismatches; outputs equal to the correctly rounded y*.

#### 780M (`kmatch.txt`)
| # | variant | shape (C_in x H x W -> C_out x H_out x W_out, kernel, stride, pad, dil) | K (K') | data | bias | rule | outputs | mismatches | = RNE16(y*) |
|---|---|---|---|---|---|---|---|---|---|
| 0 | f32a | in 7x5x7 out 24x5x7 k 1x1 s 1,1 p 0,0 d 1,1 | 7 (32) | normal | on | none | 840 | 0 | 840 |
| 1 | f32a | in 32x8x8 out 64x8x8 k 1x1 s 1,1 p 0,0 d 1,1 | 32 (32) | wide | off | no: 0 picks f32au | 4096 | 0 | 4096 |
| 2 | f32au | in 32x8x8 out 64x8x8 k 1x1 s 1,1 p 0,0 d 1,1 | 32 (32) | wide | on | yes, 0 | 4096 | 0 | 4095 |
| 3 | f32a | in 13x9x9 out 40x9x9 k 3x3 s 1,1 p 1,1 d 1,1 | 117 (160) | subnormal | on | none | 3240 | 0 | 3234 |
| 4 | f32a | in 33x10x9 out 72x5x5 k 3x3 s 2,2 p 1,1 d 1,1 | 297 (352) | cancel | off | none | 1800 | 0 | 1796 |
| 5 | f32a | in 5x11x11 out 8x11x11 k 3x3 s 1,1 p 2,2 d 2,2 | 45 (96) | cancel-x | on | none | 968 | 0 | 966 |
| 6 | f32a | in 40x12x12 out 100x12x12 k 5x5 s 1,1 p 2,2 d 1,1 | 1000 (1024) | normal | off | none | 14400 | 0 | 14254 |
| 7 | f32a | in 3x20x20 out 64x10x10 k 7x7 s 2,2 p 3,3 d 1,1 | 147 (224) | wide | on | none | 6400 | 0 | 6390 |
| 8 | f32a | in 64x7x7 out 130x5x5 k 3x3 s 1,1 p 1,1 d 2,2 | 576 (576) | subnormal | off | no: 2 picks f32au | 3300 | 0 | 3280 |
| 9 | f32au | in 64x7x7 out 130x5x5 k 3x3 s 1,1 p 1,1 d 2,2 | 576 (576) | subnormal | on | yes, 2 | 3300 | 0 | 3279 |
| 10 | f32a | in 96x9x11 out 64x5x9 k 3x3 s 2,1 p 1,0 d 1,1 | 864 (864) | cancel | on | no: 2 picks f32au | 2880 | 0 | 1501 |
| 11 | f32au | in 96x9x11 out 64x5x9 k 3x3 s 2,1 p 1,0 d 1,1 | 864 (864) | cancel | off | yes, 2 | 2880 | 0 | 1313 |
| 12 | f32a | in 1x6x5 out 4x7x7 k 2x3 s 1,1 p 1,2 d 1,1 | 6 (32) | normal | off | none | 196 | 0 | 196 |
| 13 | f32a | in 2x3x3 out 61x3x3 k 1x1 s 2,2 p 1,1 d 1,1 | 2 (32) | wide | on | none | 576 | 0 | 576 |
| 14 | f32a | in 31x8x6 out 33x4x6 k 3x1 s 1,1 p 1,0 d 3,1 | 93 (96) | cancel-x | off | none | 864 | 0 | 863 |
| 15 | f32a | in 128x14x14 out 192x14x14 k 1x1 s 1,1 p 0,0 d 1,1 | 128 (128) | normal | on | no: 0 picks f32au | 37632 | 0 | 37557 |
| 16 | f32au | in 128x14x14 out 192x14x14 k 1x1 s 1,1 p 0,0 d 1,1 | 128 (128) | normal | off | yes, 0 | 37632 | 0 | 37554 |
| 17 | f32a | in 48x17x15 out 24x9x8 k 3x3 s 2,2 p 1,1 d 1,1 | 432 (448) | subnormal | off | none | 1728 | 0 | 1720 |
| 18 | f32a | in 256x8x8 out 64x8x8 k 3x3 s 1,1 p 1,1 d 1,1 | 2304 (2304) | normal | on | no: 2 picks f32au | 4096 | 0 | 4002 |
| 19 | f32au | in 256x8x8 out 64x8x8 k 3x3 s 1,1 p 1,1 d 1,1 | 2304 (2304) | normal | off | yes, 2 | 4096 | 0 | 4026 |
| 20 | f32a | in 2048x6x6 out 72x6x6 k 3x3 s 1,1 p 1,1 d 1,1 | 18432 (18432) | normal | off | none | 2592 | 0 | 2298 |
| 21 | f32au | in 2048x6x6 out 72x6x6 k 3x3 s 1,1 p 1,1 d 1,1 | 18432 (18432) | normal | on | none | 2592 | 0 | 2299 |
| 22 | f32a | in 1820x5x5 out 40x5x5 k 3x3 s 1,1 p 1,1 d 1,1 | 16380 (16384) | wide | on | none | 1000 | 0 | 879 |
| 23 | f32a | in 1023x5x5 out 16x2x2 k 4x4 s 1,1 p 0,0 d 1,1 | 16368 (16384) | subnormal | off | none | 64 | 0 | 55 |
| 24 | f32a | in 9x13x9 out 3x9x4 k 5x5 s 1,2 p 2,1 d 2,1 | 225 (320) | cancel | on | none | 144 | 0 | 144 |
| 25 | f32a | in 64x9x9 out 64x4x4 k 2x2 s 2,2 p 0,0 d 1,1 | 256 (256) | cancel-x | off | none | 1024 | 0 | 1014 |
| 26 | f32au | in 64x9x9 out 64x4x4 k 2x2 s 2,2 p 0,0 d 1,1 | 256 (256) | cancel-x | on | none | 1024 | 0 | 1020 |
| 27 | f32a | in 160x9x9 out 96x5x5 k 3x3 s 1,1 p 0,0 d 2,2 | 1440 (1440) | wide | on | no: 2 picks f32au | 2400 | 0 | 2361 |
| 28 | f32au | in 160x9x9 out 96x5x5 k 3x3 s 1,1 p 0,0 d 2,2 | 1440 (1440) | wide | off | yes, 2 | 2400 | 0 | 2356 |
| 29 | f32a | in 6x6x6 out 250x6x6 k 3x3 s 1,1 p 1,1 d 1,1 | 54 (96) | normal | off | none | 9072 | 0 | 9067 |
| 30 | f32a | in 32x40x40 out 32x20x20 k 3x3 s 2,2 p 1,1 d 1,1 | 288 (288) | subnormal | on | none | 12800 | 0 | 12742 |
| 31 | f32au | in 32x40x40 out 32x20x20 k 3x3 s 2,2 p 1,1 d 1,1 | 288 (288) | subnormal | off | none | 12800 | 0 | 12762 |
| 32 | f32a | in 512x7x7 out 128x7x7 k 1x1 s 1,1 p 0,0 d 1,1 | 512 (512) | cancel | off | no: 0 picks f32au | 6272 | 0 | 3095 |
| 33 | f32au | in 512x7x7 out 128x7x7 k 1x1 s 1,1 p 0,0 d 1,1 | 512 (512) | cancel | on | yes, 0 | 6272 | 0 | 3334 |
| 34 | f32a | in 11x33x1 out 17x33x1 k 1x1 s 1,1 p 0,0 d 1,1 | 11 (32) | normal | on | none | 660 | 0 | 660 |
| 35 | f32a | in 64x8x8 out 64x8x8 k 3x3 s 1,1 p 1,1 d 1,1 | 576 (576) | cancel-far | off | no: 2 picks f32au | 4096 | 0 | 2090 |
| 36 | f32au | in 64x8x8 out 64x8x8 k 3x3 s 1,1 p 1,1 d 1,1 | 576 (576) | cancel-far | on | yes, 2 | 4096 | 0 | 2981 |
| 37 | f32a | in 37x9x7 out 40x5x7 k 3x3 s 2,1 p 1,1 d 1,1 | 333 (384) | cancel-far | on | none | 1400 | 0 | 1390 |
| 38 | f32a | in 256x6x6 out 72x6x6 k 1x1 s 1,1 p 0,0 d 1,1 | 256 (256) | cancel-far | off | no: 0 picks f32au | 2592 | 0 | 620 |
| 39 | f32au | in 256x6x6 out 72x6x6 k 1x1 s 1,1 p 0,0 d 1,1 | 256 (256) | cancel-far | on | yes, 0 | 2592 | 0 | 1065 |
| 40 | f32a | in 18x10x10 out 24x6x6 k 5x5 s 1,1 p 2,2 d 2,2 | 450 (512) | cancel-far | on | none | 864 | 0 | 712 |
| 41 | f32a | in 1024x4x4 out 16x4x4 k 3x3 s 1,1 p 1,1 d 1,1 | 9216 (9216) | cancel-far | off | none | 256 | 0 | 11 |
| 42 | f32au | in 1024x4x4 out 16x4x4 k 3x3 s 1,1 p 1,1 d 1,1 | 9216 (9216) | cancel-far | on | none | 256 | 0 | 50 |
| 43 | f32a | in 4000x3x3 out 8x2x2 k 2x2 s 1,1 p 0,0 d 1,1 | 16000 (16000) | cancel-far | on | none | 32 | 0 | 0 |
| 44 | f32au | in 4000x3x3 out 8x2x2 k 2x2 s 1,1 p 0,0 d 1,1 | 16000 (16000) | cancel-far | off | none | 32 | 0 | 0 |
| 45 | f32a | in 64x8x8 out 64x8x8 k 3x3 s 1,1 p 1,1 d 1,1 | 576 (576) | cancel-step | off | no: 2 picks f32au | 4096 | 0 | 3770 |
| 46 | f32au | in 64x8x8 out 64x8x8 k 3x3 s 1,1 p 1,1 d 1,1 | 576 (576) | cancel-step | on | yes, 2 | 4096 | 0 | 3773 |
| 47 | f32a | in 32x9x9 out 40x9x9 k 1x1 s 1,1 p 0,0 d 1,1 | 32 (32) | cancel-step | on | no: 0 picks f32au | 3240 | 0 | 3139 |
| 48 | f32au | in 32x9x9 out 40x9x9 k 1x1 s 1,1 p 0,0 d 1,1 | 32 (32) | cancel-step | off | yes, 0 | 3240 | 0 | 3130 |
| 49 | f32a | in 48x7x9 out 24x5x5 k 3x3 s 1,2 p 1,1 d 2,1 | 432 (448) | cancel-step | off | none | 600 | 0 | 560 |
| 50 | f32a | in 512x5x5 out 16x5x5 k 3x3 s 1,1 p 1,1 d 1,1 | 4608 (4608) | cancel-step | on | none | 400 | 0 | 338 |
| 51 | f32au | in 512x5x5 out 16x5x5 k 3x3 s 1,1 p 1,1 d 1,1 | 4608 (4608) | cancel-step | off | none | 400 | 0 | 341 |
| 52 | f32a | in 40x16x16 out 48x16x16 k 1x1 s 1,1 p 0,0 d 1,1 | 40 (64) | normal | off | yes, 1 | 12288 | 0 | 12281 |
| 53 | f32a | in 100x10x12 out 200x10x12 k 1x1 s 1,1 p 0,0 d 1,1 | 100 (128) | wide | on | yes, 1 | 24000 | 0 | 23974 |
| 54 | f32a | in 24x24x24 out 96x24x24 k 3x3 s 1,1 p 1,1 d 1,1 | 216 (224) | cancel | off | yes, 3 | 55296 | 0 | 35245 |
| 55 | f32a | in 50x30x24 out 64x28x22 k 3x3 s 1,1 p 1,1 d 2,2 | 450 (480) | subnormal | on | yes, 3 | 39424 | 0 | 39222 |

#### B580 (`kmatch.txt`)
| # | variant | shape (C_in x H x W -> C_out x H_out x W_out, kernel, stride, pad, dil) | K (K') | data | bias | rule | outputs | mismatches | = RNE16(y*) |
|---|---|---|---|---|---|---|---|---|---|
| 0 | f32au | in 16x5x7 out 24x5x7 k 1x1 s 1,1 p 0,0 d 1,1 | 16 (16) | normal | on | none | 840 | 0 | 840 |
| 1 | f32au | in 32x8x8 out 64x8x8 k 1x1 s 1,1 p 0,0 d 1,1 | 32 (32) | wide | off | yes, 1 | 4096 | 0 | 3065 |
| 2 | f32au | in 16x9x9 out 40x9x9 k 3x3 s 1,1 p 1,1 d 1,1 | 144 (144) | subnormal | on | yes, 0 | 3240 | 0 | 2716 |
| 3 | f32au | in 48x10x9 out 72x5x5 k 3x3 s 2,2 p 1,1 d 1,1 | 432 (432) | cancel | off | yes, 0 | 1800 | 0 | 1800 |
| 4 | f32au | in 16x11x11 out 8x11x11 k 3x3 s 1,1 p 2,2 d 2,2 | 144 (144) | cancel-x | on | none | 968 | 0 | 968 |
| 5 | f32au | in 32x12x12 out 100x12x12 k 5x5 s 1,1 p 2,2 d 1,1 | 800 (800) | normal | off | yes, 0 | 14400 | 0 | 13130 |
| 6 | f32au | in 16x20x20 out 64x10x10 k 7x7 s 2,2 p 3,3 d 1,1 | 784 (784) | wide | on | yes, 0 | 6400 | 0 | 3548 |
| 7 | f32au | in 64x7x7 out 130x5x5 k 3x3 s 1,1 p 1,1 d 2,2 | 576 (576) | subnormal | off | yes, 0 | 3300 | 0 | 2065 |
| 8 | f32au | in 96x9x11 out 64x5x9 k 3x3 s 2,1 p 1,0 d 1,1 | 864 (864) | cancel | on | yes, 0 | 2880 | 0 | 2876 |
| 9 | f32au | in 16x6x5 out 4x7x7 k 2x3 s 1,1 p 1,2 d 1,1 | 96 (96) | normal | off | none | 196 | 0 | 196 |
| 10 | f32au | in 16x3x3 out 61x3x3 k 1x1 s 2,2 p 1,1 d 1,1 | 16 (16) | wide | on | none | 576 | 0 | 571 |
| 11 | f32au | in 48x8x6 out 33x4x6 k 3x1 s 1,1 p 1,0 d 3,1 | 144 (144) | cancel-x | off | yes, 0 | 864 | 0 | 864 |
| 12 | f32au | in 128x14x14 out 192x14x14 k 1x1 s 1,1 p 0,0 d 1,1 | 128 (128) | normal | on | yes, 1 | 37632 | 0 | 37478 |
| 13 | f32au | in 48x17x15 out 24x9x8 k 3x3 s 2,2 p 1,1 d 1,1 | 432 (432) | subnormal | off | none | 1728 | 0 | 1131 |
| 14 | f32au | in 256x8x8 out 64x8x8 k 3x3 s 1,1 p 1,1 d 1,1 | 2304 (2304) | normal | on | yes, 0 | 4096 | 0 | 3432 |
| 15 | f32au | in 2048x6x6 out 72x6x6 k 3x3 s 1,1 p 1,1 d 1,1 | 18432 (18432) | normal | off | yes, 0 | 2592 | 0 | 1104 |
| 16 | f32au | in 1824x5x5 out 40x5x5 k 3x3 s 1,1 p 1,1 d 1,1 | 16416 (16416) | wide | on | yes, 0 | 1000 | 0 | 148 |
| 17 | f32au | in 1024x5x5 out 16x2x2 k 4x4 s 1,1 p 0,0 d 1,1 | 16384 (16384) | subnormal | off | none | 64 | 0 | 10 |
| 18 | f32au | in 16x13x9 out 3x9x4 k 5x5 s 1,2 p 2,1 d 2,1 | 400 (400) | cancel | on | none | 144 | 0 | 144 |
| 19 | f32au | in 64x9x9 out 64x4x4 k 2x2 s 2,2 p 0,0 d 1,1 | 256 (256) | cancel-x | off | none | 1024 | 0 | 1024 |
| 20 | f32au | in 160x9x9 out 96x5x5 k 3x3 s 1,1 p 0,0 d 2,2 | 1440 (1440) | wide | on | yes, 0 | 2400 | 0 | 916 |
| 21 | f32au | in 16x6x6 out 250x6x6 k 3x3 s 1,1 p 1,1 d 1,1 | 144 (144) | normal | off | yes, 0 | 9072 | 0 | 8998 |
| 22 | f32au | in 32x40x40 out 32x20x20 k 3x3 s 2,2 p 1,1 d 1,1 | 288 (288) | subnormal | on | yes, 0 | 12800 | 0 | 9429 |
| 23 | f32au | in 512x7x7 out 128x7x7 k 1x1 s 1,1 p 0,0 d 1,1 | 512 (512) | cancel | off | yes, 1 | 6272 | 0 | 6264 |
| 24 | f32au | in 16x33x1 out 17x33x1 k 1x1 s 1,1 p 0,0 d 1,1 | 16 (16) | normal | on | none | 660 | 0 | 655 |
| 25 | f32au | in 80x12x12 out 48x12x12 k 3x3 s 1,1 p 1,1 d 1,1 | 720 (720) | normal | off | yes, 0 | 6912 | 0 | 6195 |
| 26 | f32au | in 16x6x6 out 16x6x6 k 3x3 s 1,1 p 1,1 d 1,1 | 144 (144) | cancel-x | on | none | 576 | 0 | 575 |
| 27 | f32au | in 32x10x10 out 200x10x10 k 1x1 s 1,1 p 0,0 d 1,1 | 32 (32) | subnormal | off | yes, 1 | 20000 | 0 | 17673 |
| 28 | f32au | in 64x9x9 out 40x5x5 k 5x5 s 2,2 p 2,2 d 1,1 | 1600 (1600) | cancel | on | yes, 0 | 1000 | 0 | 999 |
| 29 | f32au | in 208x5x7 out 64x5x5 k 3x3 s 1,1 p 1,1 d 1,2 | 1872 (1872) | wide | off | yes, 0 | 1600 | 0 | 566 |
| 30 | f32au | in 16x9x9 out 5x9x9 k 7x7 s 1,1 p 3,3 d 1,1 | 784 (784) | normal | on | none | 648 | 0 | 640 |
| 31 | f32au | in 4096x3x3 out 8x2x2 k 2x2 s 1,1 p 0,0 d 1,1 | 16384 (16384) | normal | off | none | 32 | 0 | 16 |
| 32 | f32au | in 64x8x8 out 64x8x8 k 3x3 s 1,1 p 1,1 d 1,1 | 576 (576) | cancel-far | on | yes, 0 | 4096 | 0 | 3775 |
| 33 | f32au | in 48x9x7 out 40x5x7 k 3x3 s 2,1 p 1,1 d 1,1 | 432 (432) | cancel-far | off | yes, 0 | 1400 | 0 | 1231 |
| 34 | f32au | in 256x6x6 out 72x6x6 k 1x1 s 1,1 p 0,0 d 1,1 | 256 (256) | cancel-far | on | yes, 1 | 2592 | 0 | 2217 |
| 35 | f32au | in 32x10x10 out 24x6x6 k 5x5 s 1,1 p 2,2 d 2,2 | 800 (800) | cancel-far | off | none | 864 | 0 | 763 |
| 36 | f32au | in 1024x4x4 out 16x4x4 k 3x3 s 1,1 p 1,1 d 1,1 | 9216 (9216) | cancel-far | on | none | 256 | 0 | 189 |
| 37 | f32au | in 4000x3x3 out 8x2x2 k 2x2 s 1,1 p 0,0 d 1,1 | 16000 (16000) | cancel-far | off | none | 32 | 0 | 17 |
| 38 | f32au | in 64x8x8 out 64x8x8 k 3x3 s 1,1 p 1,1 d 1,1 | 576 (576) | cancel-step | on | yes, 0 | 4096 | 0 | 3485 |
| 39 | f32au | in 32x9x9 out 40x9x9 k 1x1 s 1,1 p 0,0 d 1,1 | 32 (32) | cancel-step | off | yes, 1 | 3240 | 0 | 2916 |
| 40 | f32au | in 48x7x9 out 24x5x5 k 3x3 s 1,2 p 1,1 d 2,1 | 432 (432) | cancel-step | on | none | 600 | 0 | 505 |
| 41 | f32au | in 512x5x5 out 16x5x5 k 3x3 s 1,1 p 1,1 d 1,1 | 4608 (4608) | cancel-step | off | none | 400 | 0 | 326 |

## 5. Error bound

Precondition for all three theorems: the inputs, weights and bias are finite fp16 and the
stored output y is finite. Theorems 1 and 2 bound the fp32 accumulator acc of one output
element, Theorem 3 the stored fp16 y. They are stated with the fitted parameters; the symbolic
form (F, L) is given after each proof. Both models are exactly those of `FINDINGS-item2.md`,
`fitted.rs`.

### 5.0 Facts used

(R) Rounding to nearest even to fp32. Let x be a real with |x| ≥ 2^-126 and RNE(x) finite
(no overflow). Then both |RNE(x) - x| ≤ u |x| and |RNE(x) - x| ≤ u |RNE(x)|. Proof: let
2^e ≤ |x| < 2^(e+1), so the spacing there is 2^(e-23) and the error is at most half of it,
2^(e-24) = u 2^e ≤ u |x|. The result satisfies |RNE(x)| ≥ 2^e (it is 2^e or above, also when x
rounds up to 2^(e+1)), so the same 2^(e-24) is ≤ u |RNE(x)|. The first form is *input-relative*,
the second *result-relative*. Theorems 1 and 2 use the result-relative form, because the
quantity bounded inductively is |s_m|; Theorem 3 uses the input-relative form, because
|acc + bias| ≤ |y*| + E_acc is known before the rounding. Both are valid for the same
roundings, so the switch needs no further argument. (If |x| < 2^-126 or RNE(x) is infinite,
neither form is claimed; (Z) and (P) exclude both.)

(H) RNE to fp16 with gradual underflow, finite result: |RNE16(t) - t| ≤ u16 |t| if |t| ≥ 2^-14,
else ≤ 2^-25 (half the subnormal spacing 2^-24). So always |RNE16(t) - t| ≤ u16 |t| + 2^-25.

(P) Persistence of fp32 infinity (finite fp16 inputs). In both fitted models, once a value of
the accumulator chain is ±inf (a pair result of the 780M, a step result of the B580), every later
value of that chain is the same infinity: the model keeps the special state `Inf` and only
`add_special` with an opposite infinity or a NaN could change it, and finite inputs give
neither (`model.rs`, `Model::eval`: the `Acc::Inf` branches before and inside the group loop;
the first-step input `C` of the next step is decoded as `Op::Inf` and returned as `inf`).
It is tested by `bound::tests::rdna3_accumulator_exceeds_naive_ceiling` (the second half).
Consequences:
- If the final acc is finite, every intermediate accumulator value (all s_m, all s_n) is
  finite, so no fp32 rounding in the chain overflowed.
- If y is finite, acc is finite: acc = ±inf would give t = RNE32(acc + bias) = ±inf and y = ±inf.
- The proofs use no a priori ceiling on |acc|. In particular |acc| ≤ K' · 65504² does *not*
  hold: with 32,832 products all equal to 65504² the 780M model returns
  140,874,793,091,072, above K' · 65504² = 140,874,692,493,312 (the accumulated roundings go
  upward; `bound::tests::rdna3_accumulator_exceeds_naive_ceiling`). That case has an fp16
  output overflow, so it is outside the precondition, but it shows why the ceiling cannot be
  used as an auxiliary inequality.

(Z) No fp32 subnormal arises in the accumulator (given (P), nothing overflows). Products of
fp16 values are multiples of 2^-48 and have field exponent ea + eb ≥ -28.
- 780M: in every pair with a nonzero product, the cut exponent satisfies E ≥ -28 (E is a
  maximum that includes the exponent of that product). All terms and offsets are multiples of
  g = 2^(E-24) ≥ 2^-52. In a pair without a nonzero product the cut exponent is that of the
  accumulator (E = e_s - 2, g = 2^(e_s-26)) or there is no nonzero term at all (δ = 0, no
  offsets). With a nonzero normal accumulator s and only -0 products or a negative s, the
  offsets total at most 2g = 2^(e_s-25) in magnitude. That is a quarter of the spacing above
  |s|; when |s| is a power of two and the offsets move toward zero, it is exactly half of the
  (smaller) spacing below |s|, a tie that RNE resolves to s itself (even significand). So the
  accumulator is returned
  unchanged (the test `rdna3_c_only_pairs_return_c` covers 2^0, and the extremes). By induction
  from C = +0, every accumulator value is a multiple of 2^-52.
- B580: the cut is at 2^(E_j-27) ≥ 2^-55 (flushed inputs leave only normal factors, so E_j ≥ -28)
  and C is added exactly, so every accumulator value is a multiple of 2^-55.
- (RNE to fp32 of a nonzero multiple x of 2^-q is again a multiple of 2^-q: either x is exact
  in fp32 or its ulp is a power of two ≥ 2^-q.)
- Hence a nonzero |acc| ≥ 2^-55 > 2^-126, and acc + bias (bias a multiple of 2^-24) is zero or
  normal as well.
- So (R) applies to every rounding of the chain and of the epilogue, and the FTZ settings of the
  models (subnormal C, subnormal output) never act. Only the B580's flushing of subnormal
  *inputs* matters.

### 5.1 Theorem 1 (780M accumulator)

Let K' be the padded K, P = K'/2 the number of pairs, π_m = a_{2m-1} b_{2m-1} + a_{2m} b_{2m}
(exact), w_m = max ŵ_i over the nonzero products of pair m (0 if none), M = Σ_m w_m, and
γ = (3P - 1) u / 2 < 1. Then

  |acc - Σ_i a_i b_i| ≤ (γ S + 3 u M) / (1 - γ).

Without subnormal inputs, w_m ≤ max |a_i b_i| over the pair, so M ≤ S and the
bound is at most (γ + 3u) S / (1 - γ) ≈ (3/4) K' u S.

*Proof.* The model (`fitted::rdna3`, `Model::eval`) computes one chain over all K' products in
kernel order, s_0 = +0 and for m = 1..P:

  x_m = s_{m-1} + π_m + δ_m (exact), s_m = RNE32(x_m),

where δ_m is the error of the fused pair:
- The three terms (accumulator s_{m-1}, two products) are cut to multiples of g = 2^(E-24),
  E = max(e_s - 2, e_1, e_2), over the nonzero terms (e_s: exponent of s_{m-1}; e_k = ea + eb).
- Each term is cut toward zero (RZ).
- A negative (or -0) product then gets -g, and a negative accumulator gets +2g (the
  one's-complement offsets).

So a product's error is in [-g, 0] whatever its sign: cut toward zero makes a negative
product larger by less than g, and the offset subtracts g. The accumulator's error is in
(-g, 0] if s_{m-1} ≥ 0 and in [2g, 3g) if s_{m-1} < 0.

Case A, E = e_s - 2 (the accumulator sets the alignment). s_{m-1} is an fp32 normal, a
multiple of 2^(e_s - 23), which is a multiple of g = 2^(e_s - 26). Its cut is exact, so
δ_m ∈ [-2g, 0] or [0, 2g] and |δ_m| ≤ 2g = 2^(e_s - 25) ≤ (u/2) |s_{m-1}|.

Case B, E = max(e_1, e_2) > e_s - 2. Then g = u 2^E = u w_m, and δ_m ∈ (-3g, 0] or [0, 3g),
so |δ_m| < 3 u w_m.

If the pair has a nonzero accumulator and no nonzero product (only +0 or -0 products), then E = e_s - 2
and case A applies, with products contributing offsets only. If it has no nonzero term at all,
no alignment exists, no offset is added and δ_m = 0. In every case

  |δ_m| ≤ 3 u w_m + (u/2) |s_{m-1}|. (1)

Let e_m = s_m - Σ_{j≤m} π_j and Ē = max_m |e_m|. By (P) every s_m is finite (the final acc is), by (Z) every nonzero x_m is normal, and by (R) (result-relative), s_m = x_m + ρ_m
with |ρ_m| ≤ u |s_m| ≤ u (S + Ē), since |s_m| ≤ |Σ_{j≤m} π_j| + |e_m| ≤ S + Ē. Then
e_m = e_{m-1} + δ_m + ρ_m and e_0 = 0. With (1), s_0 = 0 and |s_{m-1}| ≤ S + Ē:

  |e_m| ≤ Σ_{j≤P} (|δ_j| + |ρ_j|) ≤ 3uM + (P - 1)(u/2)(S + Ē) + P u (S + Ē) = 3uM + γ (S + Ē).

This holds for every m, hence for Ē, and Ē (1 - γ) ≤ γ S + 3uM. acc = s_P. ∎

Symbolic form. With F the cut width, the accumulator aligned 2 below its exponent (F ≥ 21, so
that it lies on the grid) and groups of L products rounded to fp32 after every group, the
same steps give:
- |δ| ≤ max(L, 2) 2^(-2-F) |s| when the accumulator sets the alignment;
- |δ| < max(L + 1, 3) 2^-F w when a product sets it;
- γ = (K'/L) u + (K'/L - 1) max(L, 2) 2^(-2-F).

With L = 2 and F = 24 this is Theorem 1.

### 5.2 Theorem 2 (B580 accumulator)

Let N = K'/16 (K steps; one coopMatMulAdd per step), w_n = max ŵ_i over the products of step n
whose factors are both nonzero normal fp16 (0 if none), M16 = Σ_n w_n, S_sub = Σ|a_i b_i| over
products with a subnormal factor, and γ = N u < 1. Then

  |acc - Σ_i a_i b_i| ≤ (γ (S - S_sub) + (19/8) u M16) / (1 - γ) + S_sub.

Without subnormal inputs, S_sub = 0 and M16 ≤ S, so the bound is at most
(N + 19/8) u S / (1 - N u) ≈ (K'/16) u S.

*Proof.* The model (`fitted::xe2`) flushes subnormal inputs, so products with a subnormal
factor are 0. Write T'_n for the exact sum of the kept products of steps 1..n. Step n starts
from s_{n-1} (fp32; the step's own sum starts empty, `CMode::Last`) and processes its 16
products in 4 groups of 4, in order. Let r_j be the running sum before group j (r_1 absent) and
ε_j its carried exponent:
- group 1: the kept nonzero products are cut to multiples of 2^(E_1 - 27), E_1 = the largest
  exponent ea + eb among them (floor cut, error in (-2^(E_1-27), 0] per term);
- group j ≥ 2: the terms are r_j (if it is nonzero) and the 4 products; they are cut to
  multiples of 2^(E_j - 27), E_j = the largest exponent among the nonzero terms, where r_j has
  the exponent ε_j. The cut sums are added exactly: r_{j+1} is that sum, and ε_{j+1} = E_j if
  r_{j+1} ≠ 0. **If r_{j+1} = 0 exactly the model carries no exponent** (`model.rs`,
  `e: if w.is_zero() { None } ...`), so ε_{j+1} is absent and E_{j+1} comes from the products of
  group j + 1 alone;
- after the 4 groups, s_{n-1} is added exactly to r_5 and the result is rounded once to fp32.

The cut exponents are therefore *not* monotone in j. Example: group 1 has the products
(1, -1, 0, 0), exponent 0, sum exactly 0; group 2 has (2^-28, 0, 0, 0), alone, exponent -28
(`bound::tests::xe2_step_lemma_nonmonotone_exponents` starts from this witness and then checks
the step lemma below on random steps; the counter it prints is explained in section 6 and is
not a count of exponent resets). Without the reset the product 2^-28 would be cut to 0 on the
grid 2^-27 and the witness would not return 2^-28, which the test asserts. The proof needs only
the pointwise bound

  (E) E_j ≤ log2 w_n for every group j of step n that cuts anything.

Proof of (E) by induction on j: ε_j is either absent or equal to some earlier E_i (i < j), which
satisfies (E) by the induction hypothesis; and the exponents of the kept nonzero products of group
j are, by the definition of w_n, at most log2 w_n (they are products of two nonzero normal
fp16 values, with exponent ea + eb, exactly the quantity w_n maximises). E_j is the maximum of
these, so (E) holds.

Each cut term has error in (-2^(E_j-27), 0] ⊂ (-2^(log2 w_n - 27), 0] by (E). The number of cut
terms is at most 4 (group 1) + 5 + 5 + 5 (the carried sum counts as one term in each later
group) = 19. The carried sum is cut again in a later group, and the exact cut value of a term is
what enters the sum, so the step's total cut error is the sum of the cut errors of those 19
terms. Hence

  |δ_n| < 19 · 2^(log2 w_n - 27) = (19/8) u w_n

(δ_n = 0 if the step has no kept nonzero product: nothing is cut). Then
x_n = s_{n-1} + (kept products of step n) + δ_n and s_n = RNE32(x_n) = x_n + ρ_n.

Let e'_n = s_n - T'_n and Ē = max |e'_n|. By (P) every s_n is finite, by (Z) every nonzero x_n
is normal, and by (R) (result-relative) |ρ_n| ≤ u |s_n| ≤ u (S - S_sub + Ē), since
|s_n| ≤ |T'_n| + |e'_n|. Summing e'_n = e'_{n-1} + δ_n + ρ_n gives
Ē ≤ (19/8) u M16 + N u (S - S_sub + Ē). Finally |acc - Σ a_i b_i| ≤ |e'_N| + S_sub. ∎

Symbolic form. With groups of L products (L dividing 16), cut width F (floor), the running sum
carried at the running maximum exponent, C added exactly and one RNE per step of 16, the
cut error per step is below (16 + 16/L - 1) 2^-F w_n (16 products plus 16/L - 1 carried sums), using the pointwise
bound (E), which does not depend on the order of the cut exponents. With L = 4 and F = 27 this is 19 · 2^-27.

### 5.3 Theorem 3 (output element)

Let E_acc be the accumulator error (or its bound from Theorem 1 or 2) and y* = Σ a_i b_i + bias.
If y is finite (equivalently, |RNE32(acc + bias)| < 65520), then

  |y - y*| ≤ E_acc + (u + u16) (|y*| + E_acc) / (1 - u) + 2^-25.

*Proof.* The kernel computes t = RNE32(acc + bias) (G:427-429; bias is fp16, exact in fp32; the
emulator's epilogue, which matches the device bit for bit, takes this single fp32 rounding) and
y = round_to_f16(t) = RNE16(t), with gradual underflow (section 3). The epilogue is the
identity, and the f16 conversion and the store are exact on y. y finite gives acc finite by (P)
and t finite with |t| < 65520. The sum acc + bias is a multiple of 2^-55 (acc) and nonzero values
are normal, so (R) applies.
- |acc + bias| ≤ |y*| + |acc - Σ| ≤ |y*| + E_acc, where y* = Σ a_i b_i + bias.
- By (R), input-relative: |t - (acc + bias)| ≤ u |acc + bias| ≤ u (|y*| + E_acc), and
  |t| ≤ (1 + u) |acc + bias| ≤ (1 + u)(|y*| + E_acc).
  (The result-relative form would give |t| ≤ |acc + bias| / (1 - u) as well; either is enough.)
- By (H), |y - t| ≤ u16 |t| + 2^-25 ≤ u16 (1 + u)(|y*| + E_acc) + 2^-25.
- Add |acc - Σ a_i b_i| ≤ E_acc. The total is
  E_acc + (u + u16 (1 + u)) (|y*| + E_acc) + 2^-25, and u + u16 (1 + u) ≤ (u + u16)/(1 - u). ∎

In terms of S and |bias| alone, |y*| ≤ S + |bias|.

Without a bias, the bias texels are +0 and t = acc. The bound still holds, one fp32 rounding
looser than needed.

The code that evaluates the bounds is `conv::acc_bound` and `conv::out_bound`, from the
quantities of `conv::Bound::new`. It multiplies the result by 1 + 10^-12 to cover the f64
evaluation of the formula. S, S_sub, M and |y*| are computed exactly in integers and
converted once.

## 6. Property test of the bound against the emulator

`probes/src/bound.rs`, `probes kbound` and the test `bound::tests::bound_holds`
(10^6 checked cases per model in `cargo test --release`). Case i is seeded by i alone. A case
whose fp16 output y is ±inf fails Theorem 3's precondition: it is counted and replaced by the next
index, until 10^6 cases have been checked against both bounds (the test asserts exactly 10^6).
For each case:
- a random shape: kernel 1..7 x 1..7, stride and dilation 1..2, padding 0..2, C_out 1..8;
  K = 2^lk with lk uniform in 0..13, and 14..16 for one case in 256 (K' up to 65,856);
  C_in a multiple of 16 for the B580 (TAP_UNIFORM);
- one of 10 data classes in rotation: U(0,1], U[-1,1], normal, wide, cancel, cancel-x,
  subnormal, decay (positive, 2^3 decaying to 2^-14 along the channels, so later products are
  cut against a large accumulator), negzero (half the input -0, bias -0), zerosum (groups of 4 channels of four kinds: x w + x (-w) with two zero products, so the kept products of the group sum to exactly 0 (the model drops its carried exponent only if the running sum after the cut is also 0); one tiny product 2^-14 · 2^-14 alone; two exact cancelling pairs; random);
- a random output element, emulated by the same code as `kmatch`;
- the check of |acc - Σ| against Theorem 1 or 2 and of |y - y*| against Theorem 3.

Targeted lemma tests, in `cargo test --release` (output in `cargo-test.txt`), 10^6 random cases
each, 0 violations:
- `xe2_step_lemma_nonmonotone_exponents`: one B580 coopMatMulAdd step on its own, with groups
  of the kinds above (zero-sum groups, a tiny group after a large one, subnormal factors,
  random C including ±0), against |s - (c + Σ kept)| ≤ (19/8) u w_n + u |s|, the step lemma of
  Theorem 2. It starts from the witness (1, -1, 0, 0), (2^-28, 0, 0, 0), whose cut exponents
  are 0 and -28 (asserted: the step returns 2^-28 exactly). Its printed counter "steps with a
  zero-sum group" is 577,768 of the 10^6 random steps (`cargo-test.txt`). It counts steps in
  which at least one of the 4 groups has a nonzero kept product (both factors normal) and
  the kept products of that group alone, computed in exact arithmetic, sum to 0 (`bound.rs`,
  the `zero_drop` counter). It does not look at the incoming running sum or at the floor cut,
  and a reset needs the running sum after the cut to be 0, which a nonzero incoming sum or
  the cut can prevent. So the counter shows that cancelling groups are frequent in the
  generated steps; it does not show how many steps take the exponent-reset branch of the
  model. The reset branch is exercised by the explicit witness, and Theorem 2 does not
  depend on how often it occurs (the pointwise bound (E) holds either way). Worst ratio of error to bound: 0.998. This ratio includes the fp32 rounding allowance
  u |s| in the denominator and is not evidence that the coefficient 19 is attained: in every
  active group at least one term is already on the cut grid (a product that sets the group
  exponent E_j is a multiple of 2^(E_j-20); a carried sum that sets it is on the grid from the
  preceding group), so a sharper count of cuts than 3 + 4 + 4 + 4 = 15 is plausible (an
  argument, not tested here). Theorem 2 uses 19, which is valid; its tightness is not claimed.
- `rdna3_pair_lemma`: one 780M fused pair with a random accumulator, against inequality (1)
  of Theorem 1 with the result-relative rounding term: |s' - (s + π)| ≤ 3 u w + (u/2)|s| + u |s'|.
  Worst ratio 0.991.
- `rdna3_accumulator_exceeds_naive_ceiling`: the 32,832 equal products of section 5.0 and the
  persistence of ±inf (P).

Measured (`kbound.txt`; local and host runs give identical results):

| Model | Cases checked | Cases drawn | y = inf (precondition fails, replaced) | Violations (acc / out) | max \|acc - Σ\| / bound | max \|y - y*\| / bound |
|---|---|---|---|---|---|---|
| rdna3 (780M) | 1,000,000 | 1,000,131 | 131 | 0 / 0 | 0.203 | 0.9994 |
| xe2 (B580) | 1,000,000 | 1,000,131 | 131 | 0 / 0 | 1.000 (0.999997) | 0.9924 |

The largest ratios per class are listed in `kbound.txt`. The tightest cases:
- 780M: output 0.9994 (zerosum class: y* tiny, the fp16 subnormal rounding term 2^-25 dominates; the decay class gives 0.9963).
- B580 accumulator 0.999997: the flushed products, |acc - Σ| = S_sub up to the cut, which is
  the S_sub term of Theorem 2, attained. In the classes without subnormal factors the largest
  B580 accumulator ratios are 0.0086 (cancel), 0.21 (cancel-x), 0.41 (zerosum) and 0.70 (decay).
- On the 780M the accumulator bound is not tight (max 0.20): the worst case assumes every pair
  loses 3 u w_m and every rounding u, all with the same sign.

## 7. Probe 10: error growth in K with the real kernel

**Measured** on both devices with the rule-preferred variant (780M f32au, B580 flf32au): the
fp16 outputs. The fp32 accumulator errors below are **emulated** (the emulator reproduces the
device's fp16 outputs bit for bit in all these cases, which supports but does not prove that
its accumulator matches at K up to 65,536).

**Selection limits (what is a direct kernel run).** The harness forces the shipped variant for
every K of the sweep; it does not ask the PR's selection table. For these shapes (4x4 kernel, so
the `kOther` rules, N = C_out = 64, M = 64, C_in = K/16) the rules of
`Conv2dWmmaFamily.cpp:67-82` (the K ranges are exclusive at the top: F:70) select the 780M
variant `f32au` for K < 12,288 and the B580 variant for K < 24,576. So the points
K = 2^14, 2^15, 2^16 on the 780M and K = 2^15, 2^16 on the B580 are **direct kernel runs
outside the selection table**: the shipped SPIR-V runs there, but the PR would not dispatch it
for these K. They are kept because the question
of probe 10 is the error growth of the kernel itself; the theorems cover them as well. The
points K = 2^9..2^13 (780M) and 2^9..2^14 (B580) are inside the selection ranges.
- Shape: 11x11 input, 4x4 kernel, stride 1, no padding, so 8x8 outputs (M = 64). C_out = 64,
  C_in = K/16, bias off.
- K = 2^9 .. 2^16, two data sets: all-positive U(0,1] and zero-mean U[-1,1]. Every value is
  RNE to fp16, with a fixed seed.
- 4096 outputs per (K, data set). Metric r = |y - y*| / S per output.
- "bound" is the per-output bound of Theorems 1-3. "device = emulator" compares device bits
  with the emulator.
- The accumulator columns are not measured: the device does not expose acc, so they come
  from the emulator, whose fp16 outputs equal the device's in every case shown.
- fp32 seq: the exact products summed in K order in IEEE fp32 on the CPU. Ada: `fitted::ada()`
  (L = 8, F = 24, RZ, MMA-Sim Table III, literature parameters; emulated, not measured) in the
  same kernel order and step structure.

780M (`p10.txt`, f32au):

| K | data | device max r | device mean r | bound max B/S | max \|y-y*\|/B | violations | device = emulator | device = RNE16(y*) | acc max (mean) /S | fp32 seq acc max (mean) /S | Ada acc max (mean) /S |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 512 | U(0,1] | 4.8380e-4 | 1.7561e-4 | 5.1127e-4 | 0.9463 | 0 | 4096/4096 | 4093/4096 | 1.6570e-6 (8.9143e-7) | 1.1798e-6 (2.4169e-7) | 6.2383e-6 (5.1420e-6) |
| 512 | U[-1,1] | 6.1433e-5 | 8.2927e-6 | 1.2676e-4 | 0.7067 | 0 | 4096/4096 | 4072/4096 | 3.5920e-7 (7.3892e-8) | 1.6941e-7 (1.6195e-8) | 3.0555e-7 (3.9211e-8) |
| 1024 | U(0,1] | 4.8931e-4 | 1.8173e-4 | 5.3417e-4 | 0.9160 | 0 | 4096/4096 | 4077/4096 | 3.2666e-6 (2.0720e-6) | 1.8159e-6 (3.4451e-7) | 1.1909e-5 (1.0829e-5) |
| 1024 | U[-1,1] | 5.7504e-5 | 5.8966e-6 | 1.1828e-4 | 0.5179 | 0 | 4096/4096 | 4051/4096 | 4.7772e-7 (1.0692e-7) | 1.7323e-7 (1.6607e-8) | 3.3708e-7 (5.5776e-8) |
| 2048 | U(0,1] | 4.9077e-4 | 2.0359e-4 | 5.7998e-4 | 0.8462 | 0 | 4096/4096 | 4069/4096 | 6.4691e-6 (4.5420e-6) | 2.4268e-6 (4.8932e-7) | 2.4383e-5 (2.2361e-5) |
| 2048 | U[-1,1] | 3.0119e-5 | 4.1856e-6 | 1.4805e-4 | 0.2434 | 0 | 4096/4096 | 4002/4096 | 6.8976e-7 (1.4762e-7) | 1.3235e-7 (1.6524e-8) | 5.2786e-7 (7.5651e-8) |
| 4096 | U(0,1] | 4.9668e-4 | 1.6073e-4 | 6.7160e-4 | 0.7395 | 0 | 4096/4096 | 4019/4096 | 1.1666e-5 (9.5259e-6) | 3.3354e-6 (6.7247e-7) | 4.7396e-5 (4.5154e-5) |
| 4096 | U[-1,1] | 2.4819e-5 | 2.8912e-6 | 2.1592e-4 | 0.1159 | 0 | 4096/4096 | 3932/4096 | 9.0052e-7 (2.1426e-7) | 1.8037e-7 (1.6813e-8) | 5.6410e-7 (1.0854e-7) |
| 8192 | U(0,1] | 5.0492e-4 | 2.0658e-4 | 8.5489e-4 | 0.5906 | 0 | 4096/4096 | 3997/4096 | 2.2380e-5 (1.9649e-5) | 5.6897e-6 (9.5668e-7) | 9.5404e-5 (9.1022e-5) |
| 8192 | U[-1,1] | 2.4198e-5 | 2.0618e-6 | 3.9928e-4 | 0.0606 | 0 | 4096/4096 | 3778/4096 | 1.6164e-6 (2.9663e-7) | 1.4338e-7 (1.6929e-8) | 8.9613e-7 (1.4963e-7) |
| 16384 | U(0,1] | 5.2719e-4 | 2.1077e-4 | 1.2217e-3 | 0.4315 | 0 | 4096/4096 | 3906/4096 | 4.5488e-5 (3.9953e-5) | 6.3454e-6 (1.3268e-6) | 1.8782e-4 (1.8278e-4) |
| 16384 | U[-1,1] | 1.4957e-5 | 1.4747e-6 | 7.5201e-4 | 0.0200 | 0 | 4096/4096 | 3534/4096 | 2.2193e-6 (4.1333e-7) | 1.8514e-7 (1.6799e-8) | 1.1965e-6 (2.0872e-7) |
| 32768 | U(0,1] | 5.6680e-4 | 1.8138e-4 | 1.9561e-3 | 0.2898 | 0 | 4096/4096 | 3552/4096 | 8.6315e-5 (8.0531e-5) | 9.3669e-6 (1.8948e-6) | 3.7212e-4 (3.6532e-4) |
| 32768 | U[-1,1] | 9.1301e-6 | 1.1755e-6 | 1.4830e-3 | 0.0062 | 0 | 4096/4096 | 3219/4096 | 2.9977e-6 (5.9185e-7) | 1.6938e-7 (1.6398e-8) | 1.5950e-6 (2.9812e-7) |
| 65536 | U(0,1] | 6.4785e-4 | 2.1939e-4 | 3.4281e-3 | 0.1890 | 0 | 4096/4096 | 3021/4096 | 1.7010e-4 (1.6190e-4) | 1.3286e-5 (2.6866e-6) | 7.4436e-4 (7.3140e-4) |
| 65536 | U[-1,1] | 9.1120e-6 | 1.0544e-6 | 2.9491e-3 | 0.0031 | 0 | 4096/4096 | 2536/4096 | 3.9711e-6 (8.3805e-7) | 2.5212e-7 (1.6302e-8) | 2.0487e-6 (4.2081e-7) |

B580 (`p10.txt`):

| K | data | device max r | device mean r | bound max B/S | max \|y-y*\|/B | violations | device = emulator | device = RNE16(y*) | acc max (mean) /S | fp32 seq acc max (mean) /S | Ada acc max (mean) /S |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 512 | U(0,1] | 4.8380e-4 | 1.7561e-4 | 4.9030e-4 | 0.9868 | 0 | 4096/4096 | 4096/4096 | 2.9903e-7 (6.1131e-8) | 1.1798e-6 (2.4169e-7) | 6.2383e-6 (5.1420e-6) |
| 512 | U[-1,1] | 6.1433e-5 | 8.2922e-6 | 1.0588e-4 | 0.9319 | 0 | 4096/4096 | 4095/4096 | 4.2659e-7 (7.2793e-9) | 1.6941e-7 (1.6195e-8) | 3.0555e-7 (3.9211e-8) |
| 1024 | U(0,1] | 4.8583e-4 | 1.8172e-4 | 4.9231e-4 | 0.9871 | 0 | 4096/4096 | 4096/4096 | 3.4593e-7 (8.5174e-8) | 1.8159e-6 (3.4451e-7) | 1.1909e-5 (1.0829e-5) |
| 1024 | U[-1,1] | 5.7504e-5 | 5.8956e-6 | 7.6275e-5 | 0.8346 | 0 | 4096/4096 | 4089/4096 | 2.2323e-7 (9.6464e-9) | 1.7323e-7 (1.6607e-8) | 3.3708e-7 (5.5776e-8) |
| 2048 | U(0,1] | 4.8795e-4 | 2.0356e-4 | 4.9610e-4 | 0.9838 | 0 | 4096/4096 | 4096/4096 | 6.0210e-7 (1.2415e-7) | 2.4268e-6 (4.8932e-7) | 2.4383e-5 (2.2361e-5) |
| 2048 | U[-1,1] | 3.0119e-5 | 4.1825e-6 | 6.4056e-5 | 0.7581 | 0 | 4096/4096 | 4081/4096 | 1.4045e-7 (1.3403e-8) | 1.3235e-7 (1.6524e-8) | 5.2786e-7 (7.5651e-8) |
| 4096 | U(0,1] | 4.8609e-4 | 1.6054e-4 | 5.0368e-4 | 0.9652 | 0 | 4096/4096 | 4096/4096 | 8.0225e-7 (1.6759e-7) | 3.3354e-6 (6.7247e-7) | 4.7396e-5 (4.5154e-5) |
| 4096 | U[-1,1] | 2.4819e-5 | 2.8845e-6 | 4.7942e-5 | 0.5380 | 0 | 4096/4096 | 4087/4096 | 7.6901e-8 (6.3887e-9) | 1.8037e-7 (1.6813e-8) | 5.6410e-7 (1.0854e-7) |
| 8192 | U(0,1] | 4.8685e-4 | 2.0609e-4 | 5.1893e-4 | 0.9383 | 0 | 4096/4096 | 4095/4096 | 1.2500e-6 (2.3698e-7) | 5.6897e-6 (9.5668e-7) | 9.5404e-5 (9.1022e-5) |
| 8192 | U[-1,1] | 2.4198e-5 | 2.0384e-6 | 6.3267e-5 | 0.3825 | 0 | 4096/4096 | 4073/4096 | 5.8692e-8 (1.0704e-8) | 1.4338e-7 (1.6929e-8) | 8.9613e-7 (1.4963e-7) |
| 16384 | U(0,1] | 4.8656e-4 | 2.0882e-4 | 5.4946e-4 | 0.8856 | 0 | 4096/4096 | 4095/4096 | 1.7406e-6 (3.3395e-7) | 6.3454e-6 (1.3268e-6) | 1.8782e-4 (1.8278e-4) |
| 16384 | U[-1,1] | 1.4957e-5 | 1.4236e-6 | 7.9750e-5 | 0.1933 | 0 | 4096/4096 | 4068/4096 | 5.1571e-8 (7.2113e-9) | 1.8514e-7 (1.6799e-8) | 1.1965e-6 (2.0872e-7) |
| 32768 | U(0,1] | 4.8752e-4 | 1.7065e-4 | 6.1053e-4 | 0.7986 | 0 | 4096/4096 | 4094/4096 | 2.3953e-6 (4.7198e-7) | 9.3669e-6 (1.8948e-6) | 3.7212e-4 (3.6532e-4) |
| 32768 | U[-1,1] | 7.5010e-6 | 1.0477e-6 | 1.3739e-4 | 0.0573 | 0 | 4096/4096 | 4078/4096 | 3.8874e-8 (5.6356e-9) | 1.6938e-7 (1.6398e-8) | 1.5950e-6 (2.9812e-7) |
| 65536 | U(0,1] | 4.8833e-4 | 1.7636e-4 | 7.3269e-4 | 0.6665 | 0 | 4096/4096 | 4092/4096 | 3.0866e-6 (6.7335e-7) | 1.3286e-5 (2.6866e-6) | 7.4436e-4 (7.3140e-4) |
| 65536 | U[-1,1] | 6.7704e-6 | 7.3358e-7 | 2.5368e-4 | 0.0268 | 0 | 4096/4096 | 4069/4096 | 3.8902e-8 (5.3212e-9) | 2.5212e-7 (1.6302e-8) | 2.0487e-6 (4.2081e-7) |

A-priori bound per S (Theorems 1-3 with |y*| = M = S, no subnormals, plus 2^-25/S;
"acc" = the Theorem 1/2 part):

| K | 780M total | 780M acc | B580 total | B580 acc |
|---|---|---|---|---|
| 2^9 | 5.11e-4 | 2.30e-5 | 4.90e-4 | 2.05e-6 |
| 2^10 | 5.34e-4 | 4.59e-5 | 4.92e-4 | 3.96e-6 |
| 2^11 | 5.80e-4 | 9.17e-5 | 4.96e-4 | 7.77e-6 |
| 2^12 | 6.72e-4 | 1.83e-4 | 5.04e-4 | 1.54e-5 |
| 2^13 | 8.55e-4 | 3.66e-4 | 5.19e-4 | 3.07e-5 |
| 2^14 | 1.22e-3 | 7.33e-4 | 5.50e-4 | 6.12e-5 |
| 2^15 | 1.96e-3 | 1.47e-3 | 6.11e-4 | 1.22e-4 |
| 2^16 | 3.43e-3 | 2.94e-3 | 7.33e-4 | 2.44e-4 |

Growth exponents (least-squares slope of log2(value) against log2 K over 2^9..2^16, printed in
`p10.txt`):

| Series | 780M U(0,1] | B580 U(0,1] | 780M U[-1,1] | B580 U[-1,1] |
|---|---|---|---|---|
| device max r | 0.05 | 0.00 | -0.42 | -0.48 |
| accumulator max / S (emulated; fp16 outputs device-matched) | **0.95** | **0.51** | 0.52 | -0.49 (mean -0.11) |
| fp32 sequential, max / S | 0.49 | 0.49 | 0.06 | 0.06 |
| Ada literature, max / S | 0.99 | 0.99 | 0.41 | 0.41 |
| bound, max per output / S | 0.38 | 0.07 | 0.69 | 0.17 |

Measured facts:
- No output exceeds its bound: the largest |y - y*| / B is 0.9463 on the 780M (K = 512, U(0,1])
  and 0.9871 on the B580 (K = 1024, U(0,1]; 0.9868 at K = 512, 0.9838 at K = 2048, falling to
  0.6665 at 2^16). Device and emulator agree on all 2 x 8 x 4096 outputs per
  device. Validation: 0 errors, 0 warnings.
- U(0,1], output, device max r (u16 = 4.88e-4): on the B580 it is 4.84e-4..4.88e-4 over all of
  K = 2^9..2^16. On the 780M it is 4.84e-4..5.05e-4 for K = 2^9..2^13 (4.84e-4, 4.89e-4,
  4.91e-4, 4.97e-4, 5.05e-4), already slightly above u16 from K = 2^10, and it rises more
  clearly from K = 2^14 (5.27e-4, 5.67e-4, 6.48e-4 at 2^14, 2^15, 2^16).
- U(0,1], correctly rounded outputs (device = RNE16(y*)) at K = 2^16: 3021 / 4096 on the
  780M and 4092 / 4096 on the B580.
- U[-1,1]: r falls with K on both devices, because y* grows like √K while S grows like K and
  the fp16 rounding of y* dominates (inferred explanation). The device max r is the same on
  both devices for K = 2^9..2^14 and the 780M's is higher at 2^15 and 2^16; the ratio of
  the maxima (780M / B580) is 1.22 at K = 2^15 and 1.35 at K = 2^16. The ratio of the means
  is larger, 1.04 at 2^14, 1.12 at 2^15 and up to 1.44 at 2^16 (1.0544e-6 vs 7.3358e-7).

Emulated accumulator behaviour (the proven parts are marked), and its explanation (inferred where stated):
- 780M, U(0,1]: the accumulator error grows linearly (exponent 0.95, mean ≈ max: 1.62e-4 vs
  1.70e-4 at 2^16).
  - Proven: when the running sum is ≥ 0, every pair error δ_m is ≤ 0 (Theorem 1, both cases),
    so on positive data the cut errors all have one sign and do not cancel.
  - Inferred, first-order estimate: when the accumulator sets the alignment, each pair loses
    on average about g = 2^(e_s - 26) ≈ 0.72 · 2^-26 |s|. Summed over the chain this gives
    about 0.36 · 2^-26 · (K'/2) · S, i.e. 1.8e-4 S at K = 2^16; the emulated mean is 1.62e-4 S.
- 780M, U[-1,1]: the sign of the cut error follows the sign of the running sum, which stays
  the same over long stretches of the walk. The emulated error grows like √K relative
  to S (exponent 0.52) instead of cancelling (the sign persistence is inferred).
- B580: one RNE per 16 products. Exponent 0.51 is consistent with random-walk growth; the
  sweep does not establish that the RNE errors are unbiased:
  - U(0,1]: exponent 0.51. At K = 2^16 it is 4.3x below plain fp32 sequential summation in the
    max (3.1e-6 vs 1.3e-5) and 4.0x in the mean (6.7e-7 vs 2.7e-6). The mean ratio is
    close to √16 = 4 for 16x fewer roundings (inferred; the B580 errors are emulated).
  - U[-1,1]: the mean error relative to S is nearly flat (exponent -0.11; 7.3e-9 at 2^9,
    5.3e-9 at 2^16), the max falls (exponent -0.49; 4.3e-7 at 2^9, 3.9e-8 at 2^16). The
    saved summaries hold only the max and the mean per (K, data set), so they do not show
    whether the larger small-K maxima come from a few outputs or many.
- 780M vs B580, accumulator at K = 2^16, U(0,1]: 55x (max, emulated). The bounds' ratio is 12x; the
  rest is plausibly the bias on the 780M against random-walk cancellation on the B580
  (inferred).
- Ada literature model: RZ per group of 8, so on positive data its errors are one-sided (inferred
  from RZ, as on the 780M) and grow linearly (exponent 0.99), and 4.4x larger than the 780M at 2^16 (7.4e-4 vs 1.7e-4). This is an emulation
  of published parameters, not an NVIDIA measurement.
- Plain fp32 sequential (a CPU computation, not a device): the worst-case bound printed in
  `p10.txt` and computed by `conv::seq32_bound` is g/(1 - g) · S with g = (K - 1) u (3.9215e-3 S at
  2^16). Its measured max error grows as K^0.49 on positive data (exponent 0.059 for the max
  on signed data), consistent with a random walk (inferred).

The a-priori bound grows linearly in K for the accumulator part on both devices (slope 1 in
the table above for the "acc" columns). Over 2^9..2^16 the total bound's exponent is 0.38 on
the 780M and 0.07 on the B580, because the fp16 rounding term u16 S is constant. The 780M's
accumulator part passes u16 between K = 2^13 and 2^14; the B580's, doubling per doubling of K, would
reach u16 at about K = 2^17 (extrapolation, not run).

## 8. What is not covered

- The models are fitted (item 2) and checked here at kernel level by the bit-exact match. The
  bound is proven for the model, so it transfers to the device only as far as the model holds;
  the kernel match is evidence for that on these drivers, not a proof.
- Activation, residual and scale epilogues: out of scope (all off).
- The fp16-accumulator datapaths (no shipped variant uses them).
- Formal (Lean) versions of Theorems 1-3: not done; the proofs are in section 5 and checked by
  the property test.
- Shapes routed to this kernel by other ExecuTorch dispatch logic, if any (section 4).

## 9. Files

- `probes/src/kernel.rs` (harness, `kmatch`, `p10`), `probes/src/conv.rs` (shapes, rules,
  gather, emulator, epilogue, bounds, data classes), `probes/src/bound.rs` (property test),
  `probes/src/sha256.rs` (FIPS 180-4 sha256 for the SPIR-V check).
- `probes/tools/run_item4_b580.sh`, `probes/tools/run_item4_780m.sh` (run wrappers with the run
  record), `probes/tools/plot_p10.py` (the figure, from the two `p10.txt`; standard library).
- `docs/item4-p10.svg`.
- `probes/results/{780m,b580}/2026-12-15-item4/`: `kmatch.txt` (per case: spec and push
  constants, input/weight/output digests, mismatches, ablations), `p10.txt` (tables, growth
  exponents and the full device output of every (K, data) in hex), `kbound.txt`, `*.stderr`
  (empty), `RUNS.txt`, `SYSTEM.txt` (uname, os-release, rustc, cargo, boot time of each host);
  `b580/.../cargo-test.txt`: the output of `cargo test --locked --release -- --nocapture`.
