#!/usr/bin/env bash
# doc: AeroSpace — startup-apps.sh and follow-auth-prompts.sh under `/bin/bash` 3.2 against a fake `open` and `aerospace`: the session's apps are opened with `open -a`, Chrome in the profile named Claude with its directory looked up by name in Chrome's Local State (and without a profile when the name, the file or its JSON is missing), an app that is not installed does not stop the rest, and `dotfiles toggle startup-apps off` opens nothing; an open Touch ID / password prompt moves to the workspace switched to and is floated, other windows and a prompt already there are left alone, the workspace comes from the argument or `$AEROSPACE_FOCUSED_WORKSPACE`, and a missing workspace, a stopped AeroSpace or a failed move never errors; aerospace.toml runs it on every workspace change, puts workspaces 1-4 on the BenQ, gives every assigned workspace a 'main' fallback for when the BenQ is unplugged and keeps Chrome's app-wide rule below the launcher block

# ============================================
# AEROSPACE TEST SUITE
# ============================================
# Runs the AeroSpace helper scripts against a fake `aerospace` that serves a
# window list from a file and logs every other call, so no real window moves.
# Usage: tests/run aerospace   (or /opt/homebrew/bin/bash tests/aerospace-test.sh)
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

CONFIG="$ROOT/.config/aerospace/aerospace.toml"
FOLLOW="$ROOT/.config/aerospace/scripts/follow-auth-prompts.sh"

FAKEBIN="$HOME/fakebin"
mkdir -p "$FAKEBIN"
export FAKE_AEROSPACE_LOG="$HOME/aerospace.log"
export FAKE_WINDOWS="$HOME/windows.txt"

# list-windows prints $FAKE_WINDOWS (or fails with FAKE_LIST_FAIL set);
# every other call is logged. A move of window $FAKE_MOVE_FAIL_ID fails.
cat > "$FAKEBIN/aerospace" <<'F'
#!/usr/bin/env bash
case "$1" in
    list-windows)
        [[ -z "${FAKE_LIST_FAIL:-}" ]] || exit 1
        cat "$FAKE_WINDOWS"
        ;;
    *)
        printf '%s\n' "$*" >> "$FAKE_AEROSPACE_LOG"
        if [[ "$1" == "move-node-to-workspace" && " $* " == *" --window-id ${FAKE_MOVE_FAIL_ID:-none} "* ]]; then
            exit 1
        fi
        ;;
esac
F
chmod +x "$FAKEBIN/aerospace"
export PATH="$FAKEBIN:$PATH"

PROMPT="com.apple.LocalAuthentication.UIAgent"

# run_follow [args...]: run the script under /bin/bash 3.2 with a fresh log;
# sets rc.
run_follow() {
    : > "$FAKE_AEROSPACE_LOG"
    set +e
    /bin/bash "$FOLLOW" "$@" >/dev/null 2>&1
    rc=$?
    set -e
}

section "follow-auth-prompts.sh"

cat > "$FAKE_WINDOWS" <<EOF
59|1|dev.warp.Warp-Stable
148|6|io.ente.auth.mac
152|6|$PROMPT
EOF
run_follow 1
assert_eq "$rc" "0" "exits 0 after moving a prompt"
assert_file_contains "$FAKE_AEROSPACE_LOG" "^move-node-to-workspace --window-id 152 1$" "the prompt moves to the workspace switched to"
assert_file_contains "$FAKE_AEROSPACE_LOG" "^layout --window-id 152 floating$" "the moved prompt is floated"
assert_count "$FAKE_AEROSPACE_LOG" "." "2" "nothing else is touched (Ente Auth stays on 6, Warp is not moved)"

cat > "$FAKE_WINDOWS" <<EOF
59|1|dev.warp.Warp-Stable
152|1|$PROMPT
EOF
run_follow 1
assert_eq "$rc" "0" "exits 0 when the prompt is already there"
assert_count "$FAKE_AEROSPACE_LOG" "." "0" "a prompt already on the workspace is left alone"

