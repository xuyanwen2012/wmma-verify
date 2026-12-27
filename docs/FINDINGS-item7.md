# Item 7 findings: the Lean transcription against the shipped SPIR-V

Run 2026-12-15 on branch `topic/item7`. Tools: `tv/` (Rust, no dependencies) and the Lean
executable `tvgen` (`lean/TvGen.lean`, `lean/WmmaVerify/Events.lean`). Committed outputs are in
`tv/results/2026-12-15/`: `summary.txt` (every case, work group and verdict), `coverage.txt`
(per-instruction execution counts and branch sides), `barriers.txt` (the static barrier report,
used by item 8) and `mutants.txt`.

Reproduce from a clean clone (no GPU):
```
cd lean && lake build                      # also builds tvgen
cd ../tv && CARGO_HOME=$PWD/.cargo-home cargo test --locked --release
./target/release/tv check --out <dir>      # the shape set, tv/shapes.txt
./target/release/tv barriers               # item 8 static report
python3 mutants.py -j 8 <dir>              # the Lean mutants (each: rebuild + the shape set; about an hour with -j 8)
python3 param_counts.py <dir>/summary.txt  # the parameter-read counts per case (table below)
```

## Result

- The four shipped modules under `ref/a6ac00794b/build/` are read by `tv`, which checks each
  file's sha256 against the table in that directory's `README.md` before parsing it
  (`check::load_module`):

  | Module | Lean name | sha256 |
  |---|---|---|
  | `conv2d_wmma_t32x64k32g21s32f32a_half.spv` | `vAmd` | `e2ff8ea4…31af` |
  | `conv2d_wmma_t32x64k32g21s32f32au_half.spv` | `vAmdU` | `8e374b2e…221d` |
  | `conv2d_wmma_t32x64k16g42s16m8flf32au_half.spv` | `vXe2` | `cb478b60…53a9` |
  | `pack_conv2d_wmma_weight_half.spv` | (pack) | `1f4d5c4d…ec55` |

- **41 cases, 95 work groups and 47 pack runs, 1,334,070 SPIR-V events compared: all match**
  (`summary.txt`, last line `failures: 0`). Per variant, the conv events are vAmd 108,639
  (31 WGs), vAmdU 291,015 (32 WGs) and vXe2 283,799 (32 WGs). The pack events are 650,617.
  These counts include the `param` events (reads of built-ins, UBO and push-constant fields,
  review round 2) as they appear in the SPIR-V. Per work group there is also one comparison of
  the shared-memory footprints of `Races.lean`'s `Variant.events` (95 of them, all match), and
  per variant one run of the definition checks `defsCheck` (3, all pass).
- **Review round 2: what changed.** The first version of this comparison derived the store
  addresses, the coopMatLoad footprints and the accumulator history in `Events.lean` from
  `aIdx`, `aLoadOff` and the like, without evaluating `storeAB`, `mmaStep` or `mainK`, so a
  broken `storeAB` / `mmaStep` produced the same report. Now:
  - the definitions of `Glue.lean` are written once for any value type (`WGg R`, `AccG R`,
    `StageG R`, `mulAdd` / `mmaLoop` / `mmaStep` / `mmaAll` over `R` with 0, + and *;
    `aWrites` / `bWrites` / `storeABTid` / `storeAB` / `storeAll` / `applyW` / `poolW` over any
    value type) and the control structure of main() once over an abstract state
    (`kBodyT`, `kLoopT`, `mainKT`); `kBody`, `kLoop` and `mainK` are their instances at `Int`,
    which is what `wg_conv` is about (all proofs unchanged, `kLoop_zero`, `kLoop_succ`,
    `mainK_eq` are `rfl`);
  - `Events.lean` evaluates these same definitions on symbolic values (see "What is compared");
  - every access of the SPIR-V is compared (`param` events, and a static check for image-handle
    loads), see "Instructions without a Lean event";
  - the shared accesses that `races` quantifies over (`Variant.events nk`) are printed by
    `tvgen races` and compared with the interpreter's.
- **Review round 3: what changed.**
  - The comparison now evaluates `Variant.mainK` itself, not only `mainKT` with a recording
    callback: the new `res` digest of each `cmst` (see "What is compared") makes a wrong
    staged A / B value, K step or slice in `mainK`, and a wrong operand role in `mulAdd`
    (A, B or C dropped, swapped, transposed), a difference. The interpreter's coopMatLoad
    now carries the element labels and coopMatMulAdd records (A, B) per accumulator
    (and rejects a first operand that is not MatrixA or a second that is not MatrixB).
  - `param` events are compared per interval by the rule of "Instructions without a Lean
    event" instead of being normalized to one interval and deduplicated.
  - Intentional strengthening of `Glue.lean`, recorded for the next reviewer: `applyW`,
    `applyW_cons`, `applyW_untouched` and `applyW_consistent` were generalized in round 2 from
    `Int` to an arbitrary value type `α` (so that item 7 can evaluate them on symbolic
    values). The old statements are the instances at `α = Int` (`Mem = Nat → Int`); the proofs
    are unchanged in structure, so no theorem was weakened.
