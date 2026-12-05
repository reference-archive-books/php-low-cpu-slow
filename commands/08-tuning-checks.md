# Chapter 8. Was Raising max_children Enough? (commands from the book)

These are the commands printed in *Why Is My PHP Site Slow When CPU Usage Is Low?*, copied **verbatim**. Paths, domains, and server names are anonymized exactly as in the book (`example.kr`, `/api-n/`, `WAS1`-`WAS3`). The book's actual output and results are not included (section titles are as in the book).

- **Book label**: the label printed right above the command (Command actually run, Illustrative example, etc.) and any [Retrospective verification] or [Illustrative example] tag that opens the section. "None" when the book has neither.
- **Try on samples**: run from the repository root against the synthetic logs in `samples/`. Normally only the date and file change; anything else is marked "Sample variant".
- Before using these in production, read [Before you run anything in production](../README.md#before-you-run-anything-in-production). To repeat a check across dates or servers, the wrappers in [`scripts/`](../README.md#running-the-scripts) are easier.

[한국어](./08-tuning-checks.ko.md) · [Index](../README.md#commands-from-the-book)

## 8.2 Comparing the Physical Resources of the Three Servers

### Check pm settings

- Book label: None
- When: To compare pm settings across servers
- Change: the config path (include every pool file)

```bash
grep -E '^[[:space:]]*pm[[:space:]]*=|^[[:space:]]*pm\.(max_children|start_servers|min_spare_servers|max_spare_servers|max_requests)[[:space:]]*=' /etc/php-fpm.d/www.conf
```

- Reading the result: Run on each server and tabulate `pm`, `max_children`, the spare values, and `max_requests`. Different warnings on different servers often start with different settings.
- Try on samples: Runs on the repository's example config instead of a sample log.

  ```bash
  grep -E '^[[:space:]]*pm[[:space:]]*=|^[[:space:]]*pm\.(max_children|start_servers|min_spare_servers|max_spare_servers|max_requests)[[:space:]]*=' configs/php-fpm/www.conf.example
  ```

## 8.4 Measuring Worker Memory on WAS2 Before Raising max_children to 350

### Average worker memory

- Book label: Command actually run
- When: To measure per-worker memory before raising `max_children`
- Change: the pool name `pool www` and the process name `php-fpm` (`php-fpm8.2` etc. on some distributions)

```bash
ps --no-headers -o rss,cmd -C php-fpm | awk '/pool www/ {sum+=$1;n++} END {printf "children=%d avg=%.1fMB total=%.1fGB\n", n, sum/n/1024, sum/1024/1024}'
```

- Reading the result: `children` is the count at that moment, not the peak. Check that `avg × added workers` fits in free memory. RSS counts shared pages in every process, so it tends to overestimate.
- Try on samples: Runs against a live server, so there is no sample.

### Server memory

- Book label: None
- When: To check total memory headroom
- Change: nothing

```bash
free -h
```

- Reading the result: Read `available`, not `free`. Swap used may be old; check actual swap I/O (`sar -W`) separately.
- Try on samples: Runs against a live server, so there is no sample.

### Recheck CPU count, memory, and worker memory

- Book label: Commands used for the later verification · [Retrospective verification]
- When: To record CPU count, memory, and average worker memory together when rechecking a change
- Change: the pool name and process name

```bash
nproc
free -h
ps --no-headers -o rss,cmd -C php-fpm | awk '/php-fpm: pool www/ {sum+=$1; count++} END {if(count>0) printf "children=%d avg=%.1fMB total=%.1fGB\n",count,sum/count/1024,sum/1024/1024}'
```

- Reading the result: Record all three at the same time. Average worker memory varies between measurements.
- Try on samples: Runs against a live server, so there is no sample.
