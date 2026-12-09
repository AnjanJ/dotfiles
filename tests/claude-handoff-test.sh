#!/usr/bin/env bash
# doc: Claude handoff — the status line records context usage per session, and the Stop hook offers a handoff prompt once at 45%; the status line takes its colours from the rendered theme, and prints uncoloured without one
# ============================================
# CLAUDE HANDOFF SUITE — the 45% handoff offer
# ============================================
# Hooks cannot see context usage, only the status line can. So the
# status line records the percentage per session and a Stop hook turns
# it into one offer to write a handoff prompt.
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command jq

STATUSLINE="$ROOT/.config/claude/statusline-command.sh"
HOOK="$ROOT/.config/claude/handoff-check.sh"
STATE="$TMPDIR/claude-handoff"

status() { # session pct
    jq -n --arg s "$1" --argjson p "$2" --arg d "$TEST_TMP" \
        '{session_id:$s,cwd:$d,workspace:{current_dir:$d},model:{display_name:"m"},context_window:{used_percentage:$p}}' \
        | bash "$STATUSLINE"
}
stop() { # session
    jq -n --arg s "$1" '{session_id:$s,hook_event_name:"Stop"}' | bash "$HOOK"
}

section "status line records usage"

out=$(status abc-1 12)
assert_contains "$out" "12% ctx" "status line still prints the percentage"
assert_eq "$(cat "$STATE/abc-1.pct")" "12" "status line records the percentage per session"

jq -n '{session_id:"no-pct",cwd:"/",workspace:{current_dir:"/"},context_window:{used_percentage:null}}' | bash "$STATUSLINE" >/dev/null
assert_file_not_exists "$STATE/no-pct.pct" "nothing is recorded before the first response"

status '../../evil' 50 >/dev/null
assert_file_not_exists "$TEST_TMP/evil.pct" "a session id cannot escape the state directory"

section "offer"

assert_eq "$(stop never-seen)" "" "no recorded usage stays silent"

status s1 44 >/dev/null
assert_eq "$(stop s1)" "" "44% stays silent"

status s1 45 >/dev/null
out=$(stop s1)
assert_eq "$(jq -r '.hookSpecificOutput.hookEventName' <<<"$out")" "Stop" "45% answers as a Stop hook"
ctx=$(jq -r '.hookSpecificOutput.additionalContext' <<<"$out")
assert_contains "$ctx" "45%" "the offer states the usage"
assert_contains "$ctx" "yes or no" "the offer asks for approval first"
assert_contains "$ctx" "paste" "the offer describes a prompt to paste into a new session"
assert_eq "$(stop s1)" "" "the offer is made once"

status s1 80 >/dev/null
assert_eq "$(stop s1)" "" "higher usage does not repeat the offer"

status s1 20 >/dev/null
assert_eq "$(stop s1)" "" "falling below the threshold stays silent"
status s1 46 >/dev/null
assert_contains "$(stop s1)" "46%" "crossing the threshold again after compaction offers again"

printf 'junk' >"$STATE/s2.pct"
assert_eq "$(stop s2)" "" "an unreadable percentage stays silent"

section "status line colours follow the theme"

ESC=$'\033'
out=$(status colours 30)
assert_eq "$(grep -c "$ESC" <<<"$out" || true)" "0" "without a rendered theme the line is uncoloured"

vars="$TEST_TMP/vars"
printf 'theme_name = aura\n' >"$vars"
rendered="$TEST_TMP/state/current/theme"
mkdir -p "$rendered"
bash "$ROOT/scripts/theme-render.sh" "$ROOT/themes/aura/colors.toml" "$vars" \
    "$ROOT/themes/_templates/claude-statusline.sh.tpl" "$rendered/claude-statusline.sh"
assert_file_contains "$rendered/claude-statusline.sh" 'STATUSLINE_DIR_RGB="130,226,255"' "Aura's directory colour renders as its bright cyan"
out=$(DOTFILES_STATE_DIR="$TEST_TMP/state" status colours 30)
assert_contains "$out" "${ESC}[38;2;130;226;255m" "the status line paints the directory in the theme's colour"
assert_contains "$out" "${ESC}[38;2;162;119;255m|" "and the separators in its accent"

printf 'STATUSLINE_DIR_RGB="1,2,3"\nSTATUSLINE_BRANCH_RGB="4,5,6"\nSTATUSLINE_MODEL_RGB="7,8,9"\nSTATUSLINE_CONTEXT_RGB="10,11,12"\nSTATUSLINE_SEPARATOR_RGB="13,14,15"\n' \
    >"$rendered/claude-statusline.sh"
out=$(DOTFILES_STATE_DIR="$TEST_TMP/state" status colours 30)
assert_contains "$out" "${ESC}[38;2;10;11;12m30% ctx" "another palette changes the colours, the context in its green"
assert_file_not_contains "$STATUSLINE" "38;5;" "the script itself names no colour"

section "wiring"

# The tracked base: settings.json is generated and absent from a fresh clone.
settings="$ROOT/.config/claude/settings.base.json"
assert_eq "$(jq -r '.env.CLAUDE_CODE_AUTO_COMPACT_WINDOW // "unset"' "$settings")" "unset" "auto-compact stays on its default"
assert_contains "$(jq -r '.hooks.Stop[].hooks[].command' "$settings")" "handoff-check.sh" "settings run the hook on Stop"
assert_file_contains "$ROOT/scripts/symlink-map.sh" ".config/claude/handoff-check.sh" "the hook is a managed symlink"
assert_file_contains "$ROOT/.github/workflows/test.yml" ".config/claude/handoff-check.sh" "CI lints the hook"
