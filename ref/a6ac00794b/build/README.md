# Generated shaders of `a6ac00794b`

The GLSL that ExecuTorch's code generator produces from `../conv2d_wmma.glsl` + `../conv2d_wmma.yaml`
(and the weight-pack shader), and the SPIR-V the build ships, for the three variants of the PR.
Generated 2026-12-15 with the PR's own generator, the way the CMake build calls it:

```
python backends/vulkan/runtime/gen_vulkan_spv.py --glsl-path backends/vulkan/runtime/graph/ops/glsl \
  --output-path OUT --glslc-path=GLSLC --tmp-dir-path=OUT/cache --optimize \
  --shader-allowlist allow.json      # {"shader_regexes": ["conv2d_wmma_.*", "pack_conv2d_wmma_weight.*"]}
```

glslc: shaderc v2026.1, spirv-tools v2025.4, glslang 301b4ede53d5. The SPIR-V is byte-identical to a
build of the same commit made on 2026-12-09. All four modules pass `spirv-val --target-env vulkan1.3`.

| File | sha256 |
|---|---|
| conv2d_wmma_t32x64k16g42s16m8flf32au_half.spv | cb478b605b3982d88a41c759fa36f17bf66fe7a608f28fe2f01349ef3a4a53a9 |
| conv2d_wmma_t32x64k32g21s32f32a_half.spv | e2ff8ea4a448ab6b492bb44c37a8dd6e4db337a35fd631be34b683f5372d31af |
| conv2d_wmma_t32x64k32g21s32f32au_half.spv | 8e374b2e891145686054cd6f5eaba0b2a3c9c79ae194845673e3962b8c68221d |
| pack_conv2d_wmma_weight_half.spv | 1f4d5c4d6bcaa329388283fe4bb8f18e28f7ede9e95fc62539cdee8c0dd7ec55 |

These files are the target of item 7 (translation validation) and of probe 10 (the real kernel on
the devices). Do not edit them; regenerate from the PR commit if needed.
