#!/usr/bin/env python3
"""Tie item 4's device digests to the ISA item 9 interprets.

usage: check_kmatch_dump.py KMATCH_STDERR KMATCH_TXT SAVED_ITEM4_KMATCH_TXT ISADUMP_CASES_TXT ISADUMP_ISA_DIR 'COMMAND'

KMATCH_STDERR is the RADV_DEBUG=shaders dump of a `probes kmatch` run (kernel.rs): for each of
the 56 cases, `run_conv` runs twice, and each run creates the pack pipeline, then the conv
pipeline, so the dump holds 4 `disasm:` sections per case, in case order (cut as extract.py
cuts them). Checks, and prints:
  - every pack section equals the isadump ISA of case pack-8x8 (kernel.rs uses local size 8x8);
  - both conv sections of case i equal the isadump ISA of case k<i>;
  - the device digest of every case in KMATCH_TXT equals the one in the saved item-4 output.
Exit status 1 if any check fails.
"""
import hashlib, re, sys

dump, kmatch_txt, saved_txt, cases_txt, isa_dir, cmd = sys.argv[1:7]
raw = open(dump, 'rb').read()
lines = raw.decode('utf-8', 'replace').split('\n')
secs, sec = [], None
for l in lines:
    if sec is None:
        if l == 'disasm:':
            sec = [l]
    elif l.strip() == '':
        secs.append(''.join(x + '\n' for x in sec))
        sec = None
    else:
        sec.append(l)
assert sec is None
want = {}
for l in open(cases_txt):
    if l.startswith('#'):
        continue
    c = [x.strip() for x in l.split('|')]
    want[c[0]] = c[6]

def digests(path):
    d = {}
    for l in open(path):
        m = re.match(r'\s*(\d+) \| (\S+) \|.*\| ([0-9a-f]{16}) \| \d+ \| (det|NONDET) \|', l)
        if m:
            d[int(m.group(1))] = (m.group(2), m.group(3))
    return d

dev, saved = digests(kmatch_txt), digests(saved_txt)
print(f'# check_kmatch_dump.py: the ISA of the pipelines of a kmatch run, and its device digests')
print(f'# $ {cmd}')
print(f'# raw dump (stderr): {len(lines) - 1} lines, sha256 {hashlib.sha256(raw).hexdigest()}')
print(f'# disasm sections: {len(secs)} (expected 4 per case: pack, conv, pack, conv)')
bad = 0
n = len(dev)
if len(secs) != 4 * n or n != 56 or len(saved) != 56:
    print(f'FAIL: {len(secs)} sections, {n} device digests, {len(saved)} saved digests')
    sys.exit(1)
for i in range(n):
    h = [hashlib.sha256(s.encode()).hexdigest() for s in secs[4 * i:4 * i + 4]]
    ok_pack = h[0] == want['pack-8x8'] and h[2] == want['pack-8x8']
    ok_conv = h[1] == want[f'k{i:02}'] and h[3] == want[f'k{i:02}']
    ok_dig = dev[i] == saved[i]
    bad += (not ok_pack) + (not ok_conv) + (not ok_dig)
    print(f'k{i:02} | {dev[i][0]} | conv ISA {h[1][:16]} {h[3][:16]} {"= isadump" if ok_conv else "!= isadump " + want[f"k{i:02}"][:16]} | '
          f'pack ISA {"= isadump pack-8x8" if ok_pack else "DIFFERS"} | device digest {dev[i][1]} '
          f'{"= saved item-4 digest" if ok_dig else "!= saved " + saved[i][1]}')
print(f'# failures: {bad}')
sys.exit(1 if bad else 0)
