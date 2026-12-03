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

More examples: [samples/README.md](samples/README.md).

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

## License

- Scripts, configuration examples, sample generator: [MIT](LICENSE)
- Documentation (READMEs, checklists, templates, prompts): [CC BY 4.0](LICENSE-docs)
- The book's text is not included and remains all rights reserved.

Issues and corrections are welcome.
