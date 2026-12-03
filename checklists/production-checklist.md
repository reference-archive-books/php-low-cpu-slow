# Production checklist at a glance

Book: Chapter 12. Read-only checks first. Order can change with the evidence.

- [ ] 1. **Window and scope** - start/peak time, ongoing or ended, which feature, which users
- [ ] 2. **System resources** - load vs CPU count, %iowait/%idle, available memory, swap activity, disk await/%util
- [ ] 3. **PHP-FPM** - idle, active, total, listen queue; `seems busy`; `max_children` in *this* window
- [ ] 4. **Split the shortage** - more requests (Nginx per minute) or longer requests (slowlog, response time)?
- [ ] 5. **Nginx outcomes** - 499 and 5xx per minute, which routes, top IPs
- [ ] 6. **slowlog** - repeated scripts, functions, innermost frame (DB? Redis? HTTP? stream?)
- [ ] 7. **Database** - long queries now, slow log in the window, compare with before/after windows
- [ ] 8. **Each server separately** - specs, pool settings, warnings, upstream weight, other roles on the host
- [ ] 9. **Before changing anything** - see `before-change.md`
- [ ] 10. **After the change** - see `after-change.md`
- [ ] 11. **Close the incident** - record cause, actions (before/after values), remaining risks

Cumulative counters (`max children reached`, `slow requests`) count since the
pool started. Compare two readings in the same uptime period.
