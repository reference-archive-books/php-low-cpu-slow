#!/usr/bin/env bash
# 02_sar_history.sh - Look back at system resources for a PAST incident window.
#
# Book: Chapter 4 and Appendix A.2 (generalized).
#
# Usage:
#   02_sar_history.sh -f /var/log/sa/sa05 -s 08:30:00 -e 08:55:59 [-a]
#     -f  sysstat data file for the incident day (saDD, or saYYYYMMDD)
#     -s/-e  window (HH:MM:SS)
#     -a  print every sample, not only the Average lines
#
# Read sa files on the server that wrote them, or with a matching sysstat
# version. Column names differ slightly between versions.
set -euo pipefail
. "$(dirname "$0")/lib/common.sh"
command -v sar >/dev/null || die "sar not installed (package: sysstat)"

F= S= E= ALL=0
while getopts "f:s:e:ah" o; do case $o in
  f) F=$OPTARG;; s) S=$OPTARG;; e) E=$OPTARG;; a) ALL=1;; *) sed -n '2,14p' "$0"; exit 1;; esac; done
[[ -n $F && -n $S && -n $E ]] || { sed -n '2,14p' "$0"; exit 1; }
[[ -r $F ]] || die "cannot read $F"

run() {
  local title=$1; shift
  section "$title  (sar $* -f $F -s $S -e $E)"
  if [[ $ALL -eq 1 ]]; then sar "$@" -f "$F" -s "$S" -e "$E"
  else sar "$@" -f "$F" -s "$S" -e "$E" | awk 'NR<=3 || /^Average/'; fi
}
run "CPU: %iowait and %idle"                  -u
run "Load average and run queue"              -q
run "Memory (%memused may include cache)"     -r
run "Swap occupied"                           -S
run "Swap activity: pswpin/s pswpout/s"       -W
run "Disk: %util, await, queue size"          -d -p

cat <<'NOTE'

How to read it:
- High %idle and low %iowait make a CPU or disk bottleneck less likely.
- Compare load average with the CPU count, and look at runq-sz and blocked.
- Swap that is full (sar -S) but has ~0 activity (sar -W) is a risk to review,
  not proof of the current delay.
- sar samples every few minutes; it cannot rule out very short spikes.
- Check each server separately.
NOTE
