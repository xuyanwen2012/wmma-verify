"""Compares the cases that stand for the table rows with the table itself (item 12):

  uv run --no-project python tv/host/check_rows.py [CASES] > OUT

CASES is tv/host/rows.txt unless given. Shares nothing with gen_cases.py: the rows are read from
ref/.../780m_fp16_rows.txt, the tile of a variant from the table in Conv2dPW.cpp, not from its name.
Exit status 1 if a case differs in anything but size, or in a remainder.
"""
import re
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
ref = here.parents[1] / 'ref/conv2d-pw-a96a98195d'
FIELDS = ['c_in', 'c_out', 'k_h', 'k_w', 's_h', 's_w', 'p_h', 'p_w', 'd_h', 'd_w', 'in_h', 'in_w']
LIMIT = 100_000_000

# {name, mma_m, mma_n, mma_k, tile_m, tile_n, tile_k, ...}
tile = {}
for m in re.finditer(r'\{"(conv2d_pw_coopmat_\w+)",\s*([\d,\s]+)', (ref / 'Conv2dPW.cpp').read_text()):
    tile[m[1]] = [int(x) for x in m[2].replace(',', ' ').split()][3:6]
table = []
for line in (ref / '780m_fp16_rows.txt').read_text().splitlines():
    if line[:1].isdigit():
        *numbers, kernel = [x.strip() for x in line.split(',')][:13]
        table.append((dict(zip(FIELDS, map(int, numbers), strict=True)), kernel))
cases = []
for line in Path(sys.argv[1] if len(sys.argv) > 1 else here / 'rows.txt').read_text().splitlines():
    if not line.startswith('#'):
        name, variant, *rest = line.split()
        cases.append((name, f'conv2d_pw_coopmat_{variant}_half', dict(zip(FIELDS, map(int, rest[:12]), strict=True))))


def axis(r, a):
    """Output length along one axis and the number of taps that read the input somewhere."""
    n, k, s, p, d = (r[f'{x}_{a}'] for x in ('in', 'k', 's', 'p', 'd'))
    length = (n + 2 * p - d * (k - 1) - 1) // s + 1
    # tap t reads position o * s - p + t * d for output o
    live = sum(any(0 <= o * s - p + t * d < n for o in range(length)) for t in range(k))
    return length, live


def facts(r, kernel):
    m, n, k = tile[kernel]
    (h, live_h), (w, live_w) = axis(r, 'h'), axis(r, 'w')
    taps = live_h * live_w
    return h * w * r['c_in'] * r['c_out'] * r['k_h'] * r['k_w'], {
        'output pixels modulo M': h * w % m,
        'C_out modulo 2N': r['c_out'] % (2 * n),
        'C_in modulo 2K': r['c_in'] % (2 * k),
        'live taps': (live_h, live_w),
        'K (live taps times C_in rounded up to 4) modulo 2K': taps * -(-r['c_in'] // 4) * 4 % (2 * k),
        'more than one M tile': h * w > m,
        'more than one N tile': r['c_out'] > n,
        'more than one K tile': taps * r['c_in'] > k,
    }


bad = []
wrong = {}
replaced = same = 0
if len(cases) != len(table):
    bad.append(f'{len(cases)} cases for {len(table)} rows')
for i, ((row, kernel), (name, used, case)) in enumerate(zip(table, cases)):
    size, want = facts(row, kernel)
    small, got = facts(case, used)
    if used != kernel or name != f'row{i}' + ('_small' if size > LIMIT else ''):
        bad.append(f'row {i}: {name} {used}')
    if size <= LIMIT:
        same += 1
        if case != row:
            bad.append(f'row {i}: not replaced, but different')
        continue
    replaced += 1
    if small > LIMIT:
        bad.append(f'row {i}: {small} multiplications')
    if any(case[x] != row[x] for x in FIELDS[2:10]):
        bad.append(f'row {i}: another kernel, stride, padding or dilation')
    for what, x in want.items():
        wrong.setdefault(what, [])
        if got[what] != x:
            wrong[what].append(i)
            bad.append(f'row {i} {kernel}: {what} is {x} in the table, {got[what]} in the case (C {row["c_in"]}->{row["c_out"]}, C {case["c_in"]}->{case["c_out"]})')
print(f'{len(table)} table rows: {same} used as they are, {replaced} replaced')
for what, rows in wrong.items():
    print(f'{what}: the same in {replaced - len(rows)} of {replaced} replacements')
print(*bad, sep='\n', end='\n' if bad else '')
print(f'{len(bad)} differences')
sys.exit(bool(bad))
