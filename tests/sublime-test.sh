#!/usr/bin/env bash
# doc: Sublime Text — `.config/sublime-text`: every settings, key binding and command file parses, the CSV and TSV settings never rewrite data on save, the table-view plugin compiles, is what the key bindings call (with documented modifier names only) and, run against a stand-in for Sublime's API, opens a table for a CSV or TSV that was really opened and asks for it, never for a preview, an oversized file or its own copy, and shows the key in the status bar, the symlink map links the `Dotfiles` package and the three per-syntax settings only where Sublime Text's folder exists, `scripts/sublime-setup.sh` creates that folder ahead of the first launch when the app is installed (and install, update and sync run it before they link) and installs Package Control from a versioned release only when the download matches the pinned checksum, the `Dotfiles` package lists the packages Package Control then fetches, the health check reports a missing Package Control, the `Reading` and `Code` colour schemes render as valid JSON for every theme with every variable defined and no colour of their own, every theme's text reads at 7:1 or more on its background, and a theme apply installs both schemes and preferences that name `Code` and carry the font into the package
# ============================================
# SUBLIME TEXT SUITE — .config/sublime-text
# ============================================
# What Sublime Text reads is plain files, and Sublime skips a file it
# cannot parse, and a rule naming a variable that does not exist, without
# saying so. So the files and the rendered colour scheme are parsed here,
# the links are made in the sandbox HOME, and the real theme apply runs
# against a copy of the theme machinery.
# Usage: tests/run sublime   (or /opt/homebrew/bin/bash tests/sublime-test.sh)
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

PKG="$ROOT/.config/sublime-text/Dotfiles"
SYNTAX="$ROOT/.config/sublime-text/User"
SCHEME_TPL="$ROOT/themes/_templates/sublime-reading.sublime-color-scheme.tpl"
CODE_TPL="$ROOT/themes/_templates/sublime-code.sublime-color-scheme.tpl"
PREFS_TPL="$ROOT/themes/_templates/sublime-preferences.sublime-settings.tpl"
require_command python3
require_command jq

# Sublime's JSON allows comments and trailing commas. The files here keep
# to whole-line // comments, so dropping those lines leaves strict JSON
# and a typo fails here. (Sublime writes trailing commas when it saves a
# settings file itself, so this also catches one it has rewritten.)
strict_json() { /usr/bin/grep -v -E '^[[:space:]]*//' "$1"; }
json_ok() { strict_json "$1" | python3 -c 'import json, sys; json.load(sys.stdin)' 2>/dev/null; }

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║   Sublime Text Tests                                      ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

