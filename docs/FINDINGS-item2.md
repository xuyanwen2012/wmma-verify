# Item 2 findings: cooperative-matrix numerics on Radeon 780M (RDNA3) and Arc B580 (Xe2)

Measured 2026-12-15 with the harness in `probes/` (plan: `PLAN-item2-probes.md`). Raw outputs:
`probes/results/780m/2026-12-15/` and `probes/results/b580/2026-12-15/`; file names below
(`p3.txt`, ...) refer to those directories. Every measured number in this document is in one of those
files; the NVIDIA numbers are from the literature and the error bounds are derived from the models.

Operation measured: `coopMatMulAdd` with A, B fp16 and the accumulator C/D fp32 or fp16, one
subgroup (one workgroup) per Vulkan dispatch, the device's native shape. Each test fills a tile; the probes use the same
dot product in every element (probe 1 shows this is position-independent) or independent
random tiles (probe 8).

Conventions (the same as MMA-Sim, Xie et al., arXiv:2511.10909):
- a product a*b of fp16 values is exact and unnormalised: significand in [0, 4), exponent
  ea + eb (field exponents; subnormals use -14);
- `L`: number of products fused in one group; `F`: every term of a group is cut to a multiple of
  2^(emax - F), emax being the largest exponent among the group's nonzero terms;
- "measured" means read directly off a saved output; "inferred" means a parameter of the model,
  backed by the model matching every saved output and by the probe 8 ablation (changing that
  parameter alone produces the listed number of mismatches).

## Summary

| | Radeon 780M, fp32 acc | Radeon 780M, fp16 acc | Arc B580, fp32 acc | Arc B580, fp16 acc |
|---|---|---|---|---|
| Hardware op per step (probe 9) | 1 `v_wmma_f32_16x16x16_f16` | 1 `v_wmma_f16_16x16x16_f16` | 1 `dpas.8x8` | 1 `dpas.8x8` (hf acc) |
| Group length L | 2 (pairs, chained) | 2 | 4 | 4 |
| Where C enters | first, fused with pair 0 | same | last, exactly, after all groups | same |
| F (cut of terms) | 24 | 24 | 27 | 27 |
| Cut | magnitude truncation plus one's-complement offsets (below) | same | floor (two's complement) | same |
| Rounding inside one step | RNE to fp32 after every pair (8 per 16x16x16 step) | RNE to fp16 after every pair | none (running sum exact) | none |
| Output rounding | (the last pair's RNE) | (the last pair's RNE) | RNE, once per step | RNE to fp16, once per step (no fp32 stage) |
| Product renormalisation | no | no | no | no |
| fp16 subnormal inputs | kept | kept | flushed | flushed |
| Subnormal C | flushed | kept | flushed | flushed |
| Subnormal results | not observable (see the parameter table) | kept | not observable (same reason) | flushed (after rounding) |
| Zero results | always +0 | always +0 (also after underflow) | exact zeros +0 | exact zeros +0, underflow keeps sign |
| NaN results | per pair: 0xffc00a3d (NaN input in a product), 0xffc00000 (invalid), C NaN quieted with payload and sign | same with 0xfe3d / 0xfe00 / `\| 0x0200` | always 0xffc00000 | always 0xfe00 |
| Probe 8 (model vs device, strict raw bits, NaNs included) | 0 / 2,228,224 | 0 / 2,228,224 | 0 / 2,228,224 | 0 / 2,228,224 |

Ada as published (literature only, not measured here): T-FDPA with L = 8, F = 24, RZ to fp32 for
fp32 output, RNE for fp16 output (MMA-Sim Table III). See "Comparison with NVIDIA Ada" below.

The fitted models are `rdna3`, `rdna3-f16acc` and `xe2` in `probes/src/fitted.rs`, evaluated by
`Model::eval` in `probes/src/model.rs` on exact 384-bit fixed-point values (`probes/src/wide.rs`).

## Harness and method

- `probes/shaders/probe.comp`, compiled with glslc to `probes/spv/probe_f32.spv` and
  `probe_f16.spv`. Shape, step count and the workgroup size are specialisation constants. The
  subgroup size is required through `VkPipelineShaderStageRequiredSubgroupSizeCreateInfo` with
  full subgroups. Each test is one workgroup of one subgroup that does `coopMatLoad` of A, B and
  C, then `coopMatMulAdd` once per step, then `coopMatStore` of D. Inputs are host bit patterns.
- One subgroup per dispatch (`probes/src/vk.rs`, `Dev::run`): every test is its own
  `vkCmdDispatchBase(base = test index, count 1x1x1)`, so `gl_WorkGroupID.x` is the test index;
  the pipelines are created with `VK_PIPELINE_CREATE_DISPATCH_BASE_BIT`. Up to 1,024 such
  dispatches are recorded in one command buffer and submitted together. Each saved file reports
  its dispatch count (`# dispatches:`). The first saved runs (commits before this harness) used
  one `vkCmdDispatch(nt, 1, 1)` per batch, i.e. up to 1,024 workgroups in one dispatch. Every
  saved measurement was rerun with the per-test dispatch, and every device value is identical to
  the earlier run (all p1 to p8 lines apart from the ablation tables, timing and trailer, and all
  case-file results, on both devices). The shaders are unchanged.
