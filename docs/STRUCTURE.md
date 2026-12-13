# Repository Structure

## Layout

```
dotfiles/
├── install.sh                  # Main installation script (idempotent)
├── update.sh                   # Update script for syncing changes
├── Brewfile                    # Homebrew packages, organized into @group sections
├── Brewfile.backup             # Previous Brewfile, written by dotfiles update before each upgrade (gitignored)
├── README.md                   # Front page
├── QUICK_REFERENCE.md          # Printable cheat sheet
├── TOOL_GUIDE.md               # Every shell tool and alias, what it does and when to use it
├── AGENTS.md                   # Conventions for changing this repo (CLAUDE.md points here)
├── CLAUDE.md                   # One line: @AGENTS.md, so Claude Code reads the conventions
├── LICENSE                     # MIT
├── .zshrc                      # Main shell config
├── .zshrc-dhh-additions        # Rails workflows
├── .zshrc-elixir-additions     # Elixir/Phoenix
├── .zshrc-terminal-enhancements # Terminal tools, shell UX, AI tooling, worktree/archive/port-forward helpers
├── .zshrc-work-completions     # Work command tab-completion
├── .gitconfig                  # Global git config (nvim editor, delta pager, pull/push/merge defaults)
├── .gitignore_global           # Global git ignores
├── .rubocop.yml                # Global RuboCop config (fallback for standalone Ruby files)
├── .claude/                    # Project-scoped Claude Code context for this repo (agent memory), not linked anywhere
├── .github/
│   ├── FUNDING.yml             # Sponsor links
│   └── workflows/test.yml      # CI: shellcheck, commands --check, keys --check/--lint, discovered suites, end-to-end install
├── hooks/                      # Sample hooks per event (<event>.d/*.sample), seeded into ~/.config/dotfiles/hooks/
├── .config/
│   ├── aerospace/              # Window manager: layouts, keybindings, startup/cycle scripts
│   ├── ghostty/                # Terminal: config; theme and font come from generated files
│   ├── wezterm/                # Alternate terminal (linked as ~/.wezterm.lua)
│   ├── mise/                   # Version manager (all runtimes track latest; projects pin their own)
│   ├── nvim/                   # Neovim config (AstroNvim)
│   ├── zed/                    # Zed: settings.base.json (tracked) → settings.json (generated), tasks.json, snippets/
│   ├── vscode/                 # VS Code: settings.base.json → settings.json (generated), keybindings.json (linked into ~/Library/Application Support/Code/User/)
│   ├── sublime-text/           # Sublime Text for Markdown, CSV and TSV: Dotfiles/ (linked in as a package: key bindings, table-view plugin, generated colour scheme and font) and User/ (three per-syntax settings, linked into Packages/User)
│   ├── claude/                 # Global Claude Code config (settings.base.json → ~/.claude/settings.json, statusline) — distinct from the repo's own project-scoped .claude/
│   ├── llm/                    # llm default-model preference (secrets/keys stored elsewhere by llm, never here)
│   ├── zellij/                 # Multiplexer: config, theme, layouts (rails, phoenix, work)
│   ├── lazygit/                # Git UI: config + theme
│   ├── borders/                # JankyBorders: active window highlighting
│   └── sketchybar/             # Menu bar: config + plugins (including the Claude usage item)
├── themes/                     # See docs/THEMES.md
│   ├── _templates/             # One <output>.tpl per themed app, rendered with {{ token }}s from colors.toml
│   ├── _shared/                # Palette-driven Neovim colorscheme, the fallback for any theme without an nvim/ spec
│   ├── tokyo-night/  aura/  catppuccin/       # dark: colors.toml, theme.conf, nvim spec, optional overrides/
│   └── catppuccin-latte/  flexoki-light/     # light (flip macOS appearance)
├── homebrew-tap/               # Personal tap: Casks/ and Formula/ kept after Homebrew dropped them (dotfiles tap; written by dotfiles update)
├── migrations/                 # One-off per-machine repairs, run by sync/update (bin/dotfiles-migrate)
├── agents/skills/dotfiles/     # Claude Code skill for managing this machine (linked to ~/.claude/skills; also into ~/.agents, ~/.codex and ~/.gemini/config skills dirs when those tools exist)
├── bin/                        # CLI commands, linked file-by-file into ~/bin
│   ├── dotfiles                # CLI router: bin/dotfiles-<a>-<b> answers `dotfiles a b`; help from # dotfiles:summary= headers
│   ├── dotfiles-*              # Subcommand implementations
│   ├── work-setup / work-nuke / work-switch / work-status
│   ├── repos-clone             # Clone from GitHub/GitLab/Bitbucket/Codeberg
│   ├── erb-lint-formatter      # ERB lint wrapper for Zed
│   ├── rubocop-auto            # RuboCop wrapper: bundle exec inside apps, global gem otherwise
│   ├── claude-test             # Records test runs; Claude Code hooks refuse unrecorded test runners, and merges, releases and default-branch pushes while a test is red
│   ├── claude-shim             # The git and gh shims: forward steps a script makes go through claude-test gate
│   ├── claude-shims/           # git, gh: links to claude-shim, first on the Bash tool's PATH in Claude Code sessions
│   ├── git-remote-github-auto  # Git remote helper: GitHub over HTTPS while gh is logged in, SSH otherwise (docs/SSH.md)
│   ├── git-remote-git+https    # Link to git-remote-github-auto: the name git runs for git+https:// URLs
│   ├── _work-helpers           # Shared utilities for work scripts
│   └── _launcher-helpers       # Shared code for webapp/tui launchers: bundles, icons, AeroSpace rules
├── scripts/
│   ├── _helpers.sh             # Shared colors & print functions
│   ├── symlink-map.sh          # SINGLE SOURCE OF TRUTH for every managed symlink
│   ├── setup-git.sh            # Git identity & defaults setup
│   ├── setup-ssh.sh            # SSH key & config setup
│   ├── setup-git-signing.sh    # Commit signing with a 1Password SSH key (per machine)
│   ├── git-hooks/              # This repo's commit hooks: stop private words (~/.config/dotfiles/private-words)
│   ├── install-answers.sh      # JSON answers file for unattended installs
│   ├── package-utils.sh        # Brewfile @group parsing and selection
│   ├── personal-tap.sh         # Your own Homebrew tap for packages Homebrew dropped (dotfiles tap)
│   ├── health-check.sh         # Verify installation (sweeps the symlink map)
│   ├── theme-utils.sh          # Theme utility functions
│   ├── theme-render.sh         # {{ token }} renderer (bash + awk)
│   ├── theme-background.sh     # Desktop background generation and setting for the active theme
│   ├── apply-theme.sh          # Render colors.toml through templates, swap into ~/.local/state, install
│   └── catalog/                # Builds docs/PACKAGE_CATALOG.md from the Brewfile
├── tests/
│   ├── base-test.sh            # Shared contract: temp HOME, TAP pass/fail, assert_* helpers
│   ├── run                     # Runs tests/*-test.sh, keeps going past a failing file; `tests/run <area> [<area>…]` runs just those
│   ├── <area>-test.sh          # 56 suites, one per area, discovered by name
│   └── e2e/install-e2e.sh      # Real install.sh into a fresh HOME (CI job, not a suite)
└── docs/                       # This documentation
```