section "the tracked files parse"
for f in "$SYNTAX"/*.sublime-settings "$PKG/Package Control.sublime-settings" "$PKG"/*.sublime-keymap "$PKG"/*.sublime-commands; do
    assert_succeeds "$(basename "$f") is JSON once its comment lines are dropped" json_ok "$f"
done
printf '{\n\t"word_wrap": false\n\t"tab_size": 8\n}\n' > "$TEST_TMP/broken.sublime-settings"
assert_fails "a file with a missing comma fails the same check" json_ok "$TEST_TMP/broken.sublime-settings"

section "data files are never rewritten on save"
for syntax in "CSV (Rainbow)" "TSV (Rainbow)"; do
    f="$SYNTAX/$syntax.sublime-settings"
    assert_file_contains "$f" '"trim_trailing_white_space_on_save": "none"' "$syntax: trailing spaces in a cell are kept"
    assert_file_contains "$f" '"ensure_newline_at_eof_on_save": false' "$syntax: no newline is added at the end"
    assert_file_contains "$f" '"translate_tabs_to_spaces": false' "$syntax: a typed tab stays a tab"
    assert_file_contains "$f" '"word_wrap": false' "$syntax: one record per line"
done
assert_file_contains "$SYNTAX/Markdown.sublime-settings" '"trim_trailing_white_space_on_save": "none"' "Markdown: the two trailing spaces of a line break are kept"

section "the table view"
assert_succeeds "table_view.py compiles" python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$PKG/table_view.py"
assert_file_contains "$PKG/table_view.py" '^class CsvTableViewCommand(' "the plugin defines csv_table_view"
assert_file_contains "$PKG/Default (OSX).sublime-keymap" '"command": "csv_table_view"' "which is what the key binding calls"
assert_file_contains "$PKG/Default.sublime-commands" '"command": "csv_table_view"' "and what the command palette lists"
assert_file_contains "$PKG/table_view.py" 'set_scratch(True)' "the copy is a scratch view, so closing it never asks to save"
assert_file_contains "$PKG/table_view.py" 'set_read_only(True)' "and read-only"
assert_eq "$(cat "$PKG/.python-version")" "3.8" "the plugin asks for Sublime's current plugin host"
assert_succeeds "and is valid Python 3.8" python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read(), feature_version=(3, 8))' "$PKG/table_view.py"
# The plugin's behaviour, against a stand-in for Sublime's API: one line
# per claim, "ok" or "FAIL".
while IFS= read -r line; do
    case "$line" in
        "ok "*) pass "plugin: ${line#ok }" ;;
        *) fail "plugin: ${line#FAIL }" "tests/fixtures/sublime-api-harness.py reported: $line" ;;
    esac
done < <(python3 "$ROOT/tests/fixtures/sublime-api-harness.py" "$PKG/table_view.py" 2>&1)
for syntax in "CSV (Rainbow)" "TSV (Rainbow)"; do
    assert_eq "$(strict_json "$SYNTAX/$syntax.sublime-settings" | jq -c .table_view_on_open)" "true" "$syntax: a file opens with its table"
done
keys=$(strict_json "$PKG/Default (OSX).sublime-keymap" | jq -r '.[] | select(.command == "csv_table_view") | .keys[0]' | sort | tr '\n' ' ')
assert_eq "$keys" "ctrl+alt+a super+shift+v " "the table view is on Cmd+Shift+V, Zed's key for it, and still on Ctrl+Alt+A"
undocumented=$(strict_json "$PKG/Default (OSX).sublime-keymap" | jq -r '.[].keys[]' | tr '+' '\n' | /usr/bin/grep -E '^[a-z]{3,}$' | /usr/bin/grep -v -E '^(ctrl|control|alt|option|command|super|primary|shift)$' || true)
assert_eq "$undocumented" "" "every modifier in the key bindings is one Sublime Text documents (cmd is not)"

section "linked only where Sublime Text is installed or has run"
DOTFILES_DIR="$ROOT"
# shellcheck source=/dev/null
source "$ROOT/scripts/_helpers.sh"
# shellcheck source=/dev/null
source "$ROOT/scripts/symlink-map.sh"
ST="$HOME/Library/Application Support/Sublime Text"
_print_link() { printf '%s -> %s\n' "$1" "$2"; }
out=$(dotfiles_for_each_link _print_link)
assert_not_contains "$out" "Sublime Text" "no link on a machine without Sublime Text's folder"
assert_dir_not_exists "$ST" "and the folder is not created for it"
# A new machine: the app is installed (the Brewfile's cask) and has never
# been opened, so nothing has made its folder yet.
SETUP="$ROOT/scripts/sublime-setup.sh"
APP="$TEST_TMP/Sublime Text.app"
PC="$ST/Installed Packages/Package Control.sublime-package"
# A stand-in for the release file, read from disk: the suite needs no network.
printf 'stand-in for the package\n' > "$TEST_TMP/pc.sublime-package"
PC_SHA=$(shasum -a 256 "$TEST_TMP/pc.sublime-package" | cut -d' ' -f1)
# setup <app> [file to serve] [checksum to expect]
setup() {
    SUBLIME_APP="$1" SUBLIME_PC_URL="file://$TEST_TMP/${2:-pc.sublime-package}" SUBLIME_PC_SHA256="${3:-$PC_SHA}" \
        /bin/bash "$SETUP" 2>&1
}
out=$(setup "$TEST_TMP/no-such.app")
assert_eq "$out" "" "the setup step does nothing where the app is not installed"
assert_dir_not_exists "$ST" "and still creates no folder"
mkdir -p "$APP"
out=$(setup "$APP" pc.sublime-package "0000")
assert_contains "$out" "created its Packages folders" "with the app installed but never opened, its folders are made"
assert_dir_exists "$ST/Packages/User" "Packages/User exists before the first launch"
assert_dir_exists "$ST/Installed Packages" "and so does Installed Packages"
assert_contains "$out" "does not match its pinned checksum" "a download that is not the pinned file is refused"
assert_contains "$out" "Tools → Install Package Control" "with the step to take by hand"
assert_file_not_exists "$PC" "and is not installed"
out=$(setup "$APP" no-such-file.sublime-package)
assert_contains "$out" "could not be downloaded" "a failed download is a warning"
assert_file_not_exists "$PC" "and installs nothing"
out=$(setup "$APP")
assert_contains "$out" "Package Control 4.2.8 installed" "the pinned file is installed into Installed Packages"
assert_eq "$(cat "$PC")" "stand-in for the package" "as downloaded"
assert_perm "$PC" "644" "readable like any other package"
out=$(setup "$APP" pc.sublime-package "0000")
assert_eq "$out" "" "a second run has nothing to do, whatever the pin says by then"
# shellcheck disable=SC2016  # the pattern is the script's own text, variable name included
assert_file_contains "$SETUP" 'releases/download/\$SUBLIME_PC_VERSION/' "the real download is a versioned release, not a file that changes under the pin"
assert_eq "$(/usr/bin/grep -c -E '^SUBLIME_PC_SHA256="\$\{SUBLIME_PC_SHA256:-[0-9a-f]{64}\}"$' "$SETUP")" "1" "and its checksum is a full SHA-256"
assert_eq "$(strict_json "$PKG/Package Control.sublime-settings" | jq -c .installed_packages)" '["MarkdownEditing","MarkdownPreview","rainbow_csv","Table Editor"]' "the Dotfiles package lists the packages Package Control is to fetch"

# The health check says so when Package Control is missing
health_sublime() { { SUBLIME_APP="$APP" bash "$ROOT/scripts/health-check.sh" 2>&1 || true; } | sed $'s/\x1b\\[[0-9;]*m//g' | /usr/bin/grep "Sublime Text Package Control" || true; }
assert_contains "$(health_sublime)" "Sublime Text Package Control: installed" "the health check sees Package Control"
mv "$PC" "$TEST_TMP/pc.aside"
assert_contains "$(health_sublime)" "Sublime Text Package Control: not installed" "and warns when it is missing"
mv "$TEST_TMP/pc.aside" "$PC"
assert_eq "$({ bash "$ROOT/scripts/health-check.sh" 2>&1 || true; } | /usr/bin/grep -c "Sublime Text Package Control" || true)" "0" "and says nothing on a machine without the app"
for f in install.sh update.sh bin/dotfiles-sync; do
    setup_line=$(/usr/bin/grep -n 'scripts/sublime-setup.sh' "$ROOT/$f" | head -1 | cut -d: -f1)
    link_line=$(/usr/bin/grep -n 'dotfiles_for_each_link ' "$ROOT/$f" | head -1 | cut -d: -f1)
    assert_eq "$(( ${setup_line:-999999} < ${link_line:-0} ))" "1" "$f prepares the folders before it links"
done
assert_file_contains "$ROOT/Brewfile" '^cask "sublime-text"$' "the Brewfile installs Sublime Text"
echo '{"font_size": 13}' > "$ST/Packages/User/Preferences.sublime-settings"
out=$(dotfiles_for_each_link _print_link)
assert_contains "$out" "$PKG -> $ST/Packages/Dotfiles" "the package is linked once the folder exists"
for syntax in "Markdown" "CSV (Rainbow)" "TSV (Rainbow)"; do
    assert_contains "$out" "$SYNTAX/$syntax.sublime-settings -> $ST/Packages/User/$syntax.sublime-settings" "$syntax settings are linked into Packages/User"
done
assert_eq "$(/usr/bin/grep -c "Sublime Text/Packages/User/" <<<"$out")" "3" "and nothing else in Packages/User is"
_make_sublime_link() {
    case "$2" in
        "$ST"/*) dotfiles_link "$1" "$2" ;;
    esac
}
dotfiles_for_each_link _make_sublime_link
assert_symlink "$ST/Packages/Dotfiles" "$PKG" "the package is one directory link named Dotfiles"
assert_symlink "$ST/Packages/User/Markdown.sublime-settings" "$SYNTAX/Markdown.sublime-settings" "the Markdown settings are a file link"
assert_file_contains "$ST/Packages/User/Preferences.sublime-settings" '"font_size": 13' "the machine's own Preferences are left alone"
for syntax in "Markdown" "CSV (Rainbow)" "TSV (Rainbow)"; do
    assert_file_contains "$SYNTAX/$syntax.sublime-settings" '"color_scheme": "Reading.sublime-color-scheme"' "$syntax names the rendered colour scheme"
done

section "the colour scheme templates carry no colour of their own"
assert_file_not_contains "$SCHEME_TPL" '#[0-9a-fA-F]\{3,8\}' "Reading has no hex value: every colour is a palette token"
assert_file_not_contains "$CODE_TPL" '#[0-9a-fA-F]\{3,8\}' "nor has Code"
for scope in rainbow1 keyword.rainbow2 entity.name.rainbow3 comment.rainbow4 string.rainbow5 \
    entity.name.tag.rainbow6 storage.type.rainbow7 support.rainbow8 constant.language.rainbow9 variable.language.rainbow10; do
    assert_file_contains "$SCHEME_TPL" "\"scope\": \"$scope\"" "a rule for Rainbow CSV's $scope"
done

section "the schemes render for every theme"
# WCAG contrast of two #rrggbb colours, to one decimal place
contrast() {
    python3 - "$1" "$2" <<'PY'
import sys
def lum(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    c = [v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4 for v in c]
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
a, b = sorted((lum(sys.argv[1]), lum(sys.argv[2])), reverse=True)
print(f"{(a + 0.05) / (b + 0.05):.1f}")
PY
}
for theme_dir in "$ROOT"/themes/*/; do
    theme=$(basename "$theme_dir")
    [[ "$theme" == _* ]] && continue
    [[ -f "$theme_dir/colors.toml" ]] || continue
    printf 'theme_name="%s"\nfont_family="Fira Code"\n' "$theme" > "$TEST_TMP/vars"
    bg=$(sed -n 's/^background *= *"\(#[0-9A-Fa-f]*\)".*/\1/p' "$theme_dir/colors.toml")
    fg=$(sed -n 's/^foreground *= *"\(#[0-9A-Fa-f]*\)".*/\1/p' "$theme_dir/colors.toml")
    mode=dark
    /usr/bin/grep -q '^mode *= *"light"' "$theme_dir/colors.toml" && mode=light
    for scheme in Reading Code; do
        tpl="$SCHEME_TPL"
        [[ "$scheme" == Code ]] && tpl="$CODE_TPL"
        out="$TEST_TMP/$theme.$scheme.sublime-color-scheme"
        assert_succeeds "$theme: $scheme renders" bash "$ROOT/scripts/theme-render.sh" "$theme_dir/colors.toml" "$TEST_TMP/vars" "$tpl" "$out"
        assert_succeeds "$theme: $scheme is JSON" json_ok "$out"
        assert_file_contains "$out" "\"name\": \"$scheme\"" "$theme: it is named $scheme"
        assert_file_contains "$out" "\"bg\": *\"$bg\"" "$theme: $scheme is on the theme's background ($bg)"
        # A rule that names an undefined variable is dropped by Sublime in silence.
        undefined=$(strict_json "$out" | python3 -c '
import json, re, sys
text = sys.stdin.read()
defined = set(json.loads(text)["variables"])
print(" ".join(sorted(set(re.findall(r"var\(([A-Za-z0-9_]+)\)", text)) - defined)))')
        assert_eq "$undefined" "" "$theme: every var() $scheme uses is defined"
    done
    assert_file_contains "$TEST_TMP/$theme.Reading.sublime-color-scheme" "\"shade\": *\"var(shade_$mode)\"" "$theme: Reading's accents are shaded for a $mode theme"
    # Code shows the theme's text colour as it is; Sublime only adjusts the
    # accents (min-contrast), so the palette itself has to carry the text.
    ratio=$(contrast "$fg" "$bg")
    assert_eq "$(python3 -c "print(int($ratio >= 7))")" "1" "$theme: text ($fg) reads at 7:1 or more on the background (it is $ratio:1)"
done

section "a theme apply installs the schemes and the preferences into the package"
MOCK="$TEST_TMP/dotfiles"
mkdir -p "$MOCK/scripts" "$MOCK/bin" "$MOCK/.config/ghostty" "$MOCK/.config/zed" "$MOCK/.config/vscode"
cp -R "$ROOT/themes" "$MOCK/themes"
for f in theme-utils.sh theme-render.sh theme-background.sh apply-theme.sh aerospace.sh _helpers.sh; do
    cp "$ROOT/scripts/$f" "$MOCK/scripts/"
done
for b in dotfiles-hook dotfiles-toggle; do
    cp "$ROOT/bin/$b" "$MOCK/bin/"
done
echo '{"theme": {"mode": "dark", "dark": "old"}}' > "$MOCK/.config/zed/settings.base.json"
printf '{\n  "workbench.colorTheme": "{{ vscode_theme }}"\n}\n' > "$MOCK/.config/vscode/settings.base.json"
export DOTFILES_DIR="$MOCK"
export DOTFILES_STATE_DIR="$HOME/.local/state/dotfiles"
INSTALLED="$MOCK/.config/sublime-text/Dotfiles"

bash "$MOCK/scripts/apply-theme.sh" tokyo-night true >/dev/null 2>&1
assert_file_contains "$INSTALLED/Reading.sublime-color-scheme" '"bg": *"#1a1b26"' "Reading.sublime-color-scheme carries Tokyo Night's background"
assert_file_contains "$INSTALLED/Reading.sublime-color-scheme" '"accent": *"#7aa2f7"' "and its accent"
assert_file_not_contains "$INSTALLED/Reading.sublime-color-scheme" '{{' "with no token left unresolved"
assert_file_contains "$INSTALLED/Code.sublime-color-scheme" '"bg": *"#1a1b26"' "Code.sublime-color-scheme is installed beside it, on the same background"
assert_file_not_contains "$INSTALLED/Code.sublime-color-scheme" '{{' "also fully resolved"
assert_file_contains "$INSTALLED/Preferences.sublime-settings" '"color_scheme": "Code.sublime-color-scheme"' "the preferences name Code for every file without a scheme of its own"
assert_succeeds "Preferences.sublime-settings is JSON" json_ok "$INSTALLED/Preferences.sublime-settings"
assert_file_contains "$INSTALLED/Preferences.sublime-settings" '"font_face": "Fira Code"' "the preferences carry the default font family"

mkdir -p "$DOTFILES_STATE_DIR"
echo "Menlo" > "$DOTFILES_STATE_DIR/font"
bash "$MOCK/scripts/apply-theme.sh" catppuccin-latte true >/dev/null 2>&1
assert_file_contains "$INSTALLED/Reading.sublime-color-scheme" '"bg": *"#eff1f5"' "a theme switch replaces the scheme (Latte's background)"
assert_file_contains "$INSTALLED/Reading.sublime-color-scheme" '"shade": *"var(shade_light)"' "shaded for a light theme"
assert_file_contains "$INSTALLED/Code.sublime-color-scheme" '"bg": *"#eff1f5"' "and Code follows the switch"
assert_file_contains "$INSTALLED/Preferences.sublime-settings" '"font_face": "Menlo"' "and the font follows dotfiles font set"
assert_file_contains "$ROOT/.gitignore" '^\.config/sublime-text/Dotfiles/Reading\.sublime-color-scheme$' "the generated scheme is gitignored"
assert_file_contains "$ROOT/.gitignore" '^\.config/sublime-text/Dotfiles/Code\.sublime-color-scheme$' "so is the one for code"
assert_file_contains "$ROOT/.gitignore" '^\.config/sublime-text/Dotfiles/Preferences\.sublime-settings$' "and so are the generated preferences"
assert_file_contains "$PREFS_TPL" '"font_face": "{{ font_family }}"' "the family is a token in the template, not a name"
