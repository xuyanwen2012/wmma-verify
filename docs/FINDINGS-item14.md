# Item 14 findings: an exam of real errors

Written 2026-12-27 on branch `topic/item14`. No GPU. The exam is in `exam/` (`README.md` says how to run it,
`TABLE.md` lists every case). Every number comes from a file named beside it; the answers on the shipped shaders and on
the older wrong shaders are in `tv/results/2026-12-26-item14/`.

## Score

**69 wrong shaders and 13 right ones. At the first run the tools caught 63 of the 69 wrong shaders, accepted 3 and could
not decide 3. After the corrections they accept none: 63 are caught and 6 are undecided. All 13 right shaders were
accepted both times.**

| | wrong shaders | caught (REJECT) | missed (ACCEPT) | not decided (UNKNOWN) | right shaders accepted |
|---|---|---|---|---|---|
| first answers, `exam/results/first.txt` | 69 | 63 | 3 | 3 | 13 of 13 |
| answers now, `exam/results/now.txt` | 69 | 63 | 0 | 6 | 13 of 13 |

By source:

| Source | wrong | caught | missed at first | not decided now |
|---|---|---|---|---|
| SentryWard | 18 | 18 | 0 | 0 |
| Khronos validation layers | 10 | 9 | 0 | 1 |
| ExecuTorch | 25 | 21 | 3 | 4 |
| items 9 to 13 of this project | 16 | 15 | 0 | 1 |

**The three that were missed are one mistake: a value computed in fp16 where the definition has fp32.** The tools
compute with exact numbers, so a sum in fp16 and the same sum in fp32 were the same expression to them.

- `et-sum-fp16` (ExecuTorch dbd7d7f74b): the products of a convolution summed in fp16.
- `et-product-fp16` (c94f9bb9c7): scale times weight sum in fp16.
- `et-rounding` (7ec8a8dbd3): the fp32 sum converted to fp16 without `round_to_f16`, so the device may round toward zero.

They are UNKNOWN now, not REJECT: the tools see that the shader rounds where the definition does not, but they do not
compute the rounded value, so there is no counterexample. **The corrections turned no wrong shader into a caught one.**

The other three that are not decided were not decided at first either:

- `vvl-atomic-load`: atomic operations are not modelled. This was expected and written down before the run.
- `own-pack-subgroup`: the pack shader depends on the subgroup size, which the host leaves open. Expected as well.
- `et-clamp-65504` (903cef0637): a clamp to the range of fp16, which hides an overflow. REJECT was expected. The tool
  says that the expression differs from the definition but finds no numbers that show it: its trial values are small.

So 4 expected answers were wrong: the three missed cases and `et-clamp-65504`.

## How the exam was made

- **The expected answers came first.** They were committed in 714f890, before any case was run; the first answers in
  30f02c1. `git log exam/cases.toml` shows two later changes. Neither touches an expected answer:
  - 8bd9b4d: the argument of `et-no-return` was misspelled (`8x4` for `8,4`), so the tool stopped with an error.
  - 171e85d: `et-clamp-65504` runs on 4 shapes instead of 76. On all 76 the tool looks for a counterexample at every
    output element, which was estimated at about an hour.
- **The first run was started three times.** The first attempt ended at the misspelled argument, the second was stopped
  for the slow case; neither saved results. Only the third is complete. All three used the same binary, and its hash is
  in the head of `first.tsv`. The fp16 cases had already been seen as accepted in the first attempt; the correction
  was written then, and built in another directory.
- **Each case is built from the reference shader by a small edit.** The unchanged shaders are built and run the same way:
  19 of 19 ACCEPT in both runs, so a REJECT comes from the edit.
- 53 wrong cases come from three sources outside this project: SentryWard 18, the validation layers 10, ExecuTorch 25.
  11 of the 13 right ones do too.
- No text of SentryWard or the validation layers was copied. Errors without a counterpart in our shaders, and rules the
  tools do not have, are listed with reasons in `exam/README.md`.

**What the score does not say.** The cases were written by someone who knows the tools, and each error was moved into a
shader that the tools can read. A caught case shows that the tools have the rule. It does not show how often they would
find an error in a shader nobody has prepared. 16 of the 69 are errors that the tools had once missed and were corrected
for, so those test only that the corrections still hold.

## The corrections

No rule was loosened. Both changes turn ACCEPT into UNKNOWN and nothing else.

- **`tv spec`** (`Arena::narrowing`, `narrow_op`, `narrow_mat` in `tv/src/spec/sym.rs`). The definition sums in fp32 and
  rounds once with `round_to_f16`. UNKNOWN is now given for a sum, product or matrix product of tensor data in fp16, and
  for a computed value that becomes fp16 without `round_to_f16`. The epilogue may be fp16 after the rounding, as in the
  shipped shaders. A value marked `RelaxedPrecision` counts as fp16. The rule also holds for the host's fp32 kernels
  (`--jobs`, item 12), but not for its fp16 kernels, which sum in fp16 by design.
