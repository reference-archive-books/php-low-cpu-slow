# Before sharing production data with an external AI

Book: Section 11.9. Check your organization's policy and the service's
data-handling terms first.

## Remove or replace
- [ ] Real domains and hostnames -> `example.kr`, `WAS1`, `db-primary`
- [ ] Client IP addresses -> masked (`198.51.100.x`) or dropped
- [ ] Account names, user IDs, phone numbers, emails, names
- [ ] Tokens, session IDs, API keys, passwords, cookies, Authorization headers
- [ ] Query strings or POST bodies that carry personal data
- [ ] SQL literals with customer data

## Keep (the analysis needs them)
- [ ] Timestamps and time zone
- [ ] Status codes, response times, counts
- [ ] Function names, file paths inside the app, line numbers
- [ ] Configuration values and server roles
- [ ] The exact command that produced the output

Masking a value differently in two files breaks comparisons. Use the same
replacement everywhere in one analysis.
