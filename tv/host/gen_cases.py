"""Writes the convolutions of item 12 for the host harness.

  uv run --no-project python tv/host/gen_cases.py rows|full|shapes|tiles|tall|clamp > CASES

rows: the 208 rows of 780m_fp16_rows.txt with the variant the table names. A row with more than
MAX_MACS multiplications is replaced by a smaller convolution (name ends in _small) for which the
host's formulas have the same remainders: C_in and C_out modulo twice the tile, the number of
output pixels modulo the M tile and the kernel taps that read the input; kernel, stride, padding and
dilation unchanged. check_rows.py compares them with the table.
full: the same rows, none replaced: for the parameters only, too large for `tv spec`.
shapes: for every variant all 56 epilogues (bias, activation, residual, scale), each on one of the
shapes below, which hold the limits of the tiles.
tiles: the im2col route with a gathered matrix of more than 16 MiB, which the host gathers and
multiplies in several tiles of output rows (Conv2dGemm.cpp:1093-1096), the last one smaller. The
two shapes are large; build.sh makes a harness with a smaller budget for the others.
tall: six shapes per variant with three or more M tiles, for a harness run with HOST_MAX_Y=2: the
work groups then go on in z, as they do past 65535 tiles on the device.
clamp: the bounds of a clamp: reversed (_rev), equal (_eq) and ordered (_ord)
for the first shape of every variant and for row 16 of the table as it is; _near are bounds that are
reversed, but equal once rounded to f16, for a kernel with an fp16 and one with an fp32 epilogue.
"""
import itertools
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
ref = root / 'ref/conv2d-pw-a96a98195d'
MAX_MACS = 100_000_000

rows = []
for line in (ref / '780m_fp16_rows.txt').read_text().splitlines():
    if line[:1].isdigit():
        f = [x.strip() for x in line.split(',')]
        rows.append(([int(x) for x in f[:12]], re.sub('^conv2d_pw_coopmat_|_half$', '', f[12])))
assert len(rows) == 208
# most rows first; the three _wr variants before the others, the im2col ones last
count = {}
for _, v in rows:
    count[v] = count.get(v, 0) + 1
variants = sorted(count, key=lambda v: ('_i2c' in v, not v.endswith('_wr'), -count[v], v))

# a, b and alpha are not exact in f16: the kernels get them rounded and not rounded
ACT = [('none', 0, 0), ('relu', 0, 0), ('clamp', -0.1, 0.7), ('leaky', 0.1, 0)]
# the host refuses a scale without a residual (Conv2dPW.cpp, check in the node)
epilogues = [(b, a, r, s) for a, r, s, b in itertools.product(ACT, ('none', 'add', 'sub', 'mul'), (0, 1), (1, 0)) if r != 'none' or not s]


def emit(name, v, f, e):
    b, (act, lo, hi), res, scale = e
    print(name, v, *f, b, act, lo, hi, res, 0.3 if res in ('add', 'sub') else 1, scale)


def out(n, k, s, p, d):
    return (n + 2 * p - d * (k - 1) - 1) // s + 1


def size(f):
    return out(f[10], f[2], f[4], f[6], f[8]), out(f[11], f[3], f[5], f[7], f[9])


def macs(f):
    h, w = size(f)
    return h * w * f[0] * f[1] * f[2] * f[3]


def tiles(v):
    m, n = map(int, re.search(r'_t(\d+)x(\d+)_', v).groups())
    return m, n, 16 if v.startswith('nvidia') else 32


def live(f):
    """Kernel rows and columns that read the input for some output: the host packs only these."""
    return [sum(any(0 <= o * f[4 + a] - f[6 + a] + t * f[8 + a] < f[10 + a] for o in range(x)) for t in range(f[2 + a])) for a, x in enumerate(size(f))]


