# Item 12 findings: newer conv2d kernels against the definition

No GPU. Kernels, pack shaders and host code are those of `ref/conv2d-pw-a96a98195d/`. Outputs: `tv/results/2026-12-26-item12/`.

**All 32 fp16 variants compute conv2d on every shape that was run**, with clamp bounds in order: 2823 runs, all ACCEPT.
73 of 73 wrong shaders get REJECT with a counterexample. An answer holds for one shape.

## Variant by variant (`variants.txt`)

| Variant | Table rows as they are / smaller | Shapes | Tall | Row tiles | Other mappings | ACCEPT / REJECT / UNKNOWN | Verdict |
|---|---|---|---|---|---|---|---|
| `amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr` | 3 / 10 | 56 | 6 | - | 68 | 143 / 0 / 0 | ACCEPT |
| `amd_t32x64_f32_alc_af_sd_mk_bt_wr` | 10 / 1 | 56 | 6 | - | 67 | 140 / 0 / 0 | ACCEPT |
| `amd_t32x64_f32_alc_af_sd_bt_wr` | 9 / 1 | 56 | 6 | - | 67 | 139 / 0 / 0 | ACCEPT |
| `amd_t16x32_f16_alc` | 50 / 0 | 56 | 6 | - | 11 | 123 / 0 / 0 | ACCEPT |
| `amd_t16x32_f16_alc_af_dg_tu_bt` | 24 / 6 | 56 | 6 | - | 11 | 103 / 0 / 0 | ACCEPT |
| `nvidia_t16x32_f16_alc` | 25 / 0 | 56 | 6 | - | 12 | 99 / 0 / 0 | ACCEPT |
| `amd_t32x64_f32_alc_af_sd_dg_tu_bt` | 3 / 7 | 56 | 6 | - | 11 | 83 / 0 / 0 | ACCEPT |
| `amd_t64x64_f32_alc_af_sd` | 3 / 7 | 56 | 6 | - | 11 | 83 / 0 / 0 | ACCEPT |
| `nvidia_t16x32_f16_alc_af_dg` | 3 / 3 | 56 | 6 | - | 11 | 79 / 0 / 0 | ACCEPT |
| `amd_t32x64_f32_alc_af_dg_tu_bt` | 1 / 4 | 56 | 6 | - | 11 | 78 / 0 / 0 | ACCEPT |
| `amd_t32x64_f32_alc_af_sd` | 2 / 3 | 56 | 6 | - | 12 | 79 / 0 / 0 | ACCEPT |
| `amd_t16x32_f16_alc_af_dg` | 4 / 0 | 56 | 6 | - | 11 | 77 / 0 / 0 | ACCEPT |
| `amd_t64x128_f32_alc_af_sd_dg_tu_bt` | 0 / 3 | 56 | 6 | - | 11 | 76 / 0 / 0 | ACCEPT |
| `amd_t64x64_f32_alc_af_sd_dg` | 0 / 3 | 56 | 6 | - | 11 | 76 / 0 / 0 | ACCEPT |
| `amd_t16x32_f16_alc_af_dg_tu` | 2 / 0 | 56 | 6 | - | 11 | 75 / 0 / 0 | ACCEPT |
| `amd_t16x32_f16_alc_af_sk2_dg` | 2 / 0 | 56 | 6 | - | 12 | 76 / 0 / 0 | ACCEPT |
| `amd_t64x64_f32_alc_af_dg_tu_bt` | 0 / 2 | 56 | 6 | - | 11 | 75 / 0 / 0 | ACCEPT |
| `amd_t64x64_f32_alc_af_sd_dg_tu_bt` | 0 / 2 | 56 | 6 | - | 11 | 75 / 0 / 0 | ACCEPT |
| `amd_t128x64_f32_alc_af` | 0 / 1 | 56 | 6 | - | 11 | 74 / 0 / 0 | ACCEPT |
| `amd_t128x64_f32_alc_af_sd` | 0 / 1 | 56 | 6 | - | 11 | 74 / 0 / 0 | ACCEPT |
| `amd_t16x32_f16_alc_af_dg_ti` | 1 / 0 | 56 | 6 | - | 12 | 75 / 0 / 0 | ACCEPT |
| `amd_t32x64_f32_alc_af_sd_dg_ti` | 1 / 0 | 56 | 6 | - | 11 | 74 / 0 / 0 | ACCEPT |
| `amd_t64x128_f32_alc_af_dg` | 0 / 1 | 56 | 6 | - | 11 | 74 / 0 / 0 | ACCEPT |
| `amd_t64x128_f32_alc_af_sd_bt` | 1 / 0 | 56 | 6 | - | 11 | 74 / 0 / 0 | ACCEPT |
| `amd_t64x128_f32_alc_af_sd_dg` | 1 / 0 | 56 | 6 | - | 11 | 74 / 0 / 0 | ACCEPT |
| `amd_t64x64_f32_alc_af` | 1 / 0 | 56 | 6 | - | 12 | 75 / 0 / 0 | ACCEPT |
| `amd_t64x64_f32_alc_af_sd_dg_ti` | 0 / 1 | 56 | 6 | - | 11 | 74 / 0 / 0 | ACCEPT |
| `amd_t64x64_f32_alc_af_sd_dg_tu` | 0 / 1 | 56 | 6 | - | 11 | 74 / 0 / 0 | ACCEPT |
| `amd_t96x128_f32_alc_af_ps` | 0 / 1 | 56 | 6 | - | 11 | 74 / 0 / 0 | ACCEPT |
| `amd_t96x128_f32_alc_af_ps_sd` | 0 / 1 | 56 | 6 | - | 11 | 74 / 0 / 0 | ACCEPT |
| `amd_t16x32_f16_alc_i2c` | 1 / 1 | 56 | 0 | 2 / 56 | 12 | 128 / 0 / 0 | ACCEPT |
| `amd_t16x32_f16_alc_sk2_i2c` | 1 / 0 | 56 | 0 | 2 / 56 | 11 | 126 / 0 / 0 | ACCEPT |

