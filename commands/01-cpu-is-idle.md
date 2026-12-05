# Chapter 1. Why Is the Site Slow When the CPU Is Mostly Idle? (commands from the book)

These are the commands printed in *Why Is My PHP Site Slow When CPU Usage Is Low?*, copied **verbatim**. Paths, domains, and server names are anonymized exactly as in the book (`example.kr`, `/api-n/`, `WAS1`-`WAS3`). The book's actual output and results are not included (section titles are as in the book).

- **Book label**: the label printed right above the command (Command actually run, Illustrative example, etc.) and any [Retrospective verification] or [Illustrative example] tag that opens the section. "None" when the book has neither.
- **Try on samples**: run from the repository root against the synthetic logs in `samples/`. Normally only the date and file change; anything else is marked "Sample variant".
- Before using these in production, read [Before you run anything in production](../README.md#before-you-run-anything-in-production). To repeat a check across dates or servers, the wrappers in [`scripts/`](../README.md#running-the-scripts) are easier.

[한국어](./01-cpu-is-idle.ko.md) · [Index](../README.md#commands-from-the-book)

## 1.4 Reconstructing an Incident That Had Already Ended

### CPU, memory, and disk for a past window

- Book label: [Illustrative example]
- When: To replay CPU, memory, and disk state for an incident that has already ended, from sysstat records
- Change: the 08 in `sa08` (day of month) and the `-s`/`-e` times; some distributions use `/var/log/sysstat/`

```bash
sar -u -f /var/log/sa/sa08 -s 08:30:00 -e 08:55:59
sar -r -f /var/log/sa/sa08 -s 08:30:00 -e 08:55:59
sar -d -p -f /var/log/sa/sa08 -s 08:30:00 -e 08:55:59
```

- Reading the result: `-u`: `%idle` and `%iowait`; `-r`: memory use and available memory; `-d`: per-device `%util` and `await`. Look for saturation that lasts through the window, not a single sample. Confirm which date `sa08` actually holds.
- Try on samples: `sa` files are binary, so the samples hold output text only: `less samples/synthetic/WAS1/sar/sar_20300305.txt`

## 1.5 The CPU Was Mostly Idle, but PHP-FPM Was Busy

### PHP-FPM worker-shortage warnings

- Book label: None
- When: To see whether PHP-FPM logged worker-shortage warnings in the window
- Change: the date `08-Sep-2026`, the hour `08`, the minute pattern `(3[0-9]|4[0-9]|5[0-5])` (minutes 30-55), and the error.log path (varies by distribution)

```bash
zgrep -h -E '08-Sep-2026 08:(3[0-9]|4[0-9]|5[0-5])' /var/log/php-fpm/error.log* \
| grep -Ei 'max_children|busy|seems busy'
```

- Reading the result: `seems busy` means idle workers ran low and FPM is spawning more; `server reached pm.max_children` means it hit the cap and cannot add more. Run it on each server separately.
- Try on samples:

  ```bash
  zgrep -h -E '05-Mar-2030 08:(3[0-9]|4[0-9]|5[0-5])' samples/synthetic/WAS2/php-fpm/error.log | grep -Ei 'max_children|busy|seems busy'
  ```

## 4.3 Why I Started with CPU, Memory, and Disk I/O

The command in this section is the same as in [section 1.4](#14-reconstructing-an-incident-that-had-already-ended).