- Reference (`model.rs`, `wide.rs`): exact products and sums in 384-bit two's complement with 220
  fraction bits. This is exact for every finite fp16 product and fp32/fp16 value (no floating
  point is used). Then come the model's cuts and roundings, all done on integers.
  `exact()` and `exact_round()` give the ideal value and its single IEEE rounding for comparison.
  An exact zero gets the IEEE 754 (clause 6.3) sign: -0 if every term is -0, +0 if every term is
  +0, and otherwise (cancellation, mixed-sign zeros) +0, or -0 under RD. The first version reused
  the RNE sign for RD; the unit test `exact_zero_sign` now pins `1 + (-1)` to 0x80000000 under RD
  and 0x00000000 otherwise. The fix changed no saved count: no p4 row has an exact zero sum, and
  the rerun p4 files are byte-identical to the committed ones.
- Equality is strict, on raw bits, NaNs included (`model::same`). The first version of this note
  compared NaNs as equal regardless of encoding. That hid 261,708 fp32 and 263,181 fp16 780M
  results whose NaN encoding differed from the model's single fixed NaN. The 780M NaN rule is now
  part of the model (see its parameter table), and all counts below are strict. Probe 8 still
  reports how many mismatches differ only in the NaN encoding (0 everywhere).
- Validation layer (`VK_LAYER_KHRONOS_validation`): on for every saved run of the final
  harness on both devices, including the ISA dump (probe 9): info, p1 to p8, isa, and all five
  780M case files, each a separate process. `--validate` fails if the layer is missing.
  Coverage (`probes/src/vk.rs`, `Ctx::new`):
  - a `VkDebugUtilsMessengerCreateInfoEXT` is chained into `VkInstanceCreateInfo`, so the
    diagnostics of `vkCreateInstance` and `vkDestroyInstance` themselves are reported;
  - a persistent messenger covers everything in between, from device creation to device
    destruction;
  - both messengers take errors and warnings of the general, validation and performance types.

  Each file reports three counts:
  - the command's own errors and warnings;
  - setup (instance and device creation, before the first probe file opens);
  - the whole process, including device and instance teardown (last line).

  A message printed before the first probe file opens is written at the top of that file as
  `# setup: ...`. It also goes to stderr at once, so it is kept in `<cmd>.stderr` even if setup
  fails and no probe file is ever opened. A failing setup (for example `--dev` matching no
  device) exits non-zero with its error on stderr.

  Result: 0 errors, 0 warnings in every count of every run. No diagnostic was emitted, so no
  `# setup:` line appears. The wrappers discard stdout, which holds nothing beyond the per-probe
  file. They keep stderr in `<cmd>.stderr` and log its line count and sha256 in `RUNS.txt`: 0
  lines for every run except the two ISA dumps, whose stderr is the driver's shader dump.
  Earlier versions of this note overstated coverage:
  - the first one claimed validation for every saved run, but the ISA dumps ran without the
    layer;
  - the next one counted setup and teardown, but its messenger was created after
    `vkCreateInstance` and destroyed before `vkDestroyInstance`, so those two calls were not
    covered.
- 780M rules: every GPU process ran under `flock` on the host's GPU lock with
  `MESA_SHADER_CACHE_DISABLE=true`, through `probes/tools/run_780m.sh`. Only `RADV_DEBUG=shaders`
  (for the ISA dump) may be added to the environment; the wrapper rejects anything else. The lock
  was always acquired at once (10 to 18 ms in the final run; the lock file holds a PID with no
  running process). No tracing or profiling variables were set. Files were written only under
  `~/wmma-verify-probes/` there. The B580 ran with `MESA_SHADER_CACHE_DISABLE=true` through
  `probes/tools/run_b580.sh` (only `INTEL_DEBUG=cs` may be added). Each invocation is logged in
  `RUNS.txt` (see "Run record" below).

## Radeon 780M (RDNA3), Mesa 26.1.1 RADV

### Device and properties (measured, `info.txt`)
`AMD Radeon 780M Graphics (RADV PHOENIX)`, vendor 0x1002, Vulkan 1.4.348, driver `radv`
`Mesa 26.1.1`, subgroup sizes 32..64. `VkCooperativeMatrixPropertiesKHR`, all at
M = N = K = 16, scope subgroup:
- f16 x f16 -> f16 and f16 x f16 -> f32 (saturatingAccumulation 0);
- 8-bit integer: every combination of u8/s8 for A and B, with C/Result u32 (sat 0) and s32
  (sat 0 and sat 1).

The probes use 16x16x16 with subgroup 32 (required, full subgroups).

### Raw outcomes per probe (measured)
- **p1** (`p1.txt`): identical d in all 256 tile positions, and identical over two runs, for
  random cases and random-bit tiles (0 inconsistent tiles).
- **p2** (FPRev, `p2.txt`): the U/-U matrices are not those of any plain summation tree. With
  K = 16, fp32, U = 2^30, v = 2^-10: entry (i, j) = -65536 + 14 - 2*floor(j/2) for j < 16, and
  131072 + 14 - 2*floor(i/2) for j = 16 (C). Pairs (2m, 2m+1) behave alike, C enters with the
  first pair, and U - U leaves a residue of -2^(30-24) (= -65536 v). The FPRev candidate search finds no plain
  structure (0/136). The fitted model reproduces every entry for K = 16, 32 and 64, fp32 and fp16.
