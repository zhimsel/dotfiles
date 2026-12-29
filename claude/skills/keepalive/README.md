# keepalive

Keeps the Claude Code prompt cache warm while you're away, so your next real turn reads the cache instead of rewriting the whole context.

Claude Code only (it relies on the session cron tools).
This README covers API-style billing (Anthropic API, Bedrock); it says nothing about subscription plans, where usage is quota rather than dollars.

## Usage

This is a user skill (`/keepalive`), not a plugin.
Only `SKILL.md` is loaded into the session; this README is for humans and is deliberately not referenced from it, so reading it costs no context.

| Command | Effect |
|---|---|
| `/keepalive` | Recurring `ping` at an interval just inside the session's detected cache TTL: every 4 minutes for a 5-minute cache, every 30 minutes for a 1-hour cache. |
| `/keepalive T` | Same, but force a `T`-minute TTL (e.g. `5` or `60`). |
| `/keepalive for H` | Same as the default, but stop after `H` hours instead of 8. Combines with `T`, e.g. `60 for 4`. |
| `/keepalive in X` | One `ping`, `X` minutes from now. |
| `/keepalive stop` | Cancel all keepalive jobs. |

The keepalive stops itself after 8 hours by default, so a forgotten one can't keep the cache warm for days.
That is a second, one-shot job pinned at now + `H` hours whose prompt tells Claude to delete the keepalive jobs; re-run `/keepalive` to extend.
The reply shows when it will stop.

Detection reads the TTL that was actually billed on the session's most recent cache write (`ephemeral_5m_input_tokens` vs `ephemeral_1h_input_tokens` in the transcript), so it reflects what your gateway honored and not just what you asked for.
Before the session's first cache write it falls back to 5 minutes.

Jobs are session-only (gone when Claude exits), expire after 30 days, and only fire while the session is idle.

Each ping is a cheap cache read.
The scheduled prompt is `keepalive ping: reply with exactly "pong" and nothing else; no tool calls.`, so the reply rule travels with every fire and doesn't depend on your `CLAUDE.md` or on the skill text surviving compaction.

## How the timing works

Cache entries live for `T` minutes measured from the *start* of the last request that read or wrote them, and every cache read refreshes the timer.
So a ping has to start less than `T` minutes after the previous request.

`CronCreate` has two quirks that matter here:

- Each recurring job is delayed by a fixed per-job offset of 0 to 50% of its period.
- The first fire is the next cron mark plus that offset, so a plain `*/4` can first fire up to 6 minutes after creation.

The skill therefore picks `P` = the largest divisor of 60 that is at most `T-1` (so gaps stay exact across the hour boundary), and anchors the cron to the current minute (`S-59/P`, with the first mark `floor(P/2)` minutes out).
That bounds the first fire to `P` minutes after creation, and every later gap is exactly `P`.

`P` is capped at 30 (so a 1-hour cache is pinged every 30 minutes), because cron's `S-59/P` restarts every hour and can't express a 55-minute gap.
That costs about one extra ping an hour compared with a 55-minute interval (roughly $0.02, $0.07 and $0.11 an hour at 100k, 400k and 600k context on Opus 5.5), and buys a much bigger margin: a ping delayed because the session was busy can slip by up to 30 minutes without letting the 1-hour cache lapse, against 5 minutes at a 55-minute interval.
Only the 5-minute path has been measured so far.

Measured on 2026-12-07 with a 5-minute cache (`T=5`, `P=4`):

- Unanchored `*/4`: first fires landed 0 to 2 minutes after the nominal mark (6 jobs).
- Anchored `3-59/4`: first fires landed 2:23 to 3:34 after creation (6 jobs; the bound is 4:00).
- Steady state: 8 consecutive pings, gaps 4:00 to 4:01, every one a full cache hit (about 139k tokens read, about 10 written), about 59 seconds before the entry would have expired.

You can check your own hit rate from the transcript; a miss shows up as `cache_read: 0` with a large `cache_creation`:

```sh
jq -r 'select(.type=="assistant" and .message.usage) | [.timestamp, .message.id, .message.usage.cache_read_input_tokens, .message.usage.cache_creation_input_tokens] | @tsv' \
  ~/.claude/projects/<project-dir>/<session-id>.jsonl | awk -F'\t' '!seen[$2]++'
```

Not covered: a fire delayed because the session was busy mid-turn can still let the cache lapse.

