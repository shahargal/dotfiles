# ~/.tmux/default-keys.conf: the stock bindings, which the reload binding restores before sourcing the config
set -euo pipefail
mkdir -p "$HOME/.tmux"
tmux -L _defaults -f /dev/null start-server \; list-keys \; kill-server > "$HOME/.tmux/default-keys.conf"
