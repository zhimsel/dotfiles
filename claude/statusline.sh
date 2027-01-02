#!/usr/bin/env bash
# Claude Code statusLine: standalone reimplementation of the "statusbar" plugin
# (standard layout, 2 lines, " │ " separator, 8-wide context bar) plus the
# working directory and subscription usage limits. Reads the status JSON on
# stdin; requires jq (and curl for usage credits).
#
# Line 1: model (context window) effort | context bar + tokens | cache
#         | 5-hour limit | 7-day limit, or usage credits in their place
# Line 2: Remote Control icon (only while turned on) dir
# Widgets with no data are skipped.

input=$(cat)

IFS=$'\x1f' read -r dir model effort bar pctr heat ctxsize tokens cache cdown ttl sess cold live \
  pct5 heat5 reset5 pct7 heat7 reset7 sid on_credits < <(
  printf '%s' "$input" | jq -r '
    def rnd: (. + 0.5 | floor);
    def dec1: (. * 10 | rnd) as $t | "\(($t / 10) | floor).\($t % 10)";
    def tok: if . == null then "0" elif . >= 1000000 then "\((. / 1000000) | dec1)M" elif . >= 1000 then "\((. / 1000) | rnd)k" else tostring end;
    def heat: if . < 55 then "100;200;100" elif . < 70 then "240;200;80" elif . < 85 then "255;170;50" else "255;68;68" end;
    # One rate-limit window -> percentage, color, local reset time.
    # Emits three empty strings if the window is absent or already reset.
    def limit($fmt):
      if .used_percentage == null or (.resets_at != null and .resets_at <= now) then ("", "", "")
      else
        (.used_percentage | rnd | tostring),
        (.used_percentage | heat),
        (if .resets_at == null then "" else (.resets_at | strflocaltime($fmt)) end)
      end;

    . as $d
    | ($d.context_window.used_percentage) as $p
    | ($d.context_window.current_usage) as $u
    | ($d.prompt_cache) as $pc
    # Seconds until the cached prefix goes cold (null if the last response had no cache tokens).
    | (if $pc.expires_at == null then null else $pc.expires_at - now end) as $left
    # Cold only if the provider reports cache tokens and the cache has lapsed.
    | ($pc.caching_observed == true and ($pc.warm == false or ($left != null and $left <= 0))) as $cold
    | [
        ($d.workspace.current_dir // $d.cwd // ""),
        ($d.model.display_name // $d.model.id // ""),
        ($d.effort.level // ""),
        (if $p == null then "" else
           (($p / 100 * 8) | rnd) as $f0
           | ([([$f0, 0] | max), 8] | min) as $f
           | ([range(0; $f) | "█"] | join("")) + ([range(0; 8 - $f) | "░"] | join(""))
         end),
        (if $p == null then "" else ($p | rnd | tostring) end),
        (if $p == null then "" else ($p | heat) end),
        ($d.context_window.context_window_size
           | if . == null or . == 0 then ""
             elif . >= 1000000 then "\((. / 1000000) | rnd)M"
             else "\((. / 1000) | rnd)k" end),
        (if $d.context_window.total_input_tokens == null and $d.context_window.total_output_tokens == null then ""
         else "↑\($d.context_window.total_input_tokens | tok) ↓\($d.context_window.total_output_tokens | tok)" end),
        (if $u == null then "" else
           (($u.input_tokens // 0) + ($u.cache_creation_input_tokens // 0) + ($u.cache_read_input_tokens // 0)) as $t
           | if $t == 0 then "" else (($u.cache_read_input_tokens // 0) / $t * 100 | rnd | tostring) end
         end),
        (if $cold or $pc.caching_observed != true or $left == null or $left <= 0 then ""
         elif $left < 60 then "<1m"
         else "\($left / 60 | floor)m" end),
        ($pc.ttl // ""),
        ($pc.hit_ratio | if . == null then "" else (. * 100 | rnd | tostring) end),
        (if $cold then "1" else "" end),
        (if $pc.caching_observed == true and ($cold | not) then "1" else "" end),
        ($d.rate_limits.five_hour | limit("%H:%M")),
        ($d.rate_limits.seven_day | limit("%a %H:%M")),
        ($d.session_id // ""),
        # No field says what a session bills to, so infer it:
        # Fable always runs on usage credits, others once a plan limit is spent.
        (if (($d.model.id // "") | startswith("claude-fable"))
            or ([$d.rate_limits.five_hour, $d.rate_limits.seven_day]
                | any(.used_percentage != null and .used_percentage >= 100 and (.resets_at == null or .resets_at > now)))
         then "1" else "" end)
      ]
    | join("\u001f")
  ' 2>/dev/null
)

[ -z "$dir" ] && dir=$PWD

# Remote Control: shows that it is turned on, not that the connection is healthy.
# The status JSON has no field for this, so read Claude Code's per-process
# session files (internal, undocumented format). bridgeSessionId is set while
# Claude Code holds a Remote Control session. The newest file for this session
# wins, in case an old process left one behind.
remote=""
if [ -n "$sid" ]; then
  remote=$(jq -rs --arg sid "$sid" '
    map(select(.sessionId == $sid)) | max_by(.startedAt) | .bridgeSessionId // empty
  ' "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"/sessions/*.json 2>/dev/null)
fi

# Usage credits: also absent from the status JSON, so ask the (undocumented)
# endpoint behind /usage, with Claude Code's own OAuth token. The response is
# cached and shared between sessions; failed tries count towards the interval
# too. Figures not refreshed for an hour are dropped.
credits=""
usage_credits() {
  local config=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
  local dir=${XDG_CACHE_HOME:-$HOME/.cache}/claude-statusline
  local file=$dir/credits.json old now body new
  now=$(date +%s)
  old=$(jq -c . "$file" 2>/dev/null)
  [ -n "$old" ] || old='{}'

  save() { printf '%s' "$1" >"$file.$$" && mv -f -- "$file.$$" "$file"; }

  if jq -e --argjson now "$now" '$now - (.tried // 0) >= 120' <<<"$old" >/dev/null; then
    mkdir -p "$dir" || return
    old=$(jq -c --argjson now "$now" '.tried = $now' <<<"$old")
    save "$old"
    # The token goes through a pipe so it never shows up in the process list.
    body=$(jq -er '.claudeAiOauth.accessToken | "Authorization: Bearer \(.)"' "$config/.credentials.json" 2>/dev/null |
      curl -sf -m 3 -H @- -H 'anthropic-beta: oauth-2025-04-20' https://api.anthropic.com/api/oauth/usage 2>/dev/null)
    new=$(jq -ce --argjson now "$now" '.extra_usage | select(.is_enabled and .used_credits != null)
      | {tried: $now, fetched: $now, used: .used_credits, limit: .monthly_limit, places: (.decimal_places // 2)}' <<<"$body" 2>/dev/null) &&
      old=$new && save "$old"
  fi

  # -> "$used/$limit", percentage, color (the last two empty without a limit).
  jq -r --argjson now "$now" '
    def heat: if . < 55 then "100;200;100" elif . < 70 then "240;200;80" elif . < 85 then "255;170;50" else "255;68;68" end;
    select($now - (.fetched // 0) < 3600)
    | pow(10; .places) as $unit
    | def money: (. / $unit * 100 | round) as $c
        | "$\($c / 100 | floor)" + (if $c % 100 == 0 then "" else ".\($c % 100 + 100 | tostring | .[1:])" end);
      (if (.limit // 0) > 0 then .used / .limit * 100 else null end) as $p
    | [ (.used | money) + (if $p == null then "" else "/\(.limit | money)" end),
        (if $p == null then "" else ($p | round | tostring) end),
        (if $p == null then "" else ($p | heat) end) ]
    | join("\u001f")
  ' <<<"$old"
}
if [ -n "$on_credits" ]; then
  IFS=$'\x1f' read -r credits pctc heatc < <(usage_credits)
fi

# Dir: relative to ~.
case "$dir" in
  "$HOME")   shown="~" ;;
  "$HOME"/*) shown="~/${dir#"$HOME"/}" ;;
  *)         shown=$dir ;;
esac

R=$'\033[0m'; B=$'\033[1m'; D=$'\033[2m'
blue=$'\033[34m'
c() { printf '\033[38;2;%sm' "$1"; }
gray="$(c '140;140;140')"

sep="${D} │ ${R}"
join() {
  local out="" x
  for x in "$@"; do out="${out:+$out$sep}$x"; done
  printf '%s' "$out"
}

# limit LABEL PCT COLOR RESET
limit() {
  local out
  out="${gray}$1${R} $(c "$3")$2%${R}"
  [ -n "$4" ] && out="$out ${gray}↻ $4${R}"
  printf '%s' "$out"
}

l1=(); l2=()

# Line 1
m=""
if [ -n "$model" ]; then
  m="$(c '255;255;255')${B}${model}${R}"
  [ -n "$ctxsize" ] && m="$m ${D}(${ctxsize})${R}"
elif [ -n "$ctxsize" ]; then
  m="${D}(${ctxsize})${R}"
fi
if [ -n "$effort" ]; then
  case "$effort" in
    low)         ico="◔" ;;
    medium)      ico="◑" ;;
    high)        ico="◕" ;;
    xhigh)       ico="$(c '255;170;50')●$(c '180;160;220')" ;;
    max)         ico="$(c '255;68;68')◆$(c '180;160;220')" ;;
    *)           ico="○" ;;
  esac
  m="${m:+$m }$(c '180;160;220')${ico} ${effort}${R}"
fi
[ -n "$m" ] && l1+=("$m")
# Context bar and session token totals share one section.
ctx="${bar:+$(c "$heat")${bar} ${pctr}%${R}}"
[ -n "$tokens" ] && ctx="${ctx:+$ctx }${tokens}"
[ -n "$ctx" ] && l1+=("$ctx")
# Cache: the session's cache TTL ("5m" / "1h") as a gray label, like the
# limits' "5h"/"7d"; per-turn hit ratio, the session ratio after a gray slash,
# the state icon (green ⟳ warm, blue ❄ cold), then a gray countdown until the
# cache goes cold (omitted with no expires_at or once cold).
if [ -n "$cache" ] || [ -n "$sess" ] || [ -n "$cdown" ] || [ -n "$cold" ] || [ -n "$live" ]; then
  if [ -n "$cold" ]; then cico="❄"; cc='90;160;255'; else cico="⟳"; cc='100;200;100'; fi
  ch=""
  [ -n "$cache" ] && ch="$(c "$cc")${cache}%${R}"
  [ -n "$sess" ] && ch="$ch${gray}${ch:+/}${sess}%${R}"
  ch="${ch:+$ch }$(c "$cc")${cico}${R}"
  [ -n "$cdown" ] && ch="$ch ${gray}${cdown}${R}"
  [ -n "$ttl" ] && ch="${gray}${ttl}${R} $ch"
  l1+=("$ch")
fi
# Usage credits replace the plan limits; without figures, the limits stay.
if [ -n "$credits" ]; then
  u=$credits
  [ -n "$pctc" ] && u="$u $(c "$heatc")${pctc}%${R}"
  l1+=("$u")
else
  [ -n "$pct5" ] && l1+=("$(limit 5h "$pct5" "$heat5" "$reset5")")
  [ -n "$pct7" ] && l1+=("$(limit 7d "$pct7" "$heat7" "$reset7")")
fi

# Line 2
d="${blue}${shown}${R}"
[ -n "$remote" ] && d="$(c '100;200;100')⇄${R} $d"
l2+=("$d")

printf '%s\n%s' "$(join "${l1[@]}")" "$(join "${l2[@]}")"
exit 0
