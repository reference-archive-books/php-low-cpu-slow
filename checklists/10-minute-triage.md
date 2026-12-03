# 10-minute triage: low CPU, slow PHP site

Book: Chapter 10. The goal is not the final cause. It is to rule layers in or
out and pick the next thing to investigate. The minute marks are a pace, not a rule.

| Minutes | Look at | Script | Move on when |
|---|---|---|---|
| 0-2 | When did it start, is it still happening, whole site or one feature, who is affected | `templates/incident-record.md` | You have a time window to align every log on |
| 2-4 | Load, CPU (%iowait, %idle), available memory, swap activity, disk waits | `01_system_now.sh` (live) / `02_sar_history.sh` (past) | No sustained saturation, or you found one to chase |
| 4-6 | PHP-FPM idle / total / listen queue, `seems busy`, `max_children` | `03_fpm_status.sh`, `04_fpm_warnings.sh` | You know whether the worker pool is short |
| 6-8 | Long-running queries; Nginx status mix and 499/5xx in the window | `07_mysql_window.sh`, `05_nginx_window.sh` | You know whether the DB explains the wait and which requests failed |
| 8-10 | Where workers sit in the slowlog call stack | `06_slowlog_window.sh` | You have one hypothesis and its next check |

## Observation -> next question

| If you see | Ask next |
|---|---|
| CPU has headroom | Which smaller limited resource is running out? |
| Swap full | Is there swap *activity* now, or only old occupancy? |
| Idle workers near 0 | Too many requests, or requests that last too long? |
| `max children reached` | Was the ceiling reached in *this* window? (counter is cumulative) |
| Many 499 | Did clients give up because requests waited inside the server? |
| One route dominates the slowlog | What does that request wait for (DB, Redis, HTTP, a stream)? |

## A good result after ten minutes sounds like

"CPU and disk are not saturated. The pool has almost no idle workers.
The DB has a few slow queries, not enough to explain it. Slow traces cluster
on one endpoint waiting in X. Next: inspect that endpoint and X."
