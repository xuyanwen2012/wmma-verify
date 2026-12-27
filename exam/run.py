#!/usr/bin/env python3
"""Build and run the exam of item 14 (exam/cases.toml).

    uv run --no-project python exam/run.py --build                  build every changed shader, run no tool
    uv run --no-project python exam/run.py [-j N] --save NAME       run all, write exam/results/NAME.tsv and NAME.txt
    uv run --no-project python exam/run.py [-j N] [ID ..]           run some or all, compare, write nothing
    uv run --no-project python exam/run.py --table                  write exam/TABLE.md from cases.toml, first.tsv and now.tsv

A case runs on a set of shapes (SHAPES below, all of tv/variants/shapes.txt for conv). Its answer is REJECT if
the tool rejects one of them with a counterexample, else UNKNOWN if one is undecided, else ACCEPT. Exit code 1
if an answer is not the one in the column "answer now" (exam/results/now.tsv) or, without that file, not the
expected one. Work files: .scratch/exam/ (ignored). Needs tv/target/release/tv and isa/target/release/isa,
and tv/host/jobs/ for the host cases (tv/host/README.md).
"""

import hashlib
import os
import re
import shutil
import subprocess
import sys
import time
import tomllib
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
WORK = ROOT / ".scratch/exam"
# TV_BIN: another build of `tv`
TV = Path(os.environ.get("TV_BIN", ROOT / "tv/target/release/tv"))
ISA = ROOT / "isa/target/release/isa"
VAR = ROOT / "tv/variants"
CONV = ROOT / "ref/a6ac00794b/build"
LIN = ROOT / "ref/linear-e21d1ed1c7"
HOST = ROOT / "ref/conv2d-pw-a96a98195d/build"
JOBS = ROOT / "tv/host/jobs"

PACK = CONV / "pack_conv2d_wmma_weight_half"
# kernel: module, work-group size, subgroup size, tile M N K, C_in must be a multiple of K
CONVS = {
    "vAmd": (CONV / "conv2d_wmma_t32x64k32g21s32f32a_half", "64 32 32 64 32 0"),
    "vXe2": (CONV / "conv2d_wmma_t32x64k16g42s16m8flf32au_half", "128 16 32 64 16 1"),
    "scalar": (VAR / "scalar", "64 32 16 16 4 0"),
}
ATTN = {
    "8c3479b140": ROOT / "tv/attn_variants.txt",
    "cb889d560e": ROOT / "tv/attn_variants_cb889d560e.txt",
}
ATTN_FILES = {
    "d64": "sdpa_coopmat_prefill_d64_t32x32s32_buffer_half",
    "d128": "sdpa_coopmat_prefill_d128_t16x64s32_buffer_half",
    "pack": "sdpa_coopmat_pack_kv_buffer_half",
}
ATTN_LARGE = {"d64-s512", "d128-s512", "d64-s255-pos257", "d128-s255-pos257"}
# short name: module, layers of tv/linear/shapes.txt that use it
LINEAR = {
    "W4": ("linear_q4gsw_wmma_t128x128k32g24s32btf32c_texture3d_texture2d_half", "s1,s3,s4,s5,s7"),
    "DB": ("linear_dq8ca_q4gsw_wmma_t128x64k32g22s32i_buffer_texture2d_half_zpint8", "d1,d2,d3,d4,d6"),
    "QB": ("quantize_and_pack_4h4w_with_group_sums_o4w16_buffer_buffer_half_zpint8", "d1,d2,d3"),
    "Q2": ("quantize_and_pack_4h4w_with_group_sums_o2w32_buffer_buffer_half_zpint8", "d4,d6"),
    "PK": ("pack_q4_linear_weight_texture2d", "s1,s3,d1,d2"),
}
HOST_SHAPES = ",".join(f"s{i}" for i in range(28))
WORDS = {0: "ACCEPT", 1: "REJECT", 3: "UNKNOWN"}
SOURCES = {
    "sw": "SentryWard, Apache-2.0",
    "vvl": "Khronos validation layers, Apache-2.0",
    "et": "ExecuTorch, BSD",
    "own": "this project",
}


def sh(*cmd, cwd=None):
    return subprocess.run([str(c) for c in cmd], check=False, capture_output=True, text=True, cwd=cwd)


def must(o, what):
    if o.returncode:
        raise SystemExit(f"{what}: {(o.stderr or o.stdout)[:3000]}")


def edit(s, case):
    for old, new, *which in case["edits"]:
        n = s.count(old)
        if which == ["all"]:
            if not n:
                raise SystemExit(f"{case['id']}: no place for {old!r}")
            s = s.replace(old, new)
            continue
        if n <= (which[0] if which else 0) or (not which and n != 1):
            raise SystemExit(f"{case['id']}: {n} places for {old!r}")
        p = -1
        for _ in range(which[0] + 1 if which else 1):
            p = s.index(old, p + 1)
        s = s[:p] + new + s[p + len(old) :]
    return s


