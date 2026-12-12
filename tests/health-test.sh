#!/usr/bin/env bash
# doc: Health check — `scripts/health-check.sh` in a fresh HOME with a stubbed bat: a theme cache built by another bat version fails the run with the command that repairs it, a cache the installed bat reads passes, and a bat that is broken for another reason fails without blaming the cache; with a stubbed AeroSpace, the old build still running after an upgrade is a warning with the fix, while matching builds, a stopped app and one that doesn't answer raise nothing; and the AeroSpace swipe reported as not installed, not running, running, waiting for Accessibility or off, each with its fix
# ============================================
# HEALTH CHECK SUITE — scripts/health-check.sh
# ============================================
# The real health check in the sandbox HOME; only the lines under test are
# read, since most of the others fail on a machine with nothing installed.
# bat is a stub that behaves like bat after an upgrade: it refuses the
# cache its predecessor built until `bat cache --build`, and runs without
# it under --no-custom-assets.
# Usage: tests/run health   (or /opt/homebrew/bin/bash tests/health-test.sh)
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

STUB="$TEST_TMP/stub"
mkdir -p "$STUB"
cat > "$STUB/bat" <<EOF
#!/bin/bash
[[ "\$1" == "--version" ]] && { echo "bat 9.9.9"; exit 0; }
[[ -f "$TEST_TMP/bat-broken" ]] && exit 1
[[ " \$* " == *" --no-custom-assets "* || -f "$TEST_TMP/bat-cache-current" ]]
EOF
chmod +x "$STUB/bat"

# AeroSpace runs only while $TEST_TMP/aerospace-running exists (any other
# pgrep is the real one), and `aerospace --version` prints the file
# $TEST_TMP/aerospace-version, so the suite never asks this machine's app.
cat > "$STUB/pgrep" <<EOF
#!/bin/bash
if [[ "\${*: -1}" == "AeroSpace" ]]; then
    [[ -f "$TEST_TMP/aerospace-running" ]]
    exit
fi
if [[ "\${*: -1}" == */AerospaceSwipe ]]; then
    [[ -f "$TEST_TMP/aerospace-swipe-running" ]]
    exit
fi
exec /usr/bin/pgrep "\$@"
EOF
cat > "$STUB/aerospace" <<EOF
#!/bin/bash
[[ "\$1" == "--version" ]] && cat "$TEST_TMP/aerospace-version" 2>/dev/null
exit 0
EOF
chmod +x "$STUB/pgrep" "$STUB/aerospace"

# The health check's output without colour codes; its exit code is the
# sandbox's (plenty is missing here), so it is not what these tests read.
health() { { PATH="$STUB:$PATH" bash "$ROOT/scripts/health-check.sh" 2>&1 || true; } | sed $'s/\x1b\\[[0-9;]*m//g'; }

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║   Health Check Tests                                      ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

section "bat's theme cache"
out=$(health)
assert_contains "$out" "✓ bat: installed (bat 9.9.9)" "bat --version passes whatever the cache is"
assert_contains "$out" "✗ bat cache: built by another bat version" "a cache the installed bat refuses fails"
assert_contains "$out" "run: bat cache --build" "with the command that repairs it"

touch "$TEST_TMP/bat-cache-current"
out=$(health)
assert_contains "$out" "✓ bat cache: readable by the installed bat" "a cache the installed bat reads passes"
assert_not_contains "$out" "✗ bat" "and nothing about bat fails"

touch "$TEST_TMP/bat-broken"
out=$(health)
assert_contains "$out" "✗ bat: cannot print a file" "a bat that fails without its cache too still fails the check"
assert_not_contains "$out" "bat cache" "but is not blamed on the cache"

section "AeroSpace build"
# What `aerospace --version` prints: the installed command, then the app.
aerospace_versions() {
    printf 'aerospace CLI client version: %s\nAeroSpace.app server version: %s\n' "$1" "$2" > "$TEST_TMP/aerospace-version"
}
aerospace_versions "0.22.0-Beta 009d1b8c" "0.21.3-Beta d56e1637"
out=$(health)
assert_contains "$out" "⚠ Aerospace: not running" "a stopped AeroSpace is reported as not running"
assert_not_contains "$out" "installed (quit AeroSpace" "and its builds aren't compared"

touch "$TEST_TMP/aerospace-running"
out=$(health)
assert_contains "$out" "✓ Aerospace: running" "a running AeroSpace passes"
assert_contains "$out" "⚠ Aerospace: 0.21.3-Beta running, 0.22.0-Beta installed (quit AeroSpace from its menu-bar icon and open it again)" \
    "the old build still running after an upgrade is a warning, with the fix"

aerospace_versions "0.22.0-Beta 009d1b8c" "0.22.0-Beta 009d1b8c"
out=$(health)
assert_not_contains "$out" "installed (quit AeroSpace" "matching builds raise nothing"

aerospace_versions "0.22.0-Beta 009d1b8c" "Unknown. The server is not responding"
out=$(health)
assert_not_contains "$out" "installed (quit AeroSpace" "an app that doesn't answer isn't a mismatch"

aerospace_versions "0.22.0-Beta 009d1b8c" "0.22.0-Beta 1111aaaa"
out=$(health)
assert_contains "$out" "⚠ Aerospace: 0.22.0-Beta 1111aaaa running, 0.22.0-Beta 009d1b8c installed" \
    "the same version from another build names both builds"
rm -f "$TEST_TMP/aerospace-running"

section "AeroSpace swipe"
swipe_home="$HOME/.local/share/dotfiles/aerospace-swipe"
swipe_pin=$(/usr/bin/sed -n 's/^ASWIPE_COMMIT="\([0-9a-f]*\)"$/\1/p' "$ROOT/scripts/aerospace-swipe.sh")
out=$(health)
assert_contains "$out" "⚠ AeroSpace swipe: not installed (dotfiles sync builds it)" "a swipe that was never built is a warning with the fix"

mkdir -p "$swipe_home/AerospaceSwipe.app/Contents/MacOS"
printf '#!/bin/bash\n' > "$swipe_home/AerospaceSwipe.app/Contents/MacOS/AerospaceSwipe"
chmod +x "$swipe_home/AerospaceSwipe.app/Contents/MacOS/AerospaceSwipe"
echo "$swipe_pin" > "$swipe_home/commit"
out=$(health)
assert_contains "$out" "⚠ AeroSpace swipe: installed, not running (dotfiles restart aerospace-swipe" "one that isn't running is a warning with the fix"

touch "$TEST_TMP/aerospace-swipe-running"
out=$(health)
assert_contains "$out" "✓ AeroSpace swipe: running (${swipe_pin:0:7})" "a running one passes, naming its commit"

mkdir -p "$HOME/.local/state/dotfiles"
echo "Waiting for accessibility permission..." > "$HOME/.local/state/dotfiles/aerospace-swipe.log"
out=$(health)
assert_contains "$out" "⚠ AeroSpace swipe: waiting for Accessibility (System Settings > Privacy & Security > Accessibility" "one still waiting for Accessibility says where to allow it"

mkdir -p "$HOME/.local/state/dotfiles/toggles"
touch "$HOME/.local/state/dotfiles/toggles/aerospace-swipe.off"
out=$(health)
assert_contains "$out" "✓ AeroSpace swipe: off (dotfiles toggle aerospace-swipe on)" "toggled off passes, with how to turn it on"
rm -rf "$swipe_home" "$HOME/.local/state/dotfiles" "$TEST_TMP/aerospace-swipe-running"
echo ""
