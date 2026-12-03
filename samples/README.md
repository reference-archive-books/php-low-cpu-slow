# Synthetic sample logs / 가짜 샘플 로그

**Every file here is invented by `generate.py`. Nothing comes from a real server,
and the numbers are not the ones in the book.**
여기 있는 파일은 모두 `generate.py`로 만든 가짜 데이터입니다. 실제 서버 로그가 아니며, 책의 수치와도 다릅니다.

- Domain `example.kr`, servers `WAS1`-`WAS3`, client IPs from documentation ranges (RFC 5737)
- Incident day: 2030-03-05, window 08:30-08:55. Day after the change: 2030-03-06.
- Regenerate (same result every time): `python3 samples/generate.py`

| File | Appendix | Script | What it shows |
|---|---|---|---|
| `WAS1/journal/journalctl_20300305.txt` | A.1 | (read it) | no kernel messages; a separate service failing |
| `WAS1/sar/sar_20300305.txt` | A.2 | (read it) | CPU mostly idle, swap full but no swap activity |
| `WAS1/nginx/access.log-20300306.gz` | A.3 | 05 | volume peaks ~08:44, 499 jumps at 08:34, stream route leads 499s |
| `WAS1/nginx/access.log-20300307.gz` | Ch. 9 | 08 | similar volume, far fewer 499s |
| `WAS1/nginx/error.log-20300306.gz` | A.4 | 05 (grep) | only `.well-known` noise in the window |
| `WAS{1,2,3}/php-fpm/error.log` | A.5 | 04 | WAS1/WAS3 `seems busy`, WAS2 hits `max_children`; includes old-day lines |
| `WAS{1,2,3}/php-fpm/www-slow.log-20300306.gz` | A.6 | 06 | almost all traces wait in `subscribe()` |
| `WAS2/php-fpm/status-*.json` | 10.4 | 03 | healthy vs saturated status page |
| `WAS2/mysql/mysql_error.log` | A.7.1 | 07 errors | same warning count before / during / after |
| `WAS2/mysql/mysql_slow.log` | A.7.2 | 07 slow | only three ~5 s queries in the window |

sar data files and the systemd journal are binary and version-specific, so those
two are kept as command output text.

## Try it

```bash
S=samples/synthetic
scripts/05_nginx_window.sh -d 05/Mar/2030 -s 08:30 -e 08:55 -r /api-n/notify/stream $S/WAS1/nginx/access.log-20300306.gz
scripts/04_fpm_warnings.sh -d 05-Mar-2030 -s 08:30 -e 08:55 $S/WAS2/php-fpm/error.log
scripts/06_slowlog_window.sh -d 05-Mar-2030 -s 08:30 -e 08:55 -p 'subscribeForStream()' $S/WAS2/php-fpm/www-slow.log-20300306.gz
scripts/03_fpm_status.sh -f $S/WAS2/php-fpm/status-saturated.json
scripts/07_mysql_window.sh errors -d 2030-03-05 -w 07:30-07:55 -w 08:30-08:55 -w 09:00-09:25 $S/WAS2/mysql/mysql_error.log
scripts/07_mysql_window.sh slow -d 2030-03-05 -w 08:30-08:55 $S/WAS2/mysql/mysql_slow.log
scripts/08_compare_days.sh -s 08:30 -e 08:55 -r /api-n/notify/stream \
  05/Mar/2030 $S/WAS1/nginx/access.log-20300306.gz 06/Mar/2030 $S/WAS1/nginx/access.log-20300307.gz
zcat $S/WAS1/nginx/error.log-20300306.gz | grep -Ei 'upstream|fastcgi|timed out|refused'
```

Things to notice / 살펴볼 점:
1. The busiest minute and the minute with the most 499s differ. / 요청이 가장 많은 분과 499가 가장 많은 분이 다르다.
2. The stream route leads the 499 list but most 499s are elsewhere. / stream이 499 1위지만 대부분은 다른 요청이다.
3. `error.log` has lines from 2030-03-04 at the same clock time; the date filter drops them. / 전날 같은 시각 경고가 섞여 있다.
4. The only upstream timeout in the Nginx error log is at 07:12, outside the window. / upstream timeout은 구간 밖(07:12) 한 건뿐.
5. MySQL warnings are numerous but flat. / MySQL 경고는 많지만 구간 전후로 일정하다.
