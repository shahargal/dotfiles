#!/bin/bash
# Build and install a tool whose source is in this repo, for `[providers.script]`.
#   build-local.sh check   <binary>            0 when ~/.local/bin/<binary> was built from the current source
#   build-local.sh install <binary> <command>  run <command>, then remember the source it was built from
# Run from the package dir (dots does).
set -euo pipefail

action=$1 binary=$2
stamp="${XDG_STATE_HOME:-$HOME/.local/state}/build-local/$binary"

source_hash() {
	find . -type f -not -path './target/*' -not -path './.build/*' -not -name '*.md' -print0 |
		LC_ALL=C sort -z | xargs -0 shasum | shasum | cut -d' ' -f1
}

case "$action" in
	check)
		[ -x "$HOME/.local/bin/$binary" ] && [ "$(cat "$stamp" 2>/dev/null)" = "$(source_hash)" ]
		;;
	install)
		mkdir -p "$HOME/.local/bin" "${stamp%/*}"
		bash -c "$3"
		source_hash >"$stamp"
		;;
esac
