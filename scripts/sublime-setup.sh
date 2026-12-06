#!/usr/bin/env bash
# Sublime Text: what a new machine needs before the first launch.
#
# Sublime creates ~/Library/Application Support/Sublime Text the first
# time it starts. The symlink map links into that folder only when it
# exists (a machine without Sublime never grows one), so on a new machine
# the Dotfiles package and the per-syntax settings were skipped until
# Sublime had been opened once and `dotfiles sync` run again.
#
# When the app is installed, this creates the folders, and the links are
# made in the same run. Sublime uses a data folder that is already there
# (sublimetext.com/docs/side_by_side.html: it picks an existing "Sublime
# Text" folder, then "Sublime Text 3", and only then creates one), so the
# first launch finds the setup in place.
#
# A machine without Sublime Text is left alone.
#
# Usage: sublime-setup.sh [--quiet]
# Overrides for tests: SUBLIME_APP (the one app path to look for).
# Bash 3.2 compatible: install.sh runs it.

sublime_setup() {
    local quiet="${1:-}"
    local data="$HOME/Library/Application Support/Sublime Text"
    local app installed=false

    if [[ -n "${SUBLIME_APP:-}" ]]; then
        [[ -d "$SUBLIME_APP" ]] && installed=true
    else
        for app in "/Applications/Sublime Text.app" "$HOME/Applications/Sublime Text.app"; do
            [[ -d "$app" ]] && installed=true
        done
    fi
    [[ "$installed" == true ]] || return 0

    if [[ ! -d "$data/Packages/User" || ! -d "$data/Installed Packages" ]]; then
        mkdir -p "$data/Packages/User" "$data/Installed Packages"
        [[ "$quiet" == "--quiet" ]] || echo "  Sublime Text: created its Packages folders, so the setup is linked before the first launch"
    fi
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    set -euo pipefail
    sublime_setup "${1:-}"
fi
