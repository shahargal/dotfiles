#!/usr/bin/env bash
payload=$(cat)

jq_or_python() {
  if command -v jq &>/dev/null; then
    echo "$payload" | jq -r "$1"
  else
    echo "$payload" | python3 -c "
import sys, json
d = json.load(sys.stdin)
keys = '$1'.strip('.').split('.')
v = d
for k in keys:
  if isinstance(v, dict):
    v = v.get(k)
  else:
    v = None
    break
if v is None: print('${2:-}')
elif isinstance(v, bool): print(str(v).lower())
else: print(v)
"
  fi
}

model=$(jq_or_python '.model.display_name' 'unknown')
pct=$(jq_or_python '.context_window.used_percentage' '0' | cut -d. -f1)
ctx_size=$(jq_or_python '.context_window.context_window_size' '0')
thinking=$(jq_or_python '.thinking.enabled' 'false')
effort=$(jq_or_python '.effort.level' '')
fast=$(jq_or_python '.fast_mode' 'false')
cost=$(jq_or_python '.cost.total_cost_usd' '0')
duration_ms=$(jq_or_python '.cost.total_duration_ms' '0')
session_limit=$(jq_or_python '.rate_limits.five_hour.used_percentage' '0' | cut -d. -f1)
weekly_limit=$(jq_or_python '.rate_limits.seven_day.used_percentage' '0' | cut -d. -f1)
session_name=$(jq_or_python '.session_name' '')
[ "$session_name" = "null" ] && session_name=""
cwd=$(jq_or_python '.workspace.current_dir' '')
[ -z "$cwd" ] || [ "$cwd" = "null" ] && cwd=$(jq_or_python '.cwd' '')

# Branch name, or short SHA when detached; empty outside a repo.
branch=""
if [ -n "$cwd" ] && [ -d "$cwd" ]; then
  branch=$(git -C "$cwd" --no-optional-locks branch --show-current 2>/dev/null)
  [ -z "$branch" ] && branch=$(git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
fi

fmt_size() {
  if [ "$1" -ge 1000000 ]; then
    awk -v n="$1" 'BEGIN { s = sprintf("%.1f", n / 1000000); sub(/\.0$/, "", s); print s "M" }'
  else
    echo "$(( $1 / 1000 ))K"
  fi
}
ctx_k=$(fmt_size "${ctx_size:-0}")
duration_min=$((duration_ms / 60000))

label="$model"
[ "$thinking" = "true" ] && label="$label Thinking"
[ "$fast" = "true" ] && label="$label Fast"
[ -n "$effort" ] && label="$label $(printf '%s' "${effort:0:1}" | tr '[:lower:]' '[:upper:]')${effort:1}"

if [ "$pct" -ge 80 ]; then
  ctx_color="\033[31m"
elif [ "$pct" -ge 60 ]; then
  ctx_color="\033[33m"
else
  ctx_color="\033[32m"
fi

cost_fmt=$(printf '%.2f' "$cost" 2>/dev/null || echo "$cost")

branch_fmt=""
[ -n "$branch" ] && branch_fmt=$(printf '  \033[35m%s\033[0m' "$branch")
# Session name (/rename), after the branch.
[ -n "$session_name" ] && branch_fmt+=$(printf '  \033[34m%s\033[0m' "$session_name")

printf "\033[36m%s\033[0m%s  ${ctx_color}%s%%\033[90m/%s\033[0m  \033[33m\$%s \033[90m(%sm)\033[0m \033[90m|\033[0m \033[90mS:\033[0m%s%%  \033[90mW:\033[0m%s%%" \
  "$label" "$branch_fmt" "$pct" "$ctx_k" "$cost_fmt" "$duration_min" "$session_limit" "$weekly_limit"
