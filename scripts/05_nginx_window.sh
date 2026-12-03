#!/usr/bin/env bash
# 05_nginx_window.sh - How did user requests end during an incident window?
#
# Book: Chapters 5, 7, 9 and Appendix A.3 (generalized; not the exact commands
# or output from the incident).
#
# Usage:
#   05_nginx_window.sh -d 05/Mar/2030 -s 08:30 -e 08:55 [-r ROUTE] [-n 20] [-i] FILE...
#     -d  date as written in the access log (dd/Mon/yyyy)
#     -s  start minute (HH:MM, inclusive)   -e  end minute (HH:MM, inclusive)
#     -r  route to separate per minute (e.g. /api-n/notify/stream)
#     -n  rows in "top" lists (default 20)
#     -i  show full client IPs (default: last octet masked)
#   FILE can be plain or .gz (rotated logs). Filter by the timestamps INSIDE the
#   log, not by the file name.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

DATE= START= END= ROUTE= TOP=20 SHOWIP=0
while getopts "d:s:e:r:n:ih" o; do case $o in
  d) DATE=$OPTARG;; s) START=$OPTARG;; e) END=$OPTARG;; r) ROUTE=$OPTARG;;
  n) TOP=$OPTARG;; i) SHOWIP=1;; *) sed -n '2,20p' "$0"; exit 1;; esac; done
shift $((OPTIND-1))
[[ -n $DATE && -n $START && -n $END && $# -gt 0 ]] || { sed -n '2,20p' "$0"; exit 1; }
check_hhmm "$START"; check_hhmm "$END"

TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT
# Keep only lines in the window: "[05/Mar/2030:08:30:01" -> date + HH:MM
cat_any "$@" | awk -v tf="$NGINX_TIME_FIELD" -v d="$DATE" -v s="$START" -v e="$END" '
  { t=$tf; sub(/^\[/,"",t); if (substr(t,1,length(d))!=d) next
    hm=substr(t,length(d)+2,5); if (hm>=s && hm<=e) print }' > "$TMP"

TOTAL=$(wc -l < "$TMP")
section "Window $DATE $START-$END"
echo "total requests: $TOTAL"
[[ $TOTAL -gt 0 ]] || { echo "no lines matched; check -d format and NGINX_TIME_FIELD"; exit 0; }

# route extraction shared by several sections
ROUTE_AWK='
function route(u,   r) {
  if (rp != "" && match(u, "[?&]" rp "=[^& \"]*")) {
    r = substr(u, RSTART, RLENGTH); sub(/^[?&][^=]*=/, "", r)
    gsub(/%2[Ff]/, "/", r); return r }
  sub(/\?.*/, "", u); return u }'

section "Requests per minute (total / 499${ROUTE:+ / 499 on $ROUTE})"
awk -v tf="$NGINX_TIME_FIELD" -v sf="$NGINX_STATUS_FIELD" -v uf="$NGINX_URL_FIELD" \
    -v rp="$ROUTE_PARAM" -v want="$ROUTE" -v d="$DATE" "$ROUTE_AWK"'
  { t=$tf; sub(/^\[/,"",t); m=substr(t,length(d)+2,5); tot[m]++
    if ($sf==499) { c[m]++; if (want!="" && route($uf)==want) r[m]++ } }
  END { for (m in tot) printf "%s %7d %6d%s\n", m, tot[m], c[m]+0, (want!="" ? sprintf(" %6d", r[m]+0) : "") }' "$TMP" | sort

section "Peak minutes"
awk -v tf="$NGINX_TIME_FIELD" -v sf="$NGINX_STATUS_FIELD" -v d="$DATE" '
  { t=$tf; sub(/^\[/,"",t); m=substr(t,length(d)+2,5); tot[m]++; if ($sf==499) c[m]++ }
  END { for (m in tot) { if (tot[m]>bt) {bt=tot[m]; bm=m}; if (c[m]>bc) {bc=c[m]; cm=m} }
        printf "busiest minute: %s (%d requests)\n", bm, bt
        if (bc>0) printf "most 499s:      %s (%d)\n", cm, bc }' "$TMP"

section "HTTP status counts"
awk -v sf="$NGINX_STATUS_FIELD" -v n="$TOTAL" '{ c[$sf]++ }
  END { for (s in c) printf "%s %8d %6.2f%%\n", s, c[s], c[s]*100/n }' "$TMP" | sort -k2nr
awk -v sf="$NGINX_STATUS_FIELD" '$sf ~ /^50[234]$/ {g++} END {printf "502/503/504 total: %d\n", g+0}' "$TMP"

section "Routes with 499 (top $TOP)"
awk -v sf="$NGINX_STATUS_FIELD" -v uf="$NGINX_URL_FIELD" -v rp="$ROUTE_PARAM" "$ROUTE_AWK"'
  $sf==499 { c[route($uf)]++; n++ }
  END { for (r in c) printf "%7d %5.1f%% %s\n", c[r], c[r]*100/n, r }' "$TMP" | sort -nr | head -n "$TOP"

section "Most requested paths, query string removed (top $TOP)"
awk -v uf="$NGINX_URL_FIELD" '{ u=$uf; sub(/\?.*/,"",u); c[u]++ }
  END { for (u in c) printf "%7d %s\n", c[u], u }' "$TMP" | sort -nr | head -n "$TOP"
echo "(a front controller such as index.php hides many features; see the route list above)"

section "Top client IPs (top 5)"
awk -v f="$NGINX_IP_FIELD" -v n="$TOTAL" -v show="$SHOWIP" '{ c[$f]++ }
  END { for (ip in c) { o=ip; if (!show) sub(/[.:][^.:]*$/, ".x", o)
        printf "%7d %5.2f%% %s\n", c[ip], c[ip]*100/n, o } }' "$TMP" | sort -nr | head -n 5
