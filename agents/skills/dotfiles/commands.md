# The `dotfiles` CLI, toggles, hooks, migrations

## Everyday

| Command | Does | Safe to run unasked |
|---------|------|---------------------|
| `dotfiles debug --print` | one read-only report: versions, repo revision and dirt, theme, toggles, pending migrations/restarts/updates, every managed link's state, the full health check, the last update transcript. **Run this first when something is wrong.** Without `--print` it writes `~/.local/state/dotfiles/debug.log` and copies it to the clipboard | yes |
| `dotfiles health` | 130+ read-only checks: tools, symlinks, runtimes, services, theme assets, pending migrations | yes |
| `dotfiles sync` | `git pull`, relink from the symlink map, run pending migrations, re-render the theme, fire `post-sync` hooks | yes |
| `dotfiles doctor [--dry-run]` | fix broken symlinks, `~/.ssh` permissions, missing mise runtimes | `--dry-run` yes; fixing: ask |
| `dotfiles theme <name>` | switch theme (see `theming.md`) | yes, when asked to change the theme |
| `dotfiles theme install <git-url> [--no-apply]` / `dotfiles theme remove <name>` | clone a palette-first theme into `~/.config/dotfiles/themes/<name>/` and apply it; only its colour data is staged (see `theming.md`) | ask (it applies the theme) |
| `dotfiles theme update [name] [--no-apply]` | fast-forward every cloned theme under `~/.config/dotfiles/themes/` (or one) and re-apply the active one if it moved | yes |
| `dotfiles theme preview [name\|colors.toml] [--no-color]` | palette swatches in the terminal, also the fzf preview in `dotfiles menu theme` | yes |
| `dotfiles theme bg next\|pick [--screen <n\|name>]\|set <img> [--screen <n\|name>]\|list\|current\|screens\|generate\|dir [--shared]` | desktop picture for the active theme: `next` cycles `themes/<name>/backgrounds/`, `~/.config/dotfiles/backgrounds/<name>/`, the files directly in `~/.config/dotfiles/backgrounds/` (shared by every theme), then the gradient generated from the palette; `generate` re-renders that gradient, `dir` prints the user's folder for the theme and `dir --shared` the one for every theme; `set <img> --screen <n\|name>` puts it on one screen only and `screens` lists each screen's number, name and picture; `pick` is interactive (fzf with a chafa preview, then which screen), so offer it to the user rather than running it | yes, when asked |
| `dotfiles menu [route] [--list\|--run <label>]` | fzf tree over every verb (theme, toggles, launchers, reminder, update, all commands); `--list` prints `label<TAB>command` rows, Ctrl+Shift+Space opens it in Ghostty; your own rows come from `~/.config/dotfiles/menu.d/*.tsv` (`label<TAB>command`, `Personal/Notes` nests under a Personal submenu, a built-in label overrides that row) | `--list` yes; running rows: as the row's command |
| `dotfiles reminder <min> [msg]\|show\|clear` | macOS notification in N minutes via a self-removing launchd agent | yes |
| `dotfiles font current\|list\|set <family>\|reset` | the monospace family shared by Ghostty, WezTerm, Zed and VS Code (default Fira Code); `set` verifies the family with fontconfig, re-renders the theme and fires `font-set` | `current`/`list` yes; `set`: when asked |
| `dotfiles keys [--update\|--check\|--lint]` | keybinding cheatsheet; `--update` regenerates the doc; `--lint` fails on a chord bound twice in a mode, a binding with no readable description, or a script the repo does not ship (run it after editing aerospace.toml) | yes |
| `dotfiles toggle <flag> [on\|off]` | flip `aerospace`, `startup-apps`, `borders`, `auto-commit`, `appearance`, `background`, `background-all-spaces`, `daily-space`, `update-notice`, `agent-usage`, `update-item`, `auto-install`, `tap-auto-update` (or a name of your own, off with `--custom`) | yes, when asked |
| `dotfiles migrate [--pending]` | run one-off repairs shipped with the repo | yes |
| `dotfiles backup [--list\|--restore <n> [--yes]]` | snapshot every managed file to `~/.dotfiles-backups` | creating: yes; restoring: ask |
| `dotfiles update` | upgrade Homebrew, **install Brewfile packages the machine lacks** (`dotfiles toggle auto-install off` stops that), mise, relink, **commit and push** Brewfile changes to GitHub; after `brew update` it asks keep-or-remove for each package Homebrew deprecated or disabled (`dotfiles tap check`) and moves the personal tap's packages to new versions (`dotfiles tap update`) before `brew upgrade`; `--yes` never prompts, `--no-snapshot` skips the Time Machine local snapshot taken before `brew upgrade`; transcript in `~/.local/state/dotfiles/update.log` | **ask first** |
| `dotfiles update available [--cached\|--short]` | what is waiting: commits behind origin, outdated brew packages, packages Homebrew dropped awaiting keep-or-remove, kept packages awaiting this machine's install answer, pending migrations, restart markers; `--cached` reads the last result without a fetch; exit 1 means nothing is waiting | yes |
| `dotfiles webapp install <name> <url> [--workspace N] [--float] [--title-regex R] [--icon <url\|path>] [--no-icon]` | Chrome `--app` launcher in `~/Applications` plus an AeroSpace rule between the `DOTFILES_LAUNCHERS` markers in `aerospace.toml`; `dotfiles webapp remove <name>` undoes it | safe |
| `dotfiles tui install <name> <cmd> [--workspace N] [--tile] [--title-regex R] [--icon <url\|path>] [--no-icon]` | Ghostty launcher for a terminal program, floats by default; `dotfiles tui remove <name>` undoes it | safe |
| `dotfiles aerospace on\|off\|status\|install\|uninstall [--yes]` | switch the tiling window manager per machine. `off` turns the `aerospace` flag off and quits AeroSpace with `aerospace enable off` first, which brings the windows parked on hidden workspaces back on screen (never `pkill` it yourself: that strands them in a corner), then quits JankyBorders; `on` opens it again without re-running the boot session. The `com.dotfiles.aerospace` LaunchAgent opens it at login only while the flag is on (`start-at-login` is off in the shared `aerospace.toml`). While it is off, every binding in `aerospace.toml` (app launchers, Ctrl+Shift+Space) does nothing; `status` says which state the machine is in. `uninstall` switches it off, runs `brew uninstall --cask aerospace` and leaves it out of `~/.dotfiles-packages` so `dotfiles update` does not reinstall it; `install` undoes that and switches it on (macOS then asks once for Accessibility). The config stays linked in every state | `status`: yes; `on`/`off`: when asked (they rearrange the user's windows); `install`/`uninstall`: **ask first** |
| `dotfiles restart <aerospace\|sketchybar\|borders\|mempalace-hub>` | reload/relaunch one component now; `--later <c>` marks it for the end of the next update or sync; `--pending` consumes markers | safe |
| `dotfiles mempalace setup [--no-hub\|--remove-hub]` | personal, opt-in: install MemPalace, register its MCP server with Claude Code, and run one shared hub (LaunchAgent on 127.0.0.1:8765) so every Claude Code session can write, not just the first | yes |
| `dotfiles theme bg daily [--force] [--source <name>] [--skip\|--install\|--remove\|--status]` | a new desktop picture every day with nothing to add by hand: fetches Bing's picture of the day, or on every other day a space picture from NOIRLab's Image of the Week (`dotfiles toggle daily-space off` for Bing alone), accepts it only when it measures 3840 x 2160 or larger, sets it and keeps the newest 30 in `~/.local/state/dotfiles/daily`; `--install` adds a LaunchAgent (login and every 3 hours), `--remove` takes it away, `--status` shows today's picture and its credit, `--skip` replaces a picture the user does not want with a fresh one and never shows it again (`dotfiles theme bg pick` when nothing fresh is left). Off until `--install` because it contacts bing.com or noirlab.edu daily | `--status`: yes; the rest: when asked |
| `dotfiles export [--json]` | portable summary of this machine's setup (tools, runtimes, theme) for reproducing it elsewhere | yes |
| `dotfiles default agent [name] [--command]` | show or set which CLI the `a` shell function launches | showing: yes; setting: when asked |
| `dotfiles default app [--set] [--timeout N]` | show which app opens `.csv` and `.tsv`; `--set` makes it Sublime Text. macOS 26.4+ raises a confirmation dialog for the change and the command waits up to N seconds (default 60) for the answer; already right means no dialog. `install.sh` and `dotfiles update` run `--set --timeout 30` themselves (update not under `--yes`) | showing: yes; setting: when asked (it raises a system dialog) |
| `dotfiles agent model [--force] [--keep-import]` | build the single local Ollama model (`qwen3.6-35b-a3b:iq4xs`) from its Hugging Face GGUF with Ollama's built-in Qwen renderer; does nothing if already built | when asked (downloads ~18 GB the first time) |
| `dotfiles agent browser` | personal, opt-in: make the Chrome profile named `Claude` that agents browse in (one new folder holding a `Preferences` that names it; nothing Chrome already has is edited) and open it on the Claude extension's page; does nothing when a profile of that name exists, and leaves adding the extension and signing in to the user. `install.sh` runs it only with `--agent-browser` | when asked |
| `dotfiles agent usage [--json\|--bar\|--notify] [--refresh] [--max-age <s>]` | Claude plan usage from the endpoint behind Claude Code's `/usage`: the 5-hour session and 7-day windows with reset times (the bar's weekly figure is for the model in use, as last shown by the Claude Code status line: its per-model limit when it has one, else the all-models limit), cached for a minute in `~/.cache/dotfiles`; `--bar` feeds the sketchybar item, `--notify` posts the summary; exit 2 without a Claude Code login, 3 when the endpoint is unreachable and nothing is cached | yes |
| `dotfiles hook <event> [args]` / `--list` / `--seed` | run the user's hooks for an event by hand; list what is installed; copy the repo's sample hooks into place (see Hooks below) | yes |
| `dotfiles hook install <event> <file>` | copy a script into `~/.config/dotfiles/hooks/<event>.d/` and make it executable | when asked |
| `dotfiles cleanup [--force]` | remove Homebrew packages that are not in the Brewfile (packages kept in the personal tap count as listed) | **ask first** |
| `dotfiles tap list` | the personal Homebrew tap (recipes in the repo's `homebrew-tap/`, name from `~/.config/dotfiles/personal-tap`, default `<user>/tap`): packages kept after Homebrew deprecated or disabled them, with versions, plus dropped ones still awaiting an answer | yes |
| `dotfiles tap check [--yes]` | find installed packages Homebrew deprecated or disabled and ask per package: keep (copy Homebrew's last recipe into `homebrew-tap/`, swap the install over, drop the Brewfile line) or remove (uninstall, drop the Brewfile line); `--yes` or no terminal only lists them | listing (`--yes`): yes; answering: **the user decides** |
| `dotfiles tap install [--yes]` | install the packages kept in `homebrew-tap/` that this machine lacks; asks once per machine (answer in `~/.local/state/dotfiles/tap-install`, or `DOTFILES_TAP_INSTALL` / `personal_tap_install` in the answers file), then installs later additions without asking; `--yes` or no terminal with no answer installs nothing | listing (`--yes`): yes; answering: **the user decides** |
| `dotfiles tap update` | move the tap's packages installed on this machine to their newest upstream versions (livecheck, then `brew bump-*-pr --write-only`), copy the recipe back into `homebrew-tap/` for `dotfiles update` to commit; `brew upgrade` installs them | when asked |
| `dotfiles install` | full installer (idempotent, but slow and sudo) | **ask first** |
| `dotfiles uninstall` | remove every managed symlink | **ask first** |
| `dotfiles work setup\|status\|nuke\|switch` | work git identity, SSH hosts, repos | `status` yes; others ask |
| `dotfiles repos clone` | clone repos from GitHub/GitLab/Bitbucket/Codeberg | ask |

`dotfiles` alone lists everything with a summary; `dotfiles <cmd> --help` shows usage; `dotfiles commands --json` is machine-readable. `dotfiles a b c` runs `bin/dotfiles-a-b-c` (or the longest matching prefix), so `dotfiles add theme x` and `dotfiles add-theme x` are the same.

## Toggles

Flag files under `~/.local/state/dotfiles/toggles/<flag>.off`; everything is on by default and survives updates.

<!-- TOGGLES_START -->
- `aerospace` — AeroSpace opening at login, from the com.dotfiles.aerospace agent (`dotfiles aerospace on|off` also opens or quits it now)
- `startup-apps` — .config/aerospace/scripts/startup-apps.sh session restore
- `borders` — JankyBorders launch from aerospace after-startup-command
- `auto-commit` — update.sh committing and pushing "snapshot: system state" (Brewfile, mise config and homebrew-tap/ only)
- `appearance` — `dotfiles theme` switching macOS light/dark to the theme's mode
- `background` — `dotfiles theme` / `dotfiles theme bg` setting the desktop picture
- `background-all-spaces` — a picture for every screen going on every Space at once, through macOS's wallpaper store (off: only the Space each screen has in front)
- `daily-space` — `dotfiles theme bg daily` taking a space picture from NOIRLab every other day
- `update-notice` — the one-line "updates waiting" notice .zshrc prints at login
- `agent-usage` — the Claude usage item in sketchybarrc (restart sketchybar to apply)
- `update-item` — the "updates waiting" item in sketchybarrc (restart sketchybar to apply)
- `auto-install` — `dotfiles update` installing the Brewfile packages this machine lacks (off: it lists them)
- `tap-auto-update` — `dotfiles update` moving your personal tap's packages to new upstream versions
<!-- TOGGLES_END -->

`dotfiles toggle --list` shows state; scripts check `dotfiles-toggle --enabled <flag>`.

## Hooks

User scripts that run on events, outside the repo so updates never touch them:

```
~/.config/dotfiles/hooks/theme-set.d/*      after `dotfiles theme` ($1 = theme name)
~/.config/dotfiles/hooks/post-sync.d/*      after `dotfiles sync`
~/.config/dotfiles/hooks/post-update.d/*    after `dotfiles update`
~/.config/dotfiles/hooks/post-install.d/*   once, at the end of install.sh
~/.config/dotfiles/hooks/font-set.d/*       after `dotfiles font set` ($1 = family)
```

`dotfiles hook --list` shows what is installed per event; `dotfiles hook install <event> <file>` copies a script in and makes it executable. Each event directory holds a `*.sample` from the repo's `hooks/` (seeded by install and doctor, inert until renamed without `.sample`).

A single file `~/.config/dotfiles/hooks/<event>` also works. Failing hooks are reported and do not stop the caller. Use hooks for wallpaper changes, pushing the Slack colour string to the clipboard, restarting an app, anything the repo does not automate.

## Migrations

`migrations/<unix-ts>-<slug>.sh` in the repo are one-off repairs (a symlink that moved, a generated file that changed location). `dotfiles sync` and `dotfiles update` run pending ones; `dotfiles health` warns if any are pending; `dotfiles migrate --pending` lists them. Do not write migrations for end-user changes; they are for repo changes that every machine must apply.

## Diagnosing problems

0. `dotfiles debug --print` — everything below in one report; read it before poking at files.
1. `dotfiles health` — read the ✗ lines.
2. `dotfiles doctor --dry-run` — see what it would fix, then run it without the flag if that is what the user wants.
3. `dotfiles update available` — commits behind origin, outdated packages, packages Homebrew dropped and kept packages awaiting an answer, pending migrations and restarts in one place; a pending migration means the repo moved ahead of this machine.
4. Theme looks wrong: `dotfiles theme "$(cat ~/.dotfiles-theme)"` re-renders; `theming.md` explains what reads what.
5. A symlink points somewhere odd: check `scripts/symlink-map.sh` in the repo; `dotfiles sync` relinks.
6. Shell slow: `dotfiles profile --detailed`.

Stale-state cleanup that is always safe: `rm -rf ~/.local/state/dotfiles/current/next-theme`.
