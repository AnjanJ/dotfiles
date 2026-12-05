#!/usr/bin/env bash
# doc: Theme backgrounds — generated palette gradient, candidate order and cycling (theme images, the user's folder for the theme, the user's folder shared by every theme, the gradient), `dotfiles theme bg` verbs, `set --screen` by number or name and `screens` (desktoppr or AppKit), `pick` through a fake fzf (the labelled list, the screen list, Esc, no fzf) and its `preview` (Kitty protocol in Ghostty, blocks elsewhere, size only without chafa), the desktoppr, AppKit and System Events setters in that order, the toggle, set-on-switch-only from apply-theme, and pictures of the day as candidates that a theme switch keeps while the daily background is on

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
export DOTFILES_LAUNCH_AGENTS_DIR="$HOME/LaunchAgents"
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
# osascript is asked two different things, logged apart: AppKit through
# JavaScript (read, or set <image> [screen]) and System Events through
# AppleScript. FAKE_APPKIT_FAIL: AppKit refuses.
cat > "$STUB/osascript" <<F
#!/bin/bash
if [[ "\$1" == "-l" && "\$2" == "JavaScript" ]]; then
    shift 4
    [[ -z "\${FAKE_APPKIT_FAIL:-}" ]] || exit 1
    if [[ "\$1" == "read" ]]; then cat "$SHOWN"; else echo "appkit \$*" >> "$LOG"; fi
    exit 0
fi
echo "osascript \$*" >> "$LOG"
F
# AeroSpace names the screens: the laptop is the first in AppKit's order
# (id 1) though AeroSpace lists the BenQ first. FAKE_NO_AEROSPACE: not running.
cat > "$STUB/aerospace" <<'F'
#!/bin/bash
[[ -z "${FAKE_NO_AEROSPACE:-}" ]] || exit 1
[[ "$1" == "list-monitors" ]] || exit 0
[[ -n "${FAKE_ONE_SCREEN:-}" ]] || printf '2|BenQ GW3290QT\n'
printf '1|Built-in Retina Display\n'
F
# fzf: records its arguments and the rows it is given, then "chooses" the
# row matching $FAKE_FZF_PICK (the image list) or $FAKE_FZF_SCREEN (the
# screen list, told apart by its prompt). Nothing to match is Esc (130);
# FAKE_FZF_EXIT is fzf failing outright, as it does without a terminal.
export FZF_ARGS="$TEST_TMP/fzf-args.txt" FZF_IMAGE_ROWS="$TEST_TMP/fzf-images.txt" FZF_SCREEN_ROWS="$TEST_TMP/fzf-screens.txt"
cat > "$STUB/fzf" <<'F'
#!/bin/bash
[[ -z "${FAKE_FZF_EXIT:-}" ]] || exit "$FAKE_FZF_EXIT"
rows=$(cat)
if [[ "$*" == *"Screen> "* ]]; then
    want="${FAKE_FZF_SCREEN:-}"
    printf '%s\n' "$rows" > "$FZF_SCREEN_ROWS"
else
    want="${FAKE_FZF_PICK:-}"
    printf '%s\n' "$rows" > "$FZF_IMAGE_ROWS"
    printf '%s\n' "$*" > "$FZF_ARGS"
fi
[[ -n "$want" ]] || exit 130
printf '%s\n' "$rows" | /usr/bin/grep -m1 -- "$want"
F
# chafa: records how it was asked to draw.
export CHAFA_LOG="$TEST_TMP/chafa.log"
printf '#!/bin/bash\necho "chafa $*" >> "%s"\necho PICTURE\n' "$CHAFA_LOG" > "$STUB/chafa"
chmod +x "$STUB/osascript" "$STUB/aerospace" "$STUB/fzf" "$STUB/chafa"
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

