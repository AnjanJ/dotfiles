#!/usr/bin/env bash
# ============================================
# END-TO-END INSTALL
# ============================================
# Runs the real install.sh, under /bin/bash 3.2 (the curl-bootstrap
# interpreter), into a fresh HOME with `--groups core`, then checks the
# machine the way a first login would find it.
#
# Deliberately NOT under tests/*-test.sh: it installs real Homebrew
# packages and takes minutes. CI runs it in its own job; locally it is
# `/bin/bash tests/e2e/install-e2e.sh`.
#
# It installs from a COPY of the checkout, not the checkout itself. The
# symlinks land in the temporary HOME but they point at the repo, and
# install.sh then writes through them: git setup edits .gitconfig, the
# theme step refreshes the gitignored rendered copies. On a copy that
# is contained; on the real checkout it would rewrite tracked files.
# ============================================
set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/base-test.sh"

require_command brew
require_command git
require_command zsh

THEME="${DOTFILES_THEME:-tokyo-night}"
LOG="$TEST_TMP/install.log"
E2E_ROOT="$TEST_TMP/dotfiles"
cp -R "$ROOT" "$E2E_ROOT"
# Drop gitignored files (the generated settings and theme files a used
# checkout has) so the copy looks like a fresh clone, as on CI. Without
# this a link to a file that only a render creates passes locally and
# fails on a new machine.
git -C "$E2E_ROOT" clean -fdXq 2>/dev/null || true
# Local edits in the checkout come along with the copy; remember them so
# the "install rewrote a tracked file" check below only sees new drift.
DIRTY_BEFORE=$(git -C "$E2E_ROOT" status --porcelain 2>/dev/null || true)

# Sublime Text is a cask outside the core group, so nothing installs it
# here. A stand-in app and a stand-in for the Package Control download
# (read from disk, with its own checksum) let the install go through what
# it does on a machine where the app is installed and has never been
# opened, without the app or the network.
export SUBLIME_APP="$TEST_TMP/Applications/Sublime Text.app"
mkdir -p "$SUBLIME_APP"
printf 'stand-in for the package\n' > "$TEST_TMP/pc.sublime-package"
export SUBLIME_PC_URL="file://$TEST_TMP/pc.sublime-package"
SUBLIME_PC_SHA256="$(shasum -a 256 "$TEST_TMP/pc.sublime-package" | cut -d' ' -f1)"
export SUBLIME_PC_SHA256

# Never block on a password prompt; CI has passwordless sudo, a laptop
# does not. Keep the runner's login shell alone (install.sh only calls
# chsh when $SHELL is not zsh). Skip the brew self-update: it is slow
# and not what this test is about.
export DOTFILES_NO_SUDO=1
export SHELL=/bin/zsh
export HOMEBREW_NO_AUTO_UPDATE=1
export HOMEBREW_NO_INSTALL_CLEANUP=1

section "Fresh install under /bin/bash $(/bin/bash -c 'echo "$BASH_VERSION"') into $HOME"

if /bin/bash "$E2E_ROOT/install.sh" \
    --groups core \
    --name "CI Tester" \
    --email "ci@example.com" \
    --ssh skip \
    --no-macos-defaults \
    --no-runtimes \
    >"$LOG" 2>&1; then
    pass "install.sh exits 0"
else
    fail "install.sh exits 0" "$(tail -60 "$LOG")"
fi

assert_file_contains "$LOG" "Every selected package installed cleanly" "no package in the core group failed"
assert_file_contains "$LOG" "Theme: $THEME" "theme $THEME selected without a prompt"
assert_file_contains "$LOG" "Trusted taps: " "the Brewfile's third-party taps are trusted before the bundle"
assert_file_contains "$LOG" "All symlinks processed" "symlink step ran"
assert_file_not_contains "$LOG" "Warning: unknown option" "every flag was recognised"

section "Managed symlinks"

# Ask the map itself, so a new entry is covered the day it is added.
DOTFILES_DIR="$E2E_ROOT"
source "$E2E_ROOT/scripts/symlink-map.sh"

_LINK_OK=0
_LINK_BAD=""
_check_link() {
    local source="$1" target="$2" name="$3"
    if [[ -L "$target" && "$(readlink "$target")" == "$source" ]]; then
        _LINK_OK=$((_LINK_OK + 1))
    else
        _LINK_BAD="$_LINK_BAD
  $name: $target -> $(readlink "$target" 2>/dev/null || echo '(missing)')"
    fi
}
dotfiles_for_each_link _check_link
if [[ -z "$_LINK_BAD" ]]; then
    pass "all $_LINK_OK mapped symlinks point into the installed copy"
