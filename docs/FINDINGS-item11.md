# Item 11 findings: the cooperative-matrix attention shader

No GPU was used. Checked: the SPIR-V and GLSL in `ref/sdpa-8c3479b140/` and the later version in `ref/sdpa-cb889d560e/`.
Short names: P = `sdpa_coopmat_prefill.glsl`, K = `sdpa_coopmat_pack_kv.glsl`, C = `SdpaCoopmat.cpp`, S = `SDPA.cpp`; ET:path is a
file of pytorch/executorch at 89a46a18a1.

**Both versions compute causal softmax attention on all 37 shapes**, for finite scores that fit in fp16 and steps that fit in the
K/V cache: no race, no access out of bounds, every output element written once, each product counted once. All counted wrong shaders are rejected.

## What was run

`tv attn` executes the pack module and then the prefill module, instruction by instruction, for a given
shape. It uses the dispatch of C:89-133 and the constants of C:183-185 and C:209-230.

    cd tv && cargo build --release --locked
    ./target/release/tv attn                                  # the shape set, tv/attn_shapes.txt
    ./target/release/tv attn --shape "d64 40 1 1 70 100"      # variant S H_q H_kv input_pos C_max
    uv run --no-project attn_mutants.py OUT.txt               # the wrong shaders

Each point gets ACCEPT, REJECT with the first counterexample, or UNKNOWN with the reason. The exit code is
0, 1 or 3. An unsupported instruction, a comparison of something that is no score, or an unusual use of
memory barriers gives UNKNOWN. A point that depends on a rejected one is UNKNOWN too, never ACCEPT.

### Shapes
37 shapes x 9 orders, and on two of them 32 and 16 more: 16896 work groups, 130250 barriers, 5768512 output elements compared.

| What the task asks for | d64 | d128 |
|---|---|---|
| S a multiple of the tile height / not | 32, 64, 96, 512 / 33 to 255 | 16 to 512 / 17 to 255 |
| input_pos 0 / inside a block / at a block border | 0 / 1, 5, 31, 33, 50, 70, 130, 200, 257, 400, 1060 / 32, 64, 160 | 0 / 1, 5, 63, 65, 100, 130, 156, 200, 257, 4150 / 64 |
| Blocks | 1 to 16, 35 | 1 to 8, 66 |
| H_q / H_kv | 1/1, 2/1, 2/2, 3/3, 4/2, 6/2, 8/1 | 1/1, 2/1, 2/2, 3/3, 4/2, 6/2, 8/1 |
| Capacity equal to the context / above it | both | both |

All instructions of `main` ran except the two of the empty early-return block in each module (K:54-56,
P:162-164). The host never dispatches such a work group.

The two shapes with 35 and 66 blocks (S = one tile) have more blocks than a tile has rows and columns. In them every row
raises its maximum alone at least once, and in every row each column of a block holds the new maximum alone at least once.

`d64-s95-pos70` and `d128-s47-pos130` have two full tiles and a partial one (31 and 15 rows), two query heads, and at least three blocks for every row. They
also run the orders alone-0 to alone-31 (d64) and alone-15 (d128): in alone-k, only the rows k of the tiles rise after block 0. So every row of every tile
and head rises alone in its work group, in each later block it sees.

Two larger shapes were run with one order: S = C_max = 2048 with one head, for d64 and d128
(`large.txt`, ACCEPT on all points).

**Not covered:** S above 2048, or a context above 2048 except the 4166 columns of the shape with 66 blocks; S above 512 with several heads or with more than one order; more
than 8 query heads. For these only the arguments below apply. Steps with S below the tile height are left
out because the older kernels serve them.

## The points in detail