cat > "$FAKE_WINDOWS" <<EOF
152|6|$PROMPT
160|3|$PROMPT
EOF
: > "$FAKE_AEROSPACE_LOG"
AEROSPACE_FOCUSED_WORKSPACE=4 /bin/bash "$FOLLOW" >/dev/null 2>&1
assert_file_contains "$FAKE_AEROSPACE_LOG" "^move-node-to-workspace --window-id 152 4$" "without an argument the workspace comes from AEROSPACE_FOCUSED_WORKSPACE"
assert_file_contains "$FAKE_AEROSPACE_LOG" "^move-node-to-workspace --window-id 160 4$" "every open prompt is moved"

run_follow
assert_eq "$rc" "0" "no workspace at all exits 0"
assert_count "$FAKE_AEROSPACE_LOG" "." "0" "no workspace at all touches nothing"

FAKE_LIST_FAIL=1 run_follow 2
assert_eq "$rc" "0" "a stopped AeroSpace (list-windows fails) exits 0"
assert_count "$FAKE_AEROSPACE_LOG" "." "0" "a stopped AeroSpace touches nothing"

FAKE_MOVE_FAIL_ID=152 run_follow 2
assert_eq "$rc" "0" "a failed move exits 0"
assert_file_not_contains "$FAKE_AEROSPACE_LOG" "^layout --window-id 152" "a prompt that failed to move is not re-laid out"
assert_file_contains "$FAKE_AEROSPACE_LOG" "^move-node-to-workspace --window-id 160 2$" "a failed move does not stop the next prompt"

section "startup-apps.sh"

STARTUP="$ROOT/.config/aerospace/scripts/startup-apps.sh"
export FAKE_OPEN_LOG="$HOME/open.log"

# `open` logs each argument in brackets, so an argument holding a space (an
# app name, a profile directory) is told apart from two arguments. Opening
# $FAKE_OPEN_MISSING fails, as `open -a` does for an app that is not
# installed.
cat > "$FAKEBIN/open" <<'F'
#!/usr/bin/env bash
printf '[%s]' "$@" >> "$FAKE_OPEN_LOG"
printf '\n' >> "$FAKE_OPEN_LOG"
[[ "${2:-}" != "${FAKE_OPEN_MISSING:-}" ]]
F
chmod +x "$FAKEBIN/open"

# The script asks ~/bin/dotfiles-toggle; in a fresh HOME every flag is on.
mkdir -p "$HOME/bin"
ln -s "$ROOT/bin/dotfiles-toggle" "$HOME/bin/dotfiles-toggle"

# run_startup: run the script under /bin/bash 3.2 without its waits and with
# fresh logs; sets rc and out.
run_startup() {
    : > "$FAKE_OPEN_LOG"
    : > "$FAKE_AEROSPACE_LOG"
    set +e
    out=$(AEROSPACE_STARTUP_DELAY=0 AEROSPACE_STARTUP_STAGGER=0 /bin/bash "$STARTUP" 2>&1)
    rc=$?
    set -e
}

# Chrome's Local State maps profile directory to name. "Claude Sandbox"
# comes first so that a prefix match would pick the wrong directory.
CHROME_DATA="$HOME/Library/Application Support/Google/Chrome"
mkdir -p "$CHROME_DATA"
cat > "$CHROME_DATA/Local State" <<'EOF'
{"profile":{"info_cache":{
  "Default":{"name":"Personal"},
  "Profile 2":{"name":"Claude Sandbox"},
  "Profile 3":{"name":"Claude"}}}}
EOF
PLAIN_CHROME='^\[-a\]\[Google Chrome\]$'

run_startup
assert_eq "$rc" "0" "exits 0 after launching the session"
assert_file_contains "$FAKE_OPEN_LOG" '^\[-a\]\[Google Chrome\]\[--args\]\[--profile-directory=Profile 3\]$' "Chrome starts in the profile named Claude: its directory is found by name and passed as one argument"
assert_count "$FAKE_OPEN_LOG" "Google Chrome" "1" "Chrome is opened once"
with_arguments=$(/usr/bin/grep -vc '^\[-a\]\[[^]]*\]$' "$FAKE_OPEN_LOG" || true)
assert_eq "$with_arguments" "1" "every other app is opened with -a and its name alone"
assert_contains "$out" "launched: Google Chrome (--args --profile-directory=Profile 3)" "the output names the profile directory used"
assert_file_contains "$FAKE_AEROSPACE_LOG" "^workspace 1$" "the session ends on workspace 1"

