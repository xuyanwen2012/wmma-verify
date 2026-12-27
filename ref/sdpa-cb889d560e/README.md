# Attention shader, second version (item 11)

Copied from ExecuTorch commit cb889d560e (pytorch/executorch pull request 27328). `build/` holds the generated GLSL and SPIR-V. Compared
with `ref/sdpa-8c3479b140/` only `sdpa_coopmat_prefill.glsl` differs: the running maximum starts at -65504 and the divisor is
`max(row_sum, 1.0)`. The host side (`SdpaCoopmat.cpp`, `.h`, `SDPA.cpp`) and the pack shader are the same. Do not edit.
