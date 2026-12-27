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
Conv2dEpilogueArgs::Conv2dEpilogueArgs(
    const Conv2dEpilogue& epilogue,
    const ValueRef in,
    const ValueRef packed_bias,
    const ValueRef packed_scale)
    : residual(epilogue.has_residual() ? epilogue.residual : in),
      scale(epilogue.has_scale() ? packed_scale : packed_bias) {}

ValueRef prepack_conv2d_residual_scale(
    ComputeGraph& graph,
    const Conv2dEpilogue& epilogue,
    const ValueRef weight_data,
    const bool transposed) {
  if (!epilogue.has_scale()) {
    return kDummyValueRef;
  }
  return prepack_biases(
      graph,
      epilogue.scale,
      weight_data,
      transposed,
      utils::kTexture2D,
      utils::kWidthPacked);
}

void check_conv2d_residual_on_resize(
    ComputeGraph* graph,
    const ValueRef out,
    const std::vector<ValueRef>& resize_args) {
  const ValueRef residual = resize_args.back();
  VK_CHECK_COND(
      !is_valid(residual) || graph->sizes_of(residual) == graph->sizes_of(out),
      "conv2d residual must match the resized output's sizes");
}

Conv2dEpilogueParams create_conv2d_epilogue_params(
    const Conv2dEpilogue& epilogue,
    const bool f16_epilogue) {
  if (!f16_epilogue) {
    return {
        epilogue.activation_a, epilogue.activation_b, epilogue.residual_alpha};
  }
  const auto round_to_half = [](const float f) {
    return api::half_to_float(api::float_to_half(f));
  };
  return {
      round_to_half(epilogue.activation_a),
      round_to_half(epilogue.activation_b),
      round_to_half(epilogue.residual_alpha)};
}

void append_conv2d_epilogue_spec_vars(
    vkapi::SpecVarList& spec_vars,
    const Conv2dEpilogue& epilogue) {
  // The shaders ignore activation_op without an activation.
  const UnaryOpType activation =
      epilogue.activation.value_or(UnaryOpType::kClamp);
  spec_vars.append(vkapi::SpecVar(epilogue.has_activation()));
  spec_vars.append(vkapi::SpecVar(static_cast<int32_t>(activation)));
  spec_vars.append(vkapi::SpecVar(epilogue.has_residual()));
  spec_vars.append(vkapi::SpecVar(epilogue.has_scale()));
  spec_vars.append(vkapi::SpecVar(static_cast<int32_t>(epilogue.residual_op)));
}
// @end

// @copy graph/ops/impl/convolution/conv2d/Conv2d.cpp 127-143
Conv2dMethod get_conv2d_method(
    ComputeGraph& graph,
    const ValueRef weight,
    const int64_t groups,
    const bool transposed) {
  const auto weight_sizes = graph.sizes_of(weight);
  if (!transposed && weight_sizes.at(0) == groups && weight_sizes.at(1) == 1) {
    return Conv2dMethod::Depthwise;
  }
  if (transposed) {
    return Conv2dMethod::Transposed;
  }
  if (weight_sizes.at(2) == 1 && weight_sizes.at(3) == 1) {
    return Conv2dMethod::Pointwise;
  }
  return Conv2dMethod::SlidingWindow;
}
// @end

// @copy graph/ops/impl/convolution/conv2d/Conv2d.cpp 373-405
void check_conv2d_epilogue(
    ComputeGraph& graph,
    const Conv2dEpilogue& epilogue,
    const ValueRef weight_data,
    const ValueRef out) {
  if (epilogue.has_residual()) {
    const ValueRef residual = epilogue.residual;
    VK_CHECK_COND(
        graph.sizes_of(residual) == graph.sizes_of(out) &&
            graph.dtype_of(residual) == graph.dtype_of(out) &&
            graph.storage_type_of(residual) == utils::kTexture3D &&
            graph.hashed_layout_of(residual) == graph.hashed_layout_of(out),
        "conv2d residual must match the output's sizes, dtype and layout");
  }
  if (epilogue.has_scale()) {
    VK_CHECK_COND(
        epilogue.has_residual(), "conv2d residual scale requires a residual");
    VK_CHECK_COND(
        graph.val_is_tref(epilogue.scale),
        "conv2d residual scale must be a constant");
    // Other shapes with one value per channel, such as [C], broadcast along
    // another dim of the output.
    const std::vector<int64_t> sizes = graph.sizes_of(epilogue.scale);
    const int64_t channels = graph.size_at<int64_t>(-3, out);
    VK_CHECK_COND(
        (sizes.size() == 3 || sizes.size() == 4) &&
            sizes.at(sizes.size() - 3) == channels &&
            utils::multiply_integers(sizes) == channels &&
            graph.dtype_of(epilogue.scale) == graph.dtype_of(weight_data),
        "conv2d residual scale must be a [1, C, 1, 1] or [C, 1, 1] tensor "
        "with the weight's dtype");
  }
}
// @end

