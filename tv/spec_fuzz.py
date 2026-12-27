#!/usr/bin/env python3
"""Random single edits of the shipped SPIR-V and of three modules of tv/variants against `tv spec` (item 10):
uv run --no-project python tv/spec_fuzz.py SEED COUNT [OUT_FILE]

An edit: another operand of the same type, two operands swapped, a sibling opcode, a constant
changed, or a store / barrier / image write removed. Edits spirv-val rejects are drawn again. Every
edit runs on the shapes in SHAPES, and on all of tv/variants/shapes.txt when it gets ACCEPT there.
Edits with ACCEPT on all of them are listed one by one: each is
either equivalent on these shapes or a hole in the tool, and has to be explained.
"""
import collections, os, random, re, struct, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

TV = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TV)
WORK = os.path.join(ROOT, '.scratch/spec-fuzz')
REF = os.path.join(ROOT, 'ref/a6ac00794b/build')
KERN = {
    'vAmd': ('conv2d_wmma_t32x64k32g21s32f32a_half', '64 32 32 64 32 0'),
    'vAmdU': ('conv2d_wmma_t32x64k32g21s32f32au_half', '64 32 32 64 32 1'),
    'vXe2': ('conv2d_wmma_t32x64k16g42s16m8flf32au_half', '128 16 32 64 16 1'),
    'single_amd': ('single_amd', '64 32 32 64 32 0'),
    'splitk': ('splitk', '64 32 32 64 32 0'),
    'scalar': ('scalar', '64 32 16 16 4 0'),
}
PACK = 'pack_conv2d_wmma_weight_half'


def path(f):
    d = REF if 'conv2d' in f else os.path.join(TV, 'variants')
    return f'{d}/{f}.spv'


SHAPES = 'strided32,thin,manytaps,leaky,clampmul,strided'
SIB = [(128, 130), (129, 131, 133), (132, 128, 134), (134, 137), (172, 174, 176, 178), (173, 175, 177, 179), (170, 171), (166, 167),
       (199, 197, 198), (194, 195, 196), (184, 186, 188, 190)]
SIB = {o: [x for x in g if x != o] for g in SIB for o in g}
# operand order does not matter: swaps of these are not drawn
COMMUTE = {128, 129, 132, 133, 166, 167, 164, 165, 170, 171, 197, 198, 199, 180, 182}


def parse(b):
    w = list(struct.unpack(f'<{len(b) // 4}I', b))
    out, i = [], 5
    while i < len(w):
        n = w[i] >> 16
        out.append([w[i] & 0xffff] + w[i + 1:i + n])
        i += n
    return w[:5], out


def dump(h, ins):
    w = list(h)
    for i in ins:
        w += [len(i) << 16 | i[0]] + i[1:]
    return struct.pack(f'<{len(w)}I', *w)


# instructions with a result type in word 1 and only ids as operands (from word 3)
VALUE = set(range(109, 135)) | {12} | set(range(164, 192)) | set(range(194, 206)) | {79, 80, 65, 4457, 4456, 4458}


