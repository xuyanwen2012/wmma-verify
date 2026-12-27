# Attention shaders under test (item 11)

Copied on 2026-12-26 from commit 8c3479b140 ("[ET-VK][sdpa] Add cooperative-matrix prefill attention for AMD"), on ExecuTorch `main` 89a46a18a1. The commit is
not published yet. `build/` holds the generated GLSL and the SPIR-V, made with the generator of that commit and `--optimize`. Do not edit; `SDPA.cpp` is
here for the code around the new nodes.

| File | sha256 |
|---|---|
| sdpa_coopmat_pack_kv_buffer_half.spv | 79d16a082a13866e9bc290f22a185811de531178baf61d32e42cae333a964bf9 |
| sdpa_coopmat_prefill_d128_t16x64s32_buffer_half.spv | 11ac763c31091863735566dfab6b2ba280d9010eda67a022ef9c73247c9904c9 |
| sdpa_coopmat_prefill_d64_t32x32s32_buffer_half.spv | 68faf1374416ab535e19e5cc1712c26e0c963d2bd64da30d60299289b0ebece4 |
