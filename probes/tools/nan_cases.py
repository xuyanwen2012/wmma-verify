#!/usr/bin/env python3
"""NaN / infinity encoding cases (probe 7 follow-up for strict bit comparison).

Writes nan.txt to the given directory: C NaNs (payloads, signaling, negative), NaN products
(NaN in A or in B, payloads, NaN x 0, NaN x inf), invalid operations (inf x 0, inf - inf), and
their combinations in the same pair, in later pairs and across chained steps (index >= 16 is
in step 2), for the fp32 and the fp16 accumulator. Deterministic (no randomness).
"""
import sys

ONE, ZERO, INF, NINF = '0x3c00', '0x0000', '0x7c00', '0xfc00'
NAN16 = ['0x7e00', '0x7e55', '0x7c01', '0xfe00', '0xfd23']
CN = {'f32': ['0x7fc00000', '0x7fc12345', '0x7f800001', '0xffc00000', '0xffd54321', '0xff800003'],
      'f16': ['0x7e00', '0x7e55', '0x7c01', '0xfe00', '0xfd23']}
C1 = {'f32': '0x3f800000', 'f16': '0x3c00'}
CINF = {'f32': ('0x7f800000', '0xff800000'), 'f16': ('0x7c00', '0xfc00')}

def lines(acc):
    L = []
    c1 = C1[acc]; ci, cni = CINF[acc]
    def add(steps, c, *terms, note=''):
        L.append(f"{acc} {steps} {c} " + ' '.join(f"{k}:{a}:{b}" for k, a, b in terms) + (f"  # {note}" if note else ''))
    for c in CN[acc]:
        add(1, c, note='C NaN alone')
        add(1, c, (0, ONE, ONE), note='C NaN, finite product')
        add(1, c, (0, INF, ONE), note='C NaN, inf product')
        add(1, c, (0, INF, ZERO), note='C NaN, inf*0 same pair')
        add(1, c, (6, INF, ZERO), note='C NaN, inf*0 later pair')
        for n in NAN16[:2] + NAN16[3:4]:
            add(1, c, (0, n, ONE), note='C NaN, NaN product same pair')
            add(1, c, (6, n, ONE), note='C NaN, NaN product later pair')
    for n in NAN16:
        for k in (0, 1, 7, 15):
            add(1, c1, (k, n, ONE), note='NaN in A')
            add(1, c1, (k, ONE, n), note='NaN in B')
        add(1, c1, (0, n, ZERO), note='NaN x 0')
        add(1, c1, (0, n, INF), note='NaN x inf')
        add(1, c1, (0, INF, n), note='inf x NaN')
        add(1, c1, (0, n, n), note='NaN x NaN')
        add(1, c1, (0, n, ONE), (1, INF, ZERO), note='NaN product, inf*0 same pair')
        add(1, c1, (0, INF, ZERO), (1, n, ONE), note='inf*0, NaN product same pair')
        add(1, c1, (0, n, ONE), (6, INF, ZERO), note='NaN product, inf*0 later pair')
        add(1, c1, (0, INF, ZERO), (6, n, ONE), note='inf*0, NaN product later pair')
        add(1, ci, (0, n, ONE), note='C inf, NaN product')
        add(1, c1, (0, INF, ONE), (6, n, ONE), note='inf product, NaN later pair')
        add(1, c1, (0, n, ONE), (6, INF, ONE), note='NaN product, inf later pair')
        add(2, c1, (0, n, ONE), note='NaN product in step 1 only')
        add(2, c1, (16, n, ONE), note='NaN product in step 2 only')
    add(1, c1, (0, '0x7e00', ONE), (6, '0xfd23', ONE), note='two NaN products')
    add(1, c1, (0, INF, ZERO), note='inf*0')
    add(1, c1, (0, ZERO, NINF), note='0*-inf')
    add(1, c1, (0, INF, ONE), (1, NINF, ONE), note='inf - inf same pair')
    add(1, c1, (0, INF, ONE), (6, NINF, ONE), note='inf - inf different pairs')
    add(1, ci, (0, NINF, ONE), note='C inf, -inf product same pair')
    add(1, cni, (6, INF, ONE), note='C -inf, inf product later pair')
    add(1, ci, (0, INF, ZERO), note='C inf, inf*0')
    add(2, c1, (0, INF, ZERO), note='invalid in step 1 only')
    add(2, c1, (0, INF, ZERO), (16, '0x7e55', ONE), note='invalid in step 1, NaN product in step 2')
    add(2, c1, (0, '0x7e55', ONE), (16, INF, ZERO), note='NaN product in step 1, invalid in step 2')
    add(2, CN[acc][1], (16, '0x7e55', ONE), note='C NaN, NaN product in step 2')
    add(2, CN[acc][1], (16, INF, ZERO), note='C NaN, invalid in step 2')
    return L

if __name__ == '__main__':
    d = sys.argv[1] if len(sys.argv) > 1 else '.'
    open(f"{d}/nan.txt", 'w').write('\n'.join(lines('f32') + lines('f16')) + '\n')