LocalWorkGroup ComputeGraph::create_lwg(const GlobalWorkGrid& gwg) {
// @copy graph/ComputeGraph.cpp 1048-1063
  if (gwg.required_lwg_size().is_valid()) {
    return gwg.required_lwg_size();
  }

  vkapi::Adapter* const adapter = context()->adapter_ptr();

  utils::uvec3 shape_weights{
      gwg[0] > 1u ? 1u : 0u, gwg[1] > 1u ? 1u : 0u, gwg[2] > 1u ? 1u : 0u};
  if (shape_weights == utils::uvec3{0u, 0u, 0u}) {
    shape_weights[0] = 1u;
  }

  LocalWorkGroup lwg(
      LwgShape(shape_weights), adapter->recommended_lwg_nthreads());
  lwg.fit_to_global(gwg);
  return lwg;
// @end
}

// Convolution.cpp:20-70 without the shader: the packed texture has align_up(C_out, 8) channels
// (lines 28-37), so its width is a whole number of texel pairs.
ValueRef prepack_biases(
    ComputeGraph& graph, const ValueRef vref, const ValueRef weight, const bool transposed,
    const utils::StorageType storage_type, const utils::GPUMemoryLayout memory_layout) {
  auto sizes = graph.sizes_of(weight);
// @copy graph/ops/impl/convolution/Convolution.cpp 28-39
  const int64_t out_channels = transposed ? sizes.at(1) : sizes.at(0);

  // Texture biases are padded to an even number of texels so shaders that
  // compute two output texels per invocation can read both without a check.
  const int64_t packed_out_channels = storage_type == utils::kBuffer
      ? out_channels
      : utils::align_up(out_channels, int64_t(8));
  ValueRef v = graph.add_tensor(
      {packed_out_channels},
      graph.dtype_of(weight),
      storage_type,
      memory_layout);
// @end
  graph.values.at(v).name = graph.val_is_none(vref) ? "zeros" : graph.values.at(vref).name;
  return v;
}

// @copy graph/ops/impl/convolution/Convolution.cpp 79-85
void check_conv_args(
    ComputeGraph& graph,
    const ValueRef in,
    const ValueRef out) {
  VK_CHECK_COND(graph.packed_dim_of(in) == WHCN::kChannelsDim);
  VK_CHECK_COND(graph.packed_dim_of(out) == WHCN::kChannelsDim);
}
// @end

// @copy graph/ops/utils/ShaderNameUtils.cpp 13-27
void add_storage_type_suffix(
    std::string& kernel_name,
    const utils::StorageType storage_type) {
  switch (storage_type) {
    case utils::kBuffer:
      kernel_name += "_buffer";
      break;
    case utils::kTexture3D:
      kernel_name += "_texture3d";
      break;
    case utils::kTexture2D:
      kernel_name += "_texture2d";
      break;
  }
}
// @end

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
  if (conv2d_coopmat_switch_on()) {
    if (const Conv2dPwCoopmatVariant* const variant =
            conv2d_coopmat_table_variant(
                graph,
                in,
                weight_data,
                stride,
                padding,
                dilation,
                groups_val,
                transposed_val)) {
      if (variant->has(Conv2dPwCoopmatVariant::kDirect)) {
        if (!conv2d_direct_coopmat_ineligible(
                graph,
                *variant,
                in,
                weight_data,
                bias,
                stride,
                padding,
                dilation,
                out,
                transposed_val)) {
          return conv2d_direct_coopmat_impl(
              graph,
              *variant,
              in,
              weight_data,
              bias,
              stride,
              padding,
              dilation,
              out,
              epilogue);
        }
      } else if (method == Conv2dMethod::Pointwise) {
        const bool has_bias_or_epilogue = !graph.val_is_none(bias) ||
            epilogue.has_activation() || epilogue.has_residual() ||
            epilogue.has_scale();
        if (!conv2d_pw_coopmat_ineligible(
                graph,
                *variant,
                in,
                weight_data,
                bias,
                conv2d_pw_weight_storage(graph, weight_data, out),
                stride,
                padding,
                out,
                transposed_val,
                has_bias_or_epilogue)) {
          return conv2d_pw_impl(
              graph,
              in,
              weight_data,
              bias,
              stride,
              padding,
              out,
              transposed_val,
              epilogue,
              {Conv2dPwRequest::Kind::kCoopmat, variant});
        }
      } else if (
          method == Conv2dMethod::SlidingWindow &&
          !conv2d_im2col_coopmat_ineligible(
              graph,
              *variant,
              in,
              weight_data,
              bias,
              stride,
              padding,
              dilation,
              out,
              transposed_val)) {
        return conv2d_gemm_impl(
            graph,
            in,
            weight_data,
            bias,
            stride,
            padding,
            dilation,
            out,
            epilogue,
            utils::kTexture3D,
            variant);
      }
    }
  }

// @end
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
