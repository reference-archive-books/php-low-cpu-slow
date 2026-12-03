# Facts, interpretations, hypotheses

Book: Section 11.6. Fill this in while working with a teammate or an AI, so a
plausible explanation does not quietly turn into a "fact".

| Category | Entry | Source (command / log / person) |
|---|---|---|
| Confirmed fact | e.g. WAS2 logged 0 idle / 200 total at 08:41 | `04_fpm_warnings.sh` on error.log |
| Interpretation | e.g. no free worker at that moment | from the fact above |
| Hypothesis | e.g. long-lived stream requests hold most workers | not yet tested |
| Not yet done | e.g. separate long-lived connections from PHP-FPM | |

Also keep apart:
- a problem existed / it caused this incident
- two things happened together / one caused the other
- a setting changed / the change had an effect
- what you knew during the incident / what you learned later
