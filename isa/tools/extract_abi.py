#!/usr/bin/env python3
"""Save the driver facts the ISA interpreter relies on, per case, from the RADV_DEBUG=shaders dump.

usage: extract_abi.py DUMP > abi.txt

For each case between the @@ISA9 BEGIN/END markers of `probes isadump`, prints verbatim:
the NIR header lines workgroup_size, api/max/min_subgroup_size, shared_size, uniforms; every
distinct NIR `load_scalar_arg_amd` / `load_vector_arg_amd` (the argument index `base` and the
value's bit size x components); every `@barrier` NIR line; and the ACO `p_startpgm` line after
register allocation (which SGPR/VGPR each argument arrives in, in argument order).
"""
import re, sys

lines = open(sys.argv[1], 'rb').read().decode('utf-8', 'replace').split('\n')
cur = None
for l in lines:
    if l.startswith('@@ISA9 BEGIN '):
        cur = {'hdr': l[len('@@ISA9 BEGIN '):], 'nir': [], 'args': [], 'bar': [], 'start': [], 'after_ra': False}
        continue
    if cur is None:
        continue
    if l.startswith('@@ISA9 END '):
        print('== ' + cur['hdr'])
        for x in cur['nir']:
            print('  ' + x)
        for x in sorted(set(cur['args']), key=lambda s: int(re.search(r'base=(\d+)', s).group(1))):
            print('  arg ' + x)
        for x in cur['bar']:
            print('  nir ' + x)
        assert len(cur['start']) == 1, cur['hdr']
        print('  aco ' + cur['start'][0])
        cur = None
        continue
    s = l.strip()
    if re.match(r'^(workgroup_size|api_subgroup_size|max_subgroup_size|min_subgroup_size|shared_size|uniforms):', s):
        if s not in cur['nir']:
            cur['nir'].append(s)
    m = re.search(r'(\d+(?:x\d+)?)\s+%\d+ = @(load_(?:scalar|vector)_arg_amd \(base=\d+[^)]*\))', s)
    if m:
        cur['args'].append(m.group(2) + ' ' + m.group(1))
    if '@barrier (' in s and s not in cur['bar']:
        cur['bar'].append(s)
    if s == 'After RA:':
        cur['after_ra'] = True
    if cur['after_ra'] and s.endswith('= p_startpgm'):
        cur['start'].append(s)
        cur['after_ra'] = False
