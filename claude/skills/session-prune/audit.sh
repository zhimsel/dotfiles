#!/usr/bin/env bash
# Read-only audit of Claude Code sessions. Prints TSV:
# tier  date  id  project  prompts  tools  prlinks  title  first_prompt
# tier A = no tool calls, no title; B = disposable-looking (keepalive/caveman/probe) but used tools;
# C = untitled, used tools (review before pruning); K = titled or multi-prompt real work (keep).
cd ~/.claude/projects || exit 1
find . -mindepth 2 -maxdepth 2 -name '*.jsonl' | while read -r f; do
  jq -rs --arg f "$f" --arg mt "$(date -r "$f" +%F)" '
    def txt: (.message.content | if type=="string" then . else ([.[]?|select(.type=="text")|.text]|join(" ")) end);
    [.[]|select(.type=="user" and (.isSidechain|not) and (.isMeta|not) and ((.message.content|type)=="string" or ([.message.content[]?|.type]|index("tool_result")|not)))] as $u
    | ([.[]|select(.type=="custom-title")|.customTitle]|last // ([.[]|select(.type=="ai-title")|.aiTitle]|last) // "") as $ai
    | ([.[]|select(.type=="custom-title")]|length) as $named
    | ([.[]|select(.type=="assistant")|.message.content[]?|select(.type=="tool_use")]|length) as $tools
    | ($u[0]|txt|gsub("<command-message>[^<]*</command-message>|<command-name>|</command-name>";"")|gsub("[\t\n|]";" ")|.[0:60]) as $fp
    | [$f, $mt, ($f|sub(".*/";"")|sub("\\.jsonl$";"")), ($f|split("/")[1]), ($u|length), $tools,
       ([.[]|select(.type=="pr-link")]|length), (if $named>0 then $ai else "" end), $fp] | @tsv' "$f" 2>/dev/null
done | awk -F'\t' '{
  tier="K"
  if ($8=="" && $6==0) tier="A"
  else if ($8=="" && $5<=3 && $9 ~ /keepalive|caveman|ping|say ok|reply with/) tier="B"
  else if ($8=="" && $5==1) tier="C"
  p=$4; sub("^-home-zach-","",p); sub("^dev-","",p); if (p=="dev") p="~/dev"
  print tier "\t" $2 "\t" $3 "\t" p "\t" $5 "\t" $6 "\t" $7 "\t" $8 "\t" $9 }' | sort -k1,1 -k2,2
