# Theming

Read this before changing colours, fonts, the prompt palette, or anything that looks like a hex value.

## One palette, rendered everywhere

```
themes/<name>/colors.toml          ← THE source of colours (edit this)
themes/<name>/theme.conf           ← editor theme names, bat/delta theme, Warp
themes/<name>/overrides/<file>     ← optional hand-written replacement for one rendered file
themes/_templates/<file>.tpl       ← one template per app ({{ accent }}, {{ mix background foreground 10% }})
        │  dotfiles theme <name>
        ▼
~/.local/state/dotfiles/current/theme/<file>   ← rendered output (never edit)
```

Apps read the rendered directory: Starship (`$STARSHIP_CONFIG`), lazygit (`$LG_CONFIG_FILE`), WezTerm and Neovim (`dofile`), git-delta (`[include]`), fzf (`~/.zshrc-theme-env`), Claude Code (`~/.claude/themes/dotfiles.json`, and its status line sources `claude-statusline.sh`), glow (`~/Library/Preferences/glow/glow.yml` is generated to name the rendered `glow.json` and wrap at 88; never edit it, change `themes/_templates/glow.yml.tpl`). Ghostty, Zellij, sketchybar and borders get a gitignored generated copy inside their config dir. Zed and VS Code have their theme *name* written into their settings. Sublime Text gets `Reading.sublime-color-scheme` (the softened colours its Markdown, CSV and TSV settings name) and `Preferences.sublime-settings` (the font family) generated into `.config/sublime-text/Dotfiles/`, the package linked into its `Packages` folder; code files there keep the scheme chosen in Sublime.

Themes: `tokyo-night`, `aura`, `catppuccin` (dark) and `catppuccin-latte`, `flexoki-light` (light). A theme's `mode` drives `{{ is_light }}` in templates, Zed's `theme.mode` and slot, and the macOS appearance (`dark-mode` CLI, else `osascript`; off with `dotfiles toggle appearance off` or `DOTFILES_NO_APPEARANCE=1`).

Palette keys (same schema as Omarchy themes): `mode`, `accent`, `selection`, `muted`, `background`, `dark_background`, `darker_background`, `lighter_background`, `foreground`, `dark_foreground`, `light_foreground`, `bright_foreground`, `black`, `red`, `green`, `yellow`, `blue`, `magenta`, `cyan`, `orange`, `purple`, `bright_*`. Missing keys are derived (accent from blue, muted from a fg/bg blend, bright shades 20% toward white).

## Do

- Change a colour: edit `themes/<name>/colors.toml`, then `dotfiles theme <name>`.
- Change how one app uses colours: edit `themes/_templates/<app>.tpl` (affects every theme), then re-apply.
- Hand-tune one app for one theme: copy the rendered file to `themes/<name>/overrides/<file>`, edit, re-apply.
- Add a theme: `dotfiles add-theme <name>` (or paste an Omarchy `colors.toml`), fill `theme.conf`, put the lazy.nvim spec in `nvim/<name>-theme.lua` (or leave it out: the palette-driven `dotfiles` colorscheme is used), `dotfiles theme <name>`.
- Install someone else's theme: `dotfiles theme install <git-url>` (clones to `~/.config/dotfiles/themes/<name>/`; a cloned theme contributes colour data only, its `nvim/*.lua`, code-capable overrides and symlinks are dropped at staging). `dotfiles theme remove <name>` undoes it.
- See the active theme: `cat ~/.dotfiles-theme` or `dotfiles health` (Theme Assets section).
- Desktop picture: `dotfiles theme bg next` (also `set <img>`, `list`, `current`, `generate`, `dir`) cycles `themes/<name>/backgrounds/`, `~/.config/dotfiles/backgrounds/<name>/`, the files directly in `~/.config/dotfiles/backgrounds/` (one folder for every theme; `dir --shared` opens it), then the gradient generated from the palette; `dotfiles theme bg pick` lets the user choose from a list with previews (interactive: suggest it, do not run it), `dotfiles theme bg set <image>` pins one, and `--screen <n|name>` puts it on one screen only (`dotfiles theme bg screens` lists them). A picture for every screen goes on every Space at once, including Spaces not in front and screens plugged in later: it is written into macOS's wallpaper store as the entry "Show on all Spaces" uses and WallpaperAgent is restarted (`dotfiles toggle background-all-spaces off` for the public call only). One screen's picture, or a store that cannot be written, goes through desktoppr when installed, else AppKit with nothing to install, which reach only the Space in front. `dotfiles theme bg daily --install` fetches a new 4K picture every day (Bing's picture of the day, a space picture from NOIRLab every other day unless `dotfiles toggle daily-space off`; anything that measures under 3840 x 2160 is refused) and a theme switch then keeps the day's picture; macOS sets it only on the Space each screen has in front, so later runs bring screens that were missed up to date; `--remove` stops it, `--status` shows today's, `--skip` replaces one the user does not want with a fresh one that is never shown again. `dotfiles toggle background off` to leave the desktop alone.

## Do not

- Put a hex colour in `ghostty/config`, `zellij/config.kdl`, `sketchybarrc`, `bordersrc`, `starship.toml`, `lazygit/config.yml`, `wezterm.lua`, `.gitconfig`. The theme switch will not know about it and the next theme will look wrong.
- Edit `~/.config/ghostty/theme.generated`, `~/.config/zellij/themes/dotfiles.kdl`, `~/.config/sketchybar/colors.sh`, `~/.config/borders/colors.sh`, Sublime Text's `Packages/Dotfiles/Reading.sublime-color-scheme`, `Packages/Dotfiles/Code.sublime-color-scheme` or `Packages/Dotfiles/Preferences.sublime-settings`, or anything under `~/.local/state/dotfiles/`. For Sublime's colours edit `themes/_templates/sublime-reading.sublime-color-scheme.tpl` (Markdown, CSV, TSV) or `sublime-code.sublime-color-scheme.tpl` (every other file).
- Change `theme "dotfiles"` in `zellij/config.kdl` or `palette = "dotfiles"` in the starship template; those names are fixed on purpose.

## After applying

- New shell for the prompt and fzf (`exec zsh`), `cmd+shift+,` in Ghostty, restart Neovim (`:Lazy sync` if the theme plugin is new), Zellij and WezTerm on next launch. sketchybar reloads by itself.
- `dotfiles theme` prints manual steps for Slack, Chrome, Zen, Telegram.
- Automation on theme change: scripts in `~/.config/dotfiles/hooks/theme-set.d/` run with the theme name as `$1`.

## Fonts

The monospace family is one setting: `dotfiles font set <family>` (default Fira Code, `dotfiles font current`/`list`). It reaches Ghostty and WezTerm through the rendered theme dir (`{{ font_family }}` in `ghostty-font.tpl`, installed as `~/.config/ghostty/font.generated`, and `wezterm-font.lua.tpl`), Zed (`buffer_font_family`) and VS Code (`editor.fontFamily`) through their generated `settings.json`, and Sublime Text (`font_face`) through the generated `Preferences.sublime-settings` in its `Dotfiles` package; do not edit the family in those files, it is overwritten at the next render. Sizes stay per app: Ghostty `font-size` in `~/.config/ghostty/config`, WezTerm `config.font_size` in `~/.wezterm.lua`, Zed `buffer_font_size` in `~/.config/zed/settings.json`. sketchybar: `icon.font`/`label.font` in `sketchybarrc`. Fonts are installed from the Brewfile `fonts` group.
