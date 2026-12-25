# Moving the Mac from dotbot to dots

Branch `migrate-to-dots`, cut from `main@8e90e577` on 2026-12-25. The old setup is at the tag `before-dots`.
dots 1.2.0 comes from `ofirgall/dotrobot`, pinned to commit `bd49e0d`.

**State: applied to the Mac on 2026-12-25.**

## 1. Decisions

1. Only the way things are installed and linked changes. History, configs and keybindings stay ours; nothing was merged from Ofir's repo.
2. Mac only. Linux and Windows files are not converted, and some of the configs they share moved to `packages/`, so their dotbot installers only work from `before-dots`.
3. Rex stays the main terminal multiplexer. herdr stays installed, and dots never replaces the local build from `~/workspace/personal/herdr`.
4. `agents-status` has no package. The submodule and its uncommitted changes stay where they are.
5. CLI tools that were installed but not listed anywhere are now in the bundles. One-off apps are only listed (2.3).
6. Homebrew, Rust, Claude, Codex, Cursor, Grok and Rex update themselves, so dots does not install them.
7. The dots file watcher (`poke = true`) is not used, because it adds a background service. Karabiner gets a `touch` hook instead.
8. Ofir's settings that skip permission prompts in Claude and Codex were not taken.
9. zsh-conf and KoalaConfig are now cloned over https, so a new Mac needs no SSH key for them.

## 2. Inventory

### 2.1 Links