else
    fail "all mapped symlinks point into the installed copy" "broken:$_LINK_BAD"
fi
if [[ "$_LINK_OK" -gt 20 ]]; then
    pass "the map is not empty ($_LINK_OK links)"
else
    fail "the map is not empty" "only $_LINK_OK links checked"
fi

section "State written by the install"

assert_eq "$(cat "$HOME/.dotfiles-theme")" "$THEME" "~/.dotfiles-theme records the theme"
assert_file_contains "$HOME/.dotfiles-packages" "^+core$" "~/.dotfiles-packages records the core group"
assert_file_exists "$HOME/.local/state/dotfiles/toggles/aerospace.off" "--groups core leaves AeroSpace out, so its flag is off"
assert_file_contains "$LOG" "AeroSpace: left out of this machine" "and the install says so"
assert_file_contains "$LOG" "AeroSpace is not in use on this machine" "the closing notes do not send you to start it"
assert_file_contains "$HOME/Library/LaunchAgents/com.dotfiles.aerospace.plist" "$E2E_ROOT/bin/dotfiles-aerospace-login" "the AeroSpace login agent is written all the same"

THEME_STATE="$HOME/.local/state/dotfiles/current/theme"
assert_dir_exists "$THEME_STATE" "theme rendered into ~/.local/state"
for rendered in ghostty zellij.kdl starship.toml sketchybar-colors.sh claude.json; do
    assert_file_exists "$THEME_STATE/$rendered" "rendered $rendered present"
done
assert_file_not_exists "$HOME/.local/state/dotfiles/next-theme" "no staging directory left behind"

section "Editors on a new machine"
# What the editors are told about Markdown, CSV and TSV has to be there
# after the first install, not after a later sync: the generated settings
# with the rules in them, and Sublime Text's setup linked before the app
# has ever been opened. tests/editors-test.sh checks the rules in the
# tracked files; this checks they reach a new HOME.
ZED_LIVE="$E2E_ROOT/.config/zed/settings.json"
VSCODE_LIVE="$E2E_ROOT/.config/vscode/settings.json"
assert_symlink "$HOME/.config/zed/settings.json" "$ZED_LIVE" "Zed reads the generated settings.json"
assert_eq "$(jq -r '.languages.Markdown.format_on_save' "$ZED_LIVE")" "off" "Zed: Markdown is not formatted on save"
assert_eq "$(jq -r '.languages["Rainbow TSV (⭲)"] | "\(.hard_tabs) \(.remove_trailing_whitespace_on_save) \(.ensure_final_newline_on_save)"' "$ZED_LIVE")" "true false false" "Zed: a TSV keeps its tabs and is not rewritten on save"
assert_eq "$(jq -r '.auto_install_extensions["rainbow-csv"]' "$ZED_LIVE")" "true" "Zed: the CSV extension is set to install itself"
assert_eq "$(jq -r '.theme | .[.mode]' "$ZED_LIVE")" "Tokyo Night" "Zed: with the theme filled in"
assert_file_contains "$VSCODE_LIVE" '"\[markdown\]": {' "VS Code: the generated settings carry the Markdown block"
assert_file_contains "$VSCODE_LIVE" '"\[csv\]\[tsv\]' "VS Code: and the CSV and TSV block"
assert_file_not_contains "$VSCODE_LIVE" '{{' "VS Code: with the theme and font filled in"
for copy in zed-settings.rendered.json vscode-settings.rendered.json; do
    assert_file_exists "$HOME/.local/state/dotfiles/$copy" "$copy is kept for the next render to compare against"
done
ST="$HOME/Library/Application Support/Sublime Text"
assert_file_contains "$LOG" "Sublime Text: created its Packages folders" "Sublime Text: its folders are made during the install"
assert_symlink "$ST/Packages/Dotfiles" "$E2E_ROOT/.config/sublime-text/Dotfiles" "Sublime Text: the package is linked before the first launch"
for syntax in "Markdown" "CSV (Rainbow)" "TSV (Rainbow)"; do
    assert_symlink "$ST/Packages/User/$syntax.sublime-settings" "$E2E_ROOT/.config/sublime-text/User/$syntax.sublime-settings" "Sublime Text: $syntax settings are linked"
