#!/usr/bin/env bash
# Cursor CLI hook -> Rex agent status.
#
# Claude Code reports its state to Rex itself with OSC 7501 escape sequences;
# cursor-agent doesn't, so its Rex pane never shows working/blocked/done. This
# hook writes the sequence to the agent's terminal on each Cursor hook event.
#
# Usage (in ~/.cursor/hooks.json): rex-status.sh <event>
#   start | prompt | activity | shell-before | shell-after | stop | end
#
# OSC 7501 payload: colon-separated key=value (state, app, kind, msg; msg is
# base64). state=clear removes the record.

event=${1:-}
input=$(cat 2>/dev/null)

# Program Resume token (OSC 7577): keep it out of every child's environment.
resume_token=${OSC7577_TOKEN:-}
unset OSC7577_TOKEN

# beforeShellExecution must answer; give the same answer the old agents-status
# hook did, so approval behaviour doesn't change.
[ "$event" = shell-before ] && printf '{"permission":"ask"}\n'

# Rex or the Herdr app (hc), which reads the same reports.
[ -n "${REX_BLOCK:-}${HC_TERMINAL_ID:-}" ] || exit 0

# The hook's stdout is captured by Cursor, so find the agent's tty by walking
# up the process tree.
find_tty() {
  local pid=$$ t
  while [ "${pid:-0}" -gt 1 ]; do
    t=$(ps -o tty= -p "$pid" 2>/dev/null | tr -d ' ')
    if [ -n "$t" ] && [ "$t" != "??" ] && [ -w "/dev/$t" ]; then
      echo "/dev/$t"
      return
    fi
    pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
  done
}
tty=$(find_tty)
[ -n "$tty" ] || exit 0

report() { # state [kind] [msg]
  local p="app=cursor-agent:state=$1"
  [ -n "${2:-}" ] && p+=":kind=$2"
  [ -n "${3:-}" ] && p+=":msg=$(printf '%s' "$3" | base64 | tr -d '\n')"
  printf '\033]7501;%s\033\\' "$p" >"$tty" 2>/dev/null
}

# Program Resume (OSC 7577, https://www.superlogical.com/rex/docs/build/program-resume):
# cursor-agent doesn't report how to start it again, so Rex couldn't bring it
# back after a reboot. Report `<agent> --resume <chat id>` on the agent's
# behalf (the spec lets a hook name another pid). Rex trusts it through the
# `cursor` rule in rex/init.lua. No clear on sessionEnd: the record goes away
# by itself ~2s after the agent exits, and a clear at shutdown would stop the
# restore.
agent_pid() { # nearest ancestor started as agent / cursor-agent
  local pid=$PPID a
  while [ "${pid:-0}" -gt 1 ]; do
    a=$(ps -o command= -p "$pid" 2>/dev/null)
    a=${a%% *}
    case "${a##*/}" in agent | cursor-agent) echo "$pid ${a##*/}"; return ;; esac
    pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
  done
}

resume_report() {
  [ -n "$resume_token" ] || return 0
  local chat pid prog cwd b64 body mac
  chat=$(jq -r '.conversation_id // .session_id // empty' <<<"$input" 2>/dev/null)
  [[ $chat =~ ^[0-9a-fA-F-]{36}$ ]] || return 0
  read -r pid prog <<<"$(agent_pid)"
  [ -n "$pid" ] || return 0
  cwd=$(lsof -a -p "$pid" -d cwd -Fn 2>/dev/null | sed -n 's/^n//p')
  b64() { printf '%s' "$1" | base64 | tr -d '\n'; }
  body="pid=$pid:time=$(date +%s):argv=$(b64 "$prog"),$(b64 --resume),$(b64 "$chat")"
  [[ $cwd == /* ]] && body+=":cwd=$(b64 "$cwd")"
  mac=$(printf '%s:%s' "$body" "$resume_token" | shasum -a 256 | cut -d' ' -f1)
  printf '\033]7577;%s:mac=%s\033\\' "$body" "$mac" >"$tty" 2>/dev/null
}

# A pending marker per tty: beforeShellExecution fires for auto-run commands
# too, so only show "blocked" if afterShellExecution hasn't come within 1.5s.
pending="${TMPDIR:-/tmp}/cursor-rex-status-$(basename "$tty").pending"

case "$event" in
  start) report idle; resume_report ;;
  prompt) rm -f "$pending"; report working; resume_report ;;
  activity) rm -f "$pending"; report working ;;
  shell-before)
    cmd=$(jq -r '.command // empty' <<<"$input" 2>/dev/null | head -n1 | cut -c1-80)
    report working
    marker=$$
    echo "$marker" >"$pending"
    (
      sleep 1.5
      [ "$(cat "$pending" 2>/dev/null)" = "$marker" ] || exit 0
      rm -f "$pending"
      report blocked permission "${cmd:-Requires permission}"
    ) </dev/null >/dev/null 2>&1 &
    ;;
  shell-after) rm -f "$pending"; report working ;;
  stop) rm -f "$pending"; report done ;;
  end) rm -f "$pending"; report clear ;;
esac
exit 0
