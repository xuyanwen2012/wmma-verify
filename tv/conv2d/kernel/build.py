#!/usr/bin/env python3
"""The shaders of conv2d.comp for `tv conv2d --kernel`, compiled as another program would do it: for Vulkan 1.3.

    uv run --no-project python tv/conv2d/kernel/build.py

`pw-*` and `more-*` have the interface for 1x1, `direct-*` the one for larger kernels. `right` sums in fp32, `half` in fp16, `border`
reads the input with a sampler, `image-size` uses the size of its image, the others have one fault each. The modules are committed; tests/conv2d.rs runs them.
"""

import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
KINDS = {
    "pw-right": [],
    "pw-half": ["SUM=float16_t"],
    "pw-block-order": ["BLOCK_ORDER"],
    "pw-no-barrier": ["NO_BARRIER"],
    "pw-sub-is-add": ["SUB_IS_ADD"],
    "pw-elements": ["ELEMENTS"],
    "pw-row-major": ["ROW_MAJOR"],
    "pw-counted": ["ELEMENTS", "COUNTED"],
    "more-right": ["MORE"],
    **{f"more-f{n}": ["MORE", f"FAULT={n}"] for n in range(1, 11)},
    "direct-right": ["DIRECT"],
    "direct-half": ["DIRECT", "SUM=float16_t"],
    "direct-no-padding": ["DIRECT", "NO_PADDING"],
    "direct-image-size": ["DIRECT", "IMAGE_SIZE"],
    "direct-border": ["DIRECT", "BORDER", "TEXEL=0.5"],
    "direct-border-corner": ["DIRECT", "BORDER", "TEXEL=0.0"],
    "direct-border-slice": ["DIRECT", "BORDER", "TEXEL=vec3(0.5, 0.5, 1.5)"],
}


def main() -> None:
    for name, macros in KINDS.items():
        out = HERE / f"{name}.spv"
        macros = [f"-D{macro}" for macro in (macros if any("SUM=" in m for m in macros) else [*macros, "SUM=float"])]
        subprocess.run(["glslc", "-fshader-stage=compute", "--target-env=vulkan1.3", "-O", *macros, HERE / "conv2d.comp", "-o", out], check=True)
        subprocess.run(["spirv-val", "--target-env", "vulkan1.3", out], check=True)


if __name__ == "__main__":
    main()