### Races
Inside a work group, the agents are the 32 invocations and, separately, each `coopMatLoad` and
`coopMatStore`, because the specification leaves open which invocation does the access. Two accesses to
one 32-bit word conflict if one is a write and the agents differ. They must be in different barrier
intervals and carry the availability and visibility operands of item 8. All invocations must reach the
same barrier, matrix operation or `subgroupAny`, in the same iteration of the loops around it; otherwise it
is a finding. SubgroupLocalInvocationId is a fixed shuffle of the local index, because Vulkan promises no relation
between them (https://docs.vulkan.org/spec/latest/chapters/interfaces.html). The shader uses only the former.

**For any shape.** The interval structure does not depend on the shape. S, input_pos and the scores only
decide how often the block loop runs (P:218), whether the rescale runs (P:246), and which path stores the
output (P:298). All three conditions are the same for the whole work group: the first and the third
come from uniforms and the work group id, the second from `subgroupAny`. The shape set runs both
branches of the second and third, and the loop from 1 to 66 times.

**Between work groups.** Prefill writes only its own rows of its own query head (P:173, 309, 324), and
the pack pass writes each packed element from one invocation (K:58-73). The tool confirms both: a second
write by anyone is reported.

**Between the passes.** The packed copies are declared as written by the first node and read by the
second (C:202, 222). The framework turns that into a buffer barrier
(ET:runtime/api/containers/Tensor.cpp:840-905), and does the same for the cache update before the pack
pass. This was read, not executed.

### Bounds
Checked for every access, also inside matrices, together with the 16-byte alignment rule of cooperative
matrix accesses (VUID-RuntimeSpirv-OpCooperativeMatrixLoadKHR-08986).

**For any shape with input_pos + S <= C_max.** Prefill reads the context rounded up to WG_TILE_N columns
(P:170). WG_TILE_N is 32 or 64, both divide 64, and the capacity is C_max rounded up to 64 (C:41,
183-185), so no block ends past the copy. The pack pass writes exactly the same rounded range
(C:128). Rows past S are neither read (P:194) nor written (P:306).

### Coverage
Each output element is written exactly once. Each packed element prefill reads was written by the pack
pass of the same step: the tool starts the packed copies as "never written" and reports such a read.

### Value in exact arithmetic
The definition is computed separately and shares nothing with the shader's structure:
`sum_c exp(s_c) V[c] / sum_c exp(s_c)` over `c <= input_pos + row`, with K/V head `h * H_kv / H_q`.
Every element of Q, K, V and the scale is a random element of a prime field of about 2^61. exp maps into
that field so that exp(a - b) = exp(a) / exp(b) holds exactly. Two different formulas agree by accident
with probability of about (number of terms) / 2^60. No other property of exp is used.

The order of the scores is chosen separately, because the shader compares them. Only the order of the visible scores inside a
row is given. Two kinds of steps can be undecided, and what is made with one is never accepted:

- **Comparisons** that do not follow from that order: with a constant between -65504 and 65504, with a score of another row or a masked one,
  with a value that is no score. The larger of two such values counts as unknown. A comparison that yields a boolean may choose the path, so
  after it the tool gives no ACCEPT and no REJECT for races, bounds, coverage or value from the exact run.
- **Conversions to fp16**, and every other instruction with an fp16 result (arithmetic, exp, max, integer to float). Exact arithmetic has no range,
  so the tool has a list of what is known to fit: zero and constants that fp16 holds exactly, elements of Q, K and V, visible scores of the specification (the
  verdict assumes that they fit), exp(x) with x known to be at most 0, and output values of the specification, which are averages of V. Any other
  result is unknown for whatever computes with it.

x = s - m counts as at most 0 only if the shader compared s with m, directly or over other scores, so a maximum that leaves out a column does not pass
because another column happens to be larger.
The shipped shader converts two things that are not on the list: masked scores, which it then replaces by -inf, and the output of rows past S, which it
does not write. Neither reaches an output element, so neither matters.

A difference from the definition is a REJECT if nothing undecided went into that output element, or if a concrete run shows it. Otherwise it is
UNKNOWN. An output element that is itself such a conversion, with nothing undecided before it, is decided: if the number fits, it is wrong, and if not, it is
inf, which is wrong too.

| Order | What it does |
|---|---|
| rising | the maximum rises in every block |
| falling | it never rises after the first block |
| some-rows | it rises only in some rows |
| mixed, random | different patterns per row and block |
| equal | all block maxima are equal |
| one-row | in block b only the rows r = b mod tile height rise |
| peaks | every row rises in every block, through one column whose place moves |
| flat | all scores of a row are equal |
| alone-k (two shapes) | only the rows r = k mod tile height rise, in every block after the first |

The concrete runs use the same orders. In each, one row of three lies at the low end of fp16 and one at the high end, and over the orders
every row lies at both; in `flat` its scores are exactly -65504 and 65504. Each runs twice: with V an integer from -8 to 8 (error up to 0.05 allowed), and
with V between 51808 and 60000 in magnitude, positive for even d and negative for odd d (error up to 375 allowed, the same relative to V). In the second, two columns of about
equal score already have a sum that does not fit fp16. A race, an access out of bounds or a missing output in a concrete run is a REJECT of that point too.

**What this shows.** For each executed pattern, the output equals the definition for all real Q, K, V and
scale > 0 that lead to that pattern, not only for the numbers tried.

**What it does not show directly.** Patterns that were not run. An ACCEPT for one shape is about its own patterns only: `vote-one-row`, a rescale vote
without row 5, is accepted on small shapes, because row 5 never rises alone there. The verdict for the shader therefore rests on the whole shape set. In it,
`d64-s95-pos70` and `d128-s47-pos130` let every row of three tiles and two heads rise alone.

**What an ACCEPT does not cover.** A shader built around the tested set: a rule keyed to a tile, head, row, block or invocation, or to a shape, that no shape of the set has or
that no pattern singles out. Alone-k covers three tiles, two heads and the first blocks after block 0; a rescale vote missing only in the fourth tile, the third head or
a late block is seen only as far as the patterns of the other shapes happen to show it. Such shaders are not looked for further here.

For patterns outside the set the argument is an invariant.
After each block, every row has `acc = sum exp(s_c - m) V[c]` and `row_sum = sum exp(s_c - m)`, with m the
running maximum.
- A block whose maximum rises to m' divides both by exp(m' - m) (P:248-258), which gives the same sums
  for m'. Rows that do not rise divide by 1 (P:248).
