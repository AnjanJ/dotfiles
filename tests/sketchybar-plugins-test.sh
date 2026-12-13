#!/usr/bin/env bash
# doc: Sketchybar plugins — the memory, battery, updates, front-app and aerospace plugins under `/bin/bash` 3.2 against fake `memory_pressure`, `sysctl`, `pmset`, `osascript`, `lsappinfo`, `aerospace` and `sketchybar`: memory colour from the kernel's pressure level, swap shown only under pressure, an unreadable level counted as normal; battery hidden on AC unless charging and without a battery, and each colour band's edges; updates hidden with nothing waiting, `↑ N` from the saved check, and the click notification; the focused app from the event's name, or from `lsappinfo` on the first paint; the workspace list without a leading space, focused one bracketed and kept when empty, and painted again after a screen change or a wake once AeroSpace has re-sorted the screens; sketchybarrc under `/bin/bash` 3.2 adds the workspace list only while AeroSpace is switched on and installed (a missing toggle script counts as on) and keeps the rest of the bar either way

# ============================================
# SKETCHYBAR PLUGINS TEST SUITE
# ============================================
# Runs the memory, battery, updates, front-app and aerospace plugins under
# /bin/bash 3.2 (the shebang sketchybar uses) against fake memory_pressure,
# sysctl, pmset, osascript, lsappinfo, aerospace and sketchybar, and checks the label, colour and visibility they paint at
# each threshold. The agent-usage plugin has its own suite.
# Usage: tests/run sketchybar-plugins   (or /opt/homebrew/bin/bash tests/sketchybar-plugins-test.sh)
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

PLUGINS="$ROOT/.config/sketchybar/plugins"

FAKEBIN="$HOME/fakebin"
mkdir -p "$FAKEBIN" "$HOME/.config/sketchybar"
export FAKE_SKETCHYBAR_LOG="$HOME/sketchybar.log"

# Distinct values per token, so a test can tell which one a plugin chose
# (the real Aura palette gives yellow and orange the same hex).
cat > "$HOME/.config/sketchybar/colors.sh" <<'C'
export WHITE=0xff000001
export RED=0xff000002
export YELLOW=0xff000003
export ORANGE=0xff000004
export GREEN=0xff000005
C

cat > "$FAKEBIN/sketchybar" <<'F'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$FAKE_SKETCHYBAR_LOG"
F
cat > "$FAKEBIN/memory_pressure" <<'F'
#!/usr/bin/env bash
echo "System-wide memory free percentage: ${FAKE_FREE_PCT}%"
F
cat > "$FAKEBIN/sysctl" <<'F'
#!/usr/bin/env bash
case "$*" in
    "-n kern.memorystatus_vm_pressure_level") echo "$FAKE_PRESSURE_LEVEL" ;;
    "-n vm.swapusage") echo "total = 9216.00M  used = ${FAKE_SWAP}  free = 1290.75M  (encrypted)" ;;
    *) exit 1 ;;