def smaller(f, v):
    m, n, k = tiles(v)
    g = list(f)
    # two to four K steps and N tiles: twice the tile plus the remainder modulo twice the tile
    g[0] = f[0] if f[0] <= 4 * k else 2 * k + f[0] % (2 * k)
    g[1] = f[1] if f[1] <= 4 * n else 2 * n + f[1] % (2 * n)
    h, w = size(f)
    taps = live(f)
    best = None
    for dh in range(h):
        for dw in range(w):
            a, b = h - dh, w - dw
            fits = a * b % m == h * w % m and (a * b > m or (a, b) == (h, w)) and f[10] - dh * f[4] > 0 and f[11] - dw * f[5] > 0
            if fits and (best is None or a * b < best[0]) and live(f[:10] + [f[10] - dh * f[4], f[11] - dw * f[5]]) == taps:
                best = (a * b, dh, dw)
    g[10], g[11] = f[10] - best[1] * f[4], f[11] - best[2] * f[5]
    return g


def do_rows(limit=MAX_MACS):
    for i, (f, v) in enumerate(rows):
        big = macs(f) > limit
        g = smaller(f, v) if big else f
        if big:
            print('#', *f, 'replaced')
        emit(f'row{i}' + ('_small' if big else ''), v, g, epilogues[(i * 23 + 13) % 56])


