#!/usr/bin/env python3
"""Does the shape set show plain mistakes? uv run --no-project python tv/spec_sweep.py BASE [OUT_FILE [OLD_SHAPES]]

BASE is a base of spec_mutants.py or `pack`. Every occurrence of a name in its GLSL source, and in
conv2d_epilogue.glslh, is replaced by a sibling (the other axis, no factor, the index within the tile, another
condition), one at a time, and `tv spec` runs the shape set with linear subgroup numbers. The edits that get
ACCEPT are listed: each is equivalent or shows a gap in the shape set. With OLD_SHAPES the edits that pass
that set run on the present one, and both answers are listed. Files go to .scratch/spec-sweep/ and OUT_FILE.
"""
import hashlib, os, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

from spec_mutants import BASES, ROOT, TV, VAR

SHAPES = f'{VAR}/shapes.txt'
# shapes that catch most edits, asked first
FIRST = 'strided32,tail1x32,leaky,clampmul,relusub,actonly,scaleonly'
SUB = {
    'stride_w': ['stride_h', '1'],
    'stride_h': ['stride_w', '1'],
    'dilation_w': ['dilation_h', '1'],
    'dilation_h': ['dilation_w', '1'],
    'padding_w': ['padding_h', '0'],
    'padding_h': ['padding_w', '0'],
    'kernel_w': ['kernel_h'],
    'kernel_h': ['kernel_w'],
    'W_out': ['uint(out_sizes.y)'],
    'in_sizes.xy': ['in_sizes.yx', 'out_sizes.xy'],
    'n4': ['lc4', '(n4 - lc4)', 'tid % 4u'],
    'm': ['lr', 'cr', '(m - lr)', '(m % 16u)'],
    'lr': ['cr'],
    'pos': ['pos.yxz', 'ivec3(pos.xy, 0)'],
    'opos': ['opos.yxz', 'ivec3(opos.xy, 0)'],
    'n4_start': ['0u'],
    'tile_m_start': ['0u'],
    'C4': ['4u', '(C4 - 1u)'],
    'K4': ['(K4 - 1u)', 'TAPS'],
    'TAPS': ['(TAPS - 1u)', 'kernel_w * kernel_w', 'kernel_h * kernel_h'],
    'gl_WorkGroupID.z': ['0u', 'gl_WorkGroupID.x'],
    'gl_NumWorkGroups.y': ['gl_NumWorkGroups.x', '(gl_NumWorkGroups.x * gl_NumWorkGroups.y)', 'gl_NumWorkGroups.z'],
    'gl_WorkGroupID.y': ['gl_WorkGroupID.x'],
    'gl_WorkGroupID.x': ['gl_WorkGroupID.y'],
    'has_scale': ['has_residual', 'has_activation', 'true', 'false', '(has_scale && has_activation)', '(has_scale && residual_op != 1)', '(has_scale && residual_op != 2)', '(has_scale && residual_op != 0)'],
    'has_residual': ['has_scale', 'has_activation', '(has_residual && has_activation)', '(has_residual && has_scale)'],
    'has_activation': ['has_residual', '(has_activation && has_residual)', '(has_activation && !has_residual)'],
    'residual_op': ['activation_op', '0'],
    'activation_op': ['residual_op', '0'],
    'BINARY_OP_SUB': ['BINARY_OP_MUL'],
    'residual_alpha': ['1.0', 'activation_a'],
    'activation_a': ['activation_b', 'residual_alpha'],
    'activation_b': ['activation_a'],
    'scale': ['vec4(1)', 'scale.xxxx', 'scale.wzyx'],
    'residual': ['VEC4_T(0)', 'residual.xxxx'],
    'tu_c4': ['0u'],
    'tu_tap': ['tu_k4'],
    'tu_ty': ['0u'],
    'ty': ['0u'],
    'tap': ['(tap - ty * kernel_w)'],
    'c4': ['0', '(c4 / 2)'],
    'lc4': ['0u'],
    'in_channels': ['(4u * C4)', '4u'],
    'N4': ['16u', '(N4 - 1u)'],
    'M': ['(M - 1u)', '(W_out * W_out)'],
    'C_OUT': ['C_IN', '(4 * N4)'],
    'C_IN': ['C_OUT', '(4 * C4)'],
    'K_H': ['K_W'],
    'K_W': ['K_H'],
    'PACKED_K4': ['(K_H * K_W * C4)'],
    'tu_k4 - tu_tap * C4': ['(tu_k4 & (C4 - 1u))'],
    'k4 - tap * C4': ['(k4 & (C4 - 1u))'],
    'k4 - tap * C4)': ['(k4 & (C4 - 1)))'],
}


