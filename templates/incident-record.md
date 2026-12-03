# Incident record

Book: Sections 11.4, 12.2, 12.13. Copy this file per incident.

## 1. Before running commands
| Question | Answer |
|---|---|
| When did the slowdown start / peak? | |
| Still happening? (continuous / intermittent / ended) | |
| Whole service or one feature? (URL / API) | |
| Who is affected? (all / some / one environment) | |
| Time zone of each log you will read | |

## 2. Evidence log (one block per check)
Keep these four together so anyone can trace where a number came from.

### Check: <what you wanted to know>
- **Data source:** <server, file, time range>
- **Command:** <exact command; mark "run during incident" or "run later">
- **Output:** <actual output; mark any omission as "... omitted ...">
- **Interpretation:** <supports / rejects / cannot decide - which hypothesis>

## 3. Hypotheses
| Hypothesis | Status (open / supported / rejected) | Evidence | Next check |
|---|---|---|---|
| | | | |

## 4. Before closing
| Category | Record |
|---|---|
| Confirmed cause | Evidence that leads to it |
| Actions applied | Settings / code / load balancer, with before -> after values and time |
| Remaining risks | Structural limits not solved yet, and next steps |
| How the effect was verified | Window, comparison day, metrics |
