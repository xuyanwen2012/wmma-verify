#!/bin/bash
# Item 4: run one command (kmatch, p10, kbound) on the local Arc B580 and append the invocation,
# the binary's sha256, the exit code, the output's header, summary and validation lines and its
# stderr line count to $RUNLOG (default OUTDIR/RUNS.txt).
# Usage (from probes/): tools/run_item4_b580.sh OUTDIR [--validate] [--n N] CMD
# Adapted from run_b580.sh (item 2); TMPDIR inside the worktree, no extra environment.
set -u
out=$1; shift
mkdir -p "$out" .scratch/tmp
log="${RUNLOG:-$out/RUNS.txt}"
args=(--dev B580 --out "$out" "$@")
last="${@: -1}"; name="${last%%=*}"
{ echo "## $(date -u +%FT%TZ)"
  echo "  binary sha256 $(sha256sum target/release/probes | cut -c1-16), source commit $(git rev-parse --short HEAD)$(git diff --quiet HEAD -- src || echo ' (modified)')"
  echo "\$ MESA_SHADER_CACHE_DISABLE=true TMPDIR=.scratch/tmp ./target/release/probes ${args[*]} > /dev/null 2> $out/$name.stderr"; } >> "$log"
env MESA_SHADER_CACHE_DISABLE=true TMPDIR="$PWD/.scratch/tmp" ./target/release/probes "${args[@]}" > /dev/null 2> "$out/$name.stderr"
rc=$?
{ echo "  exit $rc; output $out/$name.txt; stderr $(wc -l < "$out/$name.stderr") lines, sha256 $(sha256sum < "$out/$name.stderr" | cut -c1-16)"
  grep -E '^# (kmatch|kbound|p10|MESA_SHADER_CACHE_DISABLE|total|validation|time|Rdna3|Xe2)|\| all \| cases' "$out/$name.txt" | sed 's/^/    /' | cut -c1-240; } >> "$log"
exit $rc
