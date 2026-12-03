#!/usr/bin/env bash
# 07_mysql_window.sh - Did database errors or slow queries rise in the window?
#
# Book: Section 12.8 and Appendix A.7 (generalized).
#
# Usage:
#   07_mysql_window.sh errors -d 2030-03-05 -w 07:30-07:55 -w 08:30-08:55 -w 09:00-09:25 FILE...
#   07_mysql_window.sh slow   -d 2030-03-05 -w 08:30-08:55 [-q] FILE...
#     errors  count error-log lines per window (compare equal-length windows
#             before, during and after the incident)
#     slow    count slow-log entries for the day and per window, and list
#             Query_time / Rows_examined for entries inside the windows
#     -q      also print the first line of each SQL statement (may contain data;
#             review before sharing)
#   Find the files with:
#     SHOW VARIABLES WHERE Variable_name IN ('log_error','slow_query_log_file','long_query_time');
#
# Time-format traps this script handles:
#   error log (5.6 style):  "2030-03-05  8:30:00 ..."   (hour padded with a space)
#   error log (5.7+):       "2030-03-05T08:30:00.123456Z ..."
#   slow log (5.6 style):   "# Time: 300305  8:39:17"   (YYMMDD, space-padded hour)
#   slow log (5.7+):        "# Time: 2030-03-05T08:39:17.123456Z"
# 5.7+ timestamps may be UTC (log_timestamps); convert your window if needed.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

MODE=${1:-}; shift || true
[[ $MODE == errors || $MODE == slow ]] || { sed -n '2,25p' "$0"; exit 1; }
DATE= WINS=() SQL=0
while getopts "d:w:qh" o; do case $o in
  d) DATE=$OPTARG;; w) WINS+=("$OPTARG");; q) SQL=1;; *) sed -n '2,25p' "$0"; exit 1;; esac; done
shift $((OPTIND-1))
[[ $DATE =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ && $# -gt 0 ]] || { sed -n '2,25p' "$0"; exit 1; }
for w in "${WINS[@]}"; do [[ $w =~ ^[0-2][0-9]:[0-5][0-9]-[0-2][0-9]:[0-5][0-9]$ ]] || die "window must be HH:MM-HH:MM (got '$w')"; done
W=$(IFS=,; echo "${WINS[*]:-}")

# Shared awk helpers: normalize "8:30:00" -> "08:30"
NORM='function hm(t,  a) { split(t, a, ":"); return sprintf("%02d:%02d", a[1], a[2]) }
BEGIN { nw=split(w, win, ","); for (i=1;i<=nw;i++) { split(win[i], p, "-"); ws[i]=p[1]; we[i]=p[2] } }'

if [[ $MODE == errors ]]; then
  [[ -n $W ]] || die "give at least one -w window"
  cat_any "$@" | awk -v d="$DATE" -v w="$W" "$NORM"'
    { if (index($1,"T")) { split($1, x, "T"); dd=x[1]; t=x[2] } else { dd=$1; t=$2 }
      if (dd!=d) next; m=hm(t)
      for (i=1;i<=nw;i++) if (m>=ws[i] && m<=we[i]) { c[i]++
        msg=$0; sub(/^[^[]*/, "", msg); sub(/[0-9]+ to db.*\(/, "N to db ... (", msg); k[i SUBSEP substr(msg,1,90)]++ } }
    END { for (i=1;i<=nw;i++) printf "%s  %s-%s  %6d lines\n", d, ws[i], we[i], c[i]+0
          print "\nmost common messages per window:"
          for (key in k) { split(key, q, SUBSEP); printf "  [%s-%s] %6d  %s\n", ws[q[1]], we[q[1]], k[key], q[2] } }' \
  | awk 'NR==1,/most common/ {print; next} {print | "sort -k1,1 -k2nr"}'
  echo; echo "Similar counts before, during and after mean the message did not start or surge with the incident."
else
  YYMMDD=${DATE:2:2}${DATE:5:2}${DATE:8:2}
  cat_any "$@" | awk -v d="$DATE" -v y="$YYMMDD" -v w="$W" -v sql="$SQL" "$NORM"'
    /^# Time: / { t=$0; sub(/^# Time: +/, "", t); inwin=0; cur=""
      if (index(t,"T")) { split(t, x, "T"); dd=x[1]; tm=x[2] }
      else { split(t, x, / +/); dd=(x[1]==y ? d : x[1]); tm=x[2] }
      if (dd!=d) next; day++; m=hm(tm)
      for (i=1;i<=nw;i++) if (m>=ws[i] && m<=we[i]) { c[i]++; inwin=1 }
      if (inwin) cur=m; next }
    inwin && /^# Query_time:/ { qt=$3; for (j=1;j<=NF;j++) if ($j=="Rows_examined:") re=$(j+1)
      line[++n]=sprintf("  %s  Query_time %s  Rows_examined %s", cur, qt, re); want=sql; next }
    inwin && want && !/^(#|SET timestamp|use )/ { line[n]=line[n] "\n      " substr($0,1,100); want=0 }
    END { printf "slow-log entries on %s: %d\n", d, day+0
          for (i=1;i<=nw;i++) printf "  window %s-%s: %d\n", ws[i], we[i], c[i]+0
          if (n) { print "\nentries inside the windows:"; for (i=1;i<=n;i++) print line[i] } }'
  echo; echo "A few slow queries can be worth fixing without being the main cause."
  echo "Compare their number and duration with how long workers were busy (06_slowlog_window.sh)."
fi
