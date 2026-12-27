#pragma once
// Stub of the ExecuTorch Vulkan graph, enough to run the unmodified Conv2dPW.cpp,
// Conv2dGemm.cpp and Conv2dIm2Col.cpp of ref/conv2d-pw-a96a98195d and to record what they add to the graph. The names
// and signatures are those of the host; the bodies only store values. See tv/host/README.md.
#include <cstdlib>
#include <executorch/backends/vulkan/runtime/utils/VecUtils.h>
#include <executorch/backends/vulkan/runtime/vk_api/DispatchGrid.h>

#include <cstdint>
#include <cstring>
#include <functional>
#include <initializer_list>
#include <memory>
#include <optional>
#include <string>
#include <vector>

namespace vkcompute {

using ValueRef = int32_t;
constexpr ValueRef kDummyValueRef = -1;
inline bool is_valid(const ValueRef v) { return v >= 0; }

namespace WHCN {
constexpr int32_t kWidthDim = 0;
constexpr int32_t kHeightDim = 1;
constexpr int32_t kChannelsDim = 2;
} // namespace WHCN

namespace utils {
enum class StorageType : uint8_t { BUFFER, TEXTURE_3D, TEXTURE_2D };
constexpr StorageType kBuffer = StorageType::BUFFER;
constexpr StorageType kTexture3D = StorageType::TEXTURE_3D;
constexpr StorageType kTexture2D = StorageType::TEXTURE_2D;
enum class GPUMemoryLayout : uint8_t { WIDTH_PACKED = 0, HEIGHT_PACKED = 1, CHANNELS_PACKED = 2 };
constexpr GPUMemoryLayout kWidthPacked = GPUMemoryLayout::WIDTH_PACKED;
constexpr GPUMemoryLayout kChannelsPacked = GPUMemoryLayout::CHANNELS_PACKED;
} // namespace utils

namespace vkapi {
enum class ScalarType : uint8_t { Half, Float };
constexpr ScalarType kHalf = ScalarType::Half;
constexpr ScalarType kFloat = ScalarType::Float;
inline size_t element_size(const ScalarType t) { return t == kHalf ? 2u : 4u; }

using MemoryAccessFlags = uint8_t;
constexpr MemoryAccessFlags kRead = 1;
constexpr MemoryAccessFlags kWrite = 2;
constexpr MemoryAccessFlags kReadWrite = 3;

struct ShaderInfo final {
  std::string kernel_name;
  // The host checks the module's SPIR-V capabilities against the device; not modelled.
  std::vector<uint32_t> required_capabilities;
};

struct SpecVar final {
  uint32_t bits;
  SpecVar(const float v) { std::memcpy(&bits, &v, 4); }
  SpecVar(const int32_t v) : bits(static_cast<uint32_t>(v)) {}
  SpecVar(const uint32_t v) : bits(v) {}
  SpecVar(const bool v) : bits(v ? 1u : 0u) {}
};
class SpecVarList final {
 public:
  std::vector<SpecVar> vars;
  SpecVarList() = default;
  SpecVarList(std::initializer_list<SpecVar> l) : vars(l) {}
  void append(const SpecVarList& o) { vars.insert(vars.end(), o.vars.begin(), o.vars.end()); }
  void append(const SpecVar& o) { vars.push_back(o); }
};

struct ParamsBind final {
  std::string name;
  utils::ivec4 words;
};
class ParamsBindList final {
 public:
  std::vector<ParamsBind> binds;
  ParamsBindList() = default;
  ParamsBindList(std::initializer_list<ParamsBind> l) : binds(l) {}
};

// The limits of the Radeon 780M (RADV PHOENIX, Mesa 26.1.1): vulkaninfo and
// probes/results/780m/2026-12-15/info.txt.
struct Limits final {
  // HOST_MAX_Y, HOST_MAX_RANGE: smaller limits, so that small convolutions show what large ones do
  static uint32_t limit(const char* name, const uint32_t value) {
    const char* const v = std::getenv(name);
    return v ? static_cast<uint32_t>(std::strtoul(v, nullptr, 10)) : value;
  }
  utils::uvec3 count{4294967295u, limit("HOST_MAX_Y", 65535u), 65535u};
  utils::uvec3 size{1024u, 1024u, 1024u};
  uint32_t invocations = 1024u;
  uint32_t shared_bytes = 65536u;
  uint32_t buffer_range = limit("HOST_MAX_RANGE", 4294967295u);
  uint32_t subgroups = 4294967295u;
  uint32_t sg_min = 32u, sg_max = 64u;
  uint32_t image2d = 16384u, image3d = 8192u;
};
class Adapter final {
 public:
  Limits l;
  utils::uvec3 max_compute_workgroup_count() const { return l.count; }
  utils::uvec3 max_compute_workgroup_size() const { return l.size; }
  uint32_t max_compute_workgroup_invocations() const { return l.invocations; }
  uint32_t max_compute_workgroup_subgroups() const { return l.subgroups; }
  uint32_t max_compute_shared_memory_size() const { return l.shared_bytes; }
  uint32_t max_buffer_numel() const { return l.buffer_range; }
  uint32_t max_texture2d_dim() const { return l.image2d; }
  uint32_t max_texture3d_dim() const { return l.image3d; }
  uint32_t min_subgroup_size() const { return l.sg_min; }
  uint32_t max_subgroup_size() const { return l.sg_max; }
  uint32_t recommended_lwg_nthreads() const { return 64u; } // Adapter.h:603
  bool supports_required_subgroup_size_for_compute() const { return true; }
  bool supports_cooperative_matrix() const { return true; }
  bool supports_spirv_capability(uint32_t) const { return true; }
  bool supports_storage_image_format(VkFormat, VkImageTiling) const { return true; }
  bool supports_cooperative_matrix_shape(
      uint32_t m, uint32_t n, uint32_t k,
      VkComponentTypeKHR a, VkComponentTypeKHR b, VkComponentTypeKHR c, VkComponentTypeKHR r) const {
    const auto f16 = VK_COMPONENT_TYPE_FLOAT16_KHR;
    return m == 16 && n == 16 && k == 16 && a == f16 && b == f16 && c == r &&
        (c == f16 || c == VK_COMPONENT_TYPE_FLOAT32_KHR);
  }
};
class VulkanImage final {
 public:
  VkExtent3D e;
  VkExtent3D extents() const { return e; }
  VkImageUsageFlags usage() const { return VK_IMAGE_USAGE_STORAGE_BIT; }
  VkFormat format() const { return VK_FORMAT_R16G16B16A16_SFLOAT; }
  VkImageTiling tiling() const { return VK_IMAGE_TILING_OPTIMAL; }
};
} // namespace vkapi

#define VK_KERNEL_FROM_STR(name) (::vkcompute::vkapi::ShaderInfo{(name), {}})

struct TensorRef final {
  std::vector<int64_t> sizes;
  vkapi::ScalarType dtype;
  const void* data;
};
using TensorRefPtr = std::shared_ptr<TensorRef>;
using IntListPtr = std::shared_ptr<std::vector<int64_t>>;

} // namespace vkcompute

