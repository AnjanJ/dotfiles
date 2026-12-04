#!/usr/bin/env bash
# doc: Agent — default-agent state, launch commands, skill files present

# ============================================
# DEFAULT AGENT + SKILL TEST SUITE
# ============================================
# Tests bin/dotfiles-default-agent (state file, launch commands,
# validation) and that the shipped skill is complete and mapped.
# Usage: tests/run agent   (or /opt/homebrew/bin/bash tests/agent-test.sh)
# ============================================

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

REAL_DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
A="$REAL_DOTFILES_DIR/bin/dotfiles-default-agent"

STATE=$(mktemp -d)
export DOTFILES_STATE_DIR="$STATE"

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║   Default Agent + Skill Tests                             ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

section "Test 1: Default and launch commands"
assert_eq "$("$A")" "claude" "default is claude"
assert_eq "$("$A" --command)" "claude --permission-mode auto" "claude launches with a scoped permission mode"
assert_not_contains "$("$A" --command)" "dangerously" "no --dangerously-skip-permissions in the default"
echo ""

section "Test 2: Set, persist, list"
out=$("$A" gemini)
assert_eq "$("$A")" "gemini" "set to gemini"
assert_eq "$(cat "$STATE/default-agent")" "gemini" "persisted in state dir"
assert_eq "$("$A" --command)" "gemini --approval-mode auto_edit" "gemini launch command"
out=$("$A" --list)
assert_matches "$out" "^ \* gemini" "--list marks the current agent"
out=$("$A" codex)
assert_eq "$("$A" --command)" "codex --sandbox workspace-write --ask-for-approval on-request" "codex runs sandboxed to the workspace, asking for more"
assert_not_matches "$("$A" --command)" "dangerously\|never" "no approval bypass for codex"
"$A" claude >/dev/null
assert_eq "$("$A")" "claude" "set back to claude"
echo ""

section "Test 3: Validation"
set +e; "$A" skynet >/dev/null 2>&1; rc=$?; set -e
assert_eq "$rc" "1" "unknown agent rejected"
assert_eq "$("$A")" "claude" "state unchanged after rejection"
set +e; /bin/bash "$A" --command >/dev/null; rc=$?; set -e
assert_eq "$rc" "0" "runs under /bin/bash 3.2"
echo ""

section "Test 4: Skill is complete and mapped"
for f in SKILL.md theming.md aerospace.md commands.md; do
    if [[ -f "$REAL_DOTFILES_DIR/agents/skills/dotfiles/$f" ]]; then pass "agents/skills/dotfiles/$f present"; else fail "missing agents/skills/dotfiles/$f"; fi
done
assert_matches "$(head -3 "$REAL_DOTFILES_DIR/agents/skills/dotfiles/SKILL.md")" "^name: dotfiles" "SKILL.md has frontmatter name"
# shellcheck disable=SC2016  # literal $HOME in the map entry
if /usr/bin/grep -qF 'agents/skills/dotfiles:$HOME/.claude/skills/dotfiles' "$REAL_DOTFILES_DIR/scripts/symlink-map.sh"; then pass "skill is in the symlink map"; else fail "skill not in symlink map"; fi
if [[ "$(cat "$REAL_DOTFILES_DIR/CLAUDE.md")" == "@AGENTS.md" ]]; then pass "CLAUDE.md points at AGENTS.md"; else fail "CLAUDE.md should contain @AGENTS.md"; fi
if /usr/bin/grep -q -- '--permission-mode auto' "$REAL_DOTFILES_DIR/.zshrc" && ! /usr/bin/grep -qE '^ *--dangerously-skip-permissions' "$REAL_DOTFILES_DIR/.zshrc"; then pass "oclaude uses --permission-mode auto"; else fail "oclaude still skips permissions"; fi
