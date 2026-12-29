# wmma-verify

Tools that check whether a Vulkan compute shader computes what it should, for shaders that use cooperative matrices
(`VK_KHR_cooperative_matrix`). They read the compiled SPIR-V, run it with symbols instead of numbers, and compare the result with the
definition of the operator. No GPU is needed.

The shaders checked so far come from the Vulkan backend of [ExecuTorch](https://github.com/pytorch/executorch): convolution, 4-bit
linear layers and attention.

## What you get

A tool gives one of three answers for one shader and one shape:

| Answer | Meaning |
|---|---|
| ACCEPT | Every output element has the value of the definition, is written exactly once, nothing is read or written out of bounds, no two invocations race |
| REJECT | One of these fails. The tool prints a counterexample |
| UNKNOWN | The tool cannot decide, and says why |

**An ACCEPT holds for the shape that was run, not for all shapes.** Values are compared in exact arithmetic: the tools see where a shader
rounds to 16 bits and the definition does not, but they give no error bound. `docs/` lists what an ACCEPT does not cover, tool by tool.
Read it before you rely on one.

## The parts

| Folder | What | Language |
|---|---|---|
| `tv/` | The checker. `tv spec` and `tv conv2d` check convolutions, `tv linear` 4-bit and fp16 linear layers, `tv attn` attention | Rust, no dependencies |
| `isa/` | Runs the machine code that the RADV driver makes for the Radeon 780M and compares it with the SPIR-V | Rust |
| `lean/` | Proofs for one convolution shader: indices in bounds, all outputs covered, gather and multiply equal conv2d, no races | Lean 4, no Mathlib |
| `probes/` | Vulkan programs that measure how cooperative matrices behave on a real GPU | Rust, needs a GPU |
| `exam/` | Errors that real projects made, built into our shaders, with the answer each tool has to give | Python |
| `ref/` | The shaders under test, frozen copies from ExecuTorch | GLSL, SPIR-V, C++ |
| `docs/` | One findings file per part, and notes on related work | |

## Try it

Needs Rust and [SPIRV-Tools](https://github.com/KhronosGroup/SPIRV-Tools) (`spirv-val` in the `PATH`; without it the answer is UNKNOWN). The scripts that
build wrong shaders also need `glslc` and `spirv-as`.

```sh
(cd tv && cargo build --release --locked)

# conv2d: all kernels on all their shapes
tv/target/release/tv spec --kernels tv/variants/kernels.txt --shapes tv/variants/shapes.txt
# 4-bit linear layers
tv/target/release/tv linear --shapes tv/linear/shapes.txt
# fp16 linear layers
tv/target/release/tv linear --shapes tv/linear/shapes_fp16.txt --fp16-sums
# the same for a shader of your own, with the answer as JSON: docs/JSON.md
tv/target/release/tv linear --kernel FILE.spv --tile 128,128 --local 256,1,1 --sg 32 --shared 65536 --json answer.json
tv/target/release/tv conv2d --kernel FILE.spv --tile 32,32 --local 64,1,1 --sg 32 --shared 32768 --shapes tv/conv2d/kernel/shapes_pw.txt
tv/target/release/tv attn --kernel FILE.spv --tile 32,16 --local 32,1,1 --sg 32 --shared 32768 --shapes tv/attn/kernel/shapes.txt
# attention: the kernels in ref/
tv/target/release/tv attn
# the exam (also needs a build of isa/)
uv run --no-project python exam/run.py
```

`tv spec` on all shapes takes about 6 minutes and `tv attn` about 3 on a small cloud machine.

The proofs need [elan](https://github.com/leanprover/elan); the version of Lean is in `lean/lean-toolchain`:

```sh
cd lean && lake build
```

`tv check` and the tests of `isa/` call a program that `lake build` makes, so build the proofs first if you want those.

## Results

| Shader | Checked | Answer |
|---|---|---|
| conv2d of [#26341](https://github.com/pytorch/executorch/pull/26341), 3 variants | every shape of the set that the host code admits, 3 subgroup numberings | ACCEPT |
| 32 newer conv2d variants for AMD | 2184 combinations of shape and variant | ACCEPT |
| 9 4-bit linear kernels | 316 layers | ACCEPT |
| 16 fp16 linear kernels of ExecuTorch main | 23 layers | ACCEPT, if sums in fp16 are taken as right (`--fp16-sums`) |
| 8 fp16 conv2d kernels of ExecuTorch main without cooperative matrices | 5 layers each | ACCEPT with `--fp16-sums`; 2 of the 40 answers are UNKNOWN |
| 5 more that leave the padding to the sampler (`border`) | 5 layers each | ACCEPT with `--fp16-sums`, if the sampler gives zeros outside; one of them REJECT on the 3 layers that the host does not give it |
| Prefill attention of [#27328](https://github.com/pytorch/executorch/pull/27328) | 37 steps, two passes | ACCEPT for finite scores inside the range of fp16 |
| Machine code of the first conv2d variants on the Radeon 780M | 69 programs | same reads, writes and values as the SPIR-V |

An error that the checks found in a shader of ExecuTorch, some invocations returning before a barrier that others wait at, is being fixed in
[#27335](https://github.com/pytorch/executorch/pull/27335).

**The exam** has 69 wrong and 13 right shaders. At the first run the tools caught 63 of the wrong ones, accepted 3 and could not decide 3. After a
correction they accept none; 6 are undecided. All right shaders were accepted. The cases were written by someone who knows the tools, so this is not the
rate to expect on a shader that nobody has prepared.

## How far to trust it

- The tools were written by an AI agent (Claude) and reviewed by other AI agents over many rounds. Reviewers found wrong shaders that
  earlier versions accepted. Each of them is a regression test now. There may be more.
- `exam/` is the measure for that. Its expected answers were written down before the first run, and `exam/results/first.txt` keeps the
  first answers, misses included.
- The definition of each operator is written by hand in `tv/src`. If the definition is wrong, so is the answer.
- CI builds the proofs and runs the tests and the exam on every pull request. It has no GPU: it does not run `probes/` on a device, and
  `isa/` checks machine code that was dumped once and committed.
- Commit ids in `docs/` and `exam/` refer to the development history, which is not published.

## Related work

`docs/related-work/OVERVIEW.md` summarises what others have done (in Chinese). The exam takes the kinds of errors from
[SentryWard](https://github.com/gpu-verifier/sentryward) and from the tests of the
[Vulkan validation layers](https://github.com/KhronosGroup/Vulkan-ValidationLayers); no text of either is copied.

## License

BSD 3-Clause, see `LICENSE`. The files under `ref/` are copies from ExecuTorch and stay under its BSD-style license (`ref/LICENSE`).
