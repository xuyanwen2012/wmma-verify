#!/usr/bin/env python3
"""Runs a list of layers through `tv linear`, each in its own process, at most 4 cores in use:

    uv run --no-project python tv/linear/run.py SHAPES OUT [--part small|large] [tv linear options ..]

Small layers run four at a time with one thread, large ones one at a time with four. OUT gets the
answers in the order of SHAPES (they do not depend on the split), OUT.time.txt the times. Without
--part both parts run, one after the other.
"""

import os
import re
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# TV_BIN: another build of `tv`, to compare two
TV = Path(os.environ.get("TV_BIN", ROOT / "tv/target/release/tv"))


def main() -> int:
    shapes, out, *opts = sys.argv[1:]
    part = None
    if opts[:1] == ["--part"]:
        part, opts = opts[1], opts[2:]
    cases = []
    for line in Path(shapes).read_text().splitlines():
        f = line.split("#")[0].split()
        if f:
            m, n, k = (int(x) for x in f[2:5])
            cases.append((f[0], m * n * k > 30_000_000))

    if part:
        cases = [c for c in cases if c[1] == (part == "large")]

    def run(name: str, threads: int) -> tuple[str, float]:
        t = time.time()
        cmd = [str(TV), "linear", "--shapes", shapes, "--only", name, "--threads", str(threads), *opts]
        p = subprocess.run(cmd, check=False, capture_output=True, text=True, timeout=900)
        if p.returncode not in (0, 1, 3):
            raise SystemExit(f"{name}: {p.stderr}")
        text = "".join(x for x in p.stdout.splitlines(True) if not x.startswith("total: "))
        return text + "\0" + p.stderr, time.time() - t

    res = {}
    with ThreadPoolExecutor(4) as ex:
        small = [c for c, big in cases if not big]
        res.update(zip(small, ex.map(lambda c: run(c, 1), small)))
    for c, big in cases:
        if big:
            res[c] = run(c, 4)

    count = {w: 0 for w in ("ACCEPT", "REJECT", "UNKNOWN", "not selected")}
    body, times = "", ""
    for c, _ in cases:
        text, err = res[c][0].split("\0")
        body += text
        head = text.splitlines()[0]
        word = re.search(r": (ACCEPT|REJECT|UNKNOWN|not selected)", head)
        assert word, head
        count[word[1]] += 1
        times += err
    tail = "total: " + ", ".join(f"{v} {k}" for k, v in count.items()) + "\n"
    Path(out).write_text(body + tail)
    Path(out + ".time.txt").write_text(times)
    print(tail, end="")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
