#!/usr/bin/env bash
# doc: Neovim — `.config/nvim`: the config tracks AstroNvim `^7`, treesitter is configured through AstroCore (where v6 and later read it) and not through options nvim-treesitter ignores, no call Neovim 0.12 deprecates is left, the incremental-selection keys are kept on the built-in, every Lua file parses, every bundled theme's plugin is in the spec whatever theme is active (so the lockfile is the same on every machine), `lazy-lock.json` is tracked and pins the plugins, and `scripts/nvim-plugins.sh` reports drift from it and restores to it with a stubbed `nvim` (only for this repo's config, within a time limit, never failing its caller, and with the tracked lockfile put back when lazy.nvim rewrites it from the installed plugins, so the plugins move to the lockfile and not the lockfile to the plugins)
# ============================================
# NEOVIM SUITE — .config/nvim
# ============================================
# The config is an AstroNvim user config: lazy.nvim downloads AstroNvim
# and some sixty plugins at first start, so the real thing cannot boot in
# a test without the network. What can be checked without it is the shape
# the installed AstroNvim major expects, and that the files are Lua.
# Neovim itself is only needed for the parse check; where it is not
# installed that check is left to a machine that has it.
# Usage: tests/run nvim   (or /opt/homebrew/bin/bash tests/nvim-test.sh)
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

NVIM="$ROOT/.config/nvim"

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║   Neovim Tests                                            ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo ""

section "the AstroNvim major"
assert_file_contains "$NVIM/lua/lazy_setup.lua" 'version = "^7"' "lazy_setup.lua tracks AstroNvim ^7 (it needs Neovim 0.12 or later)"
assert_file_contains "$NVIM/lua/lazy_setup.lua" 'update_notification = ' "with the option name v7 reads"
assert_file_not_contains "$NVIM/lua/lazy_setup.lua" 'update_notifications' "not the name it had before"

