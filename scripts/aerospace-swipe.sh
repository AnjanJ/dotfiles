#!/usr/bin/env bash
# aerospace-swipe at the commit pinned below, run by launchd.
#
# A four-finger swipe left or right moves through the AeroSpace workspaces
# on the focused screen (AeroSpace has no gestures of its own, and macOS's
# swipe switches Spaces, which cover every screen; the four-finger-swipe-off
# migration turns that one off). The tool is acsandmann/aerospace-swipe,
# which Homebrew doesn't carry, so it is built here from source: always the
# pinned commit, read before it was pinned. It listens to trackpad gestures
# only (a listen-only event tap), talks to AeroSpace over its local socket,
# and needs Accessibility, which macOS asks for when it first starts.
#
#   aerospace-swipe.sh sync
#       Toggle aerospace-swipe on (the default) and AeroSpace installed:
#       build the pinned commit if it isn't the one installed, install the
#       app under ~/.local/share/dotfiles/aerospace-swipe, and keep its
#       LaunchAgent written and loaded. Toggle off: stop it and remove both.
#       install.sh, update.sh and `dotfiles sync` run it; with nothing to do
#       it says nothing. Needs the network and Xcode's command line tools for
#       a build. Never fails its caller. DOTFILES_NO_AEROSPACE_SWIPE=1 skips
#       it (the test suites set that).
#   aerospace-swipe.sh status
#       One line for `dotfiles health`: off, no-aerospace, missing,
#       stale <installed> <pinned>, stopped <commit>, waiting <commit> (for
#       Accessibility) or running <commit>.
#
# Settings are in .config/aerospace-swipe/config.json, read when it starts
# (`dotfiles restart aerospace-swipe` after a change). To move to a newer
# upstream commit, read what changed, set ASWIPE_COMMIT and commit; every
# machine builds it on its next sync or update. macOS ties the Accessibility
# grant to the build, so it asks again after each new one.
#
# Bash 3.2 compatible: install.sh runs it.

ASWIPE_REPO="https://github.com/acsandmann/aerospace-swipe.git"
ASWIPE_COMMIT="7e06fe41e0deff786a643bf4d56963104c459c12"
ASWIPE_LABEL="com.dotfiles.aerospace-swipe"

_aswipe_dotfiles() { echo "${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"; }
_aswipe_home() { echo "${XDG_DATA_HOME:-$HOME/.local/share}/dotfiles/aerospace-swipe"; }
_aswipe_app() { echo "$(_aswipe_home)/AerospaceSwipe.app"; }
_aswipe_bin() { echo "$(_aswipe_app)/Contents/MacOS/AerospaceSwipe"; }
_aswipe_stamp() { echo "$(_aswipe_home)/commit"; }
_aswipe_plist() { echo "${DOTFILES_LAUNCH_AGENTS_DIR:-$HOME/Library/LaunchAgents}/$ASWIPE_LABEL.plist"; }
_aswipe_state() { echo "${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}"; }
_aswipe_log() { echo "$(_aswipe_state)/aerospace-swipe.log"; }
_aswipe_domain() { echo "gui/$(id -u)"; }

_aswipe_enabled() {
    bash "$(_aswipe_dotfiles)/bin/dotfiles-toggle" --enabled aerospace-swipe >/dev/null 2>&1
}

_aswipe_installed_commit() { cat "$(_aswipe_stamp)" 2>/dev/null || true; }

_aswipe_loaded() { launchctl print "$(_aswipe_domain)/$ASWIPE_LABEL" >/dev/null 2>&1; }

_aswipe_xml() {
    local s="$1"
    s="${s//&/&amp;}"; s="${s//</&lt;}"; s="${s//>/&gt;}"
    printf '%s' "$s"
}

# The LaunchAgent: started at login and kept running. launchd doesn't
# read the login shell's PATH, and aerospace-swipe falls back to the
# `aerospace` command when the socket is down, so Homebrew's bin is on it.
_aswipe_plist_text() {
    cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$ASWIPE_LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>$(_aswipe_xml "$(_aswipe_bin)")</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>LimitLoadToSessionType</key>
    <string>Aqua</string>
    <key>ProcessType</key>
    <string>Interactive</string>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
    </dict>
    <key>StandardOutPath</key>
    <string>$(_aswipe_xml "$(_aswipe_log)")</string>
    <key>StandardErrorPath</key>
    <string>$(_aswipe_xml "$(_aswipe_log)")</string>
</dict>
</plist>
EOF
}

_aswipe_unload() {
    launchctl bootout "$(_aswipe_domain)/$ASWIPE_LABEL" >/dev/null 2>&1 || true
}

# Writes the plist when it differs from what this script would write, and
# loads the agent when it isn't loaded (or was just rewritten).
_aswipe_ensure_agent() {
    local plist want
    plist="$(_aswipe_plist)"
    want="$(_aswipe_plist_text)"
    mkdir -p "$(dirname "$plist")" "$(_aswipe_state)"
    if [[ ! -f "$plist" || "$(cat "$plist")" != "$want" ]]; then
        _aswipe_unload
        printf '%s\n' "$want" > "$plist"
    fi
    if ! _aswipe_loaded; then
        if ! launchctl bootstrap "$(_aswipe_domain)" "$plist" >/dev/null 2>&1; then
            echo "  aerospace-swipe: launchd would not load $plist" >&2
            return 1
        fi
    fi
    return 0
}

