#!/usr/bin/env bash
# doc: Claude settings — `scripts/claude-settings.sh` against a fake repo: the live file generated from the base, Claude Code edits and deletions adopted, a pulled base not undone by a stale live file, both sides changing different keys, `autoMode` and the answer to the dangerous-mode warning kept out of the base and taken out of one that holds them, invalid JSON left alone, a no-op run rewriting nothing; the migration on a machine whose local edits were auto-stashed, both when git applies them to the renamed base and when the pop conflicts; and the tracked base free of `autoMode` and `/Users/` paths, with every file deny rule anchored at `//` or `~/`

# ============================================
# CLAUDE SETTINGS TEST SUITE
# ============================================
# scripts/claude-settings.sh against a fake repo: the live settings.json is
# generated from the tracked settings.base.json, Claude Code's own edits
# are adopted into the base, a base pulled from elsewhere is not undone by
# a stale live file, and machine-local keys (autoMode) never reach the
# base. Also guards the real tracked base: no local keys, no /Users/ paths.
# Usage: tests/run claude-settings   (or /opt/homebrew/bin/bash tests/claude-settings-test.sh)
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command jq

S="$ROOT/scripts/claude-settings.sh"
export DOTFILES_DIR="$TEST_TMP/repo"
export DOTFILES_STATE_DIR="$TEST_TMP/state"
D="$DOTFILES_DIR/.config/claude"
mkdir -p "$D"

render() { /bin/bash "$S" --quiet; }
val() { jq -c "$2" "$1"; }

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║   Claude Settings Tests                                   ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

section "Test 1: First render"
echo '{"model":"opus","idleCompaction":false,"permissions":{"defaultMode":"auto"}}' > "$D/settings.base.json"
render
assert_file_exists "$D/settings.json" "the live file is created from the base"
assert_eq "$(val "$D/settings.json" .model)" '"opus"' "with the base's values"
assert_eq "$(val "$D/settings.json" .idleCompaction)" "false" "false values survive"
touch -t 202001010000 "$D/settings.base.json" "$D/settings.json"
out=$(/bin/bash "$S")
assert_eq "$out" "" "a second render reports nothing"
assert_eq "$(find "$D" -name 'settings*.json' -newer "$TEST_TMP" | wc -l | tr -d ' ')" "0" "and rewrites neither file"
echo ""

section "Test 2: Claude Code edits are adopted, local keys are not"
jq '.model = "fable" | .effortLevel = "high" | .autoMode = {"environment":["/Users/someone/private-project"]}' "$D/settings.json" > "$TEST_TMP/l" && cat "$TEST_TMP/l" > "$D/settings.json"
render
assert_eq "$(val "$D/settings.base.json" .model)" '"fable"' "a changed key is adopted"
assert_eq "$(val "$D/settings.base.json" .effortLevel)" '"high"' "a new key is adopted"
assert_eq "$(val "$D/settings.base.json" 'has("autoMode")')" "false" "autoMode never reaches the base"
assert_file_not_contains "$D/settings.base.json" "/Users/" "nor its paths"
assert_eq "$(val "$D/settings.json" '.autoMode.environment[0]')" '"/Users/someone/private-project"' "the live file keeps autoMode"
# Accepting the --dangerously-skip-permissions warning is this machine's
# answer: tracked, it would silence the warning on every other machine.
jq '.skipDangerousModePermissionPrompt = true' "$D/settings.json" > "$TEST_TMP/l" && cat "$TEST_TMP/l" > "$D/settings.json"
render
assert_eq "$(val "$D/settings.base.json" 'has("skipDangerousModePermissionPrompt")')" "false" "an accepted dangerous-mode warning never reaches the base"
assert_eq "$(val "$D/settings.json" '.skipDangerousModePermissionPrompt')" "true" "and stays accepted on this machine"
# A base that already holds a local key (adopted by a render from before
# the key was local) loses it; the live file keeps its own value.
jq '.skipDangerousModePermissionPrompt = true | .autoMode = {"environment":["from-the-base"]}' "$D/settings.base.json" > "$TEST_TMP/b" && cat "$TEST_TMP/b" > "$D/settings.base.json"
render
assert_eq "$(val "$D/settings.base.json" '[has("skipDangerousModePermissionPrompt"), has("autoMode")]')" "[false,false]" "a local key found in the base is taken out of it"
assert_eq "$(val "$D/settings.json" '.autoMode.environment[0]')" '"/Users/someone/private-project"' "the live file keeps its own autoMode, not the base's"
assert_eq "$(val "$D/settings.json" '.skipDangerousModePermissionPrompt')" "true" "and its own answer to the warning"
jq 'del(.skipDangerousModePermissionPrompt)' "$D/settings.json" > "$TEST_TMP/l" && cat "$TEST_TMP/l" > "$D/settings.json"
render
assert_eq "$(val "$D/settings.json" 'has("skipDangerousModePermissionPrompt")')" "false" "a machine that never accepted the warning is not handed the answer"
jq 'del(.effortLevel)' "$D/settings.json" > "$TEST_TMP/l" && cat "$TEST_TMP/l" > "$D/settings.json"
render
assert_eq "$(val "$D/settings.base.json" 'has("effortLevel")')" "false" "a key deleted in Claude Code is dropped from the base"
echo ""

