# Prompt: ask AI for the next check, not a final answer

Book: Sections 11.2-11.3, 11.10. Replace the <...> parts.

```
Context
- Stack: <Nginx + PHP-FPM + MySQL on Linux, N application servers, roles>
- Symptom: <slow responses / timeouts>, window <HH:MM-HH:MM, time zone>
- Relevant settings: <pm.max_children, spare servers, timeouts, upstream weights>
- Recent changes: <deploys, config changes, traffic events>

Confirmed so far (with the command and output below)
- <fact 1>
- <fact 2>
Not checked yet
- <item>

Request
Do not fill gaps with guesses; label anything unverified.
Give the 1-3 most likely hypotheses. For each, give:
1. what it would explain
2. one READ-ONLY command to confirm or reject it
3. which values in the output to look at
4. what I should do next for each possible result
These commands will run on a production server: say clearly if a command
writes, deletes, restarts, or changes anything.

Command and output
<paste the exact command and its real output>
```

When the answer comes back, run the checks, then send the new output instead of
asking the same question again.
