#!/usr/bin/env bash
# doc: Theme backgrounds — generated palette gradient, candidate order and cycling (theme images, the user's folder for the theme, the user's folder shared by every theme, the gradient), `dotfiles theme bg` verbs, `set --screen` by number or name with desktoppr only and `screens`, desktoppr/osascript setters, the toggle, set-on-switch-only from apply-theme

# ============================================
# THEME BACKGROUND TEST SUITE
# ============================================
# scripts/theme-background.sh and bin/dotfiles-theme-bg: the generated
# palette gradient, candidate order (theme dir, user dir, generated),
# next/set/current/list, the desktoppr and osascript setters, the
# background toggle, and the apply-theme integration (set on a theme
# change only). desktoppr/osascript are stubs that log their arguments.
#
# Usage: tests/run theme-bg   (or /opt/homebrew/bin/bash tests/theme-bg-test.sh)
# ============================================

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command sips

MOCK="$TEST_TMP/dotfiles"
mkdir -p "$MOCK/scripts" "$MOCK/bin"
cp -R "$ROOT/themes" "$MOCK/themes"
for f in theme-utils.sh theme-render.sh theme-background.sh apply-theme.sh _helpers.sh; do
    cp "$ROOT/scripts/$f" "$MOCK/scripts/"
done
cp "$ROOT/bin/dotfiles-theme-bg" "$ROOT/bin/dotfiles-toggle" "$ROOT/bin/dotfiles-hook" "$MOCK/bin/"
mkdir -p "$MOCK/.config/ghostty" "$MOCK/.config/zellij" "$MOCK/.config/sketchybar" "$MOCK/.config/borders"
export DOTFILES_DIR="$MOCK"
export DOTFILES_STATE_DIR="$HOME/.local/state/dotfiles"
STATE="$DOTFILES_STATE_DIR/current"
LINK="$STATE/background"
USER_BG="$HOME/.config/dotfiles/backgrounds"

STUB="$TEST_TMP/stub"
LOG="$TEST_TMP/setter.log"
mkdir -p "$STUB"
: > "$LOG"
# desktoppr with arguments sets a picture (logged); without any it prints
# what each screen shows, one path per line, here from $SHOWN.
SHOWN="$TEST_TMP/shown.txt"
: > "$SHOWN"
make_desktoppr() {
    printf '#!/bin/bash\nif [[ $# -eq 0 ]]; then cat "%s"; else echo "desktoppr $*" >> "%s"; fi\n' "$SHOWN" "$LOG" > "$STUB/desktoppr"
    chmod +x "$STUB/desktoppr"
}
make_desktoppr
printf '#!/bin/bash\necho "osascript $*" >> "%s"\n' "$LOG" > "$STUB/osascript"
# AeroSpace names the screens: the laptop is the first in AppKit's order
# (id 1) though AeroSpace lists the BenQ first. FAKE_NO_AEROSPACE: not running.
cat > "$STUB/aerospace" <<'F'
#!/bin/bash
[[ -z "${FAKE_NO_AEROSPACE:-}" ]] || exit 1
[[ "$1" == "list-monitors" ]] && printf '2|BenQ GW3290QT\n1|Built-in Retina Display\n'
F
chmod +x "$STUB/osascript" "$STUB/aerospace"
export PATH="$STUB:$PATH"
unset DOTFILES_NO_BACKGROUND
export DOTFILES_NO_APPEARANCE=1   # not under test here
export DOTFILES_NO_OPEN=1

BG="$MOCK/bin/dotfiles-theme-bg"
# The command resolves its own location with readlink -f, so paths under
# the mock repo come back canonical (/private/var on macOS).
MOCK_REAL="$(cd "$MOCK" && pwd -P)"
echo "tokyo-night" > "$HOME/.dotfiles-theme"

