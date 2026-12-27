#!/usr/bin/env python3
"""What the three subgroup numberings cost: uv run --no-project python tv/spec_timing_sgmap.py BEFORE_BINARY small|amd|xe2|large
BEFORE is a `tv` that runs one numbering. User CPU seconds and peak MiB with 1 thread, best of 3, the versions
in turn (small, amd, xe2); elapsed time with 8 threads (large, only when nothing else is measured)."""
import os, subprocess, sys, time

TV = os.path.dirname(os.path.abspath(__file__))
BEFORE, PART = sys.argv[1:]
ROWS = {'small': [('vAmd', 'strided32'), ('vXe2', 'strided32'), ('scalar', 'deepk64')], 'amd': [('vAmd', 'c128x28')], 'xe2': [('vXe2', 'c128x28')],
        'large': [('vAmd', 'c256x28'), ('vXe2', 'c256x28')]}[PART]
NEW = f'{TV}/target/release/tv'
RUNS = {'before': [BEFORE, 'spec'], 'one numbering': [NEW, 'spec', '--sgmap', 'linear'], 'default': [NEW, 'spec']}


def run(cmd, k, s, t):
    t0 = time.monotonic()
    p = subprocess.Popen([*cmd, '--threads', str(t), '--kernel', k, '--shapes', f'{TV}/variants/timing_shapes.txt', '--only', s], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    o = p.stdout.read()
    _, _, ru = os.wait4(p.pid, 0)
    assert 'total: 1 ACCEPT, 0 REJECT, 0 UNKNOWN' in o, o
    return ru.ru_utime, time.monotonic() - t0, ru.ru_maxrss / 1024


print(f'[{PART}] load average before the first run {os.getloadavg()[0]:.1f}')
for k, s in ROWS:
    n = 2 if PART == 'large' else 3
    r = {name: [] for name in RUNS}
    for _ in range(n):
        for name, cmd in RUNS.items():
            r[name].append(run(cmd, k, s, 8 if PART == 'large' else 1))
    for name, v in r.items():
        print(f'{k:<7} {s:<10} {name:<14} {min(x[0] for x in v):>7.2f} s CPU {min(x[1] for x in v):>7.2f} s elapsed {max(x[2] for x in v):>5.0f} MiB', flush=True)