- "Table rows": the layers of `780m_fp16_rows.txt` with the variant the table names, as they are or
  replaced by a smaller shape (`rows_0.txt`, `rows_1.txt`).
- "Shapes": see the next section (`shapes_0.txt`, `shapes_1.txt`). "Tall": three or more M tiles with
  the work-group limit in y lowered to 2, so that the grid goes on in z (`tall.txt`). The multiply of an
  `_i2c` variant never does that: the gather needs a work group for every 4 pixels in y, the multiply one
  for every 16, and the host refuses the shape when the gather's do not fit (`Conv2dGemm.cpp:908-920`).
- "Row tiles": the host gathers and multiplies a matrix of more than 16 MiB in several tiles of output
  rows (`Conv2dGemm.cpp:1093-1096`), all on the same image. First number: two large shapes with two
  tiles each (`tiles.txt`). Second: the 56 shapes with this one constant of the host lowered to 6000
  bytes, 35 (`i2c`) and 35 (`sk2_i2c`) of them in two to five tiles (`small_tiles.txt`).
- "Other mappings": invocations put into subgroups in an interleaved way (`shapes_interleaved.txt`, one
  fifth of the shapes) and, for `_wr`, matrix elements given to invocations by columns instead of rows
  (`wr_columns.txt`, all shapes). Vulkan leaves the second to the driver; the answer is the same.
- In the output lines of split-K variants both numbers of work groups include the merge.

### How the `_i2c` variants are checked

The gather runs first, all its work groups. Its writes are checked for bounds and for two invocations
writing one texel, its reads of the input for bounds. What it wrote (input elements, zeros, or nothing) is
the image the multiply reads; a texel that was not written is undefined, or holds what the row tile
before left there. The output is compared with the definition at the end only, so the layout of the matrix
is not an assumption. Of the 56 shapes per variant 12 take the `_sub` gather.

- The third gather in `ref/`, `conv2d_im2col_texture3d_half_fast`, is not used: `conv2d_gemm_impl` has
  `fast_gather = false` by default and the route does not set it (`Conv2dGemm.h:83`, `Conv2d.cpp:569-581`).
  It was not checked.
- When the gathered K is above 32768 the host splits the channels into chunks and dispatches another
  kernel (`_i2c_ck`, `Conv2dGemm.cpp:712-732`), which is not one of the 32. `tv spec` answers UNKNOWN for
  such a job. No table row is that large.
- A 1x1 kernel never reaches these variants (`Conv2dPW.cpp:1187-1188`).

## Shapes

- **Table rows.** A row with more than 100 million multiplications (60 of 208) is replaced
  (`tv/host/rows.txt`, comment above each). The smaller shape has the same C_in modulo twice the K tile, C_out
  modulo twice the N tile and pixel count modulo the M tile, the same kernel, stride, padding and dilation,
  and the same kernel taps that read the input, so also the same K after the gather modulo twice the K
  tile. `tv/host/check_rows.py` compares all 60 with the table, with the tiles of `Conv2dPW.cpp` and
  without the generator: 0 differences (`check_rows.txt`). The first version had another C_out remainder in
  36 of the 60 and fewer live taps in 14; those shapes were made and run again.
  The table has no bias or epilogue; the 56 combinations are dealt out over the rows.
- **56 shapes per variant**, in `tv/host/shapes.txt`: every epilogue the host can ask
  for, which is none, relu, clamp or leaky relu, with no residual or add, sub or mul, the residual with
  and without a scale, all with and without bias. The host refuses a scale without a residual.
- **C_out** is one tile, less, more, and every remainder modulo 4; the number of pixels is a full M tile, one
  more, a tail, and less than one tile.
- **Kernels** for `_dg`: 1x1 to 7x7, also not square, strides to 3, padding also larger than the kernel
  reaches, dilations to 12. The 1x1 route takes only kernel 1x1, stride 1 and padding 0.
- **C_in** not a multiple of the K tile for `_mk` and for `_dg` without `_tu`; `_ti` takes multiples of
  8. `_i2c` has C_in 15, 29, 30, 31, 37, 61, 62 and 127 with kernels that make K a multiple of 32.
  For `_tu` and for the 1x1 route without `_mk` the host refuses it, so there is no such shape.
  The last column of `variants.txt` lists what each variant covers and what the host excludes.

