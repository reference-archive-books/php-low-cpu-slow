# Appendix A. Command Logs (commands from the book)

These are the commands printed in *Why Is My PHP Site Slow When CPU Usage Is Low?*, copied **verbatim**. Paths, domains, and server names are anonymized exactly as in the book (`example.kr`, `/api-n/`, `WAS1`-`WAS3`). The book's actual output and results are not included (section titles are as in the book).

- **Book label**: the label printed right above the command (Command actually run, Illustrative example, etc.) and any [Retrospective verification] or [Illustrative example] tag that opens the section. "None" when the book has neither.
- **Try on samples**: run from the repository root against the synthetic logs in `samples/`. Normally only the date and file change; anything else is marked "Sample variant".
- Before using these in production, read [Before you run anything in production](../README.md#before-you-run-anything-in-production). To repeat a check across dates or servers, the wrappers in [`scripts/`](../README.md#running-the-scripts) are easier.

[한국어](./A-command-logs.ko.md) · [Index](../README.md#commands-from-the-book)

## A.1.1 Checking the Kernel Log

### Kernel log

- Book label: Command actually run
- When: To check for kernel events (OOM, disk or network errors) in the window
- Change: the `--since`/`--until` times

```bash
journalctl -k --since "2026-09-08 08:30:00" --until "2026-09-08 08:55:59"
```

- Reading the result: `-k` reads the current boot only; if the server rebooted after the window, add a boot selector such as `-b -1`. `-- No entries --` means no kernel messages in the boot and window queried. Records from earlier boots survive only with persistent journald storage.
- Try on samples: The journal is binary, so the sample holds output text only: `less samples/synthetic/WAS1/journal/journalctl_20300305.txt`

## A.1.2 Checking systemd Warnings

### systemd warnings

- Book label: Command actually run
- When: To check for system messages at warning level or above in the window
- Change: the `--since`/`--until` times

```bash
journalctl --since "2026-09-08 08:30:00" --until "2026-09-08 08:55:59" -p warning
```

- Reading the result: Decide separately whether each service is on the web request path; appearing at the same time is not causation.
- Try on samples: The journal is binary, so the sample holds output text only: `less samples/synthetic/WAS1/journal/journalctl_20300305.txt`

## A.2.1 CPU Utilization

### CPU utilization

- Book label: Command actually run
- When: To view CPU use over a window wider than the incident
- Change: the 08 in `sa08` (day of month) and the `-s`/`-e` times; some distributions use `/var/log/sysstat/`

```bash
sar -u -f /var/log/sa/sa08 -s 08:25:00 -e 09:00:00
```

- Reading the result: High `%idle` and low `%iowait` throughout suggest the server's CPU as a whole was not saturated. It is an average, so one saturated core can hide (`sar -P ALL`), and `%iowait` is not disk latency; read it with `-d`.
- Try on samples: `sa` files are binary, so the samples hold output text only: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.2.2 Load Average and Run Queue

### Load average and run queue

- Book label: Command actually run
- When: To view load average and the run queue
- Change: the 08 in `sa08` (day of month) and the `-s`/`-e` times; some distributions use `/var/log/sysstat/`

```bash
sar -q -f /var/log/sa/sa08 -s 08:25:00 -e 09:00:00
```

- Reading the result: Compare `runq-sz` and `ldavg-1` with the CPU count and read `blocked` (waiting on I/O) separately. Linux load counts I/O-waiting processes, so high load is not proof of a CPU bottleneck.
- Try on samples: `sa` files are binary, so the samples hold output text only: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.2.3 Memory

### Memory

- Book label: Command actually run
- When: To view memory use in the window
- Change: the 08 in `sa08` (day of month) and the `-s`/`-e` times; some distributions use `/var/log/sysstat/`

```bash
sar -r -f /var/log/sa/sa08 -s 08:30:00 -e 08:55:59
```

- Reading the result: Read the available-memory column (`kbavail` in newer sysstat), not just `%memused`; whether page cache counts as used depends on the sysstat version.
- Try on samples: `sa` files are binary, so the samples hold output text only: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.2.4 Swap Usage

### Swap usage

- Book label: Command actually run
- When: To see how full swap was
- Change: the 08 in `sa08` (day of month) and the `-s`/`-e` times; some distributions use `/var/log/sysstat/`

```bash
sar -S -f /var/log/sa/sa08 -s 08:30:00 -e 08:55:59
```

- Reading the result: `%swpused` may reflect old evictions; whether pages are moving now is what `-W` shows next.
- Try on samples: `sa` files are binary, so the samples hold output text only: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.2.5 Actual Swap I/O

### Actual swap I/O

- Book label: Command actually run
- When: To see whether swap I/O actually happened
- Change: the 08 in `sa08` (day of month) and the `-s`/`-e` times; some distributions use `/var/log/sysstat/`

```bash
sar -W -f /var/log/sa/sa08 -s 08:30:00 -e 08:55:59
```

- Reading the result: Near-zero `pswpin/s` and `pswpout/s` mean there was little swap traffic then, however full swap was. It is not proof that swap played no part in the delay.
- Try on samples: `sa` files are binary, so the samples hold output text only: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.2.6 Disk I/O

### Disk I/O

- Book label: None
- When: To view per-device disk utilization and wait
- Change: the 08 in `sa08` (day of month) and the `-s`/`-e` times; some distributions use `/var/log/sysstat/`

```bash
sar -d -p -f /var/log/sa/sa08 -s 08:30:00 -e 08:55:59
```

- Reading the result: Look for a device with high `%util` and `await` throughout the window. `-p` prints readable device names.
- Try on samples: `sa` files are binary, so the samples hold output text only: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.2.7 Cross-Checking WAS2 and WAS3

### WAS2 and WAS3 averages

- Book label: Command actually run
- When: To compare other servers quickly using one average line per metric
- Change: the 08 in `sa08` (day of month) and the `-s`/`-e` times; some distributions use `/var/log/sysstat/`

```bash
sar -u -f /var/log/sa/sa08 -s 08:30:00 -e 08:56:00 | grep Average
sar -r -f /var/log/sa/sa08 -s 08:30:00 -e 08:56:00 | grep Average
sar -S -f /var/log/sa/sa08 -s 08:30:00 -e 08:56:00 | grep Average
sar -W -f /var/log/sa/sa08 -s 08:30:00 -e 08:56:00 | grep Average
sar -d -p -f /var/log/sa/sa08 -s 08:30:00 -e 08:56:00 | grep Average
```

- Reading the result: Run on each server and compare only the `Average:` lines. Averages hide short spikes, so reread full output for any outlier server.
- Try on samples: `sa` files are binary, so the samples hold output text only: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## A.3.1 Total Requests

### Total requests

- Book label: Command actually run
- When: To count all requests in the window
- Change: the date `08/Sep/2026:08:`, the log file, and the minute range `$3>=30 && $3<=55`. With `-F:`, `$2` is the hour and `$3` the minute; `$4`, `$7`, and `$9` assume the Nginx `combined` format

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | wc -l
```

- Reading the result: Prints one number, the denominator for ratios such as 499s.
- Try on samples:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | wc -l
  ```

## A.3.2 Requests per Minute

### Requests per minute

- Book label: Command actually run
- When: To see requests per minute (one-line form of 5.2)
- Change: the date `08/Sep/2026:08:`, the log file, and the minute range `$3>=30 && $3<=55`. With `-F:`, `$2` is the hour and `$3` the minute; `$4`, `$7`, and `$9` assume the Nginx `combined` format

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{count[substr($4,14,5)]++} END {for (t in count) print t, count[t]}' | sort
```

- Reading the result: Each line is `HH:MM count`.
- Try on samples:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{count[substr($4,14,5)]++} END {for (t in count) print t, count[t]}' | sort
  ```

## A.3.3 HTTP Status Counts

### HTTP status counts

- Book label: Command actually run
- When: To see the status-code mix in the window
- Change: the date `08/Sep/2026:08:`, the log file, and the minute range `$3>=30 && $3<=55`. With `-F:`, `$2` is the hour and `$3` the minute; `$4`, `$7`, and `$9` assume the Nginx `combined` format

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{count[$9]++} END {for (code in count) print code, count[code]}' | sort -k2nr
```

- Reading the result: `status count`, largest first. Read 499 and 5xx together.
- Try on samples:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{count[$9]++} END {for (code in count) print code, count[code]}' | sort -k2nr
  ```

## A.3.4 Per-Minute 499 Distribution

### Per-minute 499s

- Book label: Command actually run
- When: To see the per-minute distribution of 499s
- Change: the date `08/Sep/2026:08:`, the log file, and the minute range `$3>=30 && $3<=55`. With `-F:`, `$2` is the hour and `$3` the minute; `$4`, `$7`, and `$9` assume the Nginx `combined` format

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9==499 {count[substr($4,14,5)]++} END {for (t in count) print t, count[t]}' | sort
```

- Reading the result: Each line is `HH:MM count`; read it beside requests per minute.
- Try on samples:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9==499 {count[substr($4,14,5)]++} END {for (t in count) print t, count[t]}' | sort
  ```

## A.3.5 Routes with 499 Entries

### Routes with 499s

- Book label: Command actually run
- When: To see which routes the 499s came from
- Change: the date `08/Sep/2026:08:`, the log file, and the minute range `$3>=30 && $3<=55`. With `-F:`, `$2` is the hour and `$3` the minute; `$4`, `$7`, and `$9` assume the Nginx `combined` format

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9==499' | sed -n 's/.*[?&]route=\([^& " ]*\).*/\1/p' | sort | uniq -c | sort -nr | head -30
```

- Reading the result: `count route`, largest first.
- Try on samples: Routes in the sample log are `%2F`-encoded and print that way.

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9==499' | sed -n 's/.*[?&]route=\([^& " ]*\).*/\1/p' | sort | uniq -c | sort -nr | head -30
  ```

## A.3.6 Most Requested URLs

### Most requested URLs

- Book label: Command actually run
- When: To see the most requested URLs
- Change: the date `08/Sep/2026:08:`, the log file, and the minute range `$3>=30 && $3<=55`. With `-F:`, `$2` is the hour and `$3` the minute; `$4`, `$7`, and `$9` assume the Nginx `combined` format

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{print $7}' | sed 's/?[^ ]*//' | sort | uniq -c | sort -nr | head -30
```

- Reading the result: `count path`. A front controller puts `index.php` on top.
- Try on samples:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{print $7}' | sed 's/?[^ ]*//' | sort | uniq -c | sort -nr | head -30
  ```

## A.3.7 Checking for a Single-IP Traffic Surge

### Single-IP surge check

- Book label: Command actually run
- When: To check whether a single IP flooded the server
- Change: the date `08/Sep/2026:08:`, the log file, and the minute range `$3>=30 && $3<=55`. With `-F:`, `$2` is the hour and `$3` the minute; `$4`, `$7`, and `$9` assume the Nginx `combined` format

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{print $1}' | sort | uniq -c | sort -nr | head -30
```

- Reading the result: `count IP`. One dominant IP suggests a bot or attack; behind a proxy or NAT one IP can be many users. The output contains real IPs, so remove them before sharing.
- Try on samples:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{print $1}' | sort | uniq -c | sort -nr | head -30
  ```

## A.4 Nginx Error Log: Was There Direct Evidence of an Nginx-Layer Error?

### Error-log line count

- Book label: Command actually run
- When: To count Nginx error-log lines in the window
- Change: the date `2026/09/08 08:`, the log file, and the time range

```bash
zgrep '2026/09/08 08:' /var/log/nginx/example.kr.error.log-20260909.gz | awk '$2 >= "08:30:00" && $2 <= "08:55:59"' | wc -l
```

- Reading the result: Prints one number; the content (next commands) matters more than the count.
- Try on samples:

  ```bash
  zgrep '2030/03/05 08:' samples/synthetic/WAS1/nginx/error.log-20300306.gz | awk '$2 >= "08:30:00" && $2 <= "08:55:59"' | wc -l
  ```

### Error-log lines

- Book label: None
- When: To read Nginx error-log lines in the window
- Change: the date, log file, and time range

```bash
zgrep '2026/09/08 08:' /var/log/nginx/example.kr.error.log-20260909.gz | awk '$2 >= "08:30:00" && $2 <= "08:55:59"'
```

- Reading the result: Decide whether repeated messages relate to the request path (for example, requests for missing static files).
- Try on samples:

  ```bash
  zgrep '2030/03/05 08:' samples/synthetic/WAS1/nginx/error.log-20300306.gz | awk '$2 >= "08:30:00" && $2 <= "08:55:59"'
  ```

### Incident-relevant errors only

- Book label: Rechecking only errors relevant to the incident
- When: To filter only incident-relevant errors such as upstream and timeout
- Change: the date, log file, time range, and keywords

```bash
zgrep '2026/09/08 08:' /var/log/nginx/example.kr.error.log-20260909.gz | awk '$2 >= "08:30:00" && $2 <= "08:55:59"' | grep -Ei 'upstream|fastcgi|timed out|timeout|connect\(\) failed|connection refused|prematurely closed|no live upstreams|too many open files|worker_connections'
```

- Reading the result: No output means no matching lines in that file and window; it does not prove the upstream was fast.
- Try on samples: The only upstream timeout (07:12) is outside the window, so empty output is expected.

  ```bash
  zgrep '2030/03/05 08:' samples/synthetic/WAS1/nginx/error.log-20300306.gz | awk '$2 >= "08:30:00" && $2 <= "08:55:59"' | grep -Ei 'upstream|fastcgi|timed out|timeout|connect\(\) failed|connection refused|prematurely closed|no live upstreams|too many open files|worker_connections'
  ```

## A.5.1 Rechecking Current PHP-FPM Settings

### Current PHP-FPM settings

- Book label: Command actually run
- When: To view the current slowlog and worker-limit settings in one go
- Change: the config path

```bash
grep -E '^[[:space:]]*(slowlog|request_slowlog_timeout|pm\.max_children|pm\.max_requests)' \
/etc/php-fpm.d/www.conf
```

- Reading the result: Check whether `slowlog`, `request_slowlog_timeout`, `pm.max_children`, and `pm.max_requests` match across servers.
- Try on samples: Runs on the repository's example config instead of a sample log.

  ```bash
  grep -E '^[[:space:]]*(slowlog|request_slowlog_timeout|pm\.max_children|pm\.max_requests)' configs/php-fpm/www.conf.example
  ```

## A.5.2 Checking Worker-Pool Warnings

### Worker-pool warnings

- Book label: Command actually run
- When: To view worker-pool warnings with their idle and total counts
- Change: the date `08-Sep-2026`, the hour `08`, the minute pattern `(3[0-9]|4[0-9]|5[0-5])` (minutes 30-55), and the error.log path (varies by distribution)

```bash
zgrep -h -E '08-Sep-2026 08:(3[0-9]|4[0-9]|5[0-5])' \
/var/log/php-fpm/error.log* \
| grep -Ei 'seems busy|max_children|idle|total children'
```

- Reading the result: `there are N idle, and M total children` in `seems busy` lines shows the headroom at that moment. Run on each server.
- Try on samples:

  ```bash
  zgrep -h -E '05-Mar-2030 08:(3[0-9]|4[0-9]|5[0-5])' samples/synthetic/WAS2/php-fpm/error.log | grep -Ei 'seems busy|max_children|idle|total children'
  ```

## A.6 PHP-FPM slowlog: Where Were Workers Spending Time?

### Extract the window's slowlog

- Book label: Extracting the incident-window slowlog
- When: To extract only the window's traces from the slowlog into a file
- Change: the date `08-Sep-2026`, time range, input, and output file; `substr($0,14,8)` assumes the `[08-Sep-2026 08:30:01]` format

```bash
zcat /var/log/php-fpm/www-slow.log-20260909.gz \
| awk '/^\[08-Sep-2026 / {t=substr($0,14,8); keep=(t>="08:30:00" && t<="08:55:59")} keep' \
> /tmp/fpm_slow_0830_0855.log
```

- Reading the result: Writes a file and prints nothing; the following commands read it.
- Try on samples:

  ```bash
  zcat samples/synthetic/WAS2/php-fpm/www-slow.log-20300306.gz | awk '/^\[05-Mar-2030 / {t=substr($0,14,8); keep=(t>="08:30:00" && t<="08:55:59")} keep' > /tmp/fpm_slow_0830_0855.log
  ```

### Total trace count

- Book label: Total slow-trace count
- When: To count traces in the extracted window
- Change: the date `08-Sep-2026`

```bash
grep -c '^\[08-Sep-2026 ' /tmp/fpm_slow_0830_0855.log
```

- Reading the result: Prints one number; compare across servers.
- Try on samples: Run the previous command first.

  ```bash
  grep -c '^\[05-Mar-2030 ' /tmp/fpm_slow_0830_0855.log
  ```

### Trace count for the suspect function

- Book label: Stream-path trace count
- When: To count traces containing the suspect function
- Change: replace `subscribeForStream()` with your suspect function

```bash
grep -c 'subscribeForStream()' /tmp/fpm_slow_0830_0855.log
```

- Reading the result: Prints one number; compare with the total trace count.
- Try on samples: Run this section's first (extraction) command first.

  ```bash
  grep -c 'subscribeForStream()' /tmp/fpm_slow_0830_0855.log
  ```

## A.6.3 Recurring Scripts and Functions

### Recurring scripts and functions

- Book label: Command actually run
- When: To count recurring scripts and functions in traces
- Change: the input file

```bash
grep '^script_filename = ' /tmp/fpm_slow_0830_0855.log \
| sed 's#^script_filename = ##' | sort | uniq -c | sort -nr | head -20
grep -oE '\] [A-Za-z0-9_:>-]+\(\)' /tmp/fpm_slow_0830_0855.log \
| sed 's/^] //' | sort | uniq -c | sort -nr | head -20
```

- Reading the result: The first prints `count script`, the second `count function`. The function count includes every frame, so the whole call path rises together.
- Try on samples: First command only. Run the A.6 extraction command first.

  ```bash
  grep '^script_filename = ' /tmp/fpm_slow_0830_0855.log | sed 's#^script_filename = ##' | sort | uniq -c | sort -nr | head -20
  ```

## A.7 MySQL: Checking Database Errors and Slow Queries

### MySQL log settings

- Book label: Checking log settings
- When: To check, inside MySQL, whether the error and slow query logs are on, where they are, and the threshold
- Change: nothing

```bash
SHOW VARIABLES WHERE Variable_name IN ('log_error','slow_query_log','slow_query_log_file','long_query_time');
```

- Reading the result: Check `slow_query_log` is `ON` and the `long_query_time` value. Queries under the threshold are normally absent from the slow log (unless `log_queries_not_using_indexes` is on).
- Try on samples: SQL run in MySQL, so there is no sample.

## A.7.1 MySQL Error Log: Many Warnings Do Not Establish a Cause

### MySQL error-log count in the window

- Book label: Checking the incident window
- When: To count MySQL error-log lines in the window
- Change: the date `2026-09-08`, hour `8`, minute pattern, and log path; MySQL 5.7+ writes `2026-09-08T08:30:00` and may use UTC

```bash
grep -E '^2026-09-08 +8:(3[0-9]|4[0-9]|5[0-5]):' \
/var/log/mysql_error.log | wc -l
```

- Reading the result: Prints one number, meaningful only against other windows (next command).
- Try on samples:

  ```bash
  grep -E '^2030-03-05 +8:(3[0-9]|4[0-9]|5[0-5]):' samples/synthetic/WAS2/mysql/mysql_error.log | wc -l
  ```

### Before, during, and after

- Book label: Comparing equal-length windows before, during, and after the incident
- When: To compare MySQL error-log counts in equal windows before, during, and after
- Change: the date and the three windows

```bash
grep -E '^2026-09-08 +7:(3[0-9]|4[0-9]|5[0-5]):' /var/log/mysql_error.log | wc -l
grep -E '^2026-09-08 +8:(3[0-9]|4[0-9]|5[0-5]):' /var/log/mysql_error.log | wc -l
grep -E '^2026-09-08 +9:(0[0-9]|1[0-9]|2[0-5]):' /var/log/mysql_error.log | wc -l
```

- Reading the result: Similar counts mean logging did not rise in the window. The command counts lines, not message types, so open the lines to compare what they say.
- Try on samples: Sample variant: the three lines are folded into one loop.

  ```bash
  for h in '7:(3[0-9]|4[0-9]|5[0-5])' '8:(3[0-9]|4[0-9]|5[0-5])' '9:(0[0-9]|1[0-9]|2[0-5])'; do grep -E "^2030-03-05 +$h:" samples/synthetic/WAS2/mysql/mysql_error.log | wc -l; done
  ```

## A.7.2 Slow Query Log: Slow Queries Existed but Were Not the Main Cause

### Slow queries for the day

- Book label: None
- When: To count slow-query entries for the day
- Change: the date `260908` (YYMMDD); MySQL 5.7+ writes `# Time: 2026-09-08T08:39:17`

```bash
grep -c '^# Time: 260908' /var/log/mysql_slow.log
```

- Reading the result: Prints one number.
- Try on samples:

  ```bash
  grep -c '^# Time: 300305' samples/synthetic/WAS2/mysql/mysql_slow.log
  ```

### Slow queries in the window

- Book label: None
- When: To find the line numbers of slow queries in the window
- Change: the date, hour/minute pattern, and log path

```bash
grep -n -E '^# Time: 260908 +8:(3[0-9]|4[0-9]|5[0-5]):' \
/var/log/mysql_slow.log
```

- Reading the result: `line:# Time: ...`. Open the file at that line to read the query and `Query_time`.
- Try on samples:

  ```bash
  grep -n -E '^# Time: 300305 +8:(3[0-9]|4[0-9]|5[0-5]):' samples/synthetic/WAS2/mysql/mysql_slow.log
  ```
