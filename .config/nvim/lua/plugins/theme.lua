-- Theme plugins: the active one loaded, the others installed and left alone.
--
-- `dotfiles theme <name>` writes ~/.local/state/dotfiles/current/theme/nvim.lua
-- with the path of themes/<name>/nvim/<name>-theme.lua; this file loads that
-- spec so switching themes never edits anything tracked in git. Without a
-- rendered theme (fresh clone) AstroNvim's default astrodark is used.
--
-- The plugins of the other bundled themes are added as well, lazily, so
-- nothing loads them. That keeps the set of plugins the same on every
-- machine whatever theme it is on, which is what lets lazy-lock.json be
-- tracked: lazy.nvim drops a plugin that is not in the spec from the
-- lockfile, so a theme plugin chosen per machine would rewrite the file on
-- each one. It also means a theme switch needs no download.

-- A theme's spec file returns one plugin or a list of them
local function plugins_of(spec)
  if type(spec) ~= "table" then return {} end
  if type(spec[1]) == "string" or spec.dir then return { spec } end
  return spec
end

local specs, seen = {}, {}

local theme_ok, theme = pcall(dofile, os.getenv "HOME" .. "/.local/state/dotfiles/current/theme/nvim.lua")
if theme_ok and type(theme) == "table" and theme.plugin_spec then
  local spec_ok, spec = pcall(dofile, theme.plugin_spec)
  if spec_ok and type(spec) == "table" then
    for _, plugin in ipairs(plugins_of(spec)) do
      specs[#specs + 1] = plugin
      if type(plugin[1]) == "string" then seen[plugin[1]] = true end
    end
  else
    vim.schedule(function()
      vim.notify("dotfiles theme: could not load " .. theme.plugin_spec, vim.log.levels.WARN)
    end)
  end
end

-- The repo's themes/ folder, found from where this file really lives
-- (~/.config/nvim is a link into the repo): four levels up from lua/plugins.
local here = vim.uv.fs_realpath(debug.getinfo(1, "S").source:sub(2))
local themes = here and vim.fs.normalize(vim.fs.dirname(here) .. "/../../../../themes")
if themes and vim.uv.fs_stat(themes) then
  local files = vim.fn.glob(themes .. "/*/nvim/*-theme.lua", true, true)
  table.sort(files)
  for _, file in ipairs(files) do
    local ok, spec = pcall(dofile, file)
    if ok then
      for _, plugin in ipairs(plugins_of(spec)) do
        local repo = plugin[1]
        if type(repo) == "string" and not seen[repo] then
          seen[repo] = true
          specs[#specs + 1] = { repo, name = plugin.name, lazy = true }
        end
      end
    end
  end
end

return specs