- **Clamp bounds**, in `tv/host/clamp.txt`: 101 more runs, not in the totals above. Row 16 of the table and the
  first shape of every variant with reversed, equal and ordered bounds, and two with bounds that are
  equal after rounding to f16: 67 ACCEPT, 34 REJECT, 0 UNKNOWN (`clamp.txt`). The clamps of the other shapes
  are from -0.1 to 0.7.

## Parameters

The parameters are not transcribed. `tv/host/` compiles the unchanged `Conv2dPW.cpp`, `Conv2dGemm.cpp`
and `Conv2dIm2Col.cpp` against small stand-ins for graph, device and tensors, runs them on each shape and
records the dispatches (`tv/host/README.md`).

| Parameter | C++ |
|---|---|
| tile, grid, subgroup size, options | table, `Conv2dPW.cpp:123-662` |
| work-group counts | `Conv2dPW.cpp:1034-1050` |
| push constants | `Conv2dGemm.cpp:1680-1688`, `Conv2dPW.cpp:1690-1698`, `:1997-1999`, `Conv2d.cpp:61-75` |
| specialization constants | `Conv2dGemm.cpp:1691-1695`, `Conv2dPW.cpp:1700-1705`, `Conv2d.cpp:77-88` |
| pack shader and its parameters, 1x1 route | `Conv2dPW.cpp:1605-1654`, `:2069-2083` |
| pack shader and its parameters, direct route | `Conv2dGemm.cpp:53-65`, `:273-277`, `:1409-1410`, `:1656-1668` |
| taps that are packed (`live`) | `Conv2dGemm.cpp:72-91` |
| split-K scratch and merge | `Conv2dPW.cpp:1080-1091`, `Conv2dGemm.cpp:589-672` |
| gather shader: which, push constants, bindings | `Conv2dGemm.cpp:1275-1307`, `Conv2dIm2Col.cpp:210-242`, `:267-269` |
| work groups of the gather | `Conv2dIm2Col.cpp:52-63`, `:93-107` |
| gathered image, row tiles | `Conv2dGemm.cpp:1090-1096`, `:1176-1191`, `:1270-1330` |
| shared memory | `Conv2dPW.cpp:1004-1032` |

**Second look.** `tv/host/second_look.py` computes every value again from formulas written by hand from
these lines, and compares it with the harness: 45739 values of 2004 jobs, 3168 of the 112 jobs with small row
tiles, 4098 of the 180 tall jobs, 2307 of the 101 clamp jobs and 4695 of the 208 table rows at their full size, 0 different
(`second_look.txt`).

**Origin of the files.** `provenance.txt` compares the copied host code and the sources in `ref/` with
commit a96a98195d. The first version of this work had copied `Conv2d.h` and some line numbers from an older
revision; that is corrected, and no parameter changed. Generating the modules again gives the same GLSL for
all 47; the SPIR-V of the gather, pack, merge and `_i2c` modules is byte-identical, 25 of the other
convolution kernels differ in a few instructions of the optimizer. The modules in `ref/` are what was checked.

## Wrong shaders (`mutants.txt`)

`tv/host_mutants.py` changes the GLSL of a convolution, pack, merge or gather shader, compiles it and runs 28
of the variant's shapes; for the `_i2c` variants also the same 28 with small row tiles, 56 in all. The 16
unchanged sources take the same path and get ACCEPT every time. The first counterexample of each mutant is
in the file. 42 of the 56 `_i2c` runs use the default gather and 14 the `_sub` gather; a change to one of
them (`i2c-`, `sub-`) can only show in its own runs.