def shapes(v):
    m, n, k = tiles(v)
    outs = [n + 6, 1, n, 2 * n - 3, n + n // 2, n + n // 2 + 1, n // 2 - 1, 2 * n + 9]
    # output sizes around the M tile: one tile, one more pixel, a tail, half a tile
    sizes = {16: [(4, 4), (1, 17), (5, 7), (3, 11), (2, 1)], 32: [(4, 8), (3, 11), (7, 9), (13, 5), (1, 2)],
             64: [(8, 8), (5, 13), (9, 11), (13, 5), (1, 3)], 96: [(8, 12), (97, 1), (11, 13), (10, 11), (2, 3)],
             128: [(8, 16), (3, 43), (13, 15), (11, 12), (3, 5)]}[m]
    if '_dg' not in v and '_i2c' not in v:
        ins = [1, k - 1, k + 5, 2 * k, 2 * k + 17, 3 * k + 2, k, 4 * k + 9, 7] if '_mk' in v else [k, 2 * k, 3 * k, 5 * k]
        for i in range(len(ins) * len(outs) * len(sizes)):
            h, w = sizes[i % 5]
            yield ins[i % len(ins)], outs[(i + i // 8) % 8], 1, 1, 1, 1, 0, 0, 1, 1, h, w
        return
    # k_h k_w s_h s_w p_h p_w d_h d_w
    if '_i2c' in v:
        # with C_in: the gathered K (taps that read the input, times C_in padded to 4) has to be a
        # multiple of the K tile, for sk2 of four steps. Kernels with taps that never read the
        # input take the gather conv2d_im2col_sub. The route takes no 1x1 kernel.
        geo = [(3, 1, 1, 1, 1, 0, 1, 1, 61), (3, 3, 1, 1, 1, 1, 1, 1, 32), (3, 3, 2, 2, 0, 0, 1, 1, 64), (2, 2, 2, 1, 1, 0, 1, 2, 30),
               (1, 4, 1, 1, 0, 3, 1, 1, 37), (2, 4, 1, 2, 1, 1, 2, 1, 15), (3, 3, 1, 1, 12, 12, 12, 12, 128), (5, 5, 1, 1, 2, 2, 1, 1, 61),
               (3, 3, 1, 1, 4, 4, 4, 4, 127), (7, 7, 2, 2, 3, 3, 1, 1, 32), (2, 3, 1, 2, 1, 0, 3, 1, 29), (3, 3, 1, 1, 3, 4, 1, 1, 62),
               (3, 2, 3, 1, 0, 2, 1, 2, 31)]
        ins = [None]
    else:
        # all of the table's, then unequal axes, padding past the kernel
        geo = [(1, 1, 1, 1, 0, 0, 1, 1), (3, 3, 1, 1, 1, 1, 1, 1), (3, 3, 2, 2, 0, 0, 1, 1), (7, 1, 1, 1, 3, 0, 1, 1),
               (1, 7, 1, 1, 0, 3, 1, 1), (3, 3, 2, 2, 1, 1, 1, 1), (1, 3, 1, 1, 0, 1, 1, 1), (3, 1, 1, 1, 1, 0, 1, 1),
               (3, 3, 1, 1, 0, 0, 1, 1), (1, 1, 2, 2, 0, 0, 1, 1), (3, 3, 1, 1, 2, 2, 2, 2), (5, 5, 1, 1, 2, 2, 1, 1),
               (3, 3, 1, 1, 12, 12, 12, 12), (3, 3, 1, 1, 4, 4, 4, 4), (2, 3, 1, 2, 1, 0, 3, 1), (3, 2, 3, 1, 0, 2, 1, 2),
               (3, 3, 1, 1, 3, 4, 1, 1), (7, 7, 2, 2, 3, 3, 1, 1), (2, 2, 1, 1, 0, 0, 1, 1), (1, 1, 1, 1, 1, 2, 1, 1), (4, 1, 2, 1, 1, 0, 2, 1)]
        ins = [k, 2 * k, 3 * k] if '_tu' in v else [8, 24, 40, 64, 72] if '_ti' in v else [3 * k + 1, 4 * k, 5 * k + 3, 4 * k + 17] if 'sk2' in v else [3, k + 1, 5, 2 * k, 17, k, 1, 3 * k - 2, 2 * k + 9]
    for i in range(len(geo) * len(ins) * len(outs) * len(sizes)):
        kh, kw, sh, sw, ph, pw, dh, dw, *c = geo[i % len(geo)]
        h, w = sizes[(i + i // 5) % 5]
        # the input that gives h x w, where there is one, plus a rest the stride skips
        ih = (h - 1) * sh + 1 + dh * (kh - 1) - 2 * ph + (i // 3) % sh
        iw = (w - 1) * sw + 1 + dw * (kw - 1) - 2 * pw + (i // 5) % sw
        c = c[0] if c else ins[(i + i // 9) % len(ins)]
        f = [c, outs[(i + i // 8) % 8], kh, kw, sh, sw, ph, pw, dh, dw, max(ih, 1), max(iw, 1)]
        if min(size(f)) <= 0:
            continue
        # the host takes no convolution without output or without a tap that reads the input, and
        # on the im2col route none with a single output pixel
        taps = live(f)
        gathered = taps[0] * taps[1] * -(-c // 4) * 4
        if min(taps) > 0 and ('_i2c' not in v or size(f) != (1, 1) and gathered % k == 0 and gathered >= 4 * k):
            yield f


def do_shapes():
    for v in variants:
        for i, f in zip(range(56), shapes(v)):
            emit(f's{i}', v, f, epilogues[(i * 23 + 13) % 56])


def do_tiles():
    # c_in c_out k_h k_w s_h s_w p_h p_w d_h d_w in_h in_w; rows per tile: 59 of 61, and 1820 of
    # 1900 with one kernel column that reads the input
    shapes = [(253, 6, 3, 3, 1, 1, 1, 1, 1, 1, 61, 61), (512, 4, 3, 3, 1, 1, 1, 4, 1, 4, 1900, 3)]
    for v in variants[-2:]:
        for i, f in enumerate(shapes):
            emit(f'b{i}', v, f, epilogues[(i * 23 + 13) % 56])


def do_tall():
    for v in variants[:-2]:  # not the two im2col ones: the gather's limit keeps the multiply out of z
        for i, f in zip(range(6), itertools.islice(shapes(v), 0, None, 7)):
            f = list(f)
            f[10] += -(-2 * tiles(v)[0] // size(f)[1]) * f[4]
            emit(f't{i}', v, f, epilogues[(i * 23 + 13) % 56])


def do_clamp():
    bounds = [('rev', 1, 0), ('eq', 0.5, 0.5), ('ord', 0, 1)]
    near = [('near', 1.00001, 1)]
    f, v = rows[16]
    for what, lo, hi in bounds + near:
        emit(f'row16_{what}', v, f, (0, ('clamp', lo, hi), 'none', 0))
    for v in variants:
        for what, lo, hi in bounds + near * (v == 'amd_t32x64_f32_alc_af_sd'):
            emit(f's0_{what}', v, next(shapes(v)), (1, ('clamp', lo, hi), 'none', 0))


print(f'# written by tv/host/gen_cases.py {sys.argv[1]}')
{'rows': do_rows, 'full': lambda: do_rows(float('inf')), 'shapes': do_shapes, 'tiles': do_tiles, 'tall': do_tall, 'clamp': do_clamp}[sys.argv[1]]()
