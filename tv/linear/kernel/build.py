#!/usr/bin/env python3
"""Linear shaders for `tv linear --kernel`, compiled as another program would do it: for Vulkan 1.3, from one file.

    uv run --no-project python tv/linear/kernel/build.py

`right` is the shipped t128x128k32g24. In the others one thing is wrong. glslc writes LocalSizeId and SignExtend for
this target, which the shipped modules do not have. The modules are committed; tests/linear.rs runs them.
"""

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


def compile_text(text: str, name: str) -> None:
    out = HERE / f"{name}.spv"
    subprocess.run([*GLSLC, "-O", "-", "-o", out], input=text, text=True, check=True)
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


if __name__ == "__main__":
    main()
