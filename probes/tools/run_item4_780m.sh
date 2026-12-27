#!/bin/bash
# Item 4: run one kernel command (kmatch, p10) on the 780M host under the GPU lock, and append
# the exact invocation, the lock file content and wait, the exit code, the output's header,
# summary and validation lines and the stderr line count to $RUNLOG (default OUTDIR/RUNS.txt).
# Usage (from ~/wmma-verify-probes/item4/probes): ../run_780m.sh OUTDIR [--validate] CMD
# Adapted from run_780m.sh (item 2): paths under ~/wmma-verify-probes/item4, TMPDIR inside it,
# no extra environment allowed (only MESA_SHADER_CACHE_DISABLE=true is set).
set -u
LOCK="$HOME/.cache/gpu-lab/lock-00000000-c400-0000-0000-000000000000"
out=$1; shift
mkdir -p "$out" "$HOME/wmma-verify-probes/item4/tmp"
log="${RUNLOG:-$out/RUNS.txt}"
args=(--dev 780m --out "$out" "$@")
last="${@: -1}"; name="${last%%=*}"
start=$(date +%s%N)
{
  echo "## $(date -u +%FT%TZ)"
  echo "  binary sha256 $(sha256sum target/release/probes | cut -c1-16), sources rsynced from the worktree (commit noted in FINDINGS-item4.md)"
  echo "\$ cd ~/wmma-verify-probes/item4/probes"
  echo "\$ MESA_SHADER_CACHE_DISABLE=true TMPDIR=~/wmma-verify-probes/item4/tmp flock ${LOCK/#$HOME/\~} timeout 3000 ./target/release/probes $(echo "${args[*]}" | sed "s|$HOME|~|g") > /dev/null 2> $(echo "$out/$name.stderr" | sed "s|$HOME|~|g")"
  echo "  lock file content before: '$(cat "$LOCK" 2>/dev/null)'"
} >> "$log"
env MESA_SHADER_CACHE_DISABLE=true TMPDIR="$HOME/wmma-verify-probes/item4/tmp" flock "$LOCK" bash -c '
  echo "  lock acquired after $(( ($(date +%s%N) - '"$start"') / 1000000 )) ms" >> "'"$log"'"
  exec timeout 3000 ./target/release/probes "$@" > /dev/null 2> "'"$out/$name.stderr"'"' _ "${args[@]}"
rc=$?
f="$out/$name.txt"
{
  echo "  exit $rc; output $(echo "$f" | sed "s|$HOME|~|g"); stderr $(wc -l < "$out/$name.stderr") lines, sha256 $(sha256sum < "$out/$name.stderr" | cut -c1-16)"
  grep -E '^# (kmatch|kbound|p10|MESA_SHADER_CACHE_DISABLE|total|validation|time|Rdna3|Xe2)|\| all \| cases' "$f" | sed 's/^/    /' | cut -c1-240
} >> "$log"
exit $rc
