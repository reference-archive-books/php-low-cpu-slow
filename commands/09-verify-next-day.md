# Chapter 9. Did the Changes Help? Verifying the Same Time Window (commands from the book)

These are the commands printed in *Why Is My PHP Site Slow When CPU Usage Is Low?*, copied **verbatim**. Paths, domains, and server names are anonymized exactly as in the book (`example.kr`, `/api-n/`, `WAS1`-`WAS3`). The book's actual output and results are not included (section titles are as in the book).

- **Book label**: the label printed right above the command (Command actually run, Illustrative example, etc.) and any [Retrospective verification] or [Illustrative example] tag that opens the section. "None" when the book has neither.
- **Try on samples**: run from the repository root against the synthetic logs in `samples/`. Normally only the date and file change; anything else is marked "Sample variant".
- Before using these in production, read [Before you run anything in production](../README.md#before-you-run-anything-in-production). To repeat a check across dates or servers, the wrappers in [`scripts/`](../README.md#running-the-scripts) are easier.

[한국어](./09-verify-next-day.ko.md) · [Index](../README.md#commands-from-the-book)

## 9.2 Rechecking PHP-FPM Warnings First

### Next-day PHP-FPM warnings

- Book label: Command actually run · [Retrospective verification]
- When: To check whether PHP-FPM warnings dropped in the same window the day after the change
- Change: the date `09-Sep-2026`, the hour `08`, the minute pattern `(3[0-9]|4[0-9]|5[0-5])` (minutes 30-55), and the error.log path (varies by distribution)

```bash
zgrep -h -E '09-Sep-2026 08:(3[0-9]|4[0-9]|5[0-5])' /var/log/php-fpm/error.log* | grep -Ei 'max_children|seems busy'
```

- Reading the result: Run on each server and compare warning types and counts with the incident day. Check that traffic was comparable (9.3) before calling it an improvement.
- Try on samples: The sample PHP-FPM error.log has no next-day lines.

## 9.3 Could Lower Traffic Explain the Improvement?

### Next-day total requests and status codes

- Book label: Commands actually run · [Retrospective verification]
- When: To compare total requests and status codes in the same window before and after the change (was it just lower traffic?)
- Change: the date `09/Sep/2026:08:`, the log file, and the minute range `$3>=30 && $3<=55`. With `-F:`, `$2` is the hour and `$3` the minute; `$4`, `$7`, and `$9` assume the Nginx `combined` format. The first command extracts the minute with `split($4, t, ":")`

```bash
zgrep '09/Sep/2026:08:' \
/var/log/nginx/example.kr.access.log-20260910.gz \
| awk '
{
    split($4, t, ":")
    minute = t[3] + 0
    if (minute >= 30 && minute <= 55)
        count++
}
END { print count }
'

zgrep '09/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260910.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '{count[$9]++} END {for (code in count) print code, count[code]}' | sort -k2nr
```

- Reading the result: The first prints the window total; the second prints `status count`. Count the incident day the same way and compare.
- Try on samples: Sample variant: first command only, joined onto one line.

  ```bash
  zgrep '06/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300307.gz | awk '{ split($4, t, ":"); minute = t[3] + 0; if (minute >= 30 && minute <= 55) count++ } END { print count }'
  ```

## 9.4 Both Total 499 Counts and Minute-Level Spikes Fell

### Next-day 499s per minute

- Book label: Command actually run · [Retrospective verification]
- When: To see whether 499s still cluster in particular minutes the day after
- Change: the date `09/Sep/2026:08:`, the log file, and the minute range `$3>=30 && $3<=55`. With `-F:`, `$2` is the hour and `$3` the minute; `$4`, `$7`, and `$9` assume the Nginx `combined` format

```bash
zgrep '09/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260910.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9 == 499 {count[substr($4,14,5)]++} END {for (t in count) print t, count[t]}' | sort
```

- Reading the result: Each line is `HH:MM count`. Compare the peak and spread with the incident day's per-minute 499s (7.4).
- Try on samples:

  ```bash
  zgrep '06/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300307.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9 == 499 {count[substr($4,14,5)]++} END {for (t in count) print t, count[t]}' | sort
  ```

## 9.5 Separating /sms/stream Again

### Next-day 499 routes

- Book label: Command actually run · [Retrospective verification]
- When: To split the next day's 499s by route again
- Change: the date `09/Sep/2026:08:`, the log file, and the minute range `$3>=30 && $3<=55`. With `-F:`, `$2` is the hour and `$3` the minute; `$4`, `$7`, and `$9` assume the Nginx `combined` format

```bash
zgrep '09/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260910.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9 == 499' | sed -n 's/.*[?&]route=\([^& " ]*\).*/\1/p' | sort | uniq -c | sort -nr | head -30
```

- Reading the result: `count route`. Compare with the incident day (7.5): did the suspect route's 499s fall, and what about the others?
- Try on samples: Routes in the sample log are `%2F`-encoded and print that way.

  ```bash
  zgrep '06/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300307.gz | awk -F: '$2=="08" && $3>=30 && $3<=55' | awk '$9 == 499' | sed -n 's/.*[?&]route=\([^& " ]*\).*/\1/p' | sort | uniq -c | sort -nr | head -30
  ```
