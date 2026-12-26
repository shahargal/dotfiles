#!/usr/bin/env bash
# Grok CLI status line, styled like packages/agents/claude/statusline-command.sh.
# Format: <model> [<Effort>]  <branch>  <session>  NN%/SIZE  $cost (Xm)
# Grok's payload has no rate-limit or fast-mode fields, so those parts are
# omitted; cost is absent until something in the session has a price.
# Payload: ~/.grok/docs/user-guide/25-status-line.md ("Available data").

input=$(cat)
get() { jq -r "$1 // empty" <<<"$input"; }

fmt_size() {
  if [ "$1" -ge 1000000 ]; then
    awk -v n="$1" 'BEGIN { s = sprintf("%.1f", n / 1000000); sub(/\.0$/, "", s); print s "M" }'
  else
    echo "$(( $1 / 1000 ))K"
  fi
}

model=$(get '.model.display_name')
effort=$(get '.effort.level')
session_name=$(get '.session_name')
pct=$(get '.context_window.used_percentage')
ctx_size=$(get '.context_window.context_window_size')
cost=$(get '.cost.total_cost_usd')
duration_ms=$(get '.cost.total_duration_ms')
branch=$(get '.workspace.branch')
cwd=$(get '.workspace.current_dir // .cwd')

# The Herdr app's hover card shows the model and context (mods/tree-sidebar/grok.js).
if [ -n "${HC_TERMINAL_ID:-}" ] && [ -z "${REX_BLOCK:-}" ]; then
  (
    umask 077
    id=$(get '.session_id')
    [[ $id =~ ^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$ ]] || exit
    file=$HOME/.local/state/herdr-app/grok-status/$id.json
    new=$(jq -c '{model: .model.display_name, context: .context_window.context_tokens}' <<<"$input")
    [ -n "$new" ] && [ "$new" != "$(cat "$file")" ] || exit
    mkdir -p "${file%/*}" && printf '%s\n' "$new" >"$file.$$" && mv -f "$file.$$" "$file"
  ) >/dev/null 2>&1
fi

label="${model:-unknown}"
[ -n "$effort" ] && label="$label $(printf '%s' "${effort:0:1}" | tr '[:lower:]' '[:upper:]')${effort:1}"

out=$(printf '\033[36m%s\033[0m' "$label")

# Branch name, or short SHA when detached; empty outside a repo.
if [ -z "$branch" ] && [ -n "$cwd" ] && [ -d "$cwd" ]; then
  branch=$(git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
fi
[ -n "$branch" ] && out+=$(printf '  \033[35m%s\033[0m' "$branch")
# Session (tab) name, after the branch.
[ -n "$session_name" ] && out+=$(printf '  \033[34m%s\033[0m' "$session_name")

pct=${pct:-0}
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

out+="  "
[ -n "$cost" ] && out+=$(printf '\033[33m$%.2f\033[0m ' "$cost")
[ -n "$duration_ms" ] && out+=$(printf '\033[90m(%sm)\033[0m' "$(( ${duration_ms%.*} / 60000 ))")

printf '%s\n' "$out"