section "Test 3: A pulled base wins over an unchanged live file"
jq '.model = "sonnet" | .newShared = 1' "$D/settings.base.json" > "$TEST_TMP/b" && cat "$TEST_TMP/b" > "$D/settings.base.json"
render
assert_eq "$(val "$D/settings.json" .model)" '"sonnet"' "the pulled value reaches the live file"
assert_eq "$(val "$D/settings.base.json" .model)" '"sonnet"' "and is not reverted in the base"
assert_eq "$(val "$D/settings.json" .newShared)" "1" "a pulled new key arrives"
assert_eq "$(val "$D/settings.json" '.autoMode | type')" '"object"' "autoMode survives a pull"
echo ""

section "Test 4: Both sides changed"
jq '.model = "opus"' "$D/settings.base.json" > "$TEST_TMP/b" && cat "$TEST_TMP/b" > "$D/settings.base.json"
jq '.tui = "fullscreen"' "$D/settings.json" > "$TEST_TMP/l" && cat "$TEST_TMP/l" > "$D/settings.json"
render
assert_eq "$(val "$D/settings.json" .model)" '"opus"' "the base's change to one key arrives"
assert_eq "$(val "$D/settings.base.json" .tui)" '"fullscreen"' "Claude Code's change to another is adopted"
echo ""

section "Test 5: Bad input is left alone"
cp "$D/settings.json" "$TEST_TMP/good"
echo '{ not json' > "$D/settings.json"
cp "$D/settings.base.json" "$TEST_TMP/base-before"
render 2>/dev/null
assert_eq "$(cat "$D/settings.json")" "{ not json" "invalid live JSON is not overwritten"
assert_succeeds "the base is untouched" cmp -s "$TEST_TMP/base-before" "$D/settings.base.json"
cp "$TEST_TMP/good" "$D/settings.json"
echo ""

section "Test 6: The tracked base in this repo"
REAL="$ROOT/.config/claude/settings.base.json"
assert_file_exists "$REAL" "the repo tracks settings.base.json"
assert_eq "$(jq 'has("autoMode")' "$REAL")" "false" "it carries no autoMode"
assert_eq "$(jq 'has("skipDangerousModePermissionPrompt")' "$REAL")" "false" "and no answer to the dangerous-mode warning"
assert_file_not_contains "$REAL" "/Users/" "and no local paths"
assert_eq "$(jq '.idleCompaction' "$REAL")" "false" "idleCompaction stays false"
assert_eq "$(cd "$ROOT" && git check-ignore -q .config/claude/settings.json && echo ignored)" "ignored" "the generated settings.json is gitignored"
# A Read or Edit rule without // or ~/ matches only under the folder the
# session started in, so a deny like Read(**/.ssh/**) never covered ~/.ssh.
unanchored=$(jq -r '.permissions.deny[] | select(test("^(Read|Edit)\\(")) | select(test("^(Read|Edit)\\((//|~/)") | not)' "$REAL")
assert_eq "$unanchored" "" "every file deny rule is anchored at / or ~, so it holds outside the session's folder"
assert_contains "$(jq -r '.permissions.deny[]' "$REAL")" "Read(//**/.env*)" "an .env file is denied anywhere"
echo ""