## The symlink map

Every symlink this repo manages is declared once, in `scripts/symlink-map.sh`. Install, update, sync, doctor, and health all iterate the same map — so adding a managed file is one entry, and a file that exists in the repo but was never linked on the machine fails `dotfiles health` loudly instead of passing silently.

## Modular shell setup

The `.zshrc` is organized into focused, modular files:

```
~/.zshrc                         # Core: prompt, PATH, tool initialization
~/.zshrc-dhh-additions           # DHH-inspired Rails workflows
~/.zshrc-elixir-additions        # Elixir/Phoenix tools
~/.zshrc-terminal-enhancements   # Zellij + Neovim aliases, fzf-tab, autosuggestions, AI tooling
~/.zshrc-work                    # Work-specific settings (created by work-setup, not in repo)
```

**Why modular?** Each file has a single responsibility. Want to change your Rails workflow? Edit `.zshrc-dhh-additions`. Need different terminal aliases? Modify `.zshrc-terminal-enhancements`. Enable/disable a whole area by commenting one line in `.zshrc`.

## Language versions (mise)

`mise` replaces rbenv/nvm/asdf. The global tool list lives in `.config/mise/config.toml` — every runtime tracks `latest` globally (Java is the exception, pinned to Temurin 17). Idiomatic version files (`.ruby-version`, `.nvmrc`) are honored for **node and ruby** via `idiomatic_version_file_enable_tools`; projects can also pin any tool with their own `mise.toml`, which always takes precedence.

## Ruby formatting everywhere

Zed's Ruby formatter runs `bin/rubocop-auto`: inside an app whose Gemfile carries RuboCop it uses `bundle exec rubocop` (respecting the project's pinned version and config); for standalone `.rb` files it falls back to the global RuboCop from mise's Ruby, with `~/.rubocop.yml` (tracked here) as the fallback config. Format-on-save works in any Ruby file, Gemfile or not.

