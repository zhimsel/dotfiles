#!/usr/bin/env bash
# PreToolUse hook for Bash: block a recursive `rm` whose arguments hold a variable or
# command substitution, since an empty or wrong value deletes the wrong tree. Claude
# Code's own rm guard only protects the home folder, system folders and their parents.
#
# A text match, not a parser: it can't see inside scripts (the rule in CLAUDE.md covers
# those), and quoted text that looks like such a command is blocked too. Anything it
# can't read is let through.
set -u

input=$(cat)
# Cheap exit for the many commands without an rm.
case $input in *rm*) ;; *) exit 0 ;; esac
command=$(jq -r '.tool_input.command // empty' <<<"$input" 2>/dev/null) || exit 0

# Where a command can start: the segment's start, after words that run another
# command, or after a quote (`bash -c 'rm …'`, `ssh host "rm …"`).
prefix='(then|do|else|!|time|exec|command|nohup|sudo|doas|env|xargs|-[^[:space:]]*|[A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*)[[:space:]]+'
start="(^[[:space:]]*($prefix)*|[\"'][[:space:]]*)"
recursive='[[:space:]]([^[:space:]]+[[:space:]]+)*(-[A-Za-z]*[rR][A-Za-z]*|--recursive)([[:space:]]|$)'
pattern="$start"'\\?([^[:space:]]*/)?rm'"$recursive"
variable='[$`]'

# Join continued lines, then split into simple commands. Splitting at ( and { leaves
# the $ of `$(…)` and `${…}` behind in the rm's own segment, which is what's checked.
segments=$(sed -e ':a' -e '/\\$/{N;s/\\\n/ /;ba' -e '}' <<<"$command" | tr ';&|(){}' '\n')

while IFS= read -r segment; do
  [[ $segment =~ $pattern ]] || continue
  [[ ${segment#*rm} =~ $variable ]] || continue
  cat >&2 <<'MSG'
Blocked: recursive `rm` on a path from a variable or command substitution (Zach's global rule).
Write the literal path instead, remove single files by name with `rm -f --`, or leave temp files in the scratch directory.
If the match is only quoted text (a message, a heredoc), write that text to a file with the Write tool.
MSG
  exit 2
done <<<"$segments"
exit 0
