-- TSV: the CSV rules, plus room for the tabs.
vim.cmd "runtime! after/ftplugin/csv.lua"

-- Wide tab stops keep short columns apart before the table view lines
-- them up. Display only: the file keeps one tab per separator.
vim.opt_local.tabstop = 8
vim.opt_local.shiftwidth = 8
