# Dotfiles — Agent Guide

Cross-platform dotfiles for a vim-centric, tiling WM, terminal-first workflow. See `README.md` for user-facing docs.

## Repo Layout

The Mac is managed by [dots](https://github.com/ofirgall/dotrobot). The dotbot setup it replaced is at the tag `before-dots`; `MIGRATION.md` says what moved where and why.

```
dots.toml              dots settings of this repo
machines/mac.toml      Bundles the Mac gets
bundles/*.toml         Lists of packages: base, cli, editor, terminal, agents, desktop, fonts
packages/<area>/<name>/  One tool: package.toml (install, links, hooks) and its config files
  shell/               zsh (zsh-conf submodule, my-zsh-conf), scripts (-> ~/dotfiles_scripts), atuin
  git/ cli/            Git tools and other CLI tools
  editor/              nvim (KoalaConfig submodule), vim, tmux, yazi
  terminal/            rex, ghostty, herdr, ez-workspaces
  agents/              claude, cursor, codex, grok, pi
  desktop/             aerospace, aerospace-scripts (Rust, own AGENTS.md), karabiner, sketchybar, ...
lib/build-local.sh     Builds the tools whose source is in this repo
dotfiles/, install_scripts/, *.conf.yaml, windows/   Linux and Windows files, not converted
agents-status/         DEPRECATED AI agent status tool (submodule; Rex replaced it, see below)
hypr-dots/             Hyprland config (submodule)
openspec/              Specs and change tracking
```

### Changing the setup

- Edit config files in `packages/`: the links in `$HOME` lead there, so edits are live.
- New tool: add `packages/<area>/<name>/package.toml`, then its name to a file in `bundles/`.
- `dots lint` checks the repo, `dots plan` shows what would change, `dots apply` does it. Never run `dots apply` for the user without showing the plan first.
- `~/.zshrc` and `~/.zshenv` are real files with a dots block, not links. Put shell changes in `packages/shell/zsh/my-zsh-conf`.

## Key Areas

### AeroSpace (macOS window manager)

Config and scripts live in `packages/desktop/aerospace/`.

- `aerospace.toml` — main config: keybindings, workspace-to-monitor assignments, window rules
- `packages/desktop/aerospace-scripts/` — Rust binary that talks to AeroSpace via Unix socket IPC (see its own `AGENTS.md`)
- `on-window-detected.sh`, `refresh-workspaces.sh` — remaining bash helpers for hooks
- Grouped workspaces: workspaces `N`, `Nb`, `Nc` form a group; `aerospace-scripts switch-group` switches all monitors together

### Release branches (ez `release` plugin)

`packages/terminal/ez-workspaces/plugins/release/`: worktrees for long-lived release branches that never merge back to main. Nothing is created automatically:

- `alt-R` in the ez picker: list `origin/<prefix>*`; enter creates/enters a worktree **on the release branch itself** (tracking origin), ctrl-d deletes it (also drops the local branch when it has nothing unpushed).
- `alt-P` on a feature session: child session `<feature>--<release>` branched from `origin/<release>`, with the feature's commits cherry-picked (ctrl-e: empty).
- Prefixes: `git config ez.releasePrefixes "release/,demo/"` per repo, else `[plugin_settings.release] prefixes`.
- State lives on the branch: `branch.<b>.ez-release` / `ez-release-kind` (base|target) plus reviewr's `refs/worktree/reviewr/base-pick`. herdr's `release-badge`, `git-pane-layout`, and zsh `gpc` / `gdm` read it.

### Rex (terminal multiplexer)

- `packages/terminal/rex/init.lua` → `~/.config/rex/init.lua`: herdr-parity keybinds, Claude resume rules, ez popups (prefix+e / prefix+shift+e).
- Program Resume (agents coming back after a reboot): Claude and Codex report OSC 7577 natively; check a pane with `rex block call -b BLOCK program_resume_records` (`trusted`, `untrusted_reason`). Codex's standalone install reports its full versioned binary path, which the built-in `codex` rule doesn't match, so init.lua adds a `codex-standalone` rule listing `~/.codex/packages/standalone/releases/*/bin/codex` at load time. Cursor's agent doesn't report, so `rex-status.sh` reports `agent --resume <chat id>` for it (signed with `OSC7577_TOKEN`, naming the agent's pid) on sessionStart / beforeSubmitPrompt, and init.lua's `cursor` rule trusts it. Spec: https://www.superlogical.com/rex/docs/build/program-resume
- `packages/terminal/ez-workspaces/plugins/rex/rex-plugin`: ez ↔ Rex session mapping. `--open PATH NAME REPO IS_DEFAULT` finds/creates a session and prints its id (for scripts); new sessions get a reviewr split (port of herdr's git-pane-layout) and a release badge in the label (`[rel 1.2]` / `[→ 1.2]`). Lookups match the label without the badge.
- `rex-sort-sessions` (same dir, helpers in `rex-lib.sh`): keeps the manual sidebar order (herdr-like) and only enforces grouping: each repo's sessions stay together, root session first, the group placed where its root is (move the root to reorder projects); worktrees keep their manual order inside the group; non-ez sessions stay put. `--new SID` puts a just-created session after its parent (alt-P), else at its group's end. `rex-plugin` runs it in the background after creating/renaming a session; `prefix+s` runs it on demand. Rex config can't use `rex.on`, so there is no event daemon. Sidebar keys: `prefix+z` collapse others, `prefix+shift+z` expand all, `prefix+a` / `prefix+shift+a` activity view.
- `plugins/rex/rex-pr-badges`: herdr-pr-tracker parity. Appends the branch's PR status as Octicons only, no number (`   2 `, two-space separator) to ez sessions' labels via the tracker's `bin/badge.ts` (`~/workspace/personal/herdr-pr-tracker`). Run on session switch, prefix+shift+p (force), and by a `--watch` poller (120s) that init.lua starts. Label matching (`REX_LABEL_MATCH_JQ`, `rex_strip_pr`) ignores the badge.
- Reviewr (init.lua): prefix+g toggles `herdr-reviewr` (label `reviewr`) beside the focused pane, in the git root of its foreground process's cwd (`rex block call process`), like herdr's `persiyanov.reviewr.toggle`.
- PR pane (init.lua, same keys as herdr): prefix+p toggles the tracker's `bin/pane.ts` as a full-height right column (label `prs`; resized by a detached `rex api call` because in-action resizes are undone), prefix+shift+p refresh, prefix+ctrl+p switch view. Runs with `HERDR_BIN_PATH=/usr/bin/false` and `PR_TRACKER_NO_OPEN=1` so it never touches herdr; refresh/view state files are shared with herdr's copy.
- `plugins/herdr/herdr-plugin`: ez runs every plugin's `on_session_enter` regardless of `--on-enter`, so the innermost multiplexer wins: inside Rex (`REX_BLOCK` set, no `HERDR_PANE_ID`) the herdr plugin never attaches herdr; alt-h only opens the workspace in the herdr server.
- Themes: `packages/terminal/rex/themes/Catppuccin {Mocha,Latte}` (Ghostty format, from catppuccin/ghostty), `Catppuccin Mocha Black` (Mocha with a `#000000` background; the dark default), plus `Herdr Dark` (Ghostty's `Builtin Tango Dark`, the colors herdr shows inside Ghostty in dark mode). Rex stores imported themes in app prefs, not files, so on a new machine run `rex do client.theme.import path=<abs path>` for each, then `rex do client.setting.themes.dark.palette value="Catppuccin Mocha Black"` / `...light.palette value="Catppuccin Latte"`.
- Agent status: Rex shows each pane's agent state (working / blocked / done) in tabs, the sidebar activity view, notifications, Dock badges and sounds (configured in the Rex app's settings, not in `init.lua`). Programs report it with OSC 7501 escapes; `rex block call program_status` shows a pane's records. Claude Code and Codex report natively. Cursor doesn't, so `packages/agents/cursor/rex-status.sh` (→ `~/.cursor/rex-status.sh`, registered in `~/.cursor/hooks.json` by `packages/agents/cursor/register-hooks.sh`) writes the escapes to the agent's tty from Cursor hooks. Payload: colon-separated `key=value` (`app`, `state`, `kind`, `msg` in base64; `state=clear` removes the record).
- Grok: reports its status to Rex natively (OSC 7501), so don't add status hooks, but not its resume command (OSC 7577). `packages/agents/grok/rex-resume.sh`, registered by `packages/agents/grok/hooks/rex.json` (→ `~/.grok/hooks/rex.json`) on SessionStart / UserPromptSubmit, reports `grok --resume <session id>`, trusted by init.lua's `grok` rule. Grok also scans `~/.cursor/hooks.json`; `packages/agents/grok/disable-cursor-hooks.sh` turns that off (`[compat.cursor] hooks = false`).
- Validate with `rex config check` (needs a server/CLI new enough for `rex.set`, API rev ≥ 37).

### Agent status lines

Claude (`packages/agents/claude/statusline-command.sh`), Cursor (`packages/agents/cursor/statusline.sh`), Grok (`packages/agents/grok/statusline.sh`, a `[ui.status_line]` command set by `packages/agents/grok/register-statusline.sh`) and Codex (`packages/agents/codex/statusline.py`) share one format: model, branch, session name, context %, then cost/duration/limits where available. No Nerd Font glyphs. Codex has no command status line: `statusline.py` is an MCP stdio server (Codex's `create-statusline` protocol), registered and selected (`tui.status_line_provider`, feature `tui_extensions_statusline`) by `packages/agents/codex/register-statusline.sh`. Change one, change them all.

### Keybindings

All keybindings are Linux/Hyprland-native. macOS achieves parity via Karabiner translation. See `KEYBINDINGS.md` for the full reference.

## Working Rules

- Shell scripts should be bash unless POSIX sh is required.
- Config files are symlinked by dots (`[[files]]` in `package.toml`). Don't copy — symlink.
- AeroSpace scripts invoked via `exec-and-forget` must never block. Keep them fast.
- Performance-sensitive AeroSpace commands (focus, swap) use the Rust IPC binary. Add new commands there when multiple `aerospace` CLI calls are needed.
- `agents-status/` is **deprecated** on macOS: Rex replaced it (status, notifications). The code stays, but nothing should call it: no agents-status hooks in Claude (`packages/agents/claude/settings.json`), Cursor (`~/.cursor/hooks.json`) or Codex (`~/.codex/hooks.json`), it has no dots package, and the wrappers/cursor-cli-wrapper hooks are disabled. herdr's agent-state hooks (`herdr-agent-state.sh`) were removed from the same three files too: they only report when the agent runs inside herdr. Agent hooks should only be Rex's (`rex __internal session-start` for Claude/Codex, `rex-status.sh` for Cursor, `rex-resume.sh` for Grok). Don't add new integrations with it; use Rex's program status instead. If you must edit it, read its `AGENTS.md` first.

## Submodule Docs

- `agents-status/AGENTS.md` — agent status server, hooks, statusbar integrations (deprecated)
- `packages/desktop/aerospace-scripts/AGENTS.md` — Rust AeroSpace IPC tool
