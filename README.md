# Shahar's Dotfiles

Cross-platform dotfiles for a vim-centric, tiling WM, terminal-first workflow.

## Workflow

- **One task = one workspace** — [ez-workspaces](https://github.com/KoalaVim/ez-workspaces) spins up a tmux session + git worktree per feature
- **Browser + terminal per workspace** — each workspace holds a browser and a terminal attached to its tmux session
- **Agent status at a glance** — Rex shows every agent pane's state (working, waiting, done) in its sidebar and sends notifications. ([agents-status](https://github.com/KoalaVim/agents-status) did this before and is now deprecated on macOS.)

## Platforms

| | Window Manager | Terminal | Status Bar | Key Remapper |
|---|---|---|---|---|
| **macOS** | [AeroSpace](https://github.com/nikitabobko/AeroSpace) | [Ghostty](https://ghostty.org) | [SketchyBar](https://github.com/FelixKratz/SketchyBar) | [Karabiner-Elements](https://karabiner-elements.pqrs.org) |
| **Linux** | [Hyprland](https://hyprland.org) | [Ghostty](https://ghostty.org) | [Waybar](https://github.com/Alexays/Waybar) | — |
| **Windows** | [Komorebi](https://github.com/LGUG2Z/komorebi) | [Ghostty](https://ghostty.org) / [WezTerm](https://wezfurlong.org/wezterm/) | [Yasb](https://github.com/da-rth/yasb) | [Kanata](https://github.com/jtroo/kanata) |

### KoalaVim Tools

Several tools from the [KoalaVim](https://github.com/KoalaVim) org are used across platforms:

- [KoalaVim](https://github.com/KoalaVim/KoalaVim) — Neovim distribution
- [kv](https://github.com/KoalaVim/kv.git) — KoalaVim CLI launcher
- [zsh-conf](https://github.com/ofirgall/zsh-conf) — Zsh configuration framework
- [agents-status](https://github.com/KoalaVim/agents-status) — AI agent session status, notifications, and statusbar integration (**deprecated** on macOS, replaced by Rex)
- [ez-workspaces](https://github.com/KoalaVim/ez-workspaces) — Session + worktree manager per task/feature

## Keybindings

All keybindings are Linux/Hyprland-native — macOS achieves parity via a Karabiner translation layer. See [KEYBINDINGS.md](KEYBINDINGS.md) for the full binding reference.

## Repo Structure

```
dots.toml, machines/, bundles/   What each machine gets (dots)
packages/           One folder per tool: how to install it, plus its config files
lib/                Helpers shared by packages
dotfiles/, install_scripts/, windows/   Linux and Windows files, not converted to dots yet
agents-status/      AI agent status tool (submodule, deprecated)
openspec/           Specs and change tracking
macREADME/          macOS-specific docs and post-install manual steps
winREADME/          Windows-specific docs and post-install manual steps
hypr-dots/          Hyprland config (submodule)
MIGRATION.md        How the Mac setup moved from dotbot to dots
```

## Install

### macOS

The Mac is managed by [dots](https://github.com/ofirgall/dotrobot). Install [Homebrew](https://brew.sh) and [Rust](https://rustup.rs) first, then:

```bash
git clone git@github.com:shahargal/dotfiles.git ~/dotfiles
cd ~/dotfiles && make init
cargo install --locked --git https://github.com/ofirgall/dotrobot --rev bd49e0d dots-cli
mkdir -p ~/.config/dots && printf 'profile = "mac"\n' > ~/.config/dots/machine.toml
dots plan     # what would change
dots apply
dots todo     # manual steps that are left
```

See [macREADME/MANUAL.md](macREADME/MANUAL.md) for the manual steps (permissions, one-time setup).

> **Linux and Windows are not converted yet.** Their shared config files moved into `packages/`, so the installers below only work from the tag `before-dots` (`git checkout before-dots`).

### Linux (Ubuntu)

```bash
git clone --recurse-submodules git@github.com:shahargal/dotfiles.git
cd dotfiles && make init && ./install
```

Optional flags before running install:
- `touch ~/.remote_indicator` — skip local (Linux-specific) config, run common only
- `touch ~/.no_sudo_indicator` — skip commands requiring sudo

### Windows

```bash
git clone --recurse-submodules git@github.com:shahargal/dotfiles.git
cd dotfiles && make init && ./install-windows
```

See [winREADME/MANUAL.md](winREADME/MANUAL.md) for post-install manual steps.

## Git Setup

Create `~/.git_user` with your identity:

```gitconfig
[user]
    name = "Your Name"
    email = "you@example.com"
```

For work repos, create `~/.git_work`:

```gitconfig
[user]
    name = "Your Name"
    email = "you@work.com"
[core]
    sshCommand = ssh -i ~/.ssh/<work ssh key>
```

## Submodule Management

Submodules are managed via the [Makefile](Makefile):

```bash
make init      # Initialize submodules + configure git hooks
make update    # Pull all submodules to latest (aborts if any is dirty)
make status    # Show submodule states
make add REPO=<url>         # Add a new submodule
make remove NAME=<path>     # Remove a submodule
make foreach CMD='<cmd>'    # Run a command in each submodule
```

The Mac is set up by [dots](https://github.com/ofirgall/dotrobot). Linux and Windows still use [Dotbot](https://github.com/anishathalye/dotbot), from the tag `before-dots`.