namespace executorch::runtime {
class FreeableBuffer final {
 public:
  std::shared_ptr<void> p;
  FreeableBuffer(void* d, size_t n, void (*f)(void*, void*, size_t))
      : p(d, [n, f](void* x) { f(nullptr, x, n); }) {}
};
} // namespace executorch::runtime

namespace vkcompute {

struct ArgGroup final {
  std::vector<ValueRef> refs;
  vkapi::MemoryAccessFlags access;
  ArgGroup(const ValueRef r, const vkapi::MemoryAccessFlags a) : refs{r}, access(a) {}
  ArgGroup(const std::vector<ValueRef>& r, const vkapi::MemoryAccessFlags a) : refs(r), access(a) {}
};

class PushConstantDataInfo final {
 public:
  std::vector<uint32_t> words;
  PushConstantDataInfo(const void* data, const uint32_t len) : words(len / 4u) {
    VK_CHECK_COND(len <= 16 && len % 4 == 0);
    std::memcpy(words.data(), data, len);
  }
};

struct Value final {
  enum class Kind { None, Tensor, Ref, Ints } kind = Kind::None;
  std::string name;
  std::vector<int64_t> sizes;
  vkapi::ScalarType dtype = vkapi::kHalf;
  utils::StorageType storage = utils::kBuffer;
  utils::GPUMemoryLayout layout = utils::kWidthPacked;
  std::shared_ptr<void> hold;
  const void* data = nullptr;
  std::vector<int64_t> ints;
};

// What a node adds to the graph, for the output file.
struct Record final {
  bool prepack;
  std::string kernel;
  utils::uvec3 groups, lwg;
  std::vector<ValueRef> binds; // in binding order
  std::vector<vkapi::MemoryAccessFlags> access;
  std::vector<vkapi::ParamsBind> ubos;
  std::vector<uint32_t> push, spec;
};

class PrepackNode;
class DynamicDispatchNode;

class Context final {
 public:
  vkapi::Adapter adapter;
  vkapi::Adapter* adapter_ptr() { return &adapter; }
};

class ComputeGraph final {
 public:
  Context ctx;
  std::vector<Value> values;
  std::vector<Record> records;
  std::vector<std::unique_ptr<PrepackNode>> prepack_;
  std::vector<std::unique_ptr<DynamicDispatchNode>> execute_;