_aswipe_remove() {
    local plist home
    plist="$(_aswipe_plist)"
    home="$(_aswipe_home)"
    [[ -f "$plist" || -d "$home" ]] || return 0
    _aswipe_unload
    rm -f "$plist"
    rm -rf "$home"
    echo "  aerospace-swipe: toggled off, stopped and removed (dotfiles toggle aerospace-swipe on brings it back)"
}

# Fetches exactly the pinned commit into a scratch directory and builds the
# app there (the makefile's bundle target: compile, wrap in an app, sign it
# ad hoc with the Accessibility entitlement). Prints the app's path.
_aswipe_build() {
    local src buildlog head
    buildlog="$(_aswipe_state)/aerospace-swipe-build.log"
    mkdir -p "$(_aswipe_state)"
    src="$(mktemp -d "${TMPDIR:-/tmp}/aerospace-swipe.XXXXXX")"
    {
        git -C "$src" init -q \
            && git -C "$src" fetch -q --depth 1 "$ASWIPE_REPO" "$ASWIPE_COMMIT" \
            && git -C "$src" checkout -q FETCH_HEAD
    } > "$buildlog" 2>&1 || {
        echo "  aerospace-swipe: could not fetch $ASWIPE_REPO at ${ASWIPE_COMMIT:0:7} (log: $buildlog)" >&2
        rm -rf "$src"
        return 1
    }
    head="$(git -C "$src" rev-parse HEAD 2>/dev/null || true)"
    if [[ "$head" != "$ASWIPE_COMMIT" ]]; then
        echo "  aerospace-swipe: fetched ${head:0:7}, not the pinned ${ASWIPE_COMMIT:0:7}; not building it" >&2
        rm -rf "$src"
        return 1
    fi
    if ! make -C "$src" bundle >> "$buildlog" 2>&1 || [[ ! -x "$src/AerospaceSwipe.app/Contents/MacOS/AerospaceSwipe" ]]; then
        echo "  aerospace-swipe: build failed (log: $buildlog)" >&2
        rm -rf "$src"
        return 1
    fi
    echo "$src"
}

aerospace_swipe_sync() {
    [[ -z "${DOTFILES_NO_AEROSPACE_SWIPE:-}" ]] || return 0
    [[ "$(uname)" == Darwin ]] || return 0
    if ! _aswipe_enabled; then
        _aswipe_remove
        return 0
    fi
    # The swipe drives AeroSpace; a machine without it has no use for it.
    command -v aerospace >/dev/null 2>&1 || return 0

    if [[ "$(_aswipe_installed_commit)" == "$ASWIPE_COMMIT" && -x "$(_aswipe_bin)" ]]; then
        _aswipe_ensure_agent || true
        return 0
    fi

    local tool
    for tool in git make clang codesign; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            echo "  aerospace-swipe: needs $tool to build (xcode-select --install), skipped" >&2
            return 0
        fi
    done

    local src first=true
    [[ -n "$(_aswipe_installed_commit)" ]] && first=false
    src="$(_aswipe_build)" || return 0
    _aswipe_unload
    rm -rf "$(_aswipe_app)"
    mkdir -p "$(_aswipe_home)"
    cp -R "$src/AerospaceSwipe.app" "$(_aswipe_app)"
    rm -rf "$src"
    echo "$ASWIPE_COMMIT" > "$(_aswipe_stamp)"
    _aswipe_ensure_agent || return 0
    if [[ "$first" == true ]]; then
        echo "  aerospace-swipe ${ASWIPE_COMMIT:0:7} installed: swipe four fingers left or right to change workspace on the focused screen"
    else
        echo "  aerospace-swipe moved to ${ASWIPE_COMMIT:0:7}"
    fi
    echo "  macOS asks for Accessibility for it (System Settings > Privacy & Security > Accessibility); allow it and it starts"
    return 0
}

aerospace_swipe_status() {
    local have last
    if ! _aswipe_enabled; then echo "off"; return 0; fi
    if ! command -v aerospace >/dev/null 2>&1; then echo "no-aerospace"; return 0; fi
    have="$(_aswipe_installed_commit)"
    if [[ -z "$have" || ! -x "$(_aswipe_bin)" ]]; then echo "missing"; return 0; fi
    if [[ "$have" != "$ASWIPE_COMMIT" ]]; then
        echo "stale ${have:0:7} ${ASWIPE_COMMIT:0:7}"
        return 0
    fi
    if ! pgrep -f "$(_aswipe_bin)" >/dev/null 2>&1; then
        echo "stopped ${have:0:7}"
        return 0
    fi
    # Until Accessibility is allowed it logs a wait line every second.
    last="$(grep -E 'Waiting for accessibility permission|permission granted' "$(_aswipe_log)" 2>/dev/null | tail -n 1 || true)"
    if [[ "$last" == *"Waiting for accessibility"* ]]; then
        echo "waiting ${have:0:7}"
    else
        echo "running ${have:0:7}"
    fi
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    set -euo pipefail
    case "${1:-}" in
        sync) aerospace_swipe_sync ;;
        status) aerospace_swipe_status ;;
        *)
            echo "Usage: aerospace-swipe.sh sync | status" >&2
            exit 1
            ;;
    esac
fi
