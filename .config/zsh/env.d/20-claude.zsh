# Claude Code's prompt-cache TTLs; kept if already set, so `cl5m`/`cl1h` (rc.d)
# and a parent shell can override them.
export CLAUDE_CODE_PROMPT_CACHE_TTL="${CLAUDE_CODE_PROMPT_CACHE_TTL:-1h}"
export CLAUDE_CODE_SUBAGENT_PROMPT_CACHE_TTL="${CLAUDE_CODE_SUBAGENT_PROMPT_CACHE_TTL:-5m}"
export CLAUDE_CODE_EMIT_TOOL_USE_SUMMARIES=1
