#!/bin/bash
# Use packages/agents/codex/statusline.py (-> ~/.codex/statusline.py) as Codex's
# status line: register it as the `statusline` MCP server, enable the
# experimental custom status line, and select it as the provider. Idempotent.
# Restart Codex afterwards.
set -euo pipefail

SCRIPT="$HOME/.codex/statusline.py"
CONFIG="$HOME/.codex/config.toml"

command -v codex >/dev/null || { echo "codex not installed, skipping"; exit 0; }

if ! codex mcp get statusline >/dev/null 2>&1; then
  codex mcp add statusline -- python3 -u "$SCRIPT"
fi

codex features enable tui_extensions_statusline >/dev/null

# tui.status_line_provider = { server, tool }, the same value /statusline saves.
python3 -I - "$CONFIG" <<'EOF'
import re, sys
path = sys.argv[1]
text = open(path).read()
line = 'status_line_provider = { server = "statusline", tool = "statusline" }'
text = re.sub(r'(?m)^status_line_provider\s*=.*\n', '', text)
if re.search(r'(?m)^\[tui\]\s*$', text):
    text = re.sub(r'(?m)^\[tui\]\s*$', '[tui]\n' + line, text, count=1)
else:
    text = text.rstrip('\n') + '\n\n[tui]\n' + line + '\n'
open(path, 'w').write(text)
EOF
