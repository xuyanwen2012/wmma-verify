#!/usr/bin/env python3
"""Per-case parameter-read counts from a `tv check` summary:
python3 tv/param_counts.py tv/results/2026-12-15/summary.txt

For every case: the model reads matched by a SPIR-V load, the hoisted reads (a model read with
no load in its interval, served by a SPIR-V use there of a value loaded earlier), the reloaded
reads (SPIR-V loads beyond the first of a field and value in an interval), the SPIR-V parameter
uses logged (one per agent, interval and parameter value some executed instruction computed
from) and, of those, the (agent, interval, field) triples in intervals where the model has no
read of the field ("unread": derived values carried in locals), summed over the pack runs and
the work groups of the case (rule: compare_params in tv/src/compare.rs, docs/FINDINGS-item7.md)."""
import re, sys

case, rows = None, {}
for l in open(sys.argv[1]):
    m = re.match(r'case (\S+) \[(\S+)\]', l)
    if m:
        case = m.group(1) + ' ' + m.group(2)
        rows[case] = [0] * 5
        continue
    m = re.match(r'\s+param reads: matched (\d+), hoisted (\d+), reloaded (\d+); SPIR-V parameter uses logged (\d+), '
                 r'in intervals without a model read (\d+)', l)
    if m and case:
        for i in range(5):
            rows[case][i] += int(m.group(i + 1))
print('| Case | Matched | Hoisted | Reloaded | Uses | Unread |')
print('|---|---|---|---|---|---|')
tot = [0] * 5
for c, r in rows.items():
    print(f'| {c} | ' + ' | '.join(f'{x:,}' for x in r) + ' |')
    for i in range(5):
        tot[i] += r[i]
print(f'| **all {len(rows)} cases** | ' + ' | '.join(f'{x:,}' for x in tot) + ' |')