- **p3** (`p3.txt`): with U = 2^30, U - U + eps is not eps for any eps <= U/4. For example,
  eps = 2^28 gives 2^28 - 32: the pair U, -U leaves -64 (the p2 residue), and the next pair, which
  holds eps and has that negative C, adds +32. The small terms are not lost; small residues are
  added. Large + (-tiny): c = 2, p0 = -2^-28 gives 2 (cut, not RZ). But p0 = 2^20,
  p1 = -2^-24 in the same pair gives 2^20 - 2^-4 (0x497fffff), while the same pair split across
  two pairs gives 2^20.
  - The plan's `2 - 2^-40` row, c = 2, p0 = (-2^-20) x 2^-20 with fp16 subnormal inputs, gives 2
    (0x40000000; fp16 accumulator 0x4000). The 780M keeps subnormal inputs (p7), so the product
    really is -2^-40. It truncates to 0 on the grid g = 2^-25 (E = ec - 2 = -1), the negative
    product adds -g, and 2 - 2^-25 rounds (RNE) to 2. The row agrees with the normal-input
    control c = 2, p0 = -2^-28 (also 2) and with the model; neither separates the cut from RNE
    (RZ of the exact value would give 0x3fffffff).
- **p4** (`p4.txt`): no single IEEE mode matches. For 8192 normal fp32 cases d equals exact-RZ in
  2886, exact-RNE in 2839, exact-RD in 2398. Odd symmetry f(-a, b, -c) = -f(a, b, c) holds in all
  8192 normal and 8192 wide-exponent cases, for fp32 and fp16. It is nevertheless violated by
  construction under cancellation; see p7.
- **p5** (`p5.txt`, fp16 accumulator):
  - c = 1 plus three products of 2^-12 gives 1. A half-ulp sum is lost, so pairs round to fp16.
  - Four chained steps each adding half an ulp stay at 1.
  - **c = 1, p0 = 2^30, p1 = -2^30 gives -64.** C is cut away on the 2^(31-25) grid and the
    negative product leaves -2^6.
  - 2 x 65504 then -65504 gives inf: the pair sum overflows fp16.
  - 65520 rounds to inf (RNE).
  - fp16 subnormal results and subnormal C are kept exactly.
  - saturatingAccumulation is reported 0 for the f16 entry.
- **p6** (`p6.txt`): U = 1.5 x 1.5 x 2^e and 1.97 x 1.97 x 2^e behave like U = 2^e. Products are
  not renormalised (0 model mismatches over the sweeps).
- **p7** (`p7.txt`):
  - fp16 subnormal inputs are exact (a = 2^-24, b = 1 gives 2^-24).
  - fp32 subnormal C is flushed: c = min subnormal gives +0, and -subnormal gives +0.
  - c = -0 with -0 products gives +0.
  - **c = 1, p0 = -1 gives -2^-24; c = -1, p0 = +1 gives +2^-23; c = +0, p0 = 1, p1 = -1 gives
    -2^-24; c = -0, p0 = 1, p1 = -1 gives +2^-24.**
  - **-0 product, paired controls** (p7 lines 22-27 fp32, 76-81 fp16):
    - fp32, c = +0, p0 = 1: p1 = +0 gives 0x3f800000, p1 = -0 gives 0x3f7fffff, whether the -0
      comes from a = -0, b = 1 or from a = +0, b = -1. The control p1 = (-0) x (-1) = +0 gives
      0x3f800000. So the sign of the product, not of an input, adds -g (here g = 2^-24, and
      1 - 2^-24 is exactly representable).
    - fp32, c = -1, p0 = 1: p1 = +0 gives 0x34000000 (2^-23, the +2g of the negative C), and
      p1 = -0 gives 0x33800000 (2^-24 = 2g - g).
    - fp16, c = +0, p0 = 1: all four rows give 0x3c00, because 1 - 2^-24 rounds back to 1 in
      fp16; these rows cannot show the offset. With c = -1 they do: 0x0002 (+0 product) against
      0x0001 (-0 product), the same +2g / +2g - g as fp32 (fp16 subnormals are kept).
  - inf x 0 gives NaN 0xffc00000. NaN product inputs give 0xffc00a3d (any input payload).
  - C NaN is passed through with its payload (0x7fc00001 stays 0x7fc00001, -NaN gives
    0xffc00000). An sNaN C is quieted (0x7f800001 gives 0x7fc00001).
  - 16 products of 65504^2 give 0x517fc002 (IEEE 0x517fc004).
  - A zero product with a large exponent (0 x 65504) does not move the alignment.
- **p9** (`p9_isa.txt`, from the validated run logged in `RUNS.txt` with `RADV_DEBUG=shaders`
  under the GPU lock; the probe's own output is `isa.txt`): one `v_wmma_f32_16x16x16_f16` (fp32
  acc) or `v_wmma_f16_16x16x16_f16` (fp16 acc) per 16x16x16 `coopMatMulAdd`. In the 4-step
  pipelines all four WMMAs use `v[16:23]` as both C and D. `probes/tools/isa_extract.py`
  checks the counts, the accumulator type and this chaining; the header of `p9_isa.txt` gives
  the sha256 of the full dump. The disassembly between the WMMAs holds the loads of the next A
  and B, and no conversion instructions. The behaviour above is therefore that of the WMMA
  instruction, not of driver code around it.