| In the home folder | Before | Now |
|---|---|---|
| `~/.aerospace.toml` | `dotfiles/mac/aerospace/aerospace.toml` | `packages/desktop/aerospace/aerospace.toml` |
| `~/.codex/statusline.py` | `dotfiles/codex/statusline.py` | `packages/agents/codex/statusline.py` |
| `~/.config/agents-status/config.toml` | `dotfiles/agents-status-config.toml` | dropped (deprecated) |
| `~/.config/atuin/config.toml` | `dotfiles/atuin/config.toml` | `packages/shell/atuin/config.toml` |
| `~/.config/borders/bordersrc` | `dotfiles/mac/borders/bordersrc` | `packages/desktop/borders/bordersrc` |
| `~/.config/cursor-cli-wrapper/config.toml` | `dotfiles/cursor-cli-wrapper.toml` | `packages/agents/cursor/cursor-cli-wrapper.toml` |
| `~/.config/gh-dash/config.yml` | `dotfiles/gh-dash/config.yml` | `packages/git/gh-dash/config.yml` |
| `~/.config/ghostty` | `dotfiles/ghostty` | real folder, files linked from `packages/terminal/ghostty` |
| `~/.config/herdr/config.toml` | `dotfiles/herdr/config.toml` | generated from `packages/terminal/herdr/conf.d` |
| `~/.config/hop/config.toml` | `dotfiles/hop/config.toml` | `packages/terminal/hop/config.toml` |
| `~/.config/karabiner/karabiner.json` | `dotfiles/mac/karabiner/karabiner.json` | `packages/desktop/karabiner/karabiner.json` |
| `~/.config/kvim-envs/main` | `editors/KoalaConfig` | `packages/editor/koala-config/KoalaConfig` |
| `~/.config/linearmouse/linearmouse.json` | `dotfiles/mac/linearmouse/linearmouse.json` | `packages/desktop/linearmouse/linearmouse.json` |
| `~/.config/nvim` | `editors/KoalaConfig` | `packages/editor/koala-config/KoalaConfig` |
| `~/.config/rex/init.lua` | `dotfiles/rex/init.lua` | `packages/terminal/rex/init.lua` |
| `~/.config/sketchybar` | `dotfiles/mac/sketchybar` | `packages/desktop/sketchybar/sketchybar` |
| `~/.config/yazi` | `dotfiles/yazi` | `packages/editor/yazi/yazi` |
| `~/.cursor/rex-status.sh` | `dotfiles/cursor/rex-status.sh` | `packages/agents/cursor/rex-status.sh` |
| `~/.cursor/statusline.sh` | `dotfiles/cursor/statusline.sh` | `packages/agents/cursor/statusline.sh` |
| `~/.gitconfig` | `dotfiles/gitconfig` | `packages/git/git/gitconfig` |
| `~/.gitignore_global` | `dotfiles/gitignore_global` | `packages/git/git/gitignore_global` |
| `~/.grok/hooks/rex.json` | `dotfiles/grok/hooks/rex.json` | `packages/agents/grok/hooks/rex.json` |
| `~/.grok/rex-resume.sh` | `dotfiles/grok/rex-resume.sh` | `packages/agents/grok/rex-resume.sh` |
| `~/.grok/statusline.sh` | `dotfiles/grok/statusline.sh` | `packages/agents/grok/statusline.sh` |
| `~/.kvim.conf` | `dotfiles/.kvim.conf` | `packages/editor/koala-config/kvim.conf` |
| `~/.local/share/claude-config/settings.json` | `dotfiles/claude/settings.json` | `packages/agents/claude/settings.json` |
| `~/.local/share/claude-config/statusline-command.sh` | `dotfiles/claude/statusline-command.sh` | `packages/agents/claude/statusline-command.sh` |
| `~/.my-zsh-conf` | `dotfiles/my-zsh-conf` | `packages/shell/zsh/my-zsh-conf` |
| `~/.profile` | `dotfiles/profile` | `packages/shell/profile/profile` |
| `~/.ripgreprc` | `dotfiles/ripgreprc` | `packages/cli/ripgrep/ripgreprc` |
| `~/.tmux_conf` | `dotfiles/tmux_conf` | `packages/editor/tmux/tmux_conf` |
| `~/.tmux.conf` | `dotfiles/tmux_conf/entrypoint.tmux` | `packages/editor/tmux/tmux_conf/entrypoint.tmux` |
| `~/.tmux/custom-macros` | `dotfiles/tmux_conf/custom-macros` | `packages/editor/tmux/tmux_conf/custom-macros` |
| `~/.vimrc` | `dotfiles/vimrc` | `packages/editor/vim/vimrc` |
| `~/.zsh-conf` | `dotfiles/zsh-conf` | `packages/shell/zsh/zsh-conf` |
| `~/.zshenv` | `dotfiles/zsh-conf/env.zsh` | block in a real file, from `packages/shell/zsh` |
| `~/.zshrc` | `dotfiles/zsh-conf/entrypoint.zsh` | block in a real file, from `packages/shell/zsh` |
| `~/agents-status` | `agents-status` | dropped (deprecated) |
| `~/dotfiles_scripts` | `scripts` | `packages/shell/scripts/scripts` |
| `~/Library/Application Support/bottom/bottom.toml` | `dotfiles/bottom/bottom.toml` | `packages/cli/bottom/bottom.toml` |
| `~/Library/Application Support/ez/config.toml` | `dotfiles/ez-workspaces-macos/config.toml` | `packages/terminal/ez-workspaces/config.toml` |
| `~/Library/Application Support/ez/plugins/herdr/herdr-plugin` | `dotfiles/ez-workspaces-macos/plugins/herdr/herdr-plugin` | `packages/terminal/ez-workspaces/plugins/herdr/herdr-plugin` |
| `~/Library/Application Support/ez/plugins/herdr/manifest.toml` | `dotfiles/ez-workspaces-macos/plugins/herdr/manifest.toml` | `packages/terminal/ez-workspaces/plugins/herdr/manifest.toml` |
| `~/Library/Application Support/ez/plugins/release/manifest.toml` | `dotfiles/ez-workspaces-macos/plugins/release/manifest.toml` | `packages/terminal/ez-workspaces/plugins/release/manifest.toml` |
| `~/Library/Application Support/ez/plugins/release/release-plugin` | `dotfiles/ez-workspaces-macos/plugins/release/release-plugin` | `packages/terminal/ez-workspaces/plugins/release/release-plugin` |
| `~/Library/Application Support/ez/plugins/rex/manifest.toml` | `dotfiles/ez-workspaces-macos/plugins/rex/manifest.toml` | `packages/terminal/ez-workspaces/plugins/rex/manifest.toml` |
| `~/Library/Application Support/ez/plugins/rex/rex-lib.sh` | `dotfiles/ez-workspaces-macos/plugins/rex/rex-lib.sh` | `packages/terminal/ez-workspaces/plugins/rex/rex-lib.sh` |
| `~/Library/Application Support/ez/plugins/rex/rex-plugin` | `dotfiles/ez-workspaces-macos/plugins/rex/rex-plugin` | `packages/terminal/ez-workspaces/plugins/rex/rex-plugin` |
| `~/Library/Application Support/ez/plugins/rex/rex-pr-badges` | `dotfiles/ez-workspaces-macos/plugins/rex/rex-pr-badges` | `packages/terminal/ez-workspaces/plugins/rex/rex-pr-badges` |
| `~/Library/Application Support/ez/plugins/rex/rex-sort-sessions` | `dotfiles/ez-workspaces-macos/plugins/rex/rex-sort-sessions` | `packages/terminal/ez-workspaces/plugins/rex/rex-sort-sessions` |

