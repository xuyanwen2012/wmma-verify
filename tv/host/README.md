# Host harness (item 12)

Runs the host side of the conv2d_pw_coopmat kernels on a list of convolutions and prints what it
would dispatch: work-group counts, local sizes, push constants, specialization constants, uniform
buffers, bindings, tensor sizes, pack shader, shared-memory count. `tv spec --jobs` reads that.

    sh tv/host/build.sh                                   # g++, into .scratch/host/
    .scratch/host/host tv/host/rows.txt > tv/host/jobs/rows.jobs     # the same for shapes
    HOST_MAX_Y=2 .scratch/host/host tv/host/tall.txt > tv/host/jobs/tall.jobs
    grep _i2c tv/host/shapes.txt > .scratch/i2c_cases.txt
    HOST_BUDGET=6000 .scratch/host/host_tiles .scratch/i2c_cases.txt > tv/host/jobs/small_tiles.jobs

`Conv2dPW.cpp`, `Conv2dGemm.cpp` and `Conv2dIm2Col.cpp` are compiled from `ref/conv2d-pw-a96a98195d/` without a change,
so the variant table, the eligibility tests and all parameters come from them. `host_tiles` alone has one
constant changed, by `build.sh`: the 16 MiB budget of the gathered matrix (`Conv2dGemm.cpp:44`) is
HOST_BUDGET bytes, so that small shapes get several row tiles. `tiles.txt` has two large shapes that
get them with the real budget. What the files include:

| Directory or file | What |
|---|---|
| `copied/executorch/` | headers and `DispatchGrid.cpp` of the same ExecuTorch commit, unchanged |
| `copied/shaders/` | the two split-K merge shaders for f16 of the same build (`ref/` lacks them) |
| `helpers.cpp` | functions the three files call: line ranges copied unchanged (`// @copy FILE FIRST-LAST`), the rest stand-ins; written by `make_helpers.py` from `helpers.in.cpp` |
| `stub/` | stand-ins for the graph, the device and the tensors: they record what they are given |
| `main.cpp` | reads the cases, builds a graph with one convolution, prints the record |

`make_helpers.py CHECKOUT --check` compares the copies with a checkout of that commit (a96a98195d,
`backends/vulkan/runtime`).

Not from the host code, and so to be trusted:
- the stand-ins: a texture's extent is (W, H, C/4 rounded up); a buffer of sizes {h, w} holds
  h x align_up_4(w) elements; bias and scale textures are as wide as `prepack_biases` makes them;
  a dispatch with a zero work-group count does nothing;
- the device's limits in `stub/.../ComputeGraph.h`: those of a Radeon 780M (RADV), from vulkaninfo;
- that the runtime inserts a barrier between two dispatches when the second reads what the first
  wrote;
- the check of the SPIR-V capabilities a shader needs is left out.

`clamp.txt` has clamps with reversed, equal and ordered bounds. `full.txt` holds the 208 table rows at their real size, for `second_look.py` only. `range.txt` is run with
`HOST_MAX_RANGE=134217728`, the least `maxStorageBufferRange` that Vulkan allows (2^27 bytes). `check_rows.py`
compares `rows.txt` with the table: same kernel, and same remainders where a row was made smaller. `summary.py` writes the table per variant from
the saved results, `coop_accesses.py` lists the cooperative loads and stores of modules with their alignment.

The live taps (`live` lines: the kernel rows and columns the direct route packs) are read back from
the copy of the weight that the host code makes, element by element.
