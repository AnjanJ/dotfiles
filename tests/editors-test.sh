#!/usr/bin/env bash
# doc: Editors — the rules for Markdown, CSV and TSV that every editor's tracked config must keep: in Zed's `settings.base.json`, Markdown is not formatted or trimmed on save and is soft-wrapped, the CSV and TSV languages of the Rainbow CSV extension (auto-installed) and Plain Text are never trimmed or given a final newline, CSV and TSV do not wrap and keep tabs; in VS Code's `settings.base.json` (parsed as JSON with comments), the same for `[markdown]` and for every language id Rainbow CSV registers, columns lined up on screen as soon as the file opens, with no key bound to the extension's commands that rewrite the file; in Neovim, `after/ftplugin` sets the same for `csv`, `tsv` and `markdown` and keeps a project's `.editorconfig` off them, format on save names none of the three, and (where `nvim` is installed) a real save beside a hostile `.editorconfig` leaves a CSV, a TSV and a Markdown file byte for byte while a control text file is rewritten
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
# For Zed and VS Code it cannot see the editor save a file; it pins what
# the editor is told. Neovim runs without a window, so there it also
# saves real files and compares the bytes.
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
assert_eq "$(vscode '."rainbow_csv.virtual_alignment_mode"')" '"always"' "a CSV or TSV opens with its columns lined up, on screen and not in the file"
assert_eq "$(vscode '."rainbow_csv.virtual_alignment_vertical_grid"')" "true" "with a line between the columns"
assert_file_not_contains "$ROOT/.config/vscode/keybindings.json" 'rainbow-csv\.\(Align\|Shrink\)"' "no key is bound to the commands that pad or strip cells in the file"

# VS Code's save rules are files.trimTrailingWhitespace and
# files.insertFinalNewline. VS Code (1.149.0) has no setting with those
# words under editor., so a block that spells one that way asks for a rule
# that does not exist.
section "VS Code: save rules use the keys VS Code has"
assert_eq "$(vscode '[.. | objects | keys[] | select(. == "editor.trimTrailingWhitespace" or . == "editor.insertFinalNewline")] | length')" "0" "no block spells a files.* save rule as editor.*"
assert_eq "$(jq -c '."files.trimTrailingWhitespace"' <<<"$(vscode_lang elixir)")" "true" "Elixir trims trailing whitespace on save"

# ── Neovim ────────────────────────────────────
# The rules are plain filetype files (after/ftplugin), which Neovim reads
# with or without AstroNvim's plugins, so they can be exercised here with
# `nvim --clean` and nothing downloaded.
NVIM_CFG="$ROOT/.config/nvim"
FT="$NVIM_CFG/after/ftplugin"

section "Neovim: what the filetype files say"
assert_file_contains "$FT/csv.lua" '^vim.opt_local.wrap = false$' "csv: one record per line, no wrapping"
assert_file_contains "$FT/csv.lua" '^vim.opt_local.expandtab = false$' "csv: Tab types a tab"
assert_file_contains "$FT/csv.lua" '^vim.opt_local.fixendofline = false$' "csv: no final newline is added"
assert_file_contains "$FT/csv.lua" '^vim.b.editorconfig = false$' "csv: a project's .editorconfig is not applied (it can trim and add a newline)"
assert_file_contains "$FT/tsv.lua" '^vim.cmd "runtime! after/ftplugin/csv.lua"$' "tsv: takes the csv rules"
assert_file_contains "$FT/markdown.lua" '^vim.opt_local.wrap = true$' "markdown: soft-wrapped on screen"
assert_file_contains "$FT/markdown.lua" '^vim.opt_local.linebreak = true$' "markdown: at word boundaries"
assert_file_contains "$FT/markdown.lua" '^vim.opt_local.textwidth = 0$' "markdown: never hard-wrapped"
assert_file_contains "$FT/markdown.lua" '^vim.b.editorconfig = false$' "markdown: a project's .editorconfig is not applied (it can trim the trailing spaces)"
# Format on save runs for an allow-list of code filetypes; the three are
# also named in the ignore list, so dropping the allow-list later does not
# quietly start formatting them.
fos=$(sed -n '/format_on_save = {/,/^      },/p' "$NVIM_CFG/lua/plugins/astrolsp.lua")
for ft in markdown csv tsv; do
    assert_eq "$(/usr/bin/grep -c "^          \"$ft\",\$" <<<"$fos")" "1" "$ft is in format-on-save's ignore list"
