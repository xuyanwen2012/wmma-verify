Item 13, run 2026-12-26 on topic/item13. From the root of the worktree:
shapes_small.txt             uv run --no-project python tv/linear/run.py tv/linear/shapes.txt OUT --part small
shapes_small_interleaved.txt the same with --sgmap interleaved
shapes_large.txt             the same with --part large       (*.time.txt: seconds, instructions, peak memory; differ per run)
early_return.txt             tv linear --shapes tv/linear/shapes_early_return.txt
conditions.txt               tv linear --shapes tv/linear/conditions.txt
plan.txt                     tv linear --plan                 (constants and dispatches of shapes.txt)
mutants.txt                  uv run --no-project python tv/linear/mutants.py OUT
fuzz.txt                     uv run --no-project python tv/linear/fuzz.py 1 500 OUT
fuzz_other_layers.txt        two accepted random edits on another layer
cargo_test.txt               cargo test --locked --release, by target: --lib --bins, spec, linear, item7

Saved results of items 7 and 10, run again on this branch:
tv/results/2026-12-15  summary.txt, coverage.txt, barriers.txt: byte-identical (mutants.txt not run again: it rebuilds changed Lean models)
tv/results/2026-12-26  spec_shapes.txt, spec_shapes_interleaved.txt, spec_mutants.txt, variant_events.txt: byte-identical
                       spec_not_covered.txt: the same lines, the nine limit shapes and the two raw runs
                       spec_fuzz.txt: 694 of 700 edits identical. Six edits with an endless loop hit the script's 60 s limit
                       because the run had 3 cores (TIMEOUT instead of UNKNOWN); run again two at a time they give the saved lines.
                       spec_timing.txt: times, not repeated

Second start, 2026-12-26 (nothing in tv/src or tv/tests changed since these results):
cargo_test_second.txt   cargo test --locked --release, all targets: 36 tests pass
run again, byte-identical: plan, early_return, conditions, shapes_small, shapes_small_interleaved, shapes_large, mutants, and
                        ../2026-12-26-linear-75ad216ef7/partial_m.txt
fuzz.txt                run again: the same answer for 497 of 500 edits. Seeds 73, 110 and 186 run into an endless loop and hit
                        the script's 60 s limit on a loaded machine (TIMEOUT); without the limit they give the saved
                        answers (fuzz_slow_seeds.txt).
items 7 and 10          run again, byte-identical: summary.txt, coverage.txt, barriers.txt; spec_shapes.txt,
                        spec_shapes_interleaved.txt, spec_mutants.txt, variant_events.txt. Not run a second time:
                        spec_not_covered.txt, spec_fuzz.txt (the first run above stands; the code is the same)