- The block then adds its own terms relative to the current maximum (P:268-275).
- In the first block both sums are 0, and 0 / exp(+inf) = 0.
- P:295 divides the two sums, and m cancels.

Each step depends only on whether the row rose and whether any row did, and all those cases are in the
runs. It says nothing about rounding.

## Wrong shaders

`tv/attn_mutants.py`, output `mutants.txt`. Each one changes the GLSL or the SPIR-V. The unchanged GLSL
compiles to the shipped modules byte for byte. There are 118 for 8c3479b140: **104 are wrong and must be rejected, and all 104 are, on
every variant they change**; the other 14 are below. For cb889d560e see its section. `tests/attn.rs` also removes each
barrier and each store of the shipped SPIR-V, one at a time.

The requested ones: each synchronisation (`sync-1` to `sync-13`), swapped index (`out-swap`, `k-tile-swap`,
`v-tile`, `pack-src-swap`), mask off by one (`mask-late`, `mask-early`), rescale left out (`rescale-no-acc`,
`rescale-no-sum`), rescale on the wrong row (`rescale-wrong-row`), sum without a segment (`sum-segment`),
partial tile on the full path (`partial-full-path`), output written twice (`out-twice`), block left out
(`block-first`, `block-last`).

Not counted:

| Mutant | Answer | Reason |
|---|---|---|
| `sync-5`, `sync-7` | ACCEPT | not needed, see the table above |
| `sync-no-membar` | ACCEPT | not needed, see the table above |
| `partial-always` | ACCEPT | equivalent: the partial path writes every valid row |
| `grow-always-exp` | ACCEPT | equivalent: exp(0) = 1 for rows that do not rise |
| `grow-finite` | UNKNOWN | not wrong; the tool cannot represent its constant 1e30 |
| `exp16-ok` | UNKNOWN | not wrong: exp in fp16 with the full maximum. But score - max is converted to fp16 first and may be as low as -131008, which is not on the list of what fits |
| `sum16` | UNKNOWN | not wrong beyond rounding: the row sum in fp16. It is at most the number of visible columns, a bound the tool does not know |
| `max-masked-column` | UNKNOWN | wrong when the masked score is much larger; no concrete run shows it |
| `set-1`, `pack-set-1` | UNKNOWN | wrong: the host binds descriptor set 0; the tool has no contents for another |
| `local-16` | UNKNOWN | wrong: half a subgroup; the tool runs a cooperative-matrix work group only if it is one subgroup |
| `spv-relaxed` | UNKNOWN | wrong for an index above 65535, which `RelaxedPrecision` allows a driver to cut |
| `spv-weak-barrier` | UNKNOWN | barriers without memory semantics next to separate memory barriers are not decided |