| Mutant | Variant | Change | REJECT (of 28, `_i2c` of 56) | Found as |
|---|---|---|---|---|
| wr-tile-swap | `amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr` | the two weight tiles of a subgroup swapped | 28 | value |
| wr-k-swap | `amd_t32x64_f32_alc_af_sd_bt_wr` | the two K halves of the weight tile swapped | 28 | value |
| wr-sg-swap | `amd_t32x64_f32_alc_af_sd_mk_bt_wr` | each subgroup loads the weights of the other | 28 | value |
| wr-row-major | `amd_t32x64_f32_alc_af_sd_bt_wr` | weight matrix loaded row-major | 28 | value |
| wr-n-unpadded | `amd_t32x64_f32_alc_af_sd_bt_wr` | column count C_out instead of C_out rounded up to 4 | 21 | value |
| wr-half-swap | `amd_t32x64_f32_alc_af_sd_bt_wr` | two matrix elements swapped on the way through 32-bit words | 28 | value |
| wr-words-stale | `amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr` | words not refreshed in the loop: weights of an earlier K step | 24 | value |
| wr-set-reused | `amd_t32x64_f32_alc_af_sd_mk_bt_wr` | last weights of an even number of K steps not loaded | 9 | value |
| fw-load | `amd_t32x64_f32_alc_af_sd_bt_wr` | half matrix loaded from shared `float` words that hold 1.0, taken for ones | 28 | value |
| fw-store | `amd_t32x64_f32_alc_af_sd_bt_wr` | half matrix of ones stored into shared `float` words, these taken for 1.0 | 28 | value |
| fw-swap | `amd_t16x32_f16_alc_af_dg` | result matrix through shared `float` words, the halves of each word swapped | 28 | value |
| wr-step-even | `amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr` | last K step left out when their number is even | 11 | value |
| wr-step-odd | `amd_t32x64_f32_alc_af_sd_mk_bt_wr` | last K step left out when their number is odd | 19 | value |
| dg-step-last | `amd_t16x32_f16_alc_af_dg` | last K step left out | 19 | value |
| dg-steps-floor | `amd_t16x32_f16_alc_af_dg` | partial K step at the end left out | 11 | value |
| mk-mask-short | `amd_t32x64_f32_alc_af_sd_mk_bt_wr` | mask of the last K step one texel short | 15 | value |
| mk-mask-step | `amd_t32x64_f32_alc_af_sd_mk_bt_wr` | the last K step masked as a whole in every other texel | 28 | value |
| dg-lane-mask | `amd_t16x32_f16_alc_af_dg` | the last input channel masked | 28 | value |
| dg-pad-value | `amd_t16x32_f16_alc_af_dg` | positions outside the input read texel (0, 0) instead of 0 | 18 | value |
| tu-pad-value | `amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr` | the same, input position tested once per step | 19 | value |
| ti-pad-one | `amd_t32x64_f32_alc_af_sd_dg_ti` | padding value 1 instead of 0 | 19 | value |
| dg-gather-x | `amd_t16x32_f16_alc_af_dg` | gathered column off by one | 28 | value |
| dg-gather-tap | `amd_t16x32_f16_alc_af_dg` | tap row computed with the kernel height | 13 | value |
| tu-gather-y | `amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr` | gathered row off by one tap | 28 | value |
| tu-gather-c4 | `amd_t64x64_f32_alc_af_dg_tu_bt` | input channel texel off by one | 28 | bounds, value |
| ti-gather-step | `amd_t32x64_f32_alc_af_sd_dg_ti` | one tap for the whole K step where a step holds two | 22 | bounds, value |
| dg-swap-pad | `amd_t64x64_f32_alc_af_dg_tu_bt` | paddings swapped | 12 | value |
| wr-tail-lost | `amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr` | a partial output channel texel not stored | 21 | ownership |
| wr-tail-twice | `amd_t32x64_f32_alc_af_sd_mk_bt_wr` | one output channel texel past the last stored | 21 | bounds |
| dg-tail-weight | `amd_t16x32_f16_alc_af_dg` | the last output channel texel gets the weights of the one before | 28 | value, bounds |
| mk-tail-bias | `amd_t32x64_f32_alc_af_sd_mk_bt_wr` | the last output channel texel gets the bias and scale of the one before | 18 | value |
| wr-bar-loop | `amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr` | barrier in the K loop dropped | 24 | race |
| wr-bar-last | `amd_t32x64_f32_alc_af_sd_bt_wr` | barrier before the last K step dropped | 7 | race |
| wr-bar-first | `amd_t32x64_f32_alc_af_sd_mk_bt_wr` | barrier after the first staging dropped | 28 | race |
| sd-bar-read | `amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr` | subgroup barrier between matrix store and read-back dropped | 28 | race |
| sd-bar-next | `amd_t32x64_f32_alc_af_sd_bt_wr` | subgroup barrier before the next fragment dropped | 28 | race |
| sd-slice | `amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr` | result drained through the slice other subgroups still read | 11 | race |
| sd-region | `amd_t32x64_f32_alc_af_sd_dg_ti` | drain regions of the subgroups overlap | 28 | race |
| sk-part-merge | `amd_t16x32_f16_alc_af_sk2_dg` | the merge leaves out the first part | 28 | value |
| sk-part-last | `amd_t16x32_f16_alc_af_sk2_dg` | the second part ends one K step early | 28 | value |
| sk-part-same | `amd_t16x32_f16_alc_af_sk2_dg` | both parts sum the first half | 28 | value |
| sk-overlap | `amd_t16x32_f16_alc_af_sk2_dg` | both parts written to the same scratch | 28 | race |
| sk-scratch-low | `amd_t16x32_f16_alc_af_sk2_dg` | scratch starts inside the packed weights | 28 | race |
| sk-tiles | `amd_t16x32_f16_alc_af_sk2_dg` | part number taken from the wrong end of the work-group number | 15 | race |
| pack-wr-col | `amd_t32x64_f32_alc_af_sd_dg_tu_bt_wr` | K order inside a weight column reversed | 28 | value |
| pack-dg-tap | `amd_t16x32_f16_alc_af_dg` | taps packed column by column | 10 | value |
| pack-wr-rows | `amd_t32x64_f32_alc_af_sd_mk_bt_wr` | zero rows past the last input channel not written | 19 | value |
| i2c-x | `amd_t16x32_f16_alc_i2c` | gathered column off by one | 42 | value |
| i2c-y | `amd_t16x32_f16_alc_sk2_i2c` | gathered row off by one tap | 42 | value |
| i2c-swap-pad | `amd_t16x32_f16_alc_i2c` | paddings swapped | 28 | bounds, value |
| i2c-swap-dil | `amd_t16x32_f16_alc_i2c` | column step uses the dilation of the rows | 16 | value |
| i2c-pad-one | `amd_t16x32_f16_alc_i2c` | padding value 1 instead of 0 | 36 | value |
| i2c-pad-edge | `amd_t16x32_f16_alc_sk2_i2c` | one column past the right edge read as input | 22 | bounds |
| i2c-taps | `amd_t16x32_f16_alc_i2c` | taps gathered column by column | 32 | value |
| i2c-c4 | `amd_t16x32_f16_alc_i2c` | input channel texel off by one | 42 | value |
| i2c-c-pad | `amd_t16x32_f16_alc_i2c` | C_in instead of C_in rounded up to 4 | 32 | value |
| i2c-last-k | `amd_t16x32_f16_alc_i2c` | last texel of K not written | 42 | value |
| i2c-last-m | `amd_t16x32_f16_alc_sk2_i2c` | last pixel of a row tile not written | 42 | value |
| i2c-race | `amd_t16x32_f16_alc_i2c` | two invocations store to the same texel | 42 | race |
| i2c-store | `amd_t16x32_f16_alc_sk2_i2c` | stored at the row of the whole output, not of the tile | 15 | bounds |
| i2c-clamp | `amd_t16x32_f16_alc_i2c` | a clamp with reversed bounds added to the texel | 36 | value |
| i2c-clamp-mask | `amd_t16x32_f16_alc_i2c` | the same, with all of its bits masked out | 36 | value |
| i2c-shift-mask | `amd_t16x32_f16_alc_i2c` | the texel's bits shifted by 32 or more, masked out and added | 42 | value |
| i2c-div-mask | `amd_t16x32_f16_alc_i2c` | the same with a division by zero | 42 | value |
| i2c-tile-in | `amd_t16x32_f16_alc_i2c` | every row tile gathers the rows of the first | 15 | value |
| i2c-tile-out | `amd_t16x32_f16_alc_i2c` | every row tile written to the first output rows | 18 | value |
| i2c-tile-sum | `amd_t16x32_f16_alc_sk2_i2c` | partial sums of every row tile written to the first pixels | 18 | value |
| sub-row | `amd_t16x32_f16_alc_i2c` | first live kernel row ignored | 14 | value |
| sub-col | `amd_t16x32_f16_alc_sk2_i2c` | first live kernel column ignored | 12 | value |
| sub-width | `amd_t16x32_f16_alc_i2c` | kernel width instead of the live width | 2 | value |
| i2c-pack-tap | `amd_t16x32_f16_alc_i2c` | weight taps packed column by column | 34 | value |
| i2c-part-merge | `amd_t16x32_f16_alc_sk2_i2c` | the merge leaves out the first part | 56 | value |
| i2c-part-last | `amd_t16x32_f16_alc_sk2_i2c` | the second part ends one K step early | 56 | value |

