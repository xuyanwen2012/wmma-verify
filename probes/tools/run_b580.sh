#!/bin/bash
# Run one probe command on the local Arc B580 and append the invocation, exit code, the probe's
# header/dispatch/validation lines and its stderr line count to $RUNLOG (default OUTDIR/RUNS.txt).
# Usage (from probes/): [PROBE_ENV=INTEL_DEBUG=cs] tools/run_b580.sh OUTDIR [--validate] CMD
# stdout is discarded: every line the probe prints also goes to OUTDIR/<cmd>.txt (lines printed
# before that file opens are written at its top as "# setup: ..."). stderr (driver output, e.g.
# the INTEL_DEBUG=cs dump, or a panic) is kept in OUTDIR/<cmd>.stderr.
set -u
out=$1; shift
mkdir -p "$out"
log="${RUNLOG:-$out/RUNS.txt}"
env_extra=()
case "${PROBE_ENV:-}" in
  "") ;;
  INTEL_DEBUG=cs) env_extra=(INTEL_DEBUG=cs) ;;
  *) echo "PROBE_ENV may only be INTEL_DEBUG=cs" >&2; exit 2 ;;
esac
args=(--dev B580 --out "$out" "$@")
last="${@: -1}"; name="${last%%=*}"
{ echo "## $(date -u +%FT%TZ)"
  echo "\$ MESA_SHADER_CACHE_DISABLE=true ${env_extra[*]:+${env_extra[*]} }./target/release/probes ${args[*]} > /dev/null 2> $out/$name.stderr"; } >> "$log"
env MESA_SHADER_CACHE_DISABLE=true "${env_extra[@]}" ./target/release/probes "${args[@]}" > /dev/null 2> "$out/$name.stderr"
rc=$?
{ echo "  exit $rc; output $out/$name.txt; stderr $(wc -l < "$out/$name.stderr") lines, sha256 $(sha256sum < "$out/$name.stderr" | cut -c1-16)"
  grep -E '^# (probe|MESA_SHADER_CACHE_DISABLE|setup|dispatches|validation|inconsistent|time)|model mismatches' "$out/$name.txt" | sed 's/^/    /' | cut -c1-240; } >> "$log"
exit $rc
