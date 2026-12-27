#!/bin/sh
# Builds the harness from the unmodified host sources of ref/ into .scratch/host/: `host`.
# `host_tiles` differs in one constant of Conv2dGemm.cpp, the byte budget of the gathered matrix
# (16 MiB), which it takes from HOST_BUDGET: small convolutions then get several row tiles.
set -e
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
ref=$root/ref/conv2d-pw-a96a98195d
out=${1:-$root/.scratch/host}
rt=executorch/backends/vulkan/runtime
mkdir -p "$out/inc/$rt/graph/ops/impl/convolution/conv2d/im2col"
cp "$ref/Conv2dGemm.h" "$out/inc/$rt/graph/ops/impl/convolution/conv2d/im2col/"
for f in "$ref/Conv2dPW.cpp" "$ref/Conv2dGemm.cpp" "$ref/Conv2dIm2Col.cpp" "$here/copied/$rt/vk_api/DispatchGrid.cpp" "$here/helpers.cpp" "$here/main.cpp"; do
  g++ -std=c++20 -O1 -w -I "$here/stub" -I "$here/copied" -I "$out/inc" -I "$here" -c "$f" -o "$out/$(basename "$f" .cpp).o" &
done
budget='kIm2colScratchBudgetBytes = 16 \* 1024 \* 1024;'
test "$(grep -c "constexpr int64_t $budget" "$ref/Conv2dGemm.cpp")" = 1
mkdir -p "$out/tiles"
sed "s/constexpr int64_t $budget/const int64_t kIm2colScratchBudgetBytes = std::atoll(std::getenv(\"HOST_BUDGET\"));/" "$ref/Conv2dGemm.cpp" > "$out/tiles/Conv2dGemm.cpp"
g++ -std=c++20 -O1 -w -I "$here/stub" -I "$here/copied" -I "$out/inc" -I "$here" -c "$out/tiles/Conv2dGemm.cpp" -o "$out/tiles/Conv2dGemm.o" &
wait
set -- "$out/Conv2dPW.o" "$out/Conv2dIm2Col.o" "$out/DispatchGrid.o" "$out/helpers.o" "$out/main.o"
g++ "$@" "$out/Conv2dGemm.o" -o "$out/host"
g++ "$@" "$out/tiles/Conv2dGemm.o" -o "$out/host_tiles"
