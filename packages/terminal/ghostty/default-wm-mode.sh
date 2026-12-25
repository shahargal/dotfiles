# toggle-wm.sh owns config.wm-mode; only create it when it is missing.
set -euo pipefail
link="$HOME/.config/ghostty/config.wm-mode"
if [ -e "$link" ]; then exit 0; fi
if [ -f "$HOME/.vanilla_macos" ]; then mode=vanilla; else mode=tiling; fi
ln -sfn "config.wm-$mode" "$link"
