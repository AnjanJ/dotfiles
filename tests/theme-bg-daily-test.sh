#!/usr/bin/env bash
# doc: Daily background — `dotfiles theme bg daily` under `/bin/bash` 3.2 against a fake `curl`, `launchctl` and setter: Bing's picture of the day is fetched once per day, measured, and set; a space picture from Wallhaven takes every other day (never the same twice, its listing's size not trusted, only its own image host followed, each source standing in when the other fails, never contacted with `daily-space` off); only 3840 x 2160 or larger is accepted (a smaller picture, a tall one and a file that is not an image are deleted and the desktop left alone); an unchanged picture waits for the next run; a reply in an unexpected shape is not followed; nothing is fetched with the background toggle off; the newest 30 are kept; a later run brings a screen still on an older picture of the day or macOS's default up to date and leaves a screen given another picture alone; `--install`, `--remove` and `--status` manage the LaunchAgent; the background job never asks System Events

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
# serves. FAKE_BING_DOWN, FAKE_WALLHAVEN_DOWN: that site answers with an
# error. Wallhaven's search pages are wallhaven-<page>.json and its files
# wh-<id>; a file with no fixture is one the command should never ask for.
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
    https://wallhaven.cc/*|https://w.wallhaven.cc/*) [[ -z "${FAKE_WALLHAVEN_DOWN:-}" ]] || exit 22 ;;
esac
case "$url" in
    https://www.bing.com/HPImageArchive.aspx\?*) cat "$FIX/bing.json" ;;
    https://www.bing.com/th\?id=*_UHD.jpg) cp "$FIX/${FAKE_BING_IMAGE:-4k.jpg}" "$out" ;;
    https://wallhaven.cc/api/v1/search\?*) cat "$FIX/wallhaven-${url##*page=}.json" ;;
    https://w.wallhaven.cc/full/*)
        id="${url##*/wallhaven-}"
        cp "$FIX/wh-${id%.*}" "$out"
        ;;
    *) exit 22 ;;
