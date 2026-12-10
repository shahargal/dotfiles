#!/usr/bin/env bash
# Opens the reviewr (git) pane as a right split when a worktree workspace is
# born, then shrinks it to GIT_PANE_PERCENT of the width. Replaces reviewr's
# own auto-open (disabled via auto_open = false), which always splits 50/50.
set -uo pipefail

GIT_PANE_PERCENT="${GIT_PANE_PERCENT:-30}"

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:${PATH:-}"
H="${HERDR_BIN_PATH:-herdr}"
ev="${HERDR_PLUGIN_EVENT_JSON:-}"
[ -n "$ev" ] || exit 0

# Re-opening an already-live workspace is a focus, not a birth.
printf '%s' "$ev" | jq -e '.data.already_open == true' >/dev/null 2>&1 && exit 0

ws=$(printf '%s' "$ev" | jq -r '.data.workspace.workspace_id // .data.worktree.open_workspace_id // empty')
cwd=$(printf '%s' "$ev" | jq -r '.data.workspace.worktree.checkout_path // .data.worktree.path // empty')
[ -n "$ws" ] && [ -n "$cwd" ] || exit 0
git -C "$cwd" rev-parse --show-toplevel >/dev/null 2>&1 || exit 0

# A release checkout (ez release plugin, kind=base) is for reading and running
# the release, not reviewing a change: no git pane there.
branch=$(git -C "$cwd" symbolic-ref -q --short HEAD 2>/dev/null)
[ -n "$branch" ] && [ "$(git -C "$cwd" config --get "branch.$branch.ez-release-kind" 2>/dev/null)" = base ] && exit 0

panes_json=$("$H" pane list --workspace "$ws" 2>/dev/null) || exit 0

# Skip if a reviewr pane is already running in this workspace.
for p in $(printf '%s' "$panes_json" | jq -r '.result.panes[].pane_id // empty'); do
  if "$H" pane process-info --pane "$p" 2>/dev/null | jq -e '
      [.result.process_info.foreground_processes[]?
        | select(((.argv0 // "") | split("/") | last) == "herdr-reviewr"
              or (((.argv // [])[0] // "") | split("/") | last) == "herdr-reviewr")]
      | length > 0' >/dev/null 2>&1; then
    exit 0
  fi
done

target=$(printf '%s' "$panes_json" | jq -r '.result.panes[0].pane_id // empty')
[ -n "$target" ] || exit 0

# The target pane's rect becomes the rect of the split we are about to create.
rect=$("$H" pane layout --pane "$target" 2>/dev/null |
  jq -c --arg p "$target" '.result.layout.panes[] | select(.pane_id == $p) | .rect')

new=$("$H" plugin pane open --plugin persiyanov.reviewr --entrypoint pane \
  --placement split --direction right --target-pane "$target" \
  --cwd "$cwd" --no-focus 2>/dev/null |
  jq -r '.result.plugin_pane.pane.pane_id // empty')
[ -n "$new" ] || exit 0

# `pane resize --amount` shifts the split ratio by that delta; aim the ratio at
# (100 - GIT_PANE_PERCENT)%.
ratio=$("$H" pane layout --pane "$new" 2>/dev/null |
  jq -r --argjson r "${rect:-null}" '
    [.result.layout.splits[] | select(.direction == "right" and ($r == null or .rect == $r))]
    | (first // empty) | .ratio')
[ -n "$ratio" ] || ratio=0.5
delta=$(awk -v r="$ratio" -v p="$GIT_PANE_PERCENT" 'BEGIN { printf "%.4f", (1 - p / 100) - r }')
awk -v d="$delta" 'BEGIN { exit !(d > 0) }' &&
  "$H" pane resize --pane "$new" --direction right --amount "$delta" >/dev/null 2>&1
exit 0
