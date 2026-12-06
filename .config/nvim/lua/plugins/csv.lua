-- CSV and TSV as a table: columns lined up with virtual text, the header
-- row kept in view. Display only; the buffer holds the file as it is on
-- disk, so editing and saving work as usual. The save rules for data
-- files are in after/ftplugin/csv.lua.
---@type LazySpec
return {
  "hat0uma/csvview.nvim",
  ft = { "csv", "tsv" },
  cmd = { "CsvViewEnable", "CsvViewDisable", "CsvViewToggle", "CsvViewInfo" },
  dependencies = { "AstroNvim/astrocore" },
  opts = {
    view = {
      display_mode = "border",
    },
    -- Field text objects only. The plugin's optional Tab and Enter jumps
    -- are left off: in a TSV, Tab has to type a tab.
    keymaps = {
      textobject_field_inner = { "if", mode = { "o", "x" } },
      textobject_field_outer = { "af", mode = { "o", "x" } },
    },
  },
  config = function(_, opts)
    require("csvview").setup(opts)
    -- Open data files as a table, and give each a key to see the raw text
    local group = vim.api.nvim_create_augroup("dotfiles_csvview", { clear = true })
    local function attach(buf)
      if not vim.api.nvim_buf_is_valid(buf) then return end
      require("astrocore").set_mappings({
        n = {
          ["<LocalLeader>t"] = { "<Cmd>CsvViewToggle<CR>", desc = "Table view on/off" },
        },
      }, { buffer = buf })
      if not require("csvview").is_enabled(buf) then require("csvview").enable(buf) end
    end
    vim.api.nvim_create_autocmd("FileType", {
      group = group,
      pattern = { "csv", "tsv" },
      desc = "Show CSV and TSV as a table",
      callback = function(args) attach(args.buf) end,
    })
    -- The buffer whose FileType event loaded this plugin
    if vim.tbl_contains({ "csv", "tsv" }, vim.bo.filetype) then attach(vim.api.nvim_get_current_buf()) end
  end,
}