## Is it worth it? Break-even analysis

Cache reads cost 0.05x input on Claude Opus 5.5 and Claude Sonnet 5.5, and a 5-minute cache write costs 1.25x.
After a cold start the next turn rewrites the whole context at 1.25x instead of reading it at 0.05x, so a cold return costs an extra 1.20x the context size.
A ping costs 0.05x the context size.
A cold return therefore costs the same as 24 pings, independent of model and context size.

At the default 4-minute cadence, **keepalive wins for idle gaps shorter than about 96 minutes** (24 pings x 4 minutes).
Beyond that, let the cache go cold.

Extra cost over just reading the cache on your return, Claude Opus 5.5 (Claude Sonnet 5.5 is exactly half of every figure):

| Context | Cold return | Keepalive, 30 min idle (7.5 pings) | Keepalive, 60 min idle (15 pings) |
|---|---|---|---|
| 100k | $0.48 | $0.15 | $0.30 |
| 200k | $0.96 | $0.30 | $0.60 |
| 300k | $1.44 | $0.45 | $0.90 |
| 400k | $1.92 | $0.60 | $1.20 |
| 500k | $2.40 | $0.75 | $1.50 |
| 600k | $2.88 | $0.90 | $1.80 |
| 700k | $3.36 | $1.05 | $2.10 |
| 800k | $3.84 | $1.20 | $2.40 |

- 30 minutes idle: keepalive is about 3x cheaper.
- 60 minutes idle: keepalive is about 37% cheaper.
- The ratios hold at any context size; only the dollar amounts scale.

Break-even in units of one ping:

| Idle time | 15 min | 30 min | 60 min | 96 min | 120 min |
|---|---|---|---|---|---|
| Keepalive | 3.75 | 7.5 | 15 | 24 | 30 |
| Cold return | 24 | 24 | 24 | 24 | 24 |

### Compared with the 1-hour TTL

