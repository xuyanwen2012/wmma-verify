#!/usr/bin/env python3
"""Linear shaders for `tv linear --kernel`, compiled as another program would do it: for Vulkan 1.3.

    uv run --no-project python tv/linear/kernel/build.py

`right` is the shipped t128x128k32g24. In the others one thing is wrong. glslc writes LocalSizeId and SignExtend for
this target, which the shipped modules do not have.

`fp16-*` come from fp16.comp: `right` with fp32 sums, `half` with fp16 sums, the others with one fault.

`dq8ca-*` come from dq8ca.comp: six ways to add up int8 inputs times 4-bit weights, and two faults. They use
GL_EXT_integer_dot_product, which glslc of shaderc 2023.8 does not know: NEW_GLSLC names a newer one (2025.5 made the
committed ones). Without it they stay as they are.

`q4-*` come from q4.comp: `right`, the same with `hint` (GL_EXT_nontemporal_keyword, also for NEW_GLSLC), and five faults.

`groups-*` come from groups.comp, for the operations over the subgroup, and `small-*` from small.comp, for integers of 8 and
16 bits and single elements of matrices: `w1` is WAY 1, `f1` FAULT 1. Also for NEW_GLSLC.

The modules are committed; tests/linear.rs runs them.
"""

import os
import re
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
REF = ROOT / "ref/linear-e21d1ed1c7"
SHADER = REF / "build/linear_q4gsw_wmma_t128x128k32g24s32btf32c_texture3d_texture2d_half.glsl"
FOLDERS = [ROOT / "tv/variants/include", ROOT / "tv/linear/include", REF]
GLSLC = ["glslc", "-fshader-stage=compute", "--target-env=vulkan1.3"]
BARRIER = re.compile(r"^( *)barrier\(\);", re.MULTILINE)


WAYS = ("signed", "unsigned", "fields", "floats", "int8", "ints")
# the WAY that each FAULT is put into, from 1 on
GROUP_FAULTS = (1, 1, 2, 4, 6, 7, 9, 14, 15, 1, 1, 1, 1)
SMALL_FAULTS = (2, 4, 6, 6, 4, 1, 4, 4)


def compile_text(text: str, name: str, macros: list[str] = [], glslc: str = "glslc") -> None:
    out = HERE / f"{name}.spv"
    subprocess.run([glslc, *GLSLC[1:], "-O", *macros, "-", "-o", out], input=text, text=True, check=True)
    subprocess.run(["spirv-val", "--target-env", "vulkan1.3", out], check=True)


def main() -> None:
    folders = [part for folder in FOLDERS for part in ("-I", folder)]
    text = subprocess.run([*GLSLC, "-E", *folders, SHADER], capture_output=True, text=True, check=True).stdout
    text = re.sub(r"^#line.*\n", "", text, flags=re.MULTILINE)
    assert len(BARRIER.findall(text)) == 4
    compile_text(text, "right")
    compile_text(BARRIER.sub(r"\1subgroupBarrier();", text), "subgroup-barrier")
    compile_text(BARRIER.sub("", text, count=1), "no-barrier-in-loop")
    size = "layout(local_size_x_id = 0, local_size_y_id = 1, local_size_z_id = 2) in;"
    assert text.count(size) == 1
    compile_text(text.replace(size, "layout(local_size_x = 256) in;"), "own-size")
    fp16 = (HERE / "fp16.comp").read_text()
    variants = {"right": ["SUM=float"], "half": ["SUM=float16_t"]}
    variants |= {fault: ["SUM=float", fault.upper().replace("-", "_")] for fault in ("block-order", "input-row", "no-barrier", "padding-twice")}
    for name, macros in variants.items():
        compile_text(fp16, f"fp16-{name}", [f"-D{macro}" for macro in macros])
    q4 = (HERE / "q4.comp").read_text()
    compile_text(q4, "q4-right")
    for fault in ("no-subgroup-barrier", "other-subgroup", "read-both", "offset", "factor"):
        compile_text(q4, f"q4-{fault}", [f"-D{fault.upper().replace('-', '_')}"])
    if glslc := os.environ.get("NEW_GLSLC"):
        compile_text(q4, "q4-hint", ["-DNONTEMPORAL"], glslc)
        dq8ca = (HERE / "dq8ca.comp").read_text()
        for number, way in enumerate(WAYS, 1):
            compile_text(dq8ca, f"dq8ca-{way}", [f"-DWAY={number}"], glslc)
        compile_text(dq8ca, "dq8ca-no-offset", ["-DWAY=2", "-DNO_OFFSET"], glslc)
        compile_text(dq8ca, "dq8ca-sum-row", ["-DWAY=1", "-DSUM_ROW"], glslc)
        for name, ways, faults in (("groups", 15, GROUP_FAULTS), ("small", 7, SMALL_FAULTS)):
            text = (HERE / f"{name}.comp").read_text()
            for way in range(1, ways + 1):
                compile_text(text, f"{name}-w{way}", [f"-DWAY={way}"], glslc)
            for fault, way in enumerate(faults, 1):
                compile_text(text, f"{name}-f{fault}", [f"-DWAY={way}", f"-DFAULT={fault}"], glslc)
        for root in range(1, 5):
            compile_text(text, f"small-r{root}", ["-DWAY=1", f"-DROOT={root}"], glslc)
        for scan in range(1, 5):
            compile_text(text, f"small-s{scan}", ["-DWAY=1", f"-DSCAN={scan}"], glslc)
        compile_text(text, "small-r1-race", ["-DWAY=1", "-DROOT=1", "-DFAULT=6"], glslc)
    else:
        print("NEW_GLSLC is not set: dq8ca-*.spv, groups-*.spv and small-*.spv are not built")


if __name__ == "__main__":
    main()
