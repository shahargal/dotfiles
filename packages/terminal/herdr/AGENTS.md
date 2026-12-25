# Herdr Configuration — Agent Guide

## Config Structure

The herdr config uses a **generated config** approach:

```
dotfiles/herdr/
  common-config.toml      ← shared config (edit this)
  windows-config.toml     ← Windows-only overrides
  theme-dark-config.toml  ← dark theme settings
  theme-light-config.toml ← light theme settings
  theme-config.toml       ← SYMLINK (gitignored), points to active theme
  generate-config.sh      ← merges common + platform + theme → config.toml
  config.toml             ← GENERATED (gitignored, do NOT edit directly)
```

## How to Edit

1. **Edit `common-config.toml`** for cross-platform settings (keybindings, UI, plugins).
2. **Edit `<platform>-config.toml`** for platform-specific overrides (e.g. `windows-config.toml` sets `default_shell`).
3. **Run `generate-config.sh <platform>`** to produce the final `config.toml`:
   ```bash
   ./dotfiles/herdr/generate-config.sh mac      # macOS
   ./dotfiles/herdr/generate-config.sh windows  # Windows
   ```
   If no platform file exists, `common-config.toml` is copied as-is.
4. **Validate** with `herdr config check`.

The merge uses `yq` deep-merge (`*+`), so platform and theme files only need to specify overrides. Theme is merged last so it always wins.

## Viewing Herdr Defaults

Print the full default config (all keys and their defaults):

```bash
herdr --default-config
```

Use `herdr config check` to validate the current config and see warnings about unknown keys.

## herdr-last-tab

A companion Rust binary at `herdr-last-tab/` in the repo root. Provides "last tab" switching (like tmux `last-window`).

- **Daemon** (`herdr-last-tab daemon`): subscribes to `tab.focused` events via herdr's Unix socket, tracks previous tab per workspace in `/tmp/herdr-last-tab/`.
- **Switch** (`herdr-last-tab switch`): focuses the previously active tab. Auto-starts daemon if not running.
- Installed via `cargo install --path herdr-last-tab`.
- Started automatically by zsh hook when inside herdr (`HERDR_PANE_ID` is set).

## local-plugins/

`plugins/` is gitignored (herdr-managed), so dotfiles-owned plugin bits live in `local-plugins/`.

- `git-pane-layout/` — local herdr plugin (`herdr plugin link`, done by `install_herdr.sh`). On
  `worktree.created`/`worktree.opened` it opens the reviewr pane as a right split and shrinks it to
  `GIT_PANE_PERCENT` (default 30) of the width. `pane resize --amount` is a split-ratio delta.
- `release-badge/` — local herdr plugin (linked by `install_herdr.sh`). Sets the `$release`
  workspace token (`rel 1.2` for a release checkout, `→ 1.2` for a feature ported onto one) from the
  `branch.<b>.ez-release[-kind]` git config written by the ez `release` plugin. git-pane-layout skips
  release checkouts (`kind=base`).
- `reviewr/config.toml` — symlinked to `~/.config/herdr/plugins/config/persiyanov.reviewr/config.toml`;
  sets `auto_open = false` so reviewr's own 50/50 auto-open doesn't race the plugin above.

## herdr-reviewr (local clone)

`install_herdr.sh` builds and links `~/workspace/personal/herdr-reviewr` (a local clone of
`ofirgall/herdr-reviewr`, branch `merge-queue-tab`) when it exists, and otherwise installs the
upstream plugin. The plugin id stays `persiyanov.reviewr`, so `git-pane-layout` and the config
above keep working. `plugin link` skips the `[[build]]` step: after changing the clone, rebuild with
`cargo build --release && ./scripts/swap-binary.sh target/release/herdr-reviewr bin/herdr-reviewr`.

The clone adds a **`4 Queue`** tab to the git pane. It appears only while the branch's PR is in a
GitHub merge queue, or was dropped from or landed through one. It shows the phase (in the header
chip), position/ETA, the merge group's checks, and the add/remove history.

## herdr-pr-tracker (local clone)

`install_herdr.sh` links `~/workspace/personal/herdr-pr-tracker` (a local clone of
`ofirgall/herdr-pr-tracker`, on `main`) when it exists, and otherwise installs the upstream plugin
from GitHub. An abandoned merge-queue view is kept on the clone's local `queue-view` branch; it is
not used.