- **Targeted case files** (excerpts `cases_*.txt`, 1000 lines each with the totals over all lines;
  inputs from `probes/tools/cases_780m.py` for `canc`/`r16`):
  - `r1`: 60,000 random fp32 single-pair cases.
  - `canc`: 24,000 fp32 cases with heavy cancellation, where the result is exact in fp32 and
    shows the pre-rounding value.
  - `pos`: 6,667 cases that move a pair from index 0 to indices 1, 6, 14, 15 or (14,15), (6,7),
    or swap the pair. The result never changes: zero pairs are exact no-ops, and the pair is
    symmetric.
  - `r16`: 30,000 fp16-accumulator single-pair cases.
  - `nan`: 357 cases from `probes/tools/nan_cases.py`, committed in full as `cases_nan.txt`. They
    cover C NaNs (quiet, signalling, negative, payloads), NaN products from A or B, invalid
    operations (inf x 0, opposite infinities, inf against an infinite C), combinations of these
    in the same pair, in later pairs and in the second of two steps, for both accumulators.
  - All 121,024 cases match the fitted model in strict bits.

### Inferred model (`rdna3`, `rdna3-f16acc`)
A 16x16x16 step is a chain of 8 fused 3-term sums, d <- R(fuse(d, p_2m, p_2m+1)) for
m = 0..7, where R is RNE to the accumulator format (fp32, or fp16 for the fp16 accumulator). One
fused sum:

1. E = max(ea + eb over the nonzero products, ec - 2 for a nonzero C), and g = 2^(E - 24).
   Equivalently, in terms of leading-bit positions: g = 2^(max(ea+eb+1, ec-1) - 25).
2. Every term is truncated toward zero to a multiple of g.
3. A negative product, including a -0 product, adds -g. A C with its sign bit set, including
   -0, adds +2g. These offsets apply only if the group has a nonzero term.
4. The terms and offsets are summed exactly in two's complement and rounded (RNE) to the
   accumulator format.

Special values, pair by pair (the running accumulator plays the role of C for later pairs):
- If either product of the pair has a NaN input, the result is 0xffc00a3d (fp16: 0xfe3d),
  whatever the input payloads and signs and whatever C is, including a NaN C.
- Otherwise, an invalid operation (inf x 0, or opposite infinities among the products and the
  accumulator) gives 0xffc00000 (fp16: 0xfe00).
- Otherwise a NaN accumulator passes through quieted: fp32 `| 0x00400000`, fp16 `| 0x0200`,
  keeping its payload and sign.
- Otherwise infinities follow IEEE. An intermediate overflow to inf (possible in fp16) followed
  by an opposite infinity gives NaN 0xfe00, as observed in probe 8.
- Zero results are +0, including results that round to zero.
- fp32 subnormal C reads as zero; fp16 subnormal C and fp16 subnormal inputs are kept.