Some value REJECTs add that the concrete run next to them does not show the error (`rescale-no-acc`, `rescale-no-sum`, `rescale-wrong-row`). They are
right: nothing undecided went into the output. That small run has scores close together; in d64, row 32 sees one column of block 1, so in order rising its maximum rises
by 1/64 only and the error stays below 0.05. The concrete runs of the shape have a wider spread and reject the same shaders.

`sync-4` and `sync-5` do not exist in d64 (P:236 is false there), and `sync-10` is not needed in d64; `sync-4`
and `sync-10` count through d128. `rescale-all`, `max-lane`, `start-finite`, `div16`, `acc16` and the like get REJECT from the concrete runs, while the
value is only UNKNOWN: they are right in exact arithmetic, but a number exceeds the fp16 range, or all e are 0. `id-segment` is not wrong in
d64, where the segment is always 0.

### Every constant and declaration changed
`tv/attn_sweep.py`, output `sweep.txt` of each version. It changes, one at a time, each constant, each decoration with a number (offset, stride, binding,
set, SpecId, BuiltIn), each comparison, integer and float operation, and each conditional branch of all three modules.
Changes that `spirv-val` refuses are left out, and so is
`OpExecutionMode LocalSize`, which these modules override with `WorkgroupSize`.

| Module | Changes | Refused by spirv-val | REJECT | UNKNOWN | ACCEPT |
|---|---|---|---|---|---|
| pack (both versions) | 191 | 28 | 131 | 16 | 16 |
| d64, 8c3479b140 | 390 | 34 | 295 | 35 | 26 |
| d128, 8c3479b140 | 469 | 34 | 377 | 34 | 24 |
| d64, cb889d560e | 392 | 34 | 295 | 36 | 27 |
| d128, cb889d560e | 471 | 34 | 376 | 36 | 25 |

What is still accepted was read in the disassembly, and none of it is a wrong shader:

| Change | Why it makes no difference |
|---|---|
| defaults of the specialization constants | the host sets all of them (C:98, 119, 210, 230) |
| SpecIds 0 and 1 in pack, 1 and 2 in prefill exchanged | both sizes are 8, both are 1 |
| SpecId 2 to 1 in pack | the work group gets 8 layers; the ones past H_kv return at K:54 |
| WorkgroupId to GlobalInvocationId in prefill | only y and z are read, and the work group is 1 wide there |
| length of `Psh` or `Dsh` one more, of `Psh` one less | the last element of `Psh` is the padding of the last row (P:83), never used |
| `KV_H < Q_H` to `<=` | for equal counts the shader divides by 1 |
| the early returns K:54 and P:162 | the host dispatches no such invocation or work group |
| `partial` also for a full tile, `>=` where the maximum rises | as `partial-always` and `grow-always-exp` above |
| `e_seg` added, subtracted or taken modulo (d64) | it is 0: one segment |
| segment 1 in place of 0 moves Q or the output (d128) | each row has two invocations, and one of them does it |
| the loop that writes the 4 divisors of a row (P:286) runs once more | the fifth element of the row in `Psh` is not read again: padding in d64, an old e in d128 |
| start value one fp32 step lower | as `start-lower` |
| fill of columns past the context (pack) 6e-8 for 0, of rows past S (prefill) another value for 0 | the weight is 0 there, the rows are not written |

### Wrong shaders the tool once accepted
Found when the tool was checked again on 2026-12-26 (`once-accepted.txt`: answers before and after). Each got ACCEPT on
every point for at least one shape; each is now a mutant or a test.
The answers for the shipped modules did not change. Rows five to eleven are from the third check; the first three of them were found by the
reviewer. The rest are from the fourth; the reviewer found `div16`, `acc16`, `exp16-max-lane`, `divisor-fp16` and `vote-tile-1`.