esac
F
# desktoppr with arguments sets a picture (logged); without any it prints
# what each screen shows, one path per line, here from $SHOWN.
export SHOWN="$TEST_TMP/shown.txt"
: > "$SHOWN"
make_desktoppr() {
    printf '#!/bin/bash\nif [[ $# -eq 0 ]]; then cat "%s"; else echo "desktoppr $*" >> "%s"; fi\n' "$SHOWN" "$SETTER_LOG" > "$STUB/desktoppr"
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

# Bing alone first: with daily-space off Wallhaven must never be contacted,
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
assert_contains "$out" "Space pictures from Wallhaven: off" "--status says space pictures are off"
FAKE_BING_DOWN=1 run_on 2026-12-13
assert_eq "$rc" "1" "with daily-space off and Bing down exits 1"
assert_file_not_contains "$CURL_ALL" "wallhaven" "with daily-space off Wallhaven was never contacted, in any run so far"

section "screens the first run missed"

# macOS sets a picture on the Space a screen has in front at that moment, so
# a later run finds screens still on an older picture and brings them up to
# date. 2026-12-13 gets a picture first.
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

section "a space picture every other day"

bash "$MOCK/bin/dotfiles-toggle" daily-space on >/dev/null
order() { DOTFILES_DAILY_TODAY="$1" /bin/bash "$T" --status | sed -n "s/^Today's sources, first choice first: //p"; }
assert_eq "$(order 2026-12-31)|$(order 2027-01-01)|$(order 2027-01-02)|$(order 2027-01-03)" \
    "bing wallhaven|wallhaven bing|bing wallhaven|wallhaven bing" "the two sources take turns day by day, across the end of a year"
assert_eq "$(order 2028-02-28)|$(order 2028-02-29)|$(order 2028-03-01)" \
    "bing wallhaven|wallhaven bing|bing wallhaven" "and across a leap day"

# What Wallhaven lists: a flat graphic (too small a file), one it says is
# 1920 x 1080, one on another host, one whose file is smaller than it says,
# then two fit to use.
entry() { printf '{"id":"%s","path":"%s","dimension_x":%s,"dimension_y":%s,"file_size":%s,"file_type":"%s"}' "$@"; }
HOST="https://w.wallhaven.cc/full"
printf '{"data":[%s,%s,%s,%s,%s,%s],"meta":{"last_page":2}}\n' \
    "$(entry tiny01 "$HOST/ti/wallhaven-tiny01.png" 3840 2160 21043 image/png)" \
    "$(entry small1 "$HOST/sm/wallhaven-small1.jpg" 1920 1080 2000000 image/jpeg)" \
    "$(entry other1 "https://elsewhere.example/full/ot/wallhaven-other1.jpg" 3840 2160 2000000 image/jpeg)" \
    "$(entry liar01 "$HOST/li/wallhaven-liar01.jpg" 3840 2160 2000000 image/jpeg)" \
    "$(entry good01 "$HOST/go/wallhaven-good01.jpg" 3840 2160 3000000 image/jpeg)" \
    "$(entry good02 "$HOST/go/wallhaven-good02.png" 6144 3456 9000000 image/png)" > "$FIX/wallhaven-1.json"
printf '{"data":[%s],"meta":{"last_page":2}}\n' "$(entry good03 "$HOST/go/wallhaven-good03.jpg" 3840 2160 3000000 image/jpeg)" > "$FIX/wallhaven-2.json"
cp "$FIX/1440p.jpg" "$FIX/wh-liar01"
cp "$FIX/4k.jpg" "$FIX/wh-good01"
cp "$FIX/6k.png" "$FIX/wh-good02"
cp "$FIX/4k.jpg" "$FIX/wh-good03"
SEARCH="https://wallhaven.cc/api/v1/search?q=space&categories=100&purity=100&atleast=3840x2160&ratios=16x9&sorting=toplist&topRange=1y"

bing_json "/th?id=OHR.NotToday_EN-US0000000010"
run_on 2027-01-01
assert_eq "$rc" "0" "a space day exits 0"
assert_file_contains "$CURL_LOG" "^dotfiles-daily-background $SEARCH&page=1$" "Wallhaven is searched for space: general, safe only, 16:9, 4K or larger, the year's most favourited"
assert_file_exists "$DAILY/2027-01-01-wallhaven-good01.jpg" "the first picture fit to use is kept under the day's date"
assert_eq "$(size_of "$DAILY/2027-01-01-wallhaven-good01.jpg")" "3840 x 2160" "and it measures 4K"
assert_file_contains "$SETTER_LOG" "^desktoppr $DAILY/2027-01-01-wallhaven-good01.jpg$" "it is put on every screen"
assert_contains "$out" "Wallhaven's picture liar01 is 2560 x 1440, under 4K (3840 x 2160): not used" "a file smaller than its listing claims is measured and refused"
assert_file_not_contains "$CURL_LOG" "tiny01\|small1\|elsewhere" "a small file, a listing under 4K and a file on another host are never downloaded"
assert_file_not_contains "$CURL_LOG" "bing.com" "Bing is not contacted on a space day that worked"
run_on 2027-01-01 --status
assert_contains "$out" "Today (2027-01-01): A space picture, from wallhaven" "--status says where today's picture is from"
assert_contains "$out" "https://wallhaven.cc/w/good01" "and gives its page"

RUN_WITH="$BASH" run_on 2027-01-03
assert_file_exists "$DAILY/2027-01-03-wallhaven-good02.png" "the next space day takes the next picture, a PNG larger than 4K (and under the suite's own bash)"
assert_file_not_contains "$CURL_LOG" "liar01\|good01" "the refused picture and the used one are not downloaded again"
run_on 2027-01-05
assert_file_exists "$DAILY/2027-01-05-wallhaven-good03.jpg" "when a page has nothing left, the next page is searched"
assert_file_contains "$CURL_LOG" "$SEARCH&page=2$" "page 2 is asked for"

bing_json "/th?id=OHR.StandIn_EN-US0000000011"
run_on 2027-01-07
assert_eq "$rc" "0" "a space day with nothing unused left exits 0"
assert_contains "$out" "no 4K 'space' picture left" "says Wallhaven has none left"
assert_file_exists "$DAILY/2027-01-07-bing.jpg" "and Bing stands in"

bing_json "/th?id=OHR.StandIn_EN-US0000000012"
FAKE_WALLHAVEN_DOWN=1 run_on 2027-01-09
assert_file_exists "$DAILY/2027-01-09-bing.jpg" "with Wallhaven down on a space day, Bing stands in"

printf '{"data":[%s],"meta":{"last_page":1}}\n' "$(entry good04 "$HOST/go/wallhaven-good04.jpg" 3840 2160 3000000 image/jpeg)" > "$FIX/wallhaven-1.json"
cp "$FIX/4k.jpg" "$FIX/wh-good04"
FAKE_BING_DOWN=1 run_on 2027-01-10
assert_eq "$rc" "0" "with Bing down on a Bing day exits 0"
assert_file_exists "$DAILY/2027-01-10-wallhaven-good04.jpg" "and Wallhaven stands in"

run_on 2027-01-12
assert_eq "$rc" "0" "a Bing day on which Bing's picture has not changed exits 0"
assert_contains "$out" "nothing new yet" "and waits for the next run"
assert_file_not_contains "$CURL_LOG" "wallhaven" "without turning to Wallhaven: not yet is not a failure"
assert_count "$SETTER_LOG" "." "0" "and without touching the desktop"

DOTFILES_DAILY_WALLHAVEN_QUERY='space&purity=111' run_on 2027-01-13 --source wallhaven
assert_eq "$rc" "1" "a search with more than letters, digits and spaces exits 1"
assert_eq "$(requests)" "0" "and is never sent"
printf '{"data":[],"meta":{"last_page":1}}\n' > "$FIX/wallhaven-1.json"
DOTFILES_DAILY_WALLHAVEN_QUERY='deep space' run_on 2027-01-13 --source wallhaven
assert_file_contains "$CURL_LOG" "search?q=deep+space&" "a search of two words is sent with a + between them"
assert_eq "$rc" "1" "a search with no results exits 1"
assert_file_not_contains "$CURL_LOG" "bing.com" "--source wallhaven does not fall back to Bing"
