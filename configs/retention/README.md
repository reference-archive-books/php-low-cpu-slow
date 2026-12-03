# Log retention examples

**These files are additional material. The book recommends the principle
(keep logs long enough to revisit an incident, for example six months where
disk allows) but does not print these settings.**

Check your own distribution's defaults first; packages often ship their own
files (for example `/etc/logrotate.d/nginx`). Edit those instead of adding a
second rule for the same logs. Also check privacy and security policy before
keeping logs longer.

| File | What it controls |
|---|---|
| `logrotate-nginx.example` | Nginx access/error logs: daily, keep 180, compress, date suffix |
| `logrotate-php-fpm.example` | PHP-FPM error log and slowlog |
| `journald.conf.example` | systemd journal size and age |
| `sysstat.example` | how many days of sar data to keep |

After changing logrotate rules, dry-run them: `logrotate -d /etc/logrotate.d/nginx`
(-d prints what would happen and changes nothing).
