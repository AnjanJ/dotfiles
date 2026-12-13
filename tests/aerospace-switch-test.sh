#!/usr/bin/env bash
# doc: AeroSpace switch — the com.dotfiles.aerospace login agent (written by the library with its label, this checkout's `dotfiles-aerospace-login` and a run at login in the GUI session only, left alone when current, rewritten for a moved checkout, written by the migration, which marks a running AeroSpace for a config reload and an idle one for nothing) and `dotfiles-aerospace-login` under `/bin/bash` 3.2 against a fake `open` and `pgrep`: AeroSpace is opened at login only while the `aerospace` flag is on, the app is installed and it is not running yet, and the log says why when it is not; aerospace.toml leaves start-at-login off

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
# $RUNNING exists; `open` of the app creates it, as a launch would.
STUB="$TEST_TMP/stub"
mkdir -p "$STUB"
cat > "$STUB/pgrep" <<'F'
#!/bin/bash
echo "pgrep $*" >> "$CALLS"
[[ "${*: -1}" == "AeroSpace" && -e "$RUNNING" ]]
F
cat > "$STUB/open" <<'F'
#!/bin/bash
echo "open $*" >> "$CALLS"
[[ -n "${FAKE_OPEN_FAIL:-}" ]] && exit 1
touch "$RUNNING"
F
chmod +x "$STUB/pgrep" "$STUB/open"
SANDBOX_PATH="$STUB:/usr/bin:/bin:/usr/sbin:/sbin"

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
