"""The cooperative loads and stores of SPIR-V modules: storage class, pointee, matrix, layout and stride.

Usage: uv run --no-project python tv/host/coop_accesses.py OUT FILE...
Reads the output of spirv-dis. VUID-RuntimeSpirv-OpCooperativeMatrixLoadKHR-08986 asks for pointers and strides
that are multiples of min(16 bytes, size of a row (layout 0) or column (layout 1)).
"""

import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

LAYOUTS = {'0': 'row-major', '1': 'column-major'}


def accesses(file):
    text = subprocess.run(['spirv-dis', '--raw-id', file], check=True, capture_output=True, text=True).stdout
    made = {m[1]: m[2].split() for line in text.splitlines() if (m := re.match(r'\s*(%\w+) = (.*)', line))}
    for line in text.splitlines():
        w = line.split()
        if 'OpCooperativeMatrixLoadKHR' in w:
            kind, matrix, pointer, layout, stride = 'load', *w[3:7]
        elif w[:1] == ['OpCooperativeMatrixStoreKHR']:
            kind, matrix, pointer, layout, stride = 'store', made[w[2]][1], w[1], w[3], w[4]
        else:
            continue
        _, storage, pointee = made[made[pointer][1]]
        t, n = made[pointee], 1
        if t[0] == 'OpTypeVector':
            t, n = made[t[1]], int(t[2])
        size = int(t[1]) // 8 * n
        _, comp, _, rows, cols, _ = made[matrix]
        width, rows, cols, layout, stride = int(made[comp][1]), *(int(made[x][2]) for x in (rows, cols)), made[layout][2], int(made[stride][2])
        need = min(16, (cols if layout == '0' else rows) * width // 8)
        yield f'{kind} {storage}, pointee {t[0][6:].lower()}{t[1]} x {n} ({size} bytes), f{width} {rows}x{cols} {LAYOUTS[layout]}, stride {stride} = {stride * size} bytes, needs multiples of {need}'


out, files = sys.argv[1], sys.argv[2:]
found = Counter(x for f in files for x in accesses(f))
lines = [f'{len(files)} modules, {found.total()} cooperative loads and stores'] + [f'{n:4} {x}' for x, n in sorted(found.items())]
Path(out).write_text('\n'.join(lines) + '\n')
print(lines[0])
