#!/bin/bash
set -e

INDICATOR="$HOME/.vanilla_macos"
GHOSTTY_CONFIG="$HOME/.config/ghostty"

current_mode() {
    if [ -f "$INDICATOR" ]; then echo "vanilla"; else echo "tiling"; fi
}

switch_to_vanilla() {
    if [ "$(current_mode)" = "vanilla" ]; then
        echo "Already in vanilla macOS mode"
        return 0
    fi

    echo "Switching to vanilla macOS mode..."

    brew services stop sketchybar 2>/dev/null || true
    brew services stop borders 2>/dev/null || true

    osascript -e 'tell application "System Events" to delete login item "AeroSpace"' 2>/dev/null || true
    osascript -e 'tell application "AeroSpace" to quit' 2>/dev/null || true

    defaults write NSGlobalDomain _HIHideMenuBar -bool false
    killall SystemUIServer 2>/dev/null || true

    # Restore Mission Control Cmd+arrow and Cmd+Shift+arrow bindings
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 32 '{"enabled" = 1; "value" = {"parameters" = (65535, 126, 9437184); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 33 '{"enabled" = 1; "value" = {"parameters" = (65535, 125, 9437184); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 34 '{"enabled" = 1; "value" = {"parameters" = (65535, 126, 9568256); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 35 '{"enabled" = 1; "value" = {"parameters" = (65535, 125, 9568256); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 79 '{"enabled" = 1; "value" = {"parameters" = (65535, 123, 9437184); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 80 '{"enabled" = 1; "value" = {"parameters" = (65535, 123, 9568256); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 81 '{"enabled" = 1; "value" = {"parameters" = (65535, 124, 9437184); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 82 '{"enabled" = 1; "value" = {"parameters" = (65535, 124, 9568256); "type" = "standard";};}'
    /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
    killall Dock 2>/dev/null || true

    ln -sf config.wm-vanilla "$GHOSTTY_CONFIG/config.wm-mode"
    killall -USR1 ghostty 2>/dev/null || true

    touch "$INDICATOR"

    echo "Vanilla macOS mode active."
}

switch_to_tiling() {
    if [ "$(current_mode)" = "tiling" ]; then
        echo "Already in tiling WM mode"
        return 0
    fi

    echo "Switching to tiling WM mode..."

    defaults write NSGlobalDomain _HIHideMenuBar -bool true
    killall SystemUIServer 2>/dev/null || true

    # Disable Mission Control Cmd+arrow and Cmd+Shift+arrow bindings (AeroSpace handles these)
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 32 '{"enabled" = 0; "value" = {"parameters" = (65535, 126, 9437184); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 33 '{"enabled" = 0; "value" = {"parameters" = (65535, 125, 9437184); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 34 '{"enabled" = 0; "value" = {"parameters" = (65535, 126, 9568256); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 35 '{"enabled" = 0; "value" = {"parameters" = (65535, 125, 9568256); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 79 '{"enabled" = 0; "value" = {"parameters" = (65535, 123, 9437184); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 80 '{"enabled" = 0; "value" = {"parameters" = (65535, 123, 9568256); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 81 '{"enabled" = 0; "value" = {"parameters" = (65535, 124, 9437184); "type" = "standard";};}'
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 82 '{"enabled" = 0; "value" = {"parameters" = (65535, 124, 9568256); "type" = "standard";};}'
    /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
    killall Dock 2>/dev/null || true

    brew services start sketchybar
    brew services start borders

    open -a AeroSpace

    ln -sf config.wm-tiling "$GHOSTTY_CONFIG/config.wm-mode"
    killall -USR1 ghostty 2>/dev/null || true

    rm -f "$INDICATOR"

    echo "Tiling WM mode active."
}

case "${1:-toggle}" in
    vanilla)  switch_to_vanilla ;;
    tiling)   switch_to_tiling ;;
    status)   echo "Current mode: $(current_mode)" ;;
    toggle)
        if [ "$(current_mode)" = "tiling" ]; then
            switch_to_vanilla
        else
            switch_to_tiling
        fi
        ;;
    *)
        echo "Usage: toggle-wm.sh [vanilla|tiling|toggle|status]"
        exit 1
        ;;
esac