| Mutant | Why it was accepted | Now |
|---|---|---|
| `start-finite` (start value -60000); in cb889d560e start value -65503.5 (test `wrong_start_value`) | the value check left a gap of 1 above -65504, and no concrete run had scores that low | the rows at both ends lie within one fp32 step of -65504 and 65504, and the concrete runs have such rows too |
| `sync-iteration` | invocations at the same barrier in different loop iterations counted as uniform | the iteration of every loop around a barrier or matrix operation must agree |
| `id-segment`, `id-valid` | SubgroupLocalInvocationId was equal to the local index | it is a shuffle |
| `write-input` | a write to an input buffer was noticed only if a later work group read the buffer (then UNKNOWN), so not with one work group | any such write is a coverage finding |
| `offset-t_output`, and the same for every buffer and uniform buffer | the offset of the block member was not read, nor the descriptor set (`set-1`) | `iface.rs` evaluates what a module declares; a declaration it does not know is UNKNOWN |
| `pack-local-4x8x1` | the tool ran the work group size of the host, not that of the module | the module's own size is run, the host's decides only how many work groups there are |
| `start-row-0-8c`, `start-row-0-cb` (start value wrong in row 0 only) | only every third row lay at the low end of fp16, always the same ones | a score compared with a constant inside fp16 is not decided, and every row lies at both ends in the concrete runs |
| `vote-one-row` | no order let a row rise alone | order `one-row` |
| `max-one-column` | a reference below a score passes in exact arithmetic, and no order put the maximum into every column | exp(x) converted to fp16 needs x at most 0 by the comparisons of the shader itself; order `peaks` for the concrete runs |
| `max-masked-column` | masked scores had a place in the order | only visible scores have one |
| `spv-relaxed` | `RelaxedPrecision` was ignored | UNKNOWN except on the subgroup invocation id |
| `div16`, `acc16` (the last division, or the accumulator, in fp16) | only exp(x) could fail to fit fp16, and V was at most 8 in the concrete runs | a list of what is known to fit; concrete runs with V up to 60000 |
| `exp16-max-lane` (exp in fp16, lanes 3 and 7 not in the maximum) | the result type of exp was not read, so it was neither checked nor rounded | every instruction with an fp16 result is a conversion |
| `divisor-fp16`, `sum16` (not wrong, but not shown) | as `div16` | UNKNOWN |
| `rescale16` (accumulator in fp16 after a rescale), `pack-v-double` (2 V / 2 in fp16) | as `div16` | as `div16` |
| `vote-tile-1`, `vote-head-1` (the rescale vote of one high row missing in the second tile, or in the second head) | a row rose alone only if the shape had as many blocks as the row number, and such shapes had one tile and one head | orders alone-k on two shapes with three tiles and two heads |
| test `fp16_overflow`, `count16` (1000 C_max converted from integer to fp16) | the width of integer-to-float conversions was not read | as `exp16-max-lane` |

**A correct shader the tool once rejected:** `divisor-half` in cb889d560e. The result of a `max` whose order was not known was picked at random, and the
difference that followed was reported as REJECT. Now such a result is unknown, `max(x, c)` with x at least 1 and c at most 1 is decided, and a difference that rests on
an undecided step needs a concrete run to be a REJECT. The same held for races, bounds and coverage on a path that an undecided comparison had chosen (test
`undecided_is_not_rejected`).

Two faults could not give ACCEPT to a wrong shader by themselves, but could mislead: an unknown argument was ignored, so a mistyped file
name gave the verdict of the shipped module (now an error), and a shader that never ends was run forever (now UNKNOWN).

## Checking another shader

`tv/attn_variants.txt` lists the modules with head_dim, tile sizes, subgroup size and specialization
constants. A shader with the same bindings and the same definition can be added there, or given directly:

    ./target/release/tv attn --variant "prefill NAME spv=FILE head_dim=64 tile_m=32 tile_n=32 \
        subgroup=32 spec=0:local_x,1:local_y,2:local_z,3:scale,4:q_row_stride,5:context_capacity" \
        --shape "NAME 40 1 1 31 71"

