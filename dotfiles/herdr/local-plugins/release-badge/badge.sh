#!/usr/bin/env bash
# Sets the `$release` workspace token from the ez release plugin's git config:
#   base   (checkout of the release itself)  → "rel 1.2"
#   target (feature ported onto a release)   → "→ 1.2"
# and clears it on any other workspace. With an event, only that workspace is
# updated; without one (startup), every workspace is.
set -uo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:${PATH:-}"
H="${HERDR_BIN_PATH:-herdr}"
SOURCE="plugin:local.release-badge"

badge() {
  local ws="$1" cwd="$2" branch rel kind
  [ -n "$ws" ] || return 0
  branch=$(git -C "$cwd" symbolic-ref -q --short HEAD 2>/dev/null)
  if [ -n "$branch" ]; then
    rel=$(git -C "$cwd" config --get "branch.$branch.ez-release" 2>/dev/null)
    kind=$(git -C "$cwd" config --get "branch.$branch.ez-release-kind" 2>/dev/null)
  fi
  if [ -z "${rel:-}" ]; then
    "$H" workspace report-metadata "$ws" --source "$SOURCE" --clear-token release >/dev/null 2>&1
    return 0
  fi
  local label
  if [ "$kind" = "base" ]; then label="rel ${rel##*/}"; else label="→ ${rel##*/}"; fi
  "$H" workspace report-metadata "$ws" --source "$SOURCE" --token "release=$label" >/dev/null 2>&1
}

ev="${HERDR_PLUGIN_EVENT_JSON:-}"
if [ -n "$ev" ]; then
  ws=$(printf '%s' "$ev" | jq -r '.data.workspace.workspace_id // .data.worktree.open_workspace_id // .data.workspace_id // empty')
  cwd=$(printf '%s' "$ev" | jq -r '.data.workspace.worktree.checkout_path // .data.worktree.path // empty')
  if [ -n "$ws" ] && [ -z "$cwd" ]; then
    cwd=$("$H" workspace list 2>/dev/null |
      jq -r --arg w "$ws" '.result.workspaces[] | select(.workspace_id == $w) | .worktree.checkout_path // empty')
  fi
  [ -n "$cwd" ] && badge "$ws" "$cwd"
  exit 0
fi

"$H" workspace list 2>/dev/null |
  jq -r '.result.workspaces[] | select(.worktree.checkout_path != null) | "\(.workspace_id)\t\(.worktree.checkout_path)"' |
  while IFS=$'\t' read -r ws cwd; do badge "$ws" "$cwd"; done
exit 0
