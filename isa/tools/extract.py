#!/usr/bin/env python3
"""Cut the RADV_DEBUG=shaders dump of `probes isadump` into one disassembly per case.

usage: extract.py DUMP OUTDIR 'COMMAND' [MESA_VERSION_LINE]

DUMP is the stderr of the run (the driver's shader dump with the @@ISA9 BEGIN / END markers that
`probes isadump` prints around each pipeline creation). For each case, the `disasm:` section of
the compute shader (from the line `disasm:` to the first empty line, as item 2's
`probes/tools/isa_extract.py` cuts it) is taken verbatim. Each distinct disassembly is written
once to OUTDIR/isa/<sha256[:16]>.s (sha256 over the section's bytes, `disasm:` line included,
each line ending in a newline); OUTDIR/cases.txt lists case -> SPIR-V file and sha256 -> spec
constants -> ISA sha256, and OUTDIR/README-dump.txt records the command, the raw dump's size and
sha256, and the counts. A case with no or more than one `disasm:` section is an error.
"""
import hashlib, os, re, sys

dump, outdir, cmd = sys.argv[1:4]
raw = open(dump, 'rb').read()
lines = raw.decode('utf-8', 'replace').split('\n')
cases = []  # (name, header, [section lines])
cur = None
sec = None
for l in lines:
    if l.startswith('@@ISA9 BEGIN '):
        assert cur is None, l
        hdr = l[len('@@ISA9 BEGIN '):]
        cur = (hdr.split()[0], hdr, [])
        continue
    if l.startswith('@@ISA9 END '):
        assert cur is not None and l.split()[2] == cur[0], l
        assert sec is None, f'{cur[0]}: unterminated disasm section'
        cases.append(cur)
        cur = None
        continue
    if cur is None:
        continue
    if sec is None:
        if l == 'disasm:':
            sec = [l]
    elif l.strip() == '':
        cur[2].append(sec)
        sec = None
    else:
        sec.append(l)
assert cur is None

os.makedirs(os.path.join(outdir, 'isa'), exist_ok=True)
rows = []
shas = {}
for name, hdr, secs in cases:
    if len(secs) != 1:
        sys.exit(f'{name}: {len(secs)} disasm sections')
    text = ''.join(x + '\n' for x in secs[0])
    h = hashlib.sha256(text.encode()).hexdigest()
    if h not in shas:
        shas[h] = []
        with open(os.path.join(outdir, 'isa', h[:16] + '.s'), 'w') as f:
            f.write(text)
    shas[h].append(name)
    m = re.match(r'(\S+) (\S+) sha256 (\S+) spec (\[[^\]]*\]) push (\d+) req_sg (\d+) full_subgroups (\S+)', hdr)
    assert m, hdr
    rows.append((name, m.group(2), m.group(3), m.group(4), m.group(6), m.group(7), h))

with open(os.path.join(outdir, 'cases.txt'), 'w') as f:
    f.write('# case | SPIR-V file | SPIR-V sha256 (checked against ref/a6ac00794b/build/README.md by probes) | '
            'spec constants ids 0.. | required subgroup size (0: none) | full subgroups | ISA sha256 (isa/<first 16>.s)\n')
    for r in rows:
        f.write(' | '.join(r) + '\n')
with open(os.path.join(outdir, 'README-dump.txt'), 'w') as f:
    f.write(f'# extracted by isa/tools/extract.py from the run below\n# $ {cmd}\n')
    f.write(f'# raw dump (stderr): {len(lines) - 1} lines, {len(raw)} bytes, sha256 {hashlib.sha256(raw).hexdigest()}\n')
    if len(sys.argv) > 4:
        f.write(f'# {sys.argv[4]}\n')
    f.write(f'# cases: {len(rows)}; distinct ISAs: {len(shas)}\n')
    for h, ns in sorted(shas.items(), key=lambda kv: rows.index(next(r for r in rows if r[6] == kv[0]))):
        nlines = sum(1 for _ in open(os.path.join(outdir, 'isa', h[:16] + '.s')))
        f.write(f'{h[:16]} ({nlines} lines): {" ".join(ns)}\n')
print(f'{len(rows)} cases, {len(shas)} distinct ISAs')
