#!/usr/bin/env bash
# fzf picker for AI agent sessions.
# Called from tmux display-popup; reads agents-status state.json,
# presents a colored fzf list, and focuses the selected session.

STATE_FILE="$HOME/.cache/agents-status/state.json"
FOCUS_CMD="$HOME/agents-status/core/focus"

[ -f "$STATE_FILE" ] || exit 0
command -v fzf >/dev/null 2>&1 || exit 0

CURRENT_SESSION="$(tmux display-message -p '#{client_session}' 2>/dev/null)"

lines="$(python3 - "$STATE_FILE" <<'PY'
import json, sys, time

STATE_FILE = sys.argv[1]
STALE_SECONDS = 3600
PRIORITY = {"WAITING": 1, "INPROGRESS": 2, "DONE": 3, "IDLE": 4}
ICONS = {"WAITING": "W", "INPROGRESS": "●", "DONE": "✓", "IDLE": "○"}
COLORS = {
    "WAITING": (207, 19, 19),
    "INPROGRESS": (250, 121, 0),
    "DONE": (30, 136, 255),
    "IDLE": (21, 199, 12),
}

try:
    with open(STATE_FILE) as f:
        state = json.load(f)
except Exception:
    sys.exit(0)

now = time.time()
entries = []
for iid, entry in state.items():
    if not iid.startswith("tmux:"):
        continue
    status = entry.get("status")
    if not status or status not in PRIORITY:
        continue
    if now - entry.get("updated_at", 0) > STALE_SECONDS:
        continue
    entries.append((iid, entry))

if not entries:
    sys.exit(0)

entries.sort(key=lambda e: PRIORITY[e[1]["status"]])

for iid, entry in entries:
    status = entry.get("status", "")
    icon = ICONS.get(status, "?")
    r, g, b = COLORS.get(status, (136, 136, 136))

    parts = iid.split(":")
    tmux_session = parts[1] if len(parts) > 1 else ""
    tmux_window = parts[2] if len(parts) > 2 else ""

    title = entry.get("tmux_title", "")
    agent = entry.get("agent", "")
    repo = entry.get("repo", "")

    label = title or repo or tmux_session
    agent_tag = f"  ({agent})" if agent else ""

    display = f"\033[38;2;{r};{g};{b}m{icon}  {tmux_session}  |  {label}{agent_tag}\033[0m"
    print(f"{display}\t{tmux_session}\t{tmux_window}")
PY
)"

if [ -z "$lines" ]; then
    echo "No active agents"
    sleep 1
    exit 0
fi

selected="$(echo "$lines" | fzf --ansi --no-sort --reverse --no-info \
    --prompt='Agents> ' \
    --header='Jump to agent session' \
    --delimiter=$'\t' --with-nth=1 \
    --pointer='>' --no-multi)"

[ -z "$selected" ] && exit 0

session="$(echo "$selected" | cut -f2)"
window="$(echo "$selected" | cut -f3)"

if [ "$session" = "$CURRENT_SESSION" ]; then
    tmux select-window -t "$session:$window" 2>/dev/null
elif tmux list-clients -t "$session" 2>/dev/null | grep -q .; then
    "$FOCUS_CMD" "$session" "$window"
else
    # No terminal attached to this session — switch current client as last resort
    tmux select-window -t "$session:$window" 2>/dev/null
    tmux switch-client -t "$session" 2>/dev/null
fi
