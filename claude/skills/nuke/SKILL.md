---
name: nuke
description: Marks the current session for removal from the /resume list on exit. Zach types /nuke, then exits. A SessionEnd hook moves the transcript to ~/.claude/nuked/ (restorable). Only invoked by typing /nuke.
disable-model-invocation: true
---

# /nuke (remove this session on exit)

1. Run exactly this, with no other commands:
   `mkdir -p "$HOME/.claude/nuke" && touch "$HOME/.claude/nuke/${CLAUDE_SESSION_ID}"`
2. Reply with one line: marked for removal; exit with `/exit` (or Ctrl-D twice); `/nuke` again does nothing, `rm "$HOME/.claude/nuke/${CLAUDE_SESSION_ID}"` cancels.

Do nothing else.
The `SessionEnd` hook `~/.claude/hooks/nuke-session.sh` does the move on exit.