section "Test 5: Without desktoppr: AppKit, and System Events only when AppKit refuses"
: > "$LOG"
rm "$STUB/desktoppr"
hash -r
PATH="$STUB:/usr/bin:/bin" "$BG" next >/dev/null
assert_file_contains "$LOG" "^appkit set $USER_BG/tokyo-night/mine.jpg$" "AppKit is asked to put the chosen image on every screen"
assert_file_not_contains "$LOG" "tell every desktop" "and System Events is not asked"
: > "$LOG"
FAKE_APPKIT_FAIL=1 PATH="$STUB:/usr/bin:/bin" "$BG" next >/dev/null
assert_file_contains "$LOG" "tell every desktop to set picture to POSIX file" "when AppKit refuses, System Events is asked to set the picture"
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
assert_eq "$rc" "0" "without desktoppr one screen is set through AppKit"
assert_file_contains "$LOG" "^appkit set $MINE 1$" "AppKit is given the image and the screen's number"
: > "$LOG"
set +e; out=$(FAKE_APPKIT_FAIL=1 PATH="$STUB:/usr/bin:/bin" "$BG" set "$MINE" --screen 1 2>&1); rc=$?; set -e
assert_eq "$rc" "1" "when AppKit refuses too, set --screen exits 1"
assert_contains "$out" "was not updated" "and says the screen was not updated"
assert_count "$LOG" "." "0" "System Events is not asked to guess the screen"
printf '/pictures/laptop.jpg\n/pictures/benq.jpg\n' > "$SHOWN"
set +e; out=$(PATH="$STUB:/usr/bin:/bin" "$BG" screens 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "screens works without desktoppr"
assert_contains "$out" "1	BenQ GW3290QT	/pictures/benq.jpg" "screens without desktoppr reads each picture through AppKit"
out=$(FAKE_APPKIT_FAIL=1 PATH="$STUB:/usr/bin:/bin" "$BG" screens)
assert_contains "$out" "1	BenQ GW3290QT	(unknown)" "screens with neither still gives numbers and names"
: > "$SHOWN"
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

section "Test 8: pick chooses from a list, then asks which screen"
TRACKED="$MOCK_REAL/themes/tokyo-night/backgrounds/1-tracked.png"
cp "$STATE/theme/background.png" "$USER_BG/shared one.png"
"$BG" set "$MINE" >/dev/null
fresh_pick() { : > "$LOG"; rm -f "$FZF_ARGS" "$FZF_IMAGE_ROWS" "$FZF_SCREEN_ROWS"; }

fresh_pick
set +e; out=$(FAKE_FZF_PICK="1-tracked" FAKE_FZF_SCREEN="Every screen" "$BG" pick 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "pick exits 0"
assert_file_contains "$LOG" "^desktoppr $TRACKED$" "the chosen image goes to every screen"
assert_eq "$(readlink "$LINK")" "$TRACKED" "and is recorded as the choice"
assert_eq "$(cut -f1 "$FZF_IMAGE_ROWS")" "  1-tracked.png  (comes with tokyo-night)
* mine.jpg  (yours, tokyo-night)
  shared one.png  (yours, every theme)
  background.png  (made from the palette)" "the list names each image and where it comes from, in cycling order, with * on the current one"
assert_eq "$(sed -n '2p' "$FZF_IMAGE_ROWS" | cut -f2)" "$MINE" "each row carries the full path for fzf to hand back"
assert_eq "$(cut -f1 "$FZF_SCREEN_ROWS")" "Every screen
Built-in Retina Display only
BenQ GW3290QT only" "the screen list offers every screen, then each one in macOS's order"
assert_contains "$(cat "$FZF_ARGS")" "dotfiles-theme-bg preview {2}" "fzf is told to preview the row's path with this command"
assert_contains "$(cat "$FZF_ARGS")" "--height=100%" "and to use the whole window, whatever the user's fzf defaults say"

fresh_pick
out=$(FAKE_FZF_PICK="shared one" FAKE_FZF_SCREEN="BenQ" "$BG" pick 2>&1)
assert_file_contains "$LOG" "^desktoppr 1 $USER_BG/shared one.png$" "choosing one screen sets that screen only (a name with a space)"
assert_eq "$(readlink "$LINK")" "$TRACKED" "and leaves the recorded choice alone"
assert_contains "$out" "screen 1 (BenQ GW3290QT)" "the output names the screen"

fresh_pick
set +e; out=$(FAKE_FZF_PICK="" "$BG" pick 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "Esc in the image list exits 0"
assert_contains "$out" "Nothing changed" "and says nothing changed"
set +e; out=$(FAKE_FZF_PICK="mine" FAKE_FZF_SCREEN="" "$BG" pick 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "Esc in the screen list exits 0"
assert_contains "$out" "Nothing changed" "and says nothing changed"
assert_count "$LOG" "." "0" "neither Esc touched the desktop"
assert_eq "$(readlink "$LINK")" "$TRACKED" "or the recorded choice"

fresh_pick
FAKE_FZF_PICK="mine" "$BG" pick --screen benq >/dev/null
assert_file_contains "$LOG" "^desktoppr 1 $MINE$" "pick --screen sets the named screen"
assert_file_not_exists "$FZF_SCREEN_ROWS" "and does not ask which screen"
fresh_pick
set +e; out=$(FAKE_FZF_PICK="mine" "$BG" pick --screen tv 2>&1); rc=$?; set -e
assert_eq "$rc" "1" "pick --screen with no such screen exits 1"
assert_file_not_exists "$FZF_IMAGE_ROWS" "before the list is opened"

fresh_pick
FAKE_ONE_SCREEN=1 FAKE_FZF_PICK="mine" "$BG" pick >/dev/null
assert_file_contains "$LOG" "^desktoppr $MINE$" "with one screen the image is set without asking"
assert_file_not_exists "$FZF_SCREEN_ROWS" "with one screen there is no screen list"

fresh_pick
rm "$STUB/desktoppr"
hash -r
PATH="$STUB:/usr/bin:/bin" FAKE_FZF_PICK="mine" FAKE_FZF_SCREEN="BenQ" "$BG" pick >/dev/null
assert_file_contains "$LOG" "^appkit set $MINE 1$" "without desktoppr the screen is still asked for, and set through AppKit"
make_desktoppr
hash -r

fresh_pick
set +e; out=$(FAKE_FZF_EXIT=2 "$BG" pick 2>&1); rc=$?; set -e
assert_eq "$rc" "1" "fzf failing to start exits 1"
assert_contains "$out" "needs a terminal" "and points at list and set"
set +e; out=$(PATH="/usr/bin:/bin" "$BG" pick 2>&1); rc=$?; set -e
assert_eq "$rc" "1" "without fzf pick exits 1"
assert_contains "$out" "pick needs fzf" "and says so"
set +e; "$BG" pick --elsewhere >/dev/null 2>&1; rc=$?; set -e
assert_eq "$rc" "1" "pick refuses an option it does not know"
assert_count "$LOG" "." "0" "none of those touched the desktop"
echo ""

section "Test 9: the preview pick shows beside the list"
preview() { env -u KITTY_WINDOW_ID FZF_PREVIEW_COLUMNS=40 FZF_PREVIEW_LINES=8 "$@" "$BG" preview "$MINE"; }
: > "$CHAFA_LOG"
out=$(preview TERM_PROGRAM=ghostty TERM=xterm-ghostty)
assert_eq "$(printf '%s\n' "$out" | sed -n '1p')" "2560 x 1600  ~/.config/dotfiles/backgrounds/tokyo-night/mine.jpg" "the first line gives the image's size and its path, with ~ for home"
assert_file_contains "$CHAFA_LOG" "^chafa -f kitty -s 40x7 $MINE$" "in Ghostty the picture is drawn with the Kitty protocol, one line shorter than the pane"
assert_contains "$out" "_Ga=d,d=A" "after the last picture is taken down"
: > "$CHAFA_LOG"
out=$(preview TERM_PROGRAM=other TERM=xterm-256color)
assert_file_contains "$CHAFA_LOG" "^chafa -f symbols -s 40x7 $MINE$" "in another terminal it is drawn with coloured blocks"
assert_not_contains "$out" "_Ga=d" "and no Kitty command is sent to a terminal that would print it"
out=$(PATH="/usr/bin:/bin" preview TERM_PROGRAM=ghostty)
assert_contains "$out" "2560 x 1600" "without chafa the size is still shown"
assert_contains "$out" "No preview: brew install chafa" "and what to install for a picture"
set +e; out=$(FZF_PREVIEW_COLUMNS=40 FZF_PREVIEW_LINES=8 "$BG" preview "$TEST_TMP/missing.png" 2>&1); rc=$?; set -e
assert_eq "$rc|$out" "0|" "a row whose file is gone previews as nothing"
rm "$USER_BG/shared one.png"
"$BG" set "$MINE" >/dev/null
echo ""

section "Test 10: pictures of the day are candidates, newest first"
DAILY="$DOTFILES_STATE_DIR/daily"
mkdir -p "$DAILY"
cp "$STATE/theme/background.png" "$DAILY/2026-12-05-bing.jpg"
cp "$STATE/theme/background.png" "$DAILY/2026-12-06-bing.jpg"
printf 'date\tsource\n' > "$DAILY/seen.tsv"
fresh_pick
FAKE_FZF_PICK="2026-12-06" FAKE_FZF_SCREEN="Every screen" "$BG" pick >/dev/null
assert_eq "$(cut -f1 "$FZF_IMAGE_ROWS" | /usr/bin/grep "picture of the day")" "  2026-12-06-bing.jpg  (picture of the day)
  2026-12-05-bing.jpg  (picture of the day)" "the picker lists them by date, newest first, and says what they are"
assert_eq "$(tail -n 1 "$FZF_IMAGE_ROWS" | cut -f1)" "  background.png  (made from the palette)" "after the user's own and before the gradient"
assert_not_contains "$(cat "$FZF_IMAGE_ROWS")" "seen.tsv" "the record kept beside them is not a candidate"
assert_eq "$(readlink "$LINK")" "$DAILY/2026-12-06-bing.jpg" "one can be chosen like any other"
assert_contains "$("$BG" list)" "* $DAILY/2026-12-06-bing.jpg" "list shows them too, with the chosen one starred"
"$BG" next >/dev/null
assert_not_contains "$(readlink "$LINK")" "/daily/" "next goes back to the theme's own: pictures of the day are not in the cycle"
rm -rf "$DAILY"
echo ""

section "Test 11: apply-theme sets a background on a theme change only"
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

# With the daily background on and its picture showing, the picture belongs
# to the day and a theme switch leaves it.
mkdir -p "$DAILY" "$DOTFILES_LAUNCH_AGENTS_DIR"
cp "$STATE/theme/background.png" "$DAILY/2026-12-06-bing.jpg"
"$BG" set "$DAILY/2026-12-06-bing.jpg" >/dev/null
: > "$LOG"
set +e; out=$(apply_theme "catppuccin" "true" 2>&1); set -e
assert_not_contains "$(readlink "$LINK")" "/daily/" "with the daily background off, a theme switch moves on from a picture of the day"
"$BG" set "$DAILY/2026-12-06-bing.jpg" >/dev/null
touch "$DOTFILES_LAUNCH_AGENTS_DIR/com.dotfiles.daily-background.plist"
: > "$LOG"
set +e; out=$(apply_theme "tokyo-night" "true" 2>&1); set -e
assert_eq "$(readlink "$LINK")" "$DAILY/2026-12-06-bing.jpg" "with it on, a theme switch keeps the picture of the day"
assert_contains "$out" "kept (picture of the day)" "and says so"
assert_count "$LOG" "." "0" "without touching the desktop"
"$BG" set "$USER_BG/tokyo-night/mine.jpg" >/dev/null
: > "$LOG"
set +e; apply_theme "catppuccin" "true" >/dev/null 2>&1; set -e
assert_not_contains "$(readlink "$LINK")" "mine.jpg" "with it on but another picture chosen, a theme switch still moves to the theme's own"
rm -f "$DOTFILES_LAUNCH_AGENTS_DIR/com.dotfiles.daily-background.plist"
rm -rf "$DAILY"
echo ""

section "Test 12: Runs under /bin/bash 3.2"
set +e; out=$(/bin/bash "$BG" current 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "current works under /bin/bash"
set +e; /bin/bash "$BG" generate >/dev/null 2>&1; rc=$?; set -e
assert_eq "$rc" "0" "generate works under /bin/bash"
echo ""
