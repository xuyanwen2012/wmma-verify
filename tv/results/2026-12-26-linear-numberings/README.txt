Item 13, third start, 2026-12-26: all results of `tv linear` again, after the corrections listed in
docs/FINDINGS-item13.md, "Holes found in the tool". They replace ../2026-12-26-linear/ and
../2026-12-26-linear-75ad216ef7/, which are kept as they were. From the root of the worktree:
plan.txt          tv linear --plan
early_return.txt  tv linear --shapes tv/linear/shapes_early_return.txt
conditions.txt    tv linear --shapes tv/linear/conditions.txt
shapes_small.txt  uv run --no-project python tv/linear/run.py tv/linear/shapes.txt OUT --part small
shapes_large.txt  the same with --part large   (*.time.txt: seconds on a loaded machine, instructions, peak memory; differ per run)
partial_m.txt     tv linear --shapes $PWD/tv/linear/shapes_partial_m.txt --threads 4 --out OUT
                  (M from 20 to 127, given to these kernels by the later host version 75ad216ef7 only)
mutants.txt       uv run --no-project python tv/linear/mutants.py OUT
fuzz.txt          uv run --no-project python tv/linear/fuzz.py 1 1000 OUT
fuzz_other_layers.txt  accepted random edits that are wrong shaders, on another layer
regressions: tv/linear/regress/cases.txt has the expected answers, the test `regressions` in cargo_test.txt runs them
cargo_test.txt    cargo test --locked --release, by target

Every run uses three numberings of the subgroups (consecutive, interleaved, shuffled).

Compared with the earlier results, without the new text "subgroup numberings: N;":
plan, shapes_small, shapes_large, early_return, partial_m   the same lines
conditions        the same verdicts; x3, x9, x11, x11b count fewer compared elements or list other faults of
                  the same kind first, because an access out of bounds now ends the run of its work group earlier

All files but items_7_10.txt are from the tool of commit 3779619, all run again after the last correction (a matrix
that is undefined stays so when it is stored twice; docs/FINDINGS-item13.md). Against the files of commit 1fc8f1e,
which they replace:
plan, early_return, conditions, shapes_small, shapes_large, partial_m, mutants, fuzz, fuzz_other_layers   byte-identical
cargo_test        the same 40 tests; `regressions` has 163 cases instead of 157, elements_of_matrices checks more

Saved results of items 7 and 10, run again on this branch: see items_7_10.txt.
