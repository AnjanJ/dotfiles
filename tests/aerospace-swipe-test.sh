#!/usr/bin/env bash
# doc: AeroSpace swipe — `scripts/aerospace-swipe.sh` under /bin/bash 3.2 with git, make, launchctl and pgrep stubbed: the pinned commit fetched and checked before it is built, the app and its LaunchAgent installed once and left alone after, a stopped agent or an edited plist put back, a new pin rebuilt, a failed fetch, wrong commit, failed build or refused load reported without failing the caller, nothing done without AeroSpace or with DOTFILES_NO_AEROSPACE_SWIPE, the toggle off removing it all, every `status` answer, the tracked config (four fingers, only keys the tool reads) linked into place, and install, update and sync running it without failing on it
# ============================================
# AEROSPACE SWIPE TEST SUITE
# ============================================
# The script fetches and builds a tool and loads a LaunchAgent, so every
# outside command it uses is a stub that logs its arguments; the toggles,
# LaunchAgents folder and install folder are all in the sandbox HOME.
# Usage: tests/run aerospace-swipe
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

SCRIPT="$ROOT/scripts/aerospace-swipe.sh"
PIN=$(/usr/bin/sed -n 's/^ASWIPE_COMMIT="\([0-9a-f]*\)"$/\1/p' "$SCRIPT")
STUB="$TEST_TMP/stub"
AERO="$TEST_TMP/aero"
CALLS="$TEST_TMP/calls.log"
LOADED="$TEST_TMP/loaded"
STATE="$TEST_TMP/state"
AGENTS="$HOME/Library/LaunchAgents"
APPDIR="$HOME/.local/share/dotfiles/aerospace-swipe"
BIN="$APPDIR/AerospaceSwipe.app/Contents/MacOS/AerospaceSwipe"
PLIST="$AGENTS/com.dotfiles.aerospace-swipe.plist"
mkdir -p "$STUB" "$AERO" "$STATE"

cat > "$STUB/git" <<EOF
#!/bin/bash
echo "git \$*" >> "$CALLS"
dir=.
[[ "\$1" == -C ]] && { dir="\$2"; shift 2; }
case "\$1" in
    init) mkdir -p "\$dir/.git" ;;
    fetch) [[ -n "\${GIT_FETCH_FAIL:-}" ]] && { echo "fatal: unable to access" >&2; exit 128; }
           for a in "\$@"; do last="\$a"; done; echo "\$last" > "\$dir/.git/fetched" ;;
    checkout) : ;;
    rev-parse) echo "\${GIT_HEAD:-\$(cat "\$dir/.git/fetched")}" ;;
esac
EOF
cat > "$STUB/make" <<EOF
#!/bin/bash
echo "make \$*" >> "$CALLS"
[[ -n "\${MAKE_FAIL:-}" ]] && { echo "src/main.m:1: error" >&2; exit 2; }
dir="\$2"
mkdir -p "\$dir/AerospaceSwipe.app/Contents/MacOS"
printf '#!/bin/bash\n' > "\$dir/AerospaceSwipe.app/Contents/MacOS/AerospaceSwipe"
chmod +x "\$dir/AerospaceSwipe.app/Contents/MacOS/AerospaceSwipe"
EOF
cat > "$STUB/launchctl" <<EOF
#!/bin/bash
echo "launchctl \$*" >> "$CALLS"
case "\$1" in
    print) [[ -f "$LOADED" ]] ;;
    bootstrap) [[ -n "\${BOOTSTRAP_FAIL:-}" ]] && exit 5; touch "$LOADED" ;;
    bootout) [[ -f "$LOADED" ]] || exit 3; rm -f "$LOADED" ;;
