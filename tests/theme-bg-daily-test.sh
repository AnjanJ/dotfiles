#!/usr/bin/env bash
# doc: Daily background — `dotfiles theme bg daily` under `/bin/bash` 3.2 against a fake `curl`, `launchctl` and setter: Bing's picture of the day is fetched once per day, measured, and set; a space picture from NOIRLab's Image of the Week takes every other day (never the same twice, only its 4K desktop crop taken and only from NOIRLab's own file host, a picture without one remembered and skipped, each source standing in when the other fails, never contacted with `daily-space` off); `--skip` puts up a fresh picture (the next space picture not shown yet, else Bing's), then deletes and remembers the one it replaced, which not even `--force` brings back, and changes nothing when there is nothing fresh or the desktop shows your own picture; no other site is ever contacted; only 3840 x 2160 or larger is accepted (a smaller picture, a tall one and a file that is not an image are deleted and the desktop left alone); an unchanged picture waits for the next run; a reply in an unexpected shape is not followed; nothing is fetched with the background toggle off; the newest 30 are kept; a later run brings a screen still on an older picture of the day or macOS's default up to date (with one write for every Space through macOS's wallpaper store, or that screen alone through the public call when another screen shows a picture of your own or there is no store), says which and exits 1 when one cannot be set, and leaves a screen given another picture alone; a new day's picture goes on every Space in one write; in the job's log, away from a terminal, each line starts with the date and time; `--install`, `--remove` and `--status` manage the LaunchAgent; the background job never asks System Events

# ============================================
# DAILY BACKGROUND TEST SUITE
# ============================================
# bin/dotfiles-theme-bg-daily in a mock repo. `curl` serves fixtures by
# address and logs every request with the client name it was given, so no
# test touches the network; `launchctl`, `desktoppr` and `osascript` log
# what they are asked. The pictures are real images made here with sips,
# because the command measures what it downloads.
# Usage: tests/run theme-bg-daily   (or /opt/homebrew/bin/bash tests/theme-bg-daily-test.sh)
# ============================================

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command sips
require_command jq
require_command xmllint

MOCK="$TEST_TMP/dotfiles"
mkdir -p "$MOCK/scripts" "$MOCK/bin"
cp -R "$ROOT/themes" "$MOCK/themes"
for f in theme-utils.sh theme-render.sh theme-background.sh _helpers.sh; do
    cp "$ROOT/scripts/$f" "$MOCK/scripts/"
done
cp "$ROOT/bin/dotfiles" "$ROOT/bin/dotfiles-theme-bg-daily" "$ROOT/bin/dotfiles-theme-bg" "$ROOT/bin/dotfiles-toggle" "$MOCK/bin/"
export DOTFILES_DIR="$MOCK"
export DOTFILES_STATE_DIR="$HOME/.local/state/dotfiles"
export DOTFILES_LAUNCH_AGENTS_DIR="$HOME/LaunchAgents"
STATE="$DOTFILES_STATE_DIR"
DAILY="$STATE/daily"
LINK="$STATE/current/background"
PLIST="$DOTFILES_LAUNCH_AGENTS_DIR/com.dotfiles.daily-background.plist"
T="$MOCK/bin/dotfiles-theme-bg-daily"
echo "tokyo-night" > "$HOME/.dotfiles-theme"
unset DOTFILES_NO_BACKGROUND DOTFILES_BG_NO_AUTOMATION

# ── Fixture pictures ──────────────────────────
FIX="$TEST_TMP/fixtures"
mkdir -p "$FIX"
# shellcheck source=/dev/null
source "$MOCK/scripts/theme-utils.sh"
# shellcheck source=/dev/null
source "$MOCK/scripts/theme-render.sh"
# shellcheck source=/dev/null
source "$MOCK/scripts/theme-background.sh"
theme_background_generate "$ROOT/themes/tokyo-night/colors.toml" "$FIX/base.png" || fail "a base picture is generated" "theme_background_generate failed"
sips -s format jpeg -z 2160 3840 "$FIX/base.png" --out "$FIX/4k.jpg" >/dev/null 2>&1
sips -s format jpeg -z 3456 6144 "$FIX/base.png" --out "$FIX/6k.jpg" >/dev/null 2>&1
sips -s format jpeg -z 1440 2560 "$FIX/base.png" --out "$FIX/1440p.jpg" >/dev/null 2>&1
sips -s format jpeg -z 2159 3840 "$FIX/base.png" --out "$FIX/one-row-short.jpg" >/dev/null 2>&1
sips -s format jpeg -z 3840 2160 "$FIX/base.png" --out "$FIX/tall.jpg" >/dev/null 2>&1
sips -s format png -z 3456 6144 "$FIX/base.png" --out "$FIX/6k.png" >/dev/null 2>&1
echo "<html>sign in</html>" > "$FIX/page.jpg"
bing_json() {
    printf '{"images":[{"startdate":"20261205","urlbase":"%s","title":"%s","copyright":"A beach (© Someone/Agency)"}]}\n' "$1" "${2:-Life along the water}" > "$FIX/bing.json"
}
bing_json "/th?id=OHR.FirstPicture_EN-US0000000001"

