# Working on this repo

Guidance for anyone changing the dotfiles source, human or agent. End-user help for *using* the setup lives in `agents/skills/dotfiles/` (installed to `~/.claude/skills/dotfiles`); reference docs live in `docs/`.

## Layout

| Path | What it is |
|------|------------|
| `install.sh`, `update.sh` | Bootstrap and upgrade. Both run under stock macOS bash 3.2 (curl bootstrap), so no `declare -A`, `mapfile`, `${var,,}`. |
| `scripts/symlink-map.sh` | The single list of managed symlinks. Install, update, sync, doctor, health, backup and uninstall all read it. Add a file here, nowhere else. |
| `scripts/apply-theme.sh`, `scripts/theme-render.sh` | Theme pipeline: `themes/<name>/colors.toml` rendered through `themes/_templates/*.tpl` into `~/.local/state/dotfiles/current/theme/`. |
| `bin/dotfiles` | CLI router. `dotfiles a b c` runs `bin/dotfiles-a-b-c`, else `bin/dotfiles-a-b`, else `bin/dotfiles-a`; `work-*` and `repos-clone` route under their own names. |
| `bin/dotfiles-*` | One command per file. |
| `bin/claude-test`, `bin/claude-shim`, `bin/claude-shims/` | The test-record gate for Claude Code (hooks in `.config/claude/settings.base.json`), and the git/gh shims a SessionStart hook puts first on the Bash tool's PATH so a script's push meets the same gate. See `docs/STRUCTURE.md`. |
| `migrations/<unix-ts>-<slug>.sh` | One-off, idempotent per-machine repairs run by sync/update. |
| `themes/` | `_templates/` plus one directory per theme. |
| `homebrew-tap/` | Personal Homebrew tap: recipes for packages kept after Homebrew dropped them. Written by `dotfiles tap check`/`tap update`, installed per machine by `dotfiles tap install` (asks once), and committed by `update.sh`'s snapshot; Homebrew reads a mirrored working copy under its `Library/Taps` (see `scripts/personal-tap.sh`). Do not hand-edit a version or checksum. |
| `hooks/` | Sample user hooks, one `<event>.d/<name>.sample` per event; `dotfiles hook --seed` copies them to `~/.config/dotfiles/hooks/` without overwriting. Fire a new event with `bash "$DOTFILES_DIR/bin/dotfiles-hook" <event>` and list it in `bin/dotfiles-hook`'s header. |
| `scripts/git-hooks/` | This repo's own commit hooks (`core.hooksPath`, set by a migration): `pre-commit` and `commit-msg` stop a commit whose added lines, new file names or message contain a word from the committer's lists, `~/.config/dotfiles/private-words` and any shared ones in `~/.config/dotfiles/private-words.d/`, kept outside the repo. |
| `tests/*-test.sh`, `tests/base-test.sh`, `tests/run` | One suite per area on the shared contract, discovered by the runner and by CI. `tests/e2e/` holds the real install run. |
| `docs/` | Reference for users. `docs/KEYBINDINGS.md` has a generated block. |

## Commands

- Every `bin/dotfiles-*` starts with `# dotfiles:summary=…` and, when it takes arguments, `# dotfiles:args=…` (bracket optional parts: `[--yes]`). `# dotfiles:hidden=true` keeps plumbing out of listings. `dotfiles commands --check` runs in CI and fails on a missing summary.
- Name commands `dotfiles-<group>-<verb>` so they route as `dotfiles <group> <verb>`. Groups with verbs today: `add`, `aerospace`, `agent`, `default`, `hook`, `mempalace`, `repos`, `tap`, `theme`, `tui`, `update`, `webapp`, `work`. Single-word commands in use: `sync`, `update`, `health`, `doctor`, `debug`, `backup`, `theme`, `font`, `toggle`, `keys`, `hook`, `migrate`, `menu`, `reminder`, `restart`, `export`, `profile`, `cleanup`, `install`, `uninstall`. `dotfiles commands --plain` is the live list.
- `--help` is handled by the router from the header; a script's own `--help` is a bonus, not a requirement.
- Completions come from `dotfiles commands --plain`; do not add commands to `.zshrc-work-completions` by hand.

## Generated files: never edit these

