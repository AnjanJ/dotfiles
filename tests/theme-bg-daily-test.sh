#!/usr/bin/env bash
# doc: Daily background — `dotfiles theme bg daily` under `/bin/bash` 3.2 against a fake `curl`, `launchctl` and setter: Bing's picture of the day is fetched once per day, measured, and set; only 3840 x 2160 or larger is accepted (a smaller picture, a tall one and a file that is not an image are deleted and the desktop left alone); an unchanged picture waits for the next run; a reply in an unexpected shape is not followed; nothing is fetched with the background toggle off; the newest 30 are kept; `--install`, `--remove` and `--status` manage the LaunchAgent; the background job never asks System Events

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
cp "$ROOT/bin/dotfiles-theme-bg-daily" "$ROOT/bin/dotfiles-theme-bg" "$ROOT/bin/dotfiles-toggle" "$MOCK/bin/"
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
echo "<html>sign in</html>" > "$FIX/page.jpg"
bing_json() {
    printf '{"images":[{"startdate":"20261205","urlbase":"%s","title":"%s","copyright":"A beach (© Someone/Agency)"}]}\n' "$1" "${2:-Life along the water}" > "$FIX/bing.json"
}
bing_json "/th?id=OHR.FirstPicture_EN-US0000000001"

# ── Stand-ins ─────────────────────────────────
STUB="$TEST_TMP/stub"
mkdir -p "$STUB"
export FIX
export CURL_LOG="$TEST_TMP/curl.log" SETTER_LOG="$TEST_TMP/setter.log" LAUNCHCTL_LOG="$TEST_TMP/launchctl.log" LOADED="$TEST_TMP/loaded"
# curl: one line per request, "<client> <address>", then the fixture for that
# address. FAKE_OFFLINE: no network. FAKE_BING_IMAGE: which picture Bing serves.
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
[[ -z "${FAKE_OFFLINE:-}" ]] || exit 6
case "$url" in
    https://www.bing.com/HPImageArchive.aspx\?*) cat "$FIX/bing.json" ;;
    https://www.bing.com/th\?id=*_UHD.jpg) cp "$FIX/${FAKE_BING_IMAGE:-4k.jpg}" "$out" ;;
    *) exit 22 ;;
esac
F
printf '#!/bin/bash\necho "desktoppr $*" >> "%s"\n' "$SETTER_LOG" > "$STUB/desktoppr"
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

# run_on <YYYY-MM-DD> [args…]: the command on that day under /bin/bash 3.2,
# with fresh request and setter logs; sets rc and out.
run_on() {
    local day="$1"
    shift
    : > "$CURL_LOG"
    : > "$SETTER_LOG"
    set +e
    out=$(DOTFILES_DAILY_TODAY="$day" /bin/bash "$T" "$@" 2>&1)
    rc=$?
    set -e
}
requests() { /usr/bin/grep -c . "$CURL_LOG" || true; }
size_of() { sips -g pixelWidth -g pixelHeight "$1" | awk '/pixelWidth/ { w = $2 } /pixelHeight/ { h = $2 } END { print w " x " h }'; }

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
printf '#!/bin/bash\necho "desktoppr $*" >> "%s"\n' "$SETTER_LOG" > "$STUB/desktoppr"
chmod +x "$STUB/desktoppr"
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