# ── Stand-ins ─────────────────────────────────
STUB="$TEST_TMP/stub"
mkdir -p "$STUB"
export FIX
export CURL_LOG="$TEST_TMP/curl.log" CURL_ALL="$TEST_TMP/curl-all.log" SETTER_LOG="$TEST_TMP/setter.log" LAUNCHCTL_LOG="$TEST_TMP/launchctl.log" LOADED="$TEST_TMP/loaded"
: > "$CURL_ALL"
# curl: one line per request, "<client> <address>", then the fixture for that
# address. FAKE_OFFLINE: no network. FAKE_BING_IMAGE: which picture Bing
# serves. FAKE_BING_DOWN, FAKE_NOIRLAB_DOWN: that site answers with an
# error. FAKE_NOIRLAB_OFFLINE: NOIRLab's file host cannot be reached.
# NOIRLab's feed is noirlab.xml and its desktop crops nl-<id>; a picture
# with no fixture answers 403, as one without a crop does. Any other
# address is answered with an error: the command has no business there.
cat > "$STUB/curl" <<'F'
#!/bin/bash
out="" url="" client=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        -o) out="$2"; shift 2 ;;
        -A) client="$2"; shift 2 ;;
        --max-time|--proto|--max-filesize) shift 2 ;;
        -*) shift ;;
        *) url="$1"; shift ;;
    esac
done
printf '%s %s\n' "$client" "$url" >> "$CURL_LOG"
printf '%s\n' "$url" >> "$CURL_ALL"
[[ -z "${FAKE_OFFLINE:-}" ]] || exit 6
case "$url" in
    https://www.bing.com/*) [[ -z "${FAKE_BING_DOWN:-}" ]] || exit 22 ;;
    https://noirlab.edu/*|https://storage.noirlab.edu/*) [[ -z "${FAKE_NOIRLAB_DOWN:-}" ]] || exit 22 ;;
esac
case "$url" in
    https://www.bing.com/HPImageArchive.aspx\?*) cat "$FIX/bing.json" ;;
    https://www.bing.com/th\?id=*_UHD.jpg) cp "$FIX/${FAKE_BING_IMAGE:-4k.jpg}" "$out" ;;
    https://noirlab.edu/public/images/iotw/feed/) cat "$FIX/noirlab.xml" ;;
    https://storage.noirlab.edu/media/archives/images/desktopwallpaperuhd/*.jpg)
        [[ -z "${FAKE_NOIRLAB_OFFLINE:-}" ]] || exit 6
        id="${url##*/}"
        [[ -f "$FIX/nl-${id%.jpg}" ]] || exit 22
        cp "$FIX/nl-${id%.jpg}" "$out"
        ;;
    *) exit 22 ;;
esac
F
# desktoppr with arguments sets a picture (logged); without any it prints
# what each screen shows, one path per line, here from $SHOWN.
# FAKE_SET_FAIL: setting a picture fails.
export SHOWN="$TEST_TMP/shown.txt"
: > "$SHOWN"
make_desktoppr() {
    # shellcheck disable=SC2016  # the stand-in's own code, expanded when it runs
    printf '#!/bin/bash\nif [[ $# -eq 0 ]]; then cat "%s"; else [[ -z "${FAKE_SET_FAIL:-}" ]] || exit 1; echo "desktoppr $*" >> "%s"; fi\n' "$SHOWN" "$SETTER_LOG" > "$STUB/desktoppr"
    chmod +x "$STUB/desktoppr"
}
make_desktoppr
cat > "$STUB/osascript" <<'F'
#!/bin/bash
if [[ "$1" == "-l" && "$2" == "JavaScript" ]]; then
    shift 4
    [[ -z "${FAKE_APPKIT_FAIL:-}" ]] || exit 1
    echo "appkit $*" >> "$SETTER_LOG"
    exit 0
fi
echo "system-events $*" >> "$SETTER_LOG"
F
# launchctl: bootstrap and load mark the job loaded, bootout and unload
# unmark it, print says whether it is.
cat > "$STUB/launchctl" <<'F'
#!/bin/bash
echo "launchctl $*" >> "$LAUNCHCTL_LOG"
case "$1" in
    bootstrap|load) touch "$LOADED" ;;
    bootout|unload) [[ -f "$LOADED" ]] || exit 1; rm -f "$LOADED" ;;
    print) [[ -f "$LOADED" ]] ;;
esac
F
chmod +x "$STUB/curl" "$STUB/desktoppr" "$STUB/osascript" "$STUB/launchctl"
export PATH="$STUB:$PATH"

# run_on <YYYY-MM-DD> [args…]: the command on that day under /bin/bash 3.2
# (or $RUN_WITH), with fresh request and setter logs; sets rc and out.
RUN_WITH=/bin/bash
run_on() {
    local day="$1"
    shift
    : > "$CURL_LOG"
    : > "$SETTER_LOG"
    set +e
    out=$(DOTFILES_DAILY_TODAY="$day" "$RUN_WITH" "$T" "$@" 2>&1)
    rc=$?
    set -e
}
requests() { /usr/bin/grep -c . "$CURL_LOG" || true; }
size_of() { sips -g pixelWidth -g pixelHeight "$1" | awk '/pixelWidth/ { w = $2 } /pixelHeight/ { h = $2 } END { print w " x " h }'; }

# Bing alone first: with daily-space off NOIRLab must never be contacted,
# which the last check of these sections holds them all to.
bash "$MOCK/bin/dotfiles-toggle" daily-space off >/dev/null

section "the first picture"

