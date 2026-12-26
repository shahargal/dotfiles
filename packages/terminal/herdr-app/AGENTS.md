# Herdr app — Agent Guide

Paths are relative to the repo root.

## Herdr app (on trial beside Rex)

Ofir's forks of the Herdr 2 app (`ofirgall/herdr-app`) and its core (`ofirgall/herdr-core`, `hc`), built from source at a fixed commit, in `packages/terminal/herdr-app` and `herdr-core`. `herdr-zig` is Zig 0.16 for those builds only. The old herdr TUI (`packages/terminal/herdr`) stays.

- The fork is `~/Applications/Herdr.app`, the only Herdr app installed. The official app is the Homebrew cask `herdr-app`. To go back to it: quit the fork, take `herdr-app` out of `bundles/terminal.toml` and install the cask. They share the bundle id, `~/.config/herdr-app` and the core, so never run both.
- `herdr-app` must be `~/.local/bin/herdr-app`. The cask would add `/opt/homebrew/bin/herdr-app`, which comes first on PATH.
- Update: change `rev` in both `package.toml`s, then `dots apply`. The app never updates itself. Don't accept a core update in the app or run `hc update`: both put the official core back.
- `~/workspace/personal/herdr-app` and `herdr-core` are dots' clones, with `rev` checked out. For our own fork, change `url` (and `rev`).

- Look and mods come from Ofir's dotfiles, with our keys and font. `mods/reviewr` is ours. `package.toml` lists our edits to the others; keep that list current when updating a mod.
- `keys.json` holds the keys, matching herdr and Rex. The app writes `keys.json` and `settings.json` through their links, so check `git diff` after changing settings in the app.
- Check with `herdr-app check <mod>` and `herdr-app status` (`errors`). `herdr-app shot FILE` takes a screenshot. A changed mod loads after an app restart.
- Agents: Herdr reads the same OSC 7501 / 7577 reports as Rex. `rex-status.sh` (Cursor) and `rex-resume.sh` (Grok) run when `REX_BLOCK` or `HC_TERMINAL_ID` is set.
- Claude: `hooks/herdr-transcript.sh` and `hooks/herdr-resume.sh` are registered in `packages/agents/claude/settings.json` behind a `HC_TERMINAL_ID` check, so they do nothing in Rex. The fork mod needs the first, resuming a lost Claude pane the second.
- Grok: `rex-resume.sh` adds the chat id (`session=`) to its report inside Herdr only; F8, fork and the hover card need it. Subagent rows come from the status records Grok reports itself (`mods/tree-sidebar/grok.js`). `packages/agents/grok/herdr-peek.sh` (`hooks/herdr.json`, UserPromptSubmit / Stop) keeps each chat's last prompt and reply for the hover card in `~/.local/state/herdr-app/grok-peeks/`, private, 30 days. Both hooks can block Grok: print nothing, exit 0. A fork or F8 resume starts with Grok's default permission mode, not the one the chat was started with.
- `post_init.zsh` doesn't auto-start `ez` when `HC_TERMINAL_ID` is set, else each new space opens a picker.
- Known limit (ez / Herdr): renaming an ez session while its space is open leaves the old space behind.
- The PR panel uses the active `gh` account only.
