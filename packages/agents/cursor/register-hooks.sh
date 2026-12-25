#!/bin/bash
# Register packages/agents/cursor/rex-status.sh (Cursor agent status -> Rex, via
# OSC 7501) in ~/.cursor/hooks.json, and drop the deprecated agents-status
# hooks. Other hooks (e.g. herdr's) are kept. Idempotent.
set -euo pipefail

HOOKS="$HOME/.cursor/hooks.json"
SCRIPT="$HOME/.cursor/rex-status.sh"

mkdir -p "$HOME/.cursor"
[ -s "$HOOKS" ] || echo '{"version":1,"hooks":{}}' >"$HOOKS"
cp "$HOOKS" "$HOOKS.bak"

tmp=$(mktemp)
jq --arg s "$SCRIPT" '
  def add(ev; arg):
    .hooks[ev] = ((.hooks[ev] // [])
      | map(select(.command | test("rex-status\\.sh|agents-status") | not))
      + [{command: ($s + " " + arg)}]);
  .version //= 1
  | .hooks //= {}
  | .hooks |= with_entries(.value |= map(select(.command | test("agents-status") | not)))
  | add("sessionStart"; "start")
  | add("beforeSubmitPrompt"; "prompt")
  | add("beforeReadFile"; "activity")
  | add("afterFileEdit"; "activity")
  | add("beforeShellExecution"; "shell-before")
  | add("afterShellExecution"; "shell-after")
  | add("stop"; "stop")
  | add("sessionEnd"; "end")
  | .hooks |= with_entries(select(.value | length > 0))
' "$HOOKS" >"$tmp"
mv "$tmp" "$HOOKS"
