#!/bin/bash
# link.sh check | install: link the herdr plugins that live in local folders.
#   git-pane-layout, release-badge: folders of this package
#   herdr-reviewr, herdr-pr-tracker: the clones in ~/workspace/personal, else ofirgall's on GitHub
set -euo pipefail
clones="$HOME/workspace/personal"

is_linked() { # id dir
	local root
	root=$(jq -r --arg id "$1" '.result.plugins[] | select(.plugin_id == $id) | .plugin_root' <<<"$plugins")
	[ -n "$root" ] && [ -d "$root" ] && [ "$(realpath "$root")" = "$(realpath "$2")" ]
}
is_installed() { jq -e --arg id "$1" 'any(.result.plugins[]; .plugin_id == $id)' <<<"$plugins" >/dev/null; }

plugins=$(herdr plugin list --json)
missing=0

ensure_linked() { # id dir
	if is_linked "$1" "$2"; then return 0; fi
	if [ "$action" = check ]; then echo "$1 is not linked to $2"; missing=1; return 0; fi
	if is_installed "$1"; then herdr plugin uninstall "$1" >/dev/null 2>&1 || herdr plugin unlink "$1"; fi
	herdr plugin link "$(realpath "$2")"
}
ensure_clone_or_github() { # id repo
	if [ -d "$clones/$2" ]; then
		if [ "$action" = install ] && [ "$2" = herdr-reviewr ] && [ ! -x "$clones/$2/bin/herdr-reviewr" ]; then
			# `plugin link` skips the build step of the manifest
			(cd "$clones/$2" && cargo build --release && mkdir -p bin &&
				./scripts/swap-binary.sh target/release/herdr-reviewr bin/herdr-reviewr)
		fi
		ensure_linked "$1" "$clones/$2"
	elif ! is_installed "$1"; then
		if [ "$action" = check ]; then missing=1; else herdr plugin install "ofirgall/$2" --yes; fi
	fi
}

action=$1
here=$(cd "$(dirname "$0")" && pwd)
ensure_linked local.git-pane-layout "$here/git-pane-layout"
ensure_linked local.release-badge "$here/release-badge"
ensure_clone_or_github persiyanov.reviewr herdr-reviewr
ensure_clone_or_github herdr-pr-tracker herdr-pr-tracker
exit "$missing"
