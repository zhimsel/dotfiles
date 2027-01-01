---
name: session-prune
description: Audit Claude Code sessions in ~/.claude/projects and prune cruft from the /resume list (empty, slash-command-only, ping/probe, keepalive, throwaway Q&A). Use when Zach asks to audit, clean up, or prune sessions or the resume picker.
---

# Session prune

Sessions live in `~/.claude/projects/<project-dir>/<uuid>.jsonl`, with an optional sibling `<uuid>/` dir.
The `/resume` list is built from these, so removing a session removes it from the list.

## Workflow

1. **Audit (read-only).**
   Run `bash ~/.claude/skills/session-prune/audit.sh > /tmp/session-audit.tsv`.
   Columns: tier, date (file mtime), uuid, project, prompts, tool calls, PR links, title, first prompt.
2. **Tiers.**
   - A: no tool calls, no title. Nothing to resume.
   - B: untitled, 3 or fewer prompts, keepalive/caveman/ping/probe-looking, but used tools.
   - C: untitled, single prompt, used tools. Real work, so always review.
   - K: titled or multi-prompt. Never a candidate by default.
3. **Review doc.**
   Write `~/.claude/scratch/session-prune/prune-candidates.md` with one table per tier A, B and C.
   Columns: Date, ID (full UUID, so `claude -r <id>` works from the project dir), Project, Name, Prompts, Description.
   Zach marks rows `KEEP` in a trailing column.
   Anything in C is kept unless Zach says otherwise.
4. **Prune.**
   Only after Zach confirms.
   Build the id list from A and B rows without `KEEP`.
   Write the full UUIDs to a file, one per line, then run `bash ~/.claude/skills/session-prune/prune.sh <file>`.
   It moves each session, with its sibling dir, to `~/.claude/pruned/<timestamp>/<project-dir>/`, and stops before moving anything if an id is malformed, unknown, or the current session.

## Notes

- zsh errors on unmatched globs, so use `find` rather than `ls */x`.
- `claude -r` needs the full UUID and must run from the session's project dir.
- Undo by moving a session's files back to `~/.claude/projects/<project-dir>/`.
- Pruned sessions still take up space; delete old `~/.claude/pruned/<timestamp>` dirs only when Zach asks.
- `--no-session-persistence` (only with `-p`) avoids creating throwaway sessions in the first place.
- `cleanupPeriodDays` also ages sessions out, but the docs do not say whether the age counts from start or last activity.
