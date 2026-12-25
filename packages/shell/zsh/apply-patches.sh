#!/bin/bash
# zsh-conf is a submodule of someone else's repo, so local fixes to it live in patches/.
# Idempotent: a patch that is already applied is skipped; one that no longer applies is an error.
set -euo pipefail
cd "$(dirname "$0")"
for patch in "$PWD"/patches/*.patch; do
	if git -C zsh-conf apply --reverse --check "$patch" 2>/dev/null; then
		continue
	fi
	git -C zsh-conf apply "$patch"
	echo "applied ${patch##*/}"
done
