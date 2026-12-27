"""A second look at the parameters in a jobs file: every number is computed again here, from the
formulas read in the C++ sources (file:line in the comments), and compared with the harness.

  uv run --no-project python tv/host/second_look.py JOBS...

This is a transcription by hand. It shares no code with the harness, which runs the C++ itself.
G is Conv2dGemm.cpp, P is Conv2dPW.cpp, I is Conv2dIm2Col.cpp, H is Conv2d.h, C is Conv2d.cpp (copied in helpers.cpp).
Also compared: the shared memory the host counts with what each module declares.
"""
import os
import re
import struct
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
ref = root / 'ref/conv2d-pw-a96a98195d'
MAX_Y = int(os.environ.get('HOST_MAX_Y', '65535'))  # maxComputeWorkGroupCount[1] of the 780M, or as given to the harness
BUDGET = int(os.environ.get('HOST_BUDGET', str(16 * 1024 * 1024)))  # G:44, or as given to host_tiles


def up(a, b):
    return -(-a // b)


def align(a, b):
    return up(a, b) * b


# P:123-662, the variant table
table = {}
for m in re.finditer(r'\{"conv2d_pw_coopmat_(\w+)_half",([^{}]*)\}', (ref / 'Conv2dPW.cpp').read_text()):
    a = [x.strip() for x in m[2].split(',')]
    table[m[1]] = dict(zip(['mma_m', 'mma_n', 'mma_k', 'tile_m', 'tile_n', 'tile_k', 'gx', 'gy', 'sg'], map(int, a[:9])),
                       f32=a[9] == 'true', opt=set(a[11].split(' | ')) if len(a) > 11 else set(), slices=int(a[12].rstrip('u')) if len(a) > 12 else 1)


def f32(x):
    return struct.unpack('<I', struct.pack('<f', x))[0]


def f16(x):
    return struct.unpack('<e', struct.pack('<e', x))[0]


def live(n_in, n_out, k, s, p, d):
    """G:72-91, by definition: taps that some output position reads inside the input."""
    t = [t for t in range(k) if any(0 <= o * s - p + t * d < n_in for o in range(n_out))]
    return (t[0], t[-1] - t[0] + 1) if t else (0, 0)


def shared(v):
    """P:1004-1032"""
    a = v['tile_m'] * (v['tile_k'] // 8 + 1)
    b = v['tile_n'] * (v['tile_k'] // 8 + 1) if 'kTransposedB' in v['opt'] else v['tile_k'] * (v['tile_n'] // 8 + 1)
    if 'kWeightsDirect' in v['opt']:
        return 2 * a * 16
    acc, blocks = 4 if v['f32'] else 2, v['tile_m'] // v['gy'] // v['mma_m']
    g = max(g for g in (1, 2, 4, 8) if blocks % g == 0 and (g == 1 or v['gy'] * 16 * g * v['tile_n'] * acc <= 32768))
    return max((2 * a + 2 * b) * 16, v['gy'] * 16 * g * v['tile_n'] * acc)


declared = {}


def declares(name):
    """Bytes of the Workgroup variables of a module."""
    if name not in declared:
        t = subprocess.run(['spirv-dis', '--raw-id', ref / f'build/conv2d_pw_coopmat_{name}_half.spv'], capture_output=True, text=True, check=True).stdout
        d = dict(re.findall(r'^\s*(%\w+) = (.*)$', t, re.MULTILINE))

        def size(i):
            w = d[i].split()
            return {'OpTypeInt': lambda: int(w[1]) // 8, 'OpTypeFloat': lambda: int(w[1]) // 8, 'OpTypeVector': lambda: size(w[1]) * int(w[2]),
                    'OpTypeArray': lambda: size(w[1]) * int(d[w[2]].split()[2])}[w[0]]()

        declared[name] = sum(size(d[x.split()[1]].split()[2]) for x in d.values() if x.startswith('OpVariable') and x.endswith(' Workgroup'))
    return declared[name]


def expect(name, conv, e):
    v = table[name]
    ci, co, kh, kw, sh, sw, ph, pw, dh, dw, ih, iw, oh, ow = conv
    assert (oh, ow) == ((ih + 2 * ph - dh * (kh - 1) - 1) // sh + 1, (iw + 2 * pw - dw * (kw - 1) - 1) // sw + 1)
    has = v['opt'].__contains__
    n4, k = up(co, 4), v['slices']
    want = {'shared': shared(v), 'subgroup': v['sg'], 'tensors': {}, 'live': None}
    # H:221-228
    n = 4 * n4
    tail = up((align(n, v['tile_n']) - n) * 16, 4 * n) if has('kWeightsDirect') and co % v['tile_n'] else 0
    # P:1080-1091: both slices of every pixel, in rows of 4 N4 entries
    scratch = up(oh * ow * k * (2 if v['f32'] else 1), 4) if k > 1 else 0
    kind = 'padk_wr' if has('kWeightsDirect') else 'padk_bt' if has('kTransposedB') else 'padk'
    m_tiles = up(oh * ow, v['tile_m'])
    if has('kDirect'):
        (i0, lh), (j0, lw) = live(ih, oh, kh, sh, ph, dh), live(iw, ow, kw, sw, pw, dw)
        if (i0, lh, j0, lw) != (0, kh, 0, kw):
            want['live'] = (i0, lh, j0, lw)
        rows = align(lh * lw * align(ci, 4), v['tile_k']) // 4  # G:1409-1410
        geometry = [sh, sw, ph - i0 * dh, pw - j0 * dw]  # G:1680-1684
        gather = [ci, lh, lw, dh, dw]  # G:1691-1695
        pack = (f'pack_conv2d_gemm_weight_{kind}', [co, lh * lw * align(ci, 4), ci, align(ci, 4), lh, lw, rows, 0])
        assert not has('kTapUniform') or ci % v['tile_k'] == 0  # G:1535
        assert not has('kTapItem') or ci % 8 == 0  # G:1541
    elif has('kIm2col'):
        (i0, lh), (j0, lw) = live(ih, oh, kh, sh, ph, dh), live(iw, ow, kw, sw, pw, dw)
        partial = (i0, lh, j0, lw) != (0, kh, 0, kw)  # G:1056
        if partial:
            want['live'] = (i0, lh, j0, lw)
        rows = lh * lw * up(ci, 4)
        assert 4 * rows % v['tile_k'] == 0 and rows <= 8192 and oh * ow > 1  # G:925, G:712 (one chunk), G:862
        geometry, gather = [0, 0, 0, 0], []  # G:518, the first row tile
        pack = ('pack_conv2d_gemm_weight', [co, 4 * rows, ci, align(ci, 4), lh, lw, 0, 0])
        tile = min(max(BUDGET // (ow * 4 * rows * 2), 1), oh)  # G:1090-1095
        # I:210-241: sizes and strides, the padded channels, first row, rows, K / 4, then the live taps
        want['tile'] = tile
        want['gathers'] = [('conv2d_im2col' + ('_sub' if partial else '') + '_texture3d_half',
                            [up(rows, 16), up(tile * ow, 4), 1], [16, 4, 1],  # I:62, I:106
                            [kh, kw, sh, sw, ph, pw, dh, dw, align(ci, 4), first, tile, rows] + ([i0, j0, lw, 0] if partial else []),
                            [], [[iw, ih, ci, 1]]) for first in range(0, oh, tile)]
    else:
        assert (kh, kw, sh, sw, ph, pw) == (1, 1, 1, 1, 0, 0) and oh * ow > 1  # P:1239-1254
        assert has('kMaskedK') or ci % v['tile_k'] == 0  # P:1287-1295
        rows = up(ci, 4)
        geometry, gather = [1, 1, 0, 0], []
        if has('kTransposedB'):  # P:2069-2083
            rows = align(rows, v['tile_k'] // 4)
            pack = (f'pack_conv2d_gemm_weight_{kind}', [co, align(ci, 4), ci, align(ci, 4), 1, 1, rows, 0])
        else:  # P:1605-1654
            pack = ('pack_fp_linear_weight', [co, ci, 1, 1])
    want['weight'] = (rows + scratch + tail) * n4 * 16
    if 'padk' in pack[0]:  # G:53-65, G:277: 4 x 16 invocations, rows go on in z
        y = min(up(rows, 16), MAX_Y)
        want['pack'] = (pack[0] + '_buffer_half_half', [up(n4, 4), y, up(rows, 16 * y)], [4, 16, 1], pack[1])
    else:  # the grid is N4 x rows, the local size create_lwg's
        want['pack'] = (pack[0] + '_buffer_half_half', [n4, rows, 1], None, pack[1])
    act, a, b, res, alpha, scale = e
    par = {'none': (0, 0), 'relu': (0, 0), 'clamp': (a, b), 'leaky': (a, b)}[act] + (alpha,)
    params = [f32(f16(x)) for x in par] + [f32(x) for x in par]  # C:61-75, P:1683-1692, G:1685-1688
    ops = [int(act != 'none'), {'none': 0, 'clamp': 0, 'relu': 20, 'leaky': 15}[act], int(res != 'none'), scale, {'none': 0, 'add': 0, 'sub': 1, 'mul': 2}[res]]
    spec = [1] + ops + gather + ([] if gather or has('kIm2col') else [0])  # C:77-88, P:1694-1699
    # a row tile multiplies its own pixels only (G:547-551)
    per_tile = [ow * min(want['tile'], oh - first) for first in range(0, oh, want['tile'])] if has('kIm2col') else [oh * ow]
    m_tiles = up(per_tile[0], v['tile_m'])
    y = min(m_tiles, MAX_Y)  # P:1034-1050
    want['groups'] = [up(co, v['tile_n']) * k, y, up(m_tiles, y)]
    want['local'] = [v['gx'] * v['gy'] * v['sg'], 1, 1]
    want['push'], want['spec'] = [x & 0xFFFFFFFF for x in geometry] + params, spec
    want['later'] = [([up(co, v['tile_n']) * k, up(m, v['tile_m']), 1], [i * want.get('tile', 0), 0, 0, 0] + params) for i, m in enumerate(per_tile)][1:]
    if k > 1:
        want['merge'] = ('conv2d_pw_coopmat_sk' + ('n' if gather else str(k)) + '_merge_f16_half', [up(oh * ow * n4, 64), 1, 1], [64, 1, 1],
                         ([k, rows, 0, 0] if gather else [0, 0, 0, 0]) + params, [1] + ops)  # G:589-672
    in_ubo = ([ow, want['tile'], 4 * rows, 1] if has('kIm2col') else [iw, ih, ci, 1])
    want['ubo'] = [in_ubo, [ow, oh, co, 1]]
    # the images: C / 4 rounded up texels deep, bias and scale align_up(C_out, 8) / 4 wide
    want['images'] = {'out': [ow, oh, n4], 'in': [iw, ih, up(ci, 4)], 'bias_packed': [align(co, 8) // 4, 1, 1],
                      'residual': [ow, oh, n4], 'scale_packed': [align(co, 8) // 4, 1, 1]}
    if has('kIm2col'):
        want['images']['gathered'] = [ow, want['tile'], rows]  # G:1177
    return want


def parse(text):
    for block in text.split('\njob ')[0:]:
        yield block.removeprefix('job ')


def node(words):
    d, key = {'name': words[0], 'ubo': []}, None
    it = iter(words[1:])
    for w in it:
        if w in ('groups', 'local', 'bind', 'push', 'spec'):
            key = w
            d[key] = []
        elif w == 'ubo':
            next(it)
            d['ubo'].append([int(next(it)) for _ in range(4)])
        else:
            d[key].append(w if key == 'bind' else int(w))
    return d


# activation and residual parameters are not in the jobs file as numbers: from the case files
cases = {}
for f in ('rows', 'full', 'shapes', 'tiles', 'tall', 'clamp'):
    for line in (root / f'tv/host/{f}.txt').read_text().splitlines():
        if not line.startswith('#'):
            w = line.split()
            cases[w[0], w[1]] = (w[15], float(w[16]), float(w[17]), w[18], float(w[19]), int(w[20])), int(w[14])

jobs = checked = 0
largest = (0, '')
bad = []


def eq(what, a, b):
    global checked
    checked += 1
    if a != b:
        bad.append(f'{variant} {name}: {what}: harness {a}, second look {b}')


for path in sys.argv[1:]:
    for block in parse(Path(path).read_text().strip()):
        lines = [x.split() for x in block.splitlines()]
        name, variant = lines[0]
        got = {x[0]: x[1:] for x in lines if x[0] in ('conv', 'shared', 'subgroup', 'live')}
        tensors = {x[1]: [int(y) for y in x[3:]] for x in lines if x[0] == 'tensor'}
        packs = {n['bind'][0].split(':')[0]: n for n in (node(x[1:]) for x in lines if x[0] == 'prepack')}
        nodes = [n for n in (node(x[1:]) for x in lines if x[0] == 'node') if n['groups'] != [0, 0, 0]]
        e, bias = cases[name, variant]
        w = expect(variant, [int(x) for x in got['conv']], e)
        jobs += 1

        eq('shared bytes', int(got['shared'][0]), w['shared'])
        eq('subgroup size', int(got['subgroup'][0]), w['subgroup'])
        eq('live taps', tuple(map(int, got['live'])) if 'live' in got else None, w['live'])
        gathers = [n for n in nodes if n['name'].startswith('conv2d_im2col')]
        eq('gathers', [(n['name'], n['groups'], n['local'], n['push'], n['spec'], n['ubo']) for n in gathers], w.get('gathers', []))
        order = ['g' if n in gathers else 'm' for n in nodes]
        nodes = [n for n in nodes if n not in gathers]
        main = nodes[0]
        later, nodes = nodes[1:1 + len(w['later'])], [main] + nodes[1 + len(w['later']):]
        eq('order', order, (['g', 'm'] * len(gathers) if gathers else ['m']) + ['m'] * ('merge' in w))
        eq('later row tiles', [(n['groups'], n['push']) for n in later], w['later'])
        for n in later:
            eq('the rest of a later row tile', [n[x] for x in ('name', 'local', 'spec', 'ubo', 'bind')], [main[x] for x in ('name', 'local', 'spec', 'ubo', 'bind')])
        eq('kernel', main['name'], f'conv2d_pw_coopmat_{variant}_half')
        for key in ('groups', 'local', 'push', 'spec', 'ubo'):
            eq(key, main[key], w[key])
        weight, access = main['bind'][2].split(':')
        eq('weight access', access, 'rw' if table[variant]['slices'] > 1 else 'r')
        eq('weight buffer', tensors[weight], [w['weight']])
        largest = max(largest, (2 * tensors[weight][0], f'{variant} {name}'))
        p = packs[weight]
        kernel, groups, local, push = w['pack']
        if local is None:
            groups = [up(g, x) for g, x in zip(groups, p['local'])]
        else:
            eq('pack local', p['local'], local)
        eq('pack', (p['name'], p['groups'], p['push']), (kernel, groups, push))
        eq('dispatches', len(nodes), 2 if 'merge' in w else 1)
        if 'merge' in w:
            m = nodes[1]
            eq('merge', (m['name'], m['groups'], m['local'], m['push'], m['spec']), w['merge'])
            eq('merge weight', m['bind'][2], weight + ':r')
        names = [x.split(':')[0] for x in main['bind']]
        for n in gathers:
            eq('bindings of the gather', n['bind'], [names[1] + ':w', 'in:r'])
            eq('extent of the gathered image', tensors[names[1]], w['images']['gathered'])
        gathered = names[1] if '_i2c' in variant else 'in'
        eq('bindings', names, ['out', gathered, weight, 'bias_packed' if bias else 'zeros_packed', 'residual' if e[3] != 'none' else 'in',
                               'scale_packed' if e[5] else ('bias_packed' if bias else 'zeros_packed')])
        for x in names:
            if x in w['images'] or x == 'zeros_packed':
                eq(f'extent of {x}', tensors[x], w['images']['bias_packed' if x == 'zeros_packed' else x])

print(f'{jobs} jobs, {checked} values compared, {len(bad)} different')
for b in bad[:20]:
    print(b)
print(f'largest packed weight, with the tail rows: {largest[0]} bytes ({largest[1]}); maxStorageBufferRange of the 780M: 4294967295')
diff = 0
names = sorted({v for _, v in cases})
for v in names:
    if shared(table[v]) != declares(v):
        diff += 1
        print(f'{v}: the host counts {shared(table[v])} bytes of shared memory, the module declares {declares(v)}')
print(f'shared memory of {len(names)} modules compared with shared_bytes, {diff} different; largest {max(declared.values())} bytes')
for v in names:
    first = (ref / f'build/conv2d_pw_coopmat_{v}_half.glsl').read_text().splitlines()[0]
    if first != f'// REQUIRED_SUBGROUP_SIZE = {table[v]["sg"]}':
        print(f'{v}: subgroup size {table[v]["sg"]} in the table, module: {first}')
        diff += 1
sys.exit(bool(bad) or diff > 0)