  ValueRef add(Value v) {
    values.push_back(std::move(v));
    return static_cast<ValueRef>(values.size()) - 1;
  }
  Context* context() { return &ctx; }
  std::vector<std::unique_ptr<PrepackNode>>& prepack_nodes() { return prepack_; }
  std::vector<std::unique_ptr<DynamicDispatchNode>>& execute_nodes() { return execute_; }

  ValueRef add_tensor(
      const std::vector<int64_t>& sizes, const vkapi::ScalarType dtype,
      const utils::StorageType storage, const utils::GPUMemoryLayout layout) {
    Value v;
    v.kind = Value::Kind::Tensor;
    v.name = "tmp" + std::to_string(values.size());
    v.sizes = sizes;
    v.dtype = dtype;
    v.storage = storage;
    v.layout = layout;
    return add(v);
  }
  ValueRef add_tensorref(
      const std::vector<int64_t>& sizes, const vkapi::ScalarType dtype,
      executorch::runtime::FreeableBuffer&& b) {
    Value v;
    v.kind = Value::Kind::Ref;
    v.name = "weight_live";
    v.sizes = sizes;
    v.dtype = dtype;
    v.hold = b.p;
    v.data = b.p.get();
    return add(v);
  }

  bool val_is_none(const ValueRef r) const { return values.at(r).kind == Value::Kind::None; }
  bool val_is_tref(const ValueRef r) const { return values.at(r).kind == Value::Kind::Ref; }
  vkapi::ScalarType dtype_of(const ValueRef r) const { return values.at(r).dtype; }
  std::vector<int64_t> sizes_of(const ValueRef r) const { return values.at(r).sizes; }
  utils::StorageType storage_type_of(const ValueRef r) const { return values.at(r).storage; }
  bool is_buffer_storage(const ValueRef r) const { return storage_type_of(r) == utils::kBuffer; }
  int32_t packed_dim_of(const ValueRef r) const { return static_cast<int32_t>(values.at(r).layout); }
  int32_t hashed_layout_of(const ValueRef r) const { return packed_dim_of(r); }
  bool has_standard_axis_map(const ValueRef) const { return true; }
  bool float16_buffers_enabled() const { return true; }
  bool device_is_mali() const { return false; }
  bool device_is_adreno() const { return false; }
  // With 16-bit buffers a constant is staged with its own dtype.
  vkapi::ScalarType get_staging_dtype_for(const ValueRef r) const { return values.at(r).dtype; }
  IntListPtr get_int_list(const ValueRef r) const {
    VK_CHECK_COND(values.at(r).kind == Value::Kind::Ints);
    return std::make_shared<std::vector<int64_t>>(values.at(r).ints);
  }
  TensorRefPtr get_tref(const ValueRef r) const {
    VK_CHECK_COND(val_is_tref(r));
    return std::make_shared<TensorRef>(TensorRef{values.at(r).sizes, values.at(r).dtype, values.at(r).data});
  }
  int64_t get_int(const ValueRef r) const { return values.at(r).ints.at(0); }
  bool get_bool(const ValueRef r) const { return values.at(r).ints.at(0) != 0; }
  template <typename T>
  T size_at(const int64_t dim, const ValueRef r) const {
    const auto& s = values.at(r).sizes;
    const int64_t n = static_cast<int64_t>(s.size());
    const int64_t i = dim < 0 ? n + dim : dim;
    return i < 0 || i >= n ? T(1) : static_cast<T>(s.at(i));
  }
  // Extents of the image of a tensor: the packed dimension counts texels of four.
  VkExtent3D extents(const ValueRef r) const {
    const auto& v = values.at(r);
    uint32_t e[3] = {size_at<uint32_t>(-1, r), size_at<uint32_t>(-2, r), size_at<uint32_t>(-3, r)};
    e[static_cast<int>(v.layout)] = (e[static_cast<int>(v.layout)] + 3u) / 4u;
    return {e[0], e[1], e[2]};
  }
  vkapi::VulkanImage image_of(const ValueRef r) const { return {extents(r)}; }
  vkapi::ParamsBind sizes_ubo(const ValueRef r) const {
    return {values.at(r).name,
            {size_at<int32_t>(-1, r), size_at<int32_t>(-2, r), size_at<int32_t>(-3, r), size_at<int32_t>(-4, r)}};
  }
  LocalWorkGroup create_lwg(const GlobalWorkGrid& gwg);
  void virtual_resize(const ValueRef, const std::vector<int64_t>&) { VK_THROW("no resize in this harness"); }
};

struct TmpTensor final {
  ValueRef vref;
  TmpTensor(
      ComputeGraph* g, const std::vector<int64_t>& sizes, const vkapi::ScalarType dtype,
      const utils::StorageType storage, const utils::GPUMemoryLayout layout)
      : vref(g->add_tensor(sizes, dtype, storage, layout)) {}
};

using PickShaderFn = std::function<vkapi::ShaderInfo(
    ComputeGraph*, const std::vector<ArgGroup>&, const std::vector<ValueRef>&)>;
using PickGwgFn = std::function<GlobalWorkGrid(
    ComputeGraph*, const vkapi::ShaderInfo&, const std::vector<ArgGroup>&, const std::vector<ValueRef>&)>;
using PickLwgFn = std::function<LocalWorkGroup(
    ComputeGraph*, const vkapi::ShaderInfo&, const GlobalWorkGrid&, const std::vector<ArgGroup>&,
    const std::vector<ValueRef>&)>;
using ResizeFunction =
    std::function<void(ComputeGraph*, const std::vector<ArgGroup>&, const std::vector<ValueRef>&)>;

// Work-group count of a node: DynamicDispatchNode.cpp:46-55, Context::register_shader_dispatch.
inline utils::uvec3 group_count(const GlobalWorkGrid& g, const LocalWorkGroup& l) {
  return {utils::div_up(g[0], l[0]), utils::div_up(g[1], l[1]), utils::div_up(g[2], l[2])};
}

class PrepackNode final {
 public:
  PrepackNode(
      ComputeGraph& graph, const vkapi::ShaderInfo& shader, const GlobalWorkGrid& gwg,
      const LocalWorkGroup& lwg, const ValueRef tref, const ValueRef packed,
      const vkapi::ParamsBindList& params, const vkapi::SpecVarList& spec,
      const std::vector<PushConstantDataInfo>& push) {
    // PrepackNode.cpp: the packed tensor is binding 0, the staging buffer binding 1.
    Record r{true, shader.kernel_name, group_count(gwg, lwg), utils::uvec3(lwg), {packed, tref}, {vkapi::kWrite, vkapi::kRead}, params.binds, {}, {}};
    for (const auto& p : push) r.push.insert(r.push.end(), p.words.begin(), p.words.end());
    for (const auto& s : spec.vars) r.spec.push_back(s.bits);
    graph.records.push_back(r);
  }
};

class DynamicDispatchNode final {
 public:
  // DynamicDispatchNode.cpp:55-85, the constructor that is given its shader
  DynamicDispatchNode(
      ComputeGraph& graph, const vkapi::ShaderInfo& shader, const PickGwgFn& pick_gwg,
      const PickLwgFn& pick_lwg, const std::vector<ArgGroup>& args, const vkapi::ParamsBindList& params,
      const std::vector<PushConstantDataInfo>& push, const vkapi::SpecVarList& spec,
      const std::vector<ValueRef>& resize_args, const ResizeFunction& resize)
      : DynamicDispatchNode(
            graph,
            [&shader](ComputeGraph*, const std::vector<ArgGroup>&, const std::vector<ValueRef>&) { return shader; },
            pick_gwg, pick_lwg, args, params, push, spec, resize_args, resize) {}
  DynamicDispatchNode(
      ComputeGraph& graph, const PickShaderFn& pick_shader, const PickGwgFn& pick_gwg,
      const PickLwgFn& pick_lwg, const std::vector<ArgGroup>& args, const vkapi::ParamsBindList& params,
      const std::vector<PushConstantDataInfo>& push, const vkapi::SpecVarList& spec,
      const std::vector<ValueRef>& resize_args, const ResizeFunction&) {
    const vkapi::ShaderInfo shader = pick_shader(&graph, args, resize_args);
    const GlobalWorkGrid gwg = pick_gwg(&graph, shader, args, resize_args);
    const LocalWorkGroup lwg = pick_lwg(&graph, shader, gwg, args, resize_args);
    Record r{false, shader.kernel_name, group_count(gwg, lwg), utils::uvec3(lwg), {}, {}, params.binds, {}, {}};
    // bind_values_to_descriptor_set: the tensors of the groups in order, then the uniform buffers.
    for (const auto& a : args) {
      for (const ValueRef v : a.refs) {
        r.binds.push_back(v);
        r.access.push_back(a.access);
      }
    }
    for (const auto& p : push) r.push.insert(r.push.end(), p.words.begin(), p.words.end());
    for (const auto& s : spec.vars) r.spec.push_back(s.bits);
    graph.records.push_back(r);
  }
};

LocalWorkGroup pick_xy_square_lwg(
    ComputeGraph*, const vkapi::ShaderInfo&, const GlobalWorkGrid&, const std::vector<ArgGroup>&,
    const std::vector<ValueRef>&);
std::vector<int64_t> calc_out_sizes_hw(
    ComputeGraph&, const std::vector<int64_t>&, const ValueRef, const bool, const std::vector<ValueRef>&,
    const bool);

} // namespace vkcompute
