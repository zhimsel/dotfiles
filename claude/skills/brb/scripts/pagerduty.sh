#!/usr/bin/env bash
# Trigger or resolve an alert through the PagerDuty Events API v2.
# usage: pagerduty.sh trigger|resolve <short-key> ["<generic summary>"]
#
# The integration key is read from $PD_ROUTING_KEY_FILE (default
# ~/.claude/away/pd-integration-key). It is never printed or passed as an
# argument, where `ps` would show it.
set -euo pipefail

usage() {
  echo "usage: pagerduty.sh trigger|resolve <short-key> [\"<generic summary>\"]" >&2
  exit 2
}

[ $# -ge 2 ] || usage
action=$1
key=$2
summary=${3:-"A Claude Code session needs you"}
case $action in trigger | resolve) ;; *) usage ;; esac

key_file=${PD_ROUTING_KEY_FILE:-$HOME/.claude/away/pd-integration-key}
if [ ! -s "$key_file" ]; then
  echo "no PagerDuty integration key at $key_file" >&2
  exit 3
fi

# With the session in the key, two sessions can't resolve each other's alerts.
dedup="claude-${CLAUDE_CODE_SESSION_ID:-nosession}-$key"

# Always critical: PagerDuty can treat lower severities as low urgency, which
# doesn't reach a phone.
# Built first, so that nothing is sent if `jq` fails.
body=$(jq -n --rawfile k "$key_file" --arg a "$action" --arg d "$dedup" --arg s "$summary" '{
  routing_key: ($k | gsub("\\s"; "")),
  event_action: $a,
  dedup_key: $d,
  payload: {summary: $s, source: "claude-session", severity: "critical"}
}')

# Not --fail-with-body: macOS 11 and older Linux releases have a curl without it.
printf '%s' "$body" |
  curl -sS --fail --max-time 20 --retry 2 \
    -H 'Content-Type: application/json' -d @- \
    https://events.pagerduty.com/v2/enqueue
echo
