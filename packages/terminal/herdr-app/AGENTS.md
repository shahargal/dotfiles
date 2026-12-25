# Herdr app — Agent Guide

Paths are relative to the repo root.

## Herdr app (on trial beside Rex)

The official Herdr 2 app (`herdr-app`, brew cask) and its core (`hc`), in `packages/terminal/herdr-app` and `herdr-core`. The old herdr TUI (`packages/terminal/herdr`) stays.

- Look and mods come from Ofir's dotfiles, without the ones that need his fork of the app. `mods/reviewr` is ours. `package.toml` lists our edits to the others; keep that list current when updating a mod.
- `keys.json` holds the keys, matching herdr and Rex. The app writes `keys.json` and `settings.json` through their links, so check `git diff` after changing settings in the app.
- Check with `herdr-app check <mod>` and `herdr-app status` (`errors`). `herdr-app shot FILE` takes a screenshot. A changed mod loads after an app restart.
- Agents: Herdr reads the same OSC 7501 / 7577 reports as Rex. `rex-status.sh` (Cursor) and `rex-resume.sh` (Grok) run when `REX_BLOCK` or `HC_TERMINAL_ID` is set.
- `post_init.zsh` doesn't auto-start `ez` when `HC_TERMINAL_ID` is set, else each new space opens a picker.
- Known limit (ez / Herdr): renaming an ez session while its space is open leaves the old space behind.
- The PR panel uses the active `gh` account only.
