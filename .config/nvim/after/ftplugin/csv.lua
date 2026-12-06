-- CSV and other delimited data: one record per line, shown as written,
-- and a save changes nothing. The same rules hold in Zed, VS Code and
-- Sublime Text; tests/editors-test.sh checks each editor for them.
-- tsv.lua runs this file and adds its own.

-- One record per line: scroll sideways instead of wrapping.
vim.opt_local.wrap = false

-- Tab types a tab. In a TSV the tab is the data.
vim.opt_local.expandtab = false
vim.opt_local.softtabstop = 0

-- A file that ends without a newline is saved without one. (Neovim never
-- trims trailing whitespace on its own, so there is nothing to turn off
-- for that.)
vim.opt_local.fixendofline = false

-- Nothing reflows a line while typing.
vim.opt_local.textwidth = 0
vim.opt_local.formatoptions = ""

-- A project's .editorconfig can ask Neovim to trim trailing whitespace on
-- save and to add a final newline. That is right for code and would
-- rewrite data, so it is not applied to these buffers.
vim.b.editorconfig = false