section "treesitter is configured where AstroNvim reads it"
# Since v6 nvim-treesitter is the rewrite on its main branch: its setup
# takes an install directory and nothing else, and ensure_installed,
# highlight and indent are AstroCore's `treesitter` options. A spec that
# hands them to nvim-treesitter still loads and does nothing.
ts_specs=$(/usr/bin/grep -l '^  "nvim-treesitter/nvim-treesitter",$' "$NVIM"/lua/plugins/*.lua || true)
for f in $ts_specs; do
    assert_file_contains "$f" '^if true then return {} end' "$(basename "$f") configures nvim-treesitter directly only as an inactive template"
done
assert_file_contains "$NVIM/lua/plugins/treesitter-config.lua" '^  "AstroNvim/astrocore",$' "treesitter-config.lua is an AstroCore spec"
assert_file_contains "$NVIM/lua/plugins/treesitter-config.lua" '^    treesitter = {$' "with a treesitter table"
for parser in ruby elixir markdown markdown_inline json yaml sql bash; do
    assert_file_contains "$NVIM/lua/plugins/treesitter-config.lua" "^        \"$parser\"" "the $parser parser is installed up front"
done
assert_file_not_contains "$NVIM/lua/plugins/treesitter-config.lua" 'incremental_selection' "the incremental_selection option, which no longer exists, is gone"
assert_file_contains "$NVIM/lua/plugins/treesitter-config.lua" '\["<C-Space>"\] = { "van", remap = true' "Ctrl-Space still starts a syntax-node selection, on Neovim's built-in"
assert_file_contains "$NVIM/lua/plugins/treesitter-config.lua" '\["<BS>"\] = { "in", remap = true' "and Backspace still shrinks it"

section "no call that Neovim 0.12 deprecates"
# From :h deprecated in Neovim 0.12. The plugin files that are inactive
# templates (first line returns) are AstroNvim's text, not this config.
active=""
for f in "$NVIM"/lua/*.lua "$NVIM"/lua/plugins/*.lua "$NVIM"/init.lua; do
    IFS= read -r first_line < "$f" || true
    [[ "$first_line" == "if true then return"* ]] || active+="$f"$'\n'
done
check_absent() {
    local pattern="$1" label="$2" hits=""
    while IFS= read -r f; do
        [[ -n "$f" ]] || continue
        if /usr/bin/grep -n -- "$pattern" "$f" >/dev/null; then
            hits+="${f#"$NVIM"/}: $(/usr/bin/grep -n -- "$pattern" "$f" | head -1)"$'\n'
        fi
    done <<< "$active"
    assert_eq "$hits" "" "$label"
}
check_absent 'codelens\.refresh' "vim.lsp.codelens.refresh() is not called (codelens.enable replaces it)"
check_absent 'client\.supports_method' "client.supports_method() is not called (client:supports_method replaces it)"
check_absent 'diagnostic\.goto_\(next\|prev\)' "vim.diagnostic.goto_next/goto_prev are not called (vim.diagnostic.jump replaces them)"
check_absent 'lspconfig\.util' "lspconfig.util is not required (vim.lsp.config takes root_markers)"
check_absent 'vim\.loop' "vim.loop is not used (vim.uv)"

section "the files are Lua"
if command -v nvim >/dev/null 2>&1; then
    cat > "$TEST_TMP/parse.lua" <<'LUA'
local bad = {}
for i = 1, #arg do
  local chunk, err = loadfile(arg[i])
  if not chunk then bad[#bad + 1] = err end
end
io.stdout:write(table.concat(bad, "\n"))
os.exit(#bad == 0 and 0 or 1)
LUA
    lua_files=()
    while IFS= read -r f; do lua_files+=("$f"); done < <(find "$NVIM" -name '*.lua' | sort)
    parses() { nvim --clean --headless -l "$TEST_TMP/parse.lua" "$@" >"$TEST_TMP/parse.out" 2>&1; }
    if parses "${lua_files[@]}"; then
        pass "all ${#lua_files[@]} Lua files under .config/nvim parse"
    else
        fail "all ${#lua_files[@]} Lua files under .config/nvim parse" "$(cat "$TEST_TMP/parse.out")"
    fi
    printf 'return {\n  "x",\n  opts = {\n' > "$TEST_TMP/broken.lua"
    assert_fails "a file with an unclosed table fails the same check" parses "$TEST_TMP/broken.lua"
else
    pass "nvim is not installed here; the parse check is left to a machine that has it"
fi

section "the plugin set does not depend on the theme"
# lazy.nvim drops a plugin that is not in the spec from the lockfile, so
# the theme a machine is on must not change which plugins the spec names.
if command -v nvim >/dev/null 2>&1; then
    cat > "$TEST_TMP/theme-spec.lua" <<'LUA'
-- arg[1]: theme.lua, arg[2]: the active theme's spec file ("" for none)
local home = os.getenv "HOME"
vim.fn.mkdir(home .. "/.local/state/dotfiles/current/theme", "p")
local state = home .. "/.local/state/dotfiles/current/theme/nvim.lua"
if arg[2] ~= "" then
  local fh = io.open(state, "w")
  fh:write(string.format("return { plugin_spec = %q }\n", arg[2]))
  fh:close()
else
  os.remove(state)
end
local names, eager = {}, {}
for _, plugin in ipairs(dofile(arg[1])) do
  if type(plugin[1]) == "string" then
    names[#names + 1] = plugin[1]
    if plugin.lazy == false then eager[#eager + 1] = plugin[1] end
  end
end
table.sort(names)
table.sort(eager)
io.stdout:write(table.concat(names, " ") .. " | loaded at start: " .. table.concat(eager, " ") .. "\n")
LUA
    theme_spec() { nvim --clean --headless -l "$TEST_TMP/theme-spec.lua" "$NVIM/lua/plugins/theme.lua" "$1" 2>&1; }
    all="RRethy/base16-nvim baliestri/aura-theme catppuccin/nvim folke/tokyonight.nvim kepano/flexoki-neovim"
    assert_eq "$(theme_spec "$ROOT/themes/aura/nvim/aura-theme.lua")" "$all | loaded at start: baliestri/aura-theme" "on aura: every bundled theme's plugin is in the spec, only aura's loads"
    assert_eq "$(theme_spec "$ROOT/themes/tokyo-night/nvim/tokyo-night-theme.lua")" "$all | loaded at start: folke/tokyonight.nvim" "on tokyo-night: the same plugins, only tokyonight loads"
    assert_eq "$(theme_spec "$ROOT/themes/_shared/nvim/dotfiles-theme.lua")" "$all | loaded at start: RRethy/base16-nvim" "on a palette-only theme: the same plugins again"
    assert_eq "$(theme_spec "")" "$all | loaded at start: " "with no theme rendered yet: the same plugins, none loaded"
else
    pass "nvim is not installed here; the theme spec check is left to a machine that has it"
fi

section "plugins follow the tracked lockfile"
# scripts/nvim-plugins.sh against a stand-in for lazy.nvim's plugin
# directory (two small repositories) and a stand-in `nvim`. The real
# restore downloads some sixty plugins, so no suite runs it.
require_command jq
SCRIPT="$ROOT/scripts/nvim-plugins.sh"
LOCK="$NVIM/lazy-lock.json"
assert_eq "$(cd "$ROOT" && git check-ignore -q .config/nvim/lazy-lock.json && echo ignored || echo tracked)" "tracked" "lazy-lock.json is not gitignored"
assert_eq "$(jq -r 'type' "$LOCK" 2>/dev/null)" "object" "it is JSON"
assert_eq "$(jq -r '."nvim-treesitter".branch' "$LOCK")" "main" "it pins nvim-treesitter on the branch AstroNvim v6 and later use"
for plugin in AstroNvim astrocore lazy.nvim render-markdown.nvim csvview.nvim; do
    assert_eq "$(jq -r --arg p "$plugin" '.[$p].commit | test("^[0-9a-f]{40}$")' "$LOCK")" "true" "$plugin is pinned to a full commit"
done

FAKE="$TEST_TMP/repo"
LAZY="$HOME/.local/share/nvim/lazy"
STUB="$TEST_TMP/stub"
CALLS="$TEST_TMP/nvim-calls.log"
mkdir -p "$FAKE/.config/nvim" "$FAKE/scripts" "$LAZY" "$STUB" "$HOME/.config"
cp "$SCRIPT" "$FAKE/scripts/"
: > "$CALLS"
mk_plugin() {
    git init -q -b main "$LAZY/$1"
    git -C "$LAZY/$1" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m one
    git -C "$LAZY/$1" rev-parse HEAD
}
alpha=$(mk_plugin alpha)
beta=$(mk_plugin beta)
write_lock() { printf '{\n  "alpha": { "branch": "main", "commit": "%s" },\n  "beta": { "branch": "main", "commit": "%s" }%s\n}\n' "$alpha" "$beta" "${1:-}" > "$FAKE/.config/nvim/lazy-lock.json"; }
write_lock
plugins() { PATH="$STUB:$PATH" DOTFILES_DIR="$FAKE" DOTFILES_STATE_DIR="$TEST_TMP/state" /bin/bash "$FAKE/scripts/nvim-plugins.sh" "$@" 2>&1; }
# base-test.sh sets DOTFILES_NO_NVIM_PLUGINS for every suite; these runs are the ones under test
restore() { env -u DOTFILES_NO_NVIM_PLUGINS PATH="$STUB:$PATH" DOTFILES_DIR="$FAKE" DOTFILES_STATE_DIR="$TEST_TMP/state" /bin/bash "$FAKE/scripts/nvim-plugins.sh" restore "$@" 2>&1; }
# NVIM_LIKE_LAZY makes the stand-in behave as lazy.nvim does on a machine
# that already has plugins. A start that finds a plugin missing installs
# it and then rewrites the lockfile from the commits that are installed;
# only a start with nothing missing gets to restore from the lockfile.
# "once": the first start is the kind that rewrites, the next restores.
# "always": every start rewrites.
cat > "$STUB/nvim" <<STUBEOF
#!/bin/bash
echo "nvim \$*" >> "$CALLS"
[[ -n "\${NVIM_STALL:-}" ]] && sleep 30
lock="$FAKE/.config/nvim/lazy-lock.json"
starts=\$(/usr/bin/grep -c '^nvim ' "$CALLS")
if [[ "\${NVIM_LIKE_LAZY:-}" == "always" || ( "\${NVIM_LIKE_LAZY:-}" == "once" && \$starts -eq 1 ) ]]; then
    printf '{\n  "alpha": { "branch": "main", "commit": "%s" },\n  "beta": { "branch": "main", "commit": "%s" }\n}\n' \\
        "\$(git -C "$LAZY/alpha" rev-parse HEAD)" "\$(git -C "$LAZY/beta" rev-parse HEAD)" > "\$lock"
elif [[ "\${NVIM_LIKE_LAZY:-}" == "once" ]]; then
    git -C "$LAZY/beta" reset -q --hard "\$(jq -r .beta.commit "\$lock")"
fi
exit 0
STUBEOF
chmod +x "$STUB/nvim"

assert_eq "$(plugins drift)" "" "plugins at their locked commits show no drift"
git -C "$LAZY/beta" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m two
write_lock ',
  "gamma": { "branch": "main", "commit": "0123456789abcdef0123456789abcdef01234567" }'
out=$(plugins drift)
assert_contains "$out" "beta $(git -C "$LAZY/beta" rev-parse --short=7 HEAD) != ${beta:0:7}" "a plugin that moved off its locked commit is named with both commits"
assert_contains "$out" "gamma missing" "and one that is not installed"
assert_not_contains "$out" "alpha" "one that matches is not"

out=$(plugins restore)
assert_eq "$out" "" "restore does nothing under DOTFILES_NO_NVIM_PLUGINS, which every suite sets"
out=$(restore)
assert_eq "$out$(cat "$CALLS")" "" "nor where ~/.config/nvim is not this repo's config"
ln -s "$FAKE/.config/nvim" "$HOME/.config/nvim"
rc=0
out=$(restore) || rc=$?
assert_eq "$rc" "0" "restore never fails its caller"
assert_file_contains "$CALLS" '^nvim --headless +Lazy! restore +qa$' "with the config linked, Neovim is started headless to restore"
assert_contains "$out" "2 of 3 are not at their locked commit" "what is still off the lockfile afterwards is counted"
assert_contains "$out" "gamma missing" "and listed"
assert_file_exists "$TEST_TMP/state/nvim-restore.log" "the run's own output is kept in the state dir"
write_lock
git -C "$LAZY/beta" reset -q --hard "$beta"
assert_contains "$(restore)" "all 2 at the commits in lazy-lock.json" "a restore that lands on the lockfile says so"
started=$SECONDS
out=$(NVIM_STALL=1 restore --timeout 1)
assert_contains "$out" "still installing after 1s" "a run that does not finish is stopped at the timeout"
assert_eq "$(( SECONDS - started < 10 ))" "1" "without waiting it out"

section "a machine that already has plugins"
# The case the first real run got wrong: beta is installed at another
# commit than the lockfile names, and the first start rewrites the
# lockfile with that commit. The restore has to end with the plugin at
# the tracked commit and the tracked file as it was.
git -C "$LAZY/beta" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m three
write_lock
cp "$FAKE/.config/nvim/lazy-lock.json" "$TEST_TMP/lock.tracked"
: > "$CALLS"
out=$(NVIM_LIKE_LAZY=once restore)
assert_contains "$out" "all 2 at the commits in lazy-lock.json" "the restore still ends on the lockfile"
assert_eq "$(git -C "$LAZY/beta" rev-parse HEAD)" "$beta" "the plugin was moved to the commit the tracked lockfile names"
assert_succeeds "and the tracked lockfile is as it was, not rewritten with the old commit" cmp -s "$FAKE/.config/nvim/lazy-lock.json" "$TEST_TMP/lock.tracked"
assert_eq "$(/usr/bin/grep -c '^nvim ' "$CALLS")" "2" "in two passes: one that installs and rewrites, one that restores"
git -C "$LAZY/beta" -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m four
: > "$CALLS"
out=$(NVIM_LIKE_LAZY=always restore)
assert_contains "$out" "1 of 2 are not at their locked commit after 5 passes" "a machine that never settles is reported, after a bounded number of passes"
assert_succeeds "with the tracked lockfile still put back" cmp -s "$FAKE/.config/nvim/lazy-lock.json" "$TEST_TMP/lock.tracked"
git -C "$LAZY/beta" reset -q --hard "$beta"

section "who runs the restore"
assert_file_contains "$ROOT/install.sh" 'scripts/nvim-plugins.sh" restore' "install.sh installs the plugins at their locked commits"
assert_file_contains "$ROOT/update.sh" 'scripts/nvim-plugins.sh" restore' "update.sh follows a pulled lockfile"
assert_file_contains "$ROOT/bin/dotfiles-sync" 'scripts/nvim-plugins.sh" restore' "so does dotfiles sync"
assert_file_contains "$ROOT/update.sh" '_nvim_lock_pulled' "update.sh restores only when the pull changed the lockfile"
assert_succeeds "the script parses under /bin/bash 3.2" /bin/bash -n "$SCRIPT"
