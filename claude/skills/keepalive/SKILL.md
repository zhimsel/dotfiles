---
name: keepalive
description: Keep the prompt cache warm with `ping`, stopping itself after a max number of hours (default 8). `/keepalive` detects the cache TTL (5m or 1h) and pings just inside it; `/keepalive T` forces a T-minute TTL; add `for H` to change the hour limit; `/keepalive in X` one ping X minutes from now; `/keepalive stop` cancels all.
disable-model-invocation: true
---

Args: `$ARGUMENTS` → optional `T` (int ≥2, cache TTL in minutes; empty = detect) and optional `for H` (int ≥1, max hours, default 8); or `in X` (int ≥1) = one-off; or `stop`/`off` = cancel. Anything else: reply `Usage: /keepalive [T] [for H] | in X | stop`.

Ping prompt, used verbatim for every ping job:
`keepalive ping: reply with exactly "pong" and nothing else; no tool calls.`

Expiry prompt, used verbatim for the expiry job:
`keepalive expiry: CronList, then CronDelete every job whose prompt starts with "keepalive " (or is exactly "ping"). Reply with exactly "Keepalive expired." and nothing else.`

1. `ToolSearch("select:CronCreate,CronList,CronDelete")` if needed. `CronList`; `CronDelete` existing jobs whose prompt starts with `keepalive ` (or is exactly `ping`, from older versions): all of them for stop and recurring modes, none for one-off mode.
2. stop: done.
3. Empty `T`: detect it from the TTL actually billed, not the requested one: `f=$(ls ~/.claude/projects/*/"$CLAUDE_CODE_SESSION_ID".jsonl 2>/dev/null | head -1)`, then `jq -r 'select(.type=="assistant") | .message.usage.cache_creation // empty | select((.ephemeral_5m_input_tokens // 0) + (.ephemeral_1h_input_tokens // 0) > 0) | if (.ephemeral_1h_input_tokens // 0) > 0 then "60" else "5" end' "$f" | tail -1`. Use the result as `T`; blank (no cache writes yet) means 5. Say "(detected)" in the reply.
4. Recurring: `P` = largest divisor of 60 that is ≤ `min(T-1, 30)` (min 1), so every gap incl. the hour wrap is exactly `P` (T=5 → 4, T=60 → 30). Each job is also delayed by a fixed 0–`P/2` min, so anchor the first mark `a=floor(P/2)` min out: `m=$(date +%-M)`, `S=(m+a)%P`, cron `S-59/P * * * *`. First fire ≤ `P` min after creation (tested: T=5 → P=4, worst case 4:00, measured max 3:34). `CronCreate` recurring with the ping prompt.
5. Recurring also needs the expiry job, so it can't run for days unattended: `CronCreate` `recurring:false` with the expiry prompt, pinned at now + `60*H` minutes (cron from the date helper in step 6).
6. One-off: cron = `date -d "+X minutes" '+%-M %-H %-d %-m'` (GNU) or `date -v+XM '+%-M %-H %-d %-m'` (macOS/BSD) + ` *`, local time. `CronCreate` `recurring:false` with the ping prompt.
7. Reply one line only, no caveats or job IDs, using the tool's next-run times (the expiry job's gives "until"):
   `Keepalive on: T=5m (detected), ping every 4m until 10:20pm (8h), next 2:27pm.` / `Keepalive on: T=60m (detected), ping every 30m until 10:20pm (8h), next 2:35pm.` / `One ping at 12:45pm.` / `Keepalive off.` (or `No keepalive job.`)
