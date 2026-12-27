#!/usr/bin/env python3
"""Compare saved result sets, answer by answer:
uv run --no-project python tv/compare_results.py OLD[,OLD...] NEW[,NEW...]  (or --list FILE)

OLD and NEW are output files of `tv spec`, `tv attn`, `tv linear` or of a mutant script; several
files on one side are taken together, so a set may be cut into other parts than before. A line
belongs to the last line before it that is not indented. Reported are: answers that changed (with both
lines), lines in one set only, and how many lines have the same answer but another text. With
`--list` each line of FILE is one such pair (OLD, blank, NEW; `#` starts a comment); paths are
relative to the directory of `tv/`. Exit 1 if an answer changed or a line is missing.
"""

import collections
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ANSWER = re.compile(r"^(.*?)\b(ACCEPT|REJECT|UNKNOWN|CAUGHT|MISSED|MISMATCH|match)\b(.*)$")
# text the joined tool adds to an answer, and what differs from run to run
NOISE = [
    (re.compile(r"; subgroup numbers: [a-z, ]+(?=\))"), ""),
    (re.compile(r"\b\d+(\.\d+)? ?(s|ms|MiB)\b"), "_"),
    (re.compile(re.escape(ROOT) + "/?"), ""),
]


def read(paths):
    """key -> list of (answer, line); a line without an answer has the answer ''."""
    out = collections.defaultdict(list)
    for path in paths.split(","):
        section = ""
        with open(os.path.join(ROOT, path)) as f:
            for raw in f:
                line = raw.rstrip("\n")
                for pattern, new in NOISE:
                    line = pattern.sub(new, line)
                if not line.strip() or line.startswith("total"):
                    continue
                m = ANSWER.match(line)
                key, answer = (m[1].strip(), m[2]) if m else (line.strip(), "")
                if line[0].isspace():
                    key = f"{section} | {key}"
                else:
                    section = key
                out[key].append((answer, line))
    return out


def compare(old_paths, new_paths):
    old, new = read(old_paths), read(new_paths)
    same = text = 0
    changed, gone, added = [], [], []
    for key, was in old.items():
        now = new.get(key, [])
        for i, (answer, line) in enumerate(was):
            if i >= len(now):
                gone.append((answer, line, key))
            elif now[i][0] != answer:
                changed.append((answer, now[i][0], line, now[i][1]))
            elif now[i][1] != line:
                text += 1
            else:
                same += 1
    for key, now in new.items():
        added += [(a, line, key) for a, line in now[len(old.get(key, [])) :]]
    print(f"== {old_paths} -> {new_paths}")
    print(
        f"   lines equal: {same}; same answer, other text: {text}; answer changed: {len(changed)}; "
        f"only in the old set: {len(gone)}; only in the new set: {len(added)}"
    )
    for was, is_now, a, b in changed:
        print(f"   {was} -> {is_now}\n     old: {a.strip()[:300]}\n     new: {b.strip()[:300]}")
    for name, rows in (("old", gone), ("new", added)):
        for _, line, key in rows[:40]:
            print(f"   only {name}: {line.strip()[:220]}   [{key.split(' | ')[0][:60]}]")
        if len(rows) > 40:
            print(f"   ... and {len(rows) - 40} more")
    return bool(changed or gone or added)


def main():
    if sys.argv[1:2] == ["--list"]:
        with open(sys.argv[2]) as f:
            pairs = [ln.split() for ln in f if ln.strip() and not ln.startswith("#")]
    else:
        pairs = [sys.argv[1:3]]
    differ = [compare(*pair) for pair in pairs]
    sys.exit(any(differ))


if __name__ == "__main__":
    main()
