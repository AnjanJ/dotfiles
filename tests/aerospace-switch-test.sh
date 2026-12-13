#!/usr/bin/env bash
# doc: AeroSpace switch — the com.dotfiles.aerospace login agent (written by the library with its label, this checkout's `dotfiles-aerospace-login` and a run at login in the GUI session only, left alone when current, rewritten for a moved checkout, written by the migration, which marks a running AeroSpace for a config reload and an idle one for nothing) and `dotfiles-aerospace-login` under `/bin/bash` 3.2 against a fake `open` and `pgrep`: AeroSpace is opened at login only while the `aerospace` flag is on, the app is installed and it is not running yet, and the log says why when it is not; `dotfiles aerospace off` turns the flag off, asks AeroSpace to `enable off` (its windows back on screen) before quitting it, then quits JankyBorders and reloads a running sketchybar, leaves an AeroSpace that does not answer running and one that does not quit named, and says so for one not installed; `dotfiles aerospace on` refuses without the app, turns the flag on, opens AeroSpace with a timed marker that skips the boot session once (taken back when the open fails), resumes one already running and reloads sketchybar; `dotfiles aerospace status` reads on, off or not installed and names the command for running, login, a missing agent and a package left out; `dotfiles aerospace uninstall` changes nothing without `--yes` or a yes, switches AeroSpace off (windows first) before `brew uninstall --cask aerospace`, leaves it out of `~/.dotfiles-packages` with every group still chosen, records that once, and uninstalls nothing while AeroSpace will not quit; `dotfiles aerospace install` takes the exclusion back, installs the Brewfile's cask with its taps trusted, switches it on, installs nothing when it is in place, names a window-mgmt group this machine does not install and opens nothing after a failed install; install.sh's choice (aerospace_apply_choice against the real Brewfile): no choice and no selection keeps it in and writes nothing, `--no-aerospace` leaves it out of the selection with window-mgmt still chosen and the flag off, a re-run keeps that, a yes takes it back, a selection without window-mgmt leaves it out and names a yes it cannot honour; install.sh wires `--no-aerospace`, `DOTFILES_AEROSPACE` and `--help` to it; Ghostty's title bar comes back through window.generated (written by off, rewritten only when it changes, taken back by on, and given back when AeroSpace is not installed; included by Ghostty's config and gitignored); aerospace.toml leaves start-at-login off

# ============================================
# AEROSPACE SWITCH TEST SUITE
# ============================================
# Runs the AeroSpace on/off machinery against fakes: `open`, `pgrep`,
# `pkill`, `aerospace` and friends log their calls, a directory stands in
# for the app, and the LaunchAgents folder is under the test HOME. Nothing
# reaches this machine's AeroSpace or launchd.
#
# Usage: tests/run aerospace-switch
#        (or /opt/homebrew/bin/bash tests/aerospace-switch-test.sh)
# ============================================

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

export DOTFILES_LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
export DOTFILES_AEROSPACE_APP="$TEST_TMP/Applications/AeroSpace.app"
PLIST="$DOTFILES_LAUNCH_AGENTS_DIR/com.dotfiles.aerospace.plist"
STATE="$HOME/.local/state/dotfiles"
LOGIN="$ROOT/bin/dotfiles-aerospace-login"
CALLS="$TEST_TMP/calls.log"
RUNNING="$TEST_TMP/aerospace-running"
export CALLS RUNNING

# ── Fakes ─────────────────────────────────────
# Each logs "<name> <args>" to $CALLS. pgrep finds AeroSpace only while
# $RUNNING exists and sketchybar while $BAR_RUNNING does; `open` of the
# app creates $RUNNING, as a launch would, and `pkill -x AeroSpace`
# removes it unless FAKE_NO_QUIT is set. `aerospace enable` fails with
# FAKE_NO_ANSWER set, as it does when the app does not answer.
BAR_RUNNING="$TEST_TMP/sketchybar-running"
export BAR_RUNNING
STUB="$TEST_TMP/stub"
mkdir -p "$STUB"
cat > "$STUB/pgrep" <<'F'
#!/bin/bash
case "${*: -1}" in
    AeroSpace) [[ -e "$RUNNING" ]] ;;
    sketchybar) [[ -e "$BAR_RUNNING" ]] ;;
    *) exit 1 ;;
