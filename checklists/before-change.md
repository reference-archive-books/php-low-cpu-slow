# Before changing production settings

Book: Sections 12.10-12.11.

## Is the change justified?
- [ ] Current and previous values recorded (per server)
- [ ] Average worker memory measured; free memory checked
- [ ] Other processes on the host considered (database, cache, jobs)
- [ ] All servers and load-balancer weights compared, not just the noisy one
- [ ] Clear about what this is: removing the cause, or buying headroom
- [ ] Code changes separated from settings you can apply right now
- [ ] Decided how and when you will check the effect

## Is the command safe?
- [ ] Inspection or modification?
- [ ] Contains `>`, `>>`, `rm`, `mv`, `cp`, `sed -i`, restart/reload, UPDATE/DELETE?
- [ ] Multi-line paste behaves as expected in your SSH client?
- [ ] Config file backed up?
- [ ] Syntax test ready (`php-fpm -t`, `nginx -t`)?
- [ ] Reload enough, or is a restart really needed?

Commands suggested by AI get the same review as your own.
