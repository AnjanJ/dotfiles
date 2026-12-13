# Maintenance

All commands work from anywhere — no need to `cd ~/dotfiles` first.

## Dotfiles CLI

```bash
dotfiles update       # Upgrade system & sync repo (pull → dropped/kept packages → brew upgrade → missing Brewfile packages → snapshot → push); --yes, --no-snapshot
dotfiles update available # What is waiting: commits, brew upgrades, dropped and kept packages, migrations, restarts (--cached, --short)
dotfiles sync         # Quick refresh: pull, relink, reapply theme (no upgrades)
dotfiles health       # Verify all tools are installed and configured
dotfiles doctor       # Auto-fix common issues (symlinks, permissions, SSH keys)
dotfiles debug        # State report to ~/.local/state/dotfiles/debug.log and the clipboard (--print for stdout)
dotfiles menu         # Every verb as an fzf tree; Ctrl+Shift+Space opens it in a Ghostty window
dotfiles theme aura   # Switch theme (tokyo-night | aura | catppuccin | catppuccin-latte | flexoki-light)
dotfiles theme bg daily # A new 4K desktop picture every day (Bing's picture of the day, a space picture from NOIRLab every other day): --install | --remove | --status | --skip
dotfiles theme bg     # Desktop background for the active theme: next | pick [--screen <n|name>] | set <image> [--screen <n|name>] | current | list | screens | generate | dir [--shared]
dotfiles theme install <git-url> # Install a theme from a repo; also theme remove <name>, theme update [<name>], theme preview [<name>]
dotfiles add theme x  # Scaffold a new theme directory with all required files (dotfiles add-theme x works too)
dotfiles font         # The monospace font every terminal and editor uses: current | list | set <family> | reset
dotfiles cleanup      # Find/remove Homebrew packages not in Brewfile (--force)
dotfiles tap list     # Your personal Homebrew tap (homebrew-tap/): packages kept after Homebrew dropped them; tap check, tap install, tap update
dotfiles backup       # Snapshot dotfiles state (--list, --restore <name>)
dotfiles profile      # Measure shell startup time (--detailed for per-component)
dotfiles export       # Export setup snapshot (--json for machine-readable)
dotfiles migrate      # Run pending one-off migrations (--pending, --dry-run, --new <slug>)
dotfiles aerospace off  # AeroSpace off on this machine: quit with its windows back on screen, not opened at login (on, status; uninstall also removes it and keeps update from reinstalling it, install brings it back)
dotfiles restart <c>  # Restart aerospace|sketchybar|borders now (--later <c>, --pending, --list)
dotfiles reminder 25  # macOS notification in N minutes, optional message; show | clear
dotfiles hook <event> # Run ~/.config/dotfiles/hooks/<event>{,.d/*} (theme-set, post-sync, post-update, post-install, font-set)
dotfiles toggle <f>   # Flip a feature flag: aerospace, startup-apps, borders, auto-commit, appearance, background, background-all-spaces, daily-space, update-notice, agent-usage, update-item, auto-install, tap-auto-update (--list)
dotfiles keys         # AeroSpace keybinding cheatsheet (fzf; --markdown, --tsv, --update, --check, --lint)
dotfiles commands     # List every command from its metadata (--json, --plain, --all, --check)
dotfiles default agent # Which agent the `a` shell function launches (claude|oclaude|codex|gemini|copilot|llm)
dotfiles default app   # Which app opens .csv and .tsv files; --set makes it Sublime Text
dotfiles agent usage  # Claude plan usage, 5-hour and 7-day windows (--json, --bar, --notify, --refresh)
dotfiles agent browser # Opt-in: make the Chrome profile named Claude that agents browse in
dotfiles webapp install <name> <url> # Chrome --app launcher with an AeroSpace rule; webapp remove <name>
dotfiles tui install <name> <cmd>    # Ghostty launcher for a terminal program; tui remove <name>
dotfiles work setup   # Work git identity, SSH hosts, repos; also work status, work nuke, work switch
dotfiles repos clone  # Clone repos from GitHub, GitLab, Bitbucket or Codeberg (--dir, --org, --all)
dotfiles install      # Re-run full installer (idempotent)
dotfiles uninstall    # Remove all dotfiles symlinks
dotfiles edit         # Open dotfiles in your editor
dotfiles dir          # Print dotfiles directory path
```

There is no command table to maintain: every executable `bin/dotfiles-*` is a command and its filename is its route (`dotfiles add theme x` → `bin/dotfiles-add-theme x`). Each script declares `# dotfiles:summary=` and `# dotfiles:args=` in its header; `dotfiles <cmd> --help` prints them, a command with required args prints usage when called bare, and `dotfiles commands --check` fails CI if a script has no summary. Tab-completion reads the same metadata. Shorthand also works: `dotfiles-update`, `dotfiles-sync`, etc. The bare `work-setup`, `work-status`, `work-nuke`, `work-switch` and `repos-clone` names are on `PATH` too, since `bin/` is linked file-by-file into `~/bin`.

## What `dotfiles update` does

1. Pull latest changes from git. A pulled change under `.config/aerospace`, `.config/sketchybar` or `.config/borders` marks that component for a restart in step 6.
2. Take a local APFS snapshot with `tmutil localsnapshot` (`--no-snapshot` skips it), then `brew update`, trust the Brewfile's third-party taps (Homebrew 7 refuses packages from an untrusted tap, and one refusal fails `brew bundle` and `dotfiles cleanup`; `install.sh` does the same before its bundle), the personal tap steps below, `brew upgrade` + `brew cleanup`, and a rebuild of bat's theme cache when the upgraded bat refuses the one its predecessor built (until then every `bat`, and `cat`, which is aliased to it, prints an error instead of the file; `dotfiles health` reports it too)
3. Install what the Brewfile lists and this machine lacks (`brew bundle install --no-upgrade`, against the groups chosen at install time), so a package added on another machine arrives with the pull; `--interactive` asks first, `--yes` installs with `HOMEBREW_NO_SUDO=1` so a package that needs a password fails instead of asking, and `dotfiles toggle auto-install off` only lists them. Then snapshot installed packages and show diff against Brewfile (without overwriting the organized Brewfile)
4. Refresh all symlinks (from `scripts/symlink-map.sh`), run pending migrations, and render `~/.claude/settings.json` from the tracked `.config/claude/settings.base.json`, so a base pulled in step 1 reaches Claude Code and a setting changed in Claude Code is adopted into the base (left uncommitted for you to review). Then render the current theme again, as `dotfiles sync` does, so everything generated from pulled files follows in the same run: the rendered theme, the Zed and VS Code `settings.json` built from their `settings.base.json`, and Sublime Text's colour scheme and preferences. Where Sublime Text is installed, `.csv` and `.tsv` are handed to it with `dotfiles default app --set`: nothing happens when they already open with it, otherwise macOS asks you to confirm once and the run waits up to 30 seconds for the answer; `--yes` never raises that dialog and names the waiting change instead. When the pull brought a changed `.config/nvim/lazy-lock.json` (plugins updated on another machine), Neovim is run headless once to move this machine's plugins to the same commits
5. Upgrade mise tools
6. Restart only what was marked: `dotfiles restart --pending` reloads aerospace and sketchybar and relaunches borders, then clears the markers. Nothing marked, nothing restarted.
7. Commit & push changes back to repo

