#!/usr/bin/env python3
"""Targeted single-pair case files used to fit the 780M adder (docs/FINDINGS-item2.md).

Writes to the given directory:
  r1.txt   fp32 accumulator, random single pairs (C plus one or two products at k = 0, 1)
  pos.txt  the r1 pairs moved to other K positions or swapped (derived from the first 2000 r1 lines)
  canc.txt fp32 accumulator, heavy cancellation: p0 ~ -C, optional small p1
  r16.txt  fp16 accumulator, random and cancelling single pairs
Run them with `probes --dev 780m cases=FILE`. The seeds reproduce byte for byte the files the
saved outputs came from; `cases_780m.sha256` holds their checksums.
"""
import random, struct, sys

def f16(x): return struct.unpack('<e', struct.pack('<e', x))[0]

def r1(path):
    random.seed(1)
    def f16e(e, m):  # m in [0,1024)
        return 2.0**e * (1 + m/1024)
    lines = []
    for n in range(60000):
        kind = n % 3
        ec = random.randint(-4, 3); mc = random.getrandbits(23) if random.random() < 0.5 else (random.getrandbits(6) << 17)
        sc = random.choice([1, -1])
        cbits = ((0 if sc > 0 else 1) << 31) | ((ec + 127) << 23) | mc
        if random.random() < 0.1: cbits = 0
        terms = []
        for pos in ([0] if kind == 0 else [0, 1]):
            ea = random.randint(-3, 2); eb = random.randint(-3, 2)
            ma = random.getrandbits(10) if random.random() < 0.7 else random.getrandbits(3) << 7
            mb = random.getrandbits(10) if random.random() < 0.5 else 0
            s = random.choice([1, -1])
            a = s * f16e(ea, ma); b = f16e(eb, mb)
            terms.append(f"{pos}:{a!r}:{b!r}")
        lines.append(f"f32 1 0x{cbits:08x} " + " ".join(terms))
    open(path, 'w').write("\n".join(lines) + "\n")

def pos(r1path, path):
    out = []
    for l in open(r1path).read().splitlines()[:2000]:
        w = l.split(); terms = w[3:]
        idx = [int(t.split(':')[0]) for t in terms]
        if idx == [0]:
            for j in (1, 6, 14, 15):
                out.append(' '.join(w[:3] + [f"{j}:" + terms[0].split(':', 1)[1]]))
        elif idx == [0, 1]:
            for (x, y) in ((14, 15), (6, 7), (1, 0)):
                out.append(' '.join(w[:3] + [f"{x}:" + terms[0].split(':', 1)[1], f"{y}:" + terms[1].split(':', 1)[1]]))
    open(path, 'w').write('\n'.join(out) + '\n')

def canc(path):
    random.seed(11)
    def rf16(lo, hi):
        while True:
            v = f16(random.uniform(lo, hi))
            if lo <= v < hi: return v
    out = []
    for n in range(24000):
        sc = random.choice([1, -1])
        a = rf16(1, 2); b = rf16(0.5, 1) * random.choice([1, 2])
        p = a * b
        c = p * (1 + random.uniform(-2**-random.randint(1, 22), 2**-random.randint(1, 22)))
        cb = struct.unpack('<I', struct.pack('<f', c))[0]
        if random.random() < 0.3: cb &= ~((1 << random.randint(0, 23)) - 1)
        if sc < 0: cb |= 0x80000000
        else: a = -a
        terms = [f"0:{a!r}:{b!r}"]
        if n % 2 == 1:
            e = random.randint(-30, 1)
            a1 = rf16(1, 2) * random.choice([1, -1]); b1 = f16(2.0**e) if e >= -24 else 2.0**-24
            if e < -24: a1 = f16(a1 * 2.0**(e + 24))
            if a1 != 0: terms.append(f"1:{a1!r}:{b1!r}")
        out.append(f"f32 1 0x{cb:08x} " + ' '.join(terms))
    open(path, 'w').write('\n'.join(out) + '\n')

def r16(path):
    random.seed(16)
    def rf(lo, hi):
        while True:
            v = f16(random.uniform(lo, hi))
            if lo <= abs(v) < hi: return v
    def h(x): return '0x%04x' % struct.unpack('<H', struct.pack('<e', x))[0]
    out = []
    for n in range(30000):
        kind = n % 3
        s = lambda: random.choice([1, -1])
        if kind == 0:
            c = f16(s() * rf(1, 2) * 2.0**random.randint(-8, 8))
            terms = []
            for i in range(random.choice([1, 2])):
                a = s() * rf(1, 2) * 2.0**random.randint(-6, 4); b = rf(1, 2) * 2.0**random.randint(-6, 4)
                terms.append(f"{i}:{f16(a)!r}:{f16(b)!r}")
        else:
            a = s() * rf(1, 2); b = rf(0.5, 2)
            p = a * b
            c = f16(-p * (1 + random.uniform(-2**-random.randint(1, 10), 2**-random.randint(1, 10))))
            if c == 0: c = f16(-p)
            terms = [f"0:{f16(a)!r}:{f16(b)!r}"]
            if kind == 2:
                e = random.randint(-24, 1)
                a1 = s() * rf(1, 2); b1 = f16(2.0**max(e, -14))
                if e < -14: a1 = f16(a1 * 2.0**(e + 14))
                if a1 != 0: terms.append(f"1:{a1!r}:{b1!r}")
        out.append(f"f16 1 {h(c)} " + ' '.join(terms))
    open(path, 'w').write('\n'.join(out) + '\n')

if __name__ == '__main__':
    d = sys.argv[1] if len(sys.argv) > 1 else '.'
    r1(f"{d}/r1.txt"); pos(f"{d}/r1.txt", f"{d}/pos.txt")
    canc(f"{d}/canc.txt"); r16(f"{d}/r16.txt")