def glslc(case, main, out, include, env="vulkan1.1", werror=True):
    inc = [x for p in include for x in ("-I", p)]
    flags = ["-Werror"] if werror else []
    must(sh("glslc", "-fshader-stage=compute", f"--target-env={env}", *flags, "-O", *inc, main, "-o", out), case["id"])
    must(sh("spirv-val", "--target-env", "vulkan1.3", out), f"{case['id']}: spirv-val")
    return out


def build(case: dict, changed=True):
    """Compile a case, or with changed=False its unchanged base. Returns [(module name, changed, shipped)]."""
    c: dict = case if changed else {**case, "edits": []}
    d = WORK / "build" / (case["id"] if changed else f"base-{case['id']}")
    shutil.rmtree(d, ignore_errors=True)
    d.mkdir(parents=True)
    tool, base, file = c["tool"], c["base"], c["file"]
    if tool == "conv":
        src = PACK if file == "pack" else CONVS[base][0]
        shutil.copytree(VAR / "include", d / "include")
        main = src.with_suffix(".glsl").read_text()
        if file in ("main", "pack"):
            main = edit(main, c)
        else:
            (d / "include" / file).write_text(edit((d / "include" / file).read_text(), c))
        (d / "main.glsl").write_text(main)
        return [(file, glslc(c, d / "main.glsl", d / "out.spv", [d / "include"]), src.with_suffix(".spv"))]
    if tool == "host":
        (d / "main.glsl").write_text(edit((HOST / f"{file}.glsl").read_text(), c))
        out = glslc(c, d / "main.glsl", d / "out.spv", [VAR / "include"], env="vulkan1.3")
        return [(file, out, HOST / f"{file}.spv")]
    if tool == "attn":
        # common.glslh is not used by these shaders
        (d / "common.glslh").write_text("")
        r = []
        for v in file.split():
            src = ROOT / f"ref/sdpa-{base}/build" / ATTN_FILES[v]
            (d / f"{v}.glsl").write_text(edit(src.with_suffix(".glsl").read_text(), c))
            r.append((v, glslc(c, d / f"{v}.glsl", d / f"{v}.spv", [d], werror=False), src.with_suffix(".spv")))
        return r
    module = LINEAR[base][0]
    shutil.copytree(ROOT / "tv/linear/include", d / "inc")
    files = {"main.glsl": LIN / f"build/{module}.glsl", "common.glslh": VAR / "include/common.glslh"}
    if file not in files:
        files[file] = LIN / file if (LIN / file).exists() else ROOT / "tv/linear/include" / file
    for f, src in files.items():
        (d / "inc" / f).parent.mkdir(parents=True, exist_ok=True)
        (d / "inc" / f).write_text(edit(src.read_text(), c) if f == file else src.read_text())
    out = glslc(c, d / "inc/main.glsl", d / "out.spv", [d / "inc", d / "inc/gemm", LIN])
    return [(module, out, LIN / f"build/{module}.spv")]


def compare_build(c):
    """The changed module must differ from the unchanged one built the same way, and that from the shipped one only
    where the reference was built with an older glslc: conv and host (ref/a6ac00794b/build/README.md)."""
    lines = []
    for (name, new, shipped), (_, old, _) in zip(build(c), build(c, changed=False), strict=True):
        if old.read_bytes() != shipped.read_bytes() and c["tool"] not in ("conv", "host"):
            raise SystemExit(f"{c['id']}: the unchanged source does not give the shipped module {name}")
        if new.read_bytes() == old.read_bytes():
            raise SystemExit(f"{c['id']}: the change does not change the module {name}")
        lines.append(f"{c['id']} {name} {hashlib.sha256(new.read_bytes()).hexdigest()[:16]}")
    return "\n".join(lines)


def attn_shapes(variant):
    names = [w[0] for w in (x.split("#")[0].split() for x in (ROOT / "tv/attn_shapes.txt").open()) if w]
    return ",".join(n for n in names if n not in ATTN_LARGE and (variant == "pack" or n.startswith(f"{variant}-")))


