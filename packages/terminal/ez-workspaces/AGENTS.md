# ez-workspaces — Agent Guide

Paths are relative to the repo root.

## Release branches (ez `release` plugin)

`packages/terminal/ez-workspaces/plugins/release/`: worktrees for long-lived release branches that never merge back to main. Nothing is created automatically:

- `alt-R` in the ez picker: list `origin/<prefix>*`; enter creates/enters a worktree **on the release branch itself** (tracking origin), ctrl-d deletes it (also drops the local branch when it has nothing unpushed).
- `alt-P` on a feature session: child session `<feature>--<release>` branched from `origin/<release>`, with the feature's commits cherry-picked (ctrl-e: empty).
- Prefixes: `git config ez.releasePrefixes "release/,demo/"` per repo, else `[plugin_settings.release] prefixes`.
- State lives on the branch: `branch.<b>.ez-release` / `ez-release-kind` (base|target) plus reviewr's `refs/worktree/reviewr/base-pick`. herdr's `release-badge`, `git-pane-layout`, and zsh `gpc` / `gdm` read it.
