#!/usr/bin/env bash
# 08_compare_days.sh - Compare the same time window on two days (before/after a change).
#
# Book: Chapter 9 and Section 12.12 (generalized).
#
# Usage:
#   08_compare_days.sh -s 08:30 -e 08:55 [-r ROUTE] DATE1 FILE1 DATE2 FILE2
#     DATE as written in the access log (dd/Mon/yyyy); FILE plain or .gz
#   Example:
#     08_compare_days.sh -s 08:30 -e 08:55 -r /api-n/notify/stream \
#       05/Mar/2030 access.log-20300306.gz 06/Mar/2030 access.log-20300307.gz
#
# Similar request totals do not mean the request mix and concurrency were the
# same. Read this together with PHP-FPM warnings for both days.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"

S= E= ROUTE=
while getopts "s:e:r:h" o; do case $o in
  s) S=$OPTARG;; e) E=$OPTARG;; r) ROUTE=$OPTARG;; *) sed -n '2,15p' "$0"; exit 1;; esac; done
shift $((OPTIND-1))
[[ -n $S && -n $E && $# -eq 4 ]] || { sed -n '2,15p' "$0"; exit 1; }
check_hhmm "$S"; check_hhmm "$E"

summary() { # DATE FILE -> "total peak peakmin 499 5xx route499"
  cat_any "$2" | awk -v d="$1" -v s="$S" -v e="$E" -v tf="$NGINX_TIME_FIELD" -v sf="$NGINX_STATUS_FIELD" \
      -v uf="$NGINX_URL_FIELD" -v rp="$ROUTE_PARAM" -v want="$ROUTE" '
    function route(u,  r) { if (rp!="" && match(u, "[?&]" rp "=[^& \"]*")) { r=substr(u,RSTART,RLENGTH)
        sub(/^[?&][^=]*=/,"",r); gsub(/%2[Ff]/,"/",r); return r } sub(/\?.*/,"",u); return u }
    { t=$tf; sub(/^\[/,"",t); if (substr(t,1,length(d))!=d) next
      m=substr(t,length(d)+2,5); if (m<s || m>e) next
      n++; pm[m]++; if ($sf==499) { c++; if (want!="" && route($uf)==want) r++ } if ($sf ~ /^5/) x++ }
    END { for (m in pm) if (pm[m]>pk) { pk=pm[m]; pkm=m }
          printf "%d %d %s %d %d %d\n", n, pk, (pkm==""?"-":pkm), c, x, r }'
}
read -r T1 P1 M1 C1 X1 R1 < <(summary "$1" "$2")
read -r T2 P2 M2 C2 X2 R2 < <(summary "$3" "$4")
pct() { awk -v a="$1" -v b="$2" 'BEGIN { if (b>0) printf "%.2f%%", a*100/b; else printf "-" }'; }

printf '%-26s %16s %16s\n' "window $S-$E" "$1" "$3"
printf '%-26s %16d %16d\n' "requests" "$T1" "$T2"
printf '%-26s %16s %16s\n' "busiest minute" "$P1 @$M1" "$P2 @$M2"
printf '%-26s %16d %16d\n' "HTTP 499" "$C1" "$C2"
printf '%-26s %16s %16s\n' "499 share" "$(pct "$C1" "$T1")" "$(pct "$C2" "$T2")"
printf '%-26s %16d %16d\n' "HTTP 5xx" "$X1" "$X2"
[[ -n $ROUTE ]] && printf '%-26s %16d %16d\n' "499 on route" "$R1" "$R2"
echo
echo "For per-minute detail, run 05_nginx_window.sh on each day."
