#!/bin/bash
set -e

eval "$(/opt/homebrew/bin/brew shellenv)"

if brew list sketchybar &>/dev/null; then
    echo "SketchyBar already installed"
else
    brew install FelixKratz/formulae/sketchybar
fi

if [ ! -f "$HOME/.vanilla_macos" ]; then
    brew services start sketchybar
else
    echo "Skipping SketchyBar start (vanilla macOS mode)"
fi