The two values in a counterexample are computed exactly, from small integer data and the push constants
the host gives. Every counted shader has a counterexample in the file, in full: both values; or
the output element and what is undefined in it, `pack-wr-rows`, `i2c-last-k`, `i2c-last-m`, `i2c-clamp`,
`i2c-clamp-mask` and `i2c-shift-mask`, which have no value to show; or the instruction with undefined behaviour,
`i2c-div-mask`; or, for races, bounds and ownership, the accesses. The script counts no REJECT without one.

Three more shaders read `gl_SubgroupInvocationID`: the gather, a pack and the merge, each with that number
added to its first coordinate (`sg-gather`, `sg-pack`, `sg-merge`). They get UNKNOWN on every shape that
uses them, and do not count as REJECT: the host fixes the subgroup size of the multiply only.

Another three have the right values and get UNKNOWN on all 28 shapes, because a cooperative access is not known to
be aligned (next section): the result matrix through single `float` words (`fw-align`), the same with rows 36
bytes apart (`fw-stride`), and the weight buffer of a `_wr` kernel seen as an array of `uint` (`wr-align`).

Two more change the weight pack shader of `amd_t32x64_f32_alc_af_sd_bt_wr` so that an index is computed in too few bits, or may
be: `pack-f16-index` converts the index of the weight to f16 and back, `pack-mediump` has `precision mediump int`, which
reaches the index of the packed weight. They run on the 28 shapes and on table rows 22 and 36 (65536 and 276480 weights). Where
every index fits they are right and get ACCEPT, on 6 and 29 of the 30; otherwise UNKNOWN, on 24 and 1. They do not
count as REJECT: the tool does not compute what a device would read there, so it has no counterexample.

Eight more changes get ACCEPT on all shapes. They are equivalent and do not count:

- **eq-mk-mask** (one more texel unmasked) and **eq-dg-lanes** (lanes past C_in unmasked): the packed
  weights are zero there. Equal for finite values only.
- **eq-fw** (the result matrix goes through shared vectors of four `float` words and back): the same bits.
- **eq-wr-words** (weights not passed through 32-bit words): the same bits, as the source says.
- **eq-membar** (no `memoryBarrierShared` before `barrier()`): `barrier()` alone orders shared memory
  (`docs/FINDINGS-item8.md`).