`bin/claude-test` enforces the part of the global Claude Code rule that a hook can ("a failing test stops its repository", `.config/claude/CLAUDE.md`). `claude-test <command>` runs a test command and records pass or fail in the repository's git directory, so a backgrounded run is recorded too. Each command has a record per commit, and its passes are kept for its 20 newest commits, so the clean full-suite pass that lets a direct push of a commit CI never saw through survives the same suite running on another commit. Two PreToolUse hooks in `.config/claude/settings.base.json` run it on every Bash command: `hook guard` refuses a test runner Claude starts without `claude-test` (rspec, pytest, jest, vitest, go, cargo, mix, npm/yarn/pnpm/bun test, rails and rake test, swift test, xcodebuild test, make test, ruby on a `_test.rb` file and the repo scripts such as `tests/run`), except in a session started in a temp directory, where a test harness runs Claude Code and a record would be thrown away, and any command of Claude's that names the acknowledgements or the records outside message text that runs nothing (the message of a commit or tag, or the title, body or notes of a pull request, issue or release); `hook forward` refuses a merge, release, publish (gem, npm, cargo, `mix hex.publish`, rake release), deploy (`kamal deploy`, `redeploy`, `rollback`), workflow dispatch, deployment approval or push to the default branch while a recorded run is red or still going, or while a check on the commit being moved or on the default branch's head is red, running or missing, and refuses when it can't check. A repository with no tests and no CI has no test to fail, so there a `git push` to one of its own remotes and a `git merge` skip that hook and the gate below; one sign of tests or CI in the tree of any branch, tag or remote-tracking branch (a test file or folder, a CI config, `Cargo.toml` and the other build files whose tests live in the source, a test task or test framework named in `package.json`, a Makefile, `pyproject.toml` and the like), or any claude-test record, puts it back under them, as does anything the check can't read, and a push to a URL, a path or `--repo` is checked as before, since the repository it names is not the one the check read; `claude-test status` says which a repository is and why. Releases, publishes, deploys, dispatches and pull request merges meet the hook everywhere. It reads inside `bash -c` and `eval`, and checks a push run by `xargs`, whose arguments come from stdin, as a push to the default branch, refusing a merge or `gh pr merge` whose target only stdin knows. The hook reads the command line only, so a push made by a script the command runs (`dotfiles update`'s snapshot push, a release script) would go unseen; the shims cover that. A SessionStart hook, `claude-test hook session-start`, appends a line to `CLAUDE_ENV_FILE`, which Claude Code runs before each Bash command, putting `bin/claude-shims` first on the Bash tool's PATH (once, however often the hook runs: resume, `/clear` and compaction run it again). Its `git` and `gh` are links to `bin/claude-shim`, which hands any call that can't move a repository forward straight to the real binary (the first on PATH outside any `claude-shims` folder; a wrapper script that calls the shim back, such as a test's stub git, is passed over the second time round, and a loop the shim can't see stops with an error after 32 passes) and asks `claude-test gate -- <git|gh> <args...>` about a push, merge, `gh pr merge`, `gh release create`/`upload`/`edit`, `gh workflow run` or `gh api` write, with the arguments the script passed; a refusal, a gate failure or a missing `claude-test` stops the call. The gate applies the hook's rules, with one difference: a push or merge in a repository with no GitHub remote (a test suite's local bare repository) checks local runs only, and so does a push from one that names a path or a `file://` URL instead of a remote (a suite seeding its bare repository); a push to any address with a host still needs its CI read. Not seen: git or gh called by full path, a push from a git alias or a git hook (git runs those with its own exec-path first on PATH), and publish commands a script runs. `tests/claude-shims-test.sh` covers the shims and the hook. The settings also deny Claude's file tools the acknowledgements and the records. A red check that isn't a test and can't turn green is accepted by the maintainer alone, in their own terminal: `claude-test ack <check-run-url> "<reason>"`, which asks for the repository name to confirm. `claude-test status` shows what is recorded. `tests/claude-test-test.sh` covers it with a stubbed `gh`.

## Customizing

- **Zed**: `.config/zed/settings.base.json` (languages, LSP, formatters; `settings.json` is generated from it with the theme), `tasks.json` (RSpec, Rails, Elixir, Zig, npm tasks), `snippets/`
- **VS Code**: `.config/vscode/settings.base.json` (rendered to `settings.json`), `keybindings.json` — linked into `~/Library/Application Support/Code/User/` (secrets like API keys live in the macOS keychain, not tracked here)
- **Sublime Text**: `.config/sublime-text/User/*.sublime-settings` (Markdown, CSV and TSV) and `.config/sublime-text/Dotfiles/` (key bindings, the table-view plugin), linked only on a machine where Sublime Text has run; the colour scheme and preferences inside `Dotfiles/` are generated by `dotfiles theme`. See Editors in [TOOL_GUIDE.md](../TOOL_GUIDE.md)
- **Keybindings**: see [KEYBINDINGS.md](KEYBINDINGS.md)
- **Packages**: edit `Brewfile`, then `brew bundle install`
- **Themes**: see [THEMES.md](THEMES.md)