section "Test 7: The migration on a machine with local edits"
# Reproduces what update.sh does on another machine: stash local edits,
# pull the commit that untracks settings.json, pop the stash (conflict).
MIG=$(ls "$ROOT"/migrations/*-claude-settings-generated.sh)
O="$TEST_TMP/origin"; M="$TEST_TMP/machine"
git init -q -b main "$O"
mkdir -p "$O/.config/claude" "$O/scripts"
cp "$S" "$O/scripts/claude-settings.sh"
echo '{"model":"opus"}' > "$O/.config/claude/settings.json"
git -C "$O" add -A && git -C "$O" -c user.name=t -c user.email=t@example.com commit -q -m old
git clone -q "$O" "$M"
jq '.autoMode = {"environment":["local"]} | .tui = "fullscreen"' "$M/.config/claude/settings.json" > "$TEST_TMP/l" && cat "$TEST_TMP/l" > "$M/.config/claude/settings.json"
git -C "$O" mv .config/claude/settings.json .config/claude/settings.base.json
echo ".config/claude/settings.json" > "$O/.gitignore"
git -C "$O" add -A && git -C "$O" -c user.name=t -c user.email=t@example.com commit -q -m new
git -C "$M" -c user.name=t -c user.email=t@example.com stash push -q -m auto
git -C "$M" pull -q origin main
git -C "$M" stash pop -q >/dev/null 2>&1 || true
# Git follows the rename: the stashed edits, autoMode included, land in
# the tracked base as an uncommitted change.
assert_eq "$(jq 'has("autoMode")' "$M/.config/claude/settings.base.json")" "true" "the pop puts the local edits in the tracked base"
out=$(DOTFILES_DIR="$M" DOTFILES_STATE_DIR="$TEST_TMP/mstate" bash "$MIG")
assert_contains "$out" "out of the tracked" "the migration moves them out"
assert_eq "$(git -C "$M" ls-files -u | wc -l | tr -d ' ')" "0" "and leaves no conflict"
assert_eq "$(jq -c '.autoMode.environment' "$M/.config/claude/settings.json")" '["local"]' "autoMode survives"
assert_eq "$(jq -r '.tui' "$M/.config/claude/settings.base.json")" "fullscreen" "a shared local edit is adopted into the base"
assert_eq "$(jq 'has("autoMode")' "$M/.config/claude/settings.base.json")" "false" "but autoMode is not"
assert_eq "$(git -C "$M" diff -- .config/claude/settings.base.json | grep -c autoMode || true)" "0" "nothing private is left as a change to a tracked file"
assert_eq "$(git -C "$M" status --porcelain -- .config/claude/settings.json)" "" "settings.json is ignored afterwards"
DOTFILES_DIR="$M" DOTFILES_STATE_DIR="$TEST_TMP/mstate" bash "$MIG" >/dev/null
assert_eq "$(jq -c '.autoMode.environment' "$M/.config/claude/settings.json")" '["local"]' "a second run changes nothing"
echo ""

section "Test 8: The migration when the pop conflicts"
# Without a similar enough file to follow, git reports modify/delete.
rm -rf "$O" "$M" "$TEST_TMP/mstate"
git init -q -b main "$O"
mkdir -p "$O/.config/claude" "$O/scripts"
cp "$S" "$O/scripts/claude-settings.sh"
echo '{"model":"opus"}' > "$O/.config/claude/settings.json"
git -C "$O" add -A && git -C "$O" -c user.name=t -c user.email=t@example.com commit -q -m old
git clone -q "$O" "$M"
echo '{"model":"opus","autoMode":{"environment":["local"]}}' > "$M/.config/claude/settings.json"
git -C "$O" rm -q .config/claude/settings.json
mkdir -p "$O/.config/claude"
echo '{"a":1,"b":2,"c":3,"d":4,"e":5,"f":6,"g":7}' > "$O/.config/claude/settings.base.json"
echo ".config/claude/settings.json" > "$O/.gitignore"
git -C "$O" add -A && git -C "$O" -c user.name=t -c user.email=t@example.com commit -q -m new
git -C "$M" -c user.name=t -c user.email=t@example.com stash push -q -m auto
git -C "$M" pull -q origin main
git -C "$M" stash pop -q >/dev/null 2>&1 || true
assert_matches "$(git -C "$M" ls-files -u | wc -l | tr -d ' ')" "^[1-9]" "the pop conflicts"
out=$(DOTFILES_DIR="$M" DOTFILES_STATE_DIR="$TEST_TMP/mstate" bash "$MIG")
assert_contains "$out" "kept this machine's" "the migration keeps the local copy"
assert_eq "$(git -C "$M" ls-files -u | wc -l | tr -d ' ')" "0" "and settles the conflict"
assert_eq "$(jq -c '.autoMode.environment' "$M/.config/claude/settings.json")" '["local"]' "autoMode survives"
assert_eq "$(jq 'has("autoMode")' "$M/.config/claude/settings.base.json")" "false" "and stays out of the base"
echo ""
