#!/usr/bin/env python3
"""Sweep of single changes in the SPIR-V of the attention modules (item 11):
uv run --no-project tv/attn_sweep.py [--ref cb889d560e] [-j N] [--module pack|d64|d128] [OUT_FILE.txt]

Where attn_mutants.py holds chosen wrong shaders, this changes everything of a few kinds, one at a
time, in every module: each constant (next and previous number), each literal of a decoration (for
WorkgroupSize the constants it is made of), each comparison, integer and float operation (a
neighbouring operation), each conditional branch (targets exchanged). OpExecutionMode LocalSize is
left out: these modules override it with WorkgroupSize. Changes that spirv-val refuses are dropped.
The rest goes to `tv attn`, first on one shape, then on more until one answer is not ACCEPT. The first shape is
run with all orders of the scores, the last with one order per row of a tile, the others with two (pack: one). The report lists every change
that is accepted on all of them; each has to be explained in docs/FINDINGS-item11.md. Files go to .scratch/attn-sweep/<ref>/.
"""

import os
import re
import struct
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

from attn_mutants import FILES, ROOT, TV, VARIANTS, build_of

STAGES = {
    "d64": ["d64-s33", "d64-s40-pos31,d64-s70-pos50-mha", "d64-one-block-exact,d64-s64-pos64-cap,d64-s97-pos130-gqa,d64-s32-pos200-gqa8", "d64-s32-pos1060", "d64-s95-pos70"],
    "d128": ["d128-s17", "d128-s31-pos63,d128-s40-pos100-mha", "d128-one-block-exact,d128-s64-pos64-cap,d128-s80-pos1-gqa,d128-s16-pos200-gqa8", "d128-s16-pos4150", "d128-s47-pos130"],
}
LONG = [x[3] for x in STAGES.values()]
ALONE = [x[4] for x in STAGES.values()]
STAGES["pack"] = [a + "," + b for a, b in zip(STAGES["d64"][:3], STAGES["d128"][:3], strict=True)]

# opcode: (name, replacements)
SWAP = {
    128: ("IAdd", [130]), 130: ("ISub", [128]), 132: ("IMul", [128]), 134: ("UDiv", [137]), 137: ("UMod", [134]),
    129: ("FAdd", [131]), 131: ("FSub", [129]), 133: ("FMul", [136]), 136: ("FDiv", [133]),
    176: ("ULessThan", [178, 172]), 178: ("ULessThanEqual", [176]), 172: ("UGreaterThan", [174]), 174: ("UGreaterThanEqual", [172]),
    177: ("SLessThan", [179]), 179: ("SLessThanEqual", [177]), 173: ("SGreaterThan", [175]), 175: ("SGreaterThanEqual", [173]),
    170: ("IEqual", [171]), 171: ("INotEqual", [170]), 184: ("FOrdLessThan", [188]), 186: ("FOrdGreaterThan", [190, 184]),
    166: ("LogicalOr", [167]), 167: ("LogicalAnd", [166]), 334: ("GroupNonUniformAll", [335]), 335: ("GroupNonUniformAny", [334]),
    194: ("ShiftRightLogical", [196]), 196: ("ShiftLeftLogical", [194]), 199: ("BitwiseAnd", [197]), 197: ("BitwiseOr", [199]),
}  # fmt: skip
DECO = {1: "SpecId", 6: "ArrayStride", 11: "BuiltIn", 33: "Binding", 34: "DescriptorSet", 35: "Offset"}


def parse(path):
    with open(path, "rb") as f:
        b = f.read()
    w = list(struct.unpack(f"<{len(b) // 4}I", b))
    insts, i = [], 5
    while i < len(w):
        insts.append((i, w[i] & 0xFFFF, w[i] >> 16))
        i += w[i] >> 16
    return w, insts


def changes(w, insts):
    """(what, [(word, new value)]) for every single change."""
    floats = {w[i + 1]: w[i + 2] for i, o, _ in insts if o == 22}
    ints = {w[i + 1] for i, o, _ in insts if o == 21}
    blocks = {w[i + 1] for i, o, _ in insts if o == 71 and w[i + 2] == 2}
    for i, o, n in insts:
        if o in (43, 50) and n == 4:  # OpConstant, OpSpecConstant
            t, x = w[i + 1], w[i + 3]
            what = f"{'Spec' if o == 50 else ''}Constant %{w[i + 2]}"
            top = 0xFFFF if floats.get(t) == 16 else 0xFFFFFFFF
            if t in ints:
                yield f"{what} {x} -> {(x + 1) & top}", [(i + 3, (x + 1) & top)]
                if x:
                    yield f"{what} {x} -> {x - 1}", [(i + 3, x - 1)]
            elif t in floats:
                yield f"{what} bits {x:#x} -> {(x + 1) & top:#x}", [(i + 3, (x + 1) & top)]
                yield f"{what} bits {x:#x} -> {(x - 1) & top:#x}", [(i + 3, (x - 1) & top)]
        elif o in (71, 72):  # OpDecorate, OpMemberDecorate
            k = i + (2 if o == 71 else 3)
            if w[k] not in DECO:
                continue
            x, name = w[k + 1], f"{DECO[w[k]]} of %{w[i + 1]}"
            new = {6: [2 * x], 35: [x + 2, x + 4, x + 8, x + 16], 11: [y for y in (24, 26, 27, 28, 29, 36, 40, 41) if y != x]}.get(w[k], [x + 1])
            if w[k] in (1, 33) and x:
                new.append(x - 1)
            for y in new:
                yield f"{name} {x} -> {y}", [(k + 1, y)]
        elif o in SWAP:
            for y in SWAP[o][1]:
                yield f"{SWAP[o][0]} at word {i} -> opcode {y}", [(i, n << 16 | y)]
        elif o == 250:
            yield f"BranchConditional at word {i}: targets exchanged", [(i + 2, w[i + 3]), (i + 3, w[i + 2])]
    assert blocks


