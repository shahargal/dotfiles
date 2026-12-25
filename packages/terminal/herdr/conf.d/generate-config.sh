#!/bin/bash
set -e

DIR="$(cd "$(dirname "$0")" && pwd)"
PLATFORM_FILE="$DIR/${1:?Usage: generate-config.sh <platform> (e.g. windows, mac)}-config.toml"
# toggle-theme.sh keeps ~/.light_theme
if [ -f "$HOME/.light_theme" ]; then THEME=light; else THEME=dark; fi
THEME_FILE="$DIR/theme-$THEME-config.toml"
COMMON_FILE="$DIR/common-config.toml"
OUTPUT="${HERDR_CONFIG_DIR:-$HOME/.config/herdr}/config.toml"

TMPDIR="${TMPDIR:-${TEMP:-${TMP:-/tmp}}}"

yq -p toml -o yaml '.' "$COMMON_FILE" > "$TMPDIR/herdr-common.yaml"

if [ -f "$PLATFORM_FILE" ]; then
    yq -p toml -o yaml '.' "$PLATFORM_FILE" > "$TMPDIR/herdr-platform.yaml"
else
    echo '{}' > "$TMPDIR/herdr-platform.yaml"
fi

if [ -f "$THEME_FILE" ]; then
    yq -p toml -o yaml '.' "$THEME_FILE" > "$TMPDIR/herdr-theme.yaml"
else
    echo '{}' > "$TMPDIR/herdr-theme.yaml"
fi

yq -o toml ". *+ load(\"$TMPDIR/herdr-platform.yaml\") *+ load(\"$TMPDIR/herdr-theme.yaml\")" \
    "$TMPDIR/herdr-common.yaml" > "$OUTPUT.tmp"
mv "$OUTPUT.tmp" "$OUTPUT"

rm -f "$TMPDIR/herdr-common.yaml" "$TMPDIR/herdr-platform.yaml" "$TMPDIR/herdr-theme.yaml"
