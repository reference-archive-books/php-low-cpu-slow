# After the change: recheck under comparable conditions

Book: Chapter 9 and Section 12.12. A changed setting is a new hypothesis, not proof.

- [ ] Same time window on a comparable day (`08_compare_days.sh`)
- [ ] Similar request volume? (similar totals still do not guarantee the same mix)
- [ ] Idle workers more stable? (`03_fpm_status.sh`, repeated)
- [ ] `seems busy` / `max_children` warnings fewer in the window? (`04_fpm_warnings.sh`)
- [ ] Cumulative counters compared within the same uptime period, not across a restart
- [ ] Slow traces reviewed with the slowlog threshold in mind (`06_slowlog_window.sh`)
- [ ] Fewer 499 / 5xx, overall and per minute (`05_nginx_window.sh`)
- [ ] Affected endpoint better?
- [ ] No new bottleneck on another server or feature
- [ ] Usage level during the check noted (a quiet period proves little about peak load)