run_on 2026-12-06
assert_eq "$rc" "0" "exits 0"
assert_file_exists "$DAILY/2026-12-06-bing.jpg" "the picture is kept under the day's date"
assert_eq "$(size_of "$DAILY/2026-12-06-bing.jpg")" "3840 x 2160" "it is the 4K picture Bing served"
assert_file_contains "$SETTER_LOG" "^desktoppr $DAILY/2026-12-06-bing.jpg$" "it is put on every screen"
assert_eq "$(readlink "$LINK")" "$DAILY/2026-12-06-bing.jpg" "and recorded as the choice"
assert_file_contains "$CURL_LOG" "^dotfiles-daily-background https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=en-US$" "Bing is asked for today's picture under a fixed client name"
assert_file_contains "$CURL_LOG" "^dotfiles-daily-background https://www.bing.com/th?id=OHR.FirstPicture_EN-US0000000001_UHD.jpg$" "and for its 3840 x 2160 file"
assert_eq "$(requests)" "2" "two requests, no more"
assert_contains "$out" "Life along the water (A beach (© Someone/Agency))" "the output gives the title and the credit"
assert_file_not_exists "$DAILY/.incoming-bing" "no half-downloaded file is left"

# The job's log is its output away from a terminal, and the only record of
# when each run happened.
STAMP='[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\} [0-9]\{2\}:[0-9]\{2\}:[0-9]\{2\} daily background: '
assert_matches "$out" "^${STAMP}2026-12-06 → Life along the water" "away from a terminal, as in the job's log, a line starts with the date and time"
assert_not_matches "$out" "^daily background:" "and no line goes without them"
set +e; tty_out=$(DOTFILES_DAILY_TODAY=2026-12-06 script -q /dev/null /bin/bash "$T" < /dev/null 2>&1); set -e
assert_contains "$tty_out" "daily background: today's picture is already in" "in a terminal the run still reports"
assert_not_matches "$tty_out" "$STAMP" "but leaves the time out"

section "through the dotfiles router"

