#!/usr/bin/env bash
# doc: Default app — `dotfiles default app` under /bin/bash with a stubbed `swift`: what opens `.csv` and `.tsv` is shown, `--set` hands them to Sublime Text, does nothing (and asks macOS nothing) when they are already right or the app is not installed, gives up after `--timeout` when the confirmation dialog goes unanswered, reports a refusal; the Swift helper type-checks; install runs it inside the macOS defaults step
# ============================================
# DEFAULT APP SUITE — bin/dotfiles-default-app
# ============================================
# The command reads and sets default apps through scripts/default-app.swift.
# Here `swift` is a stub that keeps the "defaults" in files, can stall the
# way the real call does while macOS waits for the user to confirm, and
# can refuse. The real helper is only type-checked: running it would
# change this machine's default apps and raise a system dialog.
# Usage: tests/run default-app   (or /opt/homebrew/bin/bash tests/default-app-test.sh)
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

CMD="$ROOT/bin/dotfiles-default-app"
STUB="$TEST_TMP/stub"
DEFAULTS="$TEST_TMP/defaults"   # one file per extension: the app that opens it
CALLS="$TEST_TMP/swift-calls.log"
APP="$TEST_TMP/Applications/Sublime Text.app"
mkdir -p "$STUB" "$DEFAULTS"
: > "$CALLS"

cat > "$STUB/swift" <<EOF
#!/bin/bash
shift   # the helper's path
mode="\$1"; shift
echo "\$mode \$*" >> "$CALLS"
case "\$mode" in
    get)
        for ext in "\$@"; do
            printf '%s\t%s\n' "\$ext" "\$(cat "$DEFAULTS/\$ext" 2>/dev/null || echo -)"
        done
        ;;
    set)
        app="\$1"; shift
        [[ -n "\${SWIFT_STALL:-}" ]] && sleep 30
        for ext in "\$@"; do
            if [[ -n "\${SWIFT_REFUSE:-}" ]]; then
                printf '%s\tfailed: the user declined\n' "\$ext"
            else
                echo "\$app" > "$DEFAULTS/\$ext"
                printf '%s\tok\n' "\$ext"
            fi
        done
        [[ -z "\${SWIFT_REFUSE:-}" ]]
        ;;
esac
EOF
chmod +x "$STUB/swift"

# Under the stock bash, as install.sh may run it. SUBLIME_APP names the
# stand-in app; base-test.sh points it at nothing by default.
run() { PATH="$STUB:$PATH" SUBLIME_APP="$APP" /bin/bash "$CMD" "$@" 2>&1; }
set_calls() { /usr/bin/grep -c '^set ' "$CALLS" || true; }

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║   Default App Tests                                       ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

section "Sublime Text not installed"
echo "/Applications/Numbers.app" > "$DEFAULTS/csv"
echo "/Applications/Numbers.app" > "$DEFAULTS/tsv"
out=$(run)
assert_contains "$out" ".csv  Numbers  (this setup uses Sublime Text)" "the current app is shown"
assert_contains "$out" "Sublime Text is not installed." "and that the app is missing"
out=$(run --set); rc=$?
assert_eq "$rc" "0" "--set without the app exits 0"
assert_contains "$out" "is not installed" "says why it changed nothing"
assert_eq "$(set_calls)" "0" "and asks macOS for nothing"

section "show"
mkdir -p "$APP"
out=$(run)
assert_contains "$out" ".tsv  Numbers  (this setup uses Sublime Text)" "another app is named beside what the setup wants"
assert_contains "$out" "Run: dotfiles default app --set" "with the command that changes it"
rm -f "$DEFAULTS/tsv"
assert_contains "$(run)" ".tsv  nothing" "an extension with no app is reported as such"

section "--set"
out=$(run --set); rc=$?
assert_eq "$rc" "0" "--set exits 0 once both extensions follow"
assert_contains "$out" "If macOS asks you to confirm" "the dialog is announced before the call"
assert_contains "$out" ".csv and .tsv now open with Sublime Text" "the change is confirmed by reading it back"
assert_eq "$(cat "$DEFAULTS/csv")" "$APP" ".csv was given to the app"
assert_eq "$(cat "$DEFAULTS/tsv")" "$APP" "and .tsv"
assert_file_contains "$CALLS" "^set $APP csv tsv$" "one call covers both extensions"
out=$(run)
assert_not_contains "$out" "this setup uses" "show no longer flags either extension"
before=$(set_calls)
out=$(run --set)
assert_contains "$out" "already open with Sublime Text" "a second --set finds nothing to do"
assert_eq "$(set_calls)" "$before" "and does not call macOS again, so no dialog on a re-run"

section "the dialog goes unanswered"
echo "/Applications/Numbers.app" > "$DEFAULTS/csv"
started=$SECONDS
rc=0
out=$(SWIFT_STALL=1 run --set --timeout 1) || rc=$?
assert_eq "$rc" "1" "an unanswered change exits 1"
assert_contains "$out" "No answer after 1s" "says it stopped waiting"
assert_contains "$out" "dotfiles default app --set" "and how to finish later"
assert_eq "$(( SECONDS - started < 10 ))" "1" "without waiting out the stalled call"
assert_eq "$(cat "$DEFAULTS/csv")" "/Applications/Numbers.app" "nothing was changed"

section "macOS refuses"
rc=0
out=$(SWIFT_REFUSE=1 run --set) || rc=$?
assert_eq "$rc" "1" "a refused change exits 1"
assert_contains "$out" "macOS did not make the change" "and is reported"
assert_contains "$out" ".csv" "with the extension"
assert_contains "$out" "the user declined" "and the reason macOS gave"

section "arguments"
rc=0
out=$(run --timeout soon) || rc=$?
assert_eq "$rc" "1" "a timeout that is not a number is refused"
rc=0
out=$(run --bogus) || rc=$?
assert_eq "$rc" "1" "so is an unknown option"
assert_contains "$out" "Usage: dotfiles default app" "with the usage line"
assert_contains "$(run --help)" "--timeout N" "--help documents --timeout"

section "the pieces around it"
if command -v swiftc >/dev/null 2>&1; then
    assert_succeeds "scripts/default-app.swift type-checks against this SDK" swiftc -typecheck "$ROOT/scripts/default-app.swift"
else
    pass "swiftc is not installed here; the helper's type-check is left to a machine that has it"
fi
assert_succeeds "the command parses under /bin/bash 3.2" /bin/bash -n "$CMD"
# shellcheck disable=SC2016  # the pattern is install.sh's own text, variable name included
defaults_line=$(/usr/bin/grep -n '^if \[\[ "\$APPLY_MACOS_DEFAULTS" == true \]\]; then' "$ROOT/install.sh" | cut -d: -f1)
skipped_line=$(/usr/bin/grep -n 'print_success "macOS defaults skipped"' "$ROOT/install.sh" | cut -d: -f1)
call_line=$(/usr/bin/grep -n 'bin/dotfiles-default-app" --set --timeout' "$ROOT/install.sh" | cut -d: -f1)
assert_eq "$(( ${defaults_line:-0} < ${call_line:-0} && ${call_line:-999999} < ${skipped_line:-0} ))" "1" "install.sh runs it inside the macOS defaults step, so --no-macos-defaults skips it"
