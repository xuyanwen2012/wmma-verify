// Runs the host code of the conv2d_pw_coopmat routes (ref/conv2d-pw-a96a98195d/Conv2dPW.cpp and
// Conv2dGemm.cpp, unmodified) on a list of convolutions and prints what it would dispatch.
//
//   host CASES > JOBS
//
// CASES, one per line, `#` comments:
//   name variant c_in c_out k_h k_w s_h s_w p_h p_w d_h d_w in_h in_w bias act a b res alpha scale
// variant without the prefix conv2d_pw_coopmat_ and the suffix _half; act none|relu|clamp|leaky;
// res none|add|sub|mul; bias and scale 0|1. JOBS is read by tv/src/spec/host.rs.
#include "helpers.h"

#include <cinttypes>
#include <cstdio>
#include <fstream>
#include <iostream>
#include <sstream>

using namespace vkcompute;

namespace {

struct Case {
  std::string name, variant, act, res;
  int64_t f[12]; // c_in c_out k_h k_w s_h s_w p_h p_w d_h d_w in_h in_w
  int bias, scale;
  float a, b, alpha;
};

int64_t out_size(const Case& c, const int a) {
  const int64_t span = c.f[10 + a] + 2 * c.f[6 + a] - c.f[8 + a] * (c.f[2 + a] - 1) - 1;
  return span < 0 ? 0 : span / c.f[4 + a] + 1;
}

// One digit plane of the weight: element i holds the low or high half of i + 1, so the element a
// CPU copy of the weight came from can be read back (0: a filler).
std::unique_ptr<ComputeGraph> build(const Case& c, const int plane, std::string& no) {
  auto g = std::make_unique<ComputeGraph>();
  const auto tensor = [&](const char* name, std::vector<int64_t> sizes) {
    Value v;
    v.kind = Value::Kind::Tensor;
    v.name = name;
    v.sizes = std::move(sizes);
    v.storage = utils::kTexture3D;
    v.layout = utils::kChannelsPacked;
    return g->add(v);
  };
  const auto constant = [&](const char* name, std::vector<int64_t> sizes) {
    Value v;
    v.kind = Value::Kind::Ref;
    v.name = name;
    size_t n = 1;
    for (const int64_t s : sizes) n *= static_cast<size_t>(s);
    v.sizes = std::move(sizes);
    auto data = std::make_shared<std::vector<uint16_t>>(n);
    for (size_t i = 0; i < n; ++i) (*data)[i] = static_cast<uint16_t>((i + 1) >> (16 * plane));
    v.data = data->data();
    v.hold = std::shared_ptr<void>(data, data.get());
    return g->add(v);
  };
  const auto ints = [&](const int64_t x, const int64_t y) {
    Value v;
    v.kind = Value::Kind::Ints;
    v.ints = {x, y};
    return g->add(v);
  };
  RouteArgs a;
  a.variant = find_conv2d_pw_coopmat_variant("conv2d_pw_coopmat_" + c.variant + "_half");
  VK_CHECK_COND(a.variant != nullptr, "unknown variant ", c.variant);
  const int64_t ho = out_size(c, 0), wo = out_size(c, 1);
  VK_CHECK_COND(ho > 0 && wo > 0, "empty output");
  a.in = tensor("in", {1, c.f[0], c.f[10], c.f[11]});
  a.out = tensor("out", {1, c.f[1], ho, wo});
  a.weight_data = constant("weight", {c.f[1], c.f[0], c.f[2], c.f[3]});
  a.bias = c.bias ? constant("bias", {c.f[1]}) : g->add(Value{});
  a.stride = ints(c.f[4], c.f[5]);
  a.padding = ints(c.f[6], c.f[7]);
  a.dilation = ints(c.f[8], c.f[9]);
  if (c.act != "none") {
    a.epilogue.activation = c.act == "relu" ? UnaryOpType::kRelu : c.act == "leaky" ? UnaryOpType::kLeakyRelu : UnaryOpType::kClamp;
    a.epilogue.activation_a = c.a;
    a.epilogue.activation_b = c.b;
  }
  if (c.res != "none") {
    a.epilogue.residual = tensor("residual", {1, c.f[1], ho, wo});
    a.epilogue.residual_op = c.res == "add" ? BinaryOpType::kAdd : c.res == "sub" ? BinaryOpType::kSub : BinaryOpType::kMul;
    a.epilogue.residual_alpha = c.alpha;
  }
  if (c.scale) a.epilogue.scale = constant("scale", {1, c.f[1], 1, 1});
  if (!route_coopmat(*g, a)) {
    // the reason the route gives
    const bool pw = c.f[2] == 1 && c.f[3] == 1;
    std::optional<std::string> r;
    if (a.variant->has(Conv2dPwCoopmatVariant::kDirect)) {
      r = conv2d_direct_coopmat_ineligible(*g, *a.variant, a.in, a.weight_data, a.bias, a.stride, a.padding, a.dilation, a.out, false);
    } else if (pw) {
      r = conv2d_pw_coopmat_ineligible(*g, *a.variant, a.in, a.weight_data, a.bias, conv2d_pw_weight_storage(*g, a.weight_data, a.out), a.stride, a.padding, a.out, false, true);
    } else {
      r = conv2d_im2col_coopmat_ineligible(*g, *a.variant, a.in, a.weight_data, a.bias, a.stride, a.padding, a.dilation, a.out, false);
    }
    no = r.value_or("no reason");
  }
  return g;
}

const char* storage(const Value& v) {
  return v.storage == utils::kBuffer ? "buffer" : v.storage == utils::kTexture2D ? "texture2d" : "texture3d";
}

void words(const char* name, const std::vector<uint32_t>& v) {
  std::printf(" %s", name);
  for (const uint32_t x : v) std::printf(" %" PRIu32, x);
}

void run(const Case& c) {
  std::string no;
  const auto g = build(c, 0, no);
  std::printf("job %s %s\n", c.name.c_str(), c.variant.c_str());
  std::printf("conv");
  for (const int64_t x : c.f) std::printf(" %" PRId64, x);
  std::printf(" %" PRId64 " %" PRId64 "\n", out_size(c, 0), out_size(c, 1));
  std::printf("epilogue bias %d act %s res %s scale %d\n", c.bias, c.act.c_str(), c.res.c_str(), c.scale);
  if (!no.empty()) {
    std::printf("ineligible %s\nend\n", no.c_str());
    return;
  }
  const auto* v = find_conv2d_pw_coopmat_variant("conv2d_pw_coopmat_" + c.variant + "_half");
  std::printf("shared %u\nsubgroup %u\n", v->shared_bytes(), v->subgroup_size);
  // The CPU copy of the live taps, read back through the digit planes.
  std::string no2;
  const auto g2 = build(c, 1, no2);
  for (size_t i = 0; i < g->values.size(); ++i) {
    const Value& w = g->values[i];
    if (w.name != "weight_live") continue;
    const auto* lo = static_cast<const uint16_t*>(w.data);
    const auto* hi = static_cast<const uint16_t*>(g2->values[i].data);
    const int64_t kh = w.sizes[2], kw = w.sizes[3], K_h = c.f[2], K_w = c.f[3];
    const auto at = [&](const int64_t e) { return (static_cast<int64_t>(hi[e]) << 16 | lo[e]) - 1; };
    const int64_t i0 = at(0) / K_w, j0 = at(0) % K_w; // of n = 0, c = 0
    bool ok = w.sizes[0] == c.f[1] && w.sizes[1] == c.f[0];
    for (int64_t e = 0; ok && e < c.f[1] * c.f[0] * kh * kw; ++e) {
      const int64_t t = e % (kh * kw);
      ok = at(e) == (e / (kh * kw) * K_h + i0 + t / kw) * K_w + j0 + t % kw;
    }
    VK_CHECK_COND(ok, "the sliced weight is not a window of taps");
    std::printf("live %" PRId64 " %" PRId64 " %" PRId64 " %" PRId64 "\n", i0, kh, j0, kw);
  }
  const auto name = [&](const ValueRef r) {
    const Value& v = g->values.at(r);
    return v.kind == Value::Kind::Tensor && v.name.rfind("tmp", 0) != 0 && v.storage == utils::kTexture2D ? v.name + "_packed" : v.name;
  };
  std::vector<bool> shown(g->values.size(), false);
  for (const Record& r : g->records) {
    for (const ValueRef b : r.binds) {
      if (shown.at(b)) continue;
      shown.at(b) = true;
      const Value& v = g->values.at(b);
      if (v.kind != Value::Kind::Tensor) continue;
      const VkExtent3D e = g->extents(b);
      if (v.storage == utils::kBuffer) {
        // width-packed: rows padded to a multiple of four
        std::printf("tensor %s buffer %" PRId64 "\n", name(b).c_str(), v.sizes.at(0) * utils::align_up_4(v.sizes.at(1)));
      } else {
        std::printf("tensor %s %s %u %u %u\n", name(b).c_str(), storage(v), e.width, e.height, e.depth);
      }
    }
    std::printf("%s %s", r.prepack ? "prepack" : "node", r.kernel.c_str());
    std::printf(" groups %u %u %u local %u %u %u bind", r.groups[0], r.groups[1], r.groups[2], r.lwg[0], r.lwg[1], r.lwg[2]);
    for (size_t i = 0; i < r.binds.size(); ++i) std::printf(" %s:%s", name(r.binds[i]).c_str(), r.access[i] == vkapi::kRead ? "r" : r.access[i] == vkapi::kWrite ? "w" : "rw");
    for (const auto& u : r.ubos) std::printf(" ubo %s %d %d %d %d", u.name.c_str(), u.words[0], u.words[1], u.words[2], u.words[3]);
    words("push", r.push);
    words("spec", r.spec);
    std::printf("\n");
  }
  std::printf("end\n");
}

} // namespace

int main(int argc, char** argv) {
  if (argc != 2) return 2;
  std::ifstream f(argv[1]);
  for (std::string line; std::getline(f, line);) {
    std::istringstream s(line.substr(0, line.find('#')));
    Case c;
    if (!(s >> c.name)) continue;
    s >> c.variant;
    for (int64_t& x : c.f) s >> x;
    s >> c.bias >> c.act >> c.a >> c.b >> c.res >> c.alpha >> c.scale;
    if (!s) {
      std::cerr << "bad case: " << line << "\n";
      return 2;
    }
    try {
      run(c);
    } catch (const std::exception& e) {
      std::cerr << c.name << ": " << e.what() << "\n";
      return 1;
    }
  }
}