Reading of step 3 (inferred, medium confidence): this looks like an adder that negates by bit
inversion (one's complement) without the end-around carry. For C the correction is +2g rather
than -g, which suggests C is negated on a different path. The model is empirical; only the
arithmetic, not this circuit reading, is backed by the data.

Consequences, measured in the files above:
- Exact cancellation does not give zero (p7).
- An fp16 accumulator can return -64 for 1 + 2^30 - 2^30 (p5).
- f is not odd-symmetric under cancellation (p7), although random tests rarely show it (p4).
- A K = 16 step rounds 8 times (p7: 16 x 65504^2).

### Parameters and their evidence
| Parameter | Value | Measured evidence | Probe 8 ablation (mismatches, fp32 / fp16) | Confidence |
|---|---|---|---|---|
| L | 2 | p2 pairs; `pos` | L=1: 1,029,220 / 776,214; L=4: 1,043,440 / 705,594 | high |
| C position | first, in every pair | p2 column j = 16 | C last: 963,064 / 742,896 (finite inputs only: 963,064 / 742,877) | high |
| F | 24 | p3 residue 2^(eu-24); `canc` | F=23: 1,045,622 / 20,221; F=25: 773,824 / 8,435 | high |
| C exponent offset | ec - 2 | `canc`, `r1` | -3: 303,587 / 37; -1: 755,256 / 600 | high (fp32), medium-high (fp16) |
| Cut | truncation of magnitudes | p3 large + (-tiny); `canc` | floor: 431,887 / 806; exact: 355,408 / 870 | high |
| Offsets | -1 g per negative product, +2 g for negative C | p7 cancellation rows; `canc` (+2, +1, -1, -2 per sign pattern) | none: 974,481 / 25,845; (-1,1): 710,088 / 8,602; (-1,3): 730,151 / 7,993; (-2,2): 1,099,591 / 15,619; (0,2): 1,067,870 / 16,442; (-1,0): 873,585 / 17,413 | high |
| -0 product counts as negative | yes, by the product's sign (either input -0) | p7 paired controls: fp32 0x3f800000 (+0) vs 0x3f7fffff (-0); cancelling C: 0x34000000 vs 0x33800000, fp16 0x0002 vs 0x0001 | not a separate switch (part of the offset rule) | high |
| Rounding between pairs | RNE to the accumulator format | p5 chained half ulps; p7 65504^2 | running sum exact: 903,393 / 773,939 (finite only: 903,393 / 773,729); RZ: 1,307,733 / 1,345,523; RD: 1,303,680 / 1,252,320; other format: 1,405,648 / 773,962 | high |
| Renormalisation | none | p6 | 517,235 / 7,251 | high |
| fp16 inputs subnormal | kept | p7 | FTZ in: 174,371 / 13,858 | high |
| Subnormal C | fp32 flushed, fp16 kept | p7, p5 | fp32: 0 (p7 pins it) / fp16: 1,062 | high |
| fp32 subnormal output | not observable | no saved case produced one; by the model none can (see the note below the table) | 0 | n/a |
| fp16 subnormal output | kept | p5 | FTZ out: 6,421 (fp16) | high |
| Zero in alignment | not counted | p7 (0 x 65504) | 13 / 0 | high |
| Zero sign | +0 always | p7 (-0 + -0 products gives +0) | fp32: 0 (p7 pins it); fp16: Ieee 7, exact-zeros-only 7 | high (exact zeros), medium (underflow, 7 cases) |
| NaN encoding | per pair: 0xffc00a3d / 0xfe3d if a product has a NaN input; else 0xffc00000 / 0xfe00 if invalid; else the accumulator NaN quieted, payload and sign kept | p7; `cases_nan.txt` (357 / 357); p8 NaN class (every case has a NaN, from A, B or C) | one fixed encoding: 529,079 / 530,296 (finite only: 0 / 0) | high |
| Special values resolved | pair by pair | p5 (fp16 overflow then opposite inf); p8 Inf class | per step (IEEE): 529,079 / 530,493 (finite only: 0 / 0) | high |

Why the model cannot produce a subnormal fp32 result. Take one pair, with accumulator C (the
input C, or the previous pair's result) and g = 2^(E-24):
- *The pair has a nonzero product.* Then E >= ea + eb >= -28, so g >= 2^-52. Every
  truncated term and every offset is a multiple of g, so a nonzero pair sum has magnitude at
  least 2^-52, far above the fp32 subnormal range (< 2^-126).
- *Both products are zero.* Then E = ec - 2 comes from C alone, and the bound above does not
  hold: a minimum-normal C (ec = -126) gives g = 2^-152.
  - A subnormal fp32 C is flushed, so a nonzero C here is normal. It is a multiple of its own
    ulp, 2^(ec-23) = 8g, and is not changed by the cut.
  - The offsets add at most 2g in magnitude: +2g for a negative C, -g for each -0 product.
    2g is a quarter of C's ulp.
  - The exact sum is therefore C + d with |d| <= ulp(C)/4. RNE returns C: either the
    neighbours are a full ulp away, or C is a power of two moved toward zero. In that case the
    neighbour below is ulp(C)/2 away, a shift of ulp(C)/4 is a tie, and the tie goes to the
    even value, C. For the minimum normal the neighbour below is the largest subnormal, one
    full ulp (2^-149) away.
  - So a C-only pair returns C unchanged: a normal number, or +0 when C is 0 (no nonzero
    term, so no offsets).

The ablation rows marked "0" are parameters that the random tests cannot see. Each of them is
pinned by a direct row in p5 or p7, except the fp32 output FTZ, which no input can reach.

The special-value rule is a separate model switch (`Model::special_per_group`). Changing the
C placement or the intermediate rounding therefore leaves the per-pair NaN and infinity
behaviour in place. `p8.txt` gives every ablation twice: over all 2,228,224 cases, and over the
cases whose inputs (A row, B column, C) hold no inf or NaN (1,404,963 fp32, 1,402,873 fp16).
The numbers in the table are the all-input totals, with the finite-only counts in brackets
where they differ.

What the "C last" variant computes:
- the pairs first sum the products alone, starting from nothing;
- every later pair takes the running sum as its accumulator, with the accumulator alignment
  (ec - 2) and the +2g offset when negative;
- C is then added once, exactly, with no group offsets;
- the sum is rounded.

The C-last figure went through two corrections. Unit tests `rdna3_ablations_keep_special_values`
and `rdna3_c_last_ablation_finite` pin both.
- **Coupled special values.** The first version also switched the special values to whole-step
  IEEE in this variant (and in "running sum exact"). The totals were 1,889,600 / 1,628,067 for
  C last and 1,432,472 / 1,304,235 for running sum exact. With the special-value rule held
  fixed, running sum exact is 903,393 / 773,939.
- **Offsets in the C-last path.** The next version still had three faults there:
  - the final addition of C applied the group offsets, on a grid with F = 0;
  - the running sum was treated as a product, getting -g instead of the accumulator rule;
  - a synthetic -0 starting term added a product offset.

  For example, all +0 products with C = -1 gave 0xc0000000 instead of 0xbf800000. Those
  versions reported 1,360,521 / 1,030,897 (finite only 1,360,476 / 1,030,574). The fitted models
  were not affected: `rdna3` puts C first, and `xe2` has no offsets.

For the other rows the two counts differ by at most 749 (fp32) and 691 (fp16):
L, FTZ in and the running-sum rounding variants.

### Probe 8 (measured, `p8.txt`)
For each accumulator type there are 131,072 cases per class:
- one step (K = 16) for random bits, normal, uniform, heavy-tailed, ill-conditioned,
  wide-exponent, subnormal, special (inf/NaN/zero mixed in at random), Inf and NaN;
- four chained steps (K = 64) for random bits, normal, ill-conditioned, wide-exponent, special,
  Inf and NaN.

That is 2,228,224 cases per accumulator type. **0 mismatches for fp32 and 0 for fp16, comparing
raw bits including NaN encodings** (each class line also reports "0 of them differ only in the
NaN encoding").

The Inf and NaN classes (seeded like the others; the earlier classes keep their seeds and give
the same device results as the first run) guarantee the special value in every tested dot
product. Each tile picks a source: A (the special at a random k of every row of A), B (every
column of B) or C (every element of C). The tile also gets ±0 inputs (3%) and, with probability
0.1 per element, an extra inf, ±0 or NaN. NaNs have random payloads, quiet or signalling, and a
random sign. p8 counts every case by source and checks the guarantee. For fp32, one step:

| Class | A | B | C | mismatches |
|---|---|---|---|---|
| Inf (each case has an inf) | 43,008 | 44,288 | 43,776 | 0 / 0 / 0 |
| NaN (each case has a NaN) | 43,776 | 45,568 | 41,728 | 0 / 0 / 0 |

The fp16 and K = 64 splits are similar (each source between 37,888 and 47,360 cases, 0
mismatches; `p8.txt` "by source" lines).

The quick runs during fitting (16,384 cases per class) exposed five effects, all now in the
model:
- the -0 product offset (123 fp32 mismatches), since backed by the p7 paired controls;
- for fp16, NaN after an intermediate overflow;
- the +0 rule for results that round to zero;
- fp16 subnormal C being kept;
- the NaN encodings: once the comparison became strict, the fixed-NaN model differed in the
  encoding of 261,708 fp32 and 263,181 fp16 results of the first full run (the NaN histograms of
  the `p8.txt` committed in e535fba). `cases_nan.txt` then
  isolated the per-pair rule above.

None remain.

## Arc B580 (Xe2), Mesa 26.2.8 ANV

### Device and properties (measured, `info.txt`)
`Intel(R) Arc(tm) B580 Graphics (BMG G21)`, vendor 0x8086, Vulkan 1.4.354, driver
`Intel open-source Mesa driver` `Mesa 26.2.8`, subgroup sizes 16..32.
`VkCooperativeMatrixPropertiesKHR` (scope subgroup):
- 8x16x16: f16 -> f16, f16 -> f32, bf16 -> bf16 and bf16 -> f32;
- 8x16x32: s8 -> s32 and u8 -> u32.

All entries have saturatingAccumulation 0. The probes use 8x16x16 with subgroup 16.

### Raw outcomes per probe (measured)
- **p1**: consistent in all positions, deterministic over two runs.
- **p2** (`p2.txt`): all nine FPRev matrices (fp32 and fp16, K = 16, 32, 64) are reproduced by
  the fitted model, 0 mismatching entries. They are consistent with groups of 4, C last, and an
  unnormalised running sum.
- **p3** (`p3.txt`):
  - fp32, U = 2^30: U - U + eps keeps eps down to eps = 2^3 = 2^(30-27) and gives 0 for smaller
    eps. U - U - eps gives -8 for eps = 2^2 and 2^1, i.e. floor to 2^3.
  - The same holds for fp16 (U = 2^14: kept to 2^-13).
  - Large + (-tiny) gives large, i.e. a cut and not RZ. The normal-input control c = 2,
    p0 = -2^-28 gives 2. Here the tiny product is the only product of its group, so it is not
    cut; C is added exactly and the final RNE gives 2.
  - The plan's `2 - 2^-40` row, c = 2, p0 = (-2^-20) x 2^-20, also gives 2 (0x40000000; fp16
    0x4000). On the B580 this row says nothing about the cut: both fp16 inputs are subnormal and
    are flushed (p7), so the device adds a zero product to 2 (the reference columns RZ(exact) and
    RNE(exact) use the unflushed -2^-40). The row
    c = 2, p0 = (-2^-20) x 2^-20, p1 = 2^-14 x 2^-14 (2 also, matching RNE of the exact value)
    likewise only shows the flush. The cut itself is measured by the U - U + eps rows above.
- **p4** (`p4.txt`):
  - fp32 RNE: d equals exact-RNE in 8004 of 8192 normal cases. Ties go to even (rows
    c = 1+ulp, p0 = ±2/4 ulp).
  - The "tie + sticky" rows (c = 1, p0 = 2^-24, p1 = ±2^-28, also p15 = 2^-28) round up or
    down as the tiny term says. They do not show bits kept below the cut. The tiny term is
    well inside the cut of its own product group (2^-28 against a cut near 2^(-24-27)), so it
    survives the group sum; C = 1 is only added after the groups, exactly, and then rounded once.
    Bits below a group's cut are floored away (p3), not kept as a sticky bit.
  - Odd symmetry fails in 306 of 8192 normal and 3380 of 8192 wide-exponent fp32 cases, from
    the floor cut. It holds in all fp16 cases (the cut is far below the fp16 ulp).
- **p5** (`p5.txt`, fp16 accumulator):
  - c = 1 plus 3 x 2^-12 gives 1 + 2^-10, i.e. one rounding of a wide sum.
  - 1 + 2^30 - 2^30 gives 1.
  - 2 x 65504 - 65504 gives 65504 (no intermediate overflow).
  - 65520 gives inf.
  - Chained steps round once per step (four half-ulp steps stay at 1).
  - fp16 subnormal results and subnormal C give 0.
  - saturatingAccumulation is reported 0.
- **p6**: no renormalisation.
- **p7** (`p7.txt`):
  - fp16 subnormal inputs are flushed (2^-24 x 1 gives 0). inf x subnormal gives NaN, since the
    subnormal reads as 0.
  - Subnormal C is flushed, for both fp32 and fp16.
  - Zero results are +0 (-0 + -0 products gives +0). Exact cancellation gives +0.
  - -0 products have no effect: the paired rows (c = +0 or -1, p0 = 1, p1 = +0 or -0) give 1,
    or +0 with c = -1, for both signs of p1.
  - Invalid operations, NaN inputs and NaN C (any payload) give 0xffc00000 / 0xfe00.
  - 16 x 65504^2 is correctly rounded.
- **p9** (`p9_isa.txt`, from the validated run logged in `RUNS.txt` with `INTEL_DEBUG=cs`; the
  probe's own output is `isa.txt`): one `dpas.8x8` (systolic depth 8, repeat count 8) per
  8x16x16 step, with `f` or `hf` destination and accumulator. In the 4-step pipelines each
  dpas takes the previous one's destination as its accumulator. `isa_extract.py` checks the
  counts, types and chaining. There are no conversion instructions between the dpas.

### Inferred model (`xe2`)
A step sums the 16 products in groups of 4, in index order. Each group is fused with the
running sum s (which carries the group's emax as its exponent, unnormalised):
1. every term is cut to a multiple of 2^(emax - 27) toward minus infinity;
2. the terms are summed exactly.

After the last group, C is added exactly, and the result is rounded once, RNE, to the
accumulator format: fp16 directly, without an fp32 stage. Flushing:
- fp16 inputs and C subnormals are flushed;
- subnormal results are flushed after rounding, with the sign kept for fp16.

Exact zero results are +0.

| Parameter | Value | Probe 8 ablation (fp32 / fp16) | Confidence |
|---|---|---|---|
| L | 4 | L=2: 6,541 / 18; L=8: 12,269 / 31 | high (fp32), medium (fp16 alone) |
| F | 27 | F=26: 198,819 / 3,754; F=28: 109,640 / 1,083 | high |
| Cut | floor | RZ: 123,454 / 1,524; exact: 162,402 / 1,547 | high |
| C | last, exact | C first: 210,925 / 2,411; final add cut at F: 87,547 / 1,383 | high |
| Running sum exponent | group emax | leading bit: 110,049 / 2,223 | high |
| Running sum | exact between groups | rounded to fp32: 705,351 / 54,987 | high |
| Output | RNE | fp32 RZ: 713,596; RD: 737,376; fp16 RZ: 941,862; fp16 via fp32: 106 | high |
| Renormalisation | none | 79,066 / 1,030 | high |
| FTZ inputs / C / output | yes / yes / yes | 186,172 / 18,441; 2,888 / 2,849; fp32: unobservable, fp16: 18,719 | high |
| Zero sign | exact zeros +0, underflow keeps sign | p7; fp16 "always +0": 9,395 | high |
| NaN | always 0xffc00000 / 0xfe00 | p7; p8: the only NaN encoding in every class, including the NaN class with random payloads | (no alternative needed) | high |

**Probe 8**: the same 17 class lines as on the 780M, 2,228,224 cases per accumulator type,
**0 mismatches in raw bits** for fp32 and for fp16 (`p8.txt`). The Inf and NaN classes split
between A, B and C as on the 780M (fp32 one step: Inf 40,832 / 49,408 / 40,832, NaN
41,984 / 43,136 / 45,952), 0 mismatches for every source.

## Comparison with NVIDIA Ada (literature only)

Nothing was measured on NVIDIA hardware. MMA-Sim (Table III) gives Ada (and Ampere) fp16
`mma` as T-FDPA:
- L = 8 products plus C in one fused group, F = 24, terms cut by RZ;
- RZ to fp32 for fp32 output, RNE to fp16 for fp16 output;
- K = 16 is two chained groups.

The CDNA3 entry is TR-FDPA (8, 24, RNE_FP32) with a round-down step. No RDNA or Intel results
were published before this note.

| | Ada (published) | 780M (measured) | B580 (measured) |
|---|---|---|---|
| Fused group | 8 products + C | 2 products + C | 4 products + running sum; C after the last group |
| Roundings per K = 16 (fp32 acc) | 2, RZ | 8, RNE | 1, RNE |
| F | 24 | 24 (C aligned at ec - 2) | 27 |
| Cut | RZ | RZ plus sign-dependent offsets of -g / +2g | floor |
| Renormalisation | none | none | none |
| fp16 subnormal inputs | kept (no FTZ listed for NVIDIA in MMA-Sim) | kept | flushed |

Per fused group, the published T-FDPA bound is (L + 1) * 2^(emax - F) plus the output rounding.
Read in the same terms (inferred from the model, not separately measured):
- **780M:** each pair is off by less than 3g = 3 * 2^(emax - 24) before its RNE, the published
  bound for L = 2, F = 24. The error is in (-3g, 0] for C >= 0 and in [0, 3g) for C with the sign
  bit set: downward when C >= 0 and upward when C is negative, so toward zero whenever the result
  keeps C's sign. There are 8 such pairs and 8 roundings per K = 16 step.
- **B580:** each group of 4 products plus the running sum is off by less than
  5 * 2^(emax_group - 27), always downward (floor). Then comes one RNE per step.
- For item 4's error model, the B580 behaves like a single RNE of a sum carried with 27 bits per
  group. The 780M behaves like a chain of K/2 fused RNE additions, with a bias of up to a few
  2^(emax-24) per pair.

## Not done / open
- Probe 10 (kernel-level error growth) was not run; it is optional and outside the done criteria
  of this item.
- The 780M's one's-complement reading is an interpretation; the model is checked by tests, not
  derived from documentation or hardware descriptions.
- The models cover the fp16 x fp16 entries only (not bf16 or integer).
- The earlier writes outside the worktree are an open rule violation; see "Open:
  workspace-rule violation" below.

## Run record
- Every saved output in `probes/results/{780m,b580}/2026-12-15/` comes from one final-harness
  run per device (one workgroup per dispatch, validation on, all commands as separate
  processes). Each was produced by `probes/tools/run_780m.sh` (on the host, as
  `~/wmma-verify-probes/run_780m.sh`) or `probes/tools/run_b580.sh`. Each invocation appends to
  `RUNS.txt`:
  - the exact command, which on the 780M is
    `MESA_SHADER_CACHE_DISABLE=true [RADV_DEBUG=shaders] flock ~/.cache/gpu-lab/lock-00000000-c400-0000-0000-000000000000 timeout 3000 ./target/release/probes --dev 780m --out ... --validate <cmd> > /dev/null 2> <cmd>.stderr`;
  - on the 780M, the lock file content before the run and the time to acquire the lock;
  - the exit code, and the stderr line count and sha256 prefix;
  - the output's header, dispatch, mismatch and validation lines (setup, per command, whole
    process).
- 780M: 15 invocations. They cover the ISA dump (`RADV_DEBUG=shaders`), info, p1 to p8, and
  the five case files. All exit 0 with 0 validation errors and 0 warnings. The lock was acquired
  after 10 to 18 ms, and the lock file held a stale PID ('3800487'). The run wrote to
  `~/wmma-verify-probes/results/780m/2026-12-15-final/` on the host. The committed directory
  holds its `.txt` outputs and `RUNS.txt`, and `p9_isa.txt` extracted from `isa.stderr`. The
  full case outputs and `.stderr` files are not committed; their checksums are in `RUNS.txt`,
  `p9_isa.txt` and `probes/tools/cases_780m.sha256`.
- B580: 10 invocations: the ISA dump (`INTEL_DEBUG=cs`), info and p1 to p8. All exit 0 with 0
  errors and 0 warnings. They ran from `probes/` into the ignored `probes/.scratch/b580-final/`
  (the paths in `RUNS.txt`), and the outputs were copied as for the 780M.
- Earlier records: the `RUNS.txt` files of commits `ad7cb65` and before belong to the
  batched-dispatch harness, and they did not include probe 9. They are superseded by these
  runs but kept in git history. Every device value of those runs is reproduced exactly by the
  final runs.
- Case inputs: `probes/tools/cases_780m.py` regenerates `r1`, `pos`, `canc` and `r16`, and
  `probes/tools/nan_cases.py` regenerates `nan`. `probes/tools/cases_780m.sha256` holds the
  sha256 of each input (the same sums are in the 780M `RUNS.txt`, computed on the host) and of
  each full device output. The committed `cases_*.txt` are 1000-line excerpts with the totals
  over all lines; `cases_nan.txt` is complete.

## Open: workspace-rule violation (for the task owner to disposition)
Earlier in this work, scratch files were written on this machine under `/tmp`, outside the
allowed `wt/probes` worktree. The task names this as a blocker. It is recorded here and is
**not resolved** by anything below:
- `/tmp/claude-cases/`: the inputs `r1.txt`, `pos.txt`, `canc.txt`, `r16.txt` and early
  `a.txt`, `b.txt`, `c.txt`, their `.out` files, and full case outputs under `final/`;
- `/tmp/claude-fit/`, `/tmp/claude-scratch-b580`, `/tmp/claude-scratch-780m` and
  `/tmp/claude-regen`.

These files have been left untouched (not deleted, moved or edited). All five directories
still exist on this machine as of this revision, for the task owner to inspect. What changed afterwards:
- nothing committed depends on them, since the generators above reproduce every input byte
  for byte (checked against the `/tmp/claude-cases` copies);
- all later local scratch, including every replacement run, stayed inside the worktree in the
  ignored `probes/.scratch/`;
- on the 780M host, all files stayed under `~/wmma-verify-probes/`.

## Reproducing
Local B580:
```
cd probes && CARGO_HOME=$PWD/.cargo-home cargo build --release
MESA_SHADER_CACHE_DISABLE=true ./target/release/probes --dev B580 --validate --out results/b580/<date> p8
```
(or, from `probes/`, `tools/run_b580.sh OUTDIR --validate p8`, which also logs to
`OUTDIR/RUNS.txt`).

780M: build on the host with its own cargo, then run every command under the GPU lock, e.g.
from `~/wmma-verify-probes/probes`:
```
../run_780m.sh <outdir> --validate p8
../run_780m.sh <outdir> --validate cases=../cases/nan.txt
PROBE_ENV=RADV_DEBUG=shaders ../run_780m.sh <outdir> --validate isa
python3 tools/isa_extract.py radv <outdir>/isa.stderr <outdir>/isa.txt '<command from RUNS.txt>' > p9_isa.txt
```
The wrapper runs `MESA_SHADER_CACHE_DISABLE=true flock <lock> ./target/release/probes ...` and
logs the invocation.

`probes <cmd>` takes `info`, `p1`..`p8`, `isa` or `cases=FILE`. `cases=FILE` rejects malformed
rows with a line-numbered error before anything is dispatched. Malformed means an unknown
accumulator, a step count outside 1..=64, an index beyond K*STEPS, a hex operand wider than its
format (16 bits for fp16 C, a and b), or a decimal not exact in its format. It dispatches every
(accumulator, step count) that occurs. A row without a device result
fails the run, so it can never pass silently. `--model NAME` evaluates
another model from `fitted.rs`. The default model is chosen by vendor and accumulator type.
