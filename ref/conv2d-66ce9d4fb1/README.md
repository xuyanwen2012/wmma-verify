# fp16 conv2d kernels without cooperative matrices

From ExecuTorch `main`, commit 66ce9d4fb1b8fca32d680709600f438ac3384534 (2026-12-28), unchanged. The five source files, from
`backends/vulkan/runtime/graph/ops/impl/convolution/`, choose the kernel, its constants and its dispatch. `build/` holds the GLSL and SPIR-V that
`gen_vulkan_spv.py --optimize` makes (glslc of shaderc 2023.8): the 1x1 kernels `conv2d_pw_tiled*`, nine of the variants of `conv2d_tiled`, and the
shaders that pack the weight. The `border` variants read the input with `textureLod` and leave the padding to the sampler; the host takes them only
if `samples_zero_outside_tensor` holds for the input, and `_offset` only for square kernels with stride and dilation 1. `tv conv2d` runs the pack
shaders before the kernel that it checks. Do not edit.

| File | sha256 |
|---|---|
| conv2d_1x1x4_buffer_half.spv | 6e438271bba1e8b781c55c7b6bee78b7f94a619dca65ada8da4114a279a2136f |
| conv2d_1x1x4_half.spv | 1ea0c43fdf483ffa7808ecb504d5629ebd988c2f559b49aaf36df495c15b1baf |
| conv2d_2x1x4_border_half.spv | 5f59facf0b2fa53f9b98f6320d7c1b2a632d3ce7bbcbaa452fcfaf3edf548703 |
| conv2d_2x2x4_border_half.spv | 57d0573754867b5317db70468b8745b745ef75c9f8f3dfc4efc873d535e888c4 |
| conv2d_2x2x4_buffer_half.spv | afded1c330b1b280639a878b42dbc67a223f6d6a94a6dfe22f2c0b89cf9ee77c |
| conv2d_2x2x4_half.spv | 2d76e86e4a46a661a0a9facbba77d36effd7656c37cb6932da53194bfca8b7c9 |
| conv2d_2x2x8_border_buffer_half.spv | a3d86e80013d393d955157c672b17ff0f2466d7334cfcefd564b2e63590bda6e |
| conv2d_2x2x8_border_buffer_offset_half.spv | 88cb25a449ca315242a3a81d56b20f79f4bb06c2e5bc1d5ff20075e571522cb7 |
| conv2d_2x2x8_border_half.spv | 0a5cccf802bd3422413cb35c85de6e66f3fb4e07fc5c1ec2305829214968b50d |
| conv2d_prepack_weights_buffer_half_half.spv | ed682823357722f66e9a6fa88e04afd223fa296f5419054520d6b6092745df4c |
| conv2d_prepack_weights_half_half.spv | fbae15569ff6d507af15e47d7ea6e9a04e03acf956a5732d7fee9594b618388f |
| conv2d_pw_tiled_4x8_bufw_half.spv | 90a1b120c30f61fbe302b462db6b9bf93f24d438e4c583f84567208f2bf3f06b |
| conv2d_pw_tiled_4x8_half.spv | a15f9c977604e02a69e7070e57f637e899ea0a4eb35816c856fb07f2e5a6ca95 |
| conv2d_pw_tiled_bufw_half.spv | e43e4059ba6709f0ea737e73c39540f82d8e50b581ebf89cd9ad4d866488e2b2 |
| conv2d_pw_tiled_half.spv | 73eabc8bd49311098fc88f78510c9a43215f0caeb8c27f95935f7533e09cd1e6 |
| pack_fp_linear_weight_buffer_half_half.spv | 2ec3a0fcd9e7eaf63a4ae19f44249b4aaec9e3c689885a90d4d0cb531145f002 |
| pack_fp_linear_weight_texture2d_half_half.spv | 08ca2313e5d2640249710106e56d3b1e04684648a00aff6037ba395a5bcb23f0 |
