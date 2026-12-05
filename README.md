# php-low-cpu-slow

Companion files for the book **Why Is My PHP Site Slow When CPU Usage Is Low?**
(NAR Series #1, Reference Archive).
[한국어 README](README.ko.md)

The book follows one production incident: a PHP site that slowed down while the
CPU was mostly idle, because PHP-FPM workers were busy waiting. This repository
turns the book's diagnostic flow into files you can use on your own servers:

- read-only diagnostic scripts for Nginx, PHP-FPM, MySQL, and sysstat logs
- configuration examples (PHP-FPM pool, local status page, upstream weights, log retention)
- checklists, an incident-record template, and AI prompt templates (English and Korean)
- synthetic sample logs so you can try every script without a server

**These files are generalized for reuse. They are not the exact commands or the
real output from the incident in the book.** The sample logs are invented.

## Quick start

```bash
git clone https://github.com/reference-archive-books/php-low-cpu-slow.git
cd php-low-cpu-slow
S=samples/synthetic
scripts/05_nginx_window.sh -d 05/Mar/2030 -s 08:30 -e 08:55 -r /api-n/notify/stream $S/WAS1/nginx/access.log-20300306.gz
```

Options and examples for every script: [Running the scripts](#running-the-scripts). About the samples: [samples/README.md](samples/README.md).

## What is here

| Path | Contents | Book |
|---|---|---|
| `scripts/01_system_now.sh` | live CPU, memory, swap activity, disk | 10.3, 12.3 |
| `scripts/02_sar_history.sh` | past window from sysstat files | Ch. 4, A.2 |
| `scripts/03_fpm_status.sh` | PHP-FPM status page with warnings | 3.2, 10.4, 12.4 |
| `scripts/04_fpm_warnings.sh` | `seems busy` / `max_children` / slow warnings in a window | 5.3, A.5 |
| `scripts/05_nginx_window.sh` | requests per minute, status codes, 499 by minute and route, top paths/IPs | Ch. 5, 7, A.3 |
| `scripts/06_slowlog_window.sh` | slowlog traces in a window, top scripts/functions, innermost frame | 6.2, A.6 |
| `scripts/07_mysql_window.sh` | MySQL error log by window, slow log entries | 12.8, A.7 |
| `scripts/08_compare_days.sh` | same window on two days | Ch. 9, 12.12 |
| `configs/` | `www.conf`, status page, upstream weights, retention examples | Ch. 3, 8, Closing Thoughts |
| `checklists/` | 10-minute triage, production checklist, before/after change | Ch. 10, 12 |
| `templates/` | incident record, facts vs hypotheses | 11.4, 11.6, 12.2, 12.13 |
| `ai-prompts/` | "next check" prompt, what to remove before sharing data | Ch. 11 |
| `samples/` | synthetic logs and their generator | Appendix A |

## Running the scripts

Only `01` runs without options. `02`-`08` need a **date, a time window, and log files**.
Run a script with no options, or with `-h`, to print its usage. Example: `scripts/05_nginx_window.sh -h`

| Script | Required | Common options |
|---|---|---|
| `01_system_now.sh` | nothing (run on the live server during the incident; ~15 s) | — |
| `02_sar_history.sh` | `-f` sysstat file (`saDD`), `-s`/`-e` start/end (`HH:MM:SS`) | `-a` every sample |
| `03_fpm_status.sh` | nothing (default `http://127.0.0.1:8081/fpm-status?json`) or a URL; a saved response with `-f FILE.json` | `-w 5` repeat every 5 s |
| `04_fpm_warnings.sh` | `-d` date (`05-Mar-2030`), `-s`/`-e` start/end (`HH:MM`), PHP-FPM error log | `-m` per-minute counts |
| `05_nginx_window.sh` | `-d` date (`05/Mar/2030`), `-s`/`-e`, Nginx access log | `-r` route for per-minute 499s, `-n` rows in top lists, `-i` full IPs |
| `06_slowlog_window.sh` | `-d` date (`05-Mar-2030`), `-s`/`-e`, PHP-FPM slowlog | `-p` count a function pattern, `-n`, `-o` save traces |
| `07_mysql_window.sh` | `errors` or `slow`, `-d` date (`2030-03-05`), `-w` window (`08:30-08:55`, repeatable), MySQL log | `-q` show first SQL line |
| `08_compare_days.sh` | `-s`/`-e`, `DATE1 FILE1 DATE2 FILE2` (dates as `05/Mar/2030`) | `-r` route |

Write dates **exactly as the log writes them** (Nginx `dd/Mon/yyyy`, PHP-FPM `dd-Mon-yyyy`,
MySQL `yyyy-mm-dd`). Log files can be plain or `.gz`.

### Try them on the sample logs

Run from the repository root.

```bash
S=samples/synthetic

# 03 read a saved status response
scripts/03_fpm_status.sh -f $S/WAS2/php-fpm/status-saturated.json

# 04 PHP-FPM warnings (one server at a time)
scripts/04_fpm_warnings.sh -d 05-Mar-2030 -s 08:30 -e 08:55 $S/WAS2/php-fpm/error.log

# 05 Nginx access log: requests and 499s per minute
scripts/05_nginx_window.sh -d 05/Mar/2030 -s 08:30 -e 08:55 -r /api-n/notify/stream $S/WAS1/nginx/access.log-20300306.gz

# 06 slowlog: where workers spent their time
scripts/06_slowlog_window.sh -d 05-Mar-2030 -s 08:30 -e 08:55 -p 'subscribeForStream()' $S/WAS2/php-fpm/www-slow.log-20300306.gz

# 07 MySQL error log (equal windows before/during/after) and slow log
scripts/07_mysql_window.sh errors -d 2030-03-05 -w 07:30-07:55 -w 08:30-08:55 -w 09:00-09:25 $S/WAS2/mysql/mysql_error.log
scripts/07_mysql_window.sh slow -d 2030-03-05 -w 08:30-08:55 $S/WAS2/mysql/mysql_slow.log

# 08 same window on two days
scripts/08_compare_days.sh -s 08:30 -e 08:55 -r /api-n/notify/stream \
  05/Mar/2030 $S/WAS1/nginx/access.log-20300306.gz 06/Mar/2030 $S/WAS1/nginx/access.log-20300307.gz
```

`01` and `02` have no sample run. `01` reads the server's current state, and the
sysstat `sa` files that `02` reads are binary, so the samples hold only `sar` output
text (`$S/WAS1/sar/sar_20300305.txt`). On a real server, for example:
`scripts/02_sar_history.sh -f /var/log/sa/sa05 -s 08:30:00 -e 08:55:59`
(`/var/log/sysstat/` on some distributions).

## Before you run anything in production

- All scripts are **read-only**. Still, read a script before running it on a production host.
- Match your log format. `scripts/lib/common.sh` assumes Nginx `combined`
  (`$1` IP, `$4` time, `$7` URI, `$9` status). Override with environment
  variables, e.g. `NGINX_STATUS_FIELD=10 scripts/05_nginx_window.sh ...`
- Filter by the timestamps **inside** the logs. A rotated file named `-20300306`
  usually holds the previous day.
- Check time zones (Nginx, PHP-FPM, MySQL 5.7+ may log in UTC).
- Run per server. Do not merge servers into one average.
- Never expose the PHP-FPM status page publicly.
- Output can contain IPs and URLs. Review it before sharing.

Requirements: bash, awk, gzip/zcat, grep, sort. `sysstat` for scripts 01-02,
`curl` for 03. Tested on Linux with bash 5.2, mawk 1.3.4, gawk 5.2, and sysstat 12.6.
Field positions in `sar` output differ between sysstat versions.

## Trying it on Windows

The scripts are Linux bash scripts; they do not run directly in Command Prompt or PowerShell.
Use one of these:

1. **WSL (recommended)**: Microsoft's built-in way to run real Linux (Ubuntu) inside Windows.
   Run `wsl --install` in an administrator PowerShell, restart, then open the Ubuntu terminal:
   ```bash
   sudo apt update && sudo apt install -y git sysstat curl
   cd ~ && git clone https://github.com/reference-archive-books/php-low-cpu-slow.git
   cd php-low-cpu-slow && scripts/04_fpm_warnings.sh -d 05-Mar-2030 -s 08:30 -e 08:55 samples/synthetic/WAS2/php-fpm/error.log
   ```
   Clone into your WSL home (`~`) rather than under `C:\` (`/mnt/c/...`): it is faster and avoids permission issues.
   `01` shows the WSL virtual machine itself, not Windows or your production server.
2. **Git Bash**: the bash that comes with Git for Windows. `03` (with `-f`) through `08` on the sample
   logs use only bash, awk, grep, sed, sort, and gzip, so they should work, but this is **not tested**.
   `01` and `02` need `sar`, `iostat`, and `free`, which Git Bash does not have.
3. **Cygwin**: a collection of Linux tools for Windows. Selecting the `bash`, `gawk`, `grep`, `sed`,
   `gzip`, and `curl` packages should give the same coverage as Git Bash, but this is **not tested**.
   WSL is simpler if you are starting fresh.

On a Windows clone, Git may convert line endings to CRLF, which causes errors such as
`pipefail: invalid option name`. The repository's `.gitattributes` keeps scripts in LF; if you
cloned before it existed, delete the folder and clone again.

## License

- Scripts, configuration examples, sample generator: [MIT](LICENSE)
- Documentation (READMEs, checklists, templates, prompts): [CC BY 4.0](LICENSE-docs)
- The book's text is not included and remains all rights reserved.

Issues and corrections are welcome.
