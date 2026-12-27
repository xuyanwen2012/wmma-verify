#pragma once
// Stub: the macros of the host's Exception.h with a plain exception.
#include <executorch/backends/vulkan/runtime/utils/StringUtils.h>
#include <executorch/backends/vulkan/runtime/vk_api/vk_api.h>
#include <stdexcept>
#include <algorithm>
#include <cstring>
#include <string>
#include <vector>
#define VK_THROW(...) throw std::runtime_error(std::string(::vkcompute::utils::concat_str(__VA_ARGS__)))
#define VK_CHECK_COND(cond, ...)                                                      \
  do {                                                                                \
    if (!(cond)) {                                                                    \
      throw std::runtime_error(std::string("check failed: ") + #cond + " " +          \
          std::string(::vkcompute::utils::concat_str(__VA_ARGS__)));                  \
    }                                                                                 \
  } while (false)