- **eq-i2c-rows** (the gather's test for the last output row dropped): the rows concerned are past the
  output, and the multiply does not read them (`conv2d_pw_coopmat_body.glslh:290`, `:1209`).
- **eq-i2c-clamp** (the input row clamped to the rows of the input, minus itself, added inside the input): zero.
- **eq-sub-chunk** (the `_sub` gather's test for channels past the input dropped): it matters only with
  several chunks of channels.

## Changes to the tool

The rules were extended, not loosened: subgroup barriers (they order accesses of one subgroup only),
single matrix elements, cooperative matrix loads from storage buffers, scratch buffers written by one
dispatch and read by the next, an image written by the gather and read by the multiply, several row tiles,
and products of up to five factors. What is not known still gives UNKNOWN, also an order of dispatches other
than gather, multiply, ..., merge (`tv/src/spec/host.rs`, `plan`).

The reviews found that the tool was too trusting in thirteen places and too strict in two. Corrected:

- **Subgroups in the other shaders.** Pack, gather and merge ran with a subgroup size of 1. A shader among
  them that depends on subgroups (built-ins, group operations, barriers or memory operands of scope
  Subgroup, cooperative matrices) now gets UNKNOWN, also in item 10's `tv spec`. None in `ref/` does.
- **Bias and epilogue parameters.** Without a bias the host binds a tensor of zeros
  (`PrepackNode.cpp:43-53`); it was treated as some bias. Now it is zero, and the definition has a bias only
  if the convolution has one. Expressions are still compared with symbols for the push constants, which
  is stricter than needed. A counterexample uses the host's values, so also the right relation between the
  rounded and the unrounded copy. All dispatches of a job must have the same ones.
- **Bindings.** For every binding of pack, gather, multiply and merge the recorded tensor, its kind (buffer,
  2D or 3D texture) and access are checked, for input, output and residual also the size. The merge was
  given the buffer of the multiply whatever it bound. Something else than the host's interface gives
  UNKNOWN. Of the weight before packing the harness records only the name and the access; the name tells
  whether it is the whole weight or the copy with the live taps.
- **Half matrices in shared `float` words.** A cooperative matrix may have another component type than the
  shared array it is loaded from or stored to. For f16 matrices in `float` words the tool took the word's
  value for both halves, and a wrong shader got ACCEPT (`fw-load`, `fw-store`). Now a load takes the f16 whose
  bits are in its half of the word, and a store replaces that half only. No module of `ref/` does this: all
  their words are `uint`, which was handled.
- **Floating-point clamps with reversed bounds.** `FClamp` and `NClamp` were min(max(x, minVal), maxVal) for any
  bounds. Their result is poison if minVal > maxVal. With known bounds, those of constants and of the host's push
  constants, the order is checked, and the reason is kept through gather and split K. With bounds whose
  order is not known, the upper bound becomes an expression that is poison if the lower one is larger. A value that
  contains it is never equal to the definition. REJECT needs an assignment the question is about on
  which the value differs or a clamp in it is reversed; without one the answer is UNKNOWN.
- **Poison and masks.** `poison & 0` was folded to 0 before the operand was looked at, likewise `false && poison` and
  `true || poison`, and a wrong gather got ACCEPT (`i2c-clamp-mask`). SPIR-V tells poison from an undefined value: an
  operation that consumes poison gives poison, while an undefined value is some value of its type at each use, so
  `undefined & 0` is 0. The tool now does the same. Poison are a reversed clamp, a shift by 32 or more, and
  variables and shared memory nobody wrote; `OpUndef` and elements of an image or buffer nobody wrote are
  undefined. An operand that only may be poison is not dropped by a mask, a shift, a logical operation or a factor 0.
- **Undefined operands.** An earlier version of this text claimed more for the last two points than the tool did. An integer
  operation, comparison or logical operation with an undefined operand gave "undefined". That lost two things. The
  operation may give poison: `(OpUndef >> x) & 0` and `((x >> x) | OpUndef) & 0` were folded to 0, and two wrong gathers
  got ACCEPT (`shiftbase`, `undef` in `tv/tests/data/integer/`). And the result is not any value: `OpUndef | 1` is never
  0 and `0 >> (OpUndef & 1)` is always 0, but two gathers with the right values got REJECT (`odd`, `small`). Now such an
  operation stays an expression, and an output, branch, address or divisor that depends on it is UNKNOWN. All
  four gathers get UNKNOWN. The tool does not try to decide them.
  Only this is still decided with an undefined value:
  - it is used directly as a shift amount, as a divisor or as an index, where it can be too large or 0: poison,
    undefined behaviour or an access outside the bounds;
  - it reaches the output only through float arithmetic, `FMin`, `FMax` or `FClamp`. It can be NaN, and these can return
    NaN, so the output is wrong for some data. `NMin`, `NMax`, `NClamp`, a comparison, a clamp bound and the
    conversion to an integer do not let NaN through and give UNKNOWN;
  - both arms of a select are undefined, so the condition does not matter.
- **Packed words with a poisoned half.** A word one half of which is poison is poison as a whole when it is used as a word;
  in memory the halves are separate. This was applied only if the half was already known to be poison.
  `unpackHalf2x16(packHalf2x16(vec2(x, clamp(x, x, 0)))).x` gave x, and a wrong gather got ACCEPT (`packed`): for x = 1 the clamp
  is reversed. Now a word with a half that may be poison is kept as a whole. If a half is poison for all data
  the value is undefined, otherwise it is UNKNOWN.
- **Invalid shifts and divisions.** These were noticed only if both operands were known numbers. With a texel on
  the left, a shift by 4095 or a division by zero became an ordinary expression, a mask with 0 removed it, and
  three wrong gathers got ACCEPT, one of them with an unused 1 / 0 (`tv/tests/data/integer/`). Now the right operand is
  checked before anything is simplified, whatever the left one is. A shift by 32 or more is poison. An
  integer division or remainder by zero that is executed is undefined behaviour and REJECT, also if nothing uses its
  result; so are a divisor that is undefined and a signed division of the smallest integer by -1. A shift by a number
  that depends on data may be poison, and a mask does not remove it. A divisor that depends on data, and signed
  division of data by -1, are UNKNOWN. A float quotient whose divisor may be zero is no longer removed by a factor 0.
- **The two copies of a parameter in an fp32 epilogue.** The host passes each parameter rounded to f16 and unrounded.
  The conversion of the unrounded one to f16 gave the rounded one only in kernels with an fp16 epilogue. In a `_wr`
  kernel the bound `a == float(half(a)) ? a : b` was therefore a, and the wrong shader got ACCEPT with a = -0.1
  (`tv/tests/data/clamp/round.spv`). Now it holds for both, also through min, max and the sign, and copies that are the
  same number stay one symbol. Constants are rounded as well.
- **Poison that is not selected.** This was too strict: a select on data with an undefined arm was undefined, so
  `a <= b ? clamp(x, a, b) : clamp(x, b, a)` got REJECT. `OpSelect` does not pass on the arm it does not choose. Comparisons of
  constants and of the host's push constants are now computed. Where the condition depends on data, REJECT needs an
  assignment that chooses the undefined arm or gives another value; otherwise UNKNOWN. In row 16 this shader gets ACCEPT
  with bounds in order. With a = 1, b = 0 it gives clamp(x, 0, 1), the definition min(max(x, 1), 0) = 0: REJECT, by its value.
- **An index computed in f16 or f32.** An integer converted to a float was taken as exact, whatever the float type, and constant
  float arithmetic was checked only for being exact in f64. A pack shader with `t_weight_src[int(float16_t(src_idx))]`
  got ACCEPT, also with 368640 weights: in f16, 2049 becomes 2048, and from 65520 on the value is infinite. Now a known
  number has to be a value of the type it is computed in, whether it comes from an integer or from float arithmetic on constants;
  otherwise the answer is UNKNOWN. A conversion of a constant to f16 (`OpFConvert`, `packHalf2x16`) is different, because the
  constant may be data. It is rounded to nearest as before, but the direction of rounding is up to the implementation, so the answer
  is UNKNOWN where the rounded number, or one computed from it, becomes an integer or is compared with a known number. An index
  that takes this way had got REJECT where nearest gives another element. Expressions of tensor data and of the push
  constants are treated as before.
- **`RelaxedPrecision` on integers.** The decoration (`mediump` in GLSL) was allowed and then ignored. It lets a device compute a 32-bit
  integer operation in 16 bits. The same pack shader with `precision mediump int` got ACCEPT with 276480 weights, where indices go
  above 32767. Now every integer that such an operation reads or gives has to fit 16 bits, as a signed number if its type or the
  operation is signed, and a shift has to be by less than 16; otherwise the answer is UNKNOWN. The same holds for variables,
  struct members, function parameters and results with the decoration, and an integer that depends on data, such as the bits
  of a float, is not decided there. Values that fit are unchanged.
  In `ref/` the 16 `_sd` convolution modules have the decoration, on `SubgroupLocalInvocationId` and its load, whose values are
  below 32.
  On floats the decoration belongs to rounding and stays accepted for tensor data. A known number is again the exception: an
  index kept in a `mediump float` has to be an f16, otherwise UNKNOWN; it got ACCEPT before.
  Both rules are tested with six pack shaders, each with a shape that leaves the range and one that does not
  (`tv/tests/data/precision/`).
- **Alignment of cooperative accesses.** Pointer and stride of a cooperative load or store have to be
  multiples of 16 bytes, or of the size of a row (column-major: a column) if that is smaller
  (VUID-RuntimeSpirv-OpCooperativeMatrixLoadKHR-08986). This was not checked. Now both are computed in bytes for
  shared memory and storage buffers. The tool knows offsets, not addresses. It takes a variable to start at a
  multiple of the base alignment its type has in the Standard Storage Buffer Layout, 16 for an array of
  `uvec4` and 4 for one of `float`, and of nothing more. If that does not give the alignment, the answer is
  UNKNOWN, or REJECT if the values are wrong too.
  A buffer array with gaps between its elements is UNKNOWN as well, and so is a load or store with the operand
  `Aligned` that promises more than the type of its pointee has.

**How the modules of `ref/` meet the alignment** (`coop_accesses.txt`, from `tv/host/coop_accesses.py`): the 32
convolution modules have 640 cooperative loads and stores, 592 in shared memory and 48 from the weight buffer of
the `_wr` variants. All go through a pointer to a `uvec4`, 16 bytes, in an array of these, so pointer and stride are
multiples of 16 bytes for every index. The matrices are 16x16, f16 or f32, and need exactly that. What remains
assumed is that an array of `uvec4` starts at a multiple of 16 bytes, its base alignment in the standard layout: the
modules do not state an address, for shared memory not even an offset.

**Item 10.** Its `tv spec` has no values for the push constants. For a clamp its question is now explicitly about
activation_a <= activation_b, and its answers for clamps hold for that only. All its saved
verdicts are reproduced, those of the random edits among them (`rerun.txt`). An earlier version of this text said that the edits of
seeds 5210 and 5594 make a clamp bound depend on data, and gave them UNKNOWN. That was wrong. Both replace the lower
bound of the clamp by a constant: seed 5210 by 0 (`%2290 = OpFConvert` of `%1028`), seed 5594 by 1 (`%587` of `%443`). The tool
stopped at the unknown order of that constant and activation_b before it looked for a counterexample. There is one with
ordered bounds: activation_a = -8, activation_b = 8, convolution plus bias = -1, residual = scale = 1 gives -1, and the
edits give 0 and 1. Both are REJECT again.

No verdict on a shader of `ref/` changed.

## Tests and earlier results

- `cargo test --locked --release` in `tv/` passes: 51 tests (`cargo_test.txt`), 22 of them new in
  `tv/tests/host.rs`.
- The saved results of items 7, 8 and 10 are reproduced with the final program (`rerun.txt`):
  `summary.txt`, `coverage.txt`, `barriers.txt`, `spec_shapes.txt`,
  `spec_shapes_interleaved.txt`, `spec_mutants.txt` and `variant_events.txt` byte for byte. In
  `spec_fuzz.txt` all 700 random edits have the saved verdict (six are time-outs in both). Three of them (5403, 5526, 5540) hit
  the script's time limit while other jobs ran and were run again without it. One REJECT (5366) has another first violation: a
  branch on the result of a division by zero, before the image write with it. Times were not measured again.
- The outputs of this item were made again with the final program: the ten files with runs and `variants.txt` are byte-identical,
  `mutants.txt` has two new entries (`pack-f16-index`, `pack-mediump`) and is otherwise the same.
- `mutants.txt` holds item 7's Lean mutants. All 149 were run again from an empty directory and are caught,
  each with the saved output, before the later changes to `tv spec` (`float` words, clamps, poison, alignment, integer operations, undefined operands, precision), which that comparison
  does not use. The new file has the same lines but is not byte-identical: the block of
  `wgid-extra-drain` is in the order of `tv/mutants.py`, item 7 had added it at the end.
  Older texts say 148; the file and `tv/mutants.py` have 149.

## What ACCEPT does not cover

ACCEPT says that the shader gave the definition's values, without a race or an access outside the bounds, on the shapes
that were run and for the parameters of those jobs, in all work groups. It says nothing about other shapes. A
shader that is wrong only outside the tested set gets ACCEPT: one keyed to a size, stride or push constant no
job has, for example, or to a subgroup mapping that was not run. Such shaders were not looked for further. The five gathers of
the sixth review and the two pack shaders of the seventh are not in this group, they get UNKNOWN where they can be wrong. One kind of
shader that gets ACCEPT although Vulkan allows it to be wrong is known and stays: an index from a float division, see
"Rounding" below. The reviews found thirteen rules that let a wrong shader through, so another such rule cannot be excluded.

Also not covered:

- The `_fast` gather and the chunked `_ck` kernels, which no table row uses.
- Several row tiles together with more than 6 output channels at the real 16 MiB budget (memory of the
  tool); with the small budget up to 73 channels.
- The 60 large table rows at their real size, and every shape that was not run.
- Rounding, overflow, NaN and infinities of tensor data. Since item 14 an fp32 kernel that computes with tensor data in fp16 is
  UNKNOWN; the fp16 kernels do so by design and are not asked. Values are exact, `0 * x = 0`. A known number, such as an index, has to be
  exact in its type, with one exception: a float division is taken as exact if its result on paper is a value of the type.
  `uint(float(t) / 4.0)` gets ACCEPT, although Vulkan allows `OpFDiv` an error of 2.5 ULP, so that a device may give 2.9999998 for
  12 / 4 and the index 2. No module of `ref/` has an `OpFDiv` or converts between
  integers and floats.
- A resize after the graph is built, and the fallback to the tiled kernel, whose dispatch is empty in
  these cases.
- int8 and fp32 kernels, speed, the driver.
- Reversed clamp bounds in item 7's comparison with Lean (`tv check`): its interpreter still computes min(max).

## What remains trusted

- `tv spec` itself with its reading of the SPIR-V and Vulkan rules, the definition, and `spirv-val`
  (`docs/FINDINGS-item10.md`).
- The stand-ins in `tv/host/stub/` and `helpers.in.cpp`: tensor extents and the device limits of the
  780M. The check of the SPIR-V capabilities a shader needs is left out there.
- That the runtime puts a barrier between two dispatches when the second reads what the first wrote, and
  before the next row tile overwrites the gathered image.
- That an array of `uvec4`, shared or in a storage buffer, starts at a multiple of 16 bytes.
- Full subgroups of 32 in the multiply. The host requires the size; other mappings than those named above were not run.