- **`tv linear`** (`half_step` in `tv/src/linear/val.rs` and `exec.rs`). UNKNOWN is now given for a sum or product in fp16,
  except 4-bit weight times scale, which the shipped kernels compute in fp16, and whole numbers that fp16 holds exactly.
- New regression cases: `half-acc`, `relaxed-acc`, `direct-round` (`tv/regress`) and `fp16-product` (`tv/linear/regress`).
  All four got ACCEPT from the joined tool. Two more for the host's kernels in `tv/host_mutants.py`: `fp16-bias` adds the bias in
  fp16 (ACCEPT on all 28 shapes before, UNKNOWN on all now); `fp16-sum` sums in fp16 (REJECT on 23 shapes, because the
  push constants are rounded differently; on the other 5 ACCEPT before, UNKNOWN now).
- One older right control changed. `relaxed-correction` (item 13) multiplies a weight sum with its scale in a
  `RelaxedPrecision` float. That is the mistake of `et-product-fp16`, so it is UNKNOWN now and no longer a control.

## The join of items 9 to 13

`topic/item13` was merged in 83db56c and `topic/item12` in 0b4d0e7, both before any case was written.

**No answer became ACCEPT.** The saved results of items 7 and 9 to 13 were made again with the final tools (joined and
corrected) and compared answer by answer (`tv/results/2026-12-26-item14/compare.txt`):

- **Shipped shaders: every saved answer is the same.** For example 675 of 675 ACCEPT for conv2d against its definition, 2184 of 2184
  for the host's 32 variants, 316 of 316 linear layers, and 1,334,070 events equal to the Lean model with 0 failures.
  Where a REJECT was saved (10 layers with an early return, 34 reversed clamps, 11 conditions) it is still one.
- **Wrong shaders:** three went from REJECT to UNKNOWN, one from UNKNOWN to REJECT, all others are as before.
- **Right shaders of our own:** three went from ACCEPT to UNKNOWN, which is stricter than needed.

| Shader | Set | Before | Now | Why |
|---|---|---|---|---|
| `fw-load`, `fw-store` | `tv/host_mutants.py` | REJECT | UNKNOWN | a sum of known numbers in floats (0 - 1): item 10's rule leaves its rounding to the device |
| `i2c-pad-one` | the same | REJECT, 36 of 56 shapes | UNKNOWN on the 36 | the same rule: 1 times 2^24 inside `round_to_f16` |
| `fw-stride` | the same | UNKNOWN | REJECT | item 10 reports a matrix stride that is no multiple of 16 bytes |
| `eq-i2c-clamp` (right) | the same | ACCEPT | UNKNOWN on 36 of 56 shapes | the rule of `fw-load` |
| `word-pool`, `eq-word-pool` (right, one shader) | `tv/regress`, `tv/spec_mutants.py` | ACCEPT | UNKNOWN | item 12's rule: the pool is an array of uint, so its alignment to 16 bytes is not known |
| `relaxed-correction` (right) | `tv/linear/regress` | ACCEPT | UNKNOWN | the new fp16 rule, not the join |

The message of merge 0b4d0e7 leaves out `i2c-pad-one`. It was found only now, because `tv/host_mutants.py` stopped with an error
on the joined tool: it did not know the kind of violation that `fw-stride` gives. In two cases of `tv/linear/regress`
(`half-matrix-product`, `mat-1024`) the answer is the same and the reason another: the fp16 rule speaks before the range rule.

All 149 changed Lean definitions of item 7 are still caught, with the same first differences (`item7/mutants.txt`).
`tv/mutants.py` used to count a crash of `tv check` as a catch; now only a reported difference counts. The random edits keep their
answers too: the same 37 of 700 (item 10) and 32 of 1000 (item 13) get ACCEPT, and the edits of item 11 give the same lines.

`cargo test --locked --release` passes: 106 tests in `tv/`, 24 in `isa/` (`cargo_test.txt`). The checks of item 9 give the saved
answers, all 84 changed machine programs among them (`isa/`).

## What an ACCEPT does not cover

The lists in the findings of items 9 to 13 stay valid. Found or confirmed here:

- **Rounding in fp32, and in the fp16 epilogue.** The order of the additions, and whether they lose digits, is not judged.
- **The fp16 kernels of item 12 (`tv spec --jobs`) sum in fp16 by design**, so the new rule is off for them. How often and
  in which order they round is not judged.
- **The fp16 mark is per expression, not per use.** A shader that rounds a sum correctly in one place, and converts the
  same sum without `round_to_f16` in another, gets ACCEPT.
- **The conversion of a result to an fp16 texture in `tv linear`** is the shipped kernels' own and is not questioned.
- **Overflow.** A shader that is wrong only when a sum leaves the range of fp16 gets UNKNOWN if its expression differs
  (`et-clamp-65504`) and ACCEPT if it does not.
- **The host:** barriers between dispatches, buffer sizes, push constants and the choice of the shader.
