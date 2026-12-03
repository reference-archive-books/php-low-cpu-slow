#!/usr/bin/env bash
# 03_fpm_status.sh - Read the PHP-FPM status page and flag worker pressure.
#
# Book: Section 3.2, 10.4 and 12.4 (generalized).
#
# Usage:
#   03_fpm_status.sh [URL]          default: http://127.0.0.1:8081/fpm-status?json
#   03_fpm_status.sh -f FILE.json   read a saved status response (e.g. samples)
#   03_fpm_status.sh -w 5 [URL]     repeat every 5 seconds (Ctrl+C to stop)
#
# Requires pm.status_path in the pool and a LOCAL-ONLY web server location.
# See configs/nginx/fpm-status.conf.example. Never expose it publicly.
# A failed request alone does not tell you the pool's state.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

FILE= WAIT=
while getopts "f:w:h" o; do case $o in
  f) FILE=$OPTARG;; w) WAIT=$OPTARG;; *) sed -n '2,13p' "$0"; exit 1;; esac; done
shift $((OPTIND-1))
URL=${1:-http://127.0.0.1:8081/fpm-status?json}

show() {
  # The JSON is flat, so a small awk parser is enough (no jq needed).
  tr ',{}' '\n\n\n' | awk -F: '
    { k=$1; gsub(/^[ \t]*"|"[ \t]*$/,"",k); v=substr($0, index($0,":")+1); gsub(/^[ \t"]+|[ \t"]+$/,"",v); f[k]=v }
    END {
      split("pool|start since|accepted conn|listen queue|max listen queue|listen queue len|idle processes|active processes|total processes|max active processes|max children reached|slow requests", keys, "|")
      for (i=1; i in keys; i++) printf "%-22s %s\n", keys[i], f[keys[i]]
      print ""
      if (f["idle processes"]!="" && f["idle processes"]+0==0) print "! idle processes = 0: no worker is free right now"
      if (f["listen queue"]+0>0) print "! listen queue > 0: requests are waiting for a worker"
      print "max children reached / slow requests / max listen queue are CUMULATIVE since"
      print "the pool started (see start since). Compare two readings, and note restarts."
    }'
}
if [[ -n $FILE ]]; then show < "$FILE"; exit 0; fi
command -v curl >/dev/null || die "curl not installed"
while :; do
  echo "--- $(date '+%F %T')"; curl -fsS --max-time 5 "$URL" | show || echo "status request failed"
  [[ -n $WAIT ]] || break; sleep "$WAIT"
done
