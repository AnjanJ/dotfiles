#!/usr/bin/env bash
# doc: Editors — the rules for Markdown, CSV and TSV that every editor's tracked config must keep: in Zed's `settings.base.json`, Markdown is not formatted or trimmed on save and is soft-wrapped, the CSV and TSV languages of the Rainbow CSV extension (auto-installed) and Plain Text are never trimmed or given a final newline, CSV and TSV do not wrap and keep tabs; in VS Code's `settings.base.json` (parsed as JSON with comments), the same for `[markdown]` and for every language id Rainbow CSV registers, with no key bound to the extension's commands that rewrite the file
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
require_command python3

ZED="$ROOT/.config/zed/settings.base.json"
zed() { jq -c "$1" "$ZED"; }
zed_is_object() { jq -e 'type == "object"' "$ZED" >/dev/null 2>&1; }

# VS Code's settings are JSON with comments and trailing commas, which jq
# does not read. Drop both, outside strings only, and what is left has to
# be strict JSON.
VSCODE="$ROOT/.config/vscode/settings.base.json"
VSCODE_JSON="$TEST_TMP/vscode-settings.json"
jsonc_to_json() {
    python3 - "$1" <<'PY'
import json, sys
src = open(sys.argv[1]).read()
out, i, n, in_str, esc = [], 0, len(src), False, False
def skip_blank(j):
    while j < n:
        if src.startswith("//", j):
            while j < n and src[j] != "\n":
                j += 1
        elif src.startswith("/*", j):
            j = src.index("*/", j) + 2
        elif src[j].isspace():
            j += 1
        else:
            break
    return j
while i < n:
    c = src[i]
    if in_str:
        out.append(c)
        if esc:
            esc = False
        elif c == "\\":
            esc = True
        elif c == '"':
            in_str = False
        i += 1
    elif c == '"':
        in_str = True
        out.append(c)
        i += 1
    elif src.startswith("//", i) or src.startswith("/*", i):
        i = skip_blank(i)
    elif c == ",":
        j = skip_blank(i + 1)
        if j < n and src[j] in "}]":
            i += 1
        else:
            out.append(c)
            i += 1
    else:
        out.append(c)
        i += 1
json.dump(json.loads("".join(out)), sys.stdout)
PY
}
vscode() { jq -c "$1" "$VSCODE_JSON"; }
# What VS Code applies to one language: every "[a][b]" block naming it,
# merged in file order.
vscode_lang() {
    jq -c --arg id "$1" '[to_entries[] | select(.key | startswith("[")) | select(.key | contains("[" + $id + "]")) | .value] | add // {}' "$VSCODE_JSON"
}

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

# ── VS Code ───────────────────────────────────
# formatOnSave is on at the top level and Prettier formats Markdown, so
# Markdown opts out. The CSV and TSV language ids are Rainbow CSV's.
section "VS Code: the base parses"
if jsonc_to_json "$VSCODE" > "$VSCODE_JSON" 2>"$TEST_TMP/jsonc.err"; then
    pass "settings.base.json is JSON once comments and trailing commas are dropped"
else
    fail "settings.base.json is JSON once comments and trailing commas are dropped" "$(tail -3 "$TEST_TMP/jsonc.err")"
fi
printf '{\n  // note\n  "a": "x // not a comment",\n  "b": [1, 2,],\n}\n' > "$TEST_TMP/sample.jsonc"
assert_eq "$(jsonc_to_json "$TEST_TMP/sample.jsonc")" '{"a": "x // not a comment", "b": [1, 2]}' "the reader keeps a // inside a string and drops a trailing comma"

section "VS Code: Markdown"
md=$(vscode_lang markdown)
assert_eq "$(jq -c '."editor.formatOnSave"' <<<"$md")" "false" "Markdown is not formatted on save (Prettier is installed and formatOnSave is on)"
assert_eq "$(jq -c '."files.trimTrailingWhitespace"' <<<"$md")" "false" "trailing double spaces survive a save"
assert_eq "$(jq -c '."editor.wordWrap" | IN("on", "bounded")' <<<"$md")" "true" "Markdown is soft-wrapped on screen"

section "VS Code: CSV and TSV"
assert_file_contains "$ROOT/Brewfile" '^vscode "mechatroner.rainbow-csv"' "the extension that registers the CSV and TSV languages is in the Brewfile"
for id in "csv" "tsv" "csv (semicolon)" "csv (pipe)" "csv (whitespace)" "dynamic csv"; do
    block=$(vscode_lang "$id")
    assert_eq "$(jq -c '."files.trimTrailingWhitespace"' <<<"$block")" "false" "$id: trailing whitespace is never trimmed"
    assert_eq "$(jq -c '."files.insertFinalNewline"' <<<"$block")" "false" "$id: no final newline is added"
    assert_eq "$(jq -c '."editor.formatOnSave"' <<<"$block")" "false" "$id: nothing formats it on save"
    assert_eq "$(jq -c '."editor.wordWrap"' <<<"$block")" '"off"' "$id: one record per line, no wrapping"
    assert_eq "$(jq -c '."editor.insertSpaces"' <<<"$block")" "false" "$id: Tab types a tab"
    assert_eq "$(jq -c '."editor.detectIndentation"' <<<"$block")" "false" "$id: indentation is not guessed from the data"
done
assert_eq "$(vscode '."rainbow_csv.virtual_alignment_mode" | IN("manual", "always")')" "true" "columns are lined up on screen, not in the file"
assert_file_not_contains "$ROOT/.config/vscode/keybindings.json" 'rainbow-csv\.\(Align\|Shrink\)"' "no key is bound to the commands that pad or strip cells in the file"
