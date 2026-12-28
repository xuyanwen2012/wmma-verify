#!/usr/bin/env python3
"""The shaders of attn.comp for `tv attn --kernel`, compiled as another program would do it: for Vulkan 1.3.

    uv run --no-project python tv/attn/kernel/build.py

`right` has no fault, `mask`, `no-barrier` and `last-rows` have one each, and `own-size` does not take its work-group
size from the constants. The modules are committed; tests/attn_foreign.rs runs them.
"""

import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent


def main() -> None:
    for name in ("right", "mask", "no-barrier", "last-rows", "own-size"):
        out = HERE / f"{name}.spv"
        macros = [] if name == "right" else [f"-D{name.upper().replace('-', '_')}"]
        glslc = ["glslc", "-fshader-stage=compute", "--target-env=vulkan1.3", "-O"]
        subprocess.run([*glslc, *macros, HERE / "attn.comp", "-o", out], check=True)
        subprocess.run(["spirv-val", "--target-env", "vulkan1.3", out], check=True)


if __name__ == "__main__":
    main()