# The router prints a command's usage, instead of running it, when its
# dotfiles:args line has a part outside brackets and it is called bare.
# Called bare is how this command does its work.
bing_json "/th?id=OHR.ViaRouter_EN-US0000000020"
: > "$CURL_LOG"; : > "$SETTER_LOG"
set +e; out=$(DOTFILES_DAILY_TODAY=2026-12-05 /bin/bash "$MOCK/bin/dotfiles" theme bg daily 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "dotfiles theme bg daily, with no arguments, exits 0"
assert_not_contains "$out" "Usage:" "it runs instead of printing its usage"
assert_file_exists "$DAILY/2026-12-05-bing.jpg" "and fetches the day's picture"
set +e; out=$(DOTFILES_DAILY_TODAY=2026-12-05 /bin/bash "$MOCK/bin/dotfiles" theme bg daily --status 2>&1); rc=$?; set -e
assert_contains "$out" "Today (2026-12-05): Life along the water, from bing" "--status is reached through the router too"
bing_json "/th?id=OHR.FirstPicture_EN-US0000000001"

section "one picture per day"

run_on 2026-12-06
assert_eq "$rc" "0" "a second run the same day exits 0"
assert_eq "$(requests)" "0" "and contacts nobody"
assert_count "$SETTER_LOG" "." "0" "and leaves the desktop alone"
assert_contains "$out" "already in" "and says today's picture is in"

run_on 2026-12-07
assert_eq "$rc" "0" "the next day, with Bing's picture unchanged, exits 0"
assert_contains "$out" "has not changed yet" "says it has not changed yet"
assert_eq "$(requests)" "1" "asks which picture it is, and does not download it again"
assert_count "$SETTER_LOG" "." "0" "leaves the desktop alone"
assert_file_not_exists "$DAILY/2026-12-07-bing.jpg" "keeps no second copy"

bing_json "/th?id=OHR.SecondPicture_EN-US0000000002" "A lasting spot"
run_on 2026-12-07
assert_eq "$rc" "0" "once Bing's picture changes, the same day's next run exits 0"
assert_eq "$(readlink "$LINK")" "$DAILY/2026-12-07-bing.jpg" "and the new picture is the desktop"
assert_file_exists "$DAILY/2026-12-06-bing.jpg" "yesterday's picture is kept"

section "only 4K is accepted"

reject() {
    # reject <day> <fixture> <label>: Bing serves that file; nothing may change.
    local before
    before=$(readlink "$LINK")
    bing_json "/th?id=OHR.Reject$2_EN-US0000000009"
    FAKE_BING_IMAGE="$2" run_on "$1"
    assert_eq "$rc" "1" "$3: exits 1"
    assert_file_not_exists "$DAILY/$1-bing.jpg" "$3: the file is not kept"
    assert_file_not_exists "$DAILY/.incoming-bing" "$3: the download is deleted"
    assert_count "$SETTER_LOG" "." "0" "$3: the desktop is left alone"
    assert_eq "$(readlink "$LINK")" "$before" "$3: the recorded choice is left alone"
}
reject 2026-12-08 1440p.jpg "a 2560 x 1440 picture"
assert_contains "$out" "is 2560 x 1440, under 4K (3840 x 2160): not used" "a 2560 x 1440 picture: the output gives its size and the rule"
reject 2026-12-08 one-row-short.jpg "a 3840 x 2159 picture"
reject 2026-12-08 tall.jpg "a 2160 x 3840 picture (tall)"
reject 2026-12-08 page.jpg "a web page saved as .jpg"
assert_contains "$out" "is not an image" "a web page saved as .jpg: the output says it is not an image"

bing_json "/th?id=OHR.Bigger_EN-US0000000003" "Larger than 4K"
FAKE_BING_IMAGE=6k.jpg run_on 2026-12-08
assert_eq "$rc" "0" "a 6144 x 3456 picture exits 0"
assert_eq "$(size_of "$DAILY/2026-12-08-bing.jpg")" "6144 x 3456" "a picture larger than 4K is accepted as it is"

section "when the source cannot be trusted or reached"

before=$(readlink "$LINK")
for base in "//elsewhere.example/th?id=x" "/th?id=a b" "/other/path" ""; do
    bing_json "$base"
    run_on 2026-12-09
    assert_eq "$rc" "1" "an address shaped '$base' exits 1"
    assert_eq "$(requests)" "1" "an address shaped '$base' is not followed"
done
assert_contains "$out" "not in the shape expected" "and the output says the answer was not as expected"
echo "not json" > "$FIX/bing.json"
run_on 2026-12-09
assert_eq "$rc" "1" "an answer that is not JSON exits 1"
bing_json "/th?id=OHR.Offline_EN-US0000000004"
FAKE_OFFLINE=1 run_on 2026-12-09
assert_eq "$rc" "1" "no network exits 1"
assert_contains "$out" "Bing did not answer" "no network says Bing did not answer"
assert_eq "$(readlink "$LINK")" "$before" "none of those changed the recorded choice"
assert_count "$SETTER_LOG" "." "0" "or the desktop"
set +e; out=$(DOTFILES_DAILY_TODAY=2026-12-09 PATH="$STUB:/usr/sbin:/sbin" /bin/bash "$T" 2>&1); rc=$?; set -e
assert_eq "$rc" "1" "without jq exits 1"

section "switches"

bash "$MOCK/bin/dotfiles-toggle" background off >/dev/null
run_on 2026-12-09
assert_eq "$rc" "0" "with the background toggle off exits 0"
assert_eq "$(requests)" "0" "and contacts nobody"
assert_contains "$out" "toggle is off" "and says why"
bash "$MOCK/bin/dotfiles-toggle" background on >/dev/null

run_on 2026-12-08 --force
assert_eq "$rc" "0" "--force on a day that has its picture exits 0"
assert_eq "$(requests)" "2" "--force fetches again"
assert_file_contains "$SETTER_LOG" "^desktoppr $DAILY/2026-12-08-bing.jpg$" "--force sets it again"
run_on 2026-12-09 --source nowhere
assert_eq "$rc" "1" "--source with a name that is not a source exits 1"
run_on 2026-12-09 --elsewhere
assert_eq "$rc" "1" "an unknown option exits 1"
run_on 2026-12-09 --help
assert_eq "$rc" "0" "--help exits 0"
assert_contains "$out" "Only 4K is accepted" "--help states the 4K rule"
assert_eq "$(requests)" "0" "--help contacts nobody"

section "the newest 30 are kept"

for n in $(seq 10 49); do cp "$FIX/4k.jpg" "$DAILY/2025-01-$n-bing.jpg"; done
ln -nsf "$DAILY/2025-01-10-bing.jpg" "$LINK"
bing_json "/th?id=OHR.Prune_EN-US0000000005"
run_on 2026-12-10
assert_eq "$rc" "0" "exits 0"
kept=$(find "$DAILY" -name '*.jpg' | wc -l | tr -d ' ')
assert_eq "$kept" "30" "30 pictures are left"
assert_file_exists "$DAILY/2026-12-10-bing.jpg" "today's among them"
assert_file_not_exists "$DAILY/2025-01-11-bing.jpg" "the oldest are deleted"
assert_file_exists "$DAILY/2026-12-06-bing.jpg" "the newest are kept"

section "the background job"

: > "$LAUNCHCTL_LOG"
run_on 2026-12-10 --install
assert_eq "$rc" "0" "--install exits 0"
assert_file_exists "$PLIST" "the LaunchAgent is written"
assert_succeeds "it is a valid property list" plutil -lint "$PLIST"
assert_eq "$(plutil -extract ProgramArguments.1 raw "$PLIST")" "$(cd "$MOCK" && pwd -P)/bin/dotfiles-theme-bg-daily" "it runs this command"
assert_eq "$(plutil -extract RunAtLoad raw "$PLIST")" "true" "at login"
assert_eq "$(plutil -extract StartInterval raw "$PLIST")" "10800" "and every three hours"
assert_eq "$(plutil -extract EnvironmentVariables.DOTFILES_BG_NO_AUTOMATION raw "$PLIST")" "1" "with System Events ruled out"
assert_file_contains "$LAUNCHCTL_LOG" "^launchctl bootstrap gui/[0-9]* $PLIST$" "launchd is asked to load it"
assert_eq "$(requests)" "0" "--install itself fetches nothing: launchd's first run does"
: > "$LAUNCHCTL_LOG"
run_on 2026-12-10 --install
assert_contains "$out" "already on" "a second --install says it is already on"
assert_file_not_contains "$LAUNCHCTL_LOG" "bootstrap" "and does not reload it"

run_on 2026-12-10 --status
assert_eq "$rc" "0" "--status exits 0"
assert_contains "$out" "Daily background: on" "--status says it is on"
assert_contains "$out" "Today (2026-12-10): Life along the water, from bing" "--status gives today's title and source"
assert_contains "$out" "A beach (© Someone/Agency)" "--status gives the credit"
assert_contains "$out" "Accepts: 3840 x 2160 or larger only" "--status states the 4K rule"
assert_eq "$(requests)" "0" "--status contacts nobody"

# What launchd's run has to do without: desktoppr, and anyone to answer a
# permission dialog.
rm "$STUB/desktoppr"
hash -r
bing_json "/th?id=OHR.Agent_EN-US0000000006"
: > "$CURL_LOG"; : > "$SETTER_LOG"
set +e; out=$(DOTFILES_BG_NO_AUTOMATION=1 DOTFILES_DAILY_TODAY=2026-12-11 PATH="$STUB:/usr/bin:/bin" /bin/bash "$T" 2>&1); rc=$?; set -e
assert_eq "$rc" "0" "the job's run without desktoppr exits 0"
assert_file_contains "$SETTER_LOG" "^appkit set $DAILY/2026-12-11-bing.jpg$" "and sets the picture through AppKit"
bing_json "/th?id=OHR.Agent_EN-US0000000007"
: > "$SETTER_LOG"
set +e; out=$(FAKE_APPKIT_FAIL=1 DOTFILES_BG_NO_AUTOMATION=1 DOTFILES_DAILY_TODAY=2026-12-12 PATH="$STUB:/usr/bin:/bin" /bin/bash "$T" 2>&1); rc=$?; set -e
assert_eq "$rc" "1" "when AppKit refuses, the job's run exits 1"
assert_count "$SETTER_LOG" "system-events" "0" "and System Events is never asked from the background"
assert_contains "$out" "the desktop could not be set" "and the output says the picture was fetched but not set"
make_desktoppr
hash -r

: > "$LAUNCHCTL_LOG"
run_on 2026-12-12 --remove
assert_eq "$rc" "0" "--remove exits 0"
assert_file_not_exists "$PLIST" "the LaunchAgent is deleted"
assert_file_contains "$LAUNCHCTL_LOG" "^launchctl bootout gui/[0-9]*/com.dotfiles.daily-background$" "launchd is asked to unload it"
assert_file_exists "$DAILY/2026-12-10-bing.jpg" "the pictures are kept"
run_on 2026-12-12 --status
assert_contains "$out" "Daily background: off" "--status then says it is off"
run_on 2026-12-12 --remove
assert_contains "$out" "was not on" "a second --remove says it was not on"
run_on 2026-12-12 --status
assert_contains "$out" "Space pictures from NOIRLab: off" "--status says space pictures are off"
FAKE_BING_DOWN=1 run_on 2026-12-13
assert_eq "$rc" "1" "with daily-space off and Bing down exits 1"
assert_contains "$out" "no new picture could be fetched" "and says the desktop stays as it is"
assert_file_not_contains "$CURL_ALL" "noirlab" "with daily-space off NOIRLab was never contacted, in any run so far"

section "screens the first run missed"

# A later run finds screens still on an older picture and brings them up to
# date. Without macOS's wallpaper store, as until the end of this section,
# each missed screen is set alone through the public call, which reaches
# the Space it has in front. 2026-12-13 gets a picture first.
bing_json "/th?id=OHR.CatchUp_EN-US0000000030"
run_on 2026-12-13
TODAYS="$DAILY/2026-12-13-bing.jpg"
assert_file_exists "$TODAYS" "the day has its picture"
shows() { printf '%s\n' "$@" > "$SHOWN"; }

shows "$TODAYS" "$TODAYS"
run_on 2026-12-13
assert_count "$SETTER_LOG" "." "0" "with every screen on today's picture, a later run sets nothing"
assert_eq "$(requests)" "0" "and contacts nobody"

shows "/System/Library/CoreServices/DefaultDesktop.heic" "$TODAYS"
run_on 2026-12-13
assert_eq "$(cat "$SETTER_LOG")" "desktoppr 0 $TODAYS" "a screen on macOS's default picture is given today's, and only that screen"
assert_contains "$out" "screen 0 was still on DefaultDesktop.heic: brought up to date" "and the output says which"

shows "$TODAYS" "$DAILY/2026-12-10-bing.jpg"
run_on 2026-12-13
assert_eq "$(cat "$SETTER_LOG")" "desktoppr 1 $TODAYS" "a screen on an older picture of the day is given today's"

FAKE_SET_FAIL=1 run_on 2026-12-13
assert_eq "$rc" "1" "when a missed screen cannot be set, the run exits 1"
assert_contains "$out" "screen 1 is still on 2026-12-10-bing.jpg: today's picture could not be set on it" "and says which screen and what it still shows"
assert_not_contains "$out" "brought up to date" "without claiming it was"

shows "$HOME/Pictures/my own.jpg" "$TODAYS"
run_on 2026-12-13
assert_count "$SETTER_LOG" "." "0" "a screen given another picture by hand is left alone"

shows "/System/Library/CoreServices/DefaultDesktop.heic" "$DAILY/2026-12-10-bing.jpg"
ln -nsf "$DAILY/2026-12-10-bing.jpg" "$LINK"
run_on 2026-12-13
assert_count "$SETTER_LOG" "." "0" "once another picture is the recorded choice, nothing is brought up to date"
ln -nsf "$TODAYS" "$LINK"
bash "$MOCK/bin/dotfiles-toggle" background off >/dev/null
run_on 2026-12-13
assert_count "$SETTER_LOG" "." "0" "nor with the background toggle off"
bash "$MOCK/bin/dotfiles-toggle" background on >/dev/null
: > "$SHOWN"
run_on 2026-12-13
assert_eq "$rc|$(cat "$SETTER_LOG")" "0|" "when what the screens show cannot be read, nothing is set and the run still exits 0"

# With the store there, a picture goes on every Space at once (tests/theme-bg
# covers the write itself). killall stands in for WallpaperAgent restarting:
# it shows the store's shared picture on both screens.
STORE="$HOME/Library/Application Support/com.apple.wallpaper/Store/Index.plist"
make_store() {
    mkdir -p "$(dirname "$STORE")"
    cat > "$STORE" <<'F'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>AllSpacesAndDisplays</key><dict><key>Type</key><string>idle</string></dict>
<key>SystemDefault</key><dict><key>Type</key><string>individual</string></dict>
<key>Displays</key><dict/>
<key>Spaces</key><dict><key>SPACE-2</key><dict/></dict>
</dict></plist>
F
    plutil -convert binary1 "$STORE"
}
cat > "$STUB/killall" <<F
#!/bin/bash
echo "killall \$*" >> "$SETTER_LOG"
[[ "\$(plutil -extract AllSpacesAndDisplays.Type raw "$STORE")" == "individual" ]] || exit 0
url=\$(plutil -extract AllSpacesAndDisplays.Desktop.Content.Choices.0.Configuration raw "$STORE" | base64 -D | plutil -extract url.relative raw -)
printf '%s\n%s\n' "\${url#file://}" "\${url#file://}" > "$SHOWN"
F
chmod +x "$STUB/killall"
store_url() { plutil -extract AllSpacesAndDisplays.Desktop.Content.Choices.0.Configuration raw "$STORE" | base64 -D | plutil -extract url.relative raw -; }

make_store
shows "$TODAYS" "$DAILY/2026-12-10-bing.jpg"
run_on 2026-12-13
assert_eq "$rc|$(cat "$SETTER_LOG")" "0|killall WallpaperAgent" "with the store there, a missed screen is brought up to date by one write for every Space, not by the public call to that screen alone"
assert_contains "$out" "screen 1 was still on 2026-12-10-bing.jpg: brought up to date, with every Space" "and the output says so"
assert_eq "$(store_url)" "file://$TODAYS" "the store's picture for every Space is today's"

make_store
shows "$HOME/Pictures/my own.jpg" "$DAILY/2026-12-10-bing.jpg"
run_on 2026-12-13
assert_eq "$(cat "$SETTER_LOG")" "desktoppr 1 $TODAYS" "with a screen on a picture of your own, only the missed screen is set, since a picture for every Space would cover yours"
assert_eq "$(plutil -extract AllSpacesAndDisplays.Type raw "$STORE")" "idle" "and the store is left alone"

make_store
bing_json "/th?id=OHR.EverySpace_EN-US0000000031"
run_on 2026-12-14
assert_eq "$rc|$(cat "$SETTER_LOG")" "0|killall WallpaperAgent" "a new day's picture goes on every Space in one write"
assert_eq "$(store_url)" "file://$DAILY/2026-12-14-bing.jpg" "the store names it"
rm -rf "$HOME/Library/Application Support/com.apple.wallpaper"

section "a space picture every other day"

bash "$MOCK/bin/dotfiles-toggle" daily-space on >/dev/null
order() { DOTFILES_DAILY_TODAY="$1" /bin/bash "$T" --status | sed -n "s/^Today's sources, first choice first: //p"; }
assert_eq "$(order 2026-12-31)|$(order 2027-01-01)|$(order 2027-01-02)|$(order 2027-01-03)" \
    "bing noirlab|noirlab bing|bing noirlab|noirlab bing" "the two sources take turns day by day, across the end of a year"
assert_eq "$(order 2028-02-28)|$(order 2028-02-29)|$(order 2028-03-01)" \
    "bing noirlab|noirlab bing|bing noirlab" "and across a leap day"

# NOIRLab's feed, newest first: an item on another site, one that is not an
# Image of the Week, one with no desktop crop, one whose crop is under 4K,
# then three fit to use.
nl_item() { printf '<item><title>%s</title><link>%s</link><enclosure url="https://elsewhere.example/%s.jpg" type="image/jpeg"/></item>' "$1" "$2" "$3"; }
nl_feed() { printf '<?xml version="1.0" encoding="utf-8"?>\n<rss version="2.0"><channel><title>NOIRLab Image of The Week</title>%s</channel></rss>\n' "$*" > "$FIX/noirlab.xml"; }
PAGE="http://noirlab.edu/public/images"
nl_feed \
    "$(nl_item "Somewhere else" "http://elsewhere.example/public/images/iotw9001a/" x1)" \
    "$(nl_item "Not of the week" "$PAGE/potw9001a/" x2)" \
    "$(nl_item "No crop" "$PAGE/iotw9002a/" x3)" \
    "$(nl_item "Too small" "$PAGE/iotw9003a/" x4)" \
    "$(nl_item "The	fourth
picture" "$PAGE/iotw9004a/" x5)" \
    "$(nl_item "Larger than 4K" "$PAGE/iotw9005a/" x6)" \
    "$(nl_item "The last one" "https://noirlab.edu/public/images/iotw9006a/" x7)"
cp "$FIX/1440p.jpg" "$FIX/nl-iotw9003a"
cp "$FIX/4k.jpg" "$FIX/nl-iotw9004a"
cp "$FIX/6k.jpg" "$FIX/nl-iotw9005a"
cp "$FIX/4k.jpg" "$FIX/nl-iotw9006a"
FILES="https://storage.noirlab.edu/media/archives/images/desktopwallpaperuhd"

bing_json "/th?id=OHR.NotToday_EN-US0000000010"
run_on 2027-01-01
assert_eq "$rc" "0" "a space day exits 0"
assert_file_contains "$CURL_LOG" "^dotfiles-daily-background https://noirlab.edu/public/images/iotw/feed/$" "NOIRLab's Image of the Week feed is read under the fixed client name"
assert_file_exists "$DAILY/2027-01-01-noirlab-iotw9004a.jpg" "the newest picture fit to use is kept under the day's date"
assert_eq "$(size_of "$DAILY/2027-01-01-noirlab-iotw9004a.jpg")" "3840 x 2160" "and it measures 4K"
assert_file_contains "$SETTER_LOG" "^desktoppr $DAILY/2027-01-01-noirlab-iotw9004a.jpg$" "it is put on every screen"
assert_file_contains "$CURL_LOG" "^dotfiles-daily-background $FILES/iotw9004a.jpg$" "only its desktop crop is downloaded, from NOIRLab's file host"
assert_contains "$out" "NOIRLab has no 4K desktop version of iotw9002a: not used" "a picture without a desktop crop is skipped"
assert_contains "$out" "NOIRLab's picture iotw9003a is 2560 x 1440, under 4K (3840 x 2160): not used" "a crop under 4K is measured and refused"
assert_file_not_contains "$CURL_LOG" "elsewhere\|9001a" "an item on another site, an item that is not of the week and the feed's enclosures are never followed"
assert_file_not_contains "$CURL_LOG" "bing.com" "Bing is not contacted on a space day that worked"
assert_contains "$out" "2027-01-01 → The fourth picture (NOIRLab Image of the Week, CC BY 4.0, https://noirlab.edu/public/images/iotw9004a/)" "the output gives the title on one line, the licence and the picture's page"
run_on 2027-01-01 --status
assert_contains "$out" "Today (2027-01-01): The fourth picture, from noirlab" "--status says where today's picture is from"
assert_contains "$out" "https://noirlab.edu/public/images/iotw9004a/" "and gives its page"

RUN_WITH="$BASH" run_on 2027-01-03
assert_file_exists "$DAILY/2027-01-03-noirlab-iotw9005a.jpg" "the next space day takes the next picture, one larger than 4K (and under the suite's own bash)"
assert_file_not_contains "$CURL_LOG" "iotw9002a\|iotw9003a\|iotw9004a" "the pictures refused and the one used are not downloaded again"
run_on 2027-01-05
assert_file_exists "$DAILY/2027-01-05-noirlab-iotw9006a.jpg" "a page address on https is followed as well"

bing_json "/th?id=OHR.StandIn_EN-US0000000011"
run_on 2027-01-07
assert_eq "$rc" "0" "a space day with nothing unused left exits 0"
assert_contains "$out" "NOIRLab has no 4K picture left that has not been used" "says NOIRLab has none left"
assert_file_exists "$DAILY/2027-01-07-bing.jpg" "and Bing stands in"

bing_json "/th?id=OHR.StandIn_EN-US0000000012"
FAKE_NOIRLAB_DOWN=1 run_on 2027-01-09
assert_contains "$out" "NOIRLab did not answer" "with NOIRLab down on a space day, it says so"
assert_file_exists "$DAILY/2027-01-09-bing.jpg" "and Bing stands in"

nl_feed "$(nl_item "A new week" "$PAGE/iotw9007a/" x8)" "$(nl_item "The last one" "$PAGE/iotw9006a/" x7)"
cp "$FIX/4k.jpg" "$FIX/nl-iotw9007a"
FAKE_BING_DOWN=1 run_on 2027-01-10
assert_eq "$rc" "0" "with Bing down on a Bing day exits 0"
assert_file_exists "$DAILY/2027-01-10-noirlab-iotw9007a.jpg" "and NOIRLab stands in with the week's new picture"

run_on 2027-01-12
assert_eq "$rc" "0" "a Bing day on which Bing's picture has not changed exits 0"
assert_contains "$out" "nothing new yet" "and waits for the next run"
assert_file_not_contains "$CURL_LOG" "noirlab" "without turning to NOIRLab: not yet is not a failure"
assert_count "$SETTER_LOG" "." "0" "and without touching the desktop"

nl_feed "$(nl_item "Next week" "$PAGE/iotw9008a/" x9)"
cp "$FIX/4k.jpg" "$FIX/nl-iotw9008a"
FAKE_NOIRLAB_OFFLINE=1 run_on 2027-01-13 --source noirlab
assert_eq "$rc" "1" "a picture that cannot be downloaded exits 1"
assert_contains "$out" "NOIRLab's picture iotw9008a could not be downloaded" "and says so"
run_on 2027-01-13 --source noirlab
assert_file_exists "$DAILY/2027-01-13-noirlab-iotw9008a.jpg" "and it is tried again once the network is back: only a refusal is remembered"
assert_file_not_contains "$CURL_LOG" "bing.com" "--source noirlab does not fall back to Bing"

echo "not a feed" > "$FIX/noirlab.xml"
run_on 2027-01-15 --source noirlab
assert_eq "$rc" "1" "a feed that is not XML exits 1"
assert_contains "$out" "NOIRLab's feed was not in the shape expected" "and says so"
assert_eq "$(requests)" "1" "and nothing more is asked for"
nl_feed ""
run_on 2027-01-15 --source noirlab
assert_eq "$rc" "1" "a feed with no pictures exits 1"
assert_eq "$(requests)" "1" "and nothing more is asked for"

section "skipping a picture"

# The space pictures are on from the section above.
TAB=$'\t'
nl_feed "$(nl_item "Skip me" "$PAGE/iotw9101a/" s1)" "$(nl_item "Keep me" "$PAGE/iotw9102a/" s2)"
cp "$FIX/4k.jpg" "$FIX/nl-iotw9101a"
cp "$FIX/4k.jpg" "$FIX/nl-iotw9102a"
bing_json "/th?id=OHR.SkipBing_EN-US0000000040" "A Bing day to skip"
run_on 2027-02-01
assert_file_exists "$DAILY/2027-02-01-bing.jpg" "a Bing day has its picture"

run_on 2027-02-01 --skip
assert_eq "$rc" "0" "--skip exits 0"
assert_eq "$(readlink "$LINK")" "$DAILY/2027-02-01-noirlab-iotw9101a.jpg" "a space picture not shown yet takes its place"
assert_file_contains "$SETTER_LOG" "^desktoppr $DAILY/2027-02-01-noirlab-iotw9101a.jpg$" "on every screen"
assert_file_not_exists "$DAILY/2027-02-01-bing.jpg" "the skipped picture is deleted, so pick and list no longer offer it"
assert_file_contains "$DAILY/seen.tsv" "^-${TAB}bing${TAB}OHR.SkipBing_EN-US0000000040${TAB}${TAB}${TAB}skipped$" "and remembered as skipped"
assert_contains "$out" "skipped 2027-02-01-bing.jpg (A Bing day to skip): it will not be used again" "the output says what was skipped"
run_on 2027-02-01 --status
assert_contains "$out" "Today (2027-02-01): Skip me, from noirlab" "--status shows the fresh picture as today's"
run_on 2027-02-01
assert_eq "$(requests)" "0" "a later run that day keeps it and contacts nobody"
run_on 2027-02-01 --help
assert_contains "$out" "--skip" "--help explains --skip"

run_on 2027-02-01 --skip
assert_eq "$(readlink "$LINK")" "$DAILY/2027-02-01-noirlab-iotw9102a.jpg" "skipping a space picture brings the next one"
assert_file_not_exists "$DAILY/2027-02-01-noirlab-iotw9101a.jpg" "and deletes the skipped one"

run_on 2027-02-01 --force --source bing
assert_eq "$rc" "1" "--force does not bring back a skipped Bing picture"
assert_contains "$out" "one you skipped" "and says why"
assert_eq "$(requests)" "1" "it is not downloaded again"
run_on 2027-02-01 --force --source noirlab
assert_file_not_contains "$CURL_LOG" "iotw9101a" "nor a skipped space picture"
assert_eq "$(readlink "$LINK")" "$DAILY/2027-02-01-noirlab-iotw9102a.jpg" "--force takes the newest that was not skipped"

before=$(readlink "$LINK")
run_on 2027-02-01 --skip
assert_eq "$rc" "1" "with nothing fresh anywhere, --skip exits 1"
assert_contains "$out" "so 2027-02-01-noirlab-iotw9102a.jpg stays" "says the picture stays"
assert_contains "$out" "dotfiles theme bg pick" "and points to the picker"
assert_count "$SETTER_LOG" "." "0" "the desktop is left alone"
assert_eq "$(readlink "$LINK")" "$before" "and the recorded choice"
assert_file_exists "$before" "the picture is kept"
assert_file_not_contains "$DAILY/seen.tsv" "iotw9102a${TAB}${TAB}${TAB}skipped" "and not remembered as skipped"

mkdir -p "$HOME/Pictures"
cp "$FIX/4k.jpg" "$HOME/Pictures/mine.jpg"
ln -nsf "$HOME/Pictures/mine.jpg" "$LINK"
run_on 2027-02-01 --skip
assert_eq "$rc" "1" "--skip with a picture of your own up exits 1"
assert_contains "$out" "not on a picture of the day (mine.jpg)" "and says so"
assert_eq "$(requests)" "0" "contacts nobody"
assert_file_exists "$HOME/Pictures/mine.jpg" "and deletes nothing"
ln -nsf "$before" "$LINK"

bash "$MOCK/bin/dotfiles-toggle" daily-space off >/dev/null
bing_json "/th?id=OHR.SkipAlone_EN-US0000000041" "Bing alone"
run_on 2027-02-03
assert_file_exists "$DAILY/2027-02-03-bing.jpg" "with daily-space off, the day has Bing's picture"
run_on 2027-02-03 --skip
assert_eq "$rc" "1" "with daily-space off --skip has only Bing, with nothing fresh: exits 1"
assert_file_not_contains "$CURL_LOG" "noirlab" "and NOIRLab is not contacted"
assert_file_exists "$DAILY/2027-02-03-bing.jpg" "and the picture stays"
bash "$MOCK/bin/dotfiles-toggle" daily-space on >/dev/null

run_on 2027-02-03 --skip --force
assert_eq "$rc|$(requests)" "1|0" "--skip with --force exits 1 and contacts nobody"
run_on 2027-02-03 --source bing --skip
assert_eq "$rc|$(requests)" "1|0" "--skip with --source exits 1 and contacts nobody"
bash "$MOCK/bin/dotfiles-toggle" background off >/dev/null
run_on 2027-02-03 --skip
assert_eq "$rc|$(requests)" "0|0" "with the background toggle off, --skip exits 0 and contacts nobody"
assert_file_exists "$DAILY/2027-02-03-bing.jpg" "and deletes nothing"
bash "$MOCK/bin/dotfiles-toggle" background on >/dev/null

section "where pictures come from"

# Bing's editors and NOIRLab's staff choose their pictures. A site of user
# uploads searched by a keyword returns whatever its uploaders tagged with
# that word, so it is no source for this: every request the suite saw went
# to Bing, NOIRLab's feed or NOIRLab's desktop crops.
assert_eq "$(/usr/bin/grep -Evc '^https://www\.bing\.com/|^https://noirlab\.edu/public/images/iotw/feed/$|^https://storage\.noirlab\.edu/media/archives/images/desktopwallpaperuhd/iotw[0-9]+[a-z]*\.jpg$' "$CURL_ALL" || true)" "0" "no site but Bing and NOIRLab was contacted, in any run"
run_on 2026-12-13 --status
assert_not_contains "$out" "Wallhaven" "--status names no other source"
run_on 2026-12-13 --source wallhaven
assert_eq "$rc" "1" "--source wallhaven is refused"
assert_contains "$out" "there is: bing noirlab" "and the output names the sources there are"
assert_eq "$(requests)" "0" "and nothing is contacted"