def mutate(rng, ins):
    ins = [list(i) for i in ins]
    ty = {i[2]: i[1] for i in ins if i[0] in VALUE | {43, 41, 42, 44, 50, 52, 61, 55, 57, 245, 81}}
    start = next(k for k, i in enumerate(ins) if i[0] == 54)
    body = [k for k in range(start, len(ins))]
    pool = collections.defaultdict(list)
    for r, t in ty.items():
        pool[t].append(r)
    for _ in range(10000):
        kind = rng.choice(['operand', 'operand', 'operand', 'swap', 'sibling', 'constant', 'remove'])
        if kind == 'constant':
            k = rng.choice([k for k, i in enumerate(ins) if i[0] == 43 and len(i) == 4])
            old = ins[k][3]
            ins[k][3] = rng.choice([old + 1, max(old, 1) - 1, old * 2, 0]) & 0xffffffff
            if ins[k][3] != old:
                return ins, f'constant %{ins[k][2]}: {old} -> {ins[k][3]}'
            continue
        k = rng.choice(body)
        i = ins[k]
        if kind == 'remove' and i[0] in (62, 99, 224, 225, 4458):
            ins[k] = [1]
            return ins, f'removed instruction {k} (opcode {i[0]}, operands {i[1:]})'
        if kind == 'sibling' and i[0] in SIB:
            o = i[0]
            i[0] = rng.choice(SIB[o])
            return ins, f'instruction {k} %{i[2]}: opcode {o} -> {i[0]}'
        idx = [x for x in range(3, len(i)) if i[x] in ty] if i[0] in VALUE else [2] if i[0] == 62 and i[2] in ty else [1] if i[0] == 250 else []
        if i[0] in (12, 79):
            idx = [x for x in idx if x > 4] if i[0] == 12 else [x for x in idx if x < 5]
        if kind == 'swap' and len(idx) >= 2:
            a, b = rng.sample(idx, 2)
            if i[a] != i[b] and i[0] not in COMMUTE and not (i[0] == 12 and i[4] in (37, 40, 38, 41, 39, 42)):
                i[a], i[b] = i[b], i[a]
                return ins, f'instruction {k} (opcode {i[0]}, %{i[2]}): operands {a} and {b} swapped'
        if kind == 'operand' and idx:
            a = rng.choice(idx)
            c = [r for r in pool[ty.get(i[a])] if r != i[a]]
            if c:
                o, i[a] = i[a], rng.choice(c)
                return ins, f'instruction {k} (opcode {i[0]}, %{i[2] if i[0] in VALUE else 0}): operand {a} %{o} -> %{i[a]}'
    raise RuntimeError('no edit found')


def one(seed):
    rng = random.Random(seed)
    v = rng.choice(['vAmd', 'vAmdU', 'vXe2', 'pack', 'single_amd', 'splitk', 'scalar'])
    f, geo = KERN['vAmd'] if v == 'pack' else KERN[v]
    src = path(PACK if v == 'pack' else f)
    h, ins = parse(open(src, 'rb').read())
    p = f'{WORK}/{seed}.spv'
    for _ in range(200):
        m, what = mutate(rng, ins)
        open(p, 'wb').write(dump(h, m))
        if subprocess.run(['spirv-val', '--target-env', 'vulkan1.3', p], capture_output=True).returncode == 0:
            break
    else:
        return None
    conv, pack = (path(f), p) if v == 'pack' else (p, path(PACK))
    open(f'{WORK}/{seed}.kernel', 'w').write(f'{v} {conv} {pack} {geo}\n')
    cmd = [f'{TV}/target/release/tv', 'spec', '--threads', '2', '--kernels', f'{WORK}/{seed}.kernel', '--shapes', f'{TV}/variants/shapes.txt']
    try:
        o = subprocess.run(cmd + ['--only', SHAPES], capture_output=True, text=True, timeout=60)
        if o.returncode == 0:  # accepted: the whole shape set
            o = subprocess.run(cmd, capture_output=True, text=True, timeout=400)
    except subprocess.TimeoutExpired:
        return seed, v, what, 'TIMEOUT', '', ''
    if o.returncode not in (0, 1, 3):
        return seed, v, what, 'CRASH', '', o.stderr[-300:]
    word = {0: 'ACCEPT', 1: 'REJECT', 3: 'UNKNOWN'}[o.returncode]
    kind = re.search(r'^    \[(\w+)\]', o.stdout, re.M)
    why = next((l.strip() for l in o.stdout.splitlines() if l.startswith('    ')), '')
    return seed, v, what, word, kind.group(1) if kind else '', why


def main():
    s0, n = int(sys.argv[1]), int(sys.argv[2])
    os.makedirs(WORK, exist_ok=True)
    with ThreadPoolExecutor(6) as ex:
        rs = [r for r in ex.map(one, range(s0, s0 + n)) if r]
    c = collections.Counter((r[3], r[4]) for r in rs)
    t = f'seeds {s0}..{s0 + n - 1}, shapes {SHAPES}\n' + ''.join(f'{k[0]:<8} {k[1]:<11} {v}\n' for k, v in sorted(c.items()))
    t += f'total {len(rs)}\n'
    for w in ('CRASH', 'TIMEOUT', 'ACCEPT', 'UNKNOWN'):
        t += f'\n{w}:\n' + ''.join(f'  {r[0]} {r[1]}: {r[2]}{"  | " + r[5][:200] if r[5] else ""}\n' for r in rs if r[3] == w)
    print(t)
    if len(sys.argv) > 3:
        open(sys.argv[3], 'w').write(t)


if __name__ == '__main__':
    main()