New links: `~/.config/aerospace/scripts`, `~/.config/herdr/conf.d`, `~/Library/Application Support/bottom/bottom-full.toml`, and terminfo entries `tmux-256color` and `xterm-256color`.

### 2.2 Install scripts

| Before | Now |
|---|---|
| `install_basic.sh`, `install_git_utils.sh` | `bundles/base.toml`, `bundles/cli.toml` |
| `install_tmux.sh`, `install_kvim.sh` | `packages/editor/{tmux,tpm,libtmux,neovim,kv,kv-env}` |
| `install_ghostty.sh`, `install_ghostty_plugins.sh`, `install_ez_workspaces.sh`, `install_herdr.sh` | `packages/terminal/` |
| `install_pi.sh`, `install_cursor_rex_hooks.sh`, `install_codex_statusline.sh`, `install_grok_*.sh` | `packages/agents/` |
| `install_karabiner.sh`, `install_linearmouse.sh`, `install_aerospace.sh`, `install_sketchybar.sh`, `install_jankyborders.sh`, `install_betterdisplay.sh` | `packages/desktop/` |
| `install_fonts.sh` | `packages/fonts/` |
| `setup_once.sh` | `packages/desktop/macos-defaults`, switched off (4.1) |
| `install_agents_status.sh`, brotab | dropped |

### 2.3 Not in dots, your choice

| Item | State |
|---|---|
| casks `raycast`, `swiftbar`, `android-commandlinetools`, `markdown-preview` | listed before, not installed today |
| cargo `pak-cli`, `zenohd`; uv `field-agent`, `microhard-cli`, `agents-status`; npm `openspec` | installed, never listed |

## 3. Behaviour that changed

| What | Before | Now |
|---|---|---|
| `~/.zshrc`, `~/.zshenv` | links | real files with a dots block; edit `packages/shell/zsh/my-zsh-conf` |
| Java and Android variables | uncommitted edit in the zsh-conf submodule | `my-zsh-conf/post_init.zsh` |
| zinit `nocd` fix | uncommitted edit in the zsh-conf submodule | `patches/plugins-nocd.patch`, applied by a hook |
| `~/secrets.zsh` | shell printed an error when missing | skipped when missing |
| `~/.config/ghostty` | link into the repo | real folder, so `config.wm-mode` and the shaders no longer live in the repo |
| herdr theme | `theme-config.toml` link in the repo | picked from `~/.light_theme` |
| Tools built from this repo | rebuilt by hand | rebuilt by `dots apply` when their source changes (`lib/build-local.sh`) |
| Font hook | `install_fonts.sh` deleted `Caskaydia*Italic*` from `~/Library/Fonts` | same, when the font package is installed |

## 4. Open items