done
assert_file_exists "$ST/Installed Packages/Package Control.sublime-package" "Sublime Text: Package Control is in place"
for generated in Reading.sublime-color-scheme Code.sublime-color-scheme Preferences.sublime-settings; do
    assert_file_exists "$E2E_ROOT/.config/sublime-text/Dotfiles/$generated" "Sublime Text: $generated is rendered into the package"
done

section "Core packages"

_formulae="$(brew list --formula -1)"
for tool in starship mise fzf zoxide eza bat atuin ripgrep fd jq; do
    assert_contains "$_formulae" "$tool" "brew formula $tool installed"
done

section "The shell that results"

# An interactive zsh must start cleanly against the linked .zshrc with
# only the core group present. stderr is the assertion: plugin loaders
# and init hooks that reference missing tools print there. Without a
# tty zsh refuses to turn on line editing ("can't change option: zle")
# from the init snippets; that line says nothing about the config.
# Start in HOME like a login shell would: from the checkout, mise would
# instead complain about the repo's own untrusted config.toml.
_zsh_err="$( (cd "$HOME" && zsh -i -c 'exit 0' </dev/null 2>&1 >/dev/null || echo "zsh exited $?") | /usr/bin/grep -v "can't change option: zle" || true)"
assert_eq "$_zsh_err" "" "interactive zsh starts without errors"

section "Second run is idempotent, driven by an answers file"

# The same choices as the flags above, from a JSON answers file this time
ANSWERS="$TEST_TMP/answers.json"
cat > "$ANSWERS" <<EOF_ANSWERS
{
  "name": "CI Tester",
  "email": "ci@example.com",
  "groups": ["core"],
  "ssh": "skip",
  "macos_defaults": false,
  "runtimes": false
}
EOF_ANSWERS
if /bin/bash "$E2E_ROOT/install.sh" --answers "$ANSWERS" >"$LOG.2" 2>&1; then
    pass "install.sh exits 0 on a re-run"
else
    fail "install.sh exits 0 on a re-run" "$(tail -60 "$LOG.2")"
fi
assert_file_contains "$LOG.2" "Answers from $ANSWERS: name, email, ssh, groups, macos_defaults=false, runtimes=false" "answers file read and applied"
assert_file_contains "$LOG.2" "Every selected package installed cleanly" "groups from the answers file honoured"
assert_file_not_contains "$LOG.2" "replaced existing directory" "re-run replaced nothing"
assert_file_not_contains "$LOG.2" "Sublime Text: " "re-run has nothing to prepare for Sublime Text"
assert_file_not_contains "$LOG.2" "adopted into" "re-run takes no generated editor settings for an in-app edit"
assert_file_contains "$LOG.2" "Personal Git identity: CI Tester <ci@example.com>" "re-run keeps the git identity"
assert_eq "$(git config --file "$E2E_ROOT/.gitconfig" user.name)" "CI Tester" "identity written through ~/.gitconfig"

section "Tracked files stay clean"
# Configs are symlinked into $HOME, so anything the install writes with
# `git config --global` or sed lands in the checkout. Identity is the one
# tracked value the install is meant to set, and the theme step retints
# the Zed and VS Code settings in place (they have no include mechanism;
# see docs/OMARCHY_QUATTRO_COMPARISON.md, Tier 2 item 2). Nothing else
# may change.
_dirty_after=$(git -C "$E2E_ROOT" status --porcelain 2>/dev/null || true)
_new_dirt=$(comm -13 <(printf '%s\n' "$DIRTY_BEFORE" | sort) <(printf '%s\n' "$_dirty_after" | sort) \
    | grep -vE '^ M \.gitconfig$' || true)
assert_eq "$_new_dirt" "" "install changed no tracked file other than .gitconfig and the retinted editor settings"
_gitconfig_drift=$(git -C "$E2E_ROOT" diff -U0 -- .gitconfig | grep -E '^[-+][^-+]' | grep -vE '^[-+][[:space:]]*(name|email) = ' || true)
assert_eq "$_gitconfig_drift" "" ".gitconfig changed on identity lines only (no editor or excludesfile rewrite)"
_LINK_OK=0
_LINK_BAD=""
dotfiles_for_each_link _check_link
if [[ -z "$_LINK_BAD" ]]; then
    pass "symlinks unchanged after the re-run"
else
    fail "symlinks unchanged after the re-run" "broken:$_LINK_BAD"
fi
