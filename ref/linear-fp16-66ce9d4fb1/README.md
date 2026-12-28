# fp16 linear kernels under test

From ExecuTorch `main`, commit 66ce9d4fb1b8fca32d680709600f438ac3384534 (2026-12-28), unchanged. The four `.cpp` files choose the kernel, its
constants and its dispatch: `gemm/linear/Linear.cpp`, `gemm/linear/LinearCoopmat.cpp`, `gemm/GemmCommon.cpp` and `gemm/matmul/MatMul.cpp` in
`backends/vulkan/runtime/graph/ops/impl/`. `build/` holds the GLSL and SPIR-V that `gen_vulkan_spv.py --optimize` makes of the half variants
without a bias of `linear_vec`, of `linear_coopmat` and of `pack_fp_linear_weight` (glslc of shaderc 2023.8). The variants for Adreno
(`_r4n16`) and for a single row (`_gemv`) are not here.

ExecuTorch does not choose `linear_coopmat_half` on an integrated GPU. It is here as a kernel with cooperative matrices that somebody else wrote.
Do not edit.

| File | sha256 |
|---|---|
| linear_coopmat_half.spv | a9b9f031b4c1ec834b69f7cc9cdfd599d6002601821026324f311f884c350419 |
| linear_vec_buffer_buffer_half.spv | f82feb5092838c94abf190488718bb1f671cdbab18d44ff7e150667bad2b8a41 |
| linear_vec_buffer_texture2d_half.spv | 7be0d3c7e9c482c4ea7b23112f63339dad83346299e5f48723de3ac65dedbd54 |
| linear_vec_panel_n16_texture3d_buffer_half.spv | 59c6398b5e46fbb678d888260470636cac0901b973d48395e45f11dd823922cb |
| linear_vec_panel_n8_acc32_texture3d_buffer_half.spv | b80939f12da373b3f618b92411c7e3a5d33a2a741ebad13174bcdd830c27fa7e |
| linear_vec_panel_n8_buffer_buffer_half.spv | dd4e9987ecfe4eb4d16adba3d97432b0bcbf71099b96aa7fdb2ef06a94ef1ead |
| linear_vec_panel_n8_texture3d_buffer_half.spv | da0dd5a7201eb7c15f039da3419f12c38de3e3db675aa0cb20ea0deefc3cbac7 |
| linear_vec_texture3d_buffer_half.spv | ae68058e34671313b0b4475c12b9f9786338061b4ef615b852c3d18a11b12fbf |
| linear_vec_texture3d_texture2d_half.spv | e4b6c9ea1cfc9fbaaf1407cd6dbcc36fe72e955d7b267c88c509c40f33c0c22d |
| linear_vec_tile_row_1_buffer_buffer_half.spv | 69b301e56f1344c9730368f41f319d8a28f390b56811db227a1ff045b07c79db |
| linear_vec_tile_row_1_buffer_texture2d_half.spv | c544e022b8a3996b03b3171042bab916657afd9c0a1429b3c8a1bcc79b762dc4 |
| linear_vec_tile_row_1_texture3d_buffer_half.spv | bdc28368e78c0a087b90fab092f09218465dc214a9d7e8773e71a0e54f0befb3 |
| linear_vec_tile_row_1_texture3d_texture2d_half.spv | f7b6b59fee9592c7943b6f60404b6106df34c0ebab2297ecf39202fec15857c5 |
| linear_vec_tile_row_2_buffer_buffer_half.spv | 70842c7266ea28f20e1fe480b4e4d7730c135f2a7d06859cca37b7a0cfc1fd27 |
| linear_vec_tile_row_2_buffer_texture2d_half.spv | 90be909e3c10e0b691a95e139f6a207493c10e1c24b064c30db9ee672cb49054 |
| linear_vec_tile_row_2_texture3d_buffer_half.spv | 6eed2d2666bb8895ee8bbc4146c79ead3a0d5b88a146ec365df9029426cca99c |
| linear_vec_tile_row_2_texture3d_texture2d_half.spv | f29fec62d52ecfbb4bafc615ff69c3b8e36250d1c7105ecd079376aad47b57cc |
| pack_fp_linear_weight_buffer_half_half.spv | 2ec3a0fcd9e7eaf63a4ae19f44249b4aaec9e3c689885a90d4d0cb531145f002 |
| pack_fp_linear_weight_texture2d_half_half.spv | 08ca2313e5d2640249710106e56d3b1e04684648a00aff6037ba395a5bcb23f0 |
