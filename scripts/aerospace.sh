#!/usr/bin/env bash
# ============================================
# AEROSPACE: ON, OFF OR NOT INSTALLED
# ============================================
# Sourced by the bin/dotfiles-aerospace-* commands, install.sh and the
# migration that brought the login agent; not meant to be run, no
# `set -e`. Needs DOTFILES_DIR. Bash 3.2 compatible: install.sh runs
# under /bin/bash.
#
# A machine is in one of three states:
#   on             installed and the `aerospace` flag on (the default):
#                  the login agent below opens AeroSpace at every login
#   off            installed, the flag off: not running, not started at
#                  login, its config still linked (dotfiles aerospace on)
#   not installed  the flag off as well; `dotfiles aerospace install`
#                  brings it back
#
# Why a login agent of our own: AeroSpace's `start-at-login` registers
# the app as a login item each time it reads its config, and only the
# app can take that back. aerospace.toml is shared by every machine, so
# it says start-at-login = false, and com.dotfiles.aerospace opens
# AeroSpace at login only where the flag is on. Every machine gets the
# agent, whatever its state: it reads the flag each time it runs, so
# switching never has to touch launchd.
# ============================================

AEROSPACE_AGENT_LABEL="com.dotfiles.aerospace"
AEROSPACE_AGENT_PLIST="${DOTFILES_LAUNCH_AGENTS_DIR:-$HOME/Library/LaunchAgents}/$AEROSPACE_AGENT_LABEL.plist"
AEROSPACE_APP="${DOTFILES_AEROSPACE_APP:-/Applications/AeroSpace.app}"
AEROSPACE_STATE_DIR="${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}"
AEROSPACE_LOGIN_LOG="$AEROSPACE_STATE_DIR/aerospace-login.log"
# Read by .config/aerospace/scripts/startup-apps.sh, which has its own
# copy of the path because it runs without this library.
AEROSPACE_SKIP_SESSION="$AEROSPACE_STATE_DIR/aerospace-skip-session"

# ── State ─────────────────────────────────────

# aerospace_wanted — 0 when the `aerospace` flag is on. A checkout without
# the toggle command (a test's mock) reads the flag file it would.
aerospace_wanted() {
    if [[ -f "$DOTFILES_DIR/bin/dotfiles-toggle" ]]; then
        bash "$DOTFILES_DIR/bin/dotfiles-toggle" --enabled aerospace
    else
        [[ ! -f "$AEROSPACE_STATE_DIR/toggles/aerospace.off" ]]
    fi
}

# aerospace_set_flag on|off
aerospace_set_flag() {
    bash "$DOTFILES_DIR/bin/dotfiles-toggle" aerospace "$1" >/dev/null
}

# aerospace_installed — the app, which the cask puts in /Applications
# together with the `aerospace` command
aerospace_installed() {
    [[ -d "$AEROSPACE_APP" ]]
}

# aerospace_running — the process is AeroSpace, with a capital S, and
# pgrep -x is case-sensitive
aerospace_running() {
    pgrep -x AeroSpace >/dev/null 2>&1
}

# ── Login agent ───────────────────────────────

_aerospace_xml() {
    printf '%s' "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'
}

# aerospace_agent_plist — the agent's property list on stdout. launchd
# runs it at login (RunAtLoad), in the GUI session only, with Homebrew's
# bin on PATH, which launchd's own PATH lacks.
aerospace_agent_plist() {
    cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$AEROSPACE_AGENT_LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$(_aerospace_xml "$DOTFILES_DIR/bin/dotfiles-aerospace-login")</string>
    </array>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string>
    </dict>
    <key>RunAtLoad</key>
    <true/>
    <key>LimitLoadToSessionType</key>
    <string>Aqua</string>
    <key>StandardOutPath</key>
    <string>$(_aerospace_xml "$AEROSPACE_LOGIN_LOG")</string>
    <key>StandardErrorPath</key>
    <string>$(_aerospace_xml "$AEROSPACE_LOGIN_LOG")</string>
</dict>
</plist>
EOF
}

# aerospace_agent_current — 0 when the agent on disk is the one this
# checkout writes (a moved checkout leaves one pointing at the old path)
aerospace_agent_current() {
    [[ -f "$AEROSPACE_AGENT_PLIST" ]] \
        && [[ "$(cat "$AEROSPACE_AGENT_PLIST")" == "$(aerospace_agent_plist)" ]]
}

# aerospace_agent_write — write the agent when it is missing or stale.
# Prints "written" or "current". It is not loaded now: launchd reads
# ~/Library/LaunchAgents at the next login, which is the only time it
# has anything to do, and loading it here would open AeroSpace at once.
aerospace_agent_write() {
    if aerospace_agent_current; then
        echo "current"
        return 0
    fi
    mkdir -p "$(dirname "$AEROSPACE_AGENT_PLIST")" "$AEROSPACE_STATE_DIR" || return 1
    aerospace_agent_plist > "$AEROSPACE_AGENT_PLIST" || return 1
    echo "written"
}

