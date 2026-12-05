# Chapter 6. Which Requests Were Holding Workers for So Long? (commands from the book)

These are the commands printed in *Why Is My PHP Site Slow When CPU Usage Is Low?*, copied **verbatim**. Paths, domains, and server names are anonymized exactly as in the book (`example.kr`, `/api-n/`, `WAS1`-`WAS3`). The book's actual output and results are not included (section titles are as in the book).

- **Book label**: the label printed right above the command (Command actually run, Illustrative example, etc.) and any [Retrospective verification] or [Illustrative example] tag that opens the section. "None" when the book has neither.
- **Try on samples**: run from the repository root against the synthetic logs in `samples/`. Normally only the date and file change; anything else is marked "Sample variant".
- Before using these in production, read [Before you run anything in production](../README.md#before-you-run-anything-in-production). To repeat a check across dates or servers, the wrappers in [`scripts/`](../README.md#running-the-scripts) are easier.

[한국어](./06-slowlog.ko.md) · [Index](../README.md#commands-from-the-book)

## 6.2 Finding Long-Running Requests in the PHP-FPM slowlog

### Slow-warning count

- Book label: None
- When: To count requests that exceeded the slowlog threshold in the window
- Change: the date `08-Sep-2026`, the hour `08`, the minute pattern `(3[0-9]|4[0-9]|5[0-5])` (minutes 30-55), and the error.log path (varies by distribution)

```bash
zgrep -h -E '08-Sep-2026 08:(3[0-9]|4[0-9]|5[0-5])' /var/log/php-fpm/error.log* \
| grep -F 'executing too slow' \
| wc -l
```

- Reading the result: Prints one number. `executing too slow` is logged only when `request_slowlog_timeout` is set.
- Try on samples:

  ```bash
  zgrep -h -E '05-Mar-2030 08:(3[0-9]|4[0-9]|5[0-5])' samples/synthetic/WAS2/php-fpm/error.log | grep -F 'executing too slow' | wc -l
  ```

### Slow warnings by route

- Book label: None
- When: To see which route (feature) the slow requests clustered on
- Change: the date `08-Sep-2026`, the hour `08`, the minute pattern `(3[0-9]|4[0-9]|5[0-5])` (minutes 30-55), and the error.log path (varies by distribution). Without a front controller, extract the path instead of `route=`

```bash
zgrep -h -E '08-Sep-2026 08:(3[0-9]|4[0-9]|5[0-5])' /var/log/php-fpm/error.log* \
| grep -F 'executing too slow' \
| sed -n 's/.*[?&]route=\([^&"]*\).*/\1/p' \
| sort \
| uniq -c \
| sort -nr
```

- Reading the result: `count route`, largest first. A single dominant route points at that feature's code path; an even spread points at a shared bottleneck such as the database.
- Try on samples: Routes in the sample log are `%2F`-encoded and print that way.

  ```bash
  zgrep -h -E '05-Mar-2030 08:(3[0-9]|4[0-9]|5[0-5])' samples/synthetic/WAS2/php-fpm/error.log | grep -F 'executing too slow' | sed -n 's/.*[?&]route=\([^&"]*\).*/\1/p' | sort | uniq -c | sort -nr
  ```

### Check slowlog settings

- Book label: None
- When: To check whether the slowlog is enabled, its threshold, and its file
- Change: the config paths (Debian/Ubuntu use `/etc/php/<version>/fpm/`)

```bash
grep -R -E '^[[:space:]]*(request_slowlog_timeout|slowlog)[[:space:]]*=' \
/etc/php-fpm.conf /etc/php-fpm.d/*.conf
```

- Reading the result: No output means the searched files have no such directive. Check that it is the active pool config and that `request_slowlog_timeout` is greater than 0. The `slowlog` path is the file the next command reads.
- Try on samples: Runs on the repository's example config instead of a sample log.

  ```bash
  grep -R -E '^[[:space:]]*(request_slowlog_timeout|slowlog)[[:space:]]*=' configs/php-fpm/www.conf.example
  ```

### Read one slowlog trace

- Book label: None
- When: To pull one trace out of the slowlog by line number
- Change: the file name and line range (find the trace's line numbers with `grep -n` first)

```bash
zcat /var/log/php-fpm/www-slow.log-20260909.gz \
| sed -n '53597,53603p'
```

- Reading the result: The top frame is where the worker was when it crossed the threshold; lines below are its callers. One trace does not prove the whole duration was spent there.
- Try on samples: Sample variant: the line range is changed to the sample's first trace (lines 1-7).

  ```bash
  zcat samples/synthetic/WAS2/php-fpm/www-slow.log-20300306.gz | sed -n '1,7p'
  ```
