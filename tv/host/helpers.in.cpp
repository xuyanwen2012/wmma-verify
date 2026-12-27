// Host functions that Conv2dPW.cpp, Conv2dGemm.cpp and Conv2dIm2Col.cpp call and that are not in ref/.
// helpers.cpp is written by make_helpers.py from helpers.in.cpp: the lines between
// `// @copy FILE FIRST-LAST` and `// @end` are those lines of the ExecuTorch checkout, unchanged
// (FILE is relative to backends/vulkan/runtime). Everything else is a stand-in.
#include "helpers.h"

#include <executorch/backends/vulkan/runtime/graph/ops/utils/ShaderNameUtils.h>

namespace vkcompute {

namespace api {
// StagingBuffer.h:22: float_to_half rounds to the nearest f16, ties to even.
static _Float16 float_to_half(const float f) { return static_cast<_Float16>(f); }
static float half_to_float(const _Float16 h) { return static_cast<float>(h); }
} // namespace api

// @copy graph/ops/impl/convolution/conv2d/Conv2d.cpp 26-88

// @copy graph/ops/impl/convolution/conv2d/Conv2d.cpp 127-143

// @copy graph/ops/impl/convolution/conv2d/Conv2d.cpp 373-405

LocalWorkGroup ComputeGraph::create_lwg(const GlobalWorkGrid& gwg) {
// @copy graph/ComputeGraph.cpp 1048-1063
}

// Convolution.cpp:20-70 without the shader: the packed texture has align_up(C_out, 8) channels
// (lines 28-37), so its width is a whole number of texel pairs.
ValueRef prepack_biases(
    ComputeGraph& graph, const ValueRef vref, const ValueRef weight, const bool transposed,
    const utils::StorageType storage_type, const utils::GPUMemoryLayout memory_layout) {
  auto sizes = graph.sizes_of(weight);
// @copy graph/ops/impl/convolution/Convolution.cpp 28-39
  graph.values.at(v).name = graph.val_is_none(vref) ? "zeros" : graph.values.at(vref).name;
  return v;
}

// @copy graph/ops/impl/convolution/Convolution.cpp 79-85

// @copy graph/ops/utils/ShaderNameUtils.cpp 13-27

// Of the dtypes only fp16 and fp32 exist here (ShaderNameUtils.cpp:29-40).
void add_dtype_suffix(std::string& kernel_name, const vkapi::ScalarType dtype) {
  kernel_name += dtype == vkapi::kHalf ? "_half" : "_float";
}

// Only nodes that dispatch nothing ask for it (the tiled fallback).
LocalWorkGroup pick_xy_square_lwg(
    ComputeGraph*, const vkapi::ShaderInfo&, const GlobalWorkGrid& gwg, const std::vector<ArgGroup>&,
    const std::vector<ValueRef>&) {
  (void)gwg;
  return LocalWorkGroup(8u, 8u, 1u);
}
std::vector<int64_t> calc_out_sizes_hw(
    ComputeGraph&, const std::vector<int64_t>&, const ValueRef, const bool, const std::vector<ValueRef>&,
    const bool) {
  VK_THROW("no resize in this harness");
}

namespace {
const RouteArgs* g_args;
bool g_taken;
bool conv2d_coopmat_switch_on_() { return true; }
// The table lookup: the harness names the variant (ref/.../780m_fp16_rows.txt).
const Conv2dPwCoopmatVariant* conv2d_coopmat_table_variant(
    ComputeGraph&, const ValueRef, const ValueRef, const ValueRef, const ValueRef, const ValueRef,
    const int64_t, const bool) {
  return g_args->variant;
}

void route(ComputeGraph& graph) {
  const ValueRef in = g_args->in, weight_data = g_args->weight_data, bias = g_args->bias;
  const ValueRef stride = g_args->stride, padding = g_args->padding, dilation = g_args->dilation;
  const ValueRef out = g_args->out;
  const Conv2dEpilogue epilogue = g_args->epilogue;
  check_conv2d_epilogue(graph, epilogue, weight_data, out); // Conv2d.cpp:439
  const bool transposed_val = false;
  const int64_t groups_val = 1;
  const Conv2dMethod method = get_conv2d_method(graph, weight_data, groups_val, transposed_val);
#define conv2d_coopmat_switch_on conv2d_coopmat_switch_on_
// @copy graph/ops/impl/convolution/conv2d/Conv2d.cpp 492-583
#undef conv2d_coopmat_switch_on
  g_taken = false;
}
} // namespace

bool route_coopmat(ComputeGraph& graph, const RouteArgs& a) {
  g_args = &a;
  g_taken = true;
  route(graph);
  return g_taken;
}

} // namespace vkcompute
