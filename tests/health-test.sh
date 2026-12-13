#!/usr/bin/env bash
# doc: Health check — `scripts/health-check.sh` in a fresh HOME with a stubbed bat: a theme cache built by another bat version fails the run with the command that repairs it, a cache the installed bat reads passes, and a bat that is broken for another reason fails without blaming the cache; with a stubbed AeroSpace, the old build still running after an upgrade is a warning with the fix, while matching builds, a stopped app and one that doesn't answer raise nothing; AeroSpace switched off passes with the way back (a warning only while it still runs), not installed by choice passes (a warning when `dotfiles update` would install it again), its config is checked in every state, and the login agent passes when current and warns with the fix when missing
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

section "AeroSpace switched off or left out"
# A directory stands in for the app; the flag is the real toggle's.
export DOTFILES_AEROSPACE_APP="$TEST_TMP/Applications/AeroSpace.app"
mkdir -p "$DOTFILES_AEROSPACE_APP"
bash "$ROOT/bin/dotfiles-toggle" aerospace off >/dev/null
out=$(health)
assert_contains "$out" "✓ Aerospace: installed, switched off (dotfiles aerospace on)" "an AeroSpace switched off passes, with the way back"
assert_not_contains "$out" "Aerospace: not running" "and its not running is no warning"
assert_contains "$out" "Aerospace config" "its config is still checked"

touch "$TEST_TMP/aerospace-running"
out=$(health)
assert_contains "$out" "⚠ Aerospace: running though switched off (dotfiles aerospace off quits it)" "one running though switched off is a warning with the fix"
rm -f "$TEST_TMP/aerospace-running"

rm -rf "$DOTFILES_AEROSPACE_APP"
out=$(health)
assert_contains "$out" "✓ Aerospace: not installed, by choice (dotfiles aerospace install)" "one not installed and switched off passes"
assert_not_contains "$out" "✗ Aerospace:" "and the missing app is no failure"
assert_contains "$out" "⚠ Aerospace: dotfiles update will install it again" "unless the update would put it back, which is a warning"
printf '+window-mgmt\n-window-mgmt:aerospace\n' > "$HOME/.dotfiles-packages"
out=$(health)
assert_not_contains "$out" "will install it again" "left out of the packages, the update leaves it alone"
rm -f "$HOME/.dotfiles-packages"
bash "$ROOT/bin/dotfiles-toggle" aerospace on >/dev/null

section "AeroSpace login agent"
export DOTFILES_LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"
out=$(health)
assert_contains "$out" "⚠ AeroSpace login agent: missing or out of date (dotfiles aerospace on, or off, writes it)" "a missing login agent is a warning with the fix"
DOTFILES_DIR="$ROOT" bash -c 'source "$DOTFILES_DIR/scripts/aerospace.sh"; aerospace_agent_write' >/dev/null
out=$(health)
assert_contains "$out" "✓ AeroSpace login agent: in place" "a current login agent passes"
