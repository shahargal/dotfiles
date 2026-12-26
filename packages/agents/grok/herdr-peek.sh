#!/usr/bin/env bash
# Grok hook -> the Herdr app's hover card (mods/tree-sidebar): keeps each chat's last
# prompt and reply in ~/.local/state/herdr-app/grok-peeks/<session id>.json, as Grok's own
# chats are databases the sidebar can't read. Runs on UserPromptSubmit and Stop, only
# inside Herdr. The files are private to this user, clipped, and go after 30 days.
#
# Prints nothing and always exits 0: both hooks can block Grok.

exec >/dev/null 2>&1
input=$(cat)
unset OSC7577_TOKEN # not for the children's environment
[ -n "${HC_TERMINAL_ID:-}" ] && [ -z "${REX_BLOCK:-}" ] || exit 0

# A subagent's turn fires the hooks too; the card shows the chat's own.
session=$(jq -r 'select((.subagentType // .subagent_type // "") == "") | .sessionId // ""' <<<"$input")
[[ $session =~ ^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$ ]] || exit 0

umask 077
dir=$HOME/.local/state/herdr-app/grok-peeks
mkdir -p "$dir" && chmod 700 "$dir" || exit 0
file=$dir/$session.json
tmp=$(mktemp "$dir/.new.XXXXXX") || exit 0
trap 'rm -f "$tmp"' EXIT

old=$(jq -c 'objects' "$file") || old=
jq -c --argjson old "${old:-null}" '
  def clip: if type == "string" and test("\\S") then .[:4000] else null end;
  (now * 1000 | floor) as $at
  | ($old // {})
    + (if .cwd then {cwd} else {} end)
    + (if .hook_event_name == "UserPromptSubmit" and (.prompt | clip) then {prompt: (.prompt | clip)} else {} end)
    + (if .hook_event_name == "Stop" and (.lastAssistantMessage | clip)
       then {reply: (.lastAssistantMessage | clip), replyAt: $at} else {} end)
' <<<"$input" >"$tmp" && [ -s "$tmp" ] && mv -f "$tmp" "$file"

find "$dir" -type f -mtime +30 -delete
exit 0
