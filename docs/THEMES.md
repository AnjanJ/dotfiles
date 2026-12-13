# Theming

Choose between **[Tokyo Night](https://github.com/folke/tokyonight.nvim)** (dark blue), **[Aura Dark](https://github.com/daltonmenezes/aura-theme)** (deep purple), or **[Catppuccin Mocha](https://github.com/catppuccin/catppuccin)** (warm pastels) during install, and switch anytime after. Two light themes, **Catppuccin Latte** and **[Flexoki Light](https://stephango.com/flexoki)**, switch macOS to light appearance along with every app.

The theme is applied across **23 apps**: 19 configured automatically, 4 with manual one-click instructions.

| Auto-configured (19) | Manual — links provided (4) |
|----------------------|------------------------------|
| Ghostty, WezTerm, Zellij, Starship, Neovim, Zed, VS Code, Warp, bat, git-delta, fzf, lazygit, eza, glow, borders, sketchybar, Claude Code, Sublime Text, Xcode (when installed and the theme ships a file for it) | Slack, Chrome, Zen/Firefox, Telegram |

Sublime Text gets three things from every theme: `Reading`, a softened colour scheme that its Markdown, CSV and TSV settings use, `Code`, the palette at full strength for every other file, and the font family (the setup is described under Editors in [TOOL_GUIDE.md](../TOOL_GUIDE.md)). Xcode is the exception to "automatic": it gets a file only when the app is installed *and* the theme carries `xcode/*.xccolortheme`. The colour scheme Sublime Text uses for code files works the same way, from `sublime-text/*.tmTheme`. Of the bundled themes only `aura` carries either; with the others Xcode and Sublime's code files keep the colours they had.

> Browse the full galleries: [Tokyo Night](https://github.com/folke/tokyonight.nvim#readme) | [Aura Dark](https://github.com/daltonmenezes/aura-theme#readme) | [Catppuccin](https://github.com/catppuccin/catppuccin#-showcase)

## How it works: one palette, rendered everywhere

A theme is a single palette file. `dotfiles theme <name>` renders it through a set of templates and every app reads the result.

```
themes/
├── _templates/               # one template per rendered file ({{ accent }}, {{ mix bg fg 10% }} …)
│   ├── ghostty.tpl  ghostty-font.tpl  wezterm.lua.tpl  wezterm-font.lua.tpl  zellij.kdl.tpl
│   ├── starship.toml.tpl  lazygit.yml.tpl  nvim.lua.tpl  claude.json.tpl  claude-statusline.sh.tpl  fzf.zsh.tpl
│   ├── eza.yml.tpl  bat.conf.tpl  sketchybar-colors.sh.tpl  borders-colors.sh.tpl  delta.gitconfig.tpl
│   ├── glow.json.tpl  glow.yml.tpl
│   └── sublime-reading.sublime-color-scheme.tpl  sublime-code.sublime-color-scheme.tpl  sublime-preferences.sublime-settings.tpl
├── _shared/
│   ├── nvim/dotfiles-theme.lua   # lazy.nvim spec used when a theme has no nvim/ spec of its own
│   └── nvim-dotfiles-theme/      # the palette-driven `dotfiles` colorscheme it loads
└── <name>/
    ├── colors.toml               # THE palette (same keys as Omarchy themes)
    ├── theme.conf                # what a palette can't say: editor theme names, bat theme
    ├── manual-instructions.txt   # printed after applying: the Slack, browser and Telegram steps
    ├── nvim/<name>-theme.lua     # optional lazy.nvim spec; without one the _shared fallback is used.
    │                             # Every theme's plugin is installed on every machine (only the active
    │                             # one loads), so a new spec also means committing .config/nvim/lazy-lock.json
    ├── overrides/                # optional hand-written file replacing a template's output
    ├── backgrounds/              # optional desktop pictures (a gradient is generated otherwise)
    └── bat/ zed/ warp/ xcode/ sublime-text/ telegram/   # optional per-app assets
```

The two `*-font.tpl` templates carry only `{{ font_family }}` (see Fonts below), so a font change and a theme change go through the same render; `sublime-preferences.sublime-settings.tpl` carries it too, beside Sublime Text's font size and line spacing and the name of the `Code` scheme. The per-app asset directories are: `bat/*.tmTheme` (installed into `~/.config/bat/themes/`, cache rebuilt), `zed/*.json` (copied to `~/.config/zed/themes/`, for themes Zed's registry lacks), `warp/*.yaml` (the file named by `warp_custom_file` in `theme.conf`, copied to `~/.warp/themes/`), `xcode/*.xccolortheme` and `sublime-text/*.tmTheme` (copied only when that app is installed). Those five plus `backgrounds/` are the directories a cloned theme may contribute. `telegram/` (only `aura` has one) is never copied anywhere; `manual-instructions.txt` points at it.

Applying a theme:

1. Renders every template into a staging directory, `~/.local/state/dotfiles/current/next-theme/`. A file in `overrides/` is copied first and the matching template is skipped.
2. Swaps the staging directory into `~/.local/state/dotfiles/current/theme/` in one move, so apps never see a half-rendered theme. If any template fails to render, the previous theme stays active.
3. Copies rendered files to the few apps that cannot read from there, then retints what is running (sketchybar reloads).
4. Fires the `theme-set` hook (`~/.config/dotfiles/hooks/theme-set.d/*`) with the theme name.

Nothing tracked in git changes when you switch themes. Each app gets its colours one of three ways:

| Mechanism | Apps |
|-----------|------|
| Reads the rendered file directly | Starship (`$STARSHIP_CONFIG`), lazygit (`$LG_CONFIG_FILE`), WezTerm (`dofile`), Neovim (`dofile` in `astroui.lua` and `plugins/theme.lua`), git-delta (`[include]`), fzf (`~/.zshrc-theme-env`), Claude Code's status line (`statusline-command.sh` sources `claude-statusline.sh`) |
| Gitignored generated copy inside its config dir | Ghostty (`theme.generated`), Zellij (`themes/dotfiles.kdl`), sketchybar and borders (`colors.sh`), Sublime Text (`Reading.sublime-color-scheme`, `Code.sublime-color-scheme` and `Preferences.sublime-settings` in `.config/sublime-text/Dotfiles/`, which is linked into Sublime's `Packages` folder as a package; a running Sublime Text picks both up) |
| Generated from a tracked base | Zed and VS Code: `settings.base.json` is tracked, `settings.json` is rendered next to it with the theme name filled in (Zed's `theme.mode` and slot, VS Code's `workbench.colorTheme` placeholder), and each render merges three ways against a copy of the last one: anything changed in the editor's own settings UI is adopted into the base, and a base pulled from another machine or edited by hand reaches the editor instead of being overwritten by the older `settings.json` |
| Own settings edited, best-effort | Warp (`defaults write`), bat (`~/.config/bat/config` + custom `.tmTheme`), eza (`~/.config/eza/theme.yml`), glow (`~/Library/Preferences/glow/glow.yml`, which names the rendered `glow.json` by its full path because glow expands no `~`), Claude Code (`~/.claude/themes/dotfiles.json`), Xcode, and a theme's own Sublime Text scheme, copied beside the generated one for anyone who prefers it (only when installed and the theme ships `xcode/` or `sublime-text/` files) |

## Fonts

The monospace family is one setting, not per theme: `dotfiles font set "JetBrainsMono Nerd Font"` records it in `~/.local/state/dotfiles/font`, re-renders the active theme so Ghostty (`font-family` in `font.generated`, included by its config), WezTerm (`wezterm-font.lua`), Zed (`buffer_font_family`), VS Code (`editor.fontFamily`) and Sublime Text (`font_face` in its generated `Preferences.sublime-settings`) pick it up, and fires the `font-set` hook. `dotfiles font list` shows the installed monospace families (fontconfig), `dotfiles font reset` returns to Fira Code. Sizes stay in each app's config.

## Palettes

| | Tokyo Night | Aura Dark | Catppuccin Mocha | Catppuccin Latte | Flexoki Light |
|---|-----------|-----------|-----------------|-----------------|---------------|
| **Mode** | dark | dark | dark | light | light |
| **Background** | `#1a1b26` | `#15141b` | `#1e1e2e` | `#eff1f5` | `#fffcf0` |
| **Foreground** | `#c0caf5` | `#edecee` | `#cdd6f4` | `#4c4f69` | `#100f0f` |
| **Accent** | `#7aa2f7` blue | `#a277ff` purple | `#b4befe` lavender | `#1e66f5` blue | `#205ea6` blue |
| **Success** | `#9ece6a` green | `#61ffca` green | `#a6e3a1` green | `#40a02b` green | `#66800b` green |
| **Error** | `#f7768e` red | `#ff6767` red | `#f38ba8` red | `#d20f39` red | `#af3029` red |
| **Warning** | `#e0af68` yellow | `#ffca85` orange | `#f9e2af` yellow | `#df8e1d` yellow | `#ad8301` yellow |

The full palette for each theme is in `themes/<name>/colors.toml`.

## Switching

```bash
dotfiles theme tokyo-night       # Switch to Tokyo Night
dotfiles theme aura              # Switch to Aura Dark
dotfiles theme catppuccin        # Switch to Catppuccin Mocha
dotfiles theme catppuccin-latte  # Light: Catppuccin Latte
dotfiles theme flexoki-light     # Light: Flexoki
```

Then reload what is already open: a new shell for the prompt and fzf, `cmd+shift+,` in Ghostty, restart Neovim (and `:Lazy sync` if the theme plugin is new). Zellij and WezTerm pick the theme up on next launch. The command ends by printing the manual steps for Slack, browsers and Telegram.

## Light themes and macOS appearance

Every palette declares `mode = "light"` or `"dark"` (derived from the background luminance when missing). The mode reaches every template as `{{ mode }}`, `{{ theme_type }}` and `{{ is_light }}`: lazygit gets `lightTheme`, Claude Code gets its `base`, and the rendered directory records it in `theme.mode`. Zed's `theme.mode` is pinned to it and the matching `theme.light` / `theme.dark` slot is filled, so the other slot keeps its last value.

`dotfiles theme` also switches macOS between light and dark appearance to match, using the `dark-mode` CLI from the Brewfile (instant, no permission dialog) or, without it, System Events through `osascript` under a 5-second watchdog (macOS asks once to allow Automation for your terminal). Leave the appearance alone with `dotfiles toggle appearance off`; scripts and tests can set `DOTFILES_NO_APPEARANCE=1`.

The light themes keep dark ANSI black and grey white slots (the values Ghostty ships for the same themes), so `ls` and prompts stay readable on a pale background. Their editor themes come from extensions listed in the Brewfile (`catppuccin.catppuccin-vsc`, `shadesofbuntu.flexoki-light`) and Zed's `auto_install_extensions` (`catppuccin`, `flexoki-themes`).

## Backgrounds

Every theme gets a desktop picture. `dotfiles theme` renders a gradient from the palette (background toward the accent, darkening downward) into `~/.local/state/dotfiles/current/theme/background.png`, so no image has to live in git; drop your own into `themes/<name>/backgrounds/` (tracked), `~/.config/dotfiles/backgrounds/<name>/` for one theme (`dotfiles theme bg dir` opens it) or `~/.config/dotfiles/backgrounds/` for every theme (`dotfiles theme bg dir --shared`), and they come first. Nothing under `~/.config/dotfiles` is committed. Only the files directly in the shared folder count; its subfolders are the per-theme ones.

```bash
dotfiles theme bg pick          # choose from a list, each image drawn beside it
dotfiles theme bg next          # cycle: theme images, yours for the theme, yours for every theme, the generated gradient
dotfiles theme bg set ~/pic.jpg # use a specific image
dotfiles theme bg set ~/pic.jpg --screen benq   # on one screen only: part of its name, or its number
dotfiles theme bg screens       # each screen's number, name and picture
dotfiles theme bg list          # candidates, * marks the current one
dotfiles theme bg current
```

`pick` lists the same candidates in fzf, each named with where it comes from and the current one starred, and draws the highlighted image beside the list with [chafa](https://hpjansson.org/chafa/) (Brewfile): the picture itself in Ghostty and kitty, coloured blocks in other terminals, and only the image's size without chafa. Enter sets it, asking which screen when more than one is connected; Ctrl-O opens the image full size in Quick Look; Esc changes nothing. `pick --screen <n|name>` skips the question. It is also in the dotfiles menu (Ctrl+Shift+Space).

`--screen` gives one screen its own picture and leaves the others, and the recorded choice, as they are. Screens are numbered from 0 in the order macOS lists them, which is the order desktoppr and AppKit use, and the names come from AeroSpace, so without AeroSpace running a screen can only be given by number. A picture for one screen reaches only the Space that screen has in front, and ends the picture shared by every Space (below), since macOS shows a shared picture on every screen. `next` and a theme switch set every screen, and every Space, again.

The choice is a symlink at `~/.local/state/dotfiles/current/background`. A theme *switch* moves to that theme's next candidate; re-applying the same theme (`dotfiles sync`) leaves whatever you set alone.

**Every Space at once.** macOS keeps a picture for each Space on each screen, and its public call for setting one (`NSWorkspace`'s `setDesktopImageURL`, which desktoppr uses) reaches only the Space each screen has in front: another desktop, a fullscreen app's Space, or a screen that is unplugged keeps its old picture. So a picture for every screen is written into macOS's wallpaper store (`~/Library/Application Support/com.apple.wallpaper/Store/Index.plist`) as its one entry for every Space and screen, the shape System Settings' "Show on all Spaces" leaves, and WallpaperAgent is restarted to read it; the screens blink once. That reaches every Space there is, a screen plugged in later and Spaces made later. The store as it was before is kept at `~/.local/state/dotfiles/wallpaper-store.backup.plist`. The store is not a documented interface, so the write is checked: when the store is not in the shape this expects, or the screens do not show the picture after the restart, the store is put back and the public call below is used. A picture set through the public call afterwards, by desktoppr, another app, or System Settings with "Show on all Spaces" off, ends the shared picture and macOS goes back to one per Space until the next picture for every screen. `dotfiles toggle background-all-spaces off` always uses the public call.

Otherwise the desktop is set with [desktoppr](https://github.com/scriptingosx/desktoppr) when it is installed (Brewfile; a pkg, so `brew bundle` asks for sudo). Without it the same AppKit call desktoppr makes (`NSWorkspace`'s `setDesktopImageURL`) is made from `osascript`'s JavaScript: nothing to install, no application is controlled so macOS asks for nothing, and a background job can use it. System Events through `osascript`, under a 5-second watchdog, is the last resort. `dotfiles toggle background off` keeps the desktop alone while still recording the choice; scripts and tests set `DOTFILES_NO_BACKGROUND=1`.

### A new picture every day

```bash
dotfiles theme bg daily --install   # from now on: a new 4K picture each day, with nothing to add by hand
dotfiles theme bg daily --status    # on or off, today's picture and who made it
dotfiles theme bg daily --remove    # stop; the pictures already fetched are kept
dotfiles theme bg daily --skip      # not this one: a fresh picture now, and the skipped one never comes back
dotfiles theme bg daily             # one run by hand (what the background job does)
```

It is off until `--install`, because it contacts another company's servers every day; the request carries a fixed client name and nothing else, with no account and no key. `--install` writes a LaunchAgent (`com.dotfiles.daily-background`) that runs at login and every three hours. A run that finds today's picture already in place does nothing and contacts nobody.

**Only 4K is accepted.** Every download is measured, and a picture under 3840 x 2160, one taller than it is wide, or a file that is not an image is deleted and the desktop left as it was.

Two sources take turns day by day, and when the day's source fails the other one stands in. People choose every picture in both:

- **Bing's picture of the day**: a credited photograph of a landscape, an animal or a place, published at 3840 x 2160. Its address is the one bing.com's own page uses rather than a documented API, so a reply in any other shape is refused, and if it stops working the desktop simply stays as it is. Bing's day turns over on its own clock, so a run early in your day can find yesterday's picture still up; that run changes nothing (it does not turn to the other source either) and a later one picks up the new picture.
- **A space picture from [NOIRLab](https://noirlab.edu/public/images/iotw/), every other day**: the newest Image of the Week not used yet. NOIRLab is NSF's optical and infrared astronomy lab; its staff choose each picture and publish a 3840 x 2160 crop of it for desktops, and only that crop is taken, from NOIRLab's own file host (a picture without one is remembered and skipped). The feed lists the latest 25 and one more comes each week, so once those are used most space days find nothing new and Bing stands in. The pictures are CC BY 4.0; `--status` gives each one's page as its credit. `dotfiles toggle daily-space off` leaves Bing alone, and NOIRLab is then never contacted. `dotfiles theme bg daily --status` says which source leads today.

**Skipping a picture.** `dotfiles theme bg daily --skip` puts up a fresh picture in place of the one of the day: the next space picture not shown yet, or else Bing's picture of the day (Bing alone with `daily-space` off). Only once the new one is up is the old one deleted and remembered, so not even `--force` brings it back. When neither source has anything fresh, the picture stays and nothing is remembered; `dotfiles theme bg pick` then chooses one of the kept pictures. The next day's picture comes as usual either way.

A site of user uploads searched by keyword is not a source: it hands back whatever its uploaders tagged with that word, and no rule on size, rating or category can see what a picture shows. Space pictures came from Wallhaven at first, and were moved to NOIRLab after Wallhaven's search for "space" (safe for work, general category, 4K) returned religious text set over a starfield, which the uploader had tagged "space" as well.

The day's picture goes on every Space of every screen at once (see **Every Space at once** above), so another desktop, a fullscreen app's Space, a screen unplugged while the job ran and Spaces made later get it too. Each later run still looks at what every screen shows, since a picture set afterwards through macOS's public call (by another app, or with `background-all-spaces` off) reaches only the Space in front and splits the shared one. A screen still on an older picture of the day, or on macOS's default, is brought up to date: with one more write for every Space, or, when another screen shows a picture you gave it, that screen alone, so yours is left as it is.

The pictures are kept in `~/.local/state/dotfiles/daily` (the newest 30, named by date) and `pick` and `list` show them under every theme (`next` and a theme switch cycle only the theme's own and yours, so an old picture of the day never comes back by itself). They are other people's photographs: fine on your own desktop, never committed. While the daily background is on and its picture is showing, a theme switch keeps it; choose another picture with `pick` or `set` and theme switches behave as before. The background job sets the picture with desktoppr or AppKit and never through System Events, since nobody is there to answer a permission dialog.

## Installing a theme from a git repository

```bash
dotfiles theme install https://github.com/someone/omarchy-nord-theme   # clone, then apply
dotfiles theme remove nord                                             # undo (switch away first)
dotfiles theme remove --list
dotfiles theme update                                                  # fast-forward every cloned theme, re-apply if the active one moved
dotfiles theme preview nord                                            # palette swatches (also the preview pane in `dotfiles menu theme`)
```

The repo lands in `~/.config/dotfiles/themes/<name>/` (the name is the repo's, minus an `omarchy-`/`dotfiles-` prefix and a `-theme` suffix) and must carry a `colors.toml`; an Omarchy theme without a `theme.conf` gets a minimal one (editors keep their current theme, bat uses `ansi`). Themes you write by hand can live in the same directory: any `~/.config/dotfiles/themes/<name>/theme.conf` is discovered next to the repo's `themes/*/theme.conf` (`scripts/theme-utils.sh`), and a directory without a `.git` counts as trusted, so its Neovim spec and overrides are used just like a repo theme's. A repo theme with the same name wins.

A cloned theme is a stranger's repo, so `dotfiles theme` stages only its colour data, the way Omarchy does: `colors.toml`, `backgrounds/`, `bat/*.tmTheme`, `zed/*.json`, `warp/*.yaml`, `xcode/`, `sublime-text/`, and the `claude.json`, `eza.yml` and `zellij.kdl` overrides. Everything that can run code is dropped at staging and named in a warning: `nvim/*.lua` (Neovim loads it), `theme.conf` as code (it is parsed for the known `key="value"` lines instead of sourced), every other override (a Ghostty `command`, WezTerm Lua, Starship custom modules, lazygit custom commands, the sourced fzf/sketchybar/borders shell, delta's git config), and symlinks at any depth. Filtering at staging rather than at clone time means a file the theme gains later through `git pull` is filtered too. Neovim uses the palette-driven `dotfiles` colorscheme (`themes/_shared/nvim/dotfiles-theme.lua`, a base16 scheme built from the rendered palette), which also serves any theme that has no `nvim/` spec of its own.

## Adding a theme

```bash
dotfiles add-theme my-theme   # scaffolds themes/my-theme/
```

1. Put the palette in `colors.toml`. Only `background`, `foreground` and the eight base colours are required; `accent`, `muted`, `selection`, the `bright_*` shades and the background/foreground steps are derived when missing.
2. Fill in `theme.conf`: `nvim_colorscheme`, `bat_theme` and `delta_theme` are required; `zed_theme` and `vscode_theme` may stay empty (the editor keeps its theme); `warp_theme` and `warp_custom_file` are optional.
3. Optional: put the colorscheme's lazy.nvim spec in `nvim/my-theme-theme.lua` (the scaffold leaves a stub there; the file name comes from `nvim_plugin_file`). Delete the stub instead and `dotfiles theme` falls back to the palette-driven `dotfiles` colorscheme from `themes/_shared/`, with a warning naming the missing file.
4. `dotfiles theme my-theme`.

Themes are auto-discovered from `themes/*/theme.conf` in the repo and then `~/.config/dotfiles/themes/*/theme.conf`; no code or completion changes are needed.

**Importing an Omarchy palette.** The `colors.toml` schema is the same one [Omarchy](https://github.com/basecamp/omarchy) uses, so any of its bundled themes (`themes/<name>/colors.toml` in that repo, MIT licensed) can be pasted straight in. You still supply `theme.conf`; a Neovim spec is optional.

**Hand-tuning one app.** If a rendered file is not quite right for a theme, put the finished file in `themes/<name>/overrides/<rendered-name>` (for example `overrides/ghostty`). It replaces that template's output for that theme only. Aura does this for Ghostty to keep its purple selection highlight.

## Template tokens

Templates are plain config files with `{{ … }}` placeholders, rendered by `scripts/theme-render.sh` (bash + awk, no dependencies):

| Token | Output |
|-------|--------|
| `{{ accent }}` | `#7aa2f7` |
| `{{ accent_strip }}` | `7aa2f7` |
| `{{ accent_rgb }}` | `122,162,247` |
| `{{ accent_argb }}` | `0xff7aa2f7` (sketchybar, borders) |
| `{{ mix background foreground 10% }}` | blend, with `mix_strip` / `mix_rgb` / `mix_argb` variants |
| `{{ theme_name }}`, `{{ nvim_colorscheme }}`, `{{ bat_theme }}` … | any `theme.conf` key |
| `{{ font_family }}` | the family from `dotfiles font` (`~/.local/state/dotfiles/font`, default `Fira Code`); not a `theme.conf` key |
| `{{ mode }}`, `{{ theme_type }}`, `{{ is_light }}` | `dark`/`light`, the same again, `true`/`false` (from `mode`, else from background luminance) |

An unresolved token fails the render, and the previous theme stays active.

## Hooks

Scripts in `~/.config/dotfiles/hooks/theme-set.d/` run after every theme switch with the theme name as `$1`. Use them for anything the repo does not automate: setting the macOS wallpaper, pushing the Slack colour string to the clipboard, restarting an app.