The tile sizes are used only for the dispatch and to choose interesting score orders. Limits: a work group with cooperative
matrices must be one subgroup, no function calls in the module, comparisons only between scores of one row, 16 x 16 matrices.

## What remains trusted
- **Rounding.** No error bound. The concrete runs accept an error up to 0.05 with V between -8 and 8, and up to 375 with V between 51808 and 60000 in magnitude.
- **Range.** That every fp16 number fits is shown for all V in fp16, if the visible scores fit, except for rounding. fp32 overflow is not looked at in
  exact arithmetic, only in the concrete runs. For V these are the two sets above: nothing between 8 and 51808, nothing above 60000 except the special values, and in the
  second set all V of one d have the same sign.
- **The driver.** What RADV compiles from the SPIR-V was not looked at.
- **The tool.** Its reading of SPIR-V and of the memory model is written by hand. The parser is compared with
  `spirv-dis`; that a declaration is not overlooked rests on `iface.rs` naming everything it knows; the rest is supported by the wrong shaders and unit tests. The layout of cooperative matrices in memory is
  taken from the specification.
- **The interface to the host.** Which buffer is at which binding and what the uniform buffers hold is read from C:200-230 and written into the tool.
- **The framework.** Barriers between dispatches, resize and uniform updates were read, not executed.
- **The definition.** That the formula above is what ExecuTorch wants from this operator.

## Shader version cb889d560e

The prefill shader changed in two lines: the running maximum starts at -65504 instead of -inf, and the divisor is
`max(row_sum, 1.0)`. The pack shader, `SdpaCoopmat.cpp`, `SdpaCoopmat.h` and `SDPA.cpp` are byte-identical (compared with `cmp`), so the line numbers are the same. Files: `ref/sdpa-cb889d560e/`, `tv/attn_variants_cb889d560e.txt`,
`tv/results/2026-12-26-item11-cb889d560e/`.

    tv/target/release/tv attn --variants $PWD/tv/attn_variants_cb889d560e.txt [--seed 2] --out OUT.txt
    uv run --no-project tv/attn_mutants.py --ref cb889d560e OUT.txt

**Result.** 37 of 37 cases ACCEPT on all points, with both seeds. 113 of 113 wrong shaders are rejected; 20 more are
equivalent or not decided, with the reason in `mutants.txt`. `divisor-half` (divisor `max(row_sum, 0.5)`) is ACCEPT because it is equivalent:
the sum is at least 1 or, with only -inf scores, 0 like the accumulator. `divisor-1.0001` is wrong only by less than rounding. It is a REJECT in exact
arithmetic because of the rows that see one column: their sum is exactly 1, so `max(1, 1.0001)` is decided. Shapes without such a row give UNKNOWN.

**Can the two new rules of the tool let a wrong shader pass?**
- `max(x, c)` with a constant c of at most 1 is `x` if `x` equals a row sum of the specification divided by exp of that row's largest visible score.
  Such a sum holds exp(0) = 1 and otherwise positive terms, so it is at least 1 for all scores, whichever row it
  belongs to. It is also `x` if `x` is a whole number from 1 to 2^20 (rows past S, where every score is 0); a value that depends
  on an input is one by accident with probability of about 2^-41. The base of the formal exp was 4, which made exp(1) such a
  number; it is now an arbitrary square. Every other `max` with a value that is no score has an unknown result. I found no wrong shader that this rule accepts.
- The start value is only compared, and a constant above -65504 no longer decides a comparison with a score (section "Value"). So every
  start value above it gives UNKNOWN for the value, also when only one row has it, and the concrete runs reject the ones that are far enough
  away. Before, -65503.5 was accepted, although a row whose only score is -65504 is then wrong by 39 % (1 - exp(-0.5)).

Not shown by the tool, only argued: in fp32 the sum of a row is not rounded below 1. It contains exp(0) = 1,
the other terms are not negative, and rounding is monotone. This assumes that exp(0) is exactly 1; Vulkan
allows a small error there, which would change the result by a few units in the last place.
