Item 14, 2026-12-27: the saved results of items 7 and 9 to 13 made again with the joined and corrected tools.
Built and run on one machine (12 cores); tv sha256 771abf73fc5553578b8cfef4e5f556c0aa43f793351ad5c3d46b417d2e710d96, isa sha256 3fd9a45735e6459793ee77df12bd27113f8a0b58f67f0fc24566d9c1c862ef3d.
(exam/results/now.* names the same binaries.)

compare.txt       every set against the saved one, answer by answer (tv/compare_results.py)
item7/            tv check, tv barriers, tv/mutants.py (changed Lean definitions)
variant_events    tv events --only basic32,strided,strided32
spec_*            item 10: tv spec; tv/spec_mutants.py; tv/spec_fuzz.py 5000 700 and 91000 60
attn_*            item 11: tv attn, --seed 2, tv/attn_mutants.py --ref .., tv/attn_sweep.py --ref 8c3479b140;
                  _cb88: the changed shader (attn_variants_cb889d560e.txt)
host_*            item 12: tv spec --jobs tv/host/jobs/*.jobs (some in parts: --part i/n), tv/host_mutants.py;
                  wr_columns: --elems columns
lin_*             item 13: tv linear, tv/linear/run.py, tv/linear/mutants.py, tv/linear/fuzz.py 1 1000
isa/              item 9: isa check, kmatch, static, mutants
cargo_test.txt    cargo test --locked --release in tv/ and isa/
host_fp16_joined_tool.txt   the two fp16 changes of tv/host_mutants.py with the joined tool before the corrections
                  (the binary of exam/results/first.*)

Of compare.txt, every set of the shipped shaders has only equal lines. Sets with differences, all explained in docs/FINDINGS-item14.md ("The join"):
spec_mutants      eq-word-pool, a right shader, UNKNOWN instead of ACCEPT
host_mutants      a line holds the numbers of answers, so a changed one is listed as "only old" and "only new": fw-load, fw-store, i2c-pad-one,
                  eq-i2c-clamp, fw-stride; new: fp16-sum, fp16-bias; the others give the same answer in other words
spec_fuzz         the same edits get ACCEPT (37) and TIMEOUT (12); 5210 and 5594 REJECT instead of UNKNOWN, as in item 12; other
                  reasons for six UNKNOWN (and for one in spec_fuzz_91000)
lin_fuzz          the same edits get ACCEPT (32); five hit the script's limit of 300 s on the busy machine. Run again without
                  it (lin_fuzz_timeouts.txt) they give the saved answers: 73 REJECT, 110, 186, 338 and 888 UNKNOWN
