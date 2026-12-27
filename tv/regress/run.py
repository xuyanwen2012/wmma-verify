#!/usr/bin/env python3
"""The answers of a `tv` binary on cases.txt: uv run --no-project python tv/regress/run.py [TV_BINARY]
(tests/spec.rs checks them; this prints them, also for an older binary.)"""
import os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
REF = os.path.join(HERE, '../../ref/a6ac00794b/build')
tv = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, '../target/release/tv')
for l in open(f'{HERE}/cases.txt'):
    if l.strip() and l[0] != '#':
        n, c, p, s, g, want, _, *local = [x.strip() for x in l.split('|')]
        f = [int(x) for x in s.split(',')]
        k4 = (f[6] * f[7] * ((f[2] + 3) // 4) + 7) // 8 * 8
        conv = f'{REF}/conv2d_wmma_t32x64k32g21s32f32a_half.spv' if c == '-' else f'{HERE}/{c}.spv'
        pack = f'{REF}/pack_conv2d_wmma_weight_half.spv' if p == '-' else f'{HERE}/{p}.spv'
        o = subprocess.run([tv, 'spec', '--conv', conv, '--pack', pack, '--shape', s, '--groups', g, '--subgroup', '32', '--wg', '64',
                            '--packed-k4', str(k4), *(['--pack-local', local[0]] if local else [])], capture_output=True, text=True)
        code, o = o.returncode, o.stdout.splitlines() or ['none']
        why = f'the tool ended with exit code {code}' if o[0] == 'none' else o[1].strip()[:230] if len(o) > 1 else ''
        print(f'{n:<13} {o[0].split()[0]:<8}{why}')