esac
F
cat > "$FAKEBIN/pmset" <<'F'
#!/usr/bin/env bash
echo "Now drawing from '${FAKE_SOURCE}'"
echo " -InternalBattery-0 (id=1)	${FAKE_BATT}%; ${FAKE_STATE}; 0:00 remaining present: true"
F
chmod +x "$FAKEBIN"/*
export PATH="$FAKEBIN:$PATH"
export NAME=item
# Exported once so the plain `VAR=x line=$(paint ...)` assignments below
# reach the fakes (an assignment-only command does not export).
export FAKE_FREE_PCT FAKE_SWAP FAKE_PRESSURE_LEVEL FAKE_SOURCE FAKE_BATT FAKE_STATE

# Runs a plugin and returns the last line it sent to sketchybar.
paint() {
    : > "$FAKE_SKETCHYBAR_LOG"
    /bin/bash "$PLUGINS/$1"
    tail -1 "$FAKE_SKETCHYBAR_LOG"
}

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║   Sketchybar Plugins Tests                                ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

section "Test 1: Memory colour follows the kernel's pressure level"
FAKE_FREE_PCT=60 FAKE_SWAP=7925.25M
FAKE_PRESSURE_LEVEL=1 line=$(paint memory.sh)
assert_contains "$line" "label=40% label.color=0xff000001" "normal pressure is white and hides swap, however much is allocated"
FAKE_PRESSURE_LEVEL=2 line=$(paint memory.sh)
assert_contains "$line" "label=40% ⇄7925M label.color=0xff000003" "warning is yellow and shows swap"
FAKE_PRESSURE_LEVEL=4 line=$(paint memory.sh)
assert_contains "$line" "label=40% ⇄7925M label.color=0xff000002" "critical is red and shows swap"
FAKE_SWAP=1.50G FAKE_PRESSURE_LEVEL=2 line=$(paint memory.sh)
assert_contains "$line" "label=40% ⇄1536M" "swap reported in G becomes MB"
FAKE_SWAP=0.00M FAKE_PRESSURE_LEVEL=2 line=$(paint memory.sh)
assert_contains "$line" "label=40% label.color=0xff000003" "no swap, no swap figure, even under pressure"
FAKE_SWAP=0.00M FAKE_PRESSURE_LEVEL="" line=$(paint memory.sh)
assert_contains "$line" "label=40% label.color=0xff000001" "an unreadable level counts as normal"
FAKE_FREE_PCT="" FAKE_PRESSURE_LEVEL=1 line=$(paint memory.sh)
assert_eq "$line" "" "no reading, nothing painted"
echo ""

section "Test 2: Battery shows only when on battery or charging"
# Nerd Font glyphs built from their UTF-8 bytes: U+F0E7 bolt, U+F240 full.
BOLT=$(printf '\xef\x83\xa7')
FULL=$(printf '\xef\x89\x80')
FAKE_SOURCE="AC Power" FAKE_BATT=100 FAKE_STATE=charged line=$(paint battery.sh)
assert_eq "$line" "--set item drawing=off" "charged on AC hides the item"
FAKE_SOURCE="AC Power" FAKE_BATT=80 FAKE_STATE="AC attached; not charging" line=$(paint battery.sh)
assert_eq "$line" "--set item drawing=off" "held by optimised charging on AC hides it too"
FAKE_SOURCE="AC Power" FAKE_BATT=87 FAKE_STATE=charging line=$(paint battery.sh)
assert_contains "$line" "drawing=on icon=$BOLT label=" "charging shows it, with the bolt"
assert_contains "$line" "label=87% label.color=0xff000005" "charging keeps the charge colour"
FAKE_SOURCE="AC Power" FAKE_BATT=99 FAKE_STATE="finishing charge" line=$(paint battery.sh)
assert_contains "$line" "drawing=on" "finishing charge counts as charging"
FAKE_SOURCE="Battery Power" FAKE_BATT=100 FAKE_STATE=discharging line=$(paint battery.sh)
assert_contains "$line" "drawing=on icon=$FULL label=100%" "on battery it shows, full icon"
FAKE_SOURCE="Battery Power" FAKE_BATT="" FAKE_STATE="" line=$(paint battery.sh)
assert_eq "$line" "--set item drawing=off" "no battery, no item"
echo ""

section "Test 3: Battery colour bands"
FAKE_SOURCE="Battery Power" FAKE_STATE=discharging
for case in 80:0xff000005:green 79:0xff000004:orange 51:0xff000004:orange 50:0xff000003:yellow 40:0xff000003:yellow 39:0xff000002:red 5:0xff000002:red; do
    pct=${case%%:*}; rest=${case#*:}; color=${rest%%:*}; name=${rest#*:}
    FAKE_BATT=$pct line=$(paint battery.sh)
    assert_contains "$line" "label=${pct}% label.color=$color" "${pct}% is $name"
done
echo ""

section "Test 4: Updates item reads the saved check"
export DOTFILES_STATE_DIR="$HOME/state"
export FAKE_OSASCRIPT_LOG="$HOME/osascript.log"
mkdir -p "$DOTFILES_STATE_DIR"
cat > "$FAKEBIN/osascript" <<'F'
#!/usr/bin/env bash
printf '%s|%s\n' "$*" "${DOTFILES_UPDATES_MSG:-}" >> "$FAKE_OSASCRIPT_LOG"
F
chmod +x "$FAKEBIN/osascript"
line=$(paint updates.sh)
assert_eq "$line" "--set item drawing=off" "no saved check, no item"
printf '# checked 2026-11-21 17:39:28\n' > "$DOTFILES_STATE_DIR/update-available"
line=$(paint updates.sh)
assert_eq "$line" "--set item drawing=off" "nothing waiting hides it"
printf '%s\n' "# checked 2026-11-21 17:39:28" \
    "repo: 3 commits behind origin/main (run: dotfiles update)" \
    "brew: 2 packages outdated (run: dotfiles update)" > "$DOTFILES_STATE_DIR/update-available"
line=$(paint updates.sh)
assert_contains "$line" "drawing=on label=↑ 2 label.color=0xff000003" "two kinds waiting shows ↑ 2 in yellow"
/bin/bash "$PLUGINS/updates.sh" notify
note=$(tail -1 "$FAKE_OSASCRIPT_LOG")
assert_contains "$note" 'with title "dotfiles updates"' "click posts a notification"
assert_contains "$note" "repo: 3 commits behind origin/main (run: dotfiles update) · brew: 2 packages outdated" "listing every waiting item"
assert_not_contains "$note" "tell app" "no application is targeted"
echo ""

section "Test 5: Focused app"
export FAKE_FRONT_APP="Ghostty"
cat > "$FAKEBIN/lsappinfo" <<'F'
#!/usr/bin/env bash
case "$1" in
    front) echo "ASN:0x0-0x1234:" ;;
    info) [[ -n "$FAKE_FRONT_APP" ]] && printf '"%s" ASN:0x0-0x1234: (in front) \n    bundleID=[ NULL ] \n' "$FAKE_FRONT_APP" ;;
esac
exit 0
F
chmod +x "$FAKEBIN/lsappinfo"
line=$(SENDER=front_app_switched INFO="Zed" paint front-app.sh)
assert_eq "$line" "--set item drawing=on label=Zed" "the focus event's name is painted"
line=$(SENDER=forced paint front-app.sh)
assert_eq "$line" "--set item drawing=on label=Ghostty" "the first paint asks lsappinfo"
line=$(SENDER=front_app_switched INFO="" paint front-app.sh)
assert_eq "$line" "--set item drawing=on label=Ghostty" "an event without a name falls back to lsappinfo"
line=$(FAKE_FRONT_APP="" SENDER=forced paint front-app.sh)
assert_eq "$line" "--set item drawing=off" "no name at all hides the item"
echo ""

section "Test 6: Workspace list"
export FAKE_FOCUS_FILE="$HOME/aerospace-focus" FAKE_SLEEP_LOG="$HOME/sleep.log"
# The focused workspace is 2 until a test writes another into FAKE_FOCUS_FILE.
cat > "$FAKEBIN/aerospace" <<'F'
#!/usr/bin/env bash
case "$*" in
    "list-workspaces --focused") cat "$FAKE_FOCUS_FILE" 2>/dev/null || echo 2 ;;
    "list-workspaces --monitor all --empty no") printf '1\n2\n13\n5\n' ;;
esac
F
# Records each wait; AeroSpace finishes re-sorting the screens during it, so
# focus is on FAKE_RESORTED_FOCUS afterwards.
cat > "$FAKEBIN/sleep" <<'F'
#!/usr/bin/env bash
printf '%s\n' "$1" >> "$FAKE_SLEEP_LOG"
if [[ -n "${FAKE_RESORTED_FOCUS:-}" ]]; then
    printf '%s\n' "$FAKE_RESORTED_FOCUS" > "$FAKE_FOCUS_FILE"
fi
F
chmod +x "$FAKEBIN/aerospace" "$FAKEBIN/sleep"
line=$(FOCUSED_WORKSPACE="" paint aerospace.sh)
assert_eq "$line" "--set item label=1 [2] 5 13" "no leading space, focused bracketed, version-sorted"
line=$(SENDER=aerospace_workspace_change FOCUSED_WORKSPACE=7 paint aerospace.sh)
assert_eq "$line" "--set item label=1 2 5 [7] 13" "an empty focused workspace is still listed"
assert_eq "$(wc -l < "$FAKE_SKETCHYBAR_LOG" | tr -d ' ')" "1" "a workspace change paints once"
assert_eq "$(cat "$FAKE_SLEEP_LOG" 2>/dev/null)" "" "a workspace change doesn't wait"

for event in display_change system_woke; do
    rm -f "$FAKE_FOCUS_FILE" "$FAKE_SLEEP_LOG"
    line=$(SENDER="$event" FOCUSED_WORKSPACE="" FAKE_RESORTED_FOCUS=5 paint aerospace.sh)
    assert_eq "$(head -1 "$FAKE_SKETCHYBAR_LOG")" "--set item label=1 [2] 5 13" "$event paints at once"
    assert_eq "$line" "--set item label=1 2 [5] 13" "$event paints again after AeroSpace re-sorts the screens"
    assert_eq "$(wc -l < "$FAKE_SKETCHYBAR_LOG" | tr -d ' ')" "3" "$event paints three times"
    assert_eq "$(tr '\n' ' ' < "$FAKE_SLEEP_LOG")" "1 2 " "$event waits 1 s, then 2 s more"
done
rm -f "$FAKE_FOCUS_FILE"

# Without these subscriptions the plugin never hears of a screen change.
subscribe=$(grep -e '--subscribe aerospace.workspaces ' "$ROOT/.config/sketchybar/sketchybarrc")
assert_contains "$subscribe" " display_change" "the workspace item hears a screen plugged in or unplugged"
assert_contains "$subscribe" " system_woke" "the workspace item hears a wake"

section "sketchybarrc: the workspace list follows AeroSpace"
# The whole config under /bin/bash 3.2 with a sketchybar that only logs,
# a toggle that reads $RC_HOME/aerospace-off, and `aerospace` on PATH only
# when the run asks for it.
RC_HOME="$TEST_TMP/rc-home"
RC_BIN="$TEST_TMP/rc-bin"
mkdir -p "$RC_HOME/bin" "$RC_BIN/with-aerospace"
cat > "$RC_BIN/sketchybar" <<'F'
#!/bin/bash
printf '%s\n' "$*" >> "$RC_LOG"
F
cat > "$RC_BIN/with-aerospace/aerospace" <<'F'
#!/bin/bash
exit 0
F
cat > "$RC_HOME/bin/dotfiles-toggle" <<'F'
#!/bin/bash
[[ "$1 $2" == "--enabled aerospace" && -e "$HOME/aerospace-off" ]] && exit 1
exit 0
F
chmod +x "$RC_BIN/sketchybar" "$RC_BIN/with-aerospace/aerospace" "$RC_HOME/bin/dotfiles-toggle"
export RC_LOG="$TEST_TMP/rc.log"
# load_rc [extra PATH dir] — sets rc and leaves the calls in $RC_LOG
load_rc() {
    : > "$RC_LOG"
    set +e
    HOME="$RC_HOME" PATH="${1:+$1:}$RC_BIN:/usr/bin:/bin" /bin/bash "$ROOT/.config/sketchybar/sketchybarrc" >/dev/null 2>&1
    rc=$?
    set -e
}
load_rc "$RC_BIN/with-aerospace"
assert_eq "$rc" "0" "sketchybarrc runs under /bin/bash 3.2"
assert_file_contains "$RC_LOG" "--add item aerospace.workspaces left" "AeroSpace on and installed: the workspace list is added"
assert_file_contains "$RC_LOG" "--add item front_app left" "and the rest of the bar"
touch "$RC_HOME/aerospace-off"
load_rc "$RC_BIN/with-aerospace"
assert_file_not_contains "$RC_LOG" "aerospace.workspaces" "AeroSpace switched off: no workspace list"
assert_file_contains "$RC_LOG" "--add item front_app left" "and the rest of the bar stays"
rm -f "$RC_HOME/aerospace-off"
load_rc ""
assert_file_not_contains "$RC_LOG" "aerospace.workspaces" "AeroSpace not installed: no workspace list"
rm -f "$RC_HOME/bin/dotfiles-toggle"
load_rc "$RC_BIN/with-aerospace"
assert_file_contains "$RC_LOG" "--add item aerospace.workspaces left" "a missing toggle script counts as on"
echo ""
