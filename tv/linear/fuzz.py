#!/usr/bin/env python3
"""Random single edits of the shipped SPIR-V against `tv linear`, with the edits of tv/spec_fuzz.py.

    uv run --no-project python tv/linear/fuzz.py SEED COUNT [OUT_FILE]

Edits that spirv-val refuses are drawn again. Each edited module runs on the cases of its shader
below; ACCEPT on all of them is listed one by one: such an edit is a correct shader on these layers
or a hole in the tool, and has to be explained.
"""

import collections
import random
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tv"))

import spec_fuzz

REF = ROOT / "ref/linear-e21d1ed1c7/build"
WORK = ROOT / ".scratch/linear_fuzz"
TV = ROOT / "tv/target/release/tv"
SHAPES = """\
a1 4w    129 128  96  32 texture3d -
a3 4w    250 128 192  96 texture3d -
a4 4w    128 256  96  32 texture3d -
f2 4w    257 256  96  32 texture3d - row=t256x128k32g18
b2 8da4w 256 128 256  64 buffer    int8
c1 8da4w 128 128 256 128 buffer    int8
c3 8da4w 256  64 512 256 buffer    int8
t2 8da4w 256 128 256  64 texture3d inherit
"""
CASES = {
    "linear_q4gsw_wmma_t128x128k32g24s32btf32c_texture3d_texture2d_half": "a1,a3,a4",
    "linear_q4gsw_wmma_t256x128k32g18s32btf32c_texture3d_texture2d_half": "f2",
    "linear_dq8ca_q4gsw_wmma_t128x64k32g22s32i_buffer_texture2d_half_zpint8": "b2,c1",
    "linear_dq8ca_q4gsw_wmma_t128x64k32g22s32i_texture3d_texture2d_half_zpinherit": "t2",
    "quantize_and_pack_4h4w_with_group_sums_o4w16_buffer_buffer_half_zpint8": "b2",
    "quantize_and_pack_4h4w_with_group_sums_o2w32_buffer_buffer_half_zpint8": "c1,c3",
    "pack_q4_linear_weight_texture2d": "a1,b2",
}


def one(seed):
    rng = random.Random(seed)
    name = rng.choice(list(CASES))
    head, ins = spec_fuzz.parse((REF / f"{name}.spv").read_bytes())
    p = WORK / f"{seed}.spv"
    for _ in range(200):
        m, what = spec_fuzz.mutate(rng, ins)
        p.write_bytes(spec_fuzz.dump(head, m))
        if subprocess.run(["spirv-val", "--target-env", "vulkan1.3", p], check=False, capture_output=True).returncode == 0:
            break
    else:
        return None
    cmd = [TV, "linear", "--threads", "1", "--shapes", WORK / "shapes.txt", "--only", CASES[name], "--replace", f"{name}={p}"]
    try:
        o = subprocess.run(cmd, check=False, capture_output=True, text=True, timeout=300)
    except subprocess.TimeoutExpired:
        return seed, name, what, "TIMEOUT", "", ""
    if o.returncode not in (0, 1, 3):
        return seed, name, what, "CRASH", "", o.stderr[-300:]
    kind = re.search(r"^    \[(\w+)\]", o.stdout, re.MULTILINE)
    why = next((x.strip() for x in o.stdout.splitlines() if x.startswith("    ")), "")
    return seed, name, what, {0: "ACCEPT", 1: "REJECT", 3: "UNKNOWN"}[o.returncode], kind.group(1) if kind else "", why


def main():
    s0, n = int(sys.argv[1]), int(sys.argv[2])
    WORK.mkdir(parents=True, exist_ok=True)
    (WORK / "shapes.txt").write_text(SHAPES)
    with ThreadPoolExecutor(4) as ex:
        rs = [r for r in ex.map(one, range(s0, s0 + n)) if r]
    c = collections.Counter((r[3], r[4]) for r in rs)
    t = f"seeds {s0}..{s0 + n - 1}\n" + "".join(f"{k[0]:<8} {k[1]:<11} {v}\n" for k, v in sorted(c.items())) + f"total {len(rs)}\n"
    for w in ("CRASH", "TIMEOUT", "ACCEPT", "UNKNOWN"):
        t += f"\n{w}:\n" + "".join(f"  {r[0]} {r[1][:62]}: {r[2]}{'  | ' + r[5][:200] if r[5] else ''}\n" for r in rs if r[3] == w)
    print(t)
    if len(sys.argv) > 3:
        Path(sys.argv[3]).write_text(t)


if __name__ == "__main__":
    main()
