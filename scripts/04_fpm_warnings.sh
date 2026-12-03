#!/usr/bin/env bash
# 04_fpm_warnings.sh - Was the PHP-FPM pool under pressure in the window?
#
# Book: Section 5.3, 10.4 and Appendix A.5 (generalized).
#
# Usage:
#   04_fpm_warnings.sh -d 05-Mar-2030 -s 08:30 -e 08:55 [-m] FILE...
#     -d  date as written in the PHP-FPM error log (dd-Mon-yyyy)
#     -s/-e  window in HH:MM (inclusive)
#     -m  also print per-minute counts
#   FILE: e.g. /var/log/php-fpm/error.log* (plain or .gz). Run once per server;
#   do not merge servers into one number.
#
# Note: the current error.log may still contain warnings from earlier days.
# This script filters by the date and time written on each line.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DATE= START= END= PERMIN=0
while getopts "d:s:e:mh" o; do case $o in
  d) DATE=$OPTARG;; s) START=$OPTARG;; e) END=$OPTARG;; m) PERMIN=1;;
  *) sed -n '2,17p' "$0"; exit 1;; esac; done
shift $((OPTIND-1))
[[ -n $DATE && -n $START && -n $END && $# -gt 0 ]] || { sed -n '2,17p' "$0"; exit 1; }
check_hhmm "$START"; check_hhmm "$END"

cat_any "$@" | awk -v d="$DATE" -v s="$START" -v e="$END" -v pm="$PERMIN" '
  # line: [05-Mar-2030 08:38:59] WARNING: [pool www] ...
  substr($0,1,1)=="[" && substr($0,2,length(d))==d {
    hm=substr($0, length(d)+3, 5); if (hm<s || hm>e) next
    if ($0 ~ /seems busy/) {
      busy++; bm[hm]++
      if (match($0, /there are [0-9]+ idle/)) { x=substr($0,RSTART+10,RLENGTH-15)+0
        if (minidle=="" || x<minidle) { minidle=x; minidle_t=hm } }
      if (match($0, /and [0-9]+ total children/)) { y=substr($0,RSTART+4,RLENGTH-19)+0
        if (y>maxtot) { maxtot=y; maxtot_t=hm } }
    } else if ($0 ~ /reached pm\.max_children/) {
      lim++; lm[hm]++
      if (match($0, /setting \([0-9]+\)/)) limval=substr($0,RSTART+9,RLENGTH-10)
    } else if ($0 ~ /executing too slow/) { slow++; sm[hm]++ }
    if (first=="" ) first=hm; last=hm
  }
  END {
    printf "window: %s %s-%s\n", d, s, e
    printf "seems busy warnings:            %d\n", busy+0
    if (minidle!="") printf "  lowest idle in those lines:   %d (at %s)\n", minidle, minidle_t
    if (maxtot>0)    printf "  highest total children:       %d (at %s)\n", maxtot, maxtot_t
    printf "pm.max_children reached:        %d%s\n", lim+0, (limval!="" ? " (limit " limval ")" : "")
    printf "\"executing too slow\" warnings:  %d\n", slow+0
    if (pm) { print "\nminute  busy  limit  slow"; fflush()
      for (m in bm) all[m]=1; for (m in lm) all[m]=1; for (m in sm) all[m]=1
      cmd="sort"; for (m in all) printf "%s %5d %6d %5d\n", m, bm[m]+0, lm[m]+0, sm[m]+0 | cmd; close(cmd) }
  }'

cat <<'NOTE'

How to read it:
- "seems busy" means the pool had too few idle workers and was spawning more.
- "reached pm.max_children" means the ceiling itself was hit.
- "executing too slow" lines are requests over request_slowlog_timeout.
  Normal long-lived requests (SSE, long polling) also appear here.
NOTE