def commands(case, mods):
    d = WORK / "build" / case["id"]
    tool, base, args = case["tool"], case["base"], case.get("args", [])
    if tool == "conv":
        conv, geometry = CONVS[base]
        name, spv, _ = mods[0]
        a, b = (conv.with_suffix(".spv"), spv) if name == "pack" else (spv, PACK.with_suffix(".spv"))
        (d / "kernel").write_text(f"{case['id']} {a} {b} {geometry}\n")
        return [["spec", "--threads", 2, "--kernels", d / "kernel", "--shapes", VAR / "shapes.txt", *args]]
    if tool == "host":
        jobs = [JOBS / "shapes.jobs", *([JOBS / "small_tiles.jobs"] if "_i2c" in base else [])]
        if missing := [j for j in jobs if not j.exists()]:
            raise SystemExit(f"{missing[0]} is missing: tv/host/README.md says how to make it")
        name, spv, _ = mods[0]
        opt = ["--variant", base, "--only", HOST_SHAPES, "--threads", 2, "--replace", f"{name}={spv}", *args]
        return [["spec", "--jobs", j, *opt] for j in jobs]
    if tool == "attn":
        r = []
        for v, spv, _ in mods:
            put = ["--pack", spv] if v == "pack" else ["--prefill", f"{v}={spv}"]
            r.append(["attn", "--variants", ATTN[base], *put, "--only", attn_shapes(v), "--jobs", 2, *args])
        return r
    module, layers = LINEAR[base]
    shapes = ROOT / "tv/linear/shapes.txt"
    return [["linear", "--threads", 2, "--shapes", shapes, "--only", layers, "--replace", f"{module}={mods[0][1]}", *args]]


def counterexample(text, word):
    """The first line that says why, with the shape it belongs to."""
    shape = ""
    for line in text.splitlines():
        if line and not line[0].isspace():
            shape = line.split(":")[0][:110]
            if word in line and re.search(rf"{word}\W*[ :]\s*\S", line) and not re.search(rf"{word}\s*(\(.*\))?$", line):
                return line.strip()[:400]
        elif re.search(r"^\s+\[[\w -]+\]", line) or word in line:
            return f"{shape}: {line.strip()}"[:400]
    return text.strip().splitlines()[0][:400] if text.strip() else ""


def run_tv(case):
    t0 = time.time()
    words, texts = [], []
    for cmd in commands(case, build(case)):
        # `tv attn` looks for its files from tv/
        o = sh(TV, *cmd, cwd=ROOT / "tv" if case["tool"] == "attn" else ROOT)
        if o.returncode not in WORDS or not o.stdout.strip():
            return case["id"], "ERROR", f"exit code {o.returncode}: {(o.stderr or o.stdout).strip()[:400]}", time.time() - t0
        words.append(WORDS[o.returncode])
        texts.append(o.stdout)
    word = next(w for w in ("REJECT", "UNKNOWN", "ACCEPT") if w in words)
    (WORK / "out").mkdir(parents=True, exist_ok=True)
    (WORK / "out" / f"{case['id']}.txt").write_text("\n".join(texts))
    why = counterexample(texts[words.index(word)], word) if word != "ACCEPT" else ""
    return case["id"], word, why, time.time() - t0


def controls(cases):
    """The unchanged source of every shader that a case changes: built and run the same way, must get ACCEPT."""
    r = {}
    for c in cases:
        if c["tool"] != "isa":
            key = " ".join(("unchanged", c["tool"], c["base"], c["file"], *c.get("args", [])))
            r.setdefault(key, {**c, "id": key.replace(" ", "-").replace("/", "-"), "edits": []})
    return list(r.values())


def isa_file(cases):
    WORK.mkdir(parents=True, exist_ok=True)
    f = WORK / "isa.txt"
    rows = [" | ".join((c["id"], c["base"], c["line"], *c["edits"][0], c["what"].replace("|", "/"))) for c in cases]
    f.write_text("".join(r + "\n" for r in rows))
    return f


def run_isa(cases):
    """All machine-code cases in one run: FAIL of a check is REJECT, an error that stops a check is no answer."""
    if not cases:
        return []
    t0 = time.time()
    o = sh(ISA, "mutants", "--file", isa_file(cases))
    (WORK / "out").mkdir(parents=True, exist_ok=True)
    (WORK / "out/isa.txt").write_text(o.stdout)
    r = []
    for c in cases:
        row = re.search(rf"^{re.escape(c['id'])} \| (.*)$", o.stdout, re.MULTILINE)
        if not row:
            raise SystemExit(f"{c['id']}: no answer: {o.stderr[-1500:]}")
        checks = dict(zip(("check 3", "check 4", "check 5"), row[1].split(" | ")[2:5], strict=True))
        fails = [f"{k}: {v}" for k, v in checks.items() if v.startswith("FAIL")]
        errors = [f"{k}: {v}" for k, v in checks.items() if v.startswith("ERROR")]
        word = "REJECT" if fails else "UNKNOWN" if errors else "ACCEPT"
        r.append((c["id"], word, (fails or errors or [""])[0][:400], time.time() - t0))
    return r


def saved(name):
    f = HERE / "results" / f"{name}.tsv"
    return dict(x.split("\t")[:2] for x in f.read_text().splitlines() if not x.startswith("#")) if f.exists() else {}