done
allow=$(sed -n '/allow_filetypes = {/,/},/p' <<<"$fos")
assert_not_contains "$allow" "markdown" "and Markdown is not in its allow list"

section "Neovim: a save leaves the bytes alone"
if command -v nvim >/dev/null 2>&1; then
    W="$TEST_TMP/nvim-save"
    mkdir -p "$W"
    # An .editorconfig that asks for everything the rules forbid. The
    # control file shows it is honoured for a filetype with no rule.
    printf 'root = true\n\n[*]\ntrim_trailing_whitespace = true\ninsert_final_newline = true\nindent_style = space\nmax_line_length = 40\n' > "$W/.editorconfig"
    printf 'id,name  ,note \n1,a\tb,   \n2,c,last line without newline' > "$W/data.csv"
    printf 'id\tname\t\n1\tpear\t  \n2\tfig\t' > "$W/data.tsv"
    printf '# Title\n\nA line with a hard break  \nnext line that is long enough to be wrapped if anything were to hard wrap it at forty columns\n' > "$W/note.md"
    printf 'plain text  \nno newline at the end' > "$W/control.txt"
    for f in data.csv data.tsv note.md control.txt; do cp "$W/$f" "$W/$f.orig"; done
    cat > "$W/probe.lua" <<'LUA'
local out = {}
for _, f in ipairs { "data.csv", "data.tsv", "note.md", "control.txt" } do
  vim.cmd.edit(f)
  local b = vim.bo
  out[#out + 1] = string.format("%s ft=%s wrap=%s linebreak=%s expandtab=%s fixeol=%s tw=%d",
    f, b.filetype, tostring(vim.wo.wrap), tostring(vim.wo.linebreak), tostring(b.expandtab), tostring(b.fixendofline), b.textwidth)
  vim.cmd "write!"
end
local fh = io.open("state.txt", "w")
fh:write(table.concat(out, "\n"), "\n")
fh:close()
vim.cmd "qa!"
LUA
    (cd "$W" && nvim --clean --headless --cmd "set rtp^=$NVIM_CFG" --cmd "set rtp+=$NVIM_CFG/after" -c 'luafile probe.lua' >/dev/null 2>&1) || true
    assert_file_contains "$W/state.txt" '^data.csv ft=csv wrap=false linebreak=false expandtab=false fixeol=false tw=0$' "a .csv opens unwrapped, with real tabs and no end-of-file fixing"
    assert_file_contains "$W/state.txt" '^data.tsv ft=tsv wrap=false linebreak=false expandtab=false fixeol=false tw=0$' "so does a .tsv"
    assert_file_contains "$W/state.txt" '^note.md ft=markdown wrap=true linebreak=true .* tw=0$' "a .md opens soft-wrapped with no text width, whatever the .editorconfig asks"
    assert_succeeds "the saved .csv is byte for byte the file it was (trailing spaces, tab, no final newline)" cmp -s "$W/data.csv" "$W/data.csv.orig"
    assert_succeeds "the saved .tsv is byte for byte the file it was" cmp -s "$W/data.tsv" "$W/data.tsv.orig"
    assert_succeeds "the saved .md keeps its two trailing spaces and its long line" cmp -s "$W/note.md" "$W/note.md.orig"
    assert_fails "the control .txt is rewritten, so the .editorconfig was in force and the filetype rules are what held" cmp -s "$W/control.txt" "$W/control.txt.orig"
else
    pass "nvim is not installed here; the save test is left to a machine that has it"
fi
