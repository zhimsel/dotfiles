---
name: brb
description: Away mode for the current session. While the user is away, the session notifies them about problems only they can handle and holds risky or outward-facing actions; when they're back, it catches them up. Invoked by typing /brb [note], and ended by saying "I'm back" or typing /brb back.
argument-hint: "[what to watch, when and how to notify] | back"
disable-model-invocation: true
---

# /brb (away mode)

Arguments: `$ARGUMENTS`

If they are exactly `back`, go to [Back](#back).
Anything else, or nothing, turns away mode on for this session only; the text is a note whose instructions win over the defaults below.
If away mode is already on, apply the new note and keep the start time.

## Leaving

1. Get the time with `date`.
2. Pick how to notify, from the first of these that says:
   1. the note;
   2. the user's standing instructions (global or project instructions, host rules, memory);
   3. what this session has: a push-notification tool, or the [PagerDuty script](#pagerduty) if its key file exists.

   If nothing fits, or the choice isn't clear, ask now, while the user is still here.
3. Check what you can without sending anything (the key file exists, the tool is there).
   If you can't tell whether a notification will reach the user away from this machine, say so: some push tools only reach a phone while it's connected to the session.
4. Reply in a few lines: away since when, how you'll notify, what you're watching, and what will wait for them.
   If nothing is running or scheduled in this session, say that there is nothing to notify about yet; away mode stays on.

## While away

- **Notify only for what needs the user and can't wait.**
  Without other instructions, that is an outage of something they own, a risk of data loss, or the work they left running being unable to go on at all without them.
  Progress, success and noise they already know about can wait for the catch-up, unless they asked to hear about them.
- **Once per cause.**
  Repeat it only if it gets worse.
- **Keep the notification generic** when it goes through an outside service: no project, customer, host or cluster names, and no secrets.
  Put the details in the session.
- **If sending fails**, try another method the user has allowed, and tell them in the catch-up.
- **Hold risky and outward-facing actions.**
  Beyond what the user already authorized, don't change anything outside the task's own files, fix a problem you find, or post, push, merge, deploy or send anything; notifying them the way you agreed is fine.
  Queue the decisions you need, and go on with the rest of the authorized work and with read-only checks.
- A message that answers your question or gives an instruction doesn't end away mode: the user may be writing from their phone.
  Only the words under [Back](#back) do.
- If the conversation gets summarized, keep this in the summary: that away mode is on, since when, the note, how to notify, which notifications are still open, and that when the user is back you resolve those, catch them up and lift the hold.

## Back

The user is back when they say so in any words ("I'm back", "what happened?") or type `/brb back`.
If away mode wasn't on, say so, and give the catch-up anyway.

1. Resolve any alert still open in a service that tracks them (PagerDuty), even if its cause isn't fixed: it has done its job.
   Say in the catch-up which problems go on.
2. Catch them up, most important first:
   - decisions and approvals waiting for them;
   - problems found, notifications sent, and whether each is over;
   - where the work they left running stands, from its latest output, not from memory.
3. Stop notifying and lift the hold.
   The usual approval rules still apply: coming back approves nothing that was queued.

## PagerDuty

`${CLAUDE_SKILL_DIR}/scripts/pagerduty.sh` pages through the PagerDuty Events API:

```sh
bash "${CLAUDE_SKILL_DIR}/scripts/pagerduty.sh" trigger <short-key> "<generic summary>"
bash "${CLAUDE_SKILL_DIR}/scripts/pagerduty.sh" resolve <short-key>
```

Use one short key per cause, and resolve it when the cause clears.
The script needs `jq` and `curl`, and an Events API v2 integration key, alone in `~/.claude/away/pd-integration-key` (mode 600).
If the file is missing and the user wants PagerDuty, ask them to create it; never ask for the key in the chat, and never print it.