Setting `CLAUDE_CODE_PROMPT_CACHE_TTL=1h` keeps the cache warm through gaps under an hour without any pings, but every token written to the cache costs 2x instead of 1.25x.
That is a one-time premium of 0.75x the context size (15 pings' worth) per context built, paid whether or not you ever go idle.
A gap over an hour still goes cold and rewrites at 2x, which costs the 15-ping premium plus 39 pings (54 in total), against 24 for a cold return on the 5-minute TTL.

Extra cost over just reading the cache on return, in pings (one ping is 0.05x the context size, so this holds at any context size and for both models):

| Idle gap | 5m, no keepalive | 5m + keepalive | 1h TTL |
|---|---|---|---|
| 15 min | 24 | 3.75 | 15 |
| 30 min | 24 | 7.5 | 15 |
| 60 min | 24 | 15 | 15 |
| 90 min | 24 | 22.5 | 54 |
| 120 min | 24 | 30 | 54 |

In dollars on Claude Opus 5.5 (Claude Sonnet 5.5 is exactly half of every figure):

| Context | 1h TTL premium (idle up to 60 min) | 5m + keepalive, 30 min idle | 5m + keepalive, 60 min idle | 5m cold return |
|---|---|---|---|---|
| 100k | $0.30 | $0.15 | $0.30 | $0.48 |
| 200k | $0.60 | $0.30 | $0.60 | $0.96 |
| 300k | $0.90 | $0.45 | $0.90 | $1.44 |
| 400k | $1.20 | $0.60 | $1.20 | $1.92 |
| 500k | $1.50 | $0.75 | $1.50 | $2.40 |
| 600k | $1.80 | $0.90 | $1.80 | $2.88 |
| 700k | $2.10 | $1.05 | $2.10 | $3.36 |
| 800k | $2.40 | $1.20 | $2.40 | $3.84 |

- For a single idle gap, the 5-minute TTL with keepalive is cheaper than or equal to the 1-hour TTL; they tie at 60 minutes, and past that the 1-hour cache goes cold and costs more.
- The 1-hour TTL wins only when your idle gaps (each under an hour) add up to more than about 60 minutes per context built, for example a workday of repeated 20-minute breaks. Compaction rewrites the summary and pays the premium again, so the break-even shrinks accordingly.
- A session with no idle time pays the full premium and gets nothing for it.
- Whether your gateway honors the 1-hour TTL is worth checking before relying on it: the transcript's usage block splits cache writes into `ephemeral_5m_input_tokens` and `ephemeral_1h_input_tokens`, so if the 1-hour field stays at 0 after setting the variable, the setting isn't taking effect.

### What if you forget to start the keepalive?

The comparison above assumes you start the keepalive before every break.
On the 5-minute TTL a forgotten keepalive costs a full cache rewrite after any break over 5 minutes, which is the same as 24 pings, even for a 6-minute break.
On the 1-hour TTL forgetting only matters for breaks over an hour.
So the more often you forget, the better the 1-hour TTL looks.

**On real sessions.**
I replayed 38 Claude Code sessions from one engineer's last 30 days (75 idle hours) under each TTL, charging each idle gap as keepalive with probability `1-f` and as a cold return with probability `f`.
The sessions had 216 idle gaps over 5 minutes: 167 of 5 to 20 minutes, 36 of 20 to 60, and 13 over an hour.
Cache cost at list prices, with the 5-minute keepalive pinging every 4 minutes and the 1-hour keepalive every 30 minutes (only for gaps over an hour):

| Forget rate `f` | 5m TTL | 1h TTL | Cheaper |
|---|---|---|---|
| 0% (never forget) | $325 | $345 | 5m |
| 25% | $358 | $349 | 1h |
| 50% | $390 | $353 | 1h |
| 75% | $422 | $357 | 1h |
| 100% (never start it) | $455 | $361 | 1h |

- **The crossover is at a forget rate of about 17%**, roughly one idle gap in six.
- The 1h TTL's cost barely moves (only the 13 gaps over an hour depend on remembering), while the 5m TTL's rises about 40% from never forgetting to always forgetting.
- Most of the 5m TTL's exposure is short breaks: 77% of the idle gaps were under 20 minutes, which the 1h TTL covers for free.

**By break length.**
The forget rate above which the 1h TTL is cheaper, for a session with 3 breaks of the given length, as the tokens written over the session `R` grow relative to the context (`R=1` means the context is built once; compactions and tool-heavy sessions push `R` up).
"0%" means the 1h TTL wins even if you never forget; "never" means the 5m TTL wins even if you always forget:

| Break length | R=1 | R=2 | R=3 | R=6 |
|---|---|---|---|---|
| 20 min | 0% | 26% | 53% | never |
| 40 min | 0% | 0% | 36% | never |
| 60 min | 0% | 0% | 0% | never |
| 90 min | 0% | 0% | 0% | never |

In the sessions above, `R` was about 1 for the typical session and about 2.4 at the 75th percentile (not counting rewrites caused by expiry).

**Takeaways.**

- If you reliably start the keepalive, or forget less than about one break in six, the 5-minute TTL plus keepalive is cheaper.
- If you'd forget more often than that, the 1-hour TTL is cheaper, and it needs no discipline for breaks under an hour. It is also the lower-variance choice: your worst case is much closer to your best case.
- Leaving the 5-minute keepalive running unattended is its own mistake: 15 pings an hour overtake a cold return after about 96 minutes. On the 1-hour TTL the 30-minute keepalive costs two pings an hour, so leaving it running only loses to a cold return after about 20 hours. The default 8-hour limit caps the damage: at most 120 pings on the 5-minute TTL (about 5 cold returns' worth), or 16 on the 1-hour TTL (less than one).
- The 1-hour TTL still needs a keepalive for breaks over an hour; that is one recurring job pinging every 30 minutes.

### Pricing basis

| Per 1M tokens | Opus 5.5 | Sonnet 5.5 |
|---|---|---|
| Input | $4.00 | $2.00 |
| Cache read | $0.20 | $0.10 |
| Cache write (5m) | $5.00 | $2.50 |
| Cache write (1h) | $8.00 | $4.00 |

- Anthropic API list prices as of 2026-12; the cache multipliers are 0.05x read, 1.25x 5-minute write, 2x 1-hour write.
- Your contract rate or region may differ, which scales the dollars but not the break-even; regional processing adds 10% to every token type.
- Bedrock: not verified. If it uses the same multipliers the break-even holds, but check the AWS pricing page.
- Assumes flat pricing up to 800k context and ignores the pings' own output tokens (a few tokens of `pong`; Opus 5.5 can't disable thinking, so the real figure is slightly higher).
- The default `/keepalive` detects a 1-hour TTL automatically and pings every 30 minutes; see the comparison above for when that TTL is worth its 2x write cost.