Around the whole run: a lock in `~/.local/state/dotfiles/update.lock` refuses a second concurrent update (a stale lock from a crashed run is removed automatically), a transcript of everything printed lands in `~/.local/state/dotfiles/update.log` with the previous run kept as `update.log.1`, and `caffeinate -i` holds off idle sleep until the run exits so a closed lid cannot leave brew half-linked. A failed run ends with the transcript path and a hint to run `dotfiles debug` (a report for an issue or an agent), `dotfiles health`, then `dotfiles update` again; cancelling at a prompt stays quiet. `dotfiles update --yes` is a promise not to prompt, for cron, ssh and CI; it also exports `DOTFILES_UPDATE_UNATTENDED=1` for hooks and migrations that ask questions of their own.

**Packages Homebrew drops.** Homebrew deprecates or disables a package now and then (qBittorrent was disabled on 2026-09-01 for failing the Gatekeeper check), and `brew upgrade` then warns about it on every run without ever updating it again. Right after `brew update`, `dotfiles update` runs `dotfiles tap check`: each package you installed whose recipe is deprecated or disabled is listed with Homebrew's reason, date and suggested replacement, and you answer once. **Keep** copies Homebrew's last recipe (minus its `disable!`/`deprecate!` line, and a formula's bottles, so it builds from source) into your personal tap, the repo's `homebrew-tap/{Casks,Formula}/` folder, downloads it, then swaps the install over to the tap and drops the package from the Brewfile, since the folder is its record now. **Remove** uninstalls it (settings in `~/Library` stay) and drops the Brewfile line. **Skip** asks again next run. Dependencies nobody asked for are not listed. `--yes`, or a run without a terminal, only lists them; they go in `~/.local/state/dotfiles/tap-pending` and the login notice shows `dropped: N packages` until a terminal run answers. Then `dotfiles tap update` asks each kept package's livecheck for the newest upstream version, rewrites version and checksum with `brew bump-cask-pr`/`bump-formula-pr --write-only` and copies the recipe back into the folder, so the `brew upgrade` that follows installs it and the snapshot step commits and pushes `homebrew-tap/` with the Brewfile; `dotfiles toggle tap-auto-update off` stops that step. Homebrew cannot use the folder directly (`brew bump-*-pr` refuses a tap that is not its own git repo), so it gets a working copy: a local git repo under its `Library/Taps`, mirrored from the folder before each step, whose history is scratch. Every machine that clones the repo has the recipes, but installing them is that machine's choice, since the repo is public and anyone may run its installer: `dotfiles tap install` (run by `install.sh` after the Brewfile and by `dotfiles update` after `tap check`) asks once per machine, when a kept package is missing there, whether to install kept packages. Yes installs them now and installs any package another machine keeps later on the next update without asking; no never installs and never asks again. The answer lives in `~/.local/state/dotfiles/tap-install`; `personal_tap_install` in the answers file or `DOTFILES_TAP_INSTALL=yes|no` gives it ahead of time, and an unanswered machine run without a terminal installs nothing and leaves `kept: N packages` in the login notice. `dotfiles tap install` also refreshes Homebrew's copy from the folder on every run, so a version bumped on another machine reaches `brew upgrade` even with `tap-auto-update` off. `dotfiles tap update` only bumps packages this machine installed from the tap (per the install receipt), so a clone that never said yes neither bumps nor builds a copy of the tap. The tap's name is per machine, in `~/.config/dotfiles/personal-tap` (`name=<user>/tap`, default your login name). The repo is public, so kept apps are visible there. Homebrew 7 needs a tap trusted before it loads it, and `dotfiles tap check` does that. The new checksum is whatever the download site serves, as with Homebrew's own bump bots, and an app that is not notarized still needs System Settings → Privacy & Security → Open Anyway after each update. `dotfiles tap list` shows what the tap holds. `dotfiles cleanup` and the snapshot diff count the tap's packages as listed.

**Knowing when to update.** `dotfiles update available` fetches origin (under a 10-second alarm, so a dead network cannot hang it), asks brew for outdated packages, counts packages Homebrew dropped that await an answer, pending migrations and restart markers, prints one line per item and caches the result in `~/.local/state/dotfiles/update-available`; `--cached` prints the last result without a fetch, `--short` puts everything on one line, `--quiet` only refreshes the cache. It exits 0 when something is waiting and 1 when everything is current, so `if dotfiles update available; then …` reads right. The login notice in `.zshrc` is built on it: once a day an interactive shell kicks off a detached `--quiet` refresh, and every shell after that prints a yellow `dotfiles: …` line from the cache when anything waits. The end of `dotfiles update` refreshes the cache too, so the notice clears at once. `dotfiles toggle update-notice off` silences it.

**Restart markers.** `dotfiles restart <aerospace|sketchybar|borders>` restarts a component now. `dotfiles restart --later <component>` drops `~/.local/state/dotfiles/restart-<component>-required` for `dotfiles update` and `dotfiles sync` to consume at their end; a migration that edits a live config should do this rather than restart mid-run. `dotfiles restart --list` prints what is pending, exiting 0 when a marker exists and 1 when none does, and `dotfiles health` warns about it. Rolling back a bad upgrade: `tmutil listlocalsnapshots /` shows the snapshot the update took; mount it with `tmutil mount` or browse it in Time Machine.

**Your Brewfile stays organized.** The Brewfile is organized into `@group` sections (core, editors, work, databases, etc.) and `dotfiles update` never overwrites it; it only removes the line of a package Homebrew dropped once you answer keep (the package moves to `homebrew-tap/`) or remove. A package the Brewfile lists and the machine lacks is installed by the update itself (see step 3 above); a machine that chose its groups at install time (`~/.dotfiles-packages`) is given only those groups, minus any package excluded there (`dotfiles aerospace uninstall` adds such an exclusion for AeroSpace, `dotfiles aerospace install` takes it back), and `dotfiles toggle auto-install off` switches the step off on one machine. The snapshot step shows you what's new or missing compared to your system, counting what `homebrew-tap/` holds as listed. When the snapshot commits a Brewfile change it also rebuilds `docs/PACKAGE_CATALOG.md` with `scripts/catalog/build-catalog.py --fetch`, which looks up descriptions for new packages; after editing the Brewfile by hand, run that yourself, because CI fails when the catalog lags.

## Brewfile recovery

Two layers of safety net:

**1. Git history is the source of truth.** Every previous Brewfile is one command away:

```bash
# View the previous version
git -C ~/dotfiles show HEAD~1:Brewfile

# Restore the previous version to a working file
git -C ~/dotfiles show HEAD~1:Brewfile > /tmp/Brewfile.previous

# Roll the tracked Brewfile back N commits and reinstall
git -C ~/dotfiles checkout HEAD~1 -- Brewfile
brew bundle install --file=~/dotfiles/Brewfile
```

**2. `Brewfile.backup` (local only, gitignored).** `dotfiles update` writes a copy of the *previous* Brewfile to `~/dotfiles/Brewfile.backup` before each upgrade. It's not tracked in git (no commit noise) but lives on disk for one-step rollback if an upgrade breaks your machine:

```bash
# Quick rollback after a bad `dotfiles update`
cp ~/dotfiles/Brewfile.backup ~/dotfiles/Brewfile
brew bundle install --file=~/dotfiles/Brewfile

# Inspect what changed before rolling back
diff ~/dotfiles/Brewfile.backup ~/dotfiles/Brewfile
```

The on-disk backup only holds the *most recent* previous state. For older versions, use `git log -- Brewfile` to find the commit and `git show <sha>:Brewfile` to restore.

## Health check

```bash
dotfiles health
```

Verifies: core tools, every managed symlink (swept from `scripts/symlink-map.sh` — a repo file that was never linked fails loudly), language runtimes, **project toolchain drift** (scans `~/code` and `~/work/code` for projects that pin a tool version which isn't installed, so they'd silently run on the global version — set `DOTFILES_CODE_DIRS` to change where it looks), running services (PostgreSQL, MySQL, Redis), shell integrations, and work identity.

## Re-run installation

The install script is idempotent — run it any number of times with identical results:

```bash
dotfiles install                    # Non-interactive, skips what's done
dotfiles install --interactive      # Prompt for every choice
dotfiles install --force            # Force reinstall everything
dotfiles install --name "AJ" --email "aj@example.com" --theme aura   # Git identity and theme without prompts
dotfiles install --groups "core,editors"                            # Only these Brewfile @groups
dotfiles install --answers ~/.dotfiles-answers.json                 # Every choice from a JSON file (see Unattended installs)
dotfiles install --no-macos-defaults --no-runtimes                  # Skip the macOS defaults and `mise install`
dotfiles install --no-aerospace                                     # Leave out the AeroSpace window manager (DOTFILES_AEROSPACE=off, "aerospace": false)
```

`dotfiles install` hands its arguments straight to `install.sh`, so every flag there works (`--work-email`, `--work-dir`, `--ssh <mode>` and `--signing-key <name>` too; `install.sh --help` lists them).

## Migrations and hooks

**Migrations** are one-off, idempotent repairs for changes a relink cannot express: a symlink that moved, a generated file that changed location, a stale config to remove. They live in `migrations/<unix-ts>-<slug>.sh`, run in order during `dotfiles sync` and `dotfiles update` with `DOTFILES_DIR` exported, and are marked done per machine in `~/.local/state/dotfiles/migrations/`. A failing migration stays pending and is retried next time; `dotfiles health` warns when any are pending, and `dotfiles migrate --pending` lists them, exiting 0 when something is pending and 1 when nothing is. Create one with `dotfiles migrate --new <slug>`.

**Menu rows** of your own live in `~/.config/dotfiles/menu.d/*.tsv`, one `label<TAB>command` per line: an un-nested label joins the root of `dotfiles menu`, `Personal/Notes` appears under a `Personal ▸` submenu (`dotfiles menu personal`), and a label equal to a built-in row replaces that row's command.

**Hooks** let you attach your own scripts to events without editing the repo. Put executable scripts in `~/.config/dotfiles/hooks/<event>.d/` (or a single `~/.config/dotfiles/hooks/<event>` file). Events: `theme-set <theme>` after a theme switch, `post-sync`, `post-update`, `post-install` (once, at the end of `install.sh`), `font-set <family>` after `dotfiles font set`. A failing hook is reported and never stops the caller. The repo's `hooks/<event>.d/*.sample` files are seeded into that directory by install and doctor and stay inert until renamed without `.sample`; `dotfiles hook --list` shows what is installed and `dotfiles hook install <event> <file>` adds your own.

**Reminders** are launchd agents, not backgrounded sleeps: `dotfiles reminder 25 "Stand up"` writes `~/Library/LaunchAgents/com.dotfiles.reminder.<set-at>-25m.plist` with a `StartInterval`, so it survives the terminal closing and fires after the Mac wakes from sleep. When it fires it posts the notification (terminal-notifier if installed, else `osascript display notification`), removes its own plist and unloads itself. `dotfiles reminder show` lists what is pending and when; `dotfiles reminder clear` cancels everything.

**The agent skill** in `agents/skills/dotfiles/` is what Claude Code reads instead of `dotfiles --help`; the symlink map links it unconditionally to `~/.claude/skills/dotfiles`. Its `DOTFILES_OPTIONAL_LINKS` also link the same directory into `~/.agents/skills`, `~/.codex/skills` and `~/.gemini/config/skills`, but only when that tool's directory already exists, so a machine without Codex never grows a `~/.codex`.

## Keeping private names out of commits

The repo is public, and GitHub's secret scanning only recognises token formats, not names. `scripts/git-hooks/pre-commit` and `commit-msg` stop a commit whose added lines, new file names or message contain a word from the committer's private-words lists: their own `~/.config/dotfiles/private-words`, plus every file in `~/.config/dotfiles/private-words.d/` (a shared team list, say, linked in from a private repo or kept in a shared vault). One word or phrase per line, matched case-insensitively, `#` for comments; editor backups and hidden files in the folder are skipped. The lists live outside the repo because they are private themselves, so every person and every machine keeps their own; with none, nothing is checked. `DOTFILES_PRIVATE_WORDS` and `DOTFILES_PRIVATE_WORDS_DIR` point at other locations.

For a team that merges through pull requests, CI runs the same check on each PR (the `private-words` job): it scans the lines and file names the PR adds and its commit messages against a repository secret named `PRIVATE_WORDS` that holds a shared list in the same format, so a commit made with `--no-verify` or on a machine without a list is still caught before merge. Set it with `gh secret set PRIVATE_WORDS < team-list`. The job reports only file, line and commit, never the matched text, and is skipped when the secret is unset and on PRs from forks (GitHub gives those no secrets). A direct push to `main` is public before CI runs, so there the hooks are the guard. A migration sets this checkout's `core.hooksPath` to `scripts/git-hooks` (no other repository is affected), and `dotfiles health` warns when the hooks are off or the list is empty. Removing a listed word is always allowed; `git commit --no-verify` is the deliberate override.

## MemPalace (opt-in)

MemPalace is personal, so nothing installs it unless asked: `install.sh --mempalace` (or `"mempalace": true` in the answers file, or `DOTFILES_MEMPALACE=yes`) runs `dotfiles mempalace setup`, which can also be run on its own at any time. It installs the `mempalace` uv tool when missing, registers the `mempalace` MCP server with Claude Code (user scope) when Claude Code has none, and runs `mempalace serve` as the LaunchAgent `com.dotfiles.mempalace-hub` on 127.0.0.1:8765, started at login and restarted if it exits. Re-running it changes nothing on a healthy machine.

The hub is what lets several Claude Code sessions use MemPalace at once. Without it, each session starts its own `mempalace-mcp`, the first one to write takes the palace's single-writer lock, and every other session is read-only ("Peer MCP writer active; this server is read-only for mutating tools") until that one exits. With the hub running, every `mempalace-mcp` forwards its requests to it; the check runs per request, so open sessions switch over without a restart. A session that holds the lock when the hub starts delays it: launchd keeps retrying, and the hub takes over once that session closes. `--no-hub` skips the hub, `--remove-hub` stops it and removes the agent, and `dotfiles restart mempalace-hub` restarts it. Its log is `~/.local/state/dotfiles/mempalace-hub.log`.

`dotfiles update` upgrades MemPalace with `uv tool upgrade` when it is installed, keeping any version pin it was installed with, and restarts the hub after a real upgrade, since a running hub keeps the old code. The palace itself (`~/.mempalace`, made 700) never goes into a repository: `~/.gitignore_global` ignores `.mempalace/`, `.mempalace-*/` and `chroma.sqlite3` in every repo on the machine, and `dotfiles backup` does not include it. Back it up outside git (Time Machine covers it).

## Unattended installs

`install.sh` never has to prompt. Flags cover every choice, `DOTFILES_*` environment variables mirror them, and a JSON answers file mirrors both: `install.sh --answers <file>`, `DOTFILES_ANSWERS=<file>`, or simply `~/.dotfiles-answers.json` when it exists. Keys are `name`, `email`, `work_email`, `work_dir`, `theme`, `ssh`, `groups` (an array or a comma string), `macos_defaults`, `runtimes` and `personal_tap_install` (booleans; the last answers whether this machine installs the packages kept in `homebrew-tap/`); `docs/dotfiles-answers.example.json` is a template. Precedence is flags, then environment, then the file, then defaults, so a file can hold the machine's standing choices while a flag overrides one of them for a run. A named file that is missing or invalid stops the install rather than falling back to prompts or defaults, and unknown keys are warned about (typos). The file is read with `plutil` (python3 when plutil cannot), so nothing has to be installed first.

## Testing

Every push and PR runs 56 test suites, an end-to-end install, shellcheck, `dotfiles commands --check`, `dotfiles keys --check` and `dotfiles keys --lint` via GitHub Actions. The suites are discovered from `tests/*-test.sh`, so a new file is in CI the moment it exists:

- **Shellcheck** — lints all shell scripts
<!-- SUITES_START -->
- **AeroSpace switch** (`aerospace-switch`) — the com.dotfiles.aerospace login agent (written by the library with its label, this checkout's `dotfiles-aerospace-login` and a run at login in the GUI session only, left alone when current, rewritten for a moved checkout, written by the migration, which marks a running AeroSpace for a config reload and an idle one for nothing) and `dotfiles-aerospace-login` under `/bin/bash` 3.2 against a fake `open` and `pgrep`: AeroSpace is opened at login only while the `aerospace` flag is on, the app is installed and it is not running yet, and the log says why when it is not; `dotfiles aerospace off` turns the flag off, asks AeroSpace to `enable off` (its windows back on screen) before quitting it, then quits JankyBorders and reloads a running sketchybar, leaves an AeroSpace that does not answer running and one that does not quit named, and says so for one not installed; `dotfiles aerospace on` refuses without the app, turns the flag on, opens AeroSpace with a timed marker that skips the boot session once (taken back when the open fails), resumes one already running and reloads sketchybar; `dotfiles aerospace status` reads on, off or not installed and names the command for running, login, a missing agent and a package left out; `dotfiles aerospace uninstall` changes nothing without `--yes` or a yes, switches AeroSpace off (windows first) before `brew uninstall --cask aerospace`, leaves it out of `~/.dotfiles-packages` with every group still chosen, records that once, and uninstalls nothing while AeroSpace will not quit; `dotfiles aerospace install` takes the exclusion back, installs the Brewfile's cask with its taps trusted, switches it on, installs nothing when it is in place, names a window-mgmt group this machine does not install and opens nothing after a failed install; install.sh's choice (aerospace_apply_choice against the real Brewfile): no choice and no selection keeps it in and writes nothing, `--no-aerospace` leaves it out of the selection with window-mgmt still chosen and the flag off, a re-run keeps that, a yes takes it back, a selection without window-mgmt leaves it out and names a yes it cannot honour; install.sh wires `--no-aerospace`, `DOTFILES_AEROSPACE` and `--help` to it; aerospace.toml leaves start-at-login off
- **AeroSpace** (`aerospace`) — startup-apps.sh and follow-auth-prompts.sh under `/bin/bash` 3.2 against a fake `open` and `aerospace`: the session's apps are opened with `open -a`, Chrome in the profile named Claude with its directory looked up by name in Chrome's Local State (and without a profile when the name, the file or its JSON is missing), a Mac without Chrome, without jq or with the profile's directory gone still finishes the session and exits 0, an app that is not installed does not stop the rest, `dotfiles toggle startup-apps off` opens nothing, a missing toggle command opens nothing and is named as the reason, and AeroSpace switched on by hand (`dotfiles aerospace on`'s marker, used up whatever the toggle says) opens no session that once, while a marker older than two minutes is cleared and ignored; cycle-app-windows.sh does nothing and exits 0 when the browser has no window; an open Touch ID / password prompt moves to the workspace switched to and is floated, other windows and a prompt already there are left alone, the workspace comes from the argument or `$AEROSPACE_FOCUSED_WORKSPACE`, and a missing workspace, a stopped AeroSpace or a failed move never errors; aerospace.toml runs it on every workspace change, puts workspaces 1-4 on the BenQ, gives every assigned workspace a 'main' fallback for when the BenQ is unplugged and keeps Chrome's app-wide rule below the launcher block
- **Agent browser** (`agent-browser`) — `dotfiles agent browser` under `/bin/bash` 3.2 against a fake `open` and a fixture Chrome data folder: a Mac whose Chrome has no profile named Claude gets a `Claude` folder holding only a Preferences that names it and Chrome opened on it with the extension's page, a profile already named Claude (in any folder) is left alone, a `Claude` folder Chrome lists under another name or one that names another profile is refused, a second run finishes a folder Chrome never opened, Local State is never written, and a Mac without Chrome or jq changes nothing; `install.sh` runs it only with `--agent-browser`, `DOTFILES_AGENT_BROWSER=yes` or the answers file
- **Agent model** (`agent-model`) — `dotfiles agent model` against a fake `ollama`: the rebuilt model uses the qwen3.5 renderer, starts from the weight blobs and inherits no generated template or `<think>` stop, the `hf.co` import name is removed (or kept with `--keep-import`), a second run does nothing, `--force` rebuilds, bash 3.2 parsing
- **Agent** (`agent`) — default-agent state, launch commands, skill files present
- **Agent usage** (`agent-usage`) — `dotfiles agent usage` against a fake curl and credentials file: sign-in detection, fetch, cache and `--refresh`, `--json`, `--bar` levels, the 7-day figure following the model the status line records, stale and expired-token paths, `--notify` through a fake osascript, bash 3.2, and the sketchybar plugin painting through a fake sketchybar
- **Backup** (`backup`) — create, list, restore, prune cycle
- **Claude handoff** (`claude-handoff`) — the status line records context usage per session, and the Stop hook offers a handoff prompt once at 45%; the status line takes its colours from the rendered theme, and prints uncoloured without one
- **Claude settings** (`claude-settings`) — `scripts/claude-settings.sh` against a fake repo: the live file generated from the base, Claude Code edits and deletions adopted, a pulled base not undone by a stale live file, both sides changing different keys, `autoMode` and the answer to the dangerous-mode warning kept out of the base and taken out of one that holds them, invalid JSON left alone, a no-op run rewriting nothing; the migration on a machine whose local edits were auto-stashed, both when git applies them to the renamed base and when the pop conflicts; and the tracked base free of `autoMode` and `/Users/` paths, with every file deny rule anchored at `//` or `~/`
- **Claude shims** (`claude-shims`) — the git and gh in bin/claude-shims hand every call that can't move a repository forward straight to the real binary, ask claude-test gate about pushes, merges, releases, dispatches and API writes (also from scripts, xargs and find -exec), and refuse when the gate refuses, fails or is missing
- **Claude test gate** (`claude-test`) — claude-test records test runs; Claude Code hooks refuse an unrecorded test runner, Claude's own acknowledgements, and any merge, release, publish, dispatch or default-branch push while a test is red locally or in CI
- **Cleanup** (`cleanup`) — `dotfiles cleanup` against a fake brew: the dry run never passes `--force`, `--force` does and then runs `brew cleanup`, packages kept in the personal tap reach the Brewfile brew is handed so they are never removed, a clean system says so, a missing Brewfile stops it, and bash 3.2
- **CLI router** (`cli`) — route resolution, `--help` never executes, required-arg guard, metadata lint, JSON
- **Debug** (`debug`) — `dotfiles debug`: every section of the report, link states, the written file and clipboard copy, `--print`, `--no-copy`
- **Default app** (`default-app`) — `dotfiles default app` under /bin/bash with a stubbed `swift`: what opens `.csv` and `.tsv` is shown, `--set` hands them to Sublime Text, does nothing (and asks macOS nothing) when they are already right or the app is not installed, gives up after `--timeout` when the confirmation dialog goes unanswered, reports a refusal; the Swift helper type-checks; install runs it inside the macOS defaults step
- **Docs** (`docs`) — suite counts in README/STRUCTURE/MAINTENANCE, this list, the THEMES.md app table, the skill's command table, toggles and hook events, all derived from the code, and `docs/PACKAGE_CATALOG.md` matching the Brewfile with every package described (`build-catalog.py --check`)
- **Doctor** (`doctor`) — auto-fix symlinks, permissions, dry-run mode
- **Editors** (`editors`) — the rules for Markdown, CSV and TSV that every editor's tracked config must keep: in Zed's `settings.base.json`, Markdown is not formatted or trimmed on save and is soft-wrapped, the CSV and TSV languages of the Rainbow CSV extension (auto-installed) and Plain Text are never trimmed or given a final newline, CSV and TSV do not wrap and keep tabs; in VS Code's `settings.base.json` (parsed as JSON with comments), the same for `[markdown]` and for every language id Rainbow CSV registers, columns lined up on screen as soon as the file opens, with no key bound to the extension's commands that rewrite the file; in Neovim, `after/ftplugin` sets the same for `csv`, `tsv` and `markdown` and keeps a project's `.editorconfig` off them, format on save names none of the three, and (where `nvim` is installed) a real save beside a hostile `.editorconfig` leaves a CSV, a TSV and a Markdown file byte for byte while a control text file is rewritten
- **Font** (`font`) — `dotfiles font`: current/default, list via a fontconfig stub, set with verification, the state file, the re-render carrying `{{ font_family }}` into Ghostty, WezTerm, Zed and VS Code, the `font-set` hook, reset, `/bin/bash` 3.2
- **Git signing** (`git-signing`) — `scripts/setup-git-signing.sh`: picks a 1Password SSH key by item name or prompt, writes ~/.gitconfig.local and allowed_signers, leaves unattended runs and machines without the agent alone, runs under bash 3.2
- **GitHub remote helper** (`github-auto`) — `bin/git-remote-github-auto` (reached as `git-remote-git+https`): HTTPS while gh has a token, SSH through the connect protocol otherwise, forced routes, GIT_SSH_COMMAND, rejected URLs and services, an offline clone and push through real git, gh still finding the repository, bash 3.2
- **Health check** (`health`) — `scripts/health-check.sh` in a fresh HOME with a stubbed bat: a theme cache built by another bat version fails the run with the command that repairs it, a cache the installed bat reads passes, and a bat that is broken for another reason fails without blaming the cache; with a stubbed AeroSpace, the old build still running after an upgrade is a warning with the fix, while matching builds, a stopped app and one that doesn't answer raise nothing; AeroSpace switched off passes with the way back (a warning only while it still runs), not installed by choice passes (a warning when `dotfiles update` would install it again), its config is checked in every state, and the login agent passes when current and warns with the fix when missing
- **Hooks** (`hook`) — sample hooks per event, `--seed` never overwriting, samples inert, `--list`, `dotfiles hook install`, every fired event known and sampled, `/bin/bash` 3.2
- **Idempotency** (`idempotency`) — install/setup can run repeatedly with identical results (sandboxed)
- **Install answers** (`install-answers`) — `scripts/install-answers.sh`: every key, flag/env precedence, arrays and booleans, unknown-key warnings, missing and invalid files, install.sh's `--answers` / `DOTFILES_ANSWERS` / `~/.dotfiles-answers.json` handling
- **Keys** (`keys`) — aerospace.toml parsing, `# desc:` overrides, markdown, `--update`/`--check`, `--lint` (duplicate chords across modifier order, undescribed bindings, missing scripts) and the real config lints clean; the list says on stderr when AeroSpace is switched off or not installed, so its bindings do nothing, and `--markdown` is unchanged
- **MemPalace** (`mempalace`) — `dotfiles health` warns about a missing install, registration or hub and fails on a palace inside a git work tree; `dotfiles mempalace setup`: installs the uv tool when missing, registers the MCP server with Claude Code once, writes and loads the shared-hub LaunchAgent and leaves a healthy hub alone, --no-hub and --remove-hub, a hub that is slow to start, `dotfiles restart mempalace-hub`, bash 3.2
- **Menu** (`menu`) — `dotfiles menu`: rows per route, active theme and toggle state, an AeroSpace row that switches it off, on or installs it as this machine needs (the aerospace toggle row acting at once) and a cheatsheet row that says when its bindings do nothing, launcher rows from installed bundles, user rows from `menu.d/*.tsv` (root rows, nested submenus, overrides, malformed lines), the commands route, `--run`, prompt rows, the numbered fallback picker
- **Migrate** (`migrate`) — `dotfiles migrate` against a fake repo: pending list and exit codes, filename order, each migration once with DOTFILES_DIR exported, a failing one kept pending while the rest run, `--dry-run` running and marking nothing, `--new` and its slug check, bash 3.2; and the repo's own migrations: every one parses, and the private-state-dir, drop-lsd-colors and drop-daily-space-toggle repairs do what they say and are idempotent
- **Neovim** (`nvim`) — `.config/nvim`: the config tracks AstroNvim `^7`, treesitter is configured through AstroCore (where v6 and later read it) and not through options nvim-treesitter ignores, no call Neovim 0.12 deprecates is left, the incremental-selection keys are kept on the built-in, every Lua file parses, every bundled theme's plugin is in the spec whatever theme is active (so the lockfile is the same on every machine), `lazy-lock.json` is tracked and pins the plugins, and `scripts/nvim-plugins.sh` reports drift from it and restores to it with a stubbed `nvim` (only for this repo's config, within a time limit, never failing its caller, and with the tracked lockfile put back when lazy.nvim rewrites it from the installed plugins, so the plugins move to the lockfile and not the lockfile to the plugins)
- **Packages** (`packages`) — Brewfile group parsing, filtering, saved selections, one package left out or brought back (the other groups kept, a machine without a state file given every group, a package in a group not chosen named, `/bin/bash` 3.2), tap trust (one `brew trust` call, a tap that cannot be trusted named, Homebrew without `brew trust`, `/bin/bash` 3.2)
- **Private words** (`private-words`) — `scripts/git-hooks`: a commit whose added lines, file names or message contain a word from ~/.config/dotfiles/private-words or a shared list in private-words.d/ is stopped; `range` mode for pull requests, with a quiet report that never prints the matched text; removals, comments, `-v` diffs and --no-verify pass; the migration that turns the hooks on
- **Reminder** (`reminder`) — `dotfiles reminder`: the launchd agent plist, scheduling via a launchctl stub, show/clear, the `--fire` path (notification, self-removal, unload), validation
- **Repo cloner** (`repos-clone`) — SSH alias detection and URL rewriting
- **Restart** (`restart`) — `dotfiles restart` now/later/pending/list, the AeroSpace process-name case, borders relaunch honouring its toggle
- **Git setup** (`setup-git`) — identity configuration, work/personal split, smart defaults
- **Shell helpers** (`shell`) — the zsh functions in `.zshrc-terminal-enhancements` run under zsh: `gwa`/`gwr` worktrees against a temp repo with a mise stub, `compress`/`decompress` round trip, `fip`/`dip`/`lip` against ssh/pkill/pgrep stubs, usage errors, and `cat` on a single `.csv` or `.tsv` at a terminal (under `script`) printing the `csvlens` hint first while piped output, other files and a missing `csvlens` get none
- **Sketchybar plugins** (`sketchybar-plugins`) — the memory, battery, updates, front-app and aerospace plugins under `/bin/bash` 3.2 against fake `memory_pressure`, `sysctl`, `pmset`, `osascript`, `lsappinfo`, `aerospace` and `sketchybar`: memory colour from the kernel's pressure level, swap shown only under pressure, an unreadable level counted as normal; battery hidden on AC unless charging and without a battery, and each colour band's edges; updates hidden with nothing waiting, `↑ N` from the saved check, and the click notification; the focused app from the event's name, or from `lsappinfo` on the first paint; the workspace list without a leading space, focused one bracketed and kept when empty, and painted again after a screen change or a wake once AeroSpace has re-sorted the screens; sketchybarrc under `/bin/bash` 3.2 adds the workspace list only while AeroSpace is switched on and installed (a missing toggle script counts as on) and keeps the rest of the bar either way
- **SSH config** (`ssh-adversarial`) — adversarial inputs and edge cases
- **Style** (`style`) — the AGENTS.md rules shellcheck cannot express: shebang and strict mode, no `((VAR++))`, bash 3.2 builtins only on the install path, osascript never aimed at an app outside the watchdogged helpers, .gitignore patterns without trailing comments
- **Sublime Text** (`sublime`) — `.config/sublime-text`: every settings, key binding and command file parses, the CSV and TSV settings never rewrite data on save, the table-view plugin compiles, is what the key bindings call (with documented modifier names only) and, run against a stand-in for Sublime's API, opens a table for a CSV or TSV that was really opened and asks for it, never for a preview, an oversized file or its own copy, and shows the key in the status bar, the symlink map links the `Dotfiles` package and the three per-syntax settings only where Sublime Text's folder exists, `scripts/sublime-setup.sh` creates that folder ahead of the first launch when the app is installed (and install, update and sync run it before they link) and installs Package Control from a versioned release only when the download matches the pinned checksum, the `Dotfiles` package lists the packages Package Control then fetches, the health check reports a missing Package Control, the `Reading` and `Code` colour schemes render as valid JSON for every theme with every variable defined and no colour of their own, every theme's text reads at 7:1 or more on its background, and a theme apply installs both schemes and preferences that name `Code` and carry the font into the package
- **Sync** (`sync`) — symlink refresh, broken link repair, dry-run mode
- **Personal tap** (`tap`) — `dotfiles tap check/install/update/list` against stub brew and curl: dropped casks and formulae found (the install receipt beating the short name, dependencies left out), keep/remove/skip, `--yes` only listing, download before uninstall, a failed download or fetch changing nothing, `dotfiles tap install` asking once per machine (yes, no, an answer given ahead of time, later additions installed unattended, a failed install retried), bumps limited to packages installed from the tap, a recipe another machine kept reused, version bumps written back to `homebrew-tap/`, a failed bump rolled back, the folder mirrored into Homebrew's working copy, recipe cleaning, Brewfile line removal, `/bin/bash` 3.2
- **Daily background** (`theme-bg-daily`) — `dotfiles theme bg daily` under `/bin/bash` 3.2 against a fake `curl`, `launchctl` and setter: Bing's picture of the day is fetched once per day, measured, and set; a space picture from NOIRLab's Image of the Week takes every other day (never the same twice, only its 4K desktop crop taken and only from NOIRLab's own file host, a picture without one remembered and skipped, each source standing in when the other fails, never contacted with `daily-space` off); `--skip` puts up a fresh picture (the next space picture not shown yet, else Bing's), then deletes and remembers the one it replaced, which not even `--force` brings back, and changes nothing when there is nothing fresh or the desktop shows your own picture; no other site is ever contacted; only 3840 x 2160 or larger is accepted (a smaller picture, a tall one and a file that is not an image are deleted and the desktop left alone); an unchanged picture waits for the next run; a reply in an unexpected shape is not followed; nothing is fetched with the background toggle off; the newest 30 are kept; a later run brings a screen still on an older picture of the day or macOS's default up to date (with one write for every Space through macOS's wallpaper store, or that screen alone through the public call when another screen shows a picture of your own or there is no store), says which and exits 1 when one cannot be set, and leaves a screen given another picture alone; a new day's picture goes on every Space in one write; in the job's log, away from a terminal, each line starts with the date and time; `--install`, `--remove` and `--status` manage the LaunchAgent; the background job never asks System Events
- **Theme backgrounds** (`theme-bg`) — generated palette gradient, candidate order and cycling (theme images, the user's folder for the theme, the user's folder shared by every theme, the gradient), `dotfiles theme bg` verbs, `set --screen` by number or name and `screens` (desktoppr or AppKit), `pick` through a fake fzf (the labelled list, the screen list, Esc, no fzf) and its `preview` (Kitty protocol in Ghostty, blocks elsewhere, size only without chafa), a picture for every screen written into macOS's wallpaper store as its one entry for every Space and screen (that entry's shape, the per-Space and per-screen entries cleared, the backup, an accented name, a restart that does not take and a store of another shape each put back and handed to the public call, the toggle, one screen and the background toggle leaving the store alone), the desktoppr, AppKit and System Events setters in that order, the toggle, set-on-switch-only from apply-theme, and pictures of the day as candidates that a theme switch keeps while the daily background is on
- **Theme install** (`theme-install`) — `dotfiles theme install/remove/update` against a local git "remote": URL and name validation, the user themes dir, staging only colour data from a cloned theme (dropped code and symlinks named, theme.conf parsed not sourced, nvim fallback), hand-written user themes trusted, reinstall, palette-only repos
- **Theme renderer** (`theme-render`) — token forms, colour maths, derived keys, error exits
- **Theme system** (`theme`) — render, overrides, atomic swap, render lock, palette preview, glow's style and config (valid JSON from the palette, the config naming it by full path at width 88, read by the real `glow` where installed), failure leaves previous theme, editor settings generated from `settings.base.json` by a three-way merge (in-app edits adopted, a pulled base not undone by a stale live file, both sides changing, a VS Code conflict set aside) and the migration that seeds its comparison copies, scaffolding, light-theme mode outputs and the macOS appearance switch
- **Toggles** (`toggle`) — flag files, `--enabled` exit codes, listing
- **TUIs** (`tui`) — `dotfiles tui install/remove`: Ghostty launch line, default float, Ghostty icon fallback, rule lifecycle
- **Uninstall** (`uninstall`) — removes every mapped symlink, leaves foreign links alone
- **Update available** (`update-available`) — `dotfiles update available`: behind-origin count against a local bare origin, brew outdated via a stub, dropped packages and kept packages awaiting an answer, migrations and restart markers, the cache file, `--cached`, `--short`, `--quiet`, exit codes, a fetch that cannot reach origin
- **Update flow** (`update`) — symlink creation and refresh, plus the whole pipeline against stubs: lock, transcript, snapshot before upgrade, restart markers, `--yes`, Brewfile taps trusted before `brew upgrade`, bat's theme cache rebuilt after an upgrade leaves it stale, the Claude Code settings rendered from a pulled base, the theme rendered again so a pulled Zed setting reaches the editor in the same run, Neovim's plugins moved to a pulled `lazy-lock.json` and left alone otherwise, `.csv` and `.tsv` handed to Sublime Text (reported when nobody answers the dialog, never asked under `--yes`), Brewfile packages the machine lacks installed after the upgrade (only its chosen groups, `--interactive` asks, `--yes` without sudo, the `auto-install` toggle, a failed install reported), a Brewfile change committed with a rebuilt catalog, the personal tap steps between `brew update` and `brew upgrade` (no drift for a kept package, `homebrew-tap/` committed alone, the `tap-auto-update` toggle), an AeroSpace upgrade that leaves the old build running told to quit and open it again (not when nothing was upgraded or the app isn't running), and neither the `trusted: true` that Homebrew's dump adds nor the Go toolchain's own `go "cmd/…"` lines reported as package drift
- **Web apps** (`webapp`) — `dotfiles webapp install/remove`: bundle, plist, icon conversion, AeroSpace rule placement and removal, URL and name validation
- **Work identity** (`work-nuke`) — setup, nuke and switch lifecycle
- **Work status** (`work-status`) — status diagnostics for the work identity
<!-- SUITES_END -->
- **End-to-end install** (`tests/e2e/install-e2e.sh`) — the real `install.sh` under `/bin/bash` 3.2 into a fresh `HOME` with `--groups core`: the Brewfile's taps trusted, every mapped symlink, rendered theme, the editors as a new machine gets them (generated Zed and VS Code settings carrying the Markdown, CSV and TSV rules, and Sublime Text's setup linked with Package Control in place before the app has been opened, against a stand-in app), core formulae, a clean interactive zsh, and an idempotent second run

