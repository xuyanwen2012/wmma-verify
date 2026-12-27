# Item 1: index math of `conv2d_wmma.glsl` (scope)

Target: `ref/a6ac00794b/conv2d_wmma.glsl` (G:line), `pack_conv2d_wmma_weight.glsl` (P:line),
`Conv2dWmmaFamily.cpp` (F:line), `Conv2dWmma.cpp` (D:line). Written 2026-12-14.

## Method
- Hand-transcribe the shader's index computations into Lean as pure functions over `Nat` / `Int`,
  with the tile constants of each variant as concrete values (yaml). Runtime shape values
  (W_out, H_out, C_in, C_out, kernel, stride, padding, dilation, input size) stay symbolic.
- 32-bit behaviour: shader `uint` / `int` values are modelled over `Nat` / `Int`. The one
  cast modelled explicitly is the `int -> uint` reinterpretation of a possibly negative
  position (G:265, G:300), by `toU` (two's complement mod 2^32, `toU_lt_iff`). Elsewhere the
  unbounded model equals the 32-bit one only where nothing wraps; proven no-overflow bounds
  (status 2026-12-15): C3 `pos_range` / `aPos_range` (under `Shape.Ok`, pixels m < M, live
  taps: the gather positions fit int32); D3 `weight_reads_inBounds` and D1 `src_inBounds`
  (under `Shape.Ok` and `VOk`: the fetch_w and load_weight indices fit int32); the K axis
  `kAxis_no_wrap` (under `Shape.Ok` and `VOk`: in_channels + 3, C4, TAPS, K4,
  4 * K4 + WG_TILE_K and num_k_steps fit uint32, G:147-148, G:444, G:454); F5 `Wmma.no_wrap`
  (under `Shape.Ok`, `VOk` and `InGrid`: tile_m, its start, m, n4 and the host's global size
  fit uint32). `Shape.Ok` alone does not suffice (`Shape.mk 65536 65536 4 1 1 8 65536 65536
  1 1 0 0 1 1` has TAPS = 2^32; `VOk` excludes it). Remaining assumption: no wrap in any
  expression not covered above. Statements over arbitrary natural tile starts
  (`end_to_end`, `wg_conv`) or an arbitrary `WgIn` (`Races.lean`) describe a shader
  execution only for dispatched tile starts / work-group ids under these conditions.
- Discharge with `decide` for constant-only goals and `omega` / `bv_decide` for the symbolic ones.
- Trust gap: the Lean model is a hand transcription. Each Lean definition cites the shader
  lines it transcribes. Update 2026-12-15 (item 7, `docs/FINDINGS-item7.md`): the definitions
  that `Events.lean` uses were compared event by event against the shipped SPIR-V of the three
  variants and of the pack shader. The shared stores, coopMatLoad / Store footprints and
  accumulator history are obtained by evaluating `storeAB`, `mmaStep`, `mainK` and `poolW`
  themselves (written for any value type, `Glue.lean`) on symbolic values, and the shared
  accesses of `Variant.events` (`Races.lean`) are compared with the interpreter's. That covers
  every image fetch, buffer access, shared access with its staged values, coopMatLoad/Store,
  output store, return, barrier and built-in / UBO / push-constant read of one work group. The SPIR-V was interpreted by `tv/`, and the comparison ran over 41 shapes and 95 work
  groups. Every instruction was executed, and the only branch sides never taken are proven
  dead (`tuLive_always`, `pack_guard_dead`). All events matched, and 106 Lean mutants were
  caught. The gap that remains is narrower and is listed in that document:
  - the interpreter's SPIR-V semantics;
  - floating point, which is symbolic only;
  - the epilogue arithmetic, whose source is not in `ref/`;
  - the `Events.lean` plumbing;
  - shapes outside the tested set, where the Lean theorems carry the general claim;
  - the driver's compilation.
- Out of scope here: the coopmat element layout (implementation-defined; coopMatLoad/Store are
  modelled only by their footprint), numerics, the epilogue (residual, activation, scale), races.

## Host preconditions the proofs may assume (each checked in host code)
| H | Fact | Where |
|---|---|---|
| H1 | batch 1, groups 1, channels-packed texture3d in/out, C_out = out_sizes.z, C_in = in_sizes.z | D:~90-103, G:55-57 |
| H2 | C_in, C_out, out_pixels, kernel_h, kernel_w >= 1 | F:215 |
| H3 | TAP_UNIFORM variants only when C_in % WG_TILE_K == 0 | F:219 |
| H4 | (out-1)*stride + (kernel-1)*dilation <= INT32_MAX per axis | D:121-131 |
| H5 | packed_k4 * N4 * 16 <= INT32_MAX; out_pixels <= INT32_MAX | F:227 |
| H6 | packed_k4 = ceil(K4 / (WG_TILE_K/4)) * (WG_TILE_K/4), K4 = kh*kw*ceil(C_in/4) | F:169-176 |
| H7 | dispatch: x = ceil(C_out/WG_TILE_N), y = clamp(m_tiles, 1, maxY), z = ceil(m_tiles/y), all within device limits | F:178-193, F:235-238, D:156-174 |
| H8 | WG size, subgroup count and shared bytes within device limits; required coopmat shape and subgroup size present | F:195-213 |

Status 2026-12-15 (item 6, `Host.lean`, `docs/FINDINGS-item6.md`): H1-H8 are transcribed and
`host_sound` proves that, under environment assumptions E1-E4 (input/output sizes in
[0, INT32_MAX], input H, W >= 1, weight sizes < 2^32, weight numel <= 2^62), an accepted shape
gives `Shape.Ok` and `VOk` for the shape the shader reads. `inW_pos`, `inH_pos`, `inW_lt`,
`inH_lt` are not host checks (E1/E2: texture extents). The checks run once at build time:
after a resize (`Resize.lean`) out_pixels >= 1, out_pixels <= INT32_MAX (H5) and the H4
position bounds hold only if the output does not grow beyond its build-time extents, which
`ref/` does not check but the framework does (`vTensor::check_sizes`, read 2026-12-26). Update 2026-12-15: F5 (`Wmma.no_wrap`) needs H5; after a resize with
INT32_MAX < M < 2^32 the padded tile range of H7 makes tile_m * WG_TILE_M wrap uint32 iff
z * y > 2^27 (M > 4294901760 at maxY = 65535; `ce5`: duplicate stores of tiles 0 .. 63486),
and below that the uint32 output stage is still F3-correct (`storeAtU_once`, Resize.lean).
Update 2026-12-15 (pre-review self-check): `ceK`, E4 does not bound `K()` of `rule_matches`
(F.h:99) for an empty weight (weight[0] = 0); int64 overflow (UB) on a path F:215 rejects, not
a hole in H1-H8.

## Theorems (per variant unless marked)

### A. Constants and shared memory (all `decide`)
- A1 Geometry well-formed: SG_TILE_M = MMAS_PER_SG_M * MMA_M, SG_TILE_N = MMAS_PER_SG_N * MMA_N,
  WG_TILE_K % MMA_K = 0, WG_TILE_K % 8 = 0, WG_TILE_N % 8 = 0; FRAG_LAYOUT implies MMA_K = MMA_N = 16
  (G:49-50, G:126-144).
- A2 Pool size: `sh` has max(POOL_AB, POOL_C) uvec4 (G:186) and equals `shared_bytes()/16` (F:144-153).
  Ties the C++ limit check to the shader.
- A3 Every shared-memory access is inside `sh`, and A, B and the two slices do not overlap:
  store_ab A and B stores (G:339, G:345), mma_step coopMatLoad footprints
  (offset + (rows-1)*stride + row width, G:360-375), drain coopMatStore footprints (G:400-405)
  and the drain read (G:428).

### B. Staging maps (`decide` over tid < WG_SIZE, p < passes)
- B1 A staging is a bijection: (p, tid) with p*WG_SIZE+tid < A_ITEMS -> (a_m, a_col) covers
  [0, WG_TILE_M) x [0, A_COLS) exactly once per K step (G:232-238, G:338).
- B2 Same for B: (p, tid) -> (b_k, b_col) covers [0, WG_TILE_K) x [0, B_COLS) exactly once (G:243-249, G:344).
- B3 Hence every shared A/B element of a slice is written each K step before it is read (with the
  barrier order of G:476-492; the order itself is item 8).
  DONE 2026-12-15: `storeAB_holds` (Glue.lean) at value level in program order; the barrier
  separation of item 8 in `Races.lean` (`races`).

### C. Gather = convolution (symbolic shapes, `omega` / `bv_decide`)
Spec: GEMM view of conv2d. A[m][k] with m = oy*W_out + ox, k = 4*k4 + j, k4 = tap*C4 + c4,
tap = ty*kw + tx, c = 4*c4 + j: A[m][k] = in[iy][ix][c] where iy = oy*sh - ph + ty*dh,
ix = ox*sw - pw + tx*dw, if tap < kh*kw and c < C_in and the position is inside the input, else 0.
- C1 General path: the 8 fp16 stored for item (a_m, a_col) at K step s equal
  A[min(m, M-1)][s*WG_TILE_K + 8*a_col + i], i < 8, including the mask (G:257-272, G:308-313).
  Key lemma: for a negative int position, `uint(pos) >= 2^31 > in_size` (H4, input extents < 2^31).
- C2 TAP_UNIFORM path equals the general path under H3 (G:285-306): one tap per K step, all
  channel lanes live, the 2-texel read stays inside the tap's channel range.
- C3 No int32 overflow in G:239-241, G:261-262, G:292-293 under H4.
- C4 Texture reads are in bounds or replaced by (0,0,0) before the read (G:271, G:301).

### D. Weights
- D1 Pack layout: element (k4*N4 + n4)*4 + dk, lane j of `pack_conv2d_wmma_weight` holds
  W[4*n4+j][4*c4+dk][tap] or 0 outside (P:47-75). Pack writes every element of the packed
  buffer exactly once (dispatch N4 x packed_k4).
- D2 `fetch_w(k, n4)` (G:276-279) reads B[k][4*min(n4,N4-1)+j] = that element, so B[k][n] = W[n][c][tap]
  for the k of C's spec, and 0 for k >= 4*K4.
- D3 Weight reads in bounds: ((k>>2)*N4 + n4)*4 + (k&3) < packed_k4*N4*4 for all k < num_k_steps*WG_TILE_K.
  Needs num_k_steps*WG_TILE_K = 4*packed_k4 (G:454 vs H6), which holds because 4 | WG_TILE_K.

### E. K loop
- E1 K steps 0 .. num_k_steps-1 cover k in [0, 4*K4) exactly once; every k beyond it has A = 0
  (tap >= TAPS) and B = 0, so the padded sum equals the conv2d sum (exact arithmetic; needs a sum
  library: Mathlib `Finset.sum`, or our own `List` sum to stay Mathlib-free at first).
- E2 Double buffer: step s computes on slice s%2 and stages slice (s+1)%2 (G:479-492); the prologue
  fills slice 0. (Ordering via barriers is item 8.)
  DONE 2026-12-15: `kLoop_inv`, `mainK_acc` (Glue.lean); slices never conflict within a barrier
  interval: `races` (Races.lean).

### F. Output
- F1 drain row map (G:414-419) inverts the pool layout written by coopMatStore (G:398-399) and the
  logical row of mma_step (G:359): lr = MMA_M*(MMAS_PER_SG_M*sg.y + g) + r. Constant, `decide`.
- F2 Within a work group, each (lr, lc4) of the tile is handled by exactly one (invocation, loop
  iteration) of G:412-413.
- F3 Across the dispatch (H7): every (m, n4) with m < M, n4 < N4 is stored exactly once; nothing
  outside is stored (G:422); work groups with tile_m*WG_TILE_M >= M return before any barrier
  (G:449, uniform per work group).
- F4 Rows m >= M (clamped to M-1 in staging, G:237) and texels n4 >= N4 (clamped, G:278) are
  computed but never stored.

## Order of work
1. Lean project, variant constants, A1-A3, B1-B2, F1-F2 (all decidable): first proofs, days. DONE 2026-12-14.
2. C1-C4, D3, F3-F4 (symbolic integer arithmetic), plus F5 (no uint32 wrap in the dispatch). DONE 2026-12-14.
3. DONE 2026-12-14, coopmat glue DONE 2026-12-15 (`Glue.lean`, `wg_conv`: one work group, the fp32
   value drain reads = conv2d; B3 and E2 at value level in program order). D1-D2 and E1 (needs a sum and a small tensor spec), then the end-to-end statement:
   for every stored (m, n4) the fp32 accumulators equal the exact conv2d sum
   (with coopMatMulAdd modelled as exact A*B+C; numerics are item 4).

## Expected value
The tail and boundary cases (M not a multiple of 32, C_out not a multiple of 64, C_in not a
multiple of 4, negative and past-the-edge taps, padded K steps) are exactly where TensorLean and
ATL found real bugs; F3/F4, C1 and D3 cover them here.
