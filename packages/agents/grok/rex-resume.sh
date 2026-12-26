#!/usr/bin/env bash
# Grok hook -> Rex Program Resume (OSC 7577,
# https://www.superlogical.com/rex/docs/build/program-resume).
#
# Grok reports its status to Rex itself (OSC 7501, [ui.notifications]
# program_status = "auto"), so unlike ../cursor/rex-status.sh this hook does no
# status reporting. What Grok doesn't report is how to start it again, so this
# reports `grok --resume <session id>` on its behalf. Rex trusts it through the
# `grok` rule in ../rex/init.lua.
#
# Registered by hooks/rex.json (-> ~/.grok/hooks/rex.json) on SessionStart and
# UserPromptSubmit (the prompt makes the session in use win when several are
# open). No clear on SessionEnd: the record goes away by itself once grok
# exits, and a clear at shutdown would stop the restore.
#
# Prints nothing and always exits 0: a UserPromptSubmit hook can block prompts.

input=$(cat 2>/dev/null)

# Keep the token out of every child's environment.
token=${OSC7577_TOKEN:-}
unset OSC7577_TOKEN
# Rex or the Herdr app (hc), which takes the same report.
[ -n "${REX_BLOCK:-}${HC_TERMINAL_ID:-}" ] && [ -n "$token" ] || exit 0

# A subagent's prompt fires the hook too; its session isn't the one to resume.
IFS=$'\t' read -r session cwd < <(jq -r '
  select((.subagentType // .subagent_type // "") == "")
  | [.sessionId // "", .cwd // ""] | @tsv' <<<"$input" 2>/dev/null)
[[ ${session:-} =~ ^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$ ]] || exit 0

# Hooks run under Grok's agent host, which has no tty: walk up to grok itself.
pid=$PPID tty=
while [ "${pid:-0}" -gt 1 ]; do
  read -r ppid t cmd < <(ps -o ppid=,tty=,command= -p "$pid" 2>/dev/null)
  cmd=${cmd%% *}
  if [ "${cmd##*/}" = grok ] && [ "$t" != "??" ]; then tty=/dev/$t; break; fi
  pid=$ppid
done
[ -n "$tty" ] && [ -w "$tty" ] || exit 0

b64() { printf '%s' "$1" | base64 | tr -d '\n'; }
body="pid=$pid:time=$(date +%s):argv=$(b64 grok),$(b64 --resume),$(b64 "$session")"
[[ $cwd == /* ]] && body+=":cwd=$(b64 "$cwd")"
# Herdr's own key: names the chat, for its restart, fork and hover card. Rex gets the standard report.
[ -z "${REX_BLOCK:-}" ] && body+=":session=$(b64 "grok:$session")"
mac=$(printf '%s:%s' "$body" "$token" | shasum -a 256 | cut -d' ' -f1)
printf '\033]7577;%s:mac=%s\033\\' "$body" "$mac" 2>/dev/null >"$tty"
exit 0
