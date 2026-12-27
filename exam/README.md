# The exam of real errors (item 14)

Errors that real projects made, or that their tests look for, each made again as a small change of a shader our
tools check, plus right shaders that a tool must not reject. Every later version of the tools has to pass it.

- `cases.toml`: the cases, with the change, the source and the expected answer.
- `run.py`: builds and runs them (`--build`, `--save NAME`, `--table`; its first lines say how).
- `TABLE.md`: one table of all cases, made by `run.py --table`.
- `results/first.*`: the first answers, before any correction. Never overwritten.
- `results/now.*`: the answers of the present tools. `run.py` without `--save` compares with them.

The expected answers were committed before the first run; `git log exam/cases.toml` shows it. REJECT with a
counterexample counts as caught, ACCEPT as missed, UNKNOWN as neither. A case that is expected to be UNKNOWN is a
wrong shader for which the tools are known to have no rule; it does not count as caught either.

A case is the same mistake as its source, not the same code. A wrong shader is REJECT if one shape of its set shows
the error. For the machine-code cases a failed check is REJECT, and an error that only stops a check is UNKNOWN.

## Sources and licences

| Prefix | Project | Read at | Licence | Copied |
|---|---|---|---|---|
| `sw-` | SentryWard, github.com/gpu-verifier/sentryward, arXiv 2612.38337 | 787247f | Apache-2.0 | nothing |
| `vvl-` | Khronos Vulkan validation layers, `tests/unit/gpu_av_shared_memory_data_race*.cpp`, Copyright (c) 2026 The Khronos Group Inc., Valve Corporation, LunarG, Inc., Google, Inc. | the copy in `wt/exam-src/vvl` | Apache-2.0 | nothing |
| `et-` | ExecuTorch, github.com/pytorch/executorch, `backends/vulkan` | the commit named in the case | BSD | the shaders in `ref/`, with their licence header; the changes are ours |
| `own-` | items 9 to 13 of this project | the file named in the case | - | - |

Because no text of the two Apache-2.0 projects is here, their licence asks for no notice; the table names them all the
same. `r-` in front of a prefix marks a right shader.

## Errors without a counterpart

They cannot be made in the shaders the tools check.

| Source | Error | Reason |
|---|---|---|
| SentryWard | a barrier object initialised twice, or invalidated while in use | Vulkan barriers are instructions, not objects in memory |
| SentryWard | tensor memory freed twice (cutlass112) | matrices are variables here; nothing is allocated or freed |
| SentryWard | shared memory of another work group read after that group has ended (deepgemm, vllm mla) | a work group cannot reach the shared memory of another |
| SentryWard | an output buffer written and read again by other threads (MultiMarginLoss) | none of our shaders reads its output |
| SentryWard | a kernel that saturates where the reference is undefined (llama4 SwiGLU) | our definitions have no saturating conversion; `et-clamp-65504` is the nearest case |
| SentryWard | invalid metadata of a sparse matrix product | no such instruction |
| Validation layers | races on long vectors and in cooperative vectors | our shaders use neither |
| Validation layers | tests of names, debug lines, Slang and of the instrumentation itself | the same errors as the cases here, or none in the shader |
| ExecuTorch d7cc5d720d, be2c28ec0f, f84a17cca2, 1e937f28d1, 80198ca5d2, 28c9a1dfee, 9f493fc9d6, b1efd43cdf | old push constants after a resize, an empty dispatch, use after free and other errors of the runtime | outside the shader; the tools take the dispatch and the constants as given |
| ExecuTorch 48690b1635 | a constant of -100000 becomes -infinity in fp16 | the host makes the constant; the shader is right for what it gets |
| ExecuTorch 4bb7bf0cde | the buffer of the weight sums shorter than the shader reads | the host sizes the buffer; the tools take its size from the definition |
| ExecuTorch 606550f154 | the pack shader of another data type chosen | the host chooses |
| ExecuTorch a489948c40 | tanh overflows for large inputs | no tanh |
| ExecuTorch 5e45ebb5e7 | an error in the reference implementation | not in the shader |

## Rules the tools do not have (gaps)

- **Barriers between dispatches** (ExecuTorch e500fee673, 6ebaa05a27, a5a76f7b4c): a missing barrier between the pack
  shader and the kernel that reads its output is an error of the host. The tools assume the host's barriers.
- **Atomic operations** (`vvl-atomic-load`): not modelled, so UNKNOWN.
- **What the host passes:** sizes, push constants and the shader it chooses are taken as given.
- **Rounding and overflow** of tensor data are not computed. Since item 14 a sum or product in fp16 where the definition
  has fp32, and a conversion to fp16 without `round_to_f16`, is UNKNOWN (`et-sum-fp16`, `et-product-fp16`,
  `et-rounding`); no counterexample is given. The fp16 kernels of item 12 (`--jobs`) are not asked for it, because
  they sum in fp16 by design. A wrong value that shows only when a sum overflows (`et-clamp-65504`) is UNKNOWN too.
