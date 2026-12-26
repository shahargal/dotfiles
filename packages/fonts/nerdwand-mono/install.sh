#!/usr/bin/env bash
set -euo pipefail
FONTS_DIR="$HOME/Library/Fonts"
mkdir -p "$FONTS_DIR"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

# Pinned as in Ofir's dotfiles: later commits restructured generate_font and scripts.nerd_font.
NORDWAND_REV=6a58cb2c1cbc6a502a7a3df5dd37743bcced6e1c
cd "$TMP_DIR"
git init -q
git fetch -q --depth 1 https://github.com/tywr/Nordwand-Mono "$NORDWAND_REV"
git checkout -q FETCH_HEAD
uv sync -q

# Use the plain (slanted) e, k, v, w and x in italics instead of their alternate forms.
for f in round/e_2 k_2 v_2 w_2 x_2; do
	sed -i.bak 's/^    default_italic = True$/    italic_only = True/' "src/glyphs/lowercase/$f.py"
	rm -f "src/glyphs/lowercase/$f.py.bak"
done
uv run python -m generate_font --ttf --font-version 1.4.0 >/dev/null
make build-nerd-font >/dev/null
cp fonts/nerd-font/NerdwandMono-*.ttf "$FONTS_DIR/"
touch "$FONTS_DIR/.nerdwand-plain-italic-ekvwx"