- `~/.local/state/dotfiles/current/theme/*` — rendered by `dotfiles theme`.
- `.config/ghostty/theme.generated`, `.config/ghostty/font.generated`, `.config/ghostty/window.generated` (the title bar, from the `aerospace` flag), `.config/zellij/themes/dotfiles.kdl`, `.config/sketchybar/colors.sh`, `.config/borders/colors.sh`, `.config/sublime-text/Dotfiles/Reading.sublime-color-scheme`, `.config/sublime-text/Dotfiles/Code.sublime-color-scheme`, `.config/sublime-text/Dotfiles/Preferences.sublime-settings` — gitignored copies of the above.
- `~/.zshrc-theme-env`, `~/.config/eza/theme.yml`, `~/.config/bat/config`, `~/Library/Preferences/glow/glow.yml`, `~/.claude/themes/dotfiles.json` — written into `$HOME` by `dotfiles theme` from the same rendered set; an edit there is lost on the next theme apply (glow's width and other settings are in `themes/_templates/glow.yml.tpl`).
- `.config/claude/settings.json` — generated from the tracked `.config/claude/settings.base.json` by `scripts/claude-settings.sh` (run by every theme render, sync and update). Claude Code's own edits are adopted into the base, except the keys in `CLAUDE_LOCAL_KEYS`, which stay on the machine and are taken out of a base that holds one: `autoMode`, which records private project names and paths, and `skipDangerousModePermissionPrompt`, one machine's answer to the `--dangerously-skip-permissions` warning. Edit the base, or change a setting in Claude Code.
- `.config/zed/settings.json`, `.config/vscode/settings.json` — generated from the tracked `settings.base.json` next to each with the theme filled in; edit the base (or the editor's own settings UI, which `dotfiles theme` copies back into the base), never the generated file. The render merges three ways against a copy of the last one in `~/.local/state/dotfiles/`, so an edited or pulled base is kept; a new key in a base needs no other step.
- The block between `<!-- AEROSPACE_KEYS_START -->` and `<!-- AEROSPACE_KEYS_END -->` in `docs/KEYBINDINGS.md` — run `dotfiles keys --update` after changing `aerospace.toml`.
- The suite count in `README.md`, `docs/STRUCTURE.md` and `docs/MAINTENANCE.md`, the Testing list between `<!-- SUITES_START -->` and `<!-- SUITES_END -->` in `docs/MAINTENANCE.md`, every toggle list (QUICK_REFERENCE, MAINTENANCE, the skill's command table and its list between `<!-- TOGGLES_START -->` and `<!-- TOGGLES_END -->`) and `bin/dotfiles-toggle`'s summary and `KNOWN_FLAGS` — written by `python3 scripts/docs-sync.py` from each suite's `# doc:` line and the toggle header's flag table.
- `docs/PACKAGE_CATALOG.md` — built by `scripts/catalog/build-catalog.py` from the Brewfile and `scripts/catalog/meta/`. After adding a package run it with `--fetch`, which adds the missing description from `brew info` or the VS Code extension's manifest. `tests/docs-test.sh` runs `--check` and fails when the catalog lags or a package has no description or link; `update.sh` rebuilds it with `--fetch` whenever its snapshot commits a Brewfile change.

Colours belong in `themes/<name>/colors.toml`; app configs reference the rendered files. If an app needs a colour, add a token to its template in `themes/_templates/`, never a hex value in the tracked config.

## Changing things safely

- **New managed file:** add one line to `scripts/symlink-map.sh`.
- **New theme:** `dotfiles add-theme <name>`, fill `colors.toml` and `theme.conf`, add the nvim plugin spec. See `docs/THEMES.md`.
- **Neovim plugin** (added, removed, or a theme's `nvim/<name>-theme.lua`): `.config/nvim/lazy-lock.json` is tracked and pins every plugin, so open Neovim, let lazy.nvim install it (`:Lazy sync`), and commit the lockfile with the spec. `lua/plugins/theme.lua` puts every bundled theme's plugin in the spec, so the lockfile does not depend on the theme a machine is on. Updating plugins is `:Lazy update` on one machine and a commit of the lockfile; `install.sh`, `dotfiles update` and `dotfiles sync` move the others to it (`scripts/nvim-plugins.sh`).
- **New app to theme:** add `themes/_templates/<output>.tpl`, then make the app read `~/.local/state/dotfiles/current/theme/<output>` (or add an `_install_rendered` line in `apply-theme.sh` for apps that need a copy). Add the file to the Theme Assets section of `scripts/health-check.sh`.
- **Change that other machines must apply** (moved symlink, removed generated file, renamed state): `dotfiles migrate --new <slug>`, write an idempotent script. Never rely on a human running a one-off command.
- **Keybinding:** edit `.config/aerospace/aerospace.toml`, put a `# desc:` comment on the line above when the command alone does not explain it, run `dotfiles keys --update` and `dotfiles keys --lint` (CI runs both: the lint fails on a chord bound twice in a mode, an undescribed binding, or a script the repo does not ship).
- **Feature that should be switchable:** consult `dotfiles-toggle --enabled <flag>` in the script; add a row for the flag to the table in `bin/dotfiles-toggle`'s header, then run `python3 scripts/docs-sync.py`, which writes the flag into the script's summary and `KNOWN_FLAGS` and into every doc that lists toggles.
- Configs are symlinked into `$HOME`, so an edit takes effect on the live machine immediately. Validate before moving on: `ghostty +validate-config`, `zellij setup --check`, `aerospace reload-config`, `sketchybar --reload`, `nvim --headless +qa`.

## Style

- `#!/usr/bin/env bash`, `set -euo pipefail` in commands (not in sourced libraries).
- `[[ ]]` for tests, `$(( ))` for arithmetic, `local` in functions, quote every expansion.
- Increment with `VAR=$((VAR + 1))`, not `((VAR++))` (returns 1 at zero under `set -e`).
- Prefer explaining *why* in a comment over restating *what* the code does.
- shellcheck must pass with the CI flags: `-x -e SC2162,SC1091,SC2088,SC2317`. CI pins the shellcheck release (version and checksum in `.github/workflows/test.yml`), so lint locally with that release or a newer one; when a newer one reports something CI does not, move the pin and fix the findings in one commit. CI lints `bin/`, `scripts/`, `tests/`, `install.sh`, `update.sh` and the shell files under `.config/` (aerospace scripts, sketchybarrc and its plugins, bordersrc, the Claude statusline); the list is in `.github/workflows/test.yml`. Disable a rule inline only with a reason.
- Markdown docs: full lines, no hard wrap.

## Tests

- Suites live in `tests/<area>-test.sh` and start with `set -euo pipefail` then `source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"`. The library gives them `ROOT` (the checkout), a fresh temporary `HOME` and `TMPDIR` (removed on exit), TAP `pass`/`fail`, and the `assert_*` helpers; a suite mocks `DOTFILES_DIR` when it needs a fake repo and never touches real configs.
- `fail` exits the file: the first failed assertion ends that suite, and `tests/run` keeps going through the other files and lists the failures at the end. Do not add counters or continue-after-failure logic to a suite.
- Text assertions are substring matches (`assert_contains`); use `assert_matches` for a regex and `assert_file_contains` for a file. Labels read as claims, `assert_eq "$rc" 0 "--help exits 0"`.
- Run one suite with `tests/run <area>` (or `/opt/homebrew/bin/bash tests/<area>-test.sh`), all of them with `/opt/homebrew/bin/bash tests/run`. CI discovers `tests/*-test.sh` and deals the suites round-robin into six macOS jobs, each running its share with `tests/run`; nothing to register. A red job's log lists the failed suites at the end.
- Scripts on the install path must also pass `/bin/bash -n` and, where a suite covers them, run under `/bin/bash` 3.2 (`packages`, `theme-render`, `cli`, `toggle`, `keys` do this). `tests/e2e/install-e2e.sh` runs the real `install.sh` under `/bin/bash` with `--groups core` from a copy of the checkout into a fresh `HOME`; CI runs it as its own job, and it is safe to run locally (it installs the core formulae if missing). It names a stand-in Sublime Text app (`SUBLIME_APP`) and serves the Package Control download from disk, so the editor part of a first install is checked without the app or the network; the rules themselves are pinned by `tests/editors-test.sh`, which reads each editor's tracked config. An editor rule added to one config belongs in that suite.
- A new suite needs the file and a `# doc: <Name> — <what it covers>` line under its shebang; then run `python3 scripts/docs-sync.py`, which updates the suite count in `README.md`, `docs/STRUCTURE.md` and `docs/MAINTENANCE.md` and regenerates MAINTENANCE's Testing list from those lines. `tests/docs-test.sh` runs it with `--check` and fails CI when a doc lags, and `tests/style-test.sh` enforces the Style rules above (strict mode, increments, bash 3.2 builtins on the install path, osascript only inside the watchdogged theme helpers).

## Commits

Atomic commits, imperative subject with a type prefix (`feat`, `fix`, `docs`, `test`, `chore`), body with what/why/how and an honest test plan. `update.sh` commits `snapshot: system state` on main when Brewfile or mise config change, and commits only those files, so anything else stays uncommitted with a warning; `dotfiles toggle auto-commit off` stops that.

The repo is public: no private project, client or host names, no personal details, in files or commit messages. The hooks in `scripts/git-hooks/` enforce that against the committer's private-words lists; when one stops a commit, remove the word rather than reaching for `--no-verify`.