esac
EOF
cat > "$STUB/pgrep" <<EOF
#!/bin/bash
[[ -n "\${RUNNING:-}" ]]
EOF
printf '#!/bin/bash\nexit 0\n' > "$STUB/clang"
printf '#!/bin/bash\nexit 0\n' > "$STUB/codesign"
printf '#!/bin/bash\nexit 0\n' > "$AERO/aerospace"
chmod +x "$STUB"/* "$AERO/aerospace"

# Homebrew's bin stays off PATH so the real aerospace is never found; the
# stubs come first, ahead of Xcode's git, make and clang in /usr/bin.
swipe() {
    PATH="$STUB:$AERO:/usr/bin:/bin:/usr/sbin:/sbin" DOTFILES_DIR="$ROOT" DOTFILES_STATE_DIR="$STATE" \
        DOTFILES_LAUNCH_AGENTS_DIR="$AGENTS" /bin/bash "$SCRIPT" "$@" 2>&1
}
sync_swipe() { ( unset DOTFILES_NO_AEROSPACE_SWIPE; swipe sync ); }
status() { ( unset DOTFILES_NO_AEROSPACE_SWIPE; swipe status ); }
reset() { rm -rf "$APPDIR" "$AGENTS" "$LOADED" "$STATE/toggles"; : > "$CALLS"; }

section "Test 1: Pin and usage"
assert_matches "$PIN" '^[0-9a-f]\{40\}$' "the pinned commit is a full SHA"
set +e; out=$(swipe); rc=$?; set -e
assert_eq "$rc" 1 "no subcommand exits 1"
assert_contains "$out" "Usage: aerospace-swipe.sh sync | status" "and prints the usage"
echo ""

section "Test 2: Nothing done when it shouldn't be"
reset
out=$(swipe sync)
assert_eq "$out" "" "DOTFILES_NO_AEROSPACE_SWIPE (set for every suite) skips it"
assert_eq "$(cat "$CALLS")" "" "without a single command run"
mv "$AERO/aerospace" "$AERO/aerospace.off"
out=$(sync_swipe)
assert_eq "$out" "" "a machine without AeroSpace gets nothing"
assert_file_not_contains "$CALLS" "^git " "and nothing is fetched"
assert_eq "$(status)" "no-aerospace" "status says AeroSpace is missing"
mv "$AERO/aerospace.off" "$AERO/aerospace"
echo ""

section "Test 3: First sync builds the pinned commit and loads the agent"
reset
assert_eq "$(status)" "missing" "status before the first sync: missing"
out=$(sync_swipe)
assert_file_contains "$CALLS" "^git -C .* fetch -q --depth 1 https://github.com/acsandmann/aerospace-swipe.git $PIN$" "the pinned commit is fetched from the upstream repo"
assert_file_contains "$CALLS" "^make -C .* bundle$" "and built with the makefile's bundle target"
assert_file_exists "$BIN" "the app is installed under ~/.local/share/dotfiles/aerospace-swipe"
assert_eq "$(cat "$APPDIR/commit")" "$PIN" "with the commit it was built from"
assert_file_exists "$PLIST" "a LaunchAgent is written"
assert_file_contains "$PLIST" "<string>$BIN</string>" "that runs the installed app"
assert_file_contains "$PLIST" "<string>$STATE/aerospace-swipe.log</string>" "and logs to the state folder"
assert_file_contains "$PLIST" "/opt/homebrew/bin:" "with Homebrew's bin on its PATH for the aerospace fallback"
assert_file_contains "$CALLS" "^launchctl bootstrap gui/$(id -u) $PLIST$" "the agent is loaded"
assert_contains "$out" "installed: swipe four fingers left or right" "the install is reported"
assert_contains "$out" "Accessibility" "with the permission macOS will ask for"
assert_eq "$(find "$TMPDIR" -maxdepth 1 -name 'aerospace-swipe.*' | wc -l | tr -d ' ')" 0 "the scratch build folder is removed"
/usr/bin/plutil -lint "$PLIST" >/dev/null || fail "the LaunchAgent is a valid plist"
pass "the LaunchAgent is a valid plist"
echo ""

section "Test 4: Later syncs leave it alone, or put it back"
: > "$CALLS"
out=$(sync_swipe)
assert_eq "$out" "" "a second sync says nothing"
assert_file_not_contains "$CALLS" "^git " "fetches nothing"
assert_file_not_contains "$CALLS" "^make " "builds nothing"
assert_file_not_contains "$CALLS" "^launchctl bootstrap" "and leaves the loaded agent alone"
assert_file_not_contains "$CALLS" "^launchctl bootout" "without stopping it"
assert_eq "$(status)" "stopped ${PIN:0:7}" "status with the agent loaded but the app not running: stopped"
assert_eq "$(RUNNING=1 status)" "running ${PIN:0:7}" "and running when it is"
echo "Waiting for accessibility permission..." > "$STATE/aerospace-swipe.log"
assert_eq "$(RUNNING=1 status)" "waiting ${PIN:0:7}" "waiting while it waits for Accessibility"
echo "Accessibility permission granted. Continuing app initialization..." >> "$STATE/aerospace-swipe.log"
assert_eq "$(RUNNING=1 status)" "running ${PIN:0:7}" "running once it is granted"

rm -f "$LOADED"; : > "$CALLS"
out=$(sync_swipe)
assert_file_contains "$CALLS" "^launchctl bootstrap " "an agent that was stopped is loaded again"
assert_file_not_contains "$CALLS" "^make " "without a rebuild"
assert_eq "$out" "" "quietly"

echo "<plist>old</plist>" > "$PLIST"; : > "$CALLS"
sync_swipe >/dev/null
assert_file_contains "$PLIST" "<string>$BIN</string>" "an edited plist is written again"
assert_eq "$(/usr/bin/grep -cE '^launchctl (bootout|bootstrap) ' "$CALLS")" 2 "and the agent reloaded from it"
echo ""

section "Test 5: A new pin is built and replaces the old build"
echo "0000000000000000000000000000000000000000" > "$APPDIR/commit"
assert_eq "$(status)" "stale 0000000 ${PIN:0:7}" "status with an older build: stale, with both commits"
: > "$CALLS"
out=$(sync_swipe)
assert_file_contains "$CALLS" "^make -C .* bundle$" "the pinned commit is built"
assert_eq "$(/usr/bin/grep -nE '^(launchctl bootout|make )' "$CALLS" | cut -d: -f2 | cut -d' ' -f1-2 | tr '\n' ',')" "make -C,launchctl bootout," "the old agent is stopped after the build, before the app is replaced"
assert_eq "$(cat "$APPDIR/commit")" "$PIN" "the new build is recorded"
assert_contains "$out" "moved to ${PIN:0:7}" "the move is reported"
assert_contains "$out" "Accessibility" "with the note that macOS asks again"
echo ""

section "Test 6: Failures are reported and never fail the caller"
for case in GIT_FETCH_FAIL GIT_HEAD MAKE_FAIL; do
    reset
    case "$case" in
        GIT_FETCH_FAIL) want="could not fetch" ;;
        GIT_HEAD) want="not the pinned ${PIN:0:7}; not building it" ;;
        MAKE_FAIL) want="build failed (log: $STATE/aerospace-swipe-build.log)" ;;
    esac
    val=1
    [[ "$case" == GIT_HEAD ]] && val="1111111111111111111111111111111111111111"
    set +e; out=$( ( unset DOTFILES_NO_AEROSPACE_SWIPE; export "$case=$val"; swipe sync ) ); rc=$?; set -e
    assert_eq "$rc" 0 "$case: the run still exits 0"
    assert_contains "$out" "$want" "$case: says what went wrong"
    assert_file_not_exists "$BIN" "$case: installs nothing"
    assert_file_not_exists "$PLIST" "$case: and loads no agent"
    assert_eq "$(find "$TMPDIR" -maxdepth 1 -name 'aerospace-swipe.*' | wc -l | tr -d ' ')" 0 "$case: and leaves no scratch folder"
    if [[ "$case" == GIT_HEAD ]]; then
        assert_file_not_contains "$CALLS" "^make " "a fetched commit that isn't the pin is never built"
    fi
done

reset
set +e; out=$( ( unset DOTFILES_NO_AEROSPACE_SWIPE; export BOOTSTRAP_FAIL=1; swipe sync ) ); rc=$?; set -e
assert_eq "$rc" 0 "a load launchd refuses still exits 0"
assert_contains "$out" "launchd would not load $PLIST" "and is reported"
assert_not_contains "$out" "installed:" "without claiming the install worked"
echo ""

section "Test 7: The toggle off removes it"
reset
sync_swipe >/dev/null
mkdir -p "$STATE/toggles" && touch "$STATE/toggles/aerospace-swipe.off"
assert_eq "$(status)" "off" "status with the toggle off: off"
: > "$CALLS"
out=$(sync_swipe)
assert_file_contains "$CALLS" "^launchctl bootout gui/$(id -u)/com.dotfiles.aerospace-swipe$" "the agent is stopped"
assert_file_not_exists "$PLIST" "its plist removed"
assert_dir_not_exists "$APPDIR" "and the app"
assert_contains "$out" "toggled off, stopped and removed" "which is reported"
out=$(sync_swipe)
assert_eq "$out" "" "the next sync finds nothing to remove and says nothing"
echo ""

section "Test 8: The tracked config"
CONFIG="$ROOT/.config/aerospace-swipe/config.json"
assert_eq "$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["fingers"])' "$CONFIG")" 4 "four fingers: three-finger drag keeps three"
# The keys src/config.h reads; anything else would be ignored silently.
unknown=$(python3 -c '
import json, sys
known = {"natural_swipe", "wrap_around", "haptic", "skip_empty", "fingers", "swipe_tolerance", "distance_pct", "velocity_pct", "settle_factor"}
print(" ".join(sorted(set(json.load(open(sys.argv[1]))) - known)))' "$CONFIG")
assert_eq "$unknown" "" "every key in it is one the tool reads"
# shellcheck disable=SC2016  # $HOME is literal text in the map
assert_file_contains "$ROOT/scripts/symlink-map.sh" '^    ".config/aerospace-swipe:\$HOME/.config/aerospace-swipe"$' "it is linked to ~/.config/aerospace-swipe, where the tool looks"
echo ""

section "Test 9: Install, update and sync run it"
for f in install.sh update.sh bin/dotfiles-sync; do
    # shellcheck disable=SC2016  # the call is literal text in each file
    assert_file_contains "$ROOT/$f" 'bash "$DOTFILES_DIR/scripts/aerospace-swipe.sh" sync || true' "$f runs it and never fails on it"
done
echo ""
