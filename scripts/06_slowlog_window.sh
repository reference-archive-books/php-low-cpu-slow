#!/usr/bin/env bash
# 06_slowlog_window.sh - Where were PHP-FPM workers spending time?
#
# Book: Section 6.2, 10.6 and Appendix A.6 (generalized).
#
# Usage:
#   06_slowlog_window.sh -d 05-Mar-2030 -s 08:30 -e 08:55 [-p PATTERN] [-n 15] [-o OUT] FILE...
#     -p  count traces containing PATTERN (e.g. 'subscribeForStream()')
#     -o  also save the extracted traces to OUT (choose a path you own, e.g. /tmp/...)
#   FILE: e.g. /var/log/php-fpm/www-slow.log* (plain or .gz). Run once per server.
#
# A trace appears when a request is still running after request_slowlog_timeout.
# Its presence alone does not prove the request was abnormal.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DATE= START= END= PAT= TOP=15 OUT=
while getopts "d:s:e:p:n:o:h" o; do case $o in
  d) DATE=$OPTARG;; s) START=$OPTARG;; e) END=$OPTARG;; p) PAT=$OPTARG;;
  n) TOP=$OPTARG;; o) OUT=$OPTARG;; *) sed -n '2,15p' "$0"; exit 1;; esac; done
shift $((OPTIND-1))
[[ -n $DATE && -n $START && -n $END && $# -gt 0 ]] || { sed -n '2,15p' "$0"; exit 1; }
check_hhmm "$START"; check_hhmm "$END"

TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT
# A trace starts with "[05-Mar-2030 08:30:00]  [pool www] pid 123" and runs to the next one.
cat_any "$@" | awk -v d="$DATE" -v s="$START" -v e="$END" '
  /^\[[0-9][0-9]-[A-Z][a-z][a-z]-[0-9][0-9][0-9][0-9] / {
    hm=substr($0, length(d)+3, 5); keep=(substr($0,2,length(d))==d && hm>=s && hm<=e) }
  keep' > "$TMP"
[[ -n $OUT ]] && cp "$TMP" "$OUT" && echo "saved traces to $OUT"

HDR='^\[[0-9][0-9]-[A-Z][a-z][a-z]-[0-9]{4} '
N=$(grep -cE "$HDR" "$TMP" || true)
section "Window $DATE $START-$END"
echo "slow traces: $N"
[[ $N -gt 0 ]] || exit 0
if [[ -n $PAT ]]; then
  # count traces (not lines) that contain the pattern
  M=$(awk -v p="$PAT" '/^\[[0-9][0-9]-/ {if (hit) c++; hit=0} index($0,p) {hit=1} END {if (hit) c++; print c+0}' "$TMP")
  awk -v n="$N" -v m="$M" -v p="$PAT" 'BEGIN {printf "traces containing %s: %d (%.1f%%), other: %d\n", p, m, m*100/n, n-m}'
fi

section "script_filename (top $TOP)"
grep '^script_filename = ' "$TMP" | sed 's/^script_filename = //' | sort | uniq -c | sort -nr | head -n "$TOP"
echo "(a front controller such as index.php does not identify the endpoint; read the stack)"

section "Functions in stacks (top $TOP)"
grep -oE '\] [A-Za-z0-9_:>-]+\(\)' "$TMP" | sed 's/^\] //' | sort | uniq -c | sort -nr | head -n "$TOP"

section "Innermost frame of each trace (where the worker was waiting)"
awk '/^\[[0-9][0-9]-/ {want=1; next} want && /^\[0x/ {sub(/^\[0x[0-9a-f]+\] /,""); print; want=0}' "$TMP" | sort | uniq -c | sort -nr | head -n "$TOP"
