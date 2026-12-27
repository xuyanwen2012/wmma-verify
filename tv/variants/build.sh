#!/bin/sh
# Compile the changed-structure variants (flags of the ExecuTorch shader generator).
cd "$(dirname "$0")" || exit 2
for f in *.glsl; do
  glslc -fshader-stage=compute --target-env=vulkan1.1 -Werror -I include -O "$f" -o "${f%.glsl}.spv" || exit 1
  spirv-val --target-env vulkan1.3 "${f%.glsl}.spv" || exit 1
done
glslc --version | head -1 > BUILD.txt
sha256sum *.spv >> BUILD.txt
