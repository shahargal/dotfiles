# Dotfiles — Agent Guide

Cross-platform dotfiles for a vim-centric, tiling WM, terminal-first workflow. See `README.md` for user-facing docs.

## Repo Layout

The Mac is managed by [dots](https://github.com/ofirgall/dotrobot). The dotbot setup it replaced is at the tag `before-dots`; `MIGRATION.md` says what moved where and why.

`dotfiles/`, `install_scripts/`, `*.conf.yaml` and `windows/` are Linux and Windows files, not converted to dots.

### Changing the setup

- Edit config files in `packages/`: the links in `$HOME` lead there, so edits are live.
- New tool: add `packages/<area>/<name>/package.toml`, then its name to a file in `bundles/`.
- `dots lint` checks the repo, `dots plan` shows what would change, `dots apply` does it. Never run `dots apply` for the user without showing the plan first.
- Karabiner doesn't notice edits to `karabiner.json` through its link. After one, make it reload: `l=~/.config/karabiner/karabiner.json; ln -s "$(readlink $l)" $l.new && mv -f $l.new $l`, then look for a new `Load` line in `/var/log/karabiner/core_service.log`.
- `~/.zshrc` and `~/.zshenv` are real files with a dots block, not links. Put shell changes in `packages/shell/zsh/my-zsh-conf`.

## Key Areas

### AeroSpace (macOS window manager)

Config and scripts live in `packages/desktop/aerospace/`.

- `aerospace.toml` — main config: keybindings, workspace-to-monitor assignments, window rules
- `packages/desktop/aerospace-scripts/` — Rust binary that talks to AeroSpace via Unix socket IPC (see its own `AGENTS.md`)
- `on-window-detected.sh`, `refresh-workspaces.sh` — remaining bash helpers for hooks
- Grouped workspaces: workspaces `N`, `Nb`, `Nc` form a group; `aerospace-scripts switch-group` switches all monitors together

### Release branches (ez `release` plugin)

Read `packages/terminal/ez-workspaces/AGENTS.md` before changing the plugin or anything that reads its branch state (herdr, zsh `gpc` / `gdm`).

### Rex (terminal multiplexer)

Read `packages/terminal/rex/AGENTS.md` before changing `packages/terminal/rex`, the ez `rex` plugin, or the agents' status and resume hooks in `packages/agents`.

### Herdr app (on trial beside Rex)

Read `packages/terminal/herdr-app/AGENTS.md` before changing `herdr-app`, `herdr-core` or its mods.

### Agent status lines

Claude (`packages/agents/claude/statusline-command.sh`), Cursor (`packages/agents/cursor/statusline.sh`), Grok (`packages/agents/grok/statusline.sh`, a `[ui.status_line]` command set by `packages/agents/grok/register-statusline.sh`) and Codex (`packages/agents/codex/statusline.py`) share one format: model, branch, session name, context %, then cost/duration/limits where available. No Nerd Font glyphs. Codex has no command status line: `statusline.py` is an MCP stdio server (Codex's `create-statusline` protocol), registered and selected (`tui.status_line_provider`, feature `tui_extensions_statusline`) by `packages/agents/codex/register-statusline.sh`. Change one, change them all.

### Keybindings

All keybindings are Linux/Hyprland-native. macOS achieves parity via Karabiner translation. See `KEYBINDINGS.md` for the full reference.

## Working Rules

- GitHub CLI: always run `gh` as `shahargal` (the personal account), never as `shahar-gal` (the work account), not even to test or read. The work account is usually gh's active one, so a bare `gh` uses it. Prefix every call: `GH_TOKEN="$(gh auth token --user shahargal)" gh ...`. If that token lookup fails, stop and tell the user; don't fall back to the active account. Don't run `gh auth switch` (it changes the account for every terminal) or a bare `gh auth status` (it checks both accounts).
- Shell scripts should be bash unless POSIX sh is required.
- Config files are symlinked by dots (`[[files]]` in `package.toml`). Don't copy — symlink.
- AeroSpace scripts invoked via `exec-and-forget` must never block. Keep them fast.
- Performance-sensitive AeroSpace commands (focus, swap) use the Rust IPC binary. Add new commands there when multiple `aerospace` CLI calls are needed.
- `agents-status/` is **deprecated** on macOS: Rex replaced it (status, notifications). The code stays, but nothing should call it: no agents-status hooks in Claude (`packages/agents/claude/settings.json`), Cursor (`~/.cursor/hooks.json`) or Codex (`~/.codex/hooks.json`), it has no dots package, and the wrappers/cursor-cli-wrapper hooks are disabled. herdr's agent-state hooks (`herdr-agent-state.sh`) were removed from the same three files too: they only report when the agent runs inside herdr. Agent hooks should only be Rex's (`rex __internal session-start` for Claude/Codex, `rex-status.sh` for Cursor, `rex-resume.sh` for Grok). The exceptions are Herdr app's two Claude hooks and its Grok hook (`herdr-peek.sh`), silent outside Herdr (see its `AGENTS.md`). Don't add new integrations with it; use Rex's program status instead. If you must edit it, read its `AGENTS.md` first.

## Submodule Docs

- `agents-status/AGENTS.md` — agent status server, hooks, statusbar integrations (deprecated)
- `packages/desktop/aerospace-scripts/AGENTS.md` — Rust AeroSpace IPC tool
