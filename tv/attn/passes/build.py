"""The three shaders that ExecuTorch runs for causal attention without cooperative matrices, for heads of 64 numbers.

    python3 build.py

`scores.comp`, `softmax.comp` and `output.comp` are sdpa_compute_attn_weights_tiled_buffer_buffer_half, sdpa_attn_weights_softmax_buffer_half
and sdpa_compute_out_tiled_buffer_buffer_half of ExecuTorch commit 0a9e077ec2, each made into one file (license: ref/LICENSE).
Needs glslc and spirv-opt. `race.spv` is the softmax without its first barrier. `groups.comp` is our own: it copies the
scores, and spoils them if an operation over the subgroup is wrong. `clustered.spv` has one over clusters.
`parts.comp` does the same with two subgroups in a work group; the three beside it have a fault each.
`more.comp` does the same with what else kernels like to use, each `more-N.spv` with one kind of it; `more-fN.spv` have a fault each.
"""

import subprocess
from pathlib import Path

HERE = Path(__file__).parent
SQUARE = {0: 8, 1: 8, 2: 1}  # the size of a work group on a GPU that wants 64 invocations
SHADERS = {
    "scores": ("scores", SQUARE | {3: 0.125, 4: 1}),
    "softmax": ("softmax", {0: 64, 1: 1, 2: 1, 3: 1}),
    "output": ("output", SQUARE | {5: 1}),
    "race": ("softmax", {0: 64, 1: 1, 2: 1, 3: 1}),
    "groups": ("groups", {}),
    "clustered": ("groups", {}),
    "parts": ("parts", {}),
    "parts-mixed": ("parts", {}),
    "parts-race": ("parts", {}),
    "parts-narrow": ("parts", {}),
}
MORE = {f"more-{way}": (way, 0) for way in range(1, 9)}
for way, faults in {1: [1, 2], 2: [3, 4, 5, 15, 16, 17, 18, 19, 20, 21, 22, 23], 3: [6, 7, 12, 14], 4: [8, 9, 10, 13], 5: [11], 8: [24, 25]}.items():
    MORE |= {f"more-f{fault}": (way, fault) for fault in faults}
for name, (way, fault) in MORE.items():
    subprocess.run(["glslc", "-O", "-fshader-stage=compute", "--target-env=vulkan1.3", f"-DWAY={way}", f"-DFAULT={fault}", HERE / "more.comp", "-o", HERE / f"{name}.spv"], check=True)
for name, (source, constants) in SHADERS.items():
    text = (HERE / f"{source}.comp").read_text()
    if name == "race":
        text = text.replace("\n  barrier();", "", 1)
    if name == "clustered":
        text = text.replace("subgroupAdd(me)", "subgroupClusteredAdd(me, 64)")
    if name == "parts-mixed":  # which invocations are in a subgroup, Vulkan does not say
        text = text.replace("PART gl_SubgroupID", "PART (gl_LocalInvocationID.x / 32)")
    if name == "parts-race":
        text = text.replace("  barrier();\n", "")
    if name == "parts-narrow":
        text = text.replace("  barrier();", "  controlBarrier(gl_ScopeSubgroup, gl_ScopeWorkgroup, gl_StorageSemanticsShared, gl_SemanticsAcquireRelease);")
    out = HERE / f"{name}.spv"
    command = ["glslc", "-O", "-fshader-stage=compute", "--target-env=vulkan1.3", "-", "-o", out]
    subprocess.run(command, input=text, text=True, check=True)
    values = " ".join(f"{key}:{value}" for key, value in constants.items())
    fill = [*([f"--set-spec-const-default-value={values}"] if values else []), "--freeze-spec-const", "--fold-spec-const-op-composite"]
    subprocess.run(["spirv-opt", *fill, out, "-o", out], check=True)