AEROSPACE_STARTUP_CHROME_PROFILE="Claude Sandbox" run_startup
assert_file_contains "$FAKE_OPEN_LOG" '\[--profile-directory=Profile 2\]$' "AEROSPACE_STARTUP_CHROME_PROFILE picks another profile by name"

AEROSPACE_STARTUP_CHROME_PROFILE="Nobody" run_startup
assert_file_contains "$FAKE_OPEN_LOG" "$PLAIN_CHROME" "a profile name Chrome does not have opens Chrome without a profile"
assert_contains "$out" "Chrome has no profile named 'Nobody'" "and says which name was not found"

echo "not json" > "$CHROME_DATA/Local State"
run_startup
assert_eq "$rc" "0" "an unreadable Local State exits 0"
assert_file_contains "$FAKE_OPEN_LOG" "$PLAIN_CHROME" "an unreadable Local State opens Chrome without a profile"

rm -rf "$CHROME_DATA"
run_startup
assert_file_contains "$FAKE_OPEN_LOG" "$PLAIN_CHROME" "a Mac where Chrome has never run opens Chrome without a profile"

FAKE_OPEN_MISSING="Warp" run_startup
assert_eq "$rc" "0" "an app that is not installed exits 0"
assert_contains "$out" "skipped (not found): Warp" "an app that is not installed is reported"
assert_file_contains "$FAKE_OPEN_LOG" "$PLAIN_CHROME" "and the apps after it are still opened"

"$HOME/bin/dotfiles-toggle" startup-apps off >/dev/null
run_startup
assert_eq "$rc" "0" "toggled off exits 0"
assert_count "$FAKE_OPEN_LOG" "." "0" "toggled off opens nothing"
assert_count "$FAKE_AEROSPACE_LOG" "." "0" "toggled off does not switch workspace"
"$HOME/bin/dotfiles-toggle" startup-apps on >/dev/null

section "aerospace.toml"

hook=$(sed -n '/^exec-on-workspace-change/,/^]/p' "$CONFIG")
assert_contains "$hook" "~/.config/aerospace/scripts/follow-auth-prompts.sh" "exec-on-workspace-change runs follow-auth-prompts.sh"
assert_contains "$hook" "sketchybar --trigger aerospace_workspace_change" "exec-on-workspace-change still notifies sketchybar"
assert_succeeds "follow-auth-prompts.sh is executable" test -x "$FOLLOW"

# The BenQ is not always connected. A workspace whose patterns all miss has
# no screen to go to, so every assignment must end with 'main' (the laptop
# screen when the BenQ is unplugged).
assign=$(sed -n '/^\[workspace-to-monitor-force-assignment\]/,/^\[/p' "$CONFIG" | /usr/bin/grep -E '^[[:space:]]*[0-9]+[[:space:]]*=' || true)
assert_contains "$assign" "1 = ['benq', 'main']" "workspace 1 lives on the BenQ, else the main display"
assert_contains "$assign" "4 = ['benq', 'main']" "workspace 4 lives on the BenQ, else the main display"
no_fallback=$(printf '%s\n' "$assign" | /usr/bin/grep -vE "'main'\][[:space:]]*$" || true)
assert_eq "$no_fallback" "" "every assigned workspace falls back to 'main' when its screen is unplugged"
assert_not_contains "$assign" "5 = " "workspace 5 is unassigned, so ctrl-alt-tab can still move it"

# AeroSpace runs only the first matching [[on-window-detected]] rule, and a
# web app launcher is a Chrome window with a title rule of its own between
# the markers. The rule that claims every Chrome window has to come after
# them, wherever Chrome's home workspace is moved to.
below_launchers=$(sed -n '/^# DOTFILES_LAUNCHERS_END/,$p' "$CONFIG")
chrome_rules=$(/usr/bin/grep -c "^if.app-id = 'com.google.Chrome'" <<< "$below_launchers" || true)
assert_eq "$chrome_rules" "1" "Chrome's app-wide rule sits below the launcher block, so a web app's own rule matches first"
