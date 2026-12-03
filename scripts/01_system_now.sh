#!/usr/bin/env bash
# 01_system_now.sh - Quick look at system-wide resources DURING an incident.
#
# Book: Section 10.3 and 12.3 (generalized).
# Usage: 01_system_now.sh            (takes about 15 seconds)
#
# Read-only. Uses uptime, sar, free, iostat when they are installed
# (sar/iostat come from the sysstat package).
# For an incident that has already ended, use 02_sar_history.sh instead.
set -uo pipefail
. "$(dirname "$0")/lib/common.sh"
have() { command -v "$1" >/dev/null 2>&1; }

section "uptime (load average 1/5/15 min) and CPU count"
uptime; echo "CPUs: $(nproc 2>/dev/null || echo '?')"

section "CPU (sar -u 1 5): look at %iowait and %idle, not only %user"
if have sar; then sar -u 1 5; else echo "sar not installed (package: sysstat)"; fi

section "Memory (free -h): look at 'available' and swap, not only 'free'"
free -h

section "Swap activity (sar -W 1 5): pswpin/s and pswpout/s"
if have sar; then sar -W 1 5; fi
echo "Swap that is merely occupied is not the same as swapping right now."

section "Disk (iostat -xz 1 5)"
if have iostat; then iostat -xz 1 5; else echo "iostat not installed (package: sysstat)"; fi
cat <<'NOTE'
The FIRST iostat report is the average since boot. Read the later reports
for the current one-second picture.

Low CPU usage does not mean the server is healthy. A smaller limited resource
(PHP-FPM workers, DB connections, external APIs, locks) can run out first.
Next: 03_fpm_status.sh and 04_fpm_warnings.sh
NOTE
