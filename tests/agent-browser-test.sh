#!/usr/bin/env bash
# doc: Agent browser — `dotfiles agent browser` under `/bin/bash` 3.2 against a fake `open` and a fixture Chrome data folder: a Mac whose Chrome has no profile named Claude gets a `Claude` folder holding only a Preferences that names it and Chrome opened on it with the extension's page, a profile already named Claude (in any folder) is left alone, a `Claude` folder Chrome lists under another name or one that names another profile is refused, a second run finishes a folder Chrome never opened, Local State is never written, and a Mac without Chrome or jq changes nothing; `install.sh` runs it only with `--agent-browser`, `DOTFILES_AGENT_BROWSER=yes` or the answers file

# ============================================
# AGENT BROWSER TEST SUITE
# ============================================
# Runs bin/dotfiles-agent-browser with Chrome's data folder and the folders
# searched for the app pointed into the temporary HOME, and `open` replaced
# by a logger: no real Chrome is started and no real profile is read.
# Usage: tests/run agent-browser   (or /opt/homebrew/bin/bash tests/agent-browser-test.sh)
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

T="$ROOT/bin/dotfiles-agent-browser"
URL="https://chromewebstore.google.com/detail/claude/fcoeoabgfenejglbffodgkkbkcdhcgfn"

command -v jq >/dev/null 2>&1 || fail "jq is installed" "this suite reads the fixture with it"

FAKEBIN="$HOME/fakebin"
mkdir -p "$FAKEBIN"
export FAKE_OPEN_LOG="$HOME/open.log"

# `open` logs each argument in brackets, so an argument holding a space is
# told apart from two. FAKE_OPEN_FAIL makes it fail, as it does for an app
# macOS cannot start.
cat > "$FAKEBIN/open" <<'F'
#!/usr/bin/env bash
printf '[%s]' "$@" >> "$FAKE_OPEN_LOG"
printf '\n' >> "$FAKE_OPEN_LOG"
[[ -z "${FAKE_OPEN_FAIL:-}" ]]
F
chmod +x "$FAKEBIN/open"
export PATH="$FAKEBIN:$PATH"

APPS="$HOME/apps"
export DOTFILES_CHROME_APP_DIRS="$APPS:$HOME/elsewhere"
export DOTFILES_CHROME_DATA_DIR="$HOME/chrome-data"
DATA="$DOTFILES_CHROME_DATA_DIR"
LAUNCH="^\[-na\]\[Google Chrome\]\[--args\]\[--user-data-dir=$DATA\]\[--profile-directory=Claude\]\[$URL\]$"

# fresh [installed|missing]: an empty data folder, an empty log, and Chrome
# installed or not.
fresh() {
    rm -rf "$DATA" "$APPS"
    : > "$FAKE_OPEN_LOG"
    mkdir -p "$APPS"
    [[ "${1:-installed}" == "missing" ]] || mkdir -p "$APPS/Google Chrome.app"
}

# run [args...]: run the command under /bin/bash 3.2; sets rc and out.
run() {
    set +e
    out=$(/bin/bash "$T" "$@" 2>&1)
    rc=$?
    set -e
}

# local_state <json>: Chrome's profile list, with a folder for every profile.
local_state() {
    mkdir -p "$DATA"
    printf '%s\n' "$1" > "$DATA/Local State"
    local dir
    while IFS= read -r dir; do
        mkdir -p "$DATA/$dir"
    done < <(jq -r '.profile.info_cache | keys[]' "$DATA/Local State")
}

section "a Mac whose Chrome has never run"

fresh
run
assert_eq "$rc" "0" "exits 0"
assert_eq "$(jq -c . "$DATA/Claude/Preferences")" '{"profile":{"name":"Claude"}}' "Claude/Preferences holds the profile's name and nothing else"
assert_eq "$(ls -A "$DATA/Claude")" "Preferences" "nothing else is put in the folder"
assert_perm "$DATA/Claude" "700" "the folder is private, as Chrome makes its own"
assert_perm "$DATA/Claude/Preferences" "600" "so is the file"
assert_file_contains "$FAKE_OPEN_LOG" "$LAUNCH" "Chrome is opened on the folder, as a new instance, with the extension's page"
assert_count "$FAKE_OPEN_LOG" "." "1" "Chrome is opened once"
assert_file_not_exists "$DATA/Local State" "Local State is left for Chrome to write"
assert_contains "$out" "$URL" "the output gives the extension's address"
assert_contains "$out" "claude --chrome" "the output says how to start Claude Code with it"

section "a Chrome with other profiles"

fresh
local_state '{"profile":{"info_cache":{"Default":{"name":"Personal"},"Profile 1":{"name":"Claude Sandbox"}}}}'
before=$(shasum "$DATA/Local State")
run
assert_eq "$rc" "0" "exits 0"
assert_file_exists "$DATA/Claude/Preferences" "a name that only starts with Claude does not count: the profile is made"
assert_file_contains "$FAKE_OPEN_LOG" "$LAUNCH" "Chrome is opened on it"
assert_eq "$(shasum "$DATA/Local State")" "$before" "Local State is not written"
assert_eq "$(find "$DATA/Default" "$DATA/Profile 1" -type f | wc -l | tr -d ' ')" "0" "the other profiles' folders are not written to"

section "the default data folder"

