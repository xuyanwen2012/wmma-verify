#!/bin/bash
# Item 9: run one probes command on the 780M host under the GPU lock, and append the exact
# invocation, the binary checksum, the lock file content and wait, the exit code, the output's
# header and validation lines and the stderr line count and checksum to $RUNLOG (default
# OUTDIR/RUNS.txt).
# Usage (from ~/wmma-verify-probes/item9/probes): [PROBE_ENV=RADV_DEBUG=shaders] ../run_780m.sh OUTDIR [--validate] [opts] CMD
# Adapted from item 4's run_780m.sh: paths under ~/wmma-verify-probes/item9, TMPDIR inside it;
# MESA_SHADER_CACHE_DISABLE=true always; the only other variable allowed is RADV_DEBUG=shaders
# (item 2's run_780m.sh), passed through PROBE_ENV. stdout is discarded (every line the probe
# prints also goes to OUTDIR/<cmd>.txt); stderr (the RADV_DEBUG=shaders dump, the @@ISA9 markers
# of `isadump`) is kept in OUTDIR/<cmd>.stderr.
set -u
LOCK="$HOME/.cache/gpu-lab/lock-00000000-c400-0000-0000-000000000000"
out=$1; shift
mkdir -p "$out" "$HOME/wmma-verify-probes/item9/tmp"
log="${RUNLOG:-$out/RUNS.txt}"
env_extra=()
case "${PROBE_ENV:-}" in
  "") ;;
  RADV_DEBUG=shaders) env_extra=(RADV_DEBUG=shaders) ;;
  *) echo "PROBE_ENV may only be RADV_DEBUG=shaders" >&2; exit 2 ;;
esac
args=(--dev 780m --out "$out" "$@")
last="${@: -1}"; name="${last%%=*}"
start=$(date +%s%N)
{
  echo "## $(date -u +%FT%TZ)"
  echo "  binary sha256 $(sha256sum target/release/probes | cut -c1-16), sources rsynced from the worktree (commit noted in docs/FINDINGS-item9.md)"
  echo "\$ cd ~/wmma-verify-probes/item9/probes"
  echo "\$ MESA_SHADER_CACHE_DISABLE=true ${env_extra[*]:+${env_extra[*]} }TMPDIR=~/wmma-verify-probes/item9/tmp flock ${LOCK/#$HOME/\~} timeout 3000 ./target/release/probes $(echo "${args[*]}" | sed "s|$HOME|~|g") > /dev/null 2> $(echo "$out/$name.stderr" | sed "s|$HOME|~|g")"
  echo "  lock file content before: '$(cat "$LOCK" 2>/dev/null)'"
} >> "$log"
env MESA_SHADER_CACHE_DISABLE=true "${env_extra[@]}" TMPDIR="$HOME/wmma-verify-probes/item9/tmp" flock "$LOCK" bash -c '
  echo "  lock acquired after $(( ($(date +%s%N) - '"$start"') / 1000000 )) ms" >> "'"$log"'"
  exec timeout 3000 ./target/release/probes "$@" > /dev/null 2> "'"$out/$name.stderr"'"' _ "${args[@]}"
rc=$?
f="$out/$name.txt"
{
  echo "  exit $rc; output $(echo "$f" | sed "s|$HOME|~|g"); stderr $(wc -l < "$out/$name.stderr") lines, sha256 $(sha256sum < "$out/$name.stderr" | cut -c1-16)"
  grep -E '^# (kmatch|isadump|MESA_SHADER_CACHE_DISABLE|total|validation|time|setup)|\| all \| cases' "$f" | sed 's/^/    /' | cut -c1-240
} >> "$log"
exit $rc