def score(cases, answers):
    wrong = [c for c in cases if c["kind"] != "right"]
    right = [c for c in cases if c["kind"] == "right"]
    n = {w: sum(answers[c["id"]] == w for c in wrong) for w in ("REJECT", "ACCEPT", "UNKNOWN")}
    return (
        f"{len(wrong)} wrong shaders: {n['REJECT']} caught (REJECT), {n['ACCEPT']} missed (ACCEPT), {n['UNKNOWN']} not decided (UNKNOWN)"
        f"{f', {errors} where the tool gave no answer (ERROR)' if (errors := sum(a == 'ERROR' for a in answers.values())) else ''}\n"
        f"{len(right)} right shaders: {sum(answers[c['id']] == 'ACCEPT' for c in right)} ACCEPT, "
        f"{sum(answers[c['id']] == 'REJECT' for c in right)} REJECT, {sum(answers[c['id']] == 'UNKNOWN' for c in right)} UNKNOWN\n"
    )


def table(cases):
    first, now = saved("first"), saved("now")
    t = "# The exam: all cases\n\nMade by `exam/run.py --table` from `cases.toml`, `results/first.tsv` and `results/now.tsv`.\n"
    t += "The licence is that of the source; no text of SentryWard or the validation layers was copied (README.md).\n\n"
    t += "| Case | Kind | Mistake | Source | Shader changed | Expected | First answer | Answer now |\n|---|---|---|---|---|---|---|---|\n"
    for c in cases:
        project = SOURCES[c["id"].removeprefix("r-").split("-")[0]]
        where = f"{c['tool']} {c['base']} {c.get('file', 'line ' + c.get('line', ''))}"
        cells = (c["id"], c["kind"], c["what"], f"{c['source']} ({project})", where, c["expect"], first.get(c["id"], "-"), now.get(c["id"], "-"))
        t += "| " + " | ".join(x.replace("|", "\\|") for x in cells) + " |\n"
    for name, a in (("First answers", first), ("Answers now", now)):
        if a:
            t += f"\n{name}:\n\n```\n{score(cases, a)}```\n"
    (HERE / "TABLE.md").write_text(t)


def main():
    a = sys.argv[1:]
    cases = tomllib.loads((HERE / "cases.toml").read_text())["case"]
    if len({c["id"] for c in cases}) != len(cases):
        raise SystemExit("two cases have the same id")
    if a == ["--table"]:
        return table(cases)
    if a == ["--build"]:
        with ThreadPoolExecutor(4) as ex:
            print("\n".join(ex.map(compare_build, [c for c in cases if c["tool"] != "isa"])))
        isa_file([c for c in cases if c["tool"] == "isa"])
        return None
    jobs, save = 3, None
    if a[:1] == ["-j"]:
        jobs, a = int(a[1]), a[2:]
    if a[:1] == ["--save"]:
        save, a = a[1], a[2:]
    if bad := [x for x in a if x not in {c["id"] for c in cases}]:
        raise SystemExit(f"no such case: {bad}")
    if save and a:
        raise SystemExit("--save needs all cases")
    todo = [c for c in cases if not a or c["id"] in a]
    with ThreadPoolExecutor(jobs) as ex:
        machine = ex.submit(run_isa, [c for c in todo if c["tool"] == "isa"])
        rs = list(ex.map(run_tv, [c for c in todo if c["tool"] != "isa"])) + machine.result()
        unchanged = list(ex.map(run_tv, controls(todo)))
    answers = {r[0]: r[1] for r in rs}
    why = {r[0]: r[2] for r in rs}
    want = saved("now") or {c["id"]: c["expect"] for c in cases}
    text = ""
    for c in todo:
        i = c["id"]
        note = "" if answers[i] == c["expect"] else f"   <-- expected {c['expect']}"
        text += f"{i:<28} {answers[i]:<8}{note}\n" + (f"    {why[i]}\n" if why[i] else "")
    broken = [x[0] for x in unchanged if x[1] != "ACCEPT"]
    text += f"\n{len(unchanged)} unchanged shaders built and run the same way: {len(unchanged) - len(broken)} ACCEPT"
    text += "".join(f"\n    {x}" for x in broken) + "\n" + score(todo, answers)
    print(text, end="")
    if save:
        out = HERE / "results"
        out.mkdir(exist_ok=True)
        # the binaries, not the commit: the sources may have moved on since they were built
        tools = ", ".join(f"{t.name} {hashlib.sha256(t.read_bytes()).hexdigest()[:16]}" for t in (TV, ISA))
        head = f"# answers of exam/run.py, binaries (sha256) {tools}\n"
        (out / f"{save}.tsv").write_text(head + "".join(f"{c['id']}\t{answers[c['id']]}\n" for c in cases))
        (out / f"{save}.txt").write_text(head + text)
    return bool(broken) or any(answers[c["id"]] != want.get(c["id"], c["expect"]) for c in todo)


if __name__ == "__main__":
    sys.exit(main())