esac
F
cat > "$STUB/open" <<'F'
#!/bin/bash
echo "open $*" >> "$CALLS"
[[ -n "${FAKE_OPEN_FAIL:-}" ]] && exit 1
touch "$RUNNING"
F
cat > "$STUB/pkill" <<'F'
#!/bin/bash
echo "pkill $*" >> "$CALLS"
[[ "${*: -1}" == "AeroSpace" && -z "${FAKE_NO_QUIT:-}" ]] && rm -f "$RUNNING"
exit 0
F
cat > "$STUB/aerospace" <<'F'
#!/bin/bash
echo "aerospace $*" >> "$CALLS"
[[ "$1" == "enable" && -n "${FAKE_NO_ANSWER:-}" ]] && exit 1
exit 0
F
cat > "$STUB/sketchybar" <<'F'
#!/bin/bash
echo "sketchybar $*" >> "$CALLS"
F
chmod +x "$STUB"/*
SANDBOX_PATH="$STUB:/usr/bin:/bin:/usr/sbin:/sbin"
export DOTFILES_AEROSPACE_SETTLE=0 DOTFILES_AEROSPACE_QUIT_TRIES=2
SKIP_SESSION="$STATE/aerospace-skip-session"

# run_cmd <verb> — bin/dotfiles-aerospace-<verb> under the macOS bash
# with the fakes first on PATH; sets rc and out.
run_cmd() {
    reset_calls
    set +e
    out=$(PATH="$SANDBOX_PATH" /bin/bash "$ROOT/bin/dotfiles-aerospace-$1" 2>&1)
    rc=$?
    set -e
}

# calls_matching <regex> — the logged calls that match, in order, on one line
calls_matching() {
    /usr/bin/grep -E "$1" "$CALLS" | paste -sd'|' - || true
}

reset_calls() { : > "$CALLS"; }
installed() { mkdir -p "$DOTFILES_AEROSPACE_APP"; }
not_installed() { rm -rf "$DOTFILES_AEROSPACE_APP"; }
flag() { bash "$ROOT/bin/dotfiles-toggle" aerospace "$1" >/dev/null; }

# run_login — the agent's program under the macOS bash, as launchd runs it
run_login() {
    reset_calls
    set +e
    out=$(PATH="$SANDBOX_PATH" /bin/bash "$LOGIN" 2>&1)
    rc=$?
    set -e
}

# ── Tests ─────────────────────────────────────

section "aerospace.toml"
assert_file_contains "$ROOT/.config/aerospace/aerospace.toml" "^start-at-login = false$" \
    "AeroSpace does not register a login item of its own"

section "Login agent"
out=$(DOTFILES_DIR="$ROOT" /bin/bash -c 'source "$DOTFILES_DIR/scripts/aerospace.sh"; aerospace_agent_write')
assert_eq "$out" "written" "a missing agent is written"
assert_file_exists "$PLIST" "the agent is in LaunchAgents"
assert_file_contains "$PLIST" "<string>com.dotfiles.aerospace</string>" "with its label"
assert_file_contains "$PLIST" "<string>$ROOT/bin/dotfiles-aerospace-login</string>" "running this checkout's login command"
assert_file_contains "$PLIST" "<key>RunAtLoad</key>" "at login"
assert_file_contains "$PLIST" "<string>Aqua</string>" "in the GUI session only"
if plutil -lint "$PLIST" >/dev/null 2>&1; then
    pass "the agent is a valid property list"
else
    fail "the agent is a valid property list" "$(plutil -lint "$PLIST" 2>&1)"
fi
out=$(DOTFILES_DIR="$ROOT" /bin/bash -c 'source "$DOTFILES_DIR/scripts/aerospace.sh"; aerospace_agent_write')
assert_eq "$out" "current" "a current agent is left alone"
MOVED="$TEST_TMP/moved checkout & co"
mkdir -p "$MOVED"
out=$(DOTFILES_DIR="$MOVED" /bin/bash -c 'source "'"$ROOT"'/scripts/aerospace.sh"; aerospace_agent_write')
assert_eq "$out" "written" "an agent for another checkout is rewritten"
assert_file_contains "$PLIST" "moved checkout &amp; co/bin/dotfiles-aerospace-login" "with the path escaped for XML"

section "Migration"
MIGRATION=$(ls "$ROOT"/migrations/*-aerospace-login-agent.sh)
rm -f "$PLIST"
reset_calls
out=$(DOTFILES_DIR="$ROOT" PATH="$SANDBOX_PATH" bash "$MIGRATION" 2>&1)
assert_contains "$out" "AeroSpace login agent written" "the migration writes the agent"
assert_file_exists "$PLIST" "and it is in place"
assert_file_not_exists "$STATE/restart-aerospace-required" "an AeroSpace that is not running is not marked for a reload"
touch "$RUNNING"
out=$(DOTFILES_DIR="$ROOT" PATH="$SANDBOX_PATH" bash "$MIGRATION" 2>&1)
assert_not_contains "$out" "written" "a second run finds the agent current"
assert_file_exists "$STATE/restart-aerospace-required" "a running AeroSpace is marked for a reload, which drops its own login item"
rm -f "$RUNNING" "$STATE/restart-aerospace-required"

section "Opening at login"
installed
flag on
run_login
assert_eq "$rc" "0" "the login command exits 0"
assert_file_contains "$CALLS" "^open -a $DOTFILES_AEROSPACE_APP$" "switched on and installed: AeroSpace is opened"
assert_contains "$out" "AeroSpace opened" "and the log says so"

run_login
assert_file_not_contains "$CALLS" "^open" "already running: it is not opened again"
rm -f "$RUNNING"

flag off
run_login
assert_eq "$rc" "0" "switched off, the login command exits 0"
assert_file_not_contains "$CALLS" "^open" "switched off: AeroSpace is not opened"
assert_contains "$out" "switched off (dotfiles aerospace on)" "and the log says how to switch it on"

flag on
not_installed
run_login
assert_eq "$rc" "0" "not installed, the login command exits 0"
assert_file_not_contains "$CALLS" "^open" "not installed: nothing is opened"
assert_contains "$out" "not installed" "and the log says it is not installed"
assert_contains "$out" "dotfiles aerospace install" "and how to install it"

installed
reset_calls
set +e
out=$(FAKE_OPEN_FAIL=1 PATH="$SANDBOX_PATH" /bin/bash "$LOGIN" 2>&1)
rc=$?
set -e
assert_eq "$rc" "1" "an app that does not open fails the login command"
assert_contains "$out" "could not open" "and says so"
rm -f "$RUNNING"

section "dotfiles aerospace off"
installed
flag on
touch "$RUNNING" "$BAR_RUNNING"
rm -f "$PLIST"
run_cmd off
assert_eq "$rc" "0" "off exits 0"
assert_eq "$(calls_matching '^(aerospace|pkill)')" "aerospace enable off|pkill -x AeroSpace|pkill -x borders" \
    "AeroSpace brings its windows back before it is quit, then JankyBorders goes"
assert_file_not_exists "$RUNNING" "AeroSpace is no longer running"
assert_file_contains "$CALLS" "^sketchybar --reload$" "sketchybar reloads, to drop the workspace list"
assert_file_exists "$STATE/toggles/aerospace.off" "the flag is off, so the login agent leaves it closed"
assert_file_exists "$PLIST" "the login agent is in place all the same"
assert_contains "$out" "it will not open at login (dotfiles aerospace on switches it back)" "and it says how to switch back"

run_cmd off
assert_eq "$rc" "0" "off again exits 0"
assert_eq "$(calls_matching '^(aerospace|pkill)')" "pkill -x borders" "an AeroSpace that is not running is not asked anything"

flag on
rm -f "$BAR_RUNNING"
touch "$RUNNING"
FAKE_NO_ANSWER=1 run_cmd off
assert_eq "$rc" "1" "an AeroSpace that does not answer fails off"
assert_eq "$(calls_matching '^pkill')" "" "and it is not quit, which would leave windows out of sight"
assert_file_exists "$RUNNING" "it is still running"
assert_contains "$out" "Quit AeroSpace" "the message says to quit it from its menu-bar icon"
assert_file_exists "$STATE/toggles/aerospace.off" "the flag is off even so"
assert_file_not_contains "$CALLS" "^sketchybar" "sketchybar is left alone when it is not running"

FAKE_NO_QUIT=1 run_cmd off
assert_eq "$rc" "1" "an AeroSpace that does not quit fails off"
assert_contains "$out" "did not quit" "and says so"
rm -f "$RUNNING"

not_installed
run_cmd off
assert_eq "$rc" "0" "off without AeroSpace installed exits 0"
assert_contains "$out" "it is not installed" "and says it is not installed"

section "dotfiles aerospace on"
run_cmd on
assert_eq "$rc" "1" "on without AeroSpace installed fails"
assert_contains "$out" "dotfiles aerospace install" "and names the install command"
assert_file_exists "$STATE/toggles/aerospace.off" "and leaves the flag off"

installed
touch "$BAR_RUNNING"
run_cmd on
assert_eq "$rc" "0" "on exits 0"
assert_file_contains "$CALLS" "^open -a $DOTFILES_AEROSPACE_APP$" "AeroSpace is opened"
assert_file_not_exists "$STATE/toggles/aerospace.off" "the flag is on"
assert_file_exists "$SKIP_SESSION" "the boot session is marked to be skipped this once"
assert_matches "$(cat "$SKIP_SESSION")" '^[0-9][0-9]*$' "the marker holds the time it was written"
assert_file_contains "$CALLS" "^sketchybar --reload$" "sketchybar reloads, to draw the workspace list"
assert_contains "$out" "opened now, and at every login" "and it says so"

rm -f "$SKIP_SESSION"
run_cmd on
assert_eq "$rc" "0" "on while running exits 0"
assert_file_not_contains "$CALLS" "^open" "a running AeroSpace is not opened again"
assert_file_contains "$CALLS" "^aerospace enable on$" "one paused with enable off is resumed"
assert_file_not_exists "$SKIP_SESSION" "and no session marker is left behind"
rm -f "$RUNNING"

FAKE_OPEN_FAIL=1 run_cmd on
assert_eq "$rc" "1" "an AeroSpace that does not open fails on"
assert_file_not_exists "$SKIP_SESSION" "and takes its marker back, so the next login gets its session"

section "dotfiles aerospace status"
rm -f "$RUNNING"
installed
flag on
run_cmd status
assert_eq "$rc" "0" "status exits 0"
assert_contains "$out" "AeroSpace: on" "installed and switched on reads on"
assert_contains "$out" "no (dotfiles aerospace on opens it)" "a stopped AeroSpace that should run says how to open it"
assert_contains "$out" "opens ($PLIST)" "and that it opens at login"
touch "$RUNNING"
flag off
run_cmd status
assert_contains "$out" "AeroSpace: off" "installed and switched off reads off"
assert_contains "$out" "yes, though switched off (dotfiles aerospace off quits it)" "a running AeroSpace that is switched off says how to quit it"
assert_contains "$out" "does not open" "and that it does not open at login"
rm -f "$RUNNING"
not_installed
run_cmd status
assert_contains "$out" "AeroSpace: not installed" "a missing app reads not installed"
flag on
run_cmd status
assert_contains "$out" "no, though switched on" "switched on without the app says so"
rm -f "$PLIST"
run_cmd status
assert_contains "$out" "the login agent is missing or out of date" "a missing login agent is named"

section "dotfiles aerospace uninstall"
# brew: `uninstall --cask aerospace` removes the app, `bundle install`
# logs the one-entry Brewfile it was given and puts the app in place,
# `trust` succeeds. $FAKE_BREW_FAIL fails both.
cat > "$STUB/brew" <<'F'
#!/bin/bash
echo "brew $*" >> "$CALLS"
[[ -n "${FAKE_BREW_FAIL:-}" && "$1" != "trust" ]] && exit 1
case "$1" in
    uninstall) rm -rf "$DOTFILES_AEROSPACE_APP" ;;
    bundle)
        for arg in "$@"; do
            [[ "$arg" == --file=* ]] && cat "${arg#--file=}" >> "$CALLS"
        done
        mkdir -p "$DOTFILES_AEROSPACE_APP"
        ;;
esac
exit 0
F
chmod +x "$STUB/brew"
PACKAGES="$HOME/.dotfiles-packages"

# run_verb <verb> [args] — like run_cmd, with arguments and no terminal
run_verb() {
    local verb="$1"
    shift
    reset_calls
    set +e
    out=$(PATH="$SANDBOX_PATH" /bin/bash "$ROOT/bin/dotfiles-aerospace-$verb" "$@" 2>&1 </dev/null)
    rc=$?
    set -e
}

installed
flag on
touch "$RUNNING"
rm -f "$PACKAGES"
run_verb uninstall
assert_eq "$rc" "1" "uninstall without --yes and no answer changes nothing"
assert_dir_exists "$DOTFILES_AEROSPACE_APP" "AeroSpace is still installed"
assert_file_not_contains "$CALLS" "^brew" "and brew was not called"

run_verb uninstall --yes
assert_eq "$rc" "0" "uninstall --yes exits 0"
assert_eq "$(calls_matching '^(aerospace|pkill|brew)')" "aerospace enable off|pkill -x AeroSpace|pkill -x borders|brew uninstall --cask aerospace" \
    "AeroSpace is switched off, windows first, before brew uninstalls it"
assert_file_exists "$STATE/toggles/aerospace.off" "the flag is off"
assert_file_contains "$PACKAGES" "^-window-mgmt:aerospace$" "the package is left out of this machine's selection"
assert_file_contains "$PACKAGES" "^+window-mgmt$" "with every group still chosen"
assert_file_contains "$PACKAGES" "^+editors$" "the editors group included"
assert_contains "$out" "dotfiles aerospace install brings it back" "and it says how to bring it back"

run_cmd status
assert_contains "$out" "AeroSpace: not installed" "status reads not installed"
assert_contains "$out" "left out of this machine's" "and says the update leaves it out"

run_verb uninstall --yes
assert_eq "$rc" "0" "uninstalling again exits 0"
assert_file_not_contains "$CALLS" "^brew" "without calling brew"
assert_count "$PACKAGES" "aerospace" "1" "and records the exclusion once"

installed
touch "$RUNNING"
FAKE_NO_ANSWER=1 run_verb uninstall --yes
assert_eq "$rc" "1" "an AeroSpace that does not quit is not uninstalled"
assert_file_not_contains "$CALLS" "^brew" "brew is not called"
rm -f "$RUNNING"

section "dotfiles aerospace install"
not_installed
run_verb install
assert_eq "$rc" "0" "install exits 0"
assert_file_contains "$CALLS" '^tap "nikitabobko/tap"$' "the Brewfile's taps go with the cask"
assert_file_contains "$CALLS" '^cask "aerospace"$' "the cask the Brewfile lists is installed"
assert_file_contains "$CALLS" "^brew trust" "the taps are trusted first"
assert_file_not_contains "$PACKAGES" "aerospace" "the exclusion is gone"
assert_file_not_exists "$STATE/toggles/aerospace.off" "the flag is on"
assert_file_contains "$CALLS" "^open -a $DOTFILES_AEROSPACE_APP$" "AeroSpace is opened"
assert_contains "$out" "Accessibility" "and it says macOS asks for Accessibility once"
rm -f "$RUNNING"

run_verb install
assert_eq "$rc" "0" "install with AeroSpace in place exits 0"
assert_file_not_contains "$CALLS" "^brew" "and installs nothing"
rm -f "$RUNNING"

not_installed
printf '+editors\n-window-mgmt\n' > "$PACKAGES"
run_verb install
assert_eq "$rc" "0" "install on a machine without the window-mgmt group exits 0"
assert_contains "$out" "does not install the window-mgmt group" "and says the update will not reinstall it"
rm -f "$RUNNING"

not_installed
FAKE_BREW_FAIL=1 run_verb install
assert_eq "$rc" "1" "a failed brew install fails install"
assert_file_not_contains "$CALLS" "^open" "and nothing is opened"

section "install.sh's choice"
# choose <true|false|""> — aerospace_apply_choice against the real
# Brewfile under the macOS bash, as install.sh runs it; sets out.
choose() {
    out=$(DOTFILES_DIR="$ROOT" PATH="$SANDBOX_PATH" /bin/bash -c '
        source "$DOTFILES_DIR/scripts/_helpers.sh"
        source "$DOTFILES_DIR/scripts/package-utils.sh"
        source "$DOTFILES_DIR/scripts/aerospace.sh"
        aerospace_apply_choice "$DOTFILES_DIR/Brewfile" "$1"' _ "$1")
}
rm -f "$PACKAGES" "$STATE/toggles/aerospace.off"
choose ""
assert_eq "$out" "in" "no choice on a machine with no selection: AeroSpace is in"
assert_file_not_exists "$PACKAGES" "and no selection is written"
assert_file_not_exists "$STATE/toggles/aerospace.off" "and the flag stays on"

choose false
assert_eq "$out" "left out" "--no-aerospace leaves it out"
assert_file_contains "$PACKAGES" "^-window-mgmt:aerospace$" "of this machine's packages"
assert_file_contains "$PACKAGES" "^+window-mgmt$" "keeping its group for sketchybar and the rest"
assert_file_exists "$STATE/toggles/aerospace.off" "and turns the flag off"

choose ""
assert_eq "$out" "left out" "a re-run with no choice keeps it out"

choose true
assert_eq "$out" "in" "a yes brings it back"
assert_file_not_contains "$PACKAGES" "aerospace" "the exclusion is gone"
assert_file_not_exists "$STATE/toggles/aerospace.off" "and the flag is on"

printf '+core\n' > "$PACKAGES"
choose ""
assert_eq "$out" "left out" "--groups without window-mgmt leaves it out"
assert_file_exists "$STATE/toggles/aerospace.off" "and turns the flag off"
choose true
assert_eq "$out" "group not chosen" "a yes with such groups is named, not installed"
assert_file_exists "$STATE/toggles/aerospace.off" "and the flag stays off"

INSTALL="$ROOT/install.sh"
# The patterns below are install.sh's own text, variables and all.
# shellcheck disable=SC2016
{
    assert_file_contains "$INSTALL" '--no-aerospace) USE_AEROSPACE=false' "install.sh: --no-aerospace says no"
    assert_file_contains "$INSTALL" 'off|no|false|0) USE_AEROSPACE=false' "install.sh: DOTFILES_AEROSPACE=off says no"
    assert_file_contains "$INSTALL" 'aerospace_apply_choice "$DOTFILES_DIR/Brewfile" "$USE_AEROSPACE"' "install.sh: the choice goes through aerospace_apply_choice"
    assert_file_contains "$INSTALL" '_PACKAGE_SELECTIONS=$(get_saved_groups || true)' "install.sh: and the selection is read back before the bundle"
}
help=$(/bin/bash "$INSTALL" --help 2>&1 || true)
assert_contains "$help" "--no-aerospace" "install.sh --help lists --no-aerospace"
assert_contains "$help" "DOTFILES_AEROSPACE=on|off" "and DOTFILES_AEROSPACE"

section "Ghostty's title bar"
GHOSTTY_WINDOW="$DOTFILES_GHOSTTY_WINDOW_FILE"
mkdir -p "$(dirname "$GHOSTTY_WINDOW")"
rm -f "$PACKAGES"
installed
flag on
touch "$RUNNING"
run_cmd off
assert_file_contains "$GHOSTTY_WINDOW" "^macos-titlebar-style = transparent$" "off: Ghostty's include gives the title bar back"
assert_contains "$out" "Ghostty: new windows have a title bar" "and off says so"
run_cmd off
assert_not_contains "$out" "Ghostty:" "off again leaves a current include alone, quietly"
run_cmd on
assert_file_not_contains "$GHOSTTY_WINDOW" "macos-titlebar-style" "on: the include leaves the main config's hidden title bar"
assert_contains "$out" "Ghostty: new windows hide the title bar again" "and on says so"
rm -f "$RUNNING"
not_installed
out=$(DOTFILES_DIR="$ROOT" /bin/bash -c 'source "$DOTFILES_DIR/scripts/aerospace.sh"; aerospace_ghostty_write')
assert_eq "$out" "written" "switched on but not installed: the include is rewritten"
assert_file_contains "$GHOSTTY_WINDOW" "^macos-titlebar-style = transparent$" "with the title bar, since nothing places the windows"
assert_file_contains "$ROOT/.config/ghostty/config" "^config-file = ?window.generated$" "Ghostty's config includes it"
assert_file_contains "$ROOT/.gitignore" "^.config/ghostty/window.generated$" "and git ignores it"