def declares(line, tok):
    """Lines that declare `tok` or are comments."""
    t = re.escape(tok)
    return (re.match(r'\s*(//|\*|layout|#|int |float |const uint \w+,|const int \w+ = |bool |/\*)', line) or re.search(r'//.*' + t, line)
            or re.match(r'\s*(const )?\w+ ' + t + r'\b', line) or re.match(r'\s*(const|out|in) \w+ \w+(,|\) \{)$', line))


def edits(text):
    for tok, alts in SUB.items():
        for m in re.finditer(r'(?<![\w.])' + re.escape(tok) + (r'(?![\w(])' if tok[-1].isalnum() else ''), text):
            line = text[text.rfind('\n', 0, m.start()) + 1:text.find('\n', m.start())]
            if not declares(line, tok):
                for a in alts:
                    yield f'{tok} -> {a} @ {line.strip()[:70]}', text[:m.start()] + a + text[m.end():]


def main():
    base, out, old = [*sys.argv[1:], None, None][:3]
    work = f'{ROOT}/.scratch/spec-sweep/{base}'
    os.makedirs(work, exist_ok=True)
    conv, pack, geo = BASES['vAmd' if base == 'pack' else base]
    src = open((pack if base == 'pack' else conv) + '.glsl').read()

    def build(name, text, header=None):
        """The module and its hash; None if it does not compile."""
        inc = []
        if header:
            os.makedirs(f'{work}/{name}', exist_ok=True)
            open(f'{work}/{name}/conv2d_epilogue.glslh', 'w').write(header)
            inc = ['-I', f'{work}/{name}']
        f = f'{work}/{name}.spv'
        r = subprocess.run(['glslc', '-fshader-stage=compute', '--target-env=vulkan1.1', *inc, '-I', f'{VAR}/include', '-O', '-', '-o', f], input=text, text=True, capture_output=True)
        return None if r.returncode else (f, hashlib.sha256(open(f, 'rb').read()).hexdigest())

    def spec(f, shapes, only=None):
        c, p = (conv + '.spv', f) if base == 'pack' else (f, pack + '.spv')
        open(f + '.kernel', 'w').write(f'm {c} {p} {geo}\n')
        o = subprocess.run([f'{TV}/target/release/tv', 'spec', '--threads', '1', '--sgmap', 'linear', '--kernels', f + '.kernel', '--shapes', shapes, *(['--only', only] if only else [])],
                           capture_output=True, text=True)
        if o.returncode not in (0, 1, 3):
            raise SystemExit(f'{f}: {o.stderr[:300]}')
        return {0: 'ACCEPT', 1: 'REJECT', 3: 'UNKNOWN'}[o.returncode]

    def ask(c):
        for only in (FIRST, None):
            v = spec(c[1], old or SHAPES, only)
            if v != 'ACCEPT':
                return c[0], v, v
        return c[0], 'ACCEPT', spec(c[1], SHAPES) if old else 'ACCEPT'

    es = [(w, t, None) for w, t in edits(src)]
    if base != 'pack':
        es += [(w, src, t) for w, t in edits(open(f'{VAR}/include/conv2d_epilogue.glslh').read())]
    with ThreadPoolExecutor(5) as ex:
        built = list(ex.map(lambda x: (x[1][0], build(str(x[0]), *x[1][1:])), enumerate(es)))
        seen, todo = {build('base', src)[1]}, []
        for w, b in built:
            if b and b[1] not in seen:
                seen.add(b[1])
                todo.append((w, b[0]))
        rs = list(ex.map(ask, todo))
    count = lambda k: ', '.join(f'{sum(r[k] == w for r in rs)} {w}' for w in ('ACCEPT', 'REJECT', 'UNKNOWN'))
    t = f'{base}: {len(es)} edits, {len(rs)} different modules that compile\n'
    if old:
        t += f'  on the shape set before: {count(1)}\n'
    t += f'  on the shape set: {count(2)}\n'
    t += ''.join(f'  {r[1]} -> {r[2]}  {r[0]}\n' if old else f'  {r[2]}  {r[0]}\n' for r in rs if r[1] == 'ACCEPT')
    print(t)
    if out:
        open(out, 'w').write(t)


if __name__ == '__main__':
    main()