# A rendered theme, as `dotfiles theme` leaves it (no background yet)
mkdir -p "$STATE/theme"
cp "$ROOT/themes/tokyo-night/colors.toml" "$STATE/theme/colors.toml"
echo "tokyo-night" > "$STATE/theme.name"

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║   Theme Background Tests                                  ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

section "Test 1: A background is generated from the palette"
set +e; out=$("$BG" list 2>&1); rc=$?; set -e
assert_eq "$rc" "1" "list fails before anything exists"
assert_contains "$out" "No background found" "says so"
set +e; out=$("$BG" generate 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "generate exits 0"
assert_file_exists "$STATE/theme/background.png" "background.png written"
assert_contains "$(file -b "$STATE/theme/background.png")" "PNG image data, 2560 x 1600" "2560x1600 PNG"
assert_file_not_exists "$STATE/theme/background.tga" "TGA intermediate removed"
echo ""

section "Test 2: next sets the only candidate and records the link"
set +e; out=$("$BG" next 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "next exits 0"
assert_eq "$(readlink "$LINK")" "$STATE/theme/background.png" "link points at the generated background"
assert_file_contains "$LOG" "^desktoppr $STATE/theme/background.png$" "desktoppr called with the image"
assert_eq "$("$BG" current)" "$STATE/theme/background.png" "current prints it"
assert_contains "$("$BG" list)" "* $STATE/theme/background.png" "list marks it current"
echo ""

section "Test 3: Cycling order: theme dir, user dir, shared dir, generated, wrap"
mkdir -p "$MOCK/themes/tokyo-night/backgrounds" "$USER_BG/tokyo-night" "$USER_BG/catppuccin"
cp "$STATE/theme/background.png" "$MOCK/themes/tokyo-night/backgrounds/1-tracked.png"
cp "$STATE/theme/background.png" "$USER_BG/tokyo-night/mine.jpg"
cp "$STATE/theme/background.png" "$USER_BG/every theme.png"
cp "$STATE/theme/background.png" "$USER_BG/catppuccin/other-theme.png"
echo "not an image" > "$USER_BG/tokyo-night/notes.txt"
echo "not an image" > "$USER_BG/readme.md"
"$BG" next >/dev/null
assert_eq "$(readlink "$LINK")" "$MOCK_REAL/themes/tokyo-night/backgrounds/1-tracked.png" "after the generated one it wraps to the tracked image"
"$BG" next >/dev/null
assert_eq "$(readlink "$LINK")" "$USER_BG/tokyo-night/mine.jpg" "then the user's image for the theme"
"$BG" next >/dev/null
assert_eq "$(readlink "$LINK")" "$USER_BG/every theme.png" "then the user's image for every theme (a name with a space)"
"$BG" next >/dev/null
assert_eq "$(readlink "$LINK")" "$STATE/theme/background.png" "then the generated one again"
listed=$("$BG" list)
assert_not_contains "$listed" "notes.txt" "non-image files are ignored"
assert_not_contains "$listed" "readme.md" "in the shared folder too"
assert_not_contains "$listed" "other-theme.png" "another theme's folder is not a candidate"
echo "catppuccin" > "$HOME/.dotfiles-theme"
listed=$("$BG" list)
assert_contains "$listed" "$USER_BG/every theme.png" "the shared image is a candidate for another theme"
assert_contains "$listed" "$USER_BG/catppuccin/other-theme.png" "next to that theme's own"
assert_not_contains "$listed" "mine.jpg" "and not the first theme's"
echo "tokyo-night" > "$HOME/.dotfiles-theme"
# The tests below walk the theme's own candidates; take the shared ones away.
rm -rf "$USER_BG/catppuccin" "$USER_BG/every theme.png" "$USER_BG/readme.md"
echo ""

section "Test 4: set takes any file; the toggle keeps the desktop alone"
: > "$LOG"
set +e; out=$("$BG" set "$TEST_TMP/missing.png" 2>&1); rc=$?; set -e
assert_eq "$rc" "1" "set refuses a missing file"
"$BG" set "$USER_BG/tokyo-night/mine.jpg" >/dev/null
assert_eq "$(readlink "$LINK")" "$USER_BG/tokyo-night/mine.jpg" "set records the file"
assert_file_contains "$LOG" "^desktoppr $USER_BG/tokyo-night/mine.jpg$" "set applies it"
: > "$LOG"
bash "$MOCK/bin/dotfiles-toggle" background off >/dev/null
"$BG" next >/dev/null
assert_eq "$(cat "$LOG")" "" "toggled off: setter not called"
assert_eq "$(readlink "$LINK")" "$STATE/theme/background.png" "toggled off: link still advances"
bash "$MOCK/bin/dotfiles-toggle" background on >/dev/null
: > "$LOG"
DOTFILES_NO_BACKGROUND=1 "$BG" next >/dev/null
assert_eq "$(cat "$LOG")" "" "DOTFILES_NO_BACKGROUND: setter not called"
echo ""

section "Test 5: osascript fallback without desktoppr"
: > "$LOG"
rm "$STUB/desktoppr"
hash -r
PATH="$STUB:/usr/bin:/bin" "$BG" next >/dev/null
assert_file_contains "$LOG" "tell every desktop to set picture to POSIX file" "System Events asked to set the picture"
assert_file_contains "$LOG" "mine.jpg" "with the chosen image"
make_desktoppr
hash -r
echo ""

section "Test 6: dir creates the user folder for the theme"
assert_eq "$("$BG" dir)" "$USER_BG/tokyo-night" "prints the folder"
echo "catppuccin" > "$HOME/.dotfiles-theme"
"$BG" dir >/dev/null
assert_dir_exists "$USER_BG/catppuccin" "creates it for the active theme"
echo "tokyo-night" > "$HOME/.dotfiles-theme"
assert_eq "$("$BG" dir --shared)" "$USER_BG" "dir --shared prints the folder every theme uses"
set +e; "$BG" dir --elsewhere >/dev/null 2>&1; rc=$?; set -e
assert_eq "$rc" "1" "dir refuses an option it does not know"
echo ""

section "Test 7: One screen (--screen) and the screens list"
MINE="$USER_BG/tokyo-night/mine.jpg"
recorded=$(readlink "$LINK")
: > "$LOG"
set +e; out=$("$BG" set "$MINE" --screen benq 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "set --screen exits 0"
assert_file_contains "$LOG" "^desktoppr 1 $MINE$" "a screen named by part of its name gets its place in AppKit's order, not AeroSpace's"
assert_count "$LOG" "." "1" "only that screen is set"
assert_eq "$(readlink "$LINK")" "$recorded" "the recorded choice for every screen is left alone"
assert_contains "$out" "screen 1 (BenQ GW3290QT)" "the output names the screen"
: > "$LOG"
(cd "$USER_BG/tokyo-night" && "$BG" set --screen BUILT mine.jpg >/dev/null)
assert_file_contains "$LOG" "^desktoppr 0 $MINE$" "the name is matched in any case, --screen may come first, and a relative path is made absolute"
: > "$LOG"
"$BG" set "$MINE" --screen 1 >/dev/null
assert_file_contains "$LOG" "^desktoppr 1 $MINE$" "a number is used as it is"
: > "$LOG"
for bad in tv b 7; do
    set +e; out=$("$BG" set "$MINE" --screen "$bad" 2>&1); rc=$?; set -e
    assert_eq "$rc" "1" "--screen $bad (no such screen, or more than one) exits 1"
    assert_contains "$out" "Built-in Retina Display" "--screen $bad lists the connected screens"
done
set +e; "$BG" set "$MINE" --screen >/dev/null 2>&1; rc=$?; set -e
assert_eq "$rc" "1" "--screen without a value exits 1"
assert_count "$LOG" "." "0" "none of those touched the desktop"
set +e; out=$(FAKE_NO_AEROSPACE=1 "$BG" set "$MINE" --screen benq 2>&1); rc=$?; set -e
assert_eq "$rc" "1" "without AeroSpace a screen cannot be named"
assert_contains "$out" "give a number instead" "and the message says to use a number"
FAKE_NO_AEROSPACE=1 "$BG" set "$MINE" --screen 1 >/dev/null
assert_file_contains "$LOG" "^desktoppr 1 $MINE$" "without AeroSpace a number still works"
: > "$LOG"
bash "$MOCK/bin/dotfiles-toggle" background off >/dev/null
set +e; out=$("$BG" set "$MINE" --screen 1 2>&1); rc=$?; set -e
assert_eq "$rc" "1" "toggled off: set --screen exits 1"
assert_contains "$out" "toggle is off" "toggled off: says why nothing was set"
assert_count "$LOG" "." "0" "toggled off: the screen is left alone"
bash "$MOCK/bin/dotfiles-toggle" background on >/dev/null
rm "$STUB/desktoppr"
hash -r
set +e; out=$(PATH="$STUB:/usr/bin:/bin" "$BG" set "$MINE" --screen 1 2>&1); rc=$?; set -e
assert_eq "$rc" "1" "without desktoppr one screen cannot be set"
assert_contains "$out" "needs desktoppr" "and the message says what to install"
assert_count "$LOG" "." "0" "System Events is not asked to guess the screen"
set +e; out=$(PATH="$STUB:/usr/bin:/bin" "$BG" screens 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "screens works without desktoppr"
assert_contains "$out" "1	BenQ GW3290QT	(unknown without desktoppr)" "screens without desktoppr gives numbers and names"
make_desktoppr
hash -r
printf '/pictures/laptop.jpg\n/pictures/benq.jpg\n' > "$SHOWN"
out=$("$BG" screens)
assert_eq "$out" "0	Built-in Retina Display	/pictures/laptop.jpg
1	BenQ GW3290QT	/pictures/benq.jpg" "screens pairs each number and name with the picture desktoppr reports for it"
out=$(FAKE_NO_AEROSPACE=1 "$BG" screens)
assert_contains "$out" "1	(screen 1)	/pictures/benq.jpg" "screens without AeroSpace still gives numbers and pictures"
: > "$SHOWN"
echo ""

section "Test 8: apply-theme sets a background on a theme change only"
rm -rf "$STATE" "$HOME/.dotfiles-theme"
: > "$LOG"
# shellcheck source=/dev/null
source "$MOCK/scripts/theme-utils.sh"
# shellcheck source=/dev/null
source "$MOCK/scripts/apply-theme.sh"
DOTFILES_DIR="$MOCK"
set +e; out=$(apply_theme "catppuccin" "true" 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "apply-theme exits 0"
assert_file_exists "$STATE/theme/background.png" "generated background rendered with the theme"
assert_contains "$out" "Background → background.png" "reports the background"
assert_eq "$(readlink "$LINK")" "$STATE/theme/background.png" "link set to the new theme's gradient"
assert_eq "$(grep -c '^desktoppr ' "$LOG")" "1" "desktop set once"
set +e; apply_theme "catppuccin" "true" >/dev/null 2>&1; set -e
assert_eq "$(grep -c '^desktoppr ' "$LOG")" "1" "re-applying the same theme leaves the desktop alone"
"$BG" set "$USER_BG/tokyo-night/mine.jpg" >/dev/null
set +e; apply_theme "tokyo-night" "true" >/dev/null 2>&1; set -e
assert_eq "$(readlink "$LINK")" "$STATE/theme/background.png" "switching theme picks the candidate after the current one (user image → generated)"
echo ""

section "Test 9: Runs under /bin/bash 3.2"
set +e; out=$(/bin/bash "$BG" current 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "current works under /bin/bash"
set +e; /bin/bash "$BG" generate >/dev/null 2>&1; rc=$?; set -e
assert_eq "$rc" "0" "generate works under /bin/bash"
echo ""
