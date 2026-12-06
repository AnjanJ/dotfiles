#!/usr/bin/env bash
# doc: Editors — the rules for Markdown, CSV and TSV that every editor's tracked config must keep: in Zed's `settings.base.json`, Markdown is not formatted or trimmed on save and is soft-wrapped, the CSV and TSV languages of the Rainbow CSV extension (auto-installed) and Plain Text are never trimmed or given a final newline, CSV and TSV do not wrap and keep tabs
# ============================================
# EDITORS SUITE — the same rules in every editor
# ============================================
# Markdown and data files are read in four editors, and each has its own
# way of rewriting a file on save. The rules are the same everywhere:
#
#   CSV and TSV   never trimmed, no final newline added, tabs stay tabs,
#                 no wrapping, nothing formats them
#   Markdown      trailing double spaces kept (they are line breaks),
#                 soft-wrapped on screen, never formatted on save
#
# This suite reads the tracked configs and fails when one of them stops
# saying so. Sublime Text's own files are covered by tests/sublime-test.sh.
# It cannot see an editor save a file; it pins what the editor is told.
# Usage: tests/run editors   (or /opt/homebrew/bin/bash tests/editors-test.sh)
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command jq

ZED="$ROOT/.config/zed/settings.base.json"
zed() { jq -c "$1" "$ZED"; }
zed_is_object() { jq -e 'type == "object"' "$ZED" >/dev/null 2>&1; }

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║   Editor Tests                                            ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

# ── Zed ───────────────────────────────────────
# Zed's top-level settings format, trim and add a final newline on save
# for code. A language block replaces the top-level value, so each of
# these has to be said per language.
section "Zed: the base is strict JSON"
assert_succeeds "settings.base.json parses (the render merges it with jq)" zed_is_object

section "Zed: Markdown"
assert_eq "$(zed '.languages.Markdown.format_on_save')" '"off"' "Markdown is not formatted on save (Prettier rewrites bullets, emphasis and tables)"
assert_eq "$(zed '.languages.Markdown.remove_trailing_whitespace_on_save')" "false" "trailing double spaces survive a save"
assert_eq "$(zed '.languages.Markdown.soft_wrap | IN("bounded", "editor_width")')" "true" "Markdown is soft-wrapped on screen"
assert_eq "$(zed '.languages.Markdown | has("formatter")')" "false" "no Markdown formatter is configured to run another way"

section "Zed: CSV and TSV"
# The languages come from the Rainbow CSV extension; without it a .csv is
# Plain Text, so the extension is installed and Plain Text is covered too.
assert_eq "$(zed '.auto_install_extensions["rainbow-csv"]')" "true" "the extension that defines the CSV and TSV languages is auto-installed"
for lang in "Rainbow CSV (,)" "Rainbow CSV (;)" "Rainbow CSV (|)" "Rainbow TSV (⭲)"; do
    block=$(jq -c --arg l "$lang" '.languages[$l]' "$ZED")
    assert_eq "$(jq -c '.remove_trailing_whitespace_on_save' <<<"$block")" "false" "$lang: trailing whitespace is never trimmed"
    assert_eq "$(jq -c '.ensure_final_newline_on_save' <<<"$block")" "false" "$lang: no final newline is added"
    assert_eq "$(jq -c '.format_on_save' <<<"$block")" '"off"' "$lang: nothing formats it on save"
    assert_eq "$(jq -c '.soft_wrap' <<<"$block")" '"none"' "$lang: one record per line, no wrapping"
    assert_eq "$(jq -c '.hard_tabs' <<<"$block")" "true" "$lang: Tab types a tab"
done
assert_eq "$(zed '.languages["Plain Text"].remove_trailing_whitespace_on_save')" "false" "Plain Text, what a .csv is before the extension loads, is not trimmed"
assert_eq "$(zed '.languages["Plain Text"].ensure_final_newline_on_save')" "false" "and gets no final newline"