- **Review round 4: what changed.** Three gaps of round 3, and the gaps found hunting for the
  same kind:
  - *Staged values* (`shst`). The labels each shared store carries are no longer computed by a
    second evaluation (`storeABTid` with its own `stageAOpt` / `stageBOpt` closures). `Wg.stagedSh k`
    runs `Variant.mainK` itself for `k + 1` K steps on label-valued sums and reads the labels of
    slice `k % 2` of the resulting shared memory (the last `store_ab` of that run is the one of K
    step k, `mma_step` does not write `sh`); `storeABTid` now only says which invocation writes
    which address (evaluated on unit values). The staged element of a lane is the *same*
    definition `wg_conv` stores: `Shape.stageA` / `stageB` are now the instances at `valA inp` /
    `valB w` of the generic `Shape.stageAG` / `stageBG` (Glue.lean), which `Events.lean` evaluates
    with label readers; the copies `stageAOpt` / `stageBOpt` and their `_eq` lemmas are gone. The
    reviewer's `maink-a-row` (A staged from tile row 3 into row 2 in `mainK`) now differs in
    the `shst` labels of 62 work groups.
  - *Accumulator digest over every element.* `cmst` carries two digests: `resp`, over the probe
    elements, from `mainK` itself (as in round 3), and `res` over **every** element (r, c) of the
    block: the products of each element are the (A address, B address) tokens that `mmaAll`
    produces (`traceK`), each token (mma step j, address a) named by the label `stagedSh j` has at
    that address (so by `mainK`'s own staging). The interpreter prints both from the element labels
    its coopMatLoads recorded.
  - *Parameter reads.* The model states each use once per (agent, field, value, interval); a
    duplicate in the model is a failure. The comparison reports, as named and counted categories,
    every difference that is compiler hoisting or reloading, under the rule in "Instructions
    without a Lean event", and fails on everything else. Counts per case are in the table there.
  - *Drain reads through `poolRead`.* `poolRead` is generic in the value type (statement of
    `poolRead_eq` and `wg_conv` unchanged); `drainEvs` calls `v.poolRead` itself on a pool whose
    element (sy, sx, g, j, r, c) is the label SPIR-V gives that accumulator element and whose
    other memory is `notpool`, so the address, lane and provenance of the `shld` words are what
    `poolRead` reads. The reviewer's `poolread-offset` (`+ 4`) changes 83 work groups.
  - *Definitions that name which element something is.* Items the per-work-group events cannot
    see because model and SPIR-V agree on addresses only are now checked in `tvgen defs` over
    every element (see `defsCheck`, item 5): `poolRead` returns the accumulator element
    `poolRead_eq` states (`rowSy`, `colSx`, `drainRow`, ...); every product of every accumulator
    element multiplies the tile elements `accRow` / `accCol` name at the `aAddr` / `bAddr`
    addresses; every `store_ab` write is at the `aAddr` / `bAddr` address of its tile element.
    Also `bLive_always` (Glue.lean) records that the B store guard is vacuous in all three
    variants (a change to `bLive` alone is unobservable for them; `aLive` is not vacuous for vXe2).
  - 83 new mutants (table below), among them one for every definition `wg_conv` depends on that
    had none: staging (`aItemAddr`, `bItemAddr`, `aIdx`, `bIdx`, `aLive`, `aItemOf`, `aPasses`,
    `aAddr`, `bAddr`, `stageAG`, `stageBG`, `shaderA`, `shaderB`, `storeAll`), mma (`aLoadAddr`,
    `bLoadAddr`, `aLoadOff`, `mulAdd`, `mmaLoop`, `mmaAll`, `mmaStep`, `sumToG`, `kStepC0`), main
    loop (`kBodyT`, `mainKT`, `applyW`), pool and drain (`cStoreAddr`, `drainAddr`, `drainIdx`,
    `poolW`, `drainRow`, `cOff`, `rowSy`, `colJ`, `accRow`), dispatch and guards (`storeAt`,
    `numKSteps`, `C4`, `N4`, `packedK4`, `barrierTrace`), the races model (`storeEvs`, `mmaEvs`,
    `poolEvs`, `drainEvs`), and the plumbing of `Events.lean`.
  - Not observable by design, stated here so the next reviewer need not look: (1) the host-side
    grid (`wgY`, `wgZ`, `nTiles`, `wgCount`) reaches the interpreter only as the input that
    selects work groups and gives `gl_NumWorkGroups`; no SPIR-V instruction computes it, and a
    mutated `wgY` is another, internally consistent dispatch (`Host.lean`'s `wgCountH_eq` ties it
    to the C++); (2) the specification side `specA` (the GEMM-view meaning of A) is tied to the
    staged values by `gather_*` / `gemm_eq_conv`, by proofs only; (3) `bLive` and `bItemOf` (the
    B items fill their passes exactly, `bLive_always`).
- **Review round 5: what changed.** The pattern behind the earlier findings: the trace
  rebuilt something with its own code instead of evaluating the definition `wg_conv` uses, so a
  change to that definition went unseen. Fixed as a pattern, and the same audit run over every
  definition and argument on the path from `wg_conv` to the events:
  - *`Shape.stage`.* `Wg.stageLab` no longer composes `stageAG` / `stageBG` itself. It applies
    `Shape.stage` (the very term `wg_conv` passes to `mainK`, with the tile starts of the work
    group) to `inp := Wg.inCode`, `w := Wg.wCode`, integer codes of the input and weight element
    labels (injective, at least 1; `valA` / `valB` give 0 for the elements the gather leaves
    out), and reads the staged integers back as labels (`inDecode`, `wDecode`). So which tile
    start goes to which half, which K step, `valA`, `valB`, `stageAG`, `stageBG`, `shaderA`,
    `shaderB` are all evaluated as `wg_conv` has them. The reviewer's `shape-stage-n4`
    (`stageB` given `n4Start + 1` in `Shape.stage` only, `wg_conv` admitted) changes the
    `shst` labels of the B tile and fails.
    `valA` / `valB` mutants (`vala-swap`, `valb-swap`) are caught too.
  - *Parameter reads: provenance.* The interpreter now tags every value loaded from an Input,
    Uniform or PushConstant variable with the read (field, path, value) and propagates the tags
    through the instructions that compute from them, through Function and Private variables
    (per path), phis, function arguments and returns (`Tags` in `tv/src/interp.rs`). Each
    executed instruction that *uses* a tagged operand (arithmetic, comparison, select, branch,
    address or index of an access, a store out of Function storage, image coordinates and texels,
    cooperative-matrix pointers and strides) logs a `puse` event once per (interval, agent,
    parameter value); instructions that only move a value (copy, phi, composite construct /
    extract / insert, shuffle, a store into a Function variable and the load back) pass the tags
    on without a use. The rule for the model's reads is now in "Instructions without a Lean
    event": a model read in interval i needs a SPIR-V *load* in i or, for a field the source
    reads in place, a SPIR-V *use* in i of a value loaded earlier; a model read with neither
    fails (tightened in round 6, see rule 2 there). The reviewer's `param-extra-drain`
    (an `in_sizes` read added to every invocation's drain interval, which the old rule admitted
    as hoisting) now fails: the read has no load and no use in that interval. The 39,168 hoisted
    reads of the shipped modules are all backed by uses (the vAmd `in_sizes` reads of the
    staging intervals, and `LocalInvocationId`). The uses with no model read are reported (table in
    "Instructions without a Lean event") and, for the fields the source reads in place
    (`in_sizes`, `LocalInvocationId`, the epilogue floats, the pack shader's ids and dims), are failures; for the
    others (work-group and invocation ids, `out_sizes`, push constants: the source reads them
    once into locals) they are not, see the rule.
  - *The accumulator digest covers every element of the actual `mainK` result.* `memoAcc`
    evaluates every element of `Wg.mainRes` (`Variant.mainK` itself) once; drain's four fp32
    lanes of each stored texel are the name of the element `poolRead` reads from the label pool
    (as before) plus `#` and the FNV-1a digest of the content `poolRead` reads from that result
    (`SPoly.body`). The interpreter names each pool element `acc(sg,off,r,c)#<digest of its
    products>` at its coopMatStore (`elem_body`). So a change to `mainK`'s result at any
    element (the reviewer's `maink-acc-row`: row 2 of every block reads row 3) or to which
    element `poolRead` reads changes the `shld` and `imst` events of every work group.
  - *Speed, with a proof.* Evaluating every element is millions of shared-memory lookups, each
    through the chain of writes of all earlier K steps. The compiler now evaluates
    `Variant.storeAll` through `storeAllFast` (`@[implemented_by]`), a hash table of the K
    step's writes, and `Glue.lean` proves `storeAllFast_eq` and `applyW_tbl` (the table is the
    function `applyW` defines). The kernel and all proofs still use the definition of
    `storeAll`; `wg_conv`'s statement is unchanged. The full shape set now takes about 1.5
    minutes (3.5 before).
  - *Gaps found by hunting* (one definition or argument changed at a time, only the proofs it
    breaks admitted; the full list is in the mutant table): 42 new mutants for `aFragRow`,
    `bFragCol`, `bStageK`, `bStageCol`, `sgTileN`, `aCols`, `cOff`, `drainRow`, `fetchIn`,
    `fetchInTexel`, `loadAU`, `aPos`, `loadWeight`, `fetchWIdx`, `valA`, `valB`, the variant
    table, `loopOps`, the load / drain / pack plumbing of `Events.lean`, `memoAcc`; all caught
    except three that are equivalent (see "Mutants"). The gaps this found in the harness itself
    are the ones above (the stage composition, the parameter rule, the `mainK` result digest);
    the only remaining unobserved definitions are listed under "Mutants" and "What remains
    trusted".
- **No transcription bug in the proven definitions was found.** The first complete run
  already matched, so no Lean definition was changed to make the comparison pass and no
  theorem was touched. Two lemmas were added to explain coverage gaps:
  `tuLive_always` (`Dispatch.lean`) and `pack_guard_dead` (`Weights.lean`).
- **The shader findings are dead code only:**
  - On the TAP_UNIFORM path, the false side of `tu_live` (G:294, G:300) can never run. At
    every K step the loop stages, `tu_tap < TAPS` holds (`tuLive_always`). The optimizer kept
    the test: two `OpBranchConditional` in each `*au` module (the prologue copy tests
    `0 < TAPS`, the loop copy tests `tu_tap < TAPS`). This costs nothing in correctness.
  - In the pack shader, the `n >= C_OUT` test of P:48 is dead for lane 0 (all four `dk`), and
    the `ci >= C_IN` test is dead at `dk = 0` (`pack_guard_dead`).
  - Outside the host checks: with H3 violated (`unoh3`, `xnoh3`: TAP_UNIFORM with C_in = 5),
    both the SPIR-V and the Lean model read channel texels past C4. The out-of-bounds fetches
    (576 and 960) are identical on both sides. This is the known reason for H3 (C4 in
    `docs/SCOPE-item1-index.md`), now observed in the binary. These two cases accept only
    out-of-bounds fetches of `t_in` as diagnostics.
- **Coverage:** every executable instruction of the four entry functions ran at least once
  (pack 481/481, vAmd 1106/1106, vAmdU 818/818, vXe2 544/544; constants, types, decorations
  and labels are not counted). Every memory, image, cooperative-matrix and barrier instruction
  ran. Branch sides, switch targets and select outcomes never taken: 0 in vAmd, and in the
  others exactly the dead sides above (table below). `tests/item7.rs::shape_set_matches_lean`
  pins that set.
- **Mutants:** 149 Lean mutants, 149 caught by the comparison (table below), among them the
  three the reviewer proposed in round 2 (`store-a-slice`, `mma-slice`, `races-stride`), the
  round-3 ones (`mainK-ab-swap`, `param-iv`) and the three of round 3's review (`maink-a-row`,
  `params-duplicate`, `poolread-offset`). `early-lt`
  breaks no proof and is caught only here. It also exposed a gap in the first shape set (no
  work group whose tile starts exactly at M), closed by the `*early32` cases.

## What is compared

`tv` interprets the shipped module. It executes all invocations of one work group in lockstep
by barrier interval: every invocation runs until it reaches a control barrier or returns, then
the interval is closed. The SPIR-V is never re-derived from GLSL.

Every value is symbolic:
- the input texel (x, y, z) has lanes `in(x, y, 4z+l)`;
- the serialized weight element i is `w(n, c, tap)`, NCHW decoded;
- the bias, residual and scale texels have their own atoms;
- the packed weight buffer holds exactly what the interpreted pack shader wrote.

Integer arithmetic is exact uint32/int32 with wrap-around. Undefined results (division by
zero, `INT_MIN / -1`, shifts by 32 or more) are reported as errors. f16 packing is tracked per half. The mask `OpBitwiseAnd`
of store_ab keeps or zeroes each half. A coopMatLoad yields a fragment named by interval and
offset; `coopMatMulAdd` appends `+A*B` to the accumulator's name. Floating-point arithmetic is
not evaluated: values that go through it become a set of the atoms they depend on.

Events, one per access per agent. The format is in the header of `Events.lean`, and both
sides print it identically. Where each Lean-side event comes from:
- `shst` (shared stores): *which* invocation writes *which* uvec4 of which slice is
  `Variant.storeABTid` (`Glue.lean`, the per-invocation part of `storeAB`) evaluated on unit
  values and regrouped into uvec4 stores; *what* it writes (the eight halves, each `in(x,y,c)`,
  `w(n,c,tap)` or `0`) is read from the shared memory that `Variant.mainK` itself leaves after
  `k + 1` K steps (`Wg.stagedSh`, slice `k % 2`): `mainK` is run on sums of element labels,
  the labels coming from `Shape.stage` itself (round 5: the function `wg_conv` passes to
  `mainK`, applied to integer codes of the element labels, `Wg.stageLab`). The slice of each K
  step is the one `mainKT` passes to store_ab.
- `cmld` and the product history of `cmst`: `Variant.mainKT` (the control structure `mainK`
  is an instance of) is run with a recording state whose mma step is `mmaAll` on shared
  memory whose element a holds the token (step, a), over the type `Poly` (a sum of products of
  tokens; `+` is concatenation, `*` the product). So `mmaAll`, `mmaStep`, `mmaLoop` and
  `mulAdd` themselves produce, for every accumulator element, the ordered list of (A address,
  B address) pairs it multiplies. A coopMatLoad (offset, stride) is read off these addresses
  (element (r, k) at (offset + r * stride) * 8 + k, the row-major assumption of `wg_conv`,
  `Events.decodeRM`) and the decode must reproduce every probed address. The history of
  block (g, j) is the sequence of fragment pairs of those products.
- `cmst` (offset, stride): `Variant.poolW`, run with element codes, decoded the same way (the
  same list `poolRead` of `wg_conv` applies).
- `cmst`, `res` and `resp` (review rounds 3 and 4): the accumulator contents of `Variant.mainK`
  itself, the definition `wg_conv` states its result about (not `mainKT` with a recording
  callback). `Wg.mainRes` runs `mainK` on `SPoly`, sums of products of element labels: the staged
  A item lane of K step k is the label `in(x,y,c)`, the staged B item lane `w(n,c,tap)` (both
  from `Shape.stage`, `Wg.stageLab`), `0` is the empty sum, shared memory starts at 0. Every
  accumulator element is then, in order, the list of products `A*B` it receives; the A read is
  the first factor of `mulAdd`, the B read the second, the C input the sum it is added to. The
  interpreter does the same on the other side: a coopMatLoad records, per element, the label the
  shared memory holds at the load, coopMatMulAdd records the (A, B) fragment pair and requires its
  first operand to be a MatrixA fragment and its second a MatrixB fragment (D = C + A * B), and an
  accumulator is its initial value plus the list of pairs. At each coopMatStore both sides print
  the FNV-1a 64 digest of the canonical string (`r,c:` then `a*b;` per product with no zero
  operand, `|`): `resp` over the probe elements r, c in {0, 1, 7, last} of the block, computed
  from `mainK` run through `applyW`'s closure chain (cost proportional to `nk^2` times the writes
  per element, which is why it is a subset), and `res` over **every** element: there the products
  of element (r, c) are the (A address, B address) tokens `mmaAll` produces (`traceK`), and each
  token (mma step j, address a) is replaced by the label `Wg.stagedSh j` (from `mainK`) holds at
  `a` (`Wg.resDigestAll`), a table lookup. (Round 5: the accumulator contents of `mainK` are also
  compared for every element through drain's reads, below, so `resp` and `res` are now two
  further views of the same result.) A swap of A and B (as staged values, in `mulAdd`'s
  product or as fragments), a dropped C, a transposed B, a wrong K step staged, a stale slice, or
  a wrong element of a non-probe row or column changes one of the strings.