1. `setup_once.sh` seems never to have run on this Mac: key repeat is unset, tap to click is off, Spotlight indexing is on. `macos-defaults` is therefore off. To use it, add `"macos-defaults"` to `bundles/desktop.toml`.
2. In tiling mode the SketchyBar workspace refresh calls `~/agents-status`, whose link goes away. Vanilla mode is on now, so nothing breaks today. The callers are `aerospace-scripts/src/main.rs`, `on-window-detected.sh`, `refresh-workspaces.sh`, `aerospace.toml`, `sketchybarrc` and `plugins/aerospace.sh`. The tmux agent summary uses it too. Needs a new refresh script or removal.
3. `~/.pi/agent/settings.json` is a real file today with only `lastChangelogVersion`. The repo's version (model, theme, packages) replaces it. Whether pi installs the listed packages by itself is not confirmed.
4. The herdr terminfo replaces `xterm-256color` in `~/.terminfo` (adds curly underlines). It was in the old scripts but is not on this Mac today.
5. `hop` is not installed; only its config is linked.
6. `PNPM_HOME` still points to `/home/ofirg`, inherited from zsh-conf.
7. Linux and Windows still need converting.

Private files, by name only, never read or committed: `~/secrets.zsh`, `~/.git_user`, `~/.git_work`, `~/.aws`, `~/.config/gh/hosts.yml`, `~/.pi/agent/auth.json`, SSH keys.

## 5. Backups

| What | Where |
|---|---|
| Old repo state | tag `before-dots`, branch `main` |
| Old links | `~/dotfiles-backup/home-links-before.txt` |
| Ignored files the old setup used | `~/dotfiles-backup/ignored/` |
| Uncommitted submodule changes | `~/dotfiles-backup/submodules/` |
| Files dots replaces | `~/.local/state/dots/backup/<run-id>/` |

## 6. Checks (2026-12-25)

| Check | Result |
|---|---|
| `dots lint` | ok, 96 packages, 7 bundles |
| Files-only apply in a fake home | 66 of 66, no broken links |
| Interactive zsh, old against new | same, except completions and work tools the fake home lacks, and the order of Java and Postgres in `PATH` |
| tmux keys and options | loads; not fully comparable, the fake home has no tmux plugins |
| Ghostty config | valid |
| herdr config | same, except the path of its own reload command |
| Build of `herdr-last-tab`, `aerospace-switcher`; `cargo check` of `aerospace-scripts` | ok |
| `cutover.sh` and `rollback.sh` on a copy of the repo and a fake home (files only) | 66 of 66; rollback restored all 50 links |
| `dots plan` on the real Mac | 6 installs, 61 file changes, 8 hooks, 48 files backed up. The 5 Ghostty failures come from the old folder link, which `cutover.sh` removes first |
| `dots apply` on the real Mac | 75 of 75 steps; `dots plan` afterwards: nothing to do. Vanilla mode kept, AeroSpace installed but not running |
| zsh, Rex, nvim, herdr and the agents after the switch | start and load their configs. Theme toggle not tried |

## 7. Switching (done)

1. `cargo install --locked --git https://github.com/ofirgall/dotrobot --rev bd49e0d dots-cli`
2. `~/dotfiles-backup/cutover.sh`: removes the worktree, checks out `migrate-to-dots` in `~/dotfiles`, removes the old links, runs `dots apply`.
3. `dots status`, `dots todo`, then try a new shell, Rex, nvim, the agents and the theme toggle. Commit `dots.lock`.
4. To go back: `~/dotfiles-backup/rollback.sh`. Installed tools stay.

After the switch, old untracked folders stay in `~/dotfiles` (`dotfiles/zsh-conf`, `dotfiles/ghostty`, `dotfiles/herdr`, `editors/KoalaConfig`, `aerospace-scripts`, `herdr-last-tab`). Delete them once everything works.

## 8. Herdr app beside Rex (2026-12-25)

Added `herdr-core`, `herdr-app` and `zoxide`. ez now follows its latest `main` (at least `a315b76`) and brings its own herdr plugin, so ours was deleted; our Rex plugin is installed as `rex-local`. The files from before are in `~/dotfiles-backup/before-herdr/`.
