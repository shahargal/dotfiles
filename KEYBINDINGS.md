# Keybinding Philosophy

All keybindings are **Linux/Hyprland-native** — macOS achieves parity via a Karabiner translation layer. The goal is identical muscle memory across all platforms.

## Layers

- **Super** — Window management (WM-level)
- **Alt** — Terminal / tmux / nvim pane navigation
- **Ctrl** — Standard GUI shortcuts (copy, paste, etc.)

## Window Management (Super)

| Binding | Action |
|---|---|
| Super+hjkl | Focus window (crosses monitors) |
| Super+Shift+hjkl | Swap window |
| Super+Alt+hjkl | Move window (non-swap) |
| Super+Ctrl+hjkl | Resize window |
| Super+1-9, 0 | Switch workspace group |
| Super+Shift+1-9, 0 | Move window to workspace (follow) |
| Super+Ctrl+1-9, 0 | Move window to workspace (silent) |
| Super+Shift+Ctrl+1-9, 0 | Move ALL windows to workspace (follow) |
| Super+q | Close window |
| Super+m | Maximize / accordion toggle |
| Super+n | Minimize / hide window |
| Super+Shift+n | Un-hide last minimized window |
| Super+o | Move window to next monitor |
| Super+/ | Layout toggle (horizontal / vertical) |
| Super+Shift+f | Float toggle |
| Super+p | Sticky window toggle |
| Super+, / Super+. | Previous / next workspace |
| Super+\` | Last workspace |
| Super+Enter | Open terminal |
| Super+b | Open browser (default profile) |
| Super+Shift+b | Open browser (Profile 1) |
| Super+Alt+b | Open browser (Profile 2, YouTube) |
| Super+r | App launcher (Raycast on macOS) |
| Super+Alt+t | Window picker (Raycast) |
| Super+s | Screenshot region to clipboard |
| Super+Shift+s | Screenshot UI toolbar to clipboard |
| Super+Ctrl+s | Flameshot |
| Super+Space | Toggle input language |
| Super+Shift+r | Reload WM + statusbar config |
| Super+Shift+v | Open tmux viewer for focused session |
| Super+Shift+; | Enter service mode |
| Super+F12 | Move all windows to workspace 10 |
| Alt+Tab | Cycle windows in workspace |
| Alt+v | Clipboard history |

### Service Mode (Super+Shift+;)

| Binding | Action |
|---|---|
| Esc | Reload config, back to main |
| r | Flatten workspace tree, back to main |
| f | Float toggle, back to main |
| Backspace | Close all windows but current, back to main |

## Terminal / Tmux (Alt)

| Binding | Action |
|---|---|
| Alt+e | Split horizontal (nvim or tmux) |
| Alt+o | Split vertical (nvim or tmux) |
| Alt+w | Close pane (nvim or tmux) |
| Alt+Shift+w | Kill window |
| Alt+hjkl | Navigate panes (nvim-aware) |
| Alt+Shift+hjkl | Force tmux pane navigation (bypass nvim) |
| Alt+t | New window |
| Alt+1-9, 0 | Select window by number |
| Alt+, / Alt+. | Previous / next window |
| Alt+\` | Last window |
| Alt+Shift+, / Alt+Shift+. | Swap window left / right |
| Alt+- / Alt+= | Previous / next window (alternate) |
| Alt+Shift+- / Alt+Shift+= | Swap window left / right (alternate) |
| Alt+z | Zoom/unzoom pane (except in nvim) |
| Alt+Shift+z | Zoom/unzoom pane (always) |
| Alt+c | Enter copy mode |
| Alt+/ | Fuzzback (fuzzy find in scrollback) |
| Alt+a | Agent session picker (fzf) |
| Alt+s | All sessions picker (fzf) |
| Alt+n | Session notes popup |
| Alt+m | Text macros menu |
| Alt+Shift+v | Clipboard buffer picker (fzf) |
| Ctrl+u | Scroll half-page up (except in nvim/vim/fzf/less) |
| Ctrl+hjkl | Navigate panes (nvim-aware, same as Alt+hjkl) |
| Ctrl+Tab | Last window |
| Ctrl+Space | Extrakto (extract text from pane) |
| F12 | Toggle synchronize-panes |

### Alt+Shift overrides in nvim/nested tmux

When inside nvim or a nested tmux session, `Alt+key` is passed through. Adding Shift forces the action to the outer tmux:

| Binding | Action |
|---|---|
| Alt+Shift+e | Force tmux split horizontal |
| Alt+Shift+o | Force tmux split vertical |
| Alt+Shift+t | Force tmux new window |

### Prefix mode (Ctrl+b by default)

| Binding | Action |
|---|---|
| Prefix + r | Reload tmux config |
| Prefix + e/o/t | Split/new-window reconnecting SSH |
| Prefix + c | Copy SSH host to clipboard |
| Prefix + Ctrl+hjkl | Resize pane |
| Prefix + Shift+hjkl | Swap pane |
| Prefix + Alt+Shift+hjkl | Move pane |
| Prefix + =/+/- | Even-horizontal / even-vertical / tiled layout |
| Prefix + W | Set window color tag |
| Prefix + n | Session notes popup |

## Herdr app

`packages/terminal/herdr-app/keys.json`; Alt+F1 in the app shows them all. The Alt and Ctrl+hjkl keys match Rex and tmux, and go to nvim when it is focused.

| Binding | Action |
|---|---|
| Alt+e / Alt+o | Split right / down |
| Alt+w / Alt+z / Alt+t | Close pane / zoom / new tab |
| Alt+Shift+z | Zoom the pane's group |
| Alt+1-9, Alt+, / Alt+. | Go to tab, previous / next tab |
| Ctrl+hjkl | Focus pane |
| Ctrl+, / Ctrl+. (or Super+, / Super+.) | Previous / next space; with Shift: agent. Super works through Karabiner, so in Herdr use Super+- / Super+= for the previous / next workspace |
| Alt+c | Copy mode |
| Ctrl+Space | Command palette (Karabiner sends Cmd+Shift+P, as in Rex) |
| Ctrl+Shift+Space | Extrakto |
| Prefix + e / Shift+e | ez popup: repos / all sessions |
| Prefix + p / Shift+p | PR panel / refresh |
| Prefix + g | Reviewr |
| Prefix + f / Shift+f | Fork the Claude or Grok chat into a tab / split |
| Prefix + ; | Easymotion: jump to a labelled space, tab or pane |
| Cmd+Shift+= / Cmd+Shift+- | Terminal text bigger / smaller (AeroSpace has Cmd+= / Cmd+- / Cmd+0) |
| Prefix + Shift+= / Shift+- | App bigger / smaller |
| Cmd+F5 / Cmd+Shift+F5 | Reset sizes / save them as default |
| Cmd+F6 | Reload config |
| Prefix + n | Note popup |
| Prefix + Shift+a | Keep the Mac awake: on / off (same as the menu-bar cup) |
| Prefix + r / Shift+r | Reload / resume an agent chat |
| Prefix + u | Open a URL from the screen |
| Prefix + Shift+hjkl (or Alt+Shift+hjkl) / Ctrl+hjkl | Swap / resize pane |

## Ghostty

| Binding | Action |
|---|---|
| Ctrl+Shift+Enter | Toggle fullscreen |
| Ctrl+Shift+hjkl | Send Alt+Shift escape sequences to tmux |
| Alt+arrows | Send Alt escape sequences to tmux |
| Ctrl+1-9, 0 | Send Ctrl+number sequences to tmux |
| Super+F5 | Reset font size |
| Super+F6 | Reload Ghostty config |

## System (Ctrl)

| Binding | Action |
|---|---|
| Ctrl+c/v/x/z/a/f/w/t/n/l/k | Standard GUI shortcuts (non-terminal apps) |
| Ctrl+Shift+c/v | Terminal copy/paste (Ghostty only) |
| Ctrl+=/-  | Zoom in/out (all apps) |
| CapsLock | Escape |

## macOS Translation

On macOS, [Karabiner-Elements](https://karabiner-elements.pqrs.org) remaps keys to match the Linux-native bindings:

- **Ctrl to Cmd in GUI apps** — Left Ctrl + {c,v,x,z,a,f,w,t,n,l,k,=,-} remaps to Cmd in non-terminal apps
- **Terminal passthrough** — Ctrl is not remapped in Ghostty/Terminal so Ctrl+C sends SIGINT
- **Ctrl+Shift+C/V in terminals** — remaps to Cmd+C/V for copy/paste in Ghostty/Terminal
- **Ctrl+Arrow/Backspace** — remaps to Option+Arrow/Backspace for word navigation in GUI apps
- **Cmd to F-keys** — Cmd+k/l/=/Space remap to F15/F16/F13/F20 so AeroSpace receives them before macOS intercepts
- **Ctrl+Space / Ctrl+Shift+Space** — remap to F18/F17 to bypass macOS input source switcher
- **Alt+Tab** — remaps to F19 for AeroSpace window cycling
- **Alt+1-9 in browsers** — remaps to Cmd+1-9 via AppleScript to switch browser tabs (bypassing AeroSpace workspace binds)
- **Built-in keyboard normalization** — Fn↔Left Ctrl, Left Cmd↔Left Option, Right Cmd↔Right Option swapped to match PC layout (built-in keyboard only)
- **`/~ and §/± keys** — swapped (ISO to ANSI normalization, built-in keyboard only)

### Disabled macOS shortcuts

The optional `macos-defaults` package disables these to avoid conflicts with AeroSpace:

- Cmd+Shift+3/4/5 — screenshots (replaced by Super+s / Super+Shift+s)
- Cmd+Space — Spotlight (replaced by Super+r for Raycast)
- Ctrl+Space — input source switching (remapped to F18)

See [macREADME/KEY_CONFLICTS.md](macREADME/KEY_CONFLICTS.md) for tracked conflicts between dotfiles bindings and native macOS shortcuts.
