# 4-bit linear kernels without cooperative matrices

From ExecuTorch `main`, commit 66ce9d4fb1b8fca32d680709600f438ac3384534 (2026-12-28), unchanged: what the host runs if no kernel with
cooperative matrices fits (`gemm/linear/qw/dq8ca_q4gsw/Dq8caQ4gswLinear.cpp` and `gemm/linear/qw/q4gsw/`), and so where a new kernel for a
layer may start from. `build/` holds the GLSL and SPIR-V that `gen_vulkan_spv.py --optimize` makes, with glslc of shaderc 2025.5: the 8da4w
shaders use `GL_EXT_integer_dot_product`, which older ones do not know. One invocation computes 4 rows x 8 columns. Do not edit.

`tv linear` takes them as `--kernel`, with the pack and quantize shaders of `ref/linear-e21d1ed1c7`.

| File | sha256 |
|---|---|
| linear_dq8ca_q4gsw_tiled_buffer_texture2d_half_zpint8.spv | 8180f0dd72208527fcacc075ae2659a76e8874408e1e19ba97dba65137556df0 |
| linear_dq8ca_q4gsw_tiled_texture3d_texture2d_half_zpint8.spv | 5d5c42b5913cd669db823135bf0e7181b0065bfac4bb1ce4686baa8e462688cf |
| linear_q4gsw_tiled_buffer_texture2d_half.spv | b56190dd24b9632d78d0be7181aa4624d8f9d401b3fa1c0f5f5392b95891b787 |
| linear_q4gsw_tiled_texture3d_texture2d_half.spv | d6174dfec26ce22f4a79c529e82df35f19ad210d52df0169e5903bdcea9e8259 |
