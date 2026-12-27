#!/usr/bin/env python3
"""Extract the probe 9 ISA record from a driver shader dump (the stderr of `probes ... isa`).

usage: isa_extract.py radv|anv DUMP ISA_TXT 'COMMAND' > p9_isa.txt

DUMP is the stderr of the run (RADV_DEBUG=shaders or INTEL_DEBUG=cs), ISA_TXT the probe's own
isa.txt (results and validation line), COMMAND the logged invocation. `probes isa` builds and
dispatches four pipelines in this order: fp32 acc steps=1, fp32 steps=4, fp16 steps=1, fp16
steps=4. The output lists, per pipeline, the number of matrix instructions, then the full
native-code section of each pipeline.
"""
import hashlib, re, sys

drv, dump, isa_txt, cmd = sys.argv[1:5]
raw = open(dump, 'rb').read()
lines = raw.decode('utf-8', 'replace').splitlines()
start = re.compile(r'^disasm:' if drv == 'radv' else r'^Native code for ')
mma = re.compile(r'\bv_wmma_\w+' if drv == 'radv' else r'\bdpas\.\d+x\d+')
secs, cur = [], None
for l in lines:
    if cur is None:
        if start.match(l): cur = [l]
    elif l.strip() == '':
        secs.append(cur); cur = None
    else:
        cur.append(l)
if cur: secs.append(cur)
names = ['fp32 acc, steps=1', 'fp32 acc, steps=4', 'fp16 acc, steps=1', 'fp16 acc, steps=4']
want = [1, 4, 1, 4]
print(f'# probe 9 (ISA), extracted by probes/tools/isa_extract.py {drv} from the run below')
print(f'# $ {cmd}')
print(f'# raw dump (stderr): {len(lines)} lines, sha256 {hashlib.sha256(raw).hexdigest()}')
for l in open(isa_txt).read().splitlines():
    if l.startswith('# validation') or l.startswith('# dispatches') or l.startswith('# setup') or re.match(r'^fp(32|16) steps=', l):
        print(f'# isa.txt: {l}')
print(f'# native-code sections found: {len(secs)} (expected 4)')
ok = len(secs) == 4
for i, s in enumerate(secs):
    found = [m.group(0) for l in s for m in [mma.search(l)] if m]
    kinds = sorted(set(found))
    name = names[i] if i < 4 else f'extra section {i}'
    exp = want[i] if i < 4 else None
    good = exp is not None and len(found) == exp
    ok &= good
    # the accumulator type of the matrix instruction must match the pipeline
    if drv == 'radv' and i < 4:
        t = 'v_wmma_f32_16x16x16_f16' if i < 2 else 'v_wmma_f16_16x16x16_f16'
        good2 = kinds == [t]; ok &= good2
    elif i < 4:
        # dpas destination and accumulator (src0) types: f for fp32, hf for fp16
        t = 'f' if i < 2 else 'hf'
        ty = [m.groups() for l in s for m in [re.search(r'dpas\.\d+x\d+ \(\d+\)\s+r\d+:(\w+)\s+r\d+:(\w+)', l)] if m]
        good2 = len(ty) == len(found) and all(x == (t, t) for x in ty); ok &= good2
        kinds = kinds + [f'dst/acc type {sorted(set(ty))}']
    else:
        good2 = True
    # chaining: each matrix instruction's accumulator operand is the previous one's destination
    rx = r'v_wmma_\w+\s+(v\[\d+:\d+\]),\s*\S+,\s*\S+,\s*(v\[\d+:\d+\])' if drv == 'radv' else r'dpas\.\d+x\d+ \(\d+\)\s+(r\d+):\w+\s+(r\d+):\w+'
    da = [m.groups() for l in s for m in [re.search(rx, l)] if m]
    chained = len(da) == len(found) and all(da[j][1] == da[j - 1][0] for j in range(1, len(da)))
    ok &= chained
    regs = ' '.join(f'{d}<-{c}' for d, c in da)
    print(f'# {name}: {len(found)} matrix instructions {kinds} (expected {exp}) {"ok" if good and good2 else "UNEXPECTED"}; '
          f'dst<-acc {regs}: {"each accumulator is the previous destination" if chained else "NOT CHAINED"}')
print(f'# summary: {"one matrix instruction per coopMatMulAdd step in every pipeline" if ok else "UNEXPECTED, see above"}')
for i, s in enumerate(secs):
    print()
    print(f'## {names[i] if i < 4 else f"extra section {i}"}')
    print('\n'.join(s))
