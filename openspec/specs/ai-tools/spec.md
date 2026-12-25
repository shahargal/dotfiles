## ADDED Requirements

### Requirement: Claude Code settings
The system SHALL provide a shared Claude Code settings file at `packages/agents/claude/settings.json`, symlinked to `~/.claude/settings.json` on both OSes. This ensures consistent Claude Code behavior across machines.

#### Scenario: Claude settings symlink
- **WHEN** the install completes on either OS
- **THEN** `~/.claude/settings.json` SHALL symlink to `packages/agents/claude/settings.json`

### Requirement: cursor-cli-wrapper
The system SHALL configure cursor-cli-wrapper via `dotfiles/cursor-cli-wrapper.toml`, symlinked to `~/.config/cursor-cli-wrapper/config.toml` on both OSes. This wraps the Cursor CLI with additional functionality.

#### Scenario: cursor-cli-wrapper config
- **WHEN** the install completes
- **THEN** `~/.config/cursor-cli-wrapper/config.toml` SHALL be symlinked

### Requirement: agents-status
> **Deprecated on macOS:** Rex replaced agents-status for agent status and notifications. On macOS its installer is disabled and no agent hook calls it; the submodule is kept. See "Agent status in Rex" below.

agents-status (a KoalaVim org tool) SHALL be included as a git submodule at `agents-status/` and symlinked to `~/agents-status`. The core SHALL be installed via `uv tool install` (or fallback installer). Hooks SHALL be installed for relevant editors. On macOS, `alerter` SHALL additionally be installed via Homebrew for native notifications. Install scripts SHALL run after the link section so the symlink exists when they reference `~/agents-status`.

#### Scenario: agents-status on macOS
- **WHEN** the macOS install runs
- **THEN** agents-status core SHALL be installed, alerter SHALL be available, and hooks SHALL be installed for cursor and codex

#### Scenario: agents-status on Ubuntu
- **WHEN** the Ubuntu install runs
- **THEN** agents-status core SHALL be installed, hooks SHALL be installed for all editors, and cursor-cli-wrapper SHALL be set up

### Requirement: agents-status configuration
The agents-status config SHALL live at `dotfiles/agents-status-config.toml` (symlinked to `~/.config/agents-status/config.toml`). On macOS, it SHALL configure: `notify-macos` as the notification command, post-event commands for tmux dim color refresh and sketchybar statusbar update, and sketchybar integration with a label template showing app icons, agent icon, and tmux sessions.

#### Scenario: Notification routing
- **WHEN** an agent event fires on macOS
- **THEN** agents-status SHALL notify via `notify-macos` and update the SketchyBar statusbar widget

### Requirement: Agent status in Rex
On macOS, agent status SHALL be reported to Rex with OSC 7501 escapes. Claude Code, Codex and Grok report it themselves. Cursor SHALL report it through `packages/agents/cursor/rex-status.sh` (symlinked to `~/.cursor/rex-status.sh`), registered in `~/.cursor/hooks.json` by `packages/agents/cursor/register-hooks.sh`, which also removes any agents-status hooks.

#### Scenario: Cursor waits for shell approval
- **WHEN** Cursor runs `beforeShellExecution` and `afterShellExecution` doesn't follow within 1.5s
- **THEN** the Rex pane SHALL show the agent as blocked (permission) with the command as its message

### Requirement: Grok resume in Rex
On macOS, Grok's resume command SHALL be reported to Rex with OSC 7577 by `packages/agents/grok/rex-resume.sh`, registered on SessionStart and UserPromptSubmit by `packages/agents/grok/hooks/rex.json` (symlinked to `~/.grok/hooks/rex.json`) and trusted by the `grok` rule in `packages/terminal/rex/init.lua`. `packages/agents/grok/disable-cursor-hooks.sh` SHALL stop Grok from loading Cursor's hooks.

#### Scenario: Rex restores a Grok pane
- **WHEN** Rex restarts while Grok is running in a pane
- **THEN** Rex SHALL be able to run `grok --resume <session id>` for the session last used in that pane
