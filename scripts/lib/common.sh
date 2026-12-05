#!/usr/bin/env bash
# Shared settings for the diagnostic scripts.
# All scripts in this repository are READ-ONLY: they never write to log
# directories, change configuration, or restart services.
#
# Adjust these to match YOUR nginx log_format before use.
# The defaults match the "combined" format:
#   $1 client IP, $4 [dd/Mon/yyyy:HH:MM:SS, $7 request URI, $9 status
: "${NGINX_IP_FIELD:=1}"
: "${NGINX_TIME_FIELD:=4}"
: "${NGINX_URL_FIELD:=7}"
: "${NGINX_STATUS_FIELD:=9}"
# Query-string parameter that carries the route in a front-controller app
# (e.g. /api-n/index.php?route=%2Fapi-n%2Fusers). Leave empty to use the path.
: "${ROUTE_PARAM:=route}"

die() { echo "error: $*" >&2; exit 1; }

# Print plain or gzip-compressed files to stdout (zcat -f passes plain text through).
cat_any() { zcat -f -- "$@"; }

# Validate HH:MM
check_hhmm() { [[ "$1" =~ ^[0-2][0-9]:[0-5][0-9]$ ]] || die "time must be HH:MM (got '$1')"; }

# First N lines, like head -n N, but reads all input so that with
# "set -o pipefail" the upstream sort never fails with SIGPIPE (exit 141).
top_n() { awk -v n="$1" 'NR<=n'; }

section() { printf '\n== %s ==\n' "$*"; }
