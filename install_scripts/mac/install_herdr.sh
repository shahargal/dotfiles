#!/bin/bash
set -e

eval "$(/opt/homebrew/bin/brew shellenv)"

if command -v herdr &>/dev/null; then
    echo "herdr already installed"
else
    echo "Installing herdr from ofirgall fork..."
    cargo install --git https://github.com/ofirgall/herdr
fi

# Install herdr-nvim-aware plugin (nvim-aware keybindings)
if ! herdr plugin list 2>/dev/null | grep -q herdr-nvim-aware; then
    herdr plugin install KoalaVim/herdr-nvim-aware --yes
fi

# Install extrakto-herdr plugin (text extraction + fzf)
if ! herdr plugin list 2>/dev/null | grep -q extrakto-herdr; then
    herdr plugin install ofirgall/extrakto-herdr --yes
fi

# Install herdr-automatic-rename plugin (auto-name tabs/workspaces)
if ! herdr plugin list 2>/dev/null | grep -q herdr-automatic-rename; then
    herdr plugin install ofirgall/herdr-automatic-rename --yes
fi

# Install herdr-navigator plugin (fuzzy jump to workspace/agent/project)
if ! herdr plugin list 2>/dev/null | grep -q herdr-navigator; then
    herdr plugin install ofirgall/herdr-navigator --yes
fi

# Install herdr-reviewr plugin (review agent diffs).
# A local clone (with the merge-queue tab) is built and linked when present;
# `plugin link` skips the manifest's build step, so the binary is built here.
REVIEWR_CLONE="$HOME/workspace/personal/herdr-reviewr"
if [ -d "$REVIEWR_CLONE" ]; then
    if [ ! -x "$REVIEWR_CLONE/bin/herdr-reviewr" ]; then
        (cd "$REVIEWR_CLONE" && cargo build --release && mkdir -p bin \
            && ./scripts/swap-binary.sh target/release/herdr-reviewr bin/herdr-reviewr)
    fi
    if ! herdr plugin list 2>/dev/null | grep -q "persiyanov.reviewr.*local:"; then
        herdr plugin uninstall persiyanov.reviewr >/dev/null 2>&1 || true
        herdr plugin link "$REVIEWR_CLONE"
    fi
elif ! herdr plugin list 2>/dev/null | grep -q persiyanov.reviewr; then
    herdr plugin install ofirgall/herdr-reviewr --yes
fi

# Link local git-pane-layout plugin (auto-opens reviewr at a narrower width)
if ! herdr plugin list 2>/dev/null | grep -q local.git-pane-layout; then
    herdr plugin link "$HOME/dotfiles/dotfiles/herdr/local-plugins/git-pane-layout"
fi

# Link local release-badge plugin ($release sidebar token for ez release worktrees)
if ! herdr plugin list 2>/dev/null | grep -q local.release-badge; then
    herdr plugin link "$HOME/dotfiles/dotfiles/herdr/local-plugins/release-badge"
fi

# Install herdr-pr-tracker plugin (track PRs from Claude Code sessions).
# A local clone is linked when present; otherwise the upstream GitHub plugin
# is installed.
PR_TRACKER_CLONE="$HOME/workspace/personal/herdr-pr-tracker"
if [ -d "$PR_TRACKER_CLONE" ]; then
    if ! herdr plugin list 2>/dev/null | grep -q "herdr-pr-tracker.*local:"; then
        herdr plugin uninstall herdr-pr-tracker >/dev/null 2>&1 || true
        herdr plugin link "$PR_TRACKER_CLONE"
    fi
elif ! herdr plugin list 2>/dev/null | grep -q herdr-pr-tracker; then
    herdr plugin install ofirgall/herdr-pr-tracker --yes
fi

# Install herdr terminfo (undercurl support)
tic -o ~/.terminfo -x "$HOME/dotfiles/dotfiles/herdr/herdr-256color.terminfo"

# Build herdr-last-tab (last-tab switcher)
echo "Building herdr-last-tab..."
cargo install --path "$HOME/dotfiles/herdr-last-tab" --force --quiet
