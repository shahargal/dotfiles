#!/bin/bash
set -e

INDICATOR="$HOME/.light_theme"

current_mode() {
    if [ -f "$INDICATOR" ]; then echo "light"; else echo "dark"; fi
}

switch_to_dark() {
    if [ "$(current_mode)" = "dark" ]; then
        echo "Already in dark mode"
        return 0
    fi

    echo "Switching to dark mode..."

    # Rex and the Herdr app follow macOS's mode by themselves. Stops here if macOS refuses the switch.
    osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to true'

    # generate-config.sh picks the theme by this file
    rm -f "$INDICATOR"
    bash ~/.config/herdr/conf.d/generate-config.sh mac
    herdr server reload-config 2>/dev/null || true

    echo "Dark mode active."
}

switch_to_light() {
    if [ "$(current_mode)" = "light" ]; then
        echo "Already in light mode"
        return 0
    fi

    echo "Switching to light mode..."

    osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to false'

    # generate-config.sh picks the theme by this file
    touch "$INDICATOR"
    bash ~/.config/herdr/conf.d/generate-config.sh mac
    herdr server reload-config 2>/dev/null || true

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
