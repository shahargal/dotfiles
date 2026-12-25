#!/bin/bash
# Use packages/agents/grok/statusline.sh (-> ~/.grok/statusline.sh) as Grok's status
# line: set [ui.status_line] in ~/.grok/config.toml, replacing any earlier
# section. Idempotent. Restart Grok afterwards.
set -euo pipefail

CONFIG="$HOME/.grok/config.toml"
[ -d "$HOME/.grok" ] || { echo "grok not installed, skipping"; exit 0; }
touch "$CONFIG"

python3 -I - "$CONFIG" <<'EOF'
import re, sys
path = sys.argv[1]
text = open(path).read()
# Drop an existing [ui.status_line] table (up to the next table header).
text = re.sub(r'(?ms)^\[ui\.status_line\]\s*\n.*?(?=^\[|\Z)', '', text).rstrip('\n')
text += '''

[ui.status_line]
type = "command"
command = "~/.grok/statusline.sh"
refresh_interval = 60   # keep the (Xm) duration ticking while idle
'''
open(path, 'w').write(text)
EOF
