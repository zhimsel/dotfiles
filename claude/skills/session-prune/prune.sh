#!/usr/bin/env bash
# Move sessions out of ~/.claude/projects, and so out of the /resume list. Moves only;
# nothing is deleted. Checks every id before moving any.
#
# Usage: prune.sh <file>   one full session UUID per line
# Result: ~/.claude/pruned/<timestamp>/<project-dir>/<uuid>.jsonl, and the sibling
# <uuid>/ dir if there is one.
set -euo pipefail

ids=${1:?usage: prune.sh <file with one session UUID per line>}
projects="$HOME/.claude/projects"
dest="$HOME/.claude/pruned/$(date +%Y%m%d-%H%M%S)"
current=${CLAUDE_CODE_SESSION_ID:-}

paths=()
while IFS= read -r id || [[ -n $id ]]; do
  [[ -n $id ]] || continue
  [[ $id =~ ^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$ ]] || { echo "not a session UUID: $id" >&2; exit 1; }
  [[ $id != "$current" ]] || { echo "refusing to prune the current session: $id" >&2; exit 1; }
  found=0
  while IFS= read -r path; do
    paths+=("$path")
    found=1
  done < <(find "$projects" -mindepth 2 -maxdepth 2 \( -name "$id.jsonl" -o -name "$id" \))
  ((found)) || { echo "no such session: $id" >&2; exit 1; }
done <"$ids"
((${#paths[@]})) || { echo "no sessions listed" >&2; exit 1; }

for path in "${paths[@]}"; do
  project=$(basename "$(dirname "$path")")
  mkdir -p "$dest/$project"
  mv "$path" "$dest/$project/"
done
echo "moved ${#paths[@]} files and directories to $dest"
