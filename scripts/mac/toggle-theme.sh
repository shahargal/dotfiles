#!/bin/bash
set -e

INDICATOR="$HOME/.light_theme"
HERDR_CONFIG="$HOME/dotfiles/dotfiles/herdr"

current_mode() {
    if [ -f "$INDICATOR" ]; then echo "light"; else echo "dark"; fi
}

switch_to_dark() {
    if [ "$(current_mode)" = "dark" ]; then
        echo "Already in dark mode"
        return 0
    fi

    echo "Switching to dark mode..."

    osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to true' 2>/dev/null || true

    ln -sf theme-dark-config.toml "$HERDR_CONFIG/theme-config.toml"
    bash ~/dotfiles/dotfiles/herdr/generate-config.sh mac
    herdr server reload-config 2>/dev/null || true

    rm -f "$INDICATOR"

    echo "Dark mode active."
}

switch_to_light() {
    if [ "$(current_mode)" = "light" ]; then
        echo "Already in light mode"
        return 0
    fi

    echo "Switching to light mode..."

    osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to false' 2>/dev/null || true

    ln -sf theme-light-config.toml "$HERDR_CONFIG/theme-config.toml"
    bash ~/dotfiles/dotfiles/herdr/generate-config.sh mac
    herdr server reload-config 2>/dev/null || true

    touch "$INDICATOR"

    echo "Light mode active."
}

case "${1:-toggle}" in
    dark)    switch_to_dark ;;
    light)   switch_to_light ;;
    status)  echo "Current theme: $(current_mode)" ;;
    toggle)
        if [ "$(current_mode)" = "dark" ]; then
            switch_to_light
        else
            switch_to_dark
        fi
        ;;
    *)
        echo "Usage: toggle-theme.sh [dark|light|toggle|status]"
        exit 1
        ;;
esac
