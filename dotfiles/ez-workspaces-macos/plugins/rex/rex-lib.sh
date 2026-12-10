# shellcheck shell=bash
# Helpers shared by rex-plugin and rex-sort-sessions. Sourced, not run.

# Rex session label for an ez session, without the release badge:
# "<repo>" for the default session, "<repo>/<name>" otherwise.
# rex_label REPO NAME IS_DEFAULT
rex_label() {
    if [ "$3" = "true" ] || [ -z "$2" ]; then
        printf '%s' "$1"
    else
        printf '%s/%s' "$1" "$2"
    fi
}

# The ez release plugin's state for a checkout: "<kind>\t<release>", where
# kind is base (the release branch itself) or target (a feature ported onto
# it). Empty for an ordinary branch.
# rex_release_info PATH
rex_release_info() {
    local branch rel kind
    branch=$(git -C "$1" symbolic-ref -q --short HEAD 2>/dev/null) || return 0
    rel=$(git -C "$1" config --get "branch.$branch.ez-release" 2>/dev/null) || return 0
    kind=$(git -C "$1" config --get "branch.$branch.ez-release-kind" 2>/dev/null) || true
    printf '%s\t%s' "$kind" "$rel"
}

# PR badge (rex-pr-badges): two spaces, then herdr-pr-tracker's status icons
# (no number), after everything else in the label: "repo/x [rel 1.2]   2 ".
# Two spaces so it can be told apart from the single-spaced release badge.
REX_PR_SEP="  "

# The label without its PR badge.
# rex_strip_pr LABEL
rex_strip_pr() { printf '%s' "${1%%"$REX_PR_SEP"*}"; }

# jq definition: does a Rex label belong to the ez label $l? Labels may carry
# a release badge (" [rel 1.2]", " [→ 1.2]") and a PR badge ("  ") after
# the base label.
REX_LABEL_MATCH_JQ='def label_matches($l): . == $l or ((. // "") | startswith($l + " [") or startswith($l + "  "));'