- `defsCheck` (`tvgen defs V`, once per variant, a failure fails the run): the full set of
  probes of the above for both slices, over every accumulator element, not only the corners
  the per-work-group events use (every element has `2 * (tileK / mmaK) * mmaK` products; for
  every fragment the addresses of all its elements are the row-major load of one offset and
  stride, independent of the other block coordinate); `storeAll` (with `applyW` and
  `storeAB`) equals the writes of all `storeABTid` at every address of the A/B region; every
  block of `poolW` is one row-major store; `mainK` itself, on symbolic staged values for 3
  K steps, multiplies at mma step j only elements stored for K step j; and (round 4) the
  element-naming checks: `poolRead` is the accumulator element `poolRead_eq` states for every
  pool position, every product multiplies the tile elements `accRow` / `accCol` name at the
  `aAddr` / `bAddr` addresses, every store is at the `aAddr` / `bAddr` address of its tile
  element.
- The schedule: `tag 0 (kProgram nk)` gives the interval of each operation (the barriers of
  `races`); the recorded run of `mainKT` must perform the same stores and mma steps in the same
  order with the same slices (`progTOps`), else a `lean-fail` event is emitted that the SPIR-V
  never has.
- `param`: see "Instructions without a Lean event".
- `fetch`: `texelFetch` of `t_in`, `t_bias`, `t_scale` or `t_residual`, with the coordinate.
- `bufld` / `bufst`: storage-buffer loads and stores. In the conv module, `t_weight_packed`
  with its element index. In pack, `t_weight_src` with its index and `t_weight_packed` with
  its index and the four stored lanes (`w(n,c,tap)` or 0).
- `shst`: store_ab's store, with the uvec4 address and the 8 staged halves, each `in(x,y,c)`,
  `w(n,c,tap)` or 0. So which input or weight element lands where is part of the event.
- `shld`: drain's read, with the address (`drainIdx`) and the 4 fp32 words. Each word is
  `acc(sg, off, r, c)#d`: the accumulator element the pool holds there, and `d`, the FNV-1a 64
  digest of the products that element received (`a*b;` per product, `elem_body`). The
  interpreter writes both at the coopMatStore. Lean computes the name from `Variant.poolRead`
  itself (the function `wg_conv` applies) evaluated on a pool of accumulator labels (round 4;
  `Variant.poolW`, `applyW`) and `d` from `Variant.poolRead` evaluated on the actual result of
  `Variant.mainK` (`Wg.mainRes`, every element evaluated once into a table, `Wg.memoAcc`, round
  5). Every element of every block is read by drain, so every element of `mainK`'s result is
  compared (not only the probes): the reviewer's `maink-acc-row` changes the words of all
  stored texels of its rows.
- `cmld`: coopMatLoad per subgroup, with use (A/B), offset, stride, layout and shape.
- `cmst`: coopMatStore, with offset, stride, layout, shape, the accumulator's full product
  history (fragment names), `res` (digest of every element's contents) and `resp` (digest of the
  probe elements', from `mainK`; above). That history names, in order, which A and B fragments were multiplied into it.
- `imst`: the `imageStore` of `t_out`, with the coordinate and, per lane, the atom set (the
  pool word, bias, and residual / scale when specialized).
- `membar`, `bar`: with memory scope, semantics and execution scope.
- `ret`.
- `param`: read of a built-in, a UBO field or a push-constant field, with the field and the value.

Each event carries its barrier interval and agent: an invocation id, or a subgroup id for
cooperative operations.

`tv/src/compare.rs` compares the two sides as multisets per barrier interval, and so per
agent, since the agent is part of the event. The SPIR-V barriers (`s1..s4` control,
`m1..m4` memory, in module order) and the Lean barriers (named by source line) are matched by
a learned mapping. That mapping must be a bijection, consistent across all cases of a variant.
It is the same for all three variants: `m1=G482 m2=G490 m3=G394 m4=G408 s1=G483 s2=G491
s3=G395 s4=G409`.

**Shared-memory footprints of `races` (item 8).** `tvgen races` prints `Variant.events nk`
(the list `races` quantifies over, `Races.lean`, including its `footprint` of every
coopMatLoad / coopMatStore) as (interval, agent, uvec4, read or write). `tv` compares that
set with the set of Workgroup accesses the interpreter performed (agent: invocation, or the
subgroup of a cooperative operation), for every work group: they must be equal, except that
the model may have extra reads in drain's interval (it drops the output guard of G:422,
`Races.drainEvs`; 32,745 such reads over the 95 work groups, never a difference elsewhere or in
the other direction). So a change to the `footprint` stride, to `aIdx`, `aLoadOff`, ... in the
model of `races` is visible to the comparison (mutant `races-stride`).

## Instructions without a Lean event

