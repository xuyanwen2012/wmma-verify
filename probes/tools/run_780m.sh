#!/bin/bash
# Run one probe command on the 780M host under the GPU lock, and append the exact invocation,
# the time spent waiting for the lock, the exit code, the probe's own header/dispatch/validation
# lines and its stderr line count to $RUNLOG (default OUTDIR/RUNS.txt).
# Usage (from ~/wmma-verify-probes/probes): [PROBE_ENV=RADV_DEBUG=shaders] ../run_780m.sh OUTDIR [--validate] CMD
# stdout is discarded: every line the probe prints also goes to OUTDIR/<cmd>.txt (lines printed
# before that file opens are written at its top as "# setup: ..."). stderr (driver output, e.g.
# the RADV_DEBUG=shaders dump, or a panic) is kept in OUTDIR/<cmd>.stderr.
set -u
LOCK="$HOME/.cache/gpu-lab/lock-00000000-c400-0000-0000-000000000000"
out=$1; shift
mkdir -p "$out"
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
  echo "\$ cd ~/wmma-verify-probes/probes"
  echo "\$ MESA_SHADER_CACHE_DISABLE=true ${env_extra[*]:+${env_extra[*]} }flock ${LOCK/#$HOME/\~} timeout 3000 ./target/release/probes $(echo "${args[*]}" | sed "s|$HOME|~|g") > /dev/null 2> $(echo "$out/$name.stderr" | sed "s|$HOME|~|g")"
  echo "  lock file content before: '$(cat "$LOCK" 2>/dev/null)'"
} >> "$log"
env MESA_SHADER_CACHE_DISABLE=true "${env_extra[@]}" flock "$LOCK" bash -c '
  echo "  lock acquired after $(( ($(date +%s%N) - '"$start"') / 1000000 )) ms" >> "'"$log"'"
  exec timeout 3000 ./target/release/probes "$@" > /dev/null 2> "'"$out/$name.stderr"'"' _ "${args[@]}"
rc=$?
f="$out/$name.txt"
{
  echo "  exit $rc; output $(echo "$f" | sed "s|$HOME|~|g"); stderr $(wc -l < "$out/$name.stderr") lines, sha256 $(sha256sum < "$out/$name.stderr" | cut -c1-16)"
  grep -E '^# (probe|MESA_SHADER_CACHE_DISABLE|setup|dispatches|validation|inconsistent|time)|model mismatches|STRICT' "$f" | sed 's/^/    /' | cut -c1-240
} >> "$log"
exit $rc
