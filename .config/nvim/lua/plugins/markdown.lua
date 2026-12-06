-- Markdown rendered in place: headings, lists, tables, code blocks and
-- links are drawn over the buffer while reading, and the raw text comes
-- back on the line being edited. Display only (extmarks); the file and
-- the buffer's text are never changed. The wrapping rules for Markdown
-- are in after/ftplugin/markdown.lua.
---@type LazySpec
return {
  "MeanderingProgrammer/render-markdown.nvim",
  ft = { "markdown" },
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  opts = {
    file_types = { "markdown" },
  },
}
