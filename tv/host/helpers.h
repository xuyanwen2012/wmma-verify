#pragma once
#include <executorch/backends/vulkan/runtime/graph/ops/impl/convolution/Convolution.h>
#include <executorch/backends/vulkan/runtime/graph/ops/impl/convolution/conv2d/Conv2d.h>
#include <executorch/backends/vulkan/runtime/graph/ops/impl/convolution/conv2d/im2col/Conv2dGemm.h>
#include <executorch/backends/vulkan/runtime/graph/ops/impl/convolution/conv2d/im2col/Conv2dIm2Col.h>

namespace vkcompute {
struct RouteArgs final {
  const Conv2dPwCoopmatVariant* variant;
  ValueRef in, weight_data, bias, stride, padding, dilation, out;
  Conv2dEpilogue epilogue;
};
// The part of conv2d_with_epilogue_impl that ETVK_CONV2D_COOPMAT=1 adds. False: the table row's
// variant is not taken and the convolution falls through to the other routes.
bool route_coopmat(ComputeGraph& graph, const RouteArgs& a);
} // namespace vkcompute
