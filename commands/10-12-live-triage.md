# Chapters 10 and 12. Ten-Minute Triage and Production Checklist (commands from the book)

These are the commands printed in *Why Is My PHP Site Slow When CPU Usage Is Low?*, copied **verbatim**. Paths, domains, and server names are anonymized exactly as in the book (`example.kr`, `/api-n/`, `WAS1`-`WAS3`). The book's actual output and results are not included (section titles are as in the book).

- **Book label**: the label printed right above the command (Command actually run, Illustrative example, etc.) and any [Retrospective verification] or [Illustrative example] tag that opens the section. "None" when the book has neither.
- **Try on samples**: run from the repository root against the synthetic logs in `samples/`. Normally only the date and file change; anything else is marked "Sample variant".
- Before using these in production, read [Before you run anything in production](../README.md#before-you-run-anything-in-production). To repeat a check across dates or servers, the wrappers in [`scripts/`](../README.md#running-the-scripts) are easier.

[한국어](./10-12-live-triage.ko.md) · [Index](../README.md#commands-from-the-book)

## 10.3 Minutes 2–4: Check CPU, Memory, Load, and Disk for Major Bottlenecks

### Quick system-resource check

- Book label: Illustrative example
- When: To check quickly, during an incident, for a major CPU, memory, load, or disk bottleneck
- Change: nothing (`sar -u 1 5` takes five 1-second samples)

```bash
uptime
sar -u 1 5
free -h
iostat -xz 1 5
```

- Reading the result: Read load average from `uptime` against the CPU count (`nproc`). `sar -u`: `%idle` and `%iowait`; `free -h`: `available` and swap; `iostat -xz`: `%util` and `await`. Ignore the first `iostat` report, which averages since boot.
- Try on samples: Runs against a live server, so there is no sample.

## 10.4 Minutes 4–6: Check Whether the PHP-FPM Worker Pool Is Blocked

### Query the PHP-FPM status page

- Book label: Illustrative example
- When: To read current worker state from the PHP-FPM status page
- Change: the address, port, and path; `pm.status_path` and an internal-only location must already exist (`configs/nginx/fpm-status.conf.example`)

```bash
curl -s 'http://127.0.0.1:8081/fpm-status?json'
```

- Reading the result: Read `active`, `idle`, `total processes`, and `listen queue`. `max children reached` and `slow requests` are cumulative since start, so compare two readings. A failed request alone says nothing about FPM's state.
- Try on samples: Sample variant: opens a saved example response instead of querying a server (compare with `status-normal.json`).

  ```bash
  cat samples/synthetic/WAS2/php-fpm/status-saturated.json
  ```

### Worker-shortage warnings in the current log

- Book label: None
- When: To find worker-shortage warnings in the current PHP-FPM log
- Change: the error.log path

```bash
grep -Ei 'seems busy|max_children' /var/log/php-fpm/error.log
```

- Reading the result: Check each line's date and time; older warnings are mixed in.
- Try on samples:

  ```bash
  grep -Ei 'seems busy|max_children' samples/synthetic/WAS2/php-fpm/error.log
  ```

## 10.5 Minutes 6–8: Examine the Database and Nginx Together

### Running database queries

- Book label: Illustrative example
- When: To see long-running queries or piled-up connections in the database now
- Change: the account and target (`-u`, `-h`, etc.)

```bash
mysql -e 'SHOW FULL PROCESSLIST;'
```

- Reading the result: Read `Time` together with `Command` and `State`; for `Sleep` it is idle time. Look for running (`Query`) statements with large `Time` and many connections in the same `State`. Seeing other accounts' sessions needs the `PROCESS` privilege.
- Try on samples: Runs against a live database, so there is no sample.

### Status codes in the last 1,000 lines

- Book label: Illustrative example
- When: To skim the status-code mix of recent requests
- Change: the log file, line count, and status field `$9`

```bash
tail -n 1000 /var/log/nginx/example.kr.access.log | awk '{count[$9]++} END {for (code in count) print code, count[code]}' | sort -k2nr
```

- Reading the result: `status count`. The last 1,000 lines are only a sample; judge increases by comparing equal-length windows.
- Try on samples: Sample variant: the sample is gzipped, so it is piped through `zcat`.

  ```bash
  zcat samples/synthetic/WAS1/nginx/access.log-20300306.gz | tail -n 1000 | awk '{count[$9]++} END {for (code in count) print code, count[code]}' | sort -k2nr
  ```

## 10.6 Minutes 8–10: Locate Workers in the slowlog

### Recent slowlog

- Book label: Illustrative example
- When: To see where workers are sitting in recent slowlog traces
- Change: the slowlog path and line count

```bash
tail -n 100 /var/log/php-fpm/www-slow.log
```

- Reading the result: Check whether the same top frame repeats across traces; if so, that call path is what to examine next.
- Try on samples: Sample variant: the sample is gzipped, so it is piped through `zcat`.

  ```bash
  zcat samples/synthetic/WAS2/php-fpm/www-slow.log-20300306.gz | tail -n 100
  ```

## 12.3 First Checklist: System-Wide Resources

- Book label: Illustrative read-only commands

The command in this section is the same as in [section 10.3](#103-minutes-24-check-cpu-memory-load-and-disk-for-major-bottlenecks).

## 12.4 Second Checklist: PHP-FPM Workers

- Book label: 

The command in this section is the same as in [section 10.4](#104-minutes-46-check-whether-the-php-fpm-worker-pool-is-blocked).

## 12.6 Third Checklist: Examine User Request Outcomes in Nginx

### Status codes across the access log

- Book label: Illustrative example — status distribution in the current access log
- When: To see the status-code mix across the current access log
- Change: the log file and status field `$9`

```bash
awk '{count[$9]++} END {for (code in count) print code, count[code]}' /var/log/nginx/example.kr.access.log | sort -k2nr
```

- Reading the result: `status count`, largest first. Files cover different time spans, so filter by time when comparing.
- Try on samples: Sample variant: the sample is gzipped, so it is piped through `zcat`.

  ```bash
  zcat samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk '{count[$9]++} END {for (code in count) print code, count[code]}' | sort -k2nr
  ```

## 12.8 Fifth Checklist: Is the Database Holding Workers?

- Book label: Illustrative read-only command

The command in this section is the same as in [section 10.5](#105-minutes-68-examine-the-database-and-nginx-together).

## 12.11 Command-Execution Safety Checklist

### Check PHP-FPM config syntax

- Book label: None
- When: To check syntax after editing PHP-FPM config, before reloading
- Change: the binary name (`php-fpm8.2 -t` etc. on some distributions)

```bash
php-fpm -t
```

- Reading the result: Reload only after `test is successful`. It checks syntax, not whether the values are sensible.
- Try on samples: Runs against a live server, so there is no sample.
