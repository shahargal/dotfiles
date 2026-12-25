#!/usr/bin/env bash
# Cursor CLI status line, styled like packages/agents/claude/statusline-command.sh.
# Format: <model> [<params>] [Max]  <branch>  <session>  NN%/SIZE (K or M)  (Xm)
# Cursor's payload has no cost or rate-limit fields, so those parts are omitted.

input=$(cat)
fmt_size() {
  if [ "$1" -ge 1000000 ]; then
    awk -v n="$1" 'BEGIN { s = sprintf("%.1f", n / 1000000); sub(/\.0$/, "", s); print s "M" }'
  else
    echo "$(( $1 / 1000 ))K"
  fi
}
get() { jq -r "$1 // empty" <<<"$input"; }

model=$(get '.model.display_name')
params=$(get '.model.param_summary')
max_mode=$(get '.model.max_mode')
pct=$(get '.context_window.used_percentage')
ctx_size=$(get '.context_window.context_window_size')
transcript=$(get '.transcript_path')
session_id=$(get '.session_id')
session_name=$(get '.session_name')
cwd=$(get '.workspace.current_dir // .cwd')

label="${model:-unknown}"
# display_name often already ends with the params ("Grok 4.7 500K High").
[ -n "$params" ] && [[ "$model" != *"$params"* ]] && label="$label $params"
[ "$max_mode" = "true" ] && [[ "$model" != *Max* ]] && label="$label Max"

out=$(printf '\033[36m%s\033[0m' "$label")

# Branch name, or short SHA when detached; empty outside a repo.
if [ -n "$cwd" ] && [ -d "$cwd" ]; then
  branch=$(git -C "$cwd" --no-optional-locks branch --show-current 2>/dev/null)
  [ -z "$branch" ] && branch=$(git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  [ -n "$branch" ] && out+=$(printf '  \033[35m%s\033[0m' "$branch")
fi
# Chat name, after the branch.
[ -n "$session_name" ] && out+=$(printf '  \033[34m%s\033[0m' "$session_name")

if [ -n "$pct" ]; then
  pct=$(printf '%.0f' "$pct")
  if [ "$pct" -ge 80 ]; then
    ctx_color='\033[31m'
  elif [ "$pct" -ge 60 ]; then
    ctx_color='\033[33m'
  else
    ctx_color='\033[32m'
  fi
  out+=$(printf "  ${ctx_color}%s%%\033[0m" "$pct")
  [ -n "$ctx_size" ] && out+=$(printf '\033[90m/%s\033[0m' "$(fmt_size "$ctx_size")")
fi

# Session duration: Cursor doesn't report it. Use the transcript's (or its
# folder's) creation time; before either exists, remember when we first saw
# this session.
birth() { stat -f %B "$1" 2>/dev/null || stat -c %W "$1" 2>/dev/null; }
start=""
for f in "$transcript" "$(dirname "$transcript")"; do
  if [ -n "$transcript" ] && [ -e "$f" ]; then
    start=$(birth "$f")
    break
  fi
done
if [ -z "$start" ] && [ -n "$session_id" ]; then
  stamp="${TMPDIR:-/tmp}/cursor-statusline/$session_id"
  if [ ! -f "$stamp" ]; then
    mkdir -p "${stamp%/*}" && date +%s >"$stamp"
  fi
  start=$(cat "$stamp" 2>/dev/null)
fi
if [ -n "$start" ] && [ "$start" -gt 0 ] 2>/dev/null; then
  out+=$(printf '  \033[90m(%sm)\033[0m' "$(( ($(date +%s) - start) / 60 ))")
fi

printf '%s' "$out"
