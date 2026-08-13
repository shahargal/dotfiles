#!/usr/bin/env bash
# Cursor CLI status line - Starship-style line
# Format: branch | 󰧑 model | ▓▓░░░░░░░░ NN% | Xm Ys | +A -R

input=$(cat)

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // ""')
model=$(echo "$input" | jq -r '.model.display_name // ""')
transcript=$(echo "$input" | jq -r '.transcript_path // empty')
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')

branch=""
if [ -n "$cwd" ] && [ -d "$cwd" ]; then
    branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null ||
             git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
fi

duration_ms=""
if [ -n "$transcript" ] && [ -f "$transcript" ]; then
    if [ "$(uname -s)" = "Darwin" ]; then
        start=$(stat -f %B "$transcript" 2>/dev/null)
        if [ -z "$start" ] || [ "$start" = "0" ]; then
            start=$(stat -f %m "$transcript" 2>/dev/null)
        fi
    else
        start=$(stat -c %W "$transcript" 2>/dev/null)
        if [ -z "$start" ] || [ "$start" = "-" ] || [ "$start" = "0" ]; then
            start=$(stat -c %Y "$transcript" 2>/dev/null)
        fi
    fi
    if [ -n "$start" ] && [ "$start" -gt 0 ] 2>/dev/null; then
        duration_ms=$(( ($(date +%s) - start) * 1000 ))
    fi
fi

lines_added=""
lines_removed=""
if [ -n "$cwd" ] && [ -n "$branch" ]; then
    shortstat=$(git -C "$cwd" --no-optional-locks diff --shortstat HEAD 2>/dev/null)
    lines_added=$(echo "$shortstat" | grep -oE '[0-9]+ insertion' | grep -oE '[0-9]+')
    lines_removed=$(echo "$shortstat" | grep -oE '[0-9]+ deletion' | grep -oE '[0-9]+')
fi

TEAL='\033[38;2;58;224;180m'
GREEN='\033[38;2;7;181;22m'
RED='\033[38;2;255;85;85m'
RESET='\033[0m'

output=""

if [ -n "$branch" ]; then
    output+="$(printf "${TEAL}%s${RESET}" "$branch")"
fi

if [ -n "$model" ]; then
    output+=" | 󰧑 $model"
fi

if [ -n "$used_pct" ]; then
    used_int=$(printf '%.0f' "$used_pct")
    bar_width=10
    filled=$((used_int * bar_width / 100))
    empty=$((bar_width - filled))
    BAR_COLOR='\033[38;2;200;200;200m'
    DIM='\033[38;2;100;100;100m'
    bar=""
    [ "$filled" -gt 0 ] && bar+="$(printf "${BAR_COLOR}%*s" "$filled" "" | sed "s/ /▓/g")$(printf "${RESET}")"
    [ "$empty" -gt 0 ] && bar+="$(printf "${DIM}%*s" "$empty" "" | sed "s/ /░/g")$(printf "${RESET}")"
    output+=" | ${bar} ${used_int}%"
fi

if [ -n "$duration_ms" ]; then
    total_secs=$((duration_ms / 1000))
    hours=$((total_secs / 3600))
    mins=$(( (total_secs % 3600) / 60 ))
    secs=$((total_secs % 60))
    if [ "$hours" -gt 0 ]; then
        output+=" | ${hours}h${mins}m${secs}s"
    elif [ "$mins" -gt 0 ]; then
        output+=" | ${mins}m${secs}s"
    else
        output+=" | ${secs}s"
    fi
fi

if [ -n "$lines_added" ] || [ -n "$lines_removed" ]; then
    diff_str=""
    [ -n "$lines_added" ] && [ "$lines_added" -gt 0 ] && diff_str+="$(printf "${GREEN}+%s${RESET}" "$lines_added")"
    [ -n "$lines_removed" ] && [ "$lines_removed" -gt 0 ] && diff_str+="$(printf " ${RED}-%s${RESET}" "$lines_removed")"
    [ -n "$diff_str" ] && output+=" | $diff_str"
fi

printf "%b" "$output"
