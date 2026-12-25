#!/usr/bin/env bash
# fzf picker for tmux sessions.
# Called from tmux display-popup; lists every session (attached first) and
# hands the pick to term-focus, which raises the terminal window already
# attached to that session, or switches the current client if there is none.

FOCUS_CMD="$HOME/dotfiles_scripts/inner/term-focus"

command -v fzf >/dev/null 2>&1 || exit 0

CURRENT_SESSION="$(tmux display-message -p '#{client_session}' 2>/dev/null)"

DIM="\033[38;2;136;136;136m"
CURRENT="\033[38;2;250;121;0m"
RESET="\033[0m"

lines=""
while IFS=$'\t' read -r name windows attached; do
    [ -n "$name" ] || continue
    if [ "$name" = "$CURRENT_SESSION" ]; then
        marker="${CURRENT}*${RESET}"
    elif [ "$attached" = "1" ]; then
        marker="${DIM}+${RESET}"
    else
        marker="${DIM} ${RESET}"
    fi
    display="$(printf "%b %s  ${DIM}(%sw)${RESET}" "$marker" "$name" "$windows")"
    # attached sessions sort first, current session last among them
    if [ "$name" = "$CURRENT_SESSION" ]; then
        rank=1
    elif [ "$attached" = "1" ]; then
        rank=0
    else
        rank=2
    fi
    lines+="$rank	$display	$name"$'\n'
done < <(tmux list-sessions -F '#{session_name}	#{session_windows}	#{session_attached}' 2>/dev/null)

[ -n "$lines" ] || exit 0

selected="$(printf '%s' "$lines" | sort -s -k1,1n | fzf --ansi --no-sort --reverse --no-info \
    --prompt='Sessions> ' \
    --header='Jump to tmux session' \
    --delimiter=$'\t' --with-nth=2 \
    --pointer='>' --no-multi)"

[ -z "$selected" ] && exit 0

session="$(echo "$selected" | cut -f3)"
[ -n "$session" ] && "$FOCUS_CMD" "$session"
