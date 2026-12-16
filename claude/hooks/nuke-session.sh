#!/usr/bin/env bash
# SessionEnd hook: if /nuke marked this session, move its transcript (and
# sibling dir) out of ~/.claude/projects into ~/.claude/nuked/<project>/.
# Moves only; nothing is deleted. Restore with mv back.
set -u

input=$(cat)
sid=$(jq -r '.session_id // empty' <<<"$input")
tpath=$(jq -r '.transcript_path // empty' <<<"$input")

[[ "$sid" =~ ^[0-9a-f-]{36}$ ]] || exit 0
marker="$HOME/.claude/nuke/$sid"
[ -f "$marker" ] || exit 0

projects="$HOME/.claude/projects"
# Only touch the exact expected transcript: <projects>/<proj>/<sid>.jsonl
case "$tpath" in
  "$projects"/*/"$sid".jsonl) ;;
  *) exit 0 ;;
esac

proj=$(basename "$(dirname "$tpath")")
dest="$HOME/.claude/nuked/$proj"
mkdir -p "$dest" || exit 0

mv "$tpath" "$dest/" || exit 0
[ -d "${tpath%.jsonl}" ] && mv "${tpath%.jsonl}" "$dest/"
rm -f "$marker"
exit 0
