-- Treesitter for Rails/Elixir development
--
-- From AstroNvim v6, nvim-treesitter (its `main` branch) only downloads
-- parsers; highlighting, indentation and which parsers to install are
-- AstroCore's `treesitter` options. Options given to nvim-treesitter itself
-- are ignored.
---@type LazySpec
return {
  "AstroNvim/astrocore",
  ---@type AstroCoreOpts
  opts = {
    treesitter = {
      highlight = true,
      indent = true,
      -- Install a missing parser when a buffer of that language is opened
      auto_install = true,
      -- Only the languages actually used, installed up front
      ensure_installed = {
        -- Core Neovim
        "lua",
        "vim",
        "vimdoc",
        "query",

        -- Ruby/Rails
        "ruby",
        "embedded_template", -- ERB templates

        -- Elixir/Phoenix
        "elixir",
        "heex", -- Phoenix templates
        "eex", -- Elixir templates

        -- Web development
        "html",
        "css",
        "scss",
        "javascript",
        "typescript",
        "tsx",
        "json",
        "yaml",

        -- SQL (for Rails migrations)
        "sql",

        -- Markdown for docs
        "markdown",
        "markdown_inline",

        -- Git
        "git_config",
        "git_rebase",
        "gitcommit",
        "gitignore",

        -- Shell scripting
        "bash",

        -- Config files
        "toml",
        "dockerfile",
      },
    },
    -- Incremental selection is built into Neovim 0.12 (`an` and `in` in
    -- visual mode, :h treesitter-incremental-selection). These keep the
    -- keys the old nvim-treesitter option gave: Ctrl-Space starts on the
    -- node under the cursor and grows the selection, Backspace shrinks it.
    mappings = {
      n = {
        ["<C-Space>"] = { "van", remap = true, desc = "Select the syntax node under the cursor" },
      },
      x = {
        ["<C-Space>"] = { "an", remap = true, desc = "Grow the selection to the parent node" },
        ["<BS>"] = { "in", remap = true, desc = "Shrink the selection to the child node" },
      },
    },
  },
}
