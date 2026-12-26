#!/usr/bin/env bash
# Grok hook -> the Herdr app's mods (tree-sidebar, fork): keeps what they show of each chat in
# ~/.local/state/herdr-app/grok-peeks/<session id>.json, as Grok's own chats are databases they
# can't read: the last prompt and reply, the permission mode (F8 and fork pass it on) and the
# background commands still running. A fork by mods/fork gets a row in grok-forks.tsv, the shape
# of claude-forks.tsv. Runs on SessionStart, UserPromptSubmit and Stop, only inside Herdr.
# The files are private to this user, clipped, and go after 30 days (../grok-status too, which
# statusline.sh writes).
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
state=$HOME/.local/state/herdr-app
dir=$state/grok-peeks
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
    # SessionStart says "default" whatever the mode is.
    + (if .hook_event_name != "SessionStart" and .permissionMode then {mode: .permissionMode} else {} end)
    # Listed at each turn end, also the one a finished command wakes; a new process has none.
    + (if .hook_event_name == "SessionStart" then {background: []}
       elif .hook_event_name == "Stop" and (.backgroundTasks | type) == "array" then
         {background: [.backgroundTasks[] | select(.type == "shell" or .type == "monitor") | .id as $id
           | {id, type, text: ((.description // .command // "") | tostring | .[:200]),
              at: (first($old.background[]? | select(.id == $id) | .at) // $at)}]}
       else {} end)
    + (if .hook_event_name == "UserPromptSubmit" and (.prompt | clip) then {prompt: (.prompt | clip)} else {} end)
    + (if .hook_event_name == "Stop" and (.lastAssistantMessage | clip)
       then {reply: (.lastAssistantMessage | clip), replyAt: $at} else {} end)
' <<<"$input" >"$tmp" && [ -s "$tmp" ] && mv -f "$tmp" "$file"

# mods/fork starts a fork with HERDR_GROK_FORK=<parent id>:<random>. One row per launch: a later
# /new or /resume in the same grok fires this with the same variable.
if [[ ${HERDR_GROK_FORK:-} =~ ^([0-9a-fA-F-]{36}):([0-9a-fA-F-]{36})$ ]]; then
  parent=${BASH_REMATCH[1]} launch=${BASH_REMATCH[2]} forks=$state/grok-forks.tsv
  if [ "$parent" != "$session" ] && ! grep -q "$launch" "$forks"; then
    printf '%s\t%s\t%s000\tgrok/%s.jsonl\tgrok/%s.jsonl\t%s\n' "$session" "$parent" "$(date +%s)" "$session" "$parent" "$launch" >>"$forks"
  fi
fi

find "$dir" "$state/grok-status" -type f -mtime +30 -delete
exit 0
