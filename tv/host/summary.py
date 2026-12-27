"""One line per variant from the saved results of item 12:

  uv run --no-project python tv/host/summary.py RESULTS_DIR > RESULTS_DIR/variants.txt
"""
import re
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
out = Path(sys.argv[1])
LINE = re.compile(r'^(\S+) (\w+) C (\d+)->(\d+) K (\d+)x(\d+) stride (\d+),(\d+) pad (\d+),(\d+) dil (\d+),(\d+) in \d+x\d+ out (\d+)x(\d+) bias (\d) '
                  r'act (\w+) res (\w+) scale (\d): (\w+) .*?(\d+) lanes compared', re.MULTILINE)
order = []
data = {}
for f in ('rows_0', 'rows_1', 'shapes_0', 'shapes_1', 'tall', 'tiles', 'small_tiles', 'wr_columns', 'shapes_interleaved'):
    for m in LINE.finditer((out / f'{f}.txt').read_text()):
        data.setdefault(m[1], []).append((f.split('_')[0] if f != 'shapes_interleaved' else 'interleaved', m[2], [int(x) for x in m.groups()[2:15]], m.groups()[14:18], m[19], int(m[20])))
for line in (here / 'shapes.txt').read_text().splitlines():
    v = line.split()[1]
    if line.startswith('s0 '):
        order.append(v)
print('variant | table rows as they are / made smaller | shapes | tall | row tiles, 16 MiB budget / small budget | other mappings | ACCEPT / REJECT / UNKNOWN | lanes compared | covered')
total = [0, 0, 0]
for v in order:
    m, n = map(int, re.search(r'_t(\d+)x(\d+)_', v).groups())
    k = 16 if v.startswith('nvidia') else 32
    r = data[v]
    kinds = [x[0] for x in r]
    small = sum(x[0] == 'rows' and x[1].endswith('_small') for x in r)
    verdict = [sum(x[4] == w for x in r) for w in ('ACCEPT', 'REJECT', 'UNKNOWN')]
    total = [a + b for a, b in zip(total, verdict)]
    s = [x[2] for x in r]
    has = {
        'k x k': any(x[2] * x[3] > 1 for x in s),
        '1x1': any(x[2] * x[3] == 1 for x in s),
        'stride': any(x[4] * x[5] > 1 for x in s),
        'padding': any(x[6] + x[7] > 0 for x in s),
        'dilation': any(x[8] * x[9] > 1 for x in s),
        'M tail': any(x[10] * x[11] % m for x in s),
        'N tail': any(x[1] % n for x in s),
        'N%4': any(x[1] % 4 for x in s),
        'C_in%K': any(x[0] % k for x in s),
        'C_in%4': any(x[0] % 4 for x in s),
        'bias 0/1': len({x[2][12] for x in r}) == 2,
    }
    epilogues = len({x[3] for x in r})
    print(f'{v} | {kinds.count("rows") - small} / {small} | {kinds.count("shapes")} | {kinds.count("tall")} | {kinds.count("tiles")} / {kinds.count("small")} | {kinds.count("wr") + kinds.count("interleaved")} | '
          f'{" / ".join(map(str, verdict))} | {sum(x[5] for x in r)} | {epilogues} epilogues; ' + ', '.join(k for k, x in has.items() if x)
          + '; not: ' + (', '.join(k for k, x in has.items() if not x) or 'none'))
print(f'total: {total[0]} ACCEPT, {total[1]} REJECT, {total[2]} UNKNOWN')
