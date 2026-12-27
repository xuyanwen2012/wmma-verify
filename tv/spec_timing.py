#!/usr/bin/env python3
"""Time and peak memory of `tv spec`, one process per kernel, shape and thread count:
uv run --no-project python tv/spec_timing.py [OUT_FILE]
All subgroup numberings (the default), spirv-val included. With 1 thread: CPU time (user + system) of one run, four
runs side by side. After that with 8 threads: elapsed time, best of two, one run at a time.
"""
import os, re, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

TV = os.path.dirname(os.path.abspath(__file__))
SHAPES = f'{TV}/variants/timing_shapes.txt'
KERNELS = ['vAmd', 'vXe2', 'scalar']
# without cooperative matrices about 20 times the instructions: not on the larger shapes
SCALAR = ['strided32', 'deepk64', 'c64x56to256']


def run(k, s, t):
    t0 = time.monotonic()
    p = subprocess.Popen([f'{TV}/target/release/tv', 'spec', '--threads', str(t), '--kernel', k, '--shapes', SHAPES, '--only', s],
                         stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    out = p.stdout.read()
    err = p.stderr.read()
    _, st, ru = os.wait4(p.pid, 0)
    dt = time.monotonic() - t0
    m = re.search(r': (ACCEPT|REJECT|UNKNOWN)  \((\d+) of (\d+) work', out)
    i = re.search(r'([\d.]+) M instructions', err)
    return ru.ru_utime + ru.ru_stime if t == 1 else dt, ru.ru_maxrss / 1024, m.group(1), m.group(2), i.group(1)


cpu = next(l.split(':')[1].strip() for l in open('/proc/cpuinfo') if l.startswith('model name'))
out = [f'{cpu}, {os.cpu_count()} hardware threads, load average before the first run {os.getloadavg()[0]:.1f}; 1 thread: CPU time, one run, four side by side; 8 threads: elapsed time, best of two, one at a time',
       f'{"kernel":<11} {"shape":<12} {"verdict":<8} {"groups":>6} {"M instr":>8} | {"1 thr CPU s":>11} {"MiB":>6} | {"8 threads s":>11} {"MiB":>6}']
shapes = [l.split()[0] for l in open(SHAPES) if l.strip() and l[0] != '#']
jobs = [(k, s) for s in shapes for k in KERNELS if k != 'scalar' or s in SCALAR]
with ThreadPoolExecutor(4) as ex:
    one = list(ex.map(lambda j: run(*j, 1), jobs))
for (k, s), a in zip(jobs, one):
    r = [run(k, s, 8) for _ in range(2)]
    b = min(r)
    assert a[2] == b[2]
    out.append(f'{k:<11} {s:<12} {a[2]:<8} {a[3]:>6} {a[4]:>8} | {a[0]:>11.2f} {a[1]:>6.0f} | {b[0]:>11.2f} {max(x[1] for x in r):>6.0f}')
    print(out[-1], flush=True)
out += ['', 'shapes (inW inH C_in W_out H_out C_out K_h K_w stride_w stride_h pad_w pad_h dil_w dil_h):']
out += ['  ' + ' '.join(l.split('#')[0].split()[:1] + l.split()[2:16]) for l in open(SHAPES) if l.strip() and l[0] != '#']
if len(sys.argv) > 1:
    open(sys.argv[1], 'w').write('\n'.join(out) + '\n')
