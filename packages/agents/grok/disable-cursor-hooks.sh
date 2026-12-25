#!/bin/bash
# Grok's own hooks are symlinked (packages/agents/grok/hooks/rex.json). This only
# stops Grok from also scanning ~/.cursor/hooks.json, whose rex-status.sh
# entries are Cursor's: Grok refuses them with "Hooks loaded with 8 errors" on
# every start. Sets [compat.cursor] hooks = false in ~/.grok/config.toml and
# keeps the table's other keys. Idempotent. Restart Grok afterwards.
set -euo pipefail

CONFIG="$HOME/.grok/config.toml"
[ -d "$HOME/.grok" ] || { echo "grok not installed, skipping"; exit 0; }
touch "$CONFIG"

python3 -I - "$CONFIG" <<'PY'
import re, sys
path = sys.argv[1]
text = open(path).read()
table = re.search(r'(?ms)^\[compat\.cursor\][^\n]*\n(.*?)(?=^\[|\Z)', text)
if table:
    body = re.sub(r'(?m)^hooks\s*=.*\n?', '', table.group(1))
    text = text[:table.start(1)] + 'hooks = false\n' + body + text[table.end(1):]
else:
    text = text.rstrip('\n') + '\n\n[compat.cursor]\nhooks = false\n'
open(path, 'w').write(text)
PY