def verdicts(text):
    """Worst answer per point, from the summary lines."""
    if text.startswith("UNKNOWN"):
        return "UUUUU"
    out = ""
    for p in ("races", "bounds", "coverage", "value", "numeric"):
        m = re.search(rf"^{p} +ACCEPT (\d+) REJECT (\d+) UNKNOWN (\d+)$", text, re.MULTILINE)
        if not m:
            return None
        out += "R" if int(m[2]) else "U" if int(m[3]) else "A"
    return out


def job(arg):
    ref, module, k, what, edits, words = arg
    path = os.path.join(ROOT, ".scratch/attn-sweep", ref, f"{module}.{k}.spv")
    new = list(words)
    for at, x in edits:
        new[at] = x
    with open(path, "wb") as f:
        f.write(struct.pack(f"<{len(new)}I", *new))
    try:
        if subprocess.run(["spirv-val", "--target-env", "vulkan1.1", path], check=False, capture_output=True).returncode:
            return module, what, "invalid", 0
        opt = ["--pack", path] if module == "pack" else ["--prefill", f"{module}={path}"]
        for n, shapes in enumerate(STAGES[module]):
            cmd = [TV, "attn", "--variants", os.path.join(ROOT, VARIANTS[ref]), *opt, "--jobs", "1", "--only", shapes]
            # Fewer orders can only leave more changes to explain. The pack pass knows no scores; the
            # long shapes are there for the two orders that need many blocks.
            if module == "pack":
                cmd += ["--orders", "random"]
            elif n:
                cmd += ["--orders", "one-row,peaks" if shapes in LONG else "alone" if shapes in ALONE else "some-rows,random"]
            r = subprocess.run(cmd, check=False, capture_output=True, text=True)
            v = verdicts(r.stdout)
            if v is None or r.returncode not in (0, 1, 3):
                return module, what, f"ERROR exit {r.returncode}: {r.stderr[-300:]}", n
            if v != "AAAAA":
                return module, what, v, n
        return module, what, "AAAAA", n
    finally:
        os.remove(path)


def main():
    a = sys.argv[1:]

    def opt(k, d):
        return a[a.index(k) + 1] if k in a else d

    ref, only, n = opt("--ref", "cb889d560e"), opt("--module", None), min(4, int(opt("-j", "4")))
    out_file = next((x for x in a if x.endswith(".txt")), None)
    os.makedirs(os.path.join(ROOT, ".scratch/attn-sweep", ref), exist_ok=True)
    work = []
    for module, base in FILES.items():
        if only and module != only:
            continue
        w, insts = parse(os.path.join(build_of(ref), base + ".spv"))
        work += [(ref, module, k, what, edits, w) for k, (what, edits) in enumerate(changes(w, insts))]
    with ThreadPoolExecutor(n) as ex:
        res = list(ex.map(job, work))
    out = [f"shader version {ref}; answers: races bounds coverage value numeric, A = ACCEPT, R = REJECT, U = UNKNOWN"]
    bad = 0
    for module in dict.fromkeys(r[0] for r in res):
        rs = [r for r in res if r[0] == module]
        ok = [r for r in rs if r[2] != "invalid"]
        rej = sum("R" in r[2] and "ERROR" not in r[2] for r in ok)
        acc = [r for r in ok if r[2] == "AAAAA"]
        err = [r for r in ok if "ERROR" in r[2]]
        bad += len(err)
        out.append(f"\n{module}: {len(rs)} changes, {len(rs) - len(ok)} refused by spirv-val, {rej} REJECT, {len(ok) - rej - len(acc) - len(err)} UNKNOWN, {len(acc)} ACCEPT, {len(err)} errors")
        out += [f"  ACCEPT  {r[1]}" for r in acc] + [f"  ERROR   {r[1]}: {r[2]}" for r in err]
        out += [f"  {r[2]}  {r[1]}" for r in ok if r not in acc and r not in err]
    text = "\n".join(out) + "\n"
    print(text, end="")
    if out_file:
        with open(out_file, "w") as f:
            f.write(text)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