Every suite sources `tests/base-test.sh`: it gets a fresh temporary `HOME`, TAP `ok`/`not ok` output, and `fail` ends the file at the first broken assertion while `tests/run` continues with the next file. Run locally (needs bash 4+, i.e. `brew install bash` — macOS ships 3.2):

```bash
/opt/homebrew/bin/bash tests/run                # every suite
/opt/homebrew/bin/bash tests/run theme keys     # just these
/bin/bash tests/e2e/install-e2e.sh              # the real install from a copy of the checkout, minutes
```

## Web apps and TUI launchers

`dotfiles webapp install <name> <url> [--workspace N] [--float] [--title-regex R] [--icon <url|path>]` turns a site into `~/Applications/<name>.app`: a two-line bundle that runs `open -na "Google Chrome" --args --app=<url>`, with the site's apple-touch-icon converted to `.icns` by `sips` and `iconutil`. Spotlight, Raycast and the Dock treat it as an app. With `--workspace` or `--float` the launch script places the window itself after `open`: it waits for a Chrome window that did not exist before the launch, prefers the one whose title matches the name (or `--title-regex`), and applies `aerospace layout floating` / `move-node-to-workspace` by window id. It also writes an `[[on-window-detected]]` rule with the same match, but that is only a fallback: AeroSpace evaluates it before Chrome has set the page title (a fresh `--app` window is titled by its URL host first), so the rule rarely fires for the first window.

