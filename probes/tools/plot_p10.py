#!/usr/bin/env python3
"""Draw probe 10 (item 4) from the saved p10.txt of both devices as one static SVG.

usage: plot_p10.py RESULTS_780M/p10.txt RESULTS_B580/p10.txt OUT.svg

Top row: measured max |y - y*| / S per K (solid) and the largest per-output
bound B / S of Theorems 1-3 (dashed, same hue). Bottom row: max |acc - sum| / S
of the fp32 accumulator: 780M and B580 from the emulator (whose outputs matched
the devices bit for bit), fp32 sequential and the Ada literature model
(emulated, not measured). Standard library only.
"""
import math
import sys

BLUE, ORANGE, AQUA, YELLOW = "#257de0", "#f47230", "#00b894", "#f2a600"
INK, INK2, GRID = "#191919", "#666666", "#e6e6e6"


def parse(path):
    rows = {}
    for line in open(path):
        f = line.rstrip("\n").split(" | ")
        if len(f) < 17 or not f[0].strip().isdigit():
            continue
        k, dist = int(f[0]), f[1]
        num = lambda s: [float(x) for x in s.split()]
        rows[(dist, k)] = dict(dev=float(f[3]), bound=float(f[5]), acc=num(f[11])[0],
                               seq=num(f[12])[0], ada=num(f[13])[0])
    return rows


def main():
    amd, xe = parse(sys.argv[1]), parse(sys.argv[2])
    ks = sorted({k for (_, k) in amd})
    dists = [("U(0,1]", "all-positive U(0,1]"), ("U[-1,1]", "zero-mean U[-1,1]")]
    W, H = 1060, 760
    pw, ph = 330, 230
    x0s, y0s = [90, 560], [110, 450]
    rows = [
        ("max |y − y*| / S (output, fp16)", (-6, -2), [
            ("780M measured", BLUE, False, lambda d, k: amd[(d, k)]["dev"]),
            ("780M bound", BLUE, True, lambda d, k: amd[(d, k)]["bound"]),
            ("B580 measured", ORANGE, False, lambda d, k: xe[(d, k)]["dev"]),
            ("B580 bound", ORANGE, True, lambda d, k: xe[(d, k)]["bound"]),
        ]),
        ("max |acc − Σ a·b| / S (fp32 accumulator)", (-9, -2), [
            ("780M", BLUE, False, lambda d, k: amd[(d, k)]["acc"]),
            ("B580", ORANGE, False, lambda d, k: xe[(d, k)]["acc"]),
            ("fp32 sequential", AQUA, False, lambda d, k: amd[(d, k)]["seq"]),
            ("Ada (literature)", YELLOW, False, lambda d, k: amd[(d, k)]["ada"]),
        ]),
    ]
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" '
           'font-family="Helvetica, Arial, sans-serif" font-size="12">',
           f'<rect width="{W}" height="{H}" fill="#ffffff"/>',
           f'<text x="24" y="32" font-size="17" fill="{INK}">Probe 10: error of the shipped conv2d kernel vs K '
           '(4096 outputs per point, bias off)</text>',
           f'<text x="24" y="54" fill="{INK2}">S = Σ|a_i b_i|. Top: measured on the devices, bound of Theorems 1–3 dashed. '
           'Bottom: accumulator from the bit-exact emulator;</text>',
           f'<text x="24" y="70" fill="{INK2}">fp32 sequential and Ada (L=8, F=24, RZ; literature parameters) '
           'are emulated, not measured. Data: probes/results/*/2026-12-15-item4/p10.txt</text>']
    lx = lambda k, x0: x0 + (math.log2(k) - math.log2(ks[0])) / (math.log2(ks[-1]) - math.log2(ks[0])) * pw
    for ri, (ylab, (e0, e1), series) in enumerate(rows):
        y0 = y0s[ri]
        ly = lambda v: y0 + ph - (math.log10(max(v, 10.0 ** e0)) - e0) / (e1 - e0) * ph
        for ci, (dist, title) in enumerate(dists):
            x0 = x0s[ci]
            out.append(f'<text x="{x0}" y="{y0 - 14}" font-size="13" fill="{INK}">{title}</text>')
            for e in range(e0, e1 + 1):
                y = ly(10.0 ** e)
                out.append(f'<line x1="{x0}" x2="{x0 + pw}" y1="{y:.1f}" y2="{y:.1f}" stroke="{GRID}"/>')
                out.append(f'<text x="{x0 - 8}" y="{y + 4:.1f}" text-anchor="end" fill="{INK2}">1e{e}</text>')
            for k in ks:
                x = lx(k, x0)
                out.append(f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{y0 + ph}" y2="{y0 + ph + 4}" stroke="{INK2}"/>')
                out.append(f'<text x="{x:.1f}" y="{y0 + ph + 18}" text-anchor="middle" fill="{INK2}">2^{int(math.log2(k))}</text>')
            out.append(f'<line x1="{x0}" x2="{x0 + pw}" y1="{y0 + ph}" y2="{y0 + ph}" stroke="{INK2}"/>')
            out.append(f'<text x="{x0 + pw / 2}" y="{y0 + ph + 36}" text-anchor="middle" fill="{INK2}">K (reduction length)</text>')
            if ci == 0:
                out.append(f'<text transform="translate({x0 - 52},{y0 + ph / 2}) rotate(-90)" text-anchor="middle" '
                           f'fill="{INK}">{ylab}</text>')
            ends = []
            for name, color, dashed, get in series:
                pts = [(lx(k, x0), ly(get(dist, k))) for k in ks]
                d = " ".join(f"{x:.1f},{y:.1f}" for x, y in pts)
                dash = ' stroke-dasharray="6 4"' if dashed else ""
                out.append(f'<polyline points="{d}" fill="none" stroke="{color}" stroke-width="2"{dash}/>')
                if not dashed:
                    for x, y in pts:
                        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="4" fill="{color}" stroke="#ffffff" stroke-width="2"/>')
                ends.append([pts[-1][1], name, color])
            ends.sort()
            for i in range(1, len(ends)):  # keep end labels 13 px apart
                ends[i][0] = max(ends[i][0], ends[i - 1][0] + 13)
            for y, name, color in ends:
                out.append(f'<line x1="{x0 + pw + 3}" x2="{x0 + pw + 11}" y1="{y:.1f}" y2="{y:.1f}" stroke="{color}" stroke-width="2"/>')
                out.append(f'<text x="{x0 + pw + 14}" y="{y + 4:.1f}" fill="{INK}">{name}</text>')
    out.append("</svg>")
    open(sys.argv[3], "w").write("\n".join(out) + "\n")


if __name__ == "__main__":
    main()
