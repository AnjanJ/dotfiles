#!/usr/bin/env bash
# Sublime Text: what a new machine needs before the first launch.
#
# Sublime creates ~/Library/Application Support/Sublime Text the first
# time it starts. The symlink map links into that folder only when it
# exists (a machine without Sublime never grows one), so on a new machine
# the Dotfiles package and the per-syntax settings were skipped until
# Sublime had been opened once and `dotfiles sync` run again.
#
# When the app is installed, this:
#   1. creates the folders, and the links are made in the same run.
#      Sublime uses a data folder that is already there
#      (sublimetext.com/docs/side_by_side.html: it picks an existing
#      "Sublime Text" folder, then "Sublime Text 3", and only then creates
#      one), so the first launch finds the setup in place;
#   2. puts Package Control into "Installed Packages" when it is missing,
#      which is the manual install its own readme describes. The file
#      comes from the project's GitHub release at the version pinned
#      below and has to match the pinned checksum: the download is not
#      signed, and the unversioned copy on download.sublimetext.com
#      changes without notice. Package Control keeps itself up to date
#      from there.
#
# Nothing here names a package. Package Control installs, when Sublime
# Text starts, every package listed under "installed_packages" in any
# package's own "Package Control.sublime-settings" (all but Packages/User;
# PackageManager.predefined_packages in its source), and the Dotfiles
# package ships one: .config/sublime-text/Dotfiles/. So a new machine has
# the packages after its first launch, and a name added to that file
# reaches every machine with the next pull.
#
# A machine without Sublime Text is left alone, and a download that fails
# or does not match is a warning with the manual step, never an error.
#
# Usage: sublime-setup.sh [--quiet]
# Overrides for tests: SUBLIME_APP (the one app path to look for),
# SUBLIME_PC_URL and SUBLIME_PC_SHA256.
# Bash 3.2 compatible: install.sh runs it.

SUBLIME_PC_VERSION="4.2.8"
SUBLIME_PC_URL="${SUBLIME_PC_URL:-https://github.com/sublimehq/package_control/releases/download/$SUBLIME_PC_VERSION/Package.Control.sublime-package}"
SUBLIME_PC_SHA256="${SUBLIME_PC_SHA256:-8e146f33a48e7c42e4a2e93b0f3f9fe2282e7fcbbadd9b502fef85d15f055f83}"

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

    # Present as the packed file, or unpacked by someone working on it
    local pc="$data/Installed Packages/Package Control.sublime-package"
    if [[ -f "$pc" || -d "$data/Packages/Package Control" ]]; then
        return 0
    fi
    local by_hand="in Sublime Text use Tools → Install Package Control"
    local tmp got
    tmp=$(mktemp)
    if ! curl -fsSL --max-time 60 -o "$tmp" "$SUBLIME_PC_URL" 2>/dev/null; then
        rm -f "$tmp"
        echo "  Sublime Text: Package Control could not be downloaded; $by_hand" >&2
        return 0
    fi
    got=$(shasum -a 256 "$tmp" | cut -d' ' -f1)
    if [[ "$got" != "$SUBLIME_PC_SHA256" ]]; then
        rm -f "$tmp"
        echo "  Sublime Text: the Package Control download does not match its pinned checksum and was not installed; $by_hand" >&2
        return 0
    fi
    mv "$tmp" "$pc"
    chmod 644 "$pc"   # mktemp made it 0600
    [[ "$quiet" == "--quiet" ]] || echo "  Sublime Text: Package Control $SUBLIME_PC_VERSION installed; at its next start it fetches the packages the Dotfiles package lists"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    set -euo pipefail
    sublime_setup "${1:-}"
fi