Review round 2, item 1. In the three conv modules 93 memory instructions did not log an event
(31 / 34 / 28): `OpLoad` of Input, Uniform, PushConstant and UniformConstant variables. Now:
- Input, Uniform and PushConstant loads (19 / 22 / 20 in conv, 69 in pack) log a `param`
  event: `src` (BuiltIn name; UBO name; push-constant member name), `at` (component path) and
  `val`. Lean prints the same events from `Wg.paramEvs` and `packEvents`: gl_SubgroupID
  (= tid / SUBGROUP_SIZE), gl_WorkGroupID.y and .z, gl_NumWorkGroups.y (`wgY`) and
  `out_sizes` = (W_out, H_out, C_out) for every invocation; for those that do not return early
  also gl_WorkGroupID.x, gl_LocalInvocationID.x (= tid), `in_sizes` = (W, H, C, 1) (in every
  staging interval, see below) and the push constants stride_h, stride_w, padding_h, padding_w (the values `Host.lean`'s `Corresponds`
  equates with the shape); in pack gl_GlobalInvocationID (x, y), `dims0` = (C_out, C_in, K_h,
  K_w) and `dims1.x` = packed_k4, K_h and K_w only past the guard, packed_k4 only if x < N4
  (P:54-63: `||` short-circuits). The floats `activation_a`, `activation_b`,
  `residual_alpha` (host values, passed through; printed `opaque`) are read by an
  invocation that stores a texel, which of them for the epilogue operations is the table
  `epiFloats` (read off the SPIR-V for the shape set: conv2d_epilogue.glslh is not in `ref/`).
  Review rounds 3, 4 and 5: `param` events are not normalized away, and a model duplicate is a
  failure. They are loads of read-only memory (nothing writes an Input, Uniform or PushConstant
  variable during a dispatch and a load has no side effect), so how often a module loads a
  field, and whether it loads it again after a barrier or keeps it in a register, is a compiler
  choice no proof depends on. What a compiler cannot do is make a value appear: whatever the
  model reads in an interval, the module either loads there or computes from a value derived
  from an earlier load there. The comparison therefore tracks provenance:
  - *Tags (`tv/src/interp.rs`, `Tags`).* A value loaded from an Input, Uniform or PushConstant
    variable carries the tag (field, path, value). Instructions that compute from tagged
    operands (integer and float arithmetic, comparison, conversion, select, extended
    instructions, branch conditions, the indices of an access chain, the address and data of a
    store to Workgroup or storage-buffer memory, image coordinates and texels, cooperative-matrix
    pointers and strides) give their result the union of the tags and log a **use**: a `puse`
    event, once per (barrier interval, agent, tag), printed like the `param` event of the same
    read. Instructions that only move a value (OpCopyObject, OpPhi, composite construct /
    extract / insert, vector shuffle, function argument and return, a store into a Function or
    Private variable and the load from it, which keep the tags per path) pass the tags on and
    log no use. Control dependence is not tracked (an `if` on a tagged value is a use of that
    value, not of every value assigned in its branches).
  - *The model states each read of a field once* per (agent, field and component path, value,
    barrier interval): interval 0 for the built-ins, `out_sizes` and the push constants
    (`paramEvs`), `in_sizes` in every interval in which an invocation stages a K step
    (`inSizesEv`, G:298 / G:333), gl_LocalInvocationID.x in interval 0 and in every interval
    of a store_ab and of drain (`tidEv`, G:336 / G:412; found by the round-5 provenance
    check, which showed uses of it the model did not state), the epilogue floats once per invocation that stores a texel,
    in drain's interval (`drainParams`).
  - *Rule* (`compare_params` in `tv/src/compare.rs`), per (agent, field, value), with L the
    intervals with a SPIR-V load, U those with a SPIR-V use, M those with a model read:
    1. a model read twice in one interval is a failure (no duplicates in the model);
    2. every interval of M is in L (**matched**; n > 1 loads there: n - 1 **reloaded** reads,
       admitted because a load of read-only data has no effect) or in U with an earlier load
       (**hoisted**: the value was loaded before and is computed from here, admitted because
       nothing writes it). Hoisting is admitted only for the fields the source reads in place
       (`IN_PLACE`, rule 5): only those have a read in the source that the compiler can move.
       A model read with neither is **invented** and fails: this is what the round-4
       reviewer's `param-extra-drain` mutant does (an `in_sizes` read in drain, where no value
       derived from `in_sizes` is used); the old rule admitted it as hoisting. A model read of
       any other field in an interval without a SPIR-V load also fails, even when a value
       derived from the field is used there: the source reads such a field once into a local,
       so a later model read has no source read behind it. This is the round-5 reviewer's
       mutant `wgid-extra-drain` (a `WorkgroupId[0]` read added to drain, where `n4_start`,
       derived from it, is used), which rule 2 admitted as hoisting at `82e27e7`. The shipped
       modules have no hoisted read of such a field (the baseline summary is unchanged);
    3. every interval of L is in M: a load where the model has no read fails (also before the
       first read);
    4. a field or value on one side only fails;
    5. an interval in U that is in neither L nor M is a **use without a model read**: the module
       computes there from a value derived from the parameter. For the fields the source reads
       in place at each use (`IN_PLACE`: `in_sizes` in load_a / store_ab, `LocalInvocationId` in store_ab and drain, the epilogue floats
       in drain, the pack shader's `GlobalInvocationId` and `dims0` / `dims1`) this fails: the
       model dropped a read the source has. For the others it is reported and counted per
       field, not a failure: the source reads them once into locals (tile starts from
       gl_WorkGroupID, G:452-453; W_out, M, N4 from `out_sizes`, G:474-478; the gather origin
       from the strides and paddings, G:273; the lane from gl_LocalInvocationID and
       gl_SubgroupID) and later intervals use the derived values, whose own addresses and
       coordinates the other events compare. These are exactly the 12 fields in the lists
       below; none of the in-place fields appears there.
  Every case's report lines give `param reads: matched M, hoisted H, reloaded R; SPIR-V
  parameter uses logged U, in intervals without a model read X` and, when nonzero, the lists
  `field@interval xN` (N = number of agents or loads); the summary ends with the totals and the
  same lists over all cases: **218,840 model reads matched, 39,168 hoisted (`in_sizes` of vAmd, which loads the UBO
  field once and serves later staging intervals from that load, and `LocalInvocationId`, which
  every module loads once into a local; each backed by a use in its interval), 429,554 reloaded
  reads** (pack's `dims0[2]` /
  `dims0[3]`, reloaded for every `load_weight`; `in_sizes` of vAmdU and vXe2, loaded twice per
  staging interval; the epilogue floats of vAmd, loaded once per stored texel), **689,816
  SPIR-V uses logged, 431,808 of them in (agent, interval) pairs where the model has no read**
  (`NumWorkgroups[1]`, `SubgroupId`, `WorkgroupId[0..2]`, `out_sizes[0..2]`,
  `padding_h`, `padding_w`, `stride_h`, `stride_w`). Per case
  (`python3 tv/param_counts.py tv/results/2026-12-15/summary.txt`):

| Case | Matched | Hoisted | Reloaded | Uses | Unread |
|---|---|---|---|---|---|
| abasic vAmd | 1,504 | 192 | 1,536 | 3,040 | 1,344 |
| astrided vAmd | 5,984 | 768 | 9,224 | 12,128 | 5,376 |
| aearly vAmd | 3,696 | 576 | 568 | 8,304 | 4,032 |
| aearly32 vAmd | 3,416 | 192 | 200 | 5,336 | 1,728 |
| adeepk vAmd | 5,296 | 1,344 | 27,336 | 14,896 | 8,256 |
| aonestep vAmd | 1,176 | 64 | 218 | 1,816 | 576 |
| aepi1 vAmd | 1,520 | 192 | 1,584 | 3,056 | 1,344 |
| aepi2 vAmd | 1,512 | 192 | 1,560 | 3,048 | 1,344 |
| aepi3 vAmd | 1,520 | 192 | 1,584 | 3,056 | 1,344 |
| aepi4 vAmd | 1,504 | 192 | 1,536 | 3,040 | 1,344 |
| alim1 vAmd | 3,440 | 192 | 448 | 5,360 | 1,728 |
| alim2 vAmd | 3,440 | 192 | 448 | 5,360 | 1,728 |
| alim3 vAmd | 6,216 | 256 | 12,712 | 8,776 | 2,304 |
| ubasic vAmdU | 4,144 | 576 | 9,504 | 11,440 | 6,720 |
| ustrided vAmdU | 20,800 | 3,072 | 107,136 | 59,968 | 36,096 |
| uearly vAmdU | 7,192 | 1,728 | 6,192 | 29,080 | 20,160 |
| uearly32 vAmdU | 3,416 | 192 | 688 | 5,336 | 1,728 |
| udeepk vAmdU | 9,184 | 1,152 | 47,808 | 23,968 | 13,632 |
| uonestep vAmdU | 1,176 | 64 | 432 | 1,816 | 576 |
| uepi1 vAmdU | 4,160 | 576 | 9,552 | 11,456 | 6,720 |
| uepi2 vAmdU | 4,152 | 576 | 9,528 | 11,448 | 6,720 |
| uepi3 vAmdU | 4,160 | 576 | 9,552 | 11,456 | 6,720 |
| uepi4 vAmdU | 4,144 | 576 | 9,504 | 11,440 | 6,720 |
| ulim1 vAmdU | 4,928 | 768 | 3,712 | 14,336 | 8,640 |
| ulim2 vAmdU | 4,928 | 768 | 3,712 | 14,336 | 8,640 |
| ulim3 vAmdU | 6,216 | 256 | 23,440 | 8,776 | 2,304 |
| unoh3 vAmdU | 1,936 | 192 | 1,776 | 4,240 | 2,112 |
| xbasic vXe2 | 4,184 | 1,152 | 4,464 | 18,776 | 13,440 |
| xstrided vXe2 | 20,000 | 6,144 | 52,032 | 98,336 | 72,192 |
| xearly vXe2 | 10,604 | 3,456 | 2,232 | 54,380 | 40,320 |
| xearly32 vXe2 | 6,412 | 384 | 248 | 10,252 | 3,456 |
| xdeepk vXe2 | 10,520 | 3,456 | 34,992 | 55,064 | 41,088 |
| xonestep vXe2 | 1,932 | 128 | 184 | 3,212 | 1,152 |
| xepi1 vXe2 | 4,216 | 1,152 | 4,496 | 18,808 | 13,440 |
| xepi2 vXe2 | 4,200 | 1,152 | 4,480 | 18,792 | 13,440 |
| xepi3 vXe2 | 4,216 | 1,152 | 4,496 | 18,808 | 13,440 |
| xepi4 vXe2 | 4,184 | 1,152 | 4,464 | 18,776 | 13,440 |
| xlim1 vXe2 | 8,032 | 1,536 | 1,472 | 26,848 | 17,280 |
| xlim2 vXe2 | 8,032 | 1,536 | 1,472 | 26,848 | 17,280 |
| xlim3 vXe2 | 8,484 | 512 | 11,592 | 13,604 | 4,608 |
| xnoh3 vXe2 | 3,064 | 640 | 1,440 | 11,000 | 7,296 |
| **all 41 cases** | 218,840 | 39,168 | 429,554 | 689,816 | 431,808 |

  Tests: the unit test `compare::tests::params` (a model duplicate; a model parameter event
  moved to interval 999; first read in another interval; a load in an interval without a read;
  a first read with no load; a model read with neither a load nor a use, the round-5 mutation;
  a model read of a read-once field in a later interval with only a derived use, the round-6
  mutation;
  a use before the load; a dropped hoisted read; a use of an in-place field without a model
  read; wrong value, field, missing field, other agent: all fail; reloads, hoists and uses of
  derived locals are admitted and counted), `tests/item7.rs::shape_set_matches_lean`
  (provenance is live: uses are logged and the derived-local uses reported), and the mutants
  `params-duplicate` (every invocation's interval-0 events doubled in the model: the reviewer's
  round-3 mutation), `param-extra-drain` (round 4's reviewer), `param-iv`, `param-value`,
  `param-field`, `param-insizes`, `param-early`, `drain-params`, `in-sizes-val`,
  `param-out-sizes`, `epi-floats`, `epi-resop`, `num-y`, `pack-dims1`. The early-return
  invocations' smaller read set (no gl_WorkGroupID.x, no push constants) is compared as it must
  be.
- UniformConstant loads (12 / 12 / 8) load image handles and carry no data. The test
  `every_memory_instruction_has_an_obligation` (`tests/item7.rs`) checks mechanically that
  every one of them reaches only `OpImageFetch` / `OpImageWrite` through `OpImage`,
  `OpSampledImage`, `OpCopyObject` (`analysis::image_handle_loads`), and the `fetch` / `imst`
  events they feed name the image, so the binding is compared there. The same test pins the
  set of (opcode, storage class) pairs of all memory instructions of the four modules to the
  classes with an event: nothing else exists.

The interpreter also checks:
- races: per interval, two agents touch the same uvec4 of `sh` and one of them writes. Each
  dynamic coopMatLoad/Store instance is its own agent, a stricter rule than `Races.lean`'s
  subgroup agent; see item 8.
- every invocation reaches the same barrier instruction in each interval;
- cooperative operations are identical across a subgroup;
- out-of-bounds reads of shared memory, of the packed buffer and of the textures;
- duplicate writes in pack.

No case reported any of these, apart from the expected `noh3` fetches.
`tests/item7.rs::removed_barrier_is_a_race` shows the race check is live: replacing any one
of the 4 barrier pairs of any conv module by `OpNop` makes the basic case report a race.

The parser is cross-checked against `spirv-dis --raw-id` instruction by instruction
(`parser_matches_spirv_dis`). All four modules pass `spirv-val --target-env vulkan1.3`.

## Shape set (`tv/shapes.txt`, generated by `tv/gen_shapes.py`)

For every case `tv` asks `tvgen meta` for N4, packed_k4, num_k_steps, M, m_tiles and the grid
(`wgCount`). Unless the case lists work groups, it then picks:
- (0, 0, 0);
- the last pixel tile in the last channel tile;
- the last channel tile of pixel tile 0;
- a middle tile;
- the first padded work group past the last tile, if the grid has one.

Pack runs over its full padded grid (local size 8x4, so there are padding invocations in both
dimensions) when the grid has at most 2^16 invocations. Otherwise it runs only the
channel-texel columns the chosen work groups read.

| Branch / boundary | Cases (prefix a = vAmd, u = vAmdU, x = vXe2) |
|---|---|
| all three variants; general path (vAmd), TAP_UNIFORM path (vAmdU, vXe2) | every case |
| padding on every side, taps wholly outside the input on every side | `*early` (padding 4 > 3x3 kernel), `*basic` (padding 1) |
| stride > 1, dilation > 1, asymmetric | `*strided` (stride (3,2), dilation (1,2), padding (2,1)), `*onestep` (stride 2), `*lim1/2` (stride 46341, dilation 88048) |
| input-channel tails (C_in not a multiple of 4: lane masks) | `astrided` (5), `aearly` (3), `aonestep` (13), `alim*` (5) |
| output-channel tails, fetch_w clamp, store guard n4 < N4 | C_out 70 (N4 18, second channel tile partial), 3, 6, 21 (C_out ≡ 1 mod 4: pack lanes 1-3 zero), and `*lim3` (N4 at the F:227 bound) |
| M tail (store guard m < M, row clamp) | `*strided` (M 99 = 3*32 + 3), `*early`, `*lim*` |
| last K step partial | `adeepk` (k4 80 of 81) |
| many K steps / one K step (loop body never runs) | `*deepk` (11, 18, 27 steps) / `*onestep`, `alim*`, `ulim3`, `xlim3`, `*early32` (1 step; `ulim1/2` and `xlim1/2` take 4) |
| early-return work groups | `*early` (maxY 2: grid y 2, z 3 for 5 tiles), `*early32` (tile 5 starts exactly at M = 160), `*lim1/2` (last z partly padded) |
| epilogue specializations | `*epi1-4`: (has_activation, activation_op, has_residual, has_scale, residual_op) = (1,15,1,1,0), (1,20,1,0,1), (1,3,1,1,2), (0,0,0,1,0), plus the default (0,0,0,0,0) |
| int32 limits allowed by `Shape.Ok` and `VOk` | `*lim1`: input 2^31-1 wide and high, (W_out-1)*stride_w + (K_w-1)*dilation_w = INT32_MAX (width; the height reaches 2,147,437,306), M = 2,147,349,260, grid (1, 65535, 1024). `*lim2`: the same with padding INT32_MAX (positions down to -INT32_MAX). `*lim3`: packed_k4 * N4 * 16 at the F:227 bound (C_out 67,108,859 for vAmd/vAmdU, 134,217,723 for vXe2) |
| outside the host checks (H3 violated) | `unoh3`, `xnoh3` (expected out-of-bounds, see above) |

What is scaled down, and why:
- The limit cases run 4-5 of their ~67 million work groups. The chosen ones are the first,
  the last real tile, a middle one and a padded one.
- Pack runs only the columns those work groups read (the full grid has about 1.3 * 10^8
  invocations).
- C_in stays small (at most 64). The K axis is bounded by F:227 together with N4, and a large
  C_in only adds K steps of the kind `*deepk` already covers.

No branch of the modules is left uncovered except the dead sides listed below.

## Uncovered instructions (all explained)

| Module | Instruction (word) | Never taken | Why |
|---|---|---|---|
| pack | `OpBranchConditional %199` (486, 1218, 1908, 2598) | the side where `4*n4 >= C_OUT` | lane 0, dk = 0..3: n4 < N4 after P:61-63, so 4*n4 < C_out (`pack_guard_dead`) |
| pack | `OpBranchConditional %206` (515) | the side where `n >= C_OUT \|\| ci >= C_IN` | lane 0, dk = 0: as above, and ci = 4*c4 < C_in since c4 < C4 (`pack_guard_dead`) |
| vAmdU | `OpBranchConditional %1239` (1436, 1638) | `tu_live` false at K step 0 (`0 < TAPS`) | TAPS = K_h*K_w ≥ 1 (H2) |
| vAmdU | `OpBranchConditional %1490` (2714, 2921) | `tu_live` false in the loop | `tuLive_always` |
| vXe2 | `OpBranchConditional %1269` (1217), `%1540` (1797) | the same two | the same |

The other dead-looking guards are covered. The lane-1 test `4*n4+1 >= C_OUT` of pack needed
C_out ≡ 1 mod 4 (added as `*deepk`, C_out 21). The `M <= start` boundary of the early return
needed `*early32`.

## Lean definitions and the SPIR-V they are compared with

Word offsets are those `tv disasm` and `coverage.txt` print, for vAmd / vAmdU / vXe2. "G:n"
is a line of `ref/a6ac00794b/conv2d_wmma.glsl`. In the generated GLSL
`ref/a6ac00794b/build/conv2d_wmma_<variant>_half.glsl`, the same line (for G ≥ 137) is
**G+33** (vAmd), **G+34** (vAmdU) and **G+35** (vXe2); the offsets were found by difflib
alignment of the two files. For pack, P:25-77 is line **P+11** of
`pack_conv2d_wmma_weight_half.glsl`. The shipped modules carry no `OpLine`, so the
instruction ↔ line correspondence is by the event each instruction produces.

| Lean definition (file) | Event fields it determines | SPIR-V instructions (words vAmd / vAmdU / vXe2) | G lines |
|---|---|---|---|
| `aPos` (Gather) | input position of each A row | feeds the `t_in` `OpImageFetch`: 1748 2011 2332 2595 3727 3990 4311 4574 / 1530 1560 1732 1762 2808 2838 3015 3045 / 1311 1341 1891 1921 | 237-241 |
| `fetchInTexel` (Gather) | general-path fetch coordinate (inside or (0,0,0)) | vAmd `t_in` fetches above | 257-272 |
| `loadAUTexels` (Gather) | TAP_UNIFORM fetch coordinates | vAmdU / vXe2 `t_in` fetches above; `tu_live` tests %1239 %1490 / %1269 %1540 | 288-305 |
| `fetchWIdx` (Dispatch) | `t_weight_packed` index (with the N4-1 clamp) | `OpLoad` StorageBuffer binding 2: 16 loads 2722-5072 / 16 loads 1895-3549 / 4 loads 1474-2062 | 276-279, 324-327 |
| `storeABTid`, `aWrites`, `bWrites` (Glue; evaluated on unit values) with `aItemOf`, `bItemOf`, `aLive`, `bLive`, `aIdx`, `bIdx`, `aItemAddr`, `bItemAddr` | which invocation stores which uvec4 of which slice, the guard, the lane order (the values come from `mainK`, next row) | `OpStore` Workgroup `sh` (%639 / %583 / %580): 12 stores 3269-5524 / 12 stores 2442-4001 / 4 stores 1615-2346 | 226-250, 331-349 |
| `Shape.stage` (Glue; with `stageAG` / `stageBG`, `valA` / `valB`, `shaderA` / `shaderB`), evaluated on integer-coded labels (`Wg.stageLab`) and read through `Variant.mainK` (`Wg.stagedSh`) | the 8 halves of each staged uvec4 | the values of those `OpStore`, built by `pack_f16x8` and the mask `OpBitwiseAnd` | 206-212, 296-313, 337-347 |
| `mmaAll`, `mmaStep`, `mmaLoop`, `mulAdd` (Glue; evaluated through `mainKT` on `Poly`) with `aLoadAddr`, `bLoadAddr`, `aLoadOff`, `bLoadOff`, `aStride`, `bStride` | coopMatLoad offset and stride of every fragment of every mma step (decoded from the addresses the definitions read), the slice each step reads | `OpCooperativeMatrixLoadKHR`: 16 at 5167-5811 / 16 at 3644-4288 / 6 at 2157-2487 | 351-375 |
| `mmaStep` / `mulAdd` product order (same evaluation) | product history of each accumulator, in order | `OpCooperativeMatrixMulAddKHR`: 16 / 16 / 4 | 376-377, 456-465 |
| `poolW`, `cStoreAddr`, `cStoreOff`, `cRowVec4` (Glue, Variant; evaluated, decoded like the loads) | coopMatStore offset, stride | `OpCooperativeMatrixStoreKHR`: 4 at 5858-5934 / 4 at 4335-4411 / 2 at 2534-2566 | 396-407 |
| `drainRow`, `drainIdx`, `drainAddr`, `poolRead` (itself, on a pool of labels) + `poolW` / `applyW` (Shared, Glue) | drain's read address and the accumulator elements it sees | `OpLoad` Workgroup: 6083 / 4560 / 2715 | 411-428 |
| `storeAt` (Dispatch) | which (m, n4) each drain iteration stores, the output coordinate | `OpImageWrite t_out`: 6741 / 5218 / 3373; the bias / scale / residual fetches 6110 6254 6317 / 4587 4731 4794 / 2742 2886 2949 | 420-433, 448-453 |
| `earlyReturn` (Races) | the work groups that only return | `OpBranchConditional %1022` (1084) / `%968` (1052) / `%998` (1016) to the function's single `OpReturn` (6766 / 5243 / 3398) | 441-450 |
| `storeAll`, `storeAB`, `applyW` (Glue) | the memory `wg_conv` builds from the stores: equal to the writes of all `storeABTid` at every address, both slices (`defsCheck`) | (the `OpStore`s above) | 331-349 |
| `mainKT`, `kBodyT`, `kLoopT` (Glue; `kBody`, `kLoop`, `mainK` are instances) | order and slices of the stores and mma steps; equal to the program of `kProgram` | the loop and its barriers (below) | 472-492 |
| `mainK` (Glue) | on symbolic staged values, each mma step multiplies elements stored for its own K step (`defsCheck`); per work group, the staged labels of every shared store (`Wg.stagedSh`, `shst`), the products every probe accumulator element receives (`Wg.mainRes`, `resp` of `cmst`) and, through the tokens of `mmaAll`, every element's (`res`) | `OpCooperativeMatrixMulAdd` operand roles and the elements the coopMatLoads read, per element (`cmst`, `res`) | 456-492 |
| `Variant.events nk`, `footprint`, `Variant.storeEvs`, `mmaEvs`, `poolEvs`, `drainEvs` (Races; `tvgen races`) | the shared-memory accesses `races` is about: interval, agent, uvec4, read / write; extra drain reads allowed (guard G:422) | all `OpStore` / `OpLoad` Workgroup, `OpCooperativeMatrix{Load,Store}KHR` | 331-349, 351-381, 396-428 |
| `Wg.paramEvs`, `packEvents` (Events), `Shape` fields as in `Host.Corresponds` | the built-in, UBO and push-constant fields read and their values | `OpLoad` Input, Uniform, PushConstant: 19 / 22 / 20 (conv), 69 (pack) | 264, 298, 333, 470-486, P:41-63 |
| `numKSteps`, `kProgram`, `barrierTrace` (Shape, Races) | number and order of intervals; K step per store_ab | the loop branch `%1095` (3452) / `%1041` (2625) / `%1071` (1708), num_k_steps an `OpSpecConstantOp` | 454, 472-494 |
| `ctrlBarrier`, `memBarrierShared` (Events) | scopes and semantics of each barrier event | `OpControlBarrier` 3461 5545 5834 5944 / 2634 4022 4311 4421 / 1717 2367 2510 2576; `OpMemoryBarrier` 3458 5542 5831 5941 / 2631 4019 4308 4418 / 1714 2364 2507 2573 | 394-395, 408-409, 482-483, 490-491 |
| `wgCount`, `wgY`, `mTiles`, `packedK4` (Dispatch, Shape) | grid, gl_NumWorkGroups and packed_k4 given to the interpreter | `gl_NumWorkGroups` / `gl_WorkGroupID` loads, binding 6/7 UBO loads | F:169-193 |
| `packLane`, `loadWeight`, `srcIdx`, `packIdx` (Weights) | pack: source indices read, element written, its four lanes | pack `OpLoad` binding 1: 16 loads 626-3236; `OpStore` binding 0: 4 stores 1194-3264; guard `%106` (word 416) to `OpReturn` | P:47-52 (+11), P:54-76 (+11) |
| `epiAtoms` (Events) | the residual / scale atoms of a stored lane | the epilogue arithmetic (switches 6380, 6498 / 4857, 4975 / 3012, 3130) | 433 and `conv2d_epilogue.glslh` (not in `ref/`) |

`epiAtoms` is a description, not a transcription: the epilogue source
(`conv2d_epilogue.glslh`) is not in `ref/`, and the Lean model stops at drain's read
(`wg_conv`). Only the epilogue's inputs are compared (which bias, scale and residual texels
are read, and that each stored lane depends on exactly those and its pool word), not its
arithmetic or `round_to_f16`.

## Mutants (`tv/mutants.py`, output `tv/results/2026-12-15/mutants.txt`)

149 mutants, 149 caught. The first 23 are those of earlier rounds (round 1: the first eight;
round 2: the next six, which the first version's event generator would all have missed because
it did not evaluate `storeAB`, `mmaStep`, `mainK`, `poolW` or `Variant.events`; round 3: the
last nine). Round 4 added the reviewer's three round-3 mutants (`maink-a-row`,
`params-duplicate`, `poolread-offset`; the definition changed and every proof the edit breaks
`sorry`d, a weaker condition than the reviewer's one admitted lemma) and one or more mutants
for every Lean definition `wg_conv` depends on. Round 5 added 42: the reviewer's three
(`shape-stage-n4`, `param-extra-drain`, `maink-acc-row`) and the gap hunt, which changes one
definition or argument at a time on the path from `wg_conv` to the events (staging fragments,
the gather and fetch definitions, `valA` / `valB`, the variant table, `loopOps`, the pack and
drain plumbing, `memoAcc`, the parameter model). `storeall-swap` changes `storeAll` and removes
its `implemented_by storeAllFast` in the copy, because the executable is `storeAllFast`
(proved equal to the definition): without that, the mutant would not change the executable
and the proof `storeAllFast_eq` would be what catches it. Two attempted round-4 mutants are not in the
set because the definition has no SPIR-V counterpart (`wgY`: another, consistent dispatch;
`specA`: the specification side, proofs only), see "What remains trusted". Three round-5
attempts are equivalent mutants and are not in the set: `b-passes`, `b-itemof`, `b-live` change
the B staging passes, item map or guard; every shipped variant has `bItems % wgSize = 0`
(`bLive_always`), so they have no effect on any event. Round 6 added the reviewer's round-5 mutant `wgid-extra-drain` (a `WorkgroupId[0]` read in drain; caught after the hoisting rule was restricted to in-place fields; run on its own with the parameter mutants, all 13 caught, see `mutants.txt`).

Each mutant edits one definition in a fresh copy of `lean/` under `.scratch/mutants/`. Proofs
the edit breaks are replaced by `sorry` in that copy only, and those theorems are listed: they
catch the mutant too (a mutant is *caught by the comparison* when `tv check` reports failures
even so). Then tvgen is rebuilt and the full shape set is run. `python3 tv/mutants.py -j N` runs
them in parallel (each: a rebuild and a 4-minute shape-set run).

| Mutant | Edit | Comparison (failures) | Proofs it also breaks |
|---|---|---|---|
| pad-sign | aPos (G:237-241): padding added instead of subtracted on x | caught, 38 | `loadAU_texels_inBounds`, `fetchIn_texel_inBounds`, `gather_tapUniform`, `gather_general` |
| w-clamp | fetchWIdx (G:278): the min(n4, N4 - 1) clamp dropped | caught, 74 | `weight_reads_inBounds`, `fetchW_reads` |
| src-khkw | srcIdx (P:51): K_h * K_w written as K_w * K_w | caught, 3 | `src_inBounds` |
| dil-y | fetchInTexel (G:262-264): dilation_w used for the y tap offset | caught, 4 | `fetchIn_texel_inBounds` |
| no-bar491 | kProgram (G:491): the barrier before the last MMA dropped | caught, 166 | `program_barriers`, `events_kind` |
| b-frag | bLoadOff (G:369): subgroup column and fragment index swapped | caught, 112 | `loadAddrs` |
| store-guard | storeAt (G:420-422): channel-texel guard < N4 relaxed to <= N4 | caught, 74 | `storeAt_range`, `storeAtU_eq` |
| early-lt | earlyReturn (G:448-450): M <= tile start written as M < tile start | caught, 6 | none |
| store-a-slice | storeABTid (G:331-341): the A tile written to the opposite slice (reviewer mutant) | caught, 86 | `storeAB_holds`, `aWrite_mem`, `mem_storeAB` |
| storeab-slice | storeAB (G:331-349): every write of the work group to the opposite slice | caught, 86 | `storeAB_holds`, `bWrite_mem`, `aWrite_mem`, `mem_storeAB` |
| mma-slice | mmaStep (G:351-381): reads the opposite slice (reviewer mutant) | caught, 86 | `mmaStep_eq` |
| mainkt-final | mainKT (G:492): the final mma_step on slice nk % 2 instead of (nk - 1) % 2 | caught, 86 | `mainK_eq` |
| races-stride | footprint (G:360-375, G:400-405): row stride + 1 in the model of `races` (reviewer mutant) | caught, 83 | `poolEvs_mem`, `mmaEvs_mem` |
| pool-off | cStoreOff (G:398-403): coopMatStore offset one uvec4 too high | caught, 169 | `poolAddrs`, `poolOwner` |
| mainK-ab-swap | mainK (G:472-492): the staged A and B values swapped (reviewer round 3; mainKT and mmaAll untouched) | caught, 83 | `mainK_eq` |
| mainK-stage-step | mainK: store_ab of K step k + 1 where K step k is due | caught, 86 | `mainK_eq` |
| mma-c-dropped | mulAdd (G:377): D = A * B, the accumulator C dropped | caught, 78 | `mmaLoop_eq` |
| mma-ab-order | mulAdd (G:377): the operands in the roles B * A | caught, 86 | `mmaLoop_eq` |
| mma-b-transposed | mulAdd (G:377): the B fragment read transposed | caught, 86 | `mmaLoop_eq` |
| param-iv | interval-0 parameter events of the model moved to interval 999 (reviewer round 3) | caught, 95 | none |
| param-value | parameter event: stride_h given the value of stride_w | caught, 12 | none |
| param-field | parameter event: wrong component path | caught, 83 | none |
| param-insizes | parameter event: the in_sizes reads of the staging intervals dropped from the model | caught, 83 | none |
| maink-a-row | mainK (G:472-492): A staged from tile row 3 into row 2 (reviewer round 3; only mainK_eq admitted) | caught, 62 | `mainK_eq` |
| params-duplicate | every invocation's interval-0 parameter events doubled in the model (reviewer round 3) | caught, 95 | none |
| poolread-offset | poolRead (G:428): the address read +4 fp32 words (reviewer round 3; only poolRead_eq admitted) | caught, 86 | `poolRead_eq` |
| a-item-addr | aItemAddr (G:339): the fp16 lane of an A store rotated by one | caught, 86 | `storeAddrsA` |
| b-item-addr | bItemAddr (G:345): the fp16 lane of a B store rotated by one | caught, 86 | `storeAddrsB` |
| a-idx-swap | aIdx (G:339): A_SH_IDX arguments (row, uvec4 column) swapped | caught, 169 | `storeAddrsA`, `storeOwner` |
| b-idx-swap | bIdx (G:345): B_SH_IDX arguments (K row, uvec4 column) swapped | caught, 169 | `storeAddrsB`, `storeOwner` |
| a-live | aLive (G:238, G:338): the store guard relaxed to <= (live only for a variant whose A items do not fill the passes) | caught, 56 | `aWrite_mem`, `storeOwner` |
| a-itemof-clamp | aItemOf (G:234): the clamp to the last item dropped (dead lanes still fetch) | caught, 28 | `aWrite_mem`, `mem_storeAB` |
| a-stride-pad | aStride (G:153-157): the bank-conflict padding column dropped | caught, 110 | `poolMatchesHost` |
| b-shidx-frag | bShIdx (G:163-172, fragment layout): the column-block pitch tileM instead of tileK | caught, 56 | `stagingAddrs`, `storeAddrsB`, `mmaSlice`, `storeOwner` |
| a-load-stride | aLoadAddr (G:364): the A fragment read with the B stride | caught, 57 | `loadAddrs` |
| a-load-off | aLoadOff (G:359): subgroup row and fragment index swapped | caught, 169 | `loadAddrs`, `mmaSlice` |
| b-load-stride | bLoadAddr (G:374): the B fragment read with the A stride | caught, 57 | `loadAddrs` |
| a-load-row5 | aLoadAddr: the A element of fragment row 5 (not a probe row) read from row 6 | caught, 69 | `loadAddrs` |
| b-load-col5 | bLoadAddr: the B element of fragment column 5 (not a probe column) read from column 6 | caught, 74 | `loadAddrs` |
| mma-k-range | mulAdd (G:377): the last K element of the fragment product dropped | caught, 86 | `mmaLoop_eq` |
| mmaloop-kk | mmaLoop (G:354-379): MMA K step kk + 1 loaded where kk is due | caught, 86 | `mmaLoop_eq` |
| mmaall-sg-swap | mmaAll (G:439): subgroup row and column swapped | caught, 86 | `mmaAll_acc` |
| mmastep-count | mmaStep (G:354): one MMA K step too few | caught, 86 | `mmaStep_eq` |
| kstepc0 | kStepC0 (G:355, G:363): the A fragment column offset one uvec4 too high | caught, 169 | `aLoadFootprint`, `loadAddrs`, `mmaSlice` |
| cstore-addr | cStoreAddr (G:404): the coopMatStore stride one uvec4 too high | caught, 86 | `poolAddrs` |
| drain-lane | drainAddr (G:428): the fp32 lane read rotated by one | caught, 86 | `poolAddrs` |
| drain-idx | drainIdx (G:423, G:428): the uvec4 read one too high | caught, 169 | `poolAddrs` |
| poolw-value | poolW (G:396-407): the accumulator element (c, r) stored at the address of (r, c) | caught, 86 | `poolRead_eq` |
| poolw-addr | poolW (G:396-407): element (r, c) stored at the address of (c, r) | caught, 86 | `poolRead_eq` |
| drain-row | drainRow (G:414-419): the subgroup-row pitch sgTileM replaced by mmaM | caught, 27 | `drainRowsCorrect`, `poolAddrs` |
| c-off | cOff (G:398-399): the coopMatStore element offset four fp32 too high | caught, 169 | `cStoreFootprint`, `poolAddrs`, `poolOwner` |
| store-at-n4 | storeAt (G:432): the channel texel stored one too high | caught, 83 | `storeAt_onto`, `storeAt_range`, `storeAtU_eq` |
| store-at-tile | storeAt (G:432): the pixel row stored one too high | caught, 83 | `storeAt_onto`, `storeAt_range`, `storeAtU_eq` |
| nk-ceil | numKSteps (G:454): ceil written as floor + 1 | caught, 129 | `tuLive_always`, `kSteps_eq` |
| c4n | C4 (G:147): ceil(C_in / 4) written as floor + 1 | caught, 172 | `tapUniform_k4`, `host_sound`, `pack_guard_dead` |
| n4 | N4 (F:169): ceil(C_out / 4) written as floor | caught, 69 | `n4_pos`, `host_sound`, `src_inBounds`, `end_to_end` |
| pad-sign-y | aPos (G:237-241): padding added instead of subtracted on y | caught, 38 | `loadAU_texels_inBounds`, `fetchIn_texel_inBounds`, `gather_tapUniform`, `gather_general` |
| loadau-c4 | loadAUTexels (G:301-305): the second texel two channel texels on | caught, 56 | `loadAU_texels_inBounds` |
| fetchin-lane | fetchIn (G:257-272): the lane label of the staged element rotated (the fetched texel is unchanged) | caught, 23 | `gather_general` |
| pack-idx | packIdx (P:70): the packed element written at a rotated lane | caught, 47 | `fetchW_reads`, `pack_onto` |
| pack-lane | packLane (P:65-74): the lane (j) and the channel offset (dk) of a pack element swapped | caught, 130 | `fetchW_reads` |
| packed-k4 | packedK4 (F:169-176): the rounding up to a K step dropped | caught, 23 | `kSteps_eq`, `host_sound` |
| trace-count | barrierTrace (G:479-483): one K-loop barrier too many | caught, 86 | `races` |
| ctrl-sem | ctrlBarrier (G:63): Acquire instead of AcquireRelease semantics | caught, 83 | `ctrlBarrier_orders` |
| membar-scope | memBarrierShared (G:394 ...): Workgroup scope instead of QueueFamily | caught, 83 | none |
| races-store-b | races storeEvs: the B store footprint one uvec4 too high | caught, 83 | `storeEvs_mem` |
| races-mma-b | races mmaEvs: the B fragment footprint one uvec4 too wide | caught, 83 | `mmaEvs_mem` |
| races-pool | races poolEvs: the last accumulator row missing from the pool store footprint | caught, 83 | `poolEvs_mem` |
| races-drain | races drainEvs: the drain reads in the next interval | caught, 83 | `drainEvs_mem` |
| epi-floats | epiFloats: activation_b attributed to the wrong activation op | caught, 6 | none |
| epi-atoms | epiAtoms: the scale texel coordinate | caught, 6 | none |
| bias-coord | drainEvs (G:429): the bias texel one channel texel on | caught, 83 | none |
| loada-col | loadAEvs (G:308-311): the second fetch_in texel of an A item two texels on | caught, 16 | none |
| loadb-n4 | loadBEvs (G:324-327): the second fetch_w texel two on | caught, 18 | none |
| chunk-addr | chunkStores: the uvec4 index of a shared store one too high | caught, 83 | none |
| param-early | paramEvs: the reads after the early return made unconditionally | caught, 12 | none |
| acc-row | accRow (G:359): the tile row an accumulator row stands for, one too high (spec side of mmaStep_eq) | caught, 3 | `accTiling`, `drainRowsCorrect`, `poolAddrs`, `loadAddrs` |
| row-sy | rowSy: the subgroup row of a tile row (spec side of poolRead_eq) | caught, 3 | `poolAddrs` |
| col-j | colJ: the block column of a tile column (spec side of poolRead_eq) | caught, 3 | `poolAddrs` |
| a-addr | aAddr (A_SH_IDX, G:161-171): the lane of A tile element (m, t) rotated (spec side of Holds) | caught, 3 | `storeAddrsA`, `loadAddrs` |
| b-addr | bAddr (B_SH_IDX, G:163-172): the lane of B tile element (t, n) rotated (spec side of Holds) | caught, 3 | `storeAddrsB`, `loadAddrs` |
| stage-a-lane | stageAG (G:235-236, G:340): lane l of an A item takes the gather of lane l + 1 (only stageA_eq-style lemmas could tie a copy) | caught, 71 | `wg_conv` |
| stage-b-half | stageBG (G:325-327): lanes 4-7 of a B item from texel n4 + 2 | caught, 18 | `wg_conv` |
| shader-a-lane | shaderA (G:296-314): the general path takes lane kk + 1 for column kk | caught, 23 | `end_to_end` |
| shader-b-j | shaderB (G:318-328): lane j of the packed element rotated | caught, 83 | `end_to_end` |
| storeall-swap | storeAll: the A and B values of a K step stored in each other's roles | caught, 86 | `kLoop_inv` |
| kbody-order | kBodyT (G:479-489): store_ab of the next K step before the mma_step of this one | caught, 53 | `kLoop_inv`, `kLoop_succ` |
| mainkt-prologue | mainKT (G:472-474): the prologue store into slice 1 | caught, 86 | `mainK_eq` |
| applyw-addr | applyW: a write lands one element above its address | caught, 86 | `applyW_cons` |
| sumtog-order | sumToG (G:377): the products of a fragment summed in the opposite order | caught, 86 | `sumToG_int` |
| bsh-base | BSH_BASE (G:180-186): the B region one uvec4 too high | caught, 166 | `stagingAddrs` |
| a-passes | aPasses (G:195): ceil written as floor | caught, 57 | `aStagingBijective`, `counts` |
| tile-m-start | tile_m_start (G:448, G:452): gl_NumWorkGroups.y + 1 in the tile index | caught, 15 | none |
| n4-start | n4_start (G:453): wrong divisor | caught, 18 | none |
| lane-sg | gl_SubgroupID (G:439): tid / SUBGROUP_SIZE written as tid % numSubgroups | caught, 95 | none |
| decode-stride | decodeRM: the stride read off two rows one too high | caught, 86 | none |
| probes-list | probes: the probe element 7 changed to 6 (the digest of the probe elements, `resp`) | caught, 83 | none |
| fnv-prime | fnv1a: the prime | caught, 83 | none |
| staged-sh-step | stagedSh: the memory read after k + 3 K steps instead of k + 1 | caught, 83 | none |
| drain-params | drainParams: the epilogue parameters read by an invocation that stores no texel as well | caught, 9 | none |
| sg-id | sgId (G:439): gl_SubgroupID of subgroup (sy, sx) transposed | caught, 56 | none |
| b-stride-pad | bStride (G:153-157): the bank-conflict padding column dropped | caught, 110 | `poolMatchesHost` |
| frag-row-vec4 | fragRowVec4 (G:153): the fragment row width of the fragment layout | caught, 57 | `bLoadFootprint`, `aLoadFootprint`, `loadAddrs` |
| c-row-vec4 | C_ROW_VEC4 (G:180-186): the pool row one uvec4 too wide | caught, 169 | `cStoreFootprint`, `poolMatchesHost`, `poolAddrs`, `poolOwner` |
| ash-slice | ASH_SLICE (G:165-168): the A slice one row too long | caught, 110 | `poolMatchesHost` |
| bsh-slice | BSH_SLICE (G:165-168): the B slice one row too long | caught, 66 | `poolMatchesHost` |
| shape-stage-n4 | Shape.stage (G:472-492, what wg_conv passes to mainK): the B half staged from n4_start + 1 (reviewer round 4; only wg_conv admitted) | caught, 62 | `wg_conv` |
| param-extra-drain | in_sizes read added to every invocation's drain interval of the model (reviewer round 4) | caught, 83 | none |
| maink-acc-row | mainK (G:456-492): accumulator row 2 of every block reads row 3 of the result (reviewer round 4; only mainK_eq admitted) | caught, 66 | `mainK_eq` |
| a-frag-row | aFragRow (G:359): the fragment row pitch mmaN instead of mmaM | caught, 57 | `aLoadFootprint`, `loadAddrs`, `mmaSlice` |
| b-frag-col | bFragCol (G:369): the subgroup column pitch sgX instead of mmasPerSgN | caught, 57 | `bLoadFootprint`, `loadAddrs`, `mmaSlice` |
| b-stage-k | bStageK (G:247-248): the K row of a B item, low bits mod 2 | caught, 169 | `bStagingBijective`, `storeAddrsB`, `storeOwner` |
| b-stage-col | bStageCol (G:247-248): the column of a B item rotated | caught, 166 | `bStagingBijective`, `storeAddrsB`, `storeOwner` |
| sg-tile-n | SG_TILE_N (G:138-144): the tile width divided by sgY | caught, 169 | `accTiling`, `cStoreFootprint`, `bLoadFootprint`, `poolAddrs`, `loadAddrs`, `poolOwner`, `mmaSlice` |
| a-cols | aCols (G:193): one uvec4 column too many | caught, 166 | `stagingAddrs`, `storeAddrsA`, `storeOwner` |
| c-off-g | cOff (G:398-399): the block row (g, sy) order swapped | caught, 57 | `cStoreFootprint`, `poolAddrs`, `poolOwner` |
| drain-row-band | drainRow (G:414-419): the band pitch sgTileM instead of mmaM | caught, 63 | `drainRowsCorrect`, `poolAddrs` |
| fetchin-mask | fetchIn (G:257-272): the channel mask < C_in relaxed to <= | caught, 13 | `gather_general` |
| fetchin-px | fetchIn (G:262-264): dilation_h used for the x tap offset (the labels of the staged values; the fetch coordinates come from fetchInTexel) | caught, 4 | `gather_general` |
| fetchintexel-zero | fetchInTexel (G:271): the texel read for a masked tap is (0, 0, 1) | caught, 25 | `fetchIn_texel_inBounds` |
| loadau-mask | loadAU (G:288-306): the x bound of the tap mask relaxed | caught, 20 | `gather_tapUniform` |
| apos-clamp | aPos (G:237-241): the clamp of rows past the last pixel dropped | caught, 32 | `loadAU_texels_inBounds`, `fetchIn_texel_inBounds`, `gather_tapUniform`, `gather_general` |
| apos-x | aPos (G:237-241): stride_h used for the x position | caught, 12 | `loadAU_texels_inBounds`, `fetchIn_texel_inBounds`, `gather_tapUniform`, `gather_general` |
| loadweight-guard | loadWeight (P:48): the C_in guard relaxed | caught, 27 | `fetchW_reads` |
| fetchw-low | fetchWIdx (G:278): the f16vec4 component of k masked with 1 | caught, 83 | `weight_reads_inBounds`, `fetchW_reads` |
| in-sizes-val | inSizesEv: the width and height of in_sizes swapped | caught, 33 | none |
| param-out-sizes | paramEvs: out_sizes.y given the value of out_sizes.x | caught, 63 | none |
| loadb-k | loadBEvs (G:324-327): the K row of fetch_w one too high | caught, 83 | none |
| loada-origin | loadAEvs (G:308-311): the tile row of the gather one too high | caught, 71 | none |
| drain-t | drainTexels (G:411-435): the loop stride SUBGROUP_SIZE instead of WG_SIZE | caught, 83 | none |
| drain-tpr | drainTexels (G:411-435): texels per row WG_TILE_N / 8 | caught, 83 | none |
| imst-pos | drainEvs (G:432): the output row m / H_out instead of m / W_out | caught, 45 | none |
| ret-iv | events: the return reported one interval late | caught, 95 | none |
| memo-acc-col | memoAcc: the table of the mainK result read at (c, r) instead of (r, c) | caught, 71 | none |
| poolread-sh | poolRead (G:428): the lane read q + 1 (only poolRead_eq admitted) | caught, 86 | `poolRead_eq` |
| kprogram-mma | kProgram (G:492): the final mma_step of the races program on slice nk % 2 | caught, 166 | `events_kind` |
| vala-swap | valA (G:296-314 fetch result): the input element read at (y, x) (what Shape.stage hands to mainK) | caught, 71 | `term_eq` |
| valb-swap | valB: the weight element read at (c, n) (what Shape.stage hands to mainK) | caught, 83 | `term_eq` |
| xe2-mmam | vXe2: MMA_M 16 instead of 8 | caught, 56 | `hostVariants_eq` |
| amd-sg | vAmd: the subgroup grid 1 x 2 instead of 2 x 1 | caught, 110 | `hostVariants_eq` |
| xe2-frag | vXe2: the row-major staging layout instead of the fragment layout | caught, 56 | `hostVariants_eq` |
| loopops-order | loopOps (G:479-489): store_ab before mma_step in the races program | caught, 53 | `tag_loop` |
| pack-ret | packEvents (P:61-63): the return for n4 > N4 instead of n4 >= N4 | caught, 38 | none |
| pack-dims1 | packEvents (P:54-63): the dims1 read for n4 <= N4 | caught, 38 | none |
| num-y | gl_NumWorkGroups.y of the model one too high | caught, 107 | none |
| epi-resop | epiFloats: residual_alpha read for residual op 0 only | caught, 3 | none |
| tid-drain | the gl_LocalInvocationID.x read of drain's output loop (G:412) dropped from the model | caught, 83 | none |
| tid-store | the gl_LocalInvocationID.x read of store_ab (G:336) dropped from the model in the loop intervals | caught, 53 | none |
| wgid-extra-drain | WorkgroupId[0] read added to every invocation's drain interval of the model; the source reads it once into n4_start (reviewer round 5) | caught, 83 | none |

## What remains trusted

- **The interpreter's reading of SPIR-V.** These were written by hand from the SPIR-V
  specification and are not compared against a driver:
  - the semantics of each opcode used;
  - the lockstep execution model by barrier interval;
  - gl_SubgroupID = local id / subgroup size and full subgroups. Results do not depend on
    which invocations form a subgroup: the static analysis shows every cooperative-matrix
    pointer and stride is subgroup-uniform.
  The parser is checked against `spirv-dis`, and integer semantics have unit tests.
- **Floating point is symbolic.** No fp16/fp32 value is computed. This covers coopMatMulAdd
  (only its operand order is compared), the bias add, the epilogue and `round_to_f16`, and
  the numerics of item 2 / item 4 remain separate. The f16 lane order inside `pack_f16x8` and
  the cooperative-matrix row-major element mapping are modelled the same way on both sides,
  so the comparison cannot catch an error common to both (item 2).
- **The environment of a dispatch.** The interpreter is given:
  - the UBO contents (`in_sizes`, `out_sizes`), the push constants and the spec constants,
    taken from the shape by the same correspondence `Host.lean` proves (`Corresponds`);
  - the texture extents;
  - the grid, from `wgCount`.
  The bindings and spec ids are read from the module's decorations and names.
- **`implemented_by storeAllFast`.** The compiled `tvgen` evaluates `Variant.storeAll` through
  `storeAllFast` (a hash table of the K step's writes instead of the chain of `applyW`
  closures). `storeAllFast_eq` (Glue.lean, proved, no `sorry`) shows it equals the definition,
  so the executable agrees with the term `wg_conv` and the kernel use. A change to the
  definition is caught either by that proof or, in `storeall-swap`, by the comparison.
- **What `Events.lean` still contributes itself**, not evaluated from a definition of
  `Glue.lean` / `Races.lean`. A mismatch there shows up as a difference, not hidden, unless
  the SPIR-V had the same error:
  - the barrier interval of each operation (it walks `tag 0 (kProgram nk)`; the recording run
    of `mainKT` must agree on stores, mma steps, order and slices, else a `lean-fail` event);
  - load_a / load_b sharing store_ab's interval, and the drain loop `t = tid + k * WG_SIZE`
    and the guard of G:420-422 (via `storeAt`);
  - the assignment of an `mmaStep` to the subgroup that runs it (`sy`, `sx` are its
    arguments) and of the coopMatLoad / Store row-major convention
    (element (r, k) at (offset + r * stride) * elt + k, `decodeRM`; the same assumption 2 of
    `wg_conv`, and the same convention in the interpreter, so an error common to both is not
    seen);
  - the shape fields of cooperative events (rows, columns, layout 0), taken from the `Variant`
    constants (the matrix type of the module is compared with them);
  - the intervals of the `in_sizes` reads (`inSizesEv`: every interval that stages a K step);
  - the host-side grid (`wgY`, `wgZ`, `nTiles`, `wgCount`, `mTiles`) and the specification `specA`: it chooses the work groups and
    gives `gl_NumWorkGroups`, but no SPIR-V instruction computes it (`Host.lean` ties it to the
    C++); and the B store guard `bLive`, vacuous for the three variants (`bLive_always`);
  - which parameters an invocation reads (`paramEvs`, the table `epiFloats`, `packEvents`): the
    values are `Shape` fields and the read sets are read off the SPIR-V and the cited shader
    lines. They are compared per interval by the rule of "Instructions without a Lean event":
    one model use per (agent, field, value, interval), the first use loaded in its interval,
    every other difference limited to the reported and counted hoisted and reloaded reads of
    read-only data, which nothing proves anything about;
  - the printing.
- **Testing, not proof, over shapes and work groups.** The comparison covers the 41 cases and
  95 work groups listed, chosen to reach every branch. The Lean theorems are the general
  statement. Item 7 shows that the definitions they are about are the shipped code on these
  inputs, with every instruction and every live branch side exercised.
- **The driver's compilation** of the SPIR-V to ISA is not covered.

## Notes

- `tv` executes the work group in one valid interleaving. That suffices when the interval
  race check passes, because the program is then data-race-free at barrier granularity (item
  8 argues the Vulkan memory model gives it sequential behaviour).
- The interpreter wraps integers at 32 bits, while the Lean definitions compute over
  unbounded `Nat` / `Int`. In the `*lim*` cases, any wrap that the no-wrap theorems
  (`kAxis_no_wrap`, `pos_range`, `no_wrap`, `weight_reads_inBounds`, `src_inBounds`) did not
  exclude would have shown up as a difference. None did.
- The out-of-bounds handling of `texelFetch` (G:271 reads (0,0,0) when outside) is executed
  as written: the coordinates are compared, and no out-of-bounds fetch happens inside the
  host checks.
