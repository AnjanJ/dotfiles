#!/usr/bin/env bash
# doc: Neovim — `.config/nvim`: the config tracks AstroNvim `^7`, treesitter is configured through AstroCore (where v6 and later read it) and not through options nvim-treesitter ignores, no call Neovim 0.12 deprecates is left, the incremental-selection keys are kept on the built-in, and every Lua file parses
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
