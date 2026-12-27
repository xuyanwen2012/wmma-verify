"""Writes helpers.cpp from helpers.in.cpp and the ExecuTorch checkout, or checks that it is unchanged.

  uv run --no-project python tv/host/make_helpers.py CHECKOUT [--check]

CHECKOUT is backends/vulkan/runtime of the tree the modules were built from. Each line
`// @copy FILE FIRST-LAST` of helpers.in.cpp is followed in helpers.cpp by those lines, unchanged.
With --check nothing is written: helpers.cpp and the files under copied/ are compared, and the exit
code is 1 if one differs. The checkout is not needed to build or run the harness.
"""
import re
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
src = Path(sys.argv[1])
out = []
for line in (here / 'helpers.in.cpp').read_text().splitlines():
    out.append(line)
    if m := re.match(r'\s*// @copy (\S+) (\d+)-(\d+)$', line):
        lines = (src / m[1]).read_text().splitlines()
        out += lines[int(m[2]) - 1 : int(m[3])] + ['// @end']
text = '\n'.join(out) + '\n'
if '--check' not in sys.argv:
    (here / 'helpers.cpp').write_text(text)
    sys.exit()
bad = [] if (here / 'helpers.cpp').read_text() == text else ['helpers.cpp']
root = here / 'copied/executorch/backends/vulkan/runtime'
files = [f for f in root.rglob('*') if f.is_file()]
bad += [str(f.relative_to(root)) for f in files if f.read_bytes() != (src / f.relative_to(root)).read_bytes()]
print(f'{len(files)} copied files and helpers.cpp compared; different: {bad or "none"}')
sys.exit(bool(bad))