# ── Opening and quitting ──────────────────────

# aerospace_start — open AeroSpace now. Its after-startup-command runs
# the boot session (startup-apps.sh) as it does at login, but switching
# on by hand means tiling the windows already open, not opening the
# session's apps, so a marker written first skips the session this once.
aerospace_start() {
    aerospace_running && return 0
    mkdir -p "$AEROSPACE_STATE_DIR" || return 1
    date +%s > "$AEROSPACE_SKIP_SESSION"
    if ! open -a "$AEROSPACE_APP"; then
        rm -f "$AEROSPACE_SKIP_SESSION"
        return 1
    fi
}

# aerospace_stop — quit AeroSpace with every window back on screen, and
# JankyBorders, which AeroSpace starts and nothing else would stop.
# Windows on the workspaces out of view are parked in a screen corner,
# and a release build of AeroSpace brings them back only when it is quit
# from its menu-bar icon: it catches no signal, so a plain kill strands
# them there. `aerospace enable off` brings them back first, and the
# quit that follows leaves them where they are.
# Returns 1 when AeroSpace does not answer `enable off` (it is left
# running rather than quit with windows out of sight), 2 when it did not
# quit. DOTFILES_AEROSPACE_SETTLE and DOTFILES_AEROSPACE_QUIT_TRIES
# shorten the waits in tests.
aerospace_stop() {
    local tries=0
    if aerospace_running; then
        # Already disabled answers 0 too, so a failure means no answer
        aerospace enable off >/dev/null 2>&1 || return 1
        sleep "${DOTFILES_AEROSPACE_SETTLE:-1}"
        pkill -x AeroSpace >/dev/null 2>&1 || true
        while aerospace_running; do
            [[ $tries -lt "${DOTFILES_AEROSPACE_QUIT_TRIES:-20}" ]] || return 2
            sleep 0.25
            tries=$((tries + 1))
        done
    fi
    pkill -x borders >/dev/null 2>&1 || true
    return 0
}

# aerospace_bar_reload — sketchybar draws the workspace list only while
# AeroSpace is on, and reads that when it loads its config
aerospace_bar_reload() {
    pgrep -x sketchybar >/dev/null 2>&1 || return 0
    sketchybar --reload >/dev/null 2>&1 || true
}

# ── Ghostty's title bar ───────────────────────

# aerospace_ghostty_write — Ghostty's config hides its title bar because
# AeroSpace places the windows, and Ghostty's own docs say the top of a
# window can then no longer drag it. Unless AeroSpace is on and installed,
# the include written here (window.generated, gitignored, read after the
# main config, so its value wins) gives the title bar back. Ghostty
# applies it to new windows. Prints "written" or "current", nothing when
# the checkout has no Ghostty config. DOTFILES_GHOSTTY_WINDOW_FILE moves
# it (tests: the real one is the live config).
aerospace_ghostty_write() {
    local file="${DOTFILES_GHOSTTY_WINDOW_FILE:-$DOTFILES_DIR/.config/ghostty/window.generated}" body
    [[ -d "$(dirname "$file")" ]] || return 0
    body="# Written by scripts/aerospace.sh from the aerospace flag; do not edit."
    if aerospace_wanted && aerospace_installed; then
        body="$body
# AeroSpace places the windows, so the title bar stays hidden."
    else
        body="$body
# AeroSpace is off on this machine, so windows are moved by hand, by the
# title bar.
macos-titlebar-style = transparent"
    fi
    if [[ -f "$file" ]] && [[ "$(cat "$file")" == "$body" ]]; then
        echo "current"
        return 0
    fi
    printf '%s\n' "$body" > "$file" || return 1
    echo "written"
}

# ── The install's choice ──────────────────────

# aerospace_apply_choice <brewfile> <true|false|""> — install.sh's step 2,
# with package-utils.sh sourced. A no (--no-aerospace, the environment,
# the answers file or the question) leaves AeroSpace out of this
# machine's packages, which keeps every chosen group, so neither the
# install nor a later `dotfiles update` installs it; a yes takes an
# earlier exclusion back; nothing keeps what the machine chose before. A
# selection that leaves it out, by choice or because its group is not
# chosen, turns the flag off. Prints what holds: "in", "left out", or
# "group not chosen" when a yes meets a selection without its group.
aerospace_apply_choice() {
    local brewfile="$1" choice="$2"
    if [[ "$choice" == false ]]; then
        package_leave_out "$brewfile" aerospace || return 1
    elif [[ "$choice" == true ]]; then
        package_bring_back "$brewfile" aerospace || true
    fi
    if package_left_out "$brewfile" aerospace; then
        aerospace_set_flag off
        if [[ "$choice" == true ]]; then echo "group not chosen"; else echo "left out"; fi
        return 0
    fi
    [[ "$choice" == true ]] && aerospace_set_flag on
    echo "in"
}
