#!/usr/bin/env bash
# doc: Health check — `scripts/health-check.sh` in a fresh HOME with a stubbed bat: a theme cache built by another bat version fails the run with the command that repairs it, a cache the installed bat reads passes, and a bat that is broken for another reason fails without blaming the cache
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
