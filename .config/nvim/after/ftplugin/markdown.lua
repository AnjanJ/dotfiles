-- Markdown: prose wraps on screen and the file keeps its full lines.
-- The same rules hold in Zed, VS Code and Sublime Text;
-- tests/editors-test.sh checks each editor for them.

-- Soft wrap at word boundaries, with wrapped lines indented like the
-- line they continue (so a wrapped list item stays under its text).
vim.opt_local.wrap = true
vim.opt_local.linebreak = true
vim.opt_local.breakindent = true

-- Never hard-wrap: no text width, and no automatic formatting of text
-- or paragraphs while typing. `gq` still works when asked for.
vim.opt_local.textwidth = 0
vim.opt_local.formatoptions:remove { "t", "a" }

-- Two trailing spaces are a line break. Neovim does not trim on its own,
-- but a project's .editorconfig can ask it to, and can set a line length
-- that turns into hard wrapping. Neither is applied to Markdown.
vim.b.editorconfig = false
