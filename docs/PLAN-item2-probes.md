# Item 2: cooperative-matrix numerics probes (plan)

Goal: measure how `coopMatMulAdd` rounds and accumulates on the GPUs we have, for the exact
types the conv2d kernels use (A, B fp16; accumulator fp32, and fp16 for comparison). No public
measurement of AMD RDNA3 or Intel Xe2 exists (see `related-work/summaries/15-mma-sim.md`), so
the results are new data and the parameters of the item 4 error model.

Written 2026-12-14. Method after MMA-Sim (Xie et al.) and the SMT tensor-core model (Valpey et al.).

## Devices
| Device | Host | Coopmat shape (fp16 -> fp32) | Notes |
|---|---|---|---|
| Radeon 780M (RDNA3) | amd-host | 16x16x16, subgroup 32 | GPU lock and host rules apply; no sudo |
| Arc B580 (Xe2) | this workstation | 8x16x16, subgroup 16 | |
| NVIDIA (4070 Ti SUPER) | nvidia-host | 16x16x16 | control: compare with published Ada parameters (L = 8, F = 24, RZ) |

## Harness
A small Rust program (`probes/`, `ash` + GLSL compiled by `glslc`): one compute shader per probe
with one subgroup doing `coopMatLoad` A, B, C from a buffer, `coopMatMulAdd`, `coopMatStore` D.
Inputs are bit patterns written from the host; outputs are compared bit-exactly with a reference
model in Rust (exact rational arithmetic for the ideal value, then the candidate rounding).
Check the `VkCooperativeMatrixPropertiesKHR` list on each device first and record it.

## Probes (in order)
1. Position consistency and determinism: the same a, b, c in every element of the tile gives
   bit-identical d everywhere; run twice.
2. Summation tree and fused group length L: for each pair i < j put +U at i, -U at j and a small v
   elsewhere (c as the K+1-th term); the result tells which terms are summed before rounding.
   K = 16, then chained MulAdds for 32 and 64.
3. Accumulation precision F: FusedSum(U, -U, eps), halve eps until the result is 0; and
   2 + (-2^-40), which tells alignment truncation (2) from true round-toward-zero (2 - 2^-23).
4. Rounding mode and ties: U + 1.5e, U + 0.5e and the negatives, then tie inputs; odd symmetry
   f(-a, b, -c) = -f(a, b, c) on random inputs (fails under round-down).
5. fp16 accumulator: output rounding mode, whether the internal sum is wider than fp16, overflow at
   65504 and `saturatingAccumulation`.
6. Product normalisation: the +-1.5 x 1.5 x 2^e test.
7. Special values: fp16 subnormal inputs (flushed?), subnormal outputs, inf, NaN, c = 0 and -0.
8. Bit-exact differential test: ~10^6 random inputs (random bit patterns, normal, uniform,
   ill-conditioned, with subnormals, inf, NaN) against the fitted model; any mismatch goes back to 2-4.
9. ISA check: RADV and Intel shader dumps, to see how many hardware instructions one coopmat
   K step becomes (e.g. RDNA3 `v_wmma_f32_16x16x16_f16`).
10. Kernel-level check (feeds item 4): error of the conv2d coopmat kernel vs a float64 reference as
    K grows (2^9 .. 2^16), with all-positive U(0,1] and zero-mean data, componentwise metric
    |d - c| / (|A||B|). Linear growth confirms truncation-style accumulation.

## Output
`docs/FINDINGS-item2.md`: per device the coopmat property list, driver version, L, F, rounding
mode, fp16-accumulator behaviour, special-value behaviour, the model that passes probe 8, and the
raw logs under `probes/results/<device>/<date>/`.

## Open points before starting
- Rust is installed here; check `ash` / `glslc` versions and whether amd-host can build Rust
  (otherwise cross-build here and copy the binary, as with the ExecuTorch builds).
- A probe needs a precise coopmat element-to-index mapping only through load and store, which the
  spec defines; the probes never depend on the implementation-defined fragment layout.
