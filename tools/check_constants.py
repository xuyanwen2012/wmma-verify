#!/usr/bin/env python3
"""Check that the tile constants in lean/WmmaVerify/Variant.lean match conv2d_wmma.yaml and the
C++ variant table (Conv2dWmmaFamily.cpp) of the frozen reference copy. Usage:
  tools/check_constants.py ref/a6ac00794b
Needs PyYAML and `lake` on PATH (run from the repository root)."""
import json, re, subprocess, sys, yaml

ref = sys.argv[1]
FIELDS = ["mmaM", "mmaN", "mmaK", "tileM", "tileN", "tileK", "sgX", "sgY", "sgSize", "fragLayout", "tapUniform"]
YAML_KEYS = ["MMA_M", "MMA_N", "MMA_K", "WG_TILE_M", "WG_TILE_N", "WG_TILE_K", "SG_GRID_X", "SG_GRID_Y",
             "SUBGROUP_SIZE", "FRAG_LAYOUT", "TAP_UNIFORM"]

def norm(x):
    return int(x) if not isinstance(x, bool) and str(x) not in ("true", "false") else str(x).lower() == "true"

y = yaml.safe_load(open(f"{ref}/conv2d_wmma.yaml"))["conv2d_wmma"]
defaults = y["parameter_names_with_default_values"]
from_yaml = {}
for var in y["shader_variants"]:
    p = {**defaults, **var}
    from_yaml[var["NAME"]] = [norm(p[k]) for k in YAML_KEYS]

cpp = open(f"{ref}/Conv2dWmmaFamily.cpp").read()
names = dict(re.findall(r'constexpr const char\* (\w+) = "(\w+)";', cpp))
from_cpp = {}
for sym, rest in re.findall(r"\{(kSg\w+),\s*([^}]*)\}", cpp):
    from_cpp[names[sym]] = [norm(t.strip()) for t in rest.split(",")]

prog = ('import WmmaVerify\nopen Wmma\n#eval IO.println (String.intercalate "\\n" (variants.map fun v => '
        'toString [v.mmaM, v.mmaN, v.mmaK, v.tileM, v.tileN, v.tileK, v.sgX, v.sgY, v.sgSize, '
        '(if v.fragLayout then 1 else 0), (if v.tapUniform then 1 else 0)]))\n')
out = subprocess.run(["lake", "env", "lean", "--stdin"], input=prog, text=True, capture_output=True, cwd="lean")
if out.returncode != 0:
    sys.exit(out.stderr)
lean_rows = [json.loads(l) for l in out.stdout.split("\n") if l.startswith("[")]
lean_names = ["conv2d_wmma_t32x64k32g21s32f32a", "conv2d_wmma_t32x64k32g21s32f32au",
              "conv2d_wmma_t32x64k16g42s16m8flf32au"]  # order of `variants` in Variant.lean
from_lean = {n: [bool(x) if i >= 9 else x for i, x in enumerate(r)] for n, r in zip(lean_names, lean_rows)}

ok = set(from_yaml) == set(from_cpp) == set(from_lean)
for n in sorted(from_yaml):
    same = from_yaml.get(n) == from_cpp.get(n) == from_lean.get(n)
    ok &= same
    print(("OK  " if same else "BAD ") + n, from_yaml.get(n), from_cpp.get(n), from_lean.get(n))
sys.exit(0 if ok else 1)