fresh
run_default() {
    set +e
    out=$(env -u DOTFILES_CHROME_DATA_DIR /bin/bash "$T" 2>&1)
    rc=$?
    set -e
}
run_default
assert_eq "$rc" "0" "exits 0"
assert_file_exists "$HOME/Library/Application Support/Google/Chrome/Claude/Preferences" "without the override the folder is made in Chrome's own data folder"
assert_file_contains "$FAKE_OPEN_LOG" "^\[-na\]\[Google Chrome\]\[--args\]\[--profile-directory=Claude\]\[$URL\]$" "and Chrome is not given a data folder"
rm -rf "$HOME/Library"

section "a profile named Claude is already there"

fresh
local_state '{"profile":{"info_cache":{"Default":{"name":"Personal"},"Profile 3":{"name":"Claude"}}}}'
run
assert_eq "$rc" "0" "exits 0"
assert_contains "$out" "already has a profile named Claude (folder: Profile 3)" "says which folder holds it"
assert_dir_not_exists "$DATA/Claude" "no second profile is made"
assert_count "$FAKE_OPEN_LOG" "." "0" "Chrome is not opened"

section "a second run before Chrome has listed the profile"

fresh
run
: > "$FAKE_OPEN_LOG"
printf '{"profile":{"name":"Claude"},"kept":true}\n' > "$DATA/Claude/Preferences"
run
assert_eq "$rc" "0" "exits 0"
assert_file_contains "$DATA/Claude/Preferences" '"kept":true' "the Preferences already there is not rewritten"
assert_file_contains "$FAKE_OPEN_LOG" "$LAUNCH" "Chrome is opened on the folder again"

section "a Claude folder that is some other profile"

fresh
local_state '{"profile":{"info_cache":{"Default":{"name":"Personal"},"Claude":{"name":"Person 1"}}}}'
run
assert_eq "$rc" "1" "a folder Chrome lists under another name exits 1"
assert_contains "$out" "holds a profile named 'Person 1'" "and names the profile"
assert_contains "$out" "Rename it to Claude" "and says what to do"
assert_file_not_exists "$DATA/Claude/Preferences" "its folder is not written to"
assert_count "$FAKE_OPEN_LOG" "." "0" "Chrome is not opened"

fresh
mkdir -p "$DATA/Claude"
printf '{"profile":{"name":"Work"}}\n' > "$DATA/Claude/Preferences"
run
assert_eq "$rc" "1" "a folder whose Preferences names another profile exits 1"
assert_contains "$out" "already holds a profile named 'Work'" "and names the profile"
assert_file_contains "$DATA/Claude/Preferences" '"name":"Work"' "its Preferences is left as it was"
assert_count "$FAKE_OPEN_LOG" "." "0" "Chrome is not opened"

section "what is missing"

fresh missing
run
assert_eq "$rc" "1" "without Chrome exits 1"
assert_contains "$out" "Google Chrome is not installed" "without Chrome says so"
assert_dir_not_exists "$DATA" "without Chrome nothing is written"
assert_count "$FAKE_OPEN_LOG" "." "0" "without Chrome nothing is opened"

fresh missing
mkdir -p "$HOME/elsewhere/Google Chrome.app"
run
assert_eq "$rc" "0" "Chrome in the second folder searched is found"
rm -rf "$HOME/elsewhere"

# The system jq cannot be removed, so a Mac without jq is a PATH that has
# neither it nor Homebrew's. The command needs nothing else to get this far.
fresh
set +e
out=$(PATH="$HOME/nojq:/usr/sbin:/sbin" /bin/bash "$T" 2>&1)
rc=$?
set -e
assert_eq "$rc" "1" "without jq exits 1"
assert_contains "$out" "needs jq" "without jq says so"
assert_dir_not_exists "$DATA" "without jq nothing is written"

fresh
local_state '{"profile":{"info_cache":{"Default":{"name":"Personal"}}}}'
echo "not json" > "$DATA/Local State"
run
assert_eq "$rc" "1" "a Local State that is not JSON exits 1"
assert_contains "$out" "could not read" "a Local State that is not JSON is reported"
assert_dir_not_exists "$DATA/Claude" "and no profile is made on a guess"

fresh
FAKE_OPEN_FAIL=1 run
assert_eq "$rc" "1" "Chrome failing to open exits 1"
assert_contains "$out" "the profile folder is ready" "and says the folder is ready for the next start"

section "arguments"

fresh
run --help
assert_eq "$rc" "0" "--help exits 0"
assert_contains "$out" "Personal and opt-in" "--help prints the header"
assert_count "$FAKE_OPEN_LOG" "." "0" "--help opens nothing"
run --force
assert_eq "$rc" "1" "an unknown option exits 1"
assert_dir_not_exists "$DATA" "an unknown option writes nothing"

section "install.sh"

# The patterns below are install.sh's own text, variables and all.
# shellcheck disable=SC2016
{
    INSTALL="$ROOT/install.sh"
    assert_file_contains "$INSTALL" '^INSTALL_AGENT_BROWSER=false$' "the step is off unless asked"
    assert_file_contains "$INSTALL" '^        --agent-browser) INSTALL_AGENT_BROWSER=true; shift ;;$' "--agent-browser switches it on"
    assert_file_contains "$INSTALL" '^\[\[ "${DOTFILES_AGENT_BROWSER:-}" == "yes" \]\] && INSTALL_AGENT_BROWSER=true$' "so does DOTFILES_AGENT_BROWSER=yes"
    step=$(sed -n '/^if \[\[ "$INSTALL_AGENT_BROWSER" == true \]\]; then/,/^fi/p' "$INSTALL")
    assert_contains "$step" 'bash "$DOTFILES_DIR/bin/dotfiles-agent-browser"' "the step runs the command"
    assert_contains "$step" "|| print_warning" "a failure warns and the install goes on"
}
