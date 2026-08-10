#!/bin/bash
set -e

eval "$(/opt/homebrew/bin/brew shellenv)"

if brew list borders &>/dev/null; then
    echo "JankyBorders already installed"
else
    brew install FelixKratz/formulae/borders
fi

if [ ! -f "$HOME/.vanilla_macos" ]; then
    brew services start borders
else
    echo "Skipping JankyBorders start (vanilla macOS mode)"
fi
