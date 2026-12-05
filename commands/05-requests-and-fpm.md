# Chapter 5. Comparing Request Volume with PHP-FPM State During the Incident (commands from the book)

These are the commands printed in *Why Is My PHP Site Slow When CPU Usage Is Low?*, copied **verbatim**. Paths, domains, and server names are anonymized exactly as in the book (`example.kr`, `/api-n/`, `WAS1`-`WAS3`). The book's actual output and results are not included (section titles are as in the book).

- **Book label**: the label printed right above the command (Command actually run, Illustrative example, etc.) and any [Retrospective verification] or [Illustrative example] tag that opens the section. "None" when the book has neither.
- **Try on samples**: run from the repository root against the synthetic logs in `samples/`. Normally only the date and file change; anything else is marked "Sample variant".
- Before using these in production, read [Before you run anything in production](../README.md#before-you-run-anything-in-production). To repeat a check across dates or servers, the wrappers in [`scripts/`](../README.md#running-the-scripts) are easier.

[한국어](./05-requests-and-fpm.ko.md) · [Index](../README.md#commands-from-the-book)

## 5.2 Request Counts Peaked Between 08:40 and 08:49

### Requests per minute

- Book label: [Retrospective verification]
- When: To see requests per minute and the peak minute in the incident window
- Change: the date `08/Sep/2026:08:`, the log file, and the minute range `$3>=30 && $3<=55`. With `-F:`, `$2` is the hour and `$3` the minute; `$4`, `$7`, and `$9` assume the Nginx `combined` format

```bash
zgrep '08/Sep/2026:08:' /var/log/nginx/example.kr.access.log-20260909.gz \
| awk -F: '$2=="08" && $3>=30 && $3<=55 {count[$2":"$3]++} END {for (t in count) print t, count[t]}' \
| sort
```

- Reading the result: Each line is `HH:MM count`. Line it up with PHP-FPM warning times. Nginx writes the access log when a response finishes, so long requests land in a later minute than they started.
- Try on samples:

  ```bash
  zgrep '05/Mar/2030:08:' samples/synthetic/WAS1/nginx/access.log-20300306.gz | awk -F: '$2=="08" && $3>=30 && $3<=55 {count[$2":"$3]++} END {for (t in count) print t, count[t]}' | sort
  ```

## 5.5 Request Counts Still Did Not Explain Everything

- Book label: Per-minute request counts by recorded timestamp — Nginx access log

The command in this section is the same as in [section 5.2](#52-request-counts-peaked-between-0840-and-0849).

### PHP-FPM warnings per server

- Book label: PHP-FPM warnings by server — PHP-FPM error.log on each server
- When: To line up PHP-FPM warnings per server minute by minute (Table 5-1 in the book)
- Change: the date `08-Sep-2026`, the hour `08`, the minute pattern `(3[0-9]|4[0-9]|5[0-5])` (minutes 30-55), and the error.log path (varies by distribution)

```bash
zgrep -h -E '08-Sep-2026 08:(3[0-9]|4[0-9]|5[0-5])' /var/log/php-fpm/error.log* \
| grep -Ei 'max_children|seems busy'
```

- Reading the result: Run it on each server and note which warnings appear in which minute. No warning is not proof that the pool had headroom.
- Try on samples:

  ```bash
  zgrep -h -E '05-Mar-2030 08:(3[0-9]|4[0-9]|5[0-5])' samples/synthetic/WAS1/php-fpm/error.log | grep -Ei 'max_children|seems busy'
  ```