`dotfiles tui install <name> <command> [--workspace N] [--tile] [--icon <url|path>]` does the same for a terminal program: the bundle runs `open -na Ghostty --args --title=<name> -e /bin/zsh -lic '<command>'`, so PATH, mise runtimes and aliases are all present. TUIs float by default and get Ghostty's icon unless you pass one.

Rules live between the `DOTFILES_LAUNCHERS_START/END` markers near the top of the rules section in `.config/aerospace/aerospace.toml`, ahead of the app-wide rules because AeroSpace applies only the first match. The file is tracked, so commit it to carry launchers to other machines; the bundles themselves are per machine (`dotfiles webapp remove --list` and `dotfiles tui remove --list` show what exists). `dotfiles webapp remove <name>` and `dotfiles tui remove <name>` delete the bundle and its rule; they only touch bundles carrying the `DotfilesLauncher` plist key.

## Troubleshooting

Start with `dotfiles debug --print`: versions, the repo's revision and dirt, the active theme and toggles, what is waiting (migrations, restarts, updates), every managed link's state, the full health check and the tail of the last update transcript, in one read-only report. Without `--print` it writes `~/.local/state/dotfiles/debug.log` and copies it to the clipboard, ready to paste into an issue or hand to an agent (`--no-copy` leaves the clipboard alone).

### Homebrew not found

```bash
# Apple Silicon
eval "$(/opt/homebrew/bin/brew shellenv)"

# Intel
eval "$(/usr/local/bin/brew shellenv)"
```

### Neovim errors

```bash
# Clear cache and reinstall
rm -rf ~/.local/share/nvim
rm -rf ~/.cache/nvim
nvim  # Will reinstall everything
```

### Aerospace not starting

```bash
# Reload configuration
aerospace reload

# Or restart
killall Aerospace
open -a Aerospace
```
