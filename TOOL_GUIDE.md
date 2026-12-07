# Your Complete Tool Guide

Everything installed by your dotfiles — what it does, when to use it, and how to get the most out of it.

---

## Table of Contents

1. [Terminal & Shell](#1-terminal--shell)
2. [Editors](#2-editors)
3. [File Navigation & Search](#3-file-navigation--search)
4. [Git & Version Control](#4-git--version-control)
5. [Terminal Multiplexers](#5-terminal-multiplexers)
6. [Window Management & Desktop](#6-window-management--desktop)
7. [Database Tools](#7-database-tools)
8. [Containers & DevOps](#8-containers--devops)
9. [Cloud & Deployment](#9-cloud--deployment)
10. [API & HTTP Tools](#10-api--http-tools)
11. [Language & Runtime Management](#11-language--runtime-management)
12. [Rails Development](#12-rails-development)
13. [Elixir & Phoenix Development](#13-elixir--phoenix-development)
14. [Log Viewing & Analysis](#14-log-viewing--analysis)
15. [Media & Documents](#15-media--documents)
16. [macOS Productivity](#16-macos-productivity)
17. [Communication](#17-communication)
18. [Security & Privacy](#18-security--privacy)
19. [AI & Assistant Tools](#19-ai--assistant-tools)
20. [Browsers](#20-browsers)
21. [Niche CLI Utilities](#21-niche-cli-utilities)

---

## 1. Terminal & Shell

### Ghostty (Primary Terminal)
**What**: GPU-accelerated terminal emulator with native Metal rendering on macOS.
**When**: Your daily driver terminal. Open it for everything — coding, git, servers, scripts.
**Key features**:
- Blazing fast rendering (Metal/GPU)
- Themed via your dotfiles theme system (switches with `dotfiles theme`)
- Ligature support with Nerd Fonts
- Native macOS feel

**Tips**:
- Ghostty has its own splits (`Cmd+D` right, `Cmd+Shift+D` down, `Cmd+Shift+H/J/K/L` to focus) for quick side-by-side work; Zellij is for sessions and layouts that outlive a window
- `Cmd+Up` / `Cmd+Down` jump between prompts, `Cmd+Shift+E` opens the whole scrollback in `$EDITOR`, and `` Cmd+` `` toggles the global drop-down quick terminal from any app (full list in `docs/KEYBINDINGS.md`)
- Config lives at `.config/ghostty/config` — theme auto-managed by `dotfiles theme`

### WezTerm (Secondary Terminal)
**What**: Cross-platform terminal configurable with Lua.
**When**: If you need Lua scripting for terminal behavior, SSH multiplexing, or testing something outside Ghostty.
**Key features**: Lua config, built-in SSH domains, WebGPU rendering, image support.

### Warp (AI Terminal)
**What**: Modern terminal with built-in AI command suggestions.
**When**: When you're blanking on a complex command and want AI-assisted completion. Good for learning new CLI tools.
**Key features**: AI suggestions, blocks-based output, collaborative workflows.

### Starship (Prompt)
**What**: Cross-shell prompt written in Rust.
**When**: Always active — it's your prompt. Shows git branch, language versions, directory, and error status.
**Key features**:
- Themed via your dotfiles theme system
- Shows Ruby/Node/Elixir/Python/Go/Rust versions when in a project
- Git status indicators (branch, ahead/behind, dirty)
- Custom symbols for vim mode

**Tips**: Config is a template at `themes/_templates/starship.toml.tpl`; the palette is rendered per theme and read via `$STARSHIP_CONFIG`.

### Zsh Configuration
**What**: Your shell is zsh with 150+ aliases across 4 config files.
**When**: Always loaded. Use `alias-list` to see what's available.

**Key environment variables**:
| Variable | Purpose |
|----------|---------|
| `RUBY_YJIT_ENABLE=1` | Enables YJIT JIT compiler for Ruby 3.1+ (free performance) |
| `EDITOR` | Zed (falls back to nvim, then vim) |
| `PG_VERSION` | PostgreSQL version for service commands |
| `WORK_DIR` / `PROJECTS_DIR` | Where your code lives |

**Tips**:
- `~/.zshrc.local` is sourced last — put machine-specific overrides there (never committed)
- Use `alias-search <keyword>` to find any alias
- Use `dotfiles profile` if shell startup feels slow
- Tab completion menus are fzf pickers (fzf-tab), so you can type to filter any completion list instead of cycling through it

---

## 2. Editors

### Zed (Primary Editor)
**What**: Fast, Rust-based editor with built-in LSP and AI support.
**When**: Your primary code editor for Rails, Elixir, Python, Zig, and general editing.
**Key features**:
- Native LSP (Ruby LSP, Elixir LS, Pyright, zls)
- Built-in terminal
- Collaborative editing (multiplayer)
- Custom tasks for RSpec, Rails server/console/migrate, Zig build/test
- Snippets for RSpec, Rails, ERB, Zig
- Markdown soft-wrapped at 88 columns (the file keeps its full lines) and never formatted or trimmed on save, so two trailing spaces stay a line break; `Cmd+Shift+V` opens the built-in preview and `Cmd+K V` opens it beside the file
- CSV and TSV with one colour per column (the Rainbow CSV extension, installed by Zed itself from `auto_install_extensions`), no wrapping, and a save that never trims, adds a final newline or turns tabs into spaces; `Cmd+Shift+V` or `Cmd+K V` on a `.csv`, `.tsv` or `.jsonl` opens Zed's read-only table view, with sortable columns
- SQL, XML and log files highlighted by extensions installed the same way

**Tips**:
- `Cmd+Shift+P > task: spawn` to run pre-configured tasks
- Snippets: type `desc`, `it`, `service`, `pry`, `er`, `main` + Tab
- Config at `.config/zed/settings.base.json`, tasks at `.config/zed/tasks.json`. `settings.json` next to it is generated by `dotfiles theme` (the base with the theme and font filled in) and is overwritten on every theme switch, so edit the base or use Zed's own settings UI, which `dotfiles theme` copies back into the base
- The CSV and TSV rules sit under the extension's language names in the base (`Rainbow CSV (,)`, `Rainbow TSV (⭲)` and the `;` and `|` variants), with Plain Text covered as well for the moment before the extension loads. One thing settings cannot stop: a project whose `.editorconfig` asks for `insert_final_newline = true` still gets one added by Zed

### Neovim + AstroNvim (Terminal Editor)
**What**: Vim fork with full IDE features via the AstroNvim distribution (v7, which needs Neovim 0.12 or later; `lua/lazy_setup.lua` tracks `^7`).
**When**: Quick edits in terminal, remote servers, or when you want vim motions everywhere.
**Key features**:
- 30+ plugins: Telescope, Harpoon, neo-tree, vim-rails, vim-test, toggleterm
- Full LSP via Mason (Ruby, Elixir, Python, Go, Rust, Zig)
- Git integration (gitsigns, fugitive)
- DAP (Debug Adapter Protocol) support
- Tokyo Night / Aura / Catppuccin themes (synced with dotfiles theme)
- Markdown rendered in place by render-markdown.nvim (headings, lists, tables and code blocks drawn while you read, the raw text back on the line you edit), soft-wrapped at word boundaries and never hard-wrapped or formatted on save
- CSV and TSV opened as a table by csvview.nvim: columns lined up with virtual text and the header kept in view, while the buffer holds the file exactly as it is on disk. Tab types a tab, nothing wraps, and a save changes nothing
- For Markdown, CSV and TSV a project's `.editorconfig` is not applied: its trimming, final newline and line length are what would rewrite them (`after/ftplugin/` in the config holds these rules)

**Essential keybindings** (Leader = Space):
| Key | Action |
|-----|--------|
| `Space ff` | Find files (Telescope) |
| `Space fw` | Find word in project |
| `Space fb` | Find open buffers |
| `Space ha` | Harpoon: bookmark file |
| `Ctrl+H/J/K/L` | Harpoon: jump to bookmarks 1-4 |
| `gd` | Go to definition |
| `gr` | Find references |
| `K` | Hover documentation |
| `Space la` | Code actions |
| `Space e` | Toggle file explorer |
| `Ctrl+Space` / `Backspace` | Select the syntax node under the cursor and grow the selection / shrink it (Neovim's built-in `an` and `in`) |
| `,t` | CSV/TSV: table view on/off (`:CsvViewToggle`) |
| `if` / `af` | CSV/TSV: a field as a text object (`dif` empties a cell, `vaf` selects it with its separator) |

**Tips**:
- Open with `v` (aliased to `nvim`)
- `vimrc` opens Neovim config for editing
- `vz` opens `.zshrc`, `vze` opens `.zshrc-terminal-enhancements`
- `:A` in a Rails file jumps to the test (vim-rails)
- `:Emodel user` jumps to User model, `:Econtroller users` to controller
- Plugins are pinned: `.config/nvim/lazy-lock.json` is tracked and names the commit of every plugin, so each machine has the same ones. `install.sh` installs them at those commits without opening Neovim. To update, run `:Lazy update`, use it for a while, and commit the lockfile; the other machines move to it at their next `dotfiles update` or `dotfiles sync`. `dotfiles health` warns when the installed plugins are not at the locked commits (`:Lazy restore` puts them back). One thing to know: when lazy.nvim installs a missing plugin it rewrites the lockfile from whatever is installed. If `git status` shows `lazy-lock.json` changed and you did not run `:Lazy update`, discard the change (`git checkout -- .config/nvim/lazy-lock.json`) and run `bash scripts/nvim-plugins.sh restore`, which keeps the tracked file and moves the plugins to it
- All five themes' Neovim plugins are installed and only the active one is loaded, so `dotfiles theme` switches Neovim without a download

### VS Code (GUI IDE)
**What**: Microsoft's editor with 110 extensions installed.
**When**: Complex debugging, Flutter/Dart development, pair programming, or when you want a full GUI IDE.
**Key extensions**:
- GitHub Copilot + Chat for AI assistance
- GitLens for deep git history
- Ruby LSP + Solargraph for Ruby intelligence
- SQLTools for inline database queries
- Docker integration
- 9 theme extensions (Tokyo Night, Aura, Kanagawa, GitHub, Material)

**Tips**: Extensions are managed in your Brewfile — `brew bundle install` restores them all. Settings work like Zed's: edit `.config/vscode/settings.base.json`, never the generated `settings.json` beside it.

**Markdown, CSV and TSV**: Markdown wraps on screen at 88 columns with more room between lines, and a save neither formats it (Prettier would rewrite bullets, emphasis and tables) nor trims the two trailing spaces that make a line break; `Cmd+Shift+V` opens the built-in preview, which now renders Mermaid and math as well. CSV and TSV get one colour per column from Rainbow CSV, no wrapping, real tabs, and a save that changes nothing. Each one opens as a table, its columns lined up with a line between them: the padding is drawn on screen and the file is not touched (`Rainbow CSV: Undo Virtual Align` shows the raw text again). Avoid the extension's `Align CSV Columns with whitespaces` and `Shrink CSV table`, which pad or strip cells in the file itself. A project's `.editorconfig` still wins over these settings (the EditorConfig extension is installed), so a project that asks for trimming gets it.

### Sublime Text (Markdown, CSV and TSV)
**What**: A fast text editor, set up here for reading and editing Markdown notes and CSV/TSV data. It is in the Brewfile's editors group (`cask "sublime-text"`, which also puts `subl` on the PATH), and the setup below is linked in by install, update or sync even before its first launch.
**When**: A long Markdown file you want to read comfortably, or a CSV or TSV you want to look through without opening a spreadsheet.
**Key features**:
- Markdown in a centred 88-character column, soft-wrapped (the file keeps its full lines), in larger type with no line numbers; markup symbols and link addresses are faded so the words stand out
- CSV and TSV with one colour per column and a band on the current row; saving never trims, re-indents or otherwise rewrites the data
- A CSV or TSV opens with its table: a second tab, `Table: <file>`, with the columns lined up, so the data can be read without counting separators. The status bar of the file's own tab shows the key that makes the table again
- `Reading`, a softened colour scheme rendered from the active theme, so prose and tables follow `dotfiles theme` (body text reads at 7.5:1 or more against the background, never at full white-on-black)
- `Code`, the same palette at full strength for every other file, so source code follows `dotfiles theme` too, with the tabs and side bar drawn to match. Any colour scheme you pick yourself in Sublime Text (Preferences → Select Color Scheme) takes its place: that choice is stored in your own `Packages/User/Preferences.sublime-settings`, which outranks the generated one
- The font family follows `dotfiles font set`

**Keys**:
| Key | Action |
|-----|--------|
| `Cmd+Shift+M` | Markdown: preview in the browser (MarkdownPreview, rendered locally) |
| `Tab` / `Enter` | Inside a Markdown table: next cell, re-aligning the table / next row (Table Editor) |
| `Cmd+Shift+V` (or `Ctrl+Alt+A`) | CSV/TSV: table view, the columns lined up in a read-only copy in a new tab. The same key as Zed's table view; pressing it again replaces the table with one made from the file as it is now |
| `F5` | CSV/TSV: run a query over the file (Rainbow CSV) |
| hover | CSV/TSV: the column's number and name |

**Setup on a new machine**: nothing to do by hand. The Brewfile installs Sublime Text, and `scripts/sublime-setup.sh` (run by install, update and sync) creates its `Packages` folders when the app is there, so the setup is linked before the first launch, and puts Package Control in place from its GitHub release (version and checksum pinned in the script; a download that does not match is refused and you are told to use Tools → Install Package Control). At the first launch Package Control installs `MarkdownEditing`, `MarkdownPreview`, `rainbow_csv` and `Table Editor`, the list in `.config/sublime-text/Dotfiles/Package Control.sublime-settings`; that takes a minute and needs the network, and Sublime Text may ask for one restart. Add a package to that file and every machine installs it at its next start. Package versions are whatever is current: Package Control has no way to pin one. On a machine where Sublime Text was already open when the setup was linked, restart it once: it reads a newly linked package's preferences only at startup. After that, theme and font changes reach it while it is running. `dotfiles health` warns when Package Control is missing. The one step that may need you: `.csv` and `.tsv` are handed to Sublime Text by `dotfiles default app --set`, which install runs with its macOS defaults, and from macOS 26.4 the system asks you to confirm that change in a dialog. Unanswered, install moves on after 30 seconds and you run the command later; `dotfiles default app` shows what opens them now. `.md` is left with whatever opens it.

**Tips**:
- The table opens by itself when a CSV or TSV is opened, because of `"table_view_on_open": true` in the two files under `.config/sublime-text/User/`; set it to `false` to keep only the key. It does not open for a Goto Anything or single-click preview, or for a file over 5 MB (`table_view_on_open_max_size`). The table is a copy: after editing the file, press the key again for a fresh one.
- The table view leaves the file alone. Rainbow CSV's own Align command pads the cells inside the file and its Shrink trims every cell, so the table view runs Align on a throwaway copy instead.
- Config lives in `.config/sublime-text/`. `User/` holds the settings for Markdown, CSV and TSV, linked into Sublime's `Packages/User` (the one place it reads settings for a syntax). `Dotfiles/` is linked in as a package: key bindings, the table-view plugin, and two files generated by `dotfiles theme`, `Reading.sublime-color-scheme` and `Preferences.sublime-settings` (edit their templates in `themes/_templates/`, not the files).
- Your own settings from Sublime's Settings window (`Packages/User/Preferences.sublime-settings`) are not tracked and win over the package's. Code files keep the colour scheme chosen there.

---

## 3. File Navigation & Search

### Zoxide (smart directory jumper)
**What**: Directory jumper that learns from your habits. It sits beside `cd` rather than replacing it: `zoxide init zsh` runs without `--cmd cd`, so `cd` stays the plain builtin (with `AUTO_CD`, a bare directory name is enough) and every `cd` you do teaches zoxide.
**When**: Jumping to a directory you have visited before, from anywhere. Type part of the name and it finds the best match.
**Usage**:
```bash
z projects      # Jumps to most-visited directory matching "projects"
z ror api       # Jumps to best match for "ror" + "api"
zi              # Interactive picker with fzf
cdi             # Same as zi
cdd ~/exact/path  # builtin cd, bypassing any alias
```
**Tips**: The more you use it, the smarter it gets. It tracks frequency and recency.

### fzf (Fuzzy Finder)
**What**: General-purpose fuzzy finder for files, history, processes — anything.
**When**: Whenever you need to search/filter interactively.
**Usage**:
```bash
Ctrl+R          # Search shell history — atuin, not fzf (its DB-backed search is bound last and wins)
Ctrl+T          # Find files in current directory
Alt+C           # cd into subdirectory
Tab             # Any completion menu opens as an fzf picker (fzf-tab)
vim $(fzf)      # Open a file found by fzf
glog            # Git log with fzf preview
vif             # Fuzzy-find and open file in editor
cdf             # Fuzzy-find and cd to project directory
```
**Tips**: fzf colors are themed — they change when you run `dotfiles theme`.

### Ripgrep (`grep` replacement)
**What**: Line-oriented search tool that's 10-100x faster than grep.
**When**: Searching for text in files. Respects `.gitignore` by default.
**Usage**:
```bash
grep "def create"         # Actually runs ripgrep
grep -i "todo" -t ruby    # Case-insensitive, Ruby files only
grepp "pattern"           # Original grep if you need it
psg ruby                  # Search running processes
```
**Tips**: Use `-t` for file type filters: `grep "class" -t py` searches only Python files.

### fd (`find` replacement)
**What**: Simple, fast alternative to `find`.
**When**: Finding files by name or pattern.
**Usage**:
```bash
find user          # Finds all files matching "user"
find -e rb model   # Find .rb files matching "model"
find -H            # Include hidden files
findd              # Original find if you need it
```

### bat (`cat` replacement)
**What**: `cat` with syntax highlighting, line numbers, and git integration.
**When**: Viewing file contents. Also used as the `$PAGER`.
**Usage**:
```bash
cat app/models/user.rb   # Syntax-highlighted output
cat -l ruby file.txt     # Force Ruby highlighting
catt file.txt            # Original cat
```
**Tips**: bat is also used by fzf for preview windows — that's why previews are syntax-highlighted.

### csvlens (CSV and TSV viewer)
**What**: A pager for tabular data: columns lined up, the header row pinned, sideways scrolling. It only reads; nothing in it can change the file.
**When**: Looking through a `.csv` or `.tsv` without leaving the terminal, or at the end of a pipe.
**Usage**:
```bash
csvlens data.csv             # comma-separated
csvlens -t data.tsv          # tab-separated (-d auto guesses the delimiter)
psql -c '...' --csv | csvlens
```
**Hint**: you do not have to remember the command. `cat data.csv` (or `.tsv`) in a terminal first prints a dim line, `table view: csvlens data.csv`, and then shows the file as usual. Piped or redirected, `cat` prints nothing extra.
**Keys**: arrows or `hjkl` scroll, `/regex` finds, `&regex` keeps matching rows, `*regex` keeps matching columns, `Tab` switches between row, column and cell selection, `J` sorts by the selected column, `y` copies the row or cell, `-S` toggles wrapping, `?` lists the rest, `q` quits.

### glow (Markdown reader)
**What**: Renders Markdown in the terminal: headings, lists, tables and code blocks drawn, not shown as markup. A reader only. Its colours come from the active theme (`dotfiles theme` renders a style from the palette and writes glow's config to point at it), and it wraps at 88 columns, the width the editors use.
**When**: Reading a README or a note where it sits. `cat` (bat) shows the source; this shows the document.
**Usage**:
```bash
glow notes.md                # rendered, straight to the terminal
glow -p notes.md             # the same through the pager
glow -w 0 notes.md           # no wrapping for this run (the default is 88 columns)
glow                         # browse the Markdown files under this folder
```

### eza (`ls` replacement)
**What**: Modern `ls` with icons, colors, git status, and tree view.
**When**: Listing files. Always active as your `ls`.
**Usage**:
```bash
ls                # eza with icons + grouped directories first
ll                # Long listing with git status
la                # Long listing including hidden files
tree              # eza tree view with icons
lss               # Original ls
```

### yazi (Terminal File Manager)
**What**: Blazing-fast terminal file manager written in Rust.
**When**: When you need to browse, preview, and manage files visually in the terminal — like a TUI version of Finder.
**Usage**:
```bash
yazi              # Opens file manager in current directory
yazi ~/projects   # Opens in specific directory
```
**Key features**: Image previews, syntax-highlighted file previews, bulk rename, tab support, vim keybindings.
**Tips**: Press `q` to quit and cd to the directory you were browsing (if configured).

### tree
**What**: Directory tree viewer (via eza's tree mode).
**When**: Understanding project structure at a glance.
**Usage**: `tree` or `tree -L 2` (limit depth).

### tldr / tlrc
**What**: Simplified, example-focused man pages.
**When**: You know the command but forgot the flags.
**Usage**:
```bash
help tar          # Shows practical tar examples
help ffmpeg       # Shows common ffmpeg patterns
help git-rebase   # Shows git rebase examples
```
**Tips**: Much more useful than `man` for quick reference. Use `help` (aliased to `tldr`).

---

## 4. Git & Version Control

### Git (with Smart Defaults)
**What**: Version control, configured with opinionated defaults by your dotfiles.
**Auto-configured features**:
| Feature | What it does |
|---------|-------------|
| `push.autoSetupRemote` | `git push` always works — no `-u origin branch` needed |
| `rerere.enabled` | Remembers how you resolved conflicts and auto-applies next time |
| `diff.algorithm histogram` | Better diffs when code blocks move around |
| `branch.sort -committerdate` | `git branch` shows most recently used first |
| `commit.verbose` | Shows the full diff while you write commit messages |
| `merge.tool nvimdiff` | Opens Neovim for 3-way merge conflict resolution |
| `merge.conflictstyle zdiff3` | Shows base + ours + theirs in conflict markers, minus lines both sides share |
| `pull.ff only` | A pull that cannot fast-forward stops; rebase or merge on purpose |
| `fetch.prune` | Fetching drops branches deleted on the remote |
| `rebase.autoStash` | Rebase stashes and restores uncommitted changes itself |
| `gpg.format ssh` | Commit signing through 1Password, switched on per machine in `~/.gitconfig.local` |

**Your git aliases**:
```bash
ga .              # git add
gc                # git commit (verbose)
gca               # git commit all
gco main          # git checkout
gb                # git branch (sorted by recent)
gp                # git push
gl                # git pull
gd                # git diff
gdc               # git diff --cached (staged changes)
gclean            # Delete merged branches
gst               # git status
gcm "message"     # git commit -m
gcane             # git commit --amend --no-edit
gstash / gpop     # git stash / git stash pop
glog              # git log --graph in fzf with a `git show` preview (Ctrl+Y copies the hash)
gwa feature-x     # worktree + branch beside the repo; gwr removes the one you are in
```

### GitHub CLI (`gh`)
**What**: Official GitHub CLI for PRs, issues, repos, Actions.
**When**: Creating PRs, reviewing code, checking CI, managing releases — all from terminal.
**Usage**:
```bash
gh pr create              # Create pull request
gh pr view --web          # Open PR in browser
gh pr checks              # View CI status
gh pr merge               # Merge PR
gh issue create           # Create issue
gh repo clone org/repo    # Clone repository
gh run list               # View GitHub Actions runs
gh run view               # View specific run details
```
**Tips**: `gh` authenticates via browser on first use. Extremely powerful for staying in the terminal.

### lazygit (Git TUI)
**What**: Beautiful terminal UI for git operations.
**When**: Staging files, committing, rebasing, resolving conflicts, cherry-picking — anything beyond simple `git add/commit/push`.
**Usage**: `lg` or `lazygit`
**Key features**:
- Stage by file, hunk, or individual line
- Interactive rebase (squash, reword, reorder, drop)
- Visual branch management
- Cherry-pick across branches
- Stash management
- Themed with Tokyo Night / your current theme

**Tips**: Press `?` in any panel to see available keybindings. Press `x` for context menu.

### gitui (Alternative Git TUI)
**What**: Rust-based git TUI, faster than lazygit on very large repos.
**When**: If lazygit feels slow on a massive repo, or if you prefer gitui's keyboard-driven style.
**Usage**: `gitui`

### delta (Git Diff Viewer)
**What**: Syntax-highlighted, side-by-side git diffs.
**When**: Always active — configured as your git pager. Every `git diff`, `git log -p`, and lazygit diff uses delta.
**Key features**: Line-by-line change highlighting, side-by-side view, syntax highlighting matching your colorscheme.

---

## 5. Terminal Multiplexers

### Zellij (Default Multiplexer)
**What**: Rust-based terminal multiplexer with on-screen hints and built-in layouts.
**When**: Running multiple terminal tasks (server + console + tests), keeping sessions alive, project-specific workspace setups.
**Why Zellij over tmux**: Discoverable keybindings (always-visible status bar), single-file KDL config, Rails/Phoenix/Work layouts ship with this dotfiles repo, ~30-min learning curve vs 2-3 days for tmux.
**Usage**:
```bash
zr                # Rails layout (server + console + editor + tests)
zp                # Phoenix layout
zw                # Work layout
za my-session     # Attach to session
zn my-session     # New named session
zl                # List sessions
zk my-session     # Kill session
zt                # New tab
zc                # Close tab
```
**Key features**: Layout files in `.config/zellij/layouts/`, vim keybindings, floating panes, tab support.

**Tips**: `Ctrl+O` is rebound to session mode (the default pane mode is still on `Ctrl+P`), `Ctrl+G` locks (passthrough to inner app). `Alt+H/L` move focus left/right and cross into the previous/next tab at the edge; `Alt+J/K` move focus down/up within the tab.

---

## 6. Window Management & Desktop

### Aerospace (Tiling Window Manager)
**What**: i3-inspired tiling window manager for macOS. No SIP disabling required.
**When**: Always running. Manages all your windows automatically.
**Key features**:
- Automatic tiling — windows fill available space
- 9 workspaces on number keys, plus overflow workspaces 10-12 reached with `Ctrl+Shift+0` / `Ctrl+Alt+0`
- Vim-style navigation
- App launchers; each app lands on its home workspace via `[[on-window-detected]]` rules

**Keybindings** (the full generated list is in `docs/KEYBINDINGS.md`, or run `dotfiles keys`):
| Key | Action |
|-----|--------|
| `Ctrl+Shift+H/J/K/L` | Navigate windows |
| `Ctrl+Alt+H/J/K/L` | Move windows |
| `Ctrl+Shift+1-9` | Switch workspace |
| `Ctrl+Alt+1-9` | Move window to workspace |
| `Ctrl+Shift+/` / `Ctrl+Shift+,` | Tiles / accordion layout |
| `Ctrl+Shift+F` | Fullscreen that stays on its workspace (use instead of macOS fullscreen) |
| `Ctrl+Shift+-/=` | Resize window |
| `Ctrl+Shift+W` | Warp (workspace 1) |
| `Ctrl+Shift+X` | Firefox (workspace 2) |
| `Ctrl+Shift+C` | Chrome, new window (workspace 8) |
| `Ctrl+Shift+Z` / `Ctrl+Shift+V` | Zed / VS Code (workspace 4) |
| `Ctrl+Shift+O` | Obsidian (workspace 6) |
| `Ctrl+Shift+R` | Re-launch the whole startup session (`restore-session`) |
| `Ctrl+Shift+Space` | Dotfiles menu in a Ghostty window |
| `Ctrl+Shift+;` | Service mode (reload, float, join, volume, cheatsheet) |

**Tips**: Config at `.config/aerospace/aerospace.toml`. Mouse follows focus is enabled. Starts at login. `ws` lists what is open on which workspace, `ws-ids` adds bundle ids for new `aerospace.toml` rules.

### Borders (Window Borders)
**What**: Visual window focus indicator — draws colored borders around the active window.
**When**: Always running alongside Aerospace. Helps you see which window is focused at a glance.
**Tips**: Colors are themed — they change with `dotfiles theme`.

### SketchyBar (Custom Status Bar)
**What**: Highly customizable macOS menu bar replacement.
**When**: Always running. Shows themed status indicators.
**Tips**: Config at `.config/sketchybar/sketchybarrc`. Colors auto-switch with themes.

---

## 7. Database Tools

### PostgreSQL 14
**What**: Your primary relational database. Runs as a Homebrew service.
**When**: Rails/Phoenix development (default database).
**Management**:
```bash
pg-start          # Start PostgreSQL
pg-stop           # Stop PostgreSQL
pg-restart        # Restart
devstart          # Start all dev services (includes PG)
devstop           # Stop all dev services
```

### MySQL
**What**: Alternative relational database. Runs as a Homebrew service.
**When**: Projects that require MySQL instead of PostgreSQL.

### Redis
**What**: In-memory key-value store. Used by Sidekiq, Action Cable, caching.
**When**: Rails apps with background jobs, WebSockets, or caching.
**Management**: Started/stopped by `devstart`/`devstop`. Check Sidekiq queues with `sq`.

### pgcli (PostgreSQL CLI)
**What**: PostgreSQL CLI with smart autocompletion and syntax highlighting.
**When**: Running SQL queries against your database. Much better than raw `psql`.
**Usage**:
```bash
pgcli -d myapp_development     # Connect to database
pgcli -d myapp_test            # Connect to test DB
```
**Key features**: Context-aware autocomplete (suggests columns from the table you're querying), syntax highlighting, multi-line queries, favorites (`\f`).
**Tips**: Use `\dt` for tables, `\d tablename` for schema, `\timing` to show query time.

### mycli (MySQL CLI)
**What**: Same as pgcli but for MySQL.
**When**: MySQL projects.
**Usage**: `mycli -d myapp_development`

### litecli (SQLite CLI)
**What**: Same as pgcli but for SQLite.
**When**: Quick SQLite databases, development mode Rails with SQLite.
**Usage**: `litecli db/development.sqlite3`

### lazysql (Database TUI)
**What**: Terminal UI for databases with vim-style navigation.
**When**: Browsing tables, editing rows, exploring schema visually — without leaving the terminal.
**Usage**: `lazysql`
**Tips**: Configure connections in `~/.config/lazysql/config.toml`.

### Beekeeper Studio (GUI)
**What**: Modern SQL IDE with beautiful UI.
**When**: Complex queries, JSON column exploration, data export, ER diagrams. Best for visually exploring data.
**Tips**: Excellent for JSON-heavy columns where terminal tools fall short.

### Postico (PostgreSQL GUI)
**What**: Native macOS PostgreSQL client. Clean, fast, focused.
**When**: Quick PostgreSQL browsing when you want a native Mac app feel.

### Redis Insight (GUI)
**What**: Official Redis GUI for monitoring and debugging.
**When**: Debugging cache issues, monitoring Sidekiq queues visually, inspecting Redis keys.

---

## 8. Containers & DevOps

### Docker & Docker Desktop
**What**: Container runtime for isolated environments.
**When**: Running services in containers, testing production-like setups, CI debugging.
**Aliases**:
```bash
dc                # docker-compose
dcu               # docker-compose up
dcu -d            # docker-compose up (detached)
dcd               # docker-compose down
dcr web bash      # docker-compose run --rm web bash
dcl               # docker-compose logs -f
docker-nuke       # docker system prune -a --volumes: removes every unused image, container and volume
```

### lazydocker (Docker TUI)
**What**: Terminal UI for Docker — see all containers, logs, stats in one view.
**When**: Monitoring running containers, viewing logs, restarting services.
**Usage**: `lzd` or `lazydocker`
**Key features**: Real-time resource usage, log streaming, container restart/remove, image management.
**Tips**: Much faster than Docker Desktop for quick checks. Press `?` for help.

---

## 9. Cloud & Deployment

### Fly.io CLI (`flyctl`)
**What**: Deploy and manage apps on Fly.io.
**When**: Deploying Rails/Phoenix apps to Fly.io.
**Usage**: `fly deploy`, `fly status`, `fly logs`, `fly ssh console`

### Heroku CLI
**What**: Manage Heroku apps from terminal.
**When**: Heroku-hosted projects.
**Aliases**:
```bash
h                 # heroku
hl                # heroku logs --tail
hc                # heroku run rails console
hm                # heroku run rake db:migrate
```

### Render CLI
**What**: Manage Render deployments.
**When**: Projects deployed on Render.

### Cloudflare Tunnel (`cloudflared`)
**What**: Expose local services to the internet securely via Cloudflare.
**When**: Sharing a local dev server, testing webhooks, demoing to clients.
**Usage**: `cloudflared tunnel --url http://localhost:3000`

### Supabase CLI
**What**: Manage Supabase projects (Postgres + Auth + Storage + Realtime).
**When**: Projects using Supabase as backend.
**Usage**: `supabase start`, `supabase db push`, `supabase functions deploy`

---

## 10. API & HTTP Tools

### Bruno (API Client)
**What**: Git-friendly Postman alternative. Stores collections as `.bru` files.
**When**: Testing APIs, documenting endpoints, sharing API collections with your team via git.
**Key features**:
- Offline-first — no account required
- Collections stored as plain text in your project repo
- Environment variables, scripting, assertions
- Import Postman collections

**Tips**: Create an `api-collections/` folder in your Rails project. Commit `.bru` files alongside code.

### HTTPie
**What**: Ergonomic HTTP client with intuitive syntax.
**When**: Quick API testing from the terminal — more readable than curl.
**Usage**:
```bash
http GET localhost:3000/api/users                     # GET request
http POST localhost:3000/api/users name=John email=j@x.com  # POST with JSON
http PUT localhost:3000/api/users/1 name=Jane         # PUT
http DELETE localhost:3000/api/users/1                 # DELETE
http -a user:pass GET localhost:3000/api/admin         # Basic auth
http localhost:3000/api/users Authorization:"Bearer token123"  # Bearer token
```
**Tips**: HTTPie auto-detects JSON. Key=value becomes JSON body. Key==value becomes query parameter.

### Requestly
**What**: HTTP interceptor and API debugging proxy.
**When**: Debugging API calls, mocking responses, testing error scenarios, redirect rules.

---

## 11. Language & Runtime Management

### Mise (Polyglot Version Manager)
**What**: One tool to manage Ruby, Node, Python, Elixir, Go, Rust versions. Replaces asdf/rbenv/nvm/pyenv.
**When**: Always active. Automatically switches versions per project via `.tool-versions` or `.mise.toml`.
**Usage**:
```bash
mise install ruby@3.3    # Install Ruby 3.3
mise use ruby@3.3        # Set in current project
mise ls                  # List installed versions
mise outdated            # Check for updates
mise upgrade             # Upgrade all tools
```
**Config**: `~/.config/mise/config.toml` sets global defaults (all "latest").
**Tips**: Mise is activated in your `.zshrc`. It's faster than asdf (no shims). `delgems <ruby-version>` wipes every gem under mise's install of that Ruby (asks you to type `yes` first); `killspring` kills stray Rails Spring processes.

### Direnv
**What**: Automatically loads/unloads environment variables when you enter/leave a directory.
**When**: Projects that need specific env vars (API keys, database URLs, feature flags).
**Usage**: Create `.envrc` in your project:
```bash
export DATABASE_URL=postgres://localhost/myapp_dev
export REDIS_URL=redis://localhost:6379
export SECRET_KEY_BASE=abc123
```
Then `direnv allow` to trust it. Variables auto-load when you `cd` into the project.
**Tips**: Never commit `.envrc` — add it to `.gitignore`.

### uv (Python Package Manager)
**What**: Blazing-fast Python package installer written in Rust (10-100x faster than pip).
**When**: Python projects, installing Python packages.
**Usage**: `uv pip install pandas`, `uv pip sync requirements.txt`
**Aliases**: `venv` activates `./venv`, `pyserve` serves the current directory with `python3 -m http.server`.

---

## 12. Rails Development

Your Rails workflow is powered by 70+ aliases and functions in `.zshrc-dhh-additions`.

### Core Commands
```bash
r                 # bin/rails (use this, not 'rails')
rs                # rails server
rc                # rails console
rgen scaffold User name:string email:string  # generate
```

### Database
```bash
rdm               # db:migrate
rdr               # db:rollback
rds               # db:seed
rdt               # db:test:prepare
rdb               # rails db (general)
dbreset           # drop + create + migrate + seed
psql-dev          # Quick psql access to dev DB
dbconsole         # rails dbconsole
```

### Testing (auto-detects RSpec vs Minitest)
```bash
rt                # Run tests (current file or all)
rta               # Run all tests
rtf               # Run functional/controller tests
rtu               # Run unit/model tests
```

### Code Quality
```bash
cop               # rubocop -a (auto-correct safe)
copall            # rubocop -A (auto-correct aggressive)
brake             # brakeman security scan
bestpractices     # rails_best_practices
```

### Environment
```bash
dev               # RAILS_ENV=development
railstest         # RAILS_ENV=test
prod              # RAILS_ENV=production
railsenv          # Show current environment
```

### Credentials
```bash
creds             # Edit credentials
creds-prod        # Edit production credentials
```

### Services
```bash
devstart          # Start Redis + PostgreSQL + Mailcatcher
devstop           # Stop all services
sq                # Sidekiq queue status (default, mailers, scheduled, retries, dead)
```

### Professional Setup (for new Rails projects)
```bash
rails-setup-rubocop       # Install RuboCop with Airbnb style
rails-setup-lefthook      # Install git hooks
rails-setup-simplecov     # Install test coverage
rails-setup-ci            # Install GitHub Actions workflow
rails-setup-gems          # Show recommended gems
rails-setup-all           # Run all setup steps
```

### New Project
```bash
railsnew myapp            # Creates Rails app with your defaults
cdroot                    # Jump to Rails root from anywhere in project
serve production          # Start server with specific environment
rails_tree                # eza --tree without tmp, vendors, node_modules
```

---

## 13. Elixir & Phoenix Development

50+ aliases and functions in `.zshrc-elixir-additions`.

### Phoenix
```bash
phs               # Phoenix server
phe               # iex -S mix (Elixir console)
phep              # iex -S mix phx.server (console + server)
phr               # Phoenix routes
```

### Mix & Dependencies
```bash
m                 # mix
mc                # mix compile
phi               # mix deps.get
phu               # mix deps.update --all
```

### Ecto (Database)
```bash
phdm              # mix ecto.migrate
phdr              # mix ecto.rollback
phds              # mix ecto.setup
phdreset          # mix ecto.reset
phdcreate         # mix ecto.create
phdseed           # mix run priv/repo/seeds.exs
```

### Testing
```bash
pht               # mix test
phta              # mix test (all)
phtf              # mix test --failed
phts              # mix test --stale
phtc              # mix test --cover
phtw              # mix test --watch
```

### Code Quality
```bash
phf               # mix format
phcredo           # mix credo
phcredos          # mix credo --strict
phdialyzer        # mix dialyzer
phcheck           # Run all quality checks
```

### Generators
```bash
phg.live User users name:string   # mix phx.gen.live
phg.auth                          # mix phx.gen.auth
phg.context                       # mix phx.gen.context
phg.schema                        # mix phx.gen.schema
phg.html                          # mix phx.gen.html
phg.json                          # mix phx.gen.json
phg.channel                       # mix phx.gen.channel
```

### Development Services
```bash
elixir-devstart   # Start PostgreSQL + Redis
elixir-devstop    # Stop services
elixir-doctor     # Phoenix health check
phoenixnew myapp  # Create new Phoenix app
pxroot            # Jump to the project root (nearest mix.exs), like cdroot for Rails
```

---

## 14. Log Viewing & Analysis

### logtail (tail -f)
**When**: Quick, simple log following during development.
**Usage**: `logtail` (equivalent to `tail -f log/development.log`)

### logspin (tailspin)
**What**: Auto-highlighting log tailing — dates, UUIDs, IPs, URLs, JSON light up in distinct colors.
**When**: Following logs when you need visual clarity. Makes patterns jump out.
**Usage**: `logspin`
**Tips**: Much more readable than raw `tail -f`. Try it once and you won't go back.

### logview (lnav)
**What**: Advanced log file navigator with SQL querying.
**When**: Investigating errors, analyzing log patterns, jumping between error occurrences.
**Usage**: `logview`
**Key features**:
- Auto-detects Rails log format
- Press `e` to jump to next error
- Press `/` to search
- Press `;` to open SQL prompt and query logs like a database:
  ```sql
  ;SELECT log_line, log_time FROM logfile WHERE log_level = 'ERROR'
  ```
- Color-codes severity levels

**Tips**: `lnav` can also open multiple log files simultaneously. Use `lnav log/*.log` for everything.

### logclear
**When**: Logs getting too large during development.
**Usage**: `logclear` (truncates all files in `log/`)

---

## 15. Media & Documents

### ffmpeg / ffmpeg-full
**What**: Swiss army knife for audio/video processing.
**When**: Converting video formats, extracting audio, resizing, compressing, creating GIFs.
**Usage**:
```bash
ffmpeg -i input.mov output.mp4                        # Convert format
ffmpeg -i input.mp4 -vf scale=1280:-1 output.mp4      # Resize
ffmpeg -i input.mp4 -ss 00:01:00 -t 00:00:30 clip.mp4 # Extract clip
ffmpeg -i video.mp4 -vn audio.mp3                      # Extract audio
```

### yt-dlp
**What**: Download videos from YouTube and 1000+ other sites.
**When**: Saving videos for offline viewing, extracting audio from talks/tutorials.
**Usage**:
```bash
yt-dlp "https://youtube.com/watch?v=..."              # Download best quality
yt-dlp -x --audio-format mp3 "URL"                    # Extract audio as MP3
yt-dlp -f "best[height<=720]" "URL"                   # Max 720p
yt-dlp --list-formats "URL"                            # See available formats
```

### Pandoc
**What**: Universal document converter (Markdown, HTML, PDF, DOCX, LaTeX, etc.).
**When**: Converting documentation between formats.
**Usage**:
```bash
pandoc README.md -o README.pdf                         # Markdown to PDF
pandoc README.md -o README.docx                        # Markdown to Word
pandoc input.html -o output.md                         # HTML to Markdown
```

### unar
**What**: Multi-format archive extractor (zip, rar, 7z, tar, gz, bz2, etc.).
**When**: Extracting any archive format with one command.
**Usage**: `unar archive.zip`, `unar file.rar`, `unar package.7z`

### Gifski / GIPHY CAPTURE
**What**: Gifski converts video to high-quality GIFs. GIPHY CAPTURE records screen to GIF.
**When**: Creating GIFs for PRs, documentation, bug reports, demos.

### VLC
**What**: Universal media player.
**When**: Playing any audio/video format.

### qBittorrent (`homebrew-tap/`)
**What**: BitTorrent client with built-in search plugins.
**When**: Downloading torrents, searching from inside the app.
**Note**: Homebrew disabled its cask on 2026-09-01 (not notarized, fails Gatekeeper), so it lives in the repo's `homebrew-tap/` and `dotfiles update` keeps it current. After an update macOS may ask for System Settings → Privacy & Security → Open Anyway.

---

## 16. macOS Productivity

### Raycast (Launcher)
**What**: Spotlight replacement with extensions, clipboard history, snippets, window management.
**When**: Launching apps, quick calculations, clipboard history, emoji picker, snippets.
**Tips**: Extensive extension ecosystem. Search "Raycast Store" for integrations.

### TextSniper (OCR)
**What**: Extract text from any screen region via OCR.
**When**: Copying text from images, screenshots, videos, or non-selectable UI elements.
**Usage**: Trigger with your configured hotkey, drag to select region, text copies to clipboard.

### Hidden Bar
**What**: Hide menu bar icons you don't need to see constantly.
**When**: Always running. Keeps your menu bar clean.

### iStat Menus
**What**: System monitoring in the menu bar — CPU, memory, disk, network, temperature.
**When**: Always running. Glance at system health anytime.
**Install**: not installed by the Brewfile at the moment. Version 7 is a paid App Store listing and the old version's listing is gone, so its Brewfile line is commented out; buy it in the App Store, then remove the `# ` in front of that line.

### Menu Bar Calendar
**What**: Quick calendar access from the menu bar.

### Bandwidth+
**What**: Network speed monitor in the menu bar.
**When**: Monitoring upload/download speeds in real-time.

### LocalSend
**What**: Cross-platform AirDrop alternative.
**When**: Sending files between macOS, Windows, Linux, Android, iOS on the same network.

### LanguageTool
**What**: Grammar and style checker.
**When**: Writing documentation, emails, or any prose.

---

## 17. Communication

| App | When to Use |
|-----|-------------|
| **Slack** | Work team communication |
| **Discord** | Developer communities, open source |
| **Telegram** | Personal messaging, developer groups |
| **WhatsApp** | Personal/family messaging |
| **Signal** | Privacy-focused messaging |
| **Zoom** | Video meetings |

### Terminal messaging (steipete tools)
```bash
imsg "Hey!" +1234567890   # Send iMessage from terminal
wacli                      # WhatsApp CLI
```

---

## 18. Security & Privacy

### 1Password + CLI
**What**: Password manager with CLI integration and SSH agent.
**When**: Always. Stores passwords, SSH keys, API tokens, secure notes.
**CLI usage**:
```bash
op item get "GitHub Token" --fields password   # Get a secret
op read "op://vault/item/field"                # Read secret in scripts
```
**Tips**: 1Password SSH agent can serve your SSH keys — no files on disk.

### ProtonMail / ProtonVPN / Proton Pass
**What**: Encrypted email, VPN, and password manager from Proton.
**When**: ProtonMail for privacy-focused email. ProtonVPN when on untrusted networks. Proton Pass as secondary password manager.

### 2FAS
**What**: Two-factor authentication app.
**When**: TOTP codes for services that support 2FA.

### Dashlane
**What**: Another password manager.
**When**: Secondary/work password management.

### Okta Verify
**What**: SSO authentication for work.
**When**: Work single sign-on.

### Tailscale
**What**: Zero-config mesh VPN.
**When**: Accessing home/work machines remotely, connecting personal devices securely.

---

## 19. AI & Assistant Tools

The shell-native AI stack is layered: **`llm`** is the daily-driver client, **`ollama`** is the local runtime that backs it, **`llama.cpp`** is the inference engine inside Ollama. See README's "🤖 AI-Augmented Shell" for the full picture.

### llm (Simon Willison) — daily-driver pipe
**What**: Pipe stdin through any LLM (local or hosted), get text back. Plugin-based.
**When**: Quick LLM queries from the shell (`cat err.log | llm "explain"`), commit messages from diffs, code reviews, format conversions.
**Default model**: `ollama/qwen3.6-35b-a3b:iq4xs` running locally via Ollama (set with `llm models default`).
**Common flags**: `-m <model>` switch model, `-s "..."` system prompt, `-c` continue last conversation, `-t <name>` use saved template.
**Usage**:
```bash
cat error.log | llm "what does this mean?"
git diff --staged | llm -s "write a conventional-commit message"
llm -m gpt-4o "complex question"          # switch to OpenAI per call
llm -c "and now in Python"                # continue prior conversation
llm logs                                   # browse history
```
**Plugins**: `llm install llm-ollama` (already wired by install.sh), optional: `llm install llm-anthropic llm-gemini`.
**Why not `mods`**: Charm sunset that project on 2026-03-09 with an unfixed Ollama streaming-loop bug. `llm` is actively maintained and works cleanly.

### ollama — local LLM runtime
**What**: Wraps llama.cpp in an HTTP API at `localhost:11434`. Manages model downloads + GPU acceleration on Apple Silicon.
**When**: Offline / private workflows, sensitive code/logs, cheap experimentation.
**Usage**:
```bash
dotfiles agent model  # download (~18 GB) and rebuild once
ollama list                        # what's on disk
ollama run qwen3.6-35b-a3b:iq4xs "..."  # direct (rarely needed; prefer `llm`)
```
**Local model**: `qwen3.6-35b-a3b:iq4xs` is the single local model. See `docs/AI_TOOLS.md` for which tool uses what.

### gh copilot — GitHub Copilot CLI
**What**: Built into `gh ≥ 2.49`. Suggests + explains shell commands.
**When**: "What's the syntax for X?" / "What does this command do?"
**Aliased as**: `ghcs` (suggest), `ghce` (explain).
**Usage**:
```bash
ghcs "find files larger than 100MB modified in last week"
ghce "git rebase --interactive HEAD~5"
```
**Setup**: needs an active Copilot subscription. First run prompts for auth.

### explain-last — instant context
**What**: Custom function in `.zshrc-terminal-enhancements`. Pipes your last shell command through `llm`.
**When**: You ran something complex (regex, pipeline) and want a plain-English breakdown.
**Usage**: just type `explain-last` after the command you want explained.

### Claude Code (`claude-code` cask + VS Code extension)
**What**: Anthropic's coding agent — can read, edit, and run code in your repo.
**When**: Multi-file refactors, debugging hard issues, architecture decisions, anything bigger than a one-shot query.

### Codex (`codex` cask)
**What**: OpenAI's coding agent that runs in your terminal.
**When**: A second opinion from a different model on a change or a bug.

### Perplexity (Mac App Store)
**What**: AI-powered search engine.
**When**: Research questions that need sourced/cited answers.

---

## 20. Browsers

### Firefox
**What**: Independent browser (Gecko engine, not Chromium).
**When**: Primary browsing, privacy-focused. Excellent developer tools.
**Extensions installed**: 1Password for Safari (for Safari), Noir (dark mode), DuckDuckGo.

### Zen Browser
**What**: Firefox-based browser with Arc-like UI.
**When**: If you prefer a more modern, sidebar-based browser experience.

### DuckDuckGo
**What**: Privacy-focused browser with built-in tracker blocking.
**Install**: Homebrew cask `duckduckgo`, the direct-download build that updates itself. Not the Mac App Store copy, which is a different build with its own limitations.

### Helium
**What**: Chromium-based browser from helium.computer.
**Install**: Homebrew cask `helium-browser`. The cask named `helium` is an unrelated, discontinued app.

### Aside
**What**: Browser with a built-in AI assistant, from aside.com.
**Install**: Homebrew cask `aside`.

### Ardia
**What**: Chromium-based browser with a vertical tab sidebar, from ardia.dev.
**Install**: Homebrew cask `ardia`. A copy installed from the website can be handed to Homebrew without reinstalling it: `brew install --cask --adopt ardia`.

---

## 21. Niche CLI Utilities

These are specialized tools you might forget about:

| Tool | What It Does | When to Use |
|------|-------------|-------------|
| `memo` | Read/write Apple Notes from terminal | Quick notes without opening Notes.app |
| `notesmd-cli` | Manage Obsidian vaults from terminal (the community CLI, formerly `obsidian-cli`) | Batch operations on notes |
| `peekaboo` | Screenshots + AI vision analysis | Analyzing UI screenshots |
| `summarize` | Summarize any URL | Quick article summaries |
| `sag` | ElevenLabs text-to-speech | Generate speech from text |
| `songsee` | Audio visualization | Visualize audio files |
| `gifgrep` | Search through GIFs | Finding specific GIFs |
| `goplaces` | Google Places API | Location lookups |
| `remindctl` | Apple Reminders from terminal | Quick reminders without opening app |
| `shellcheck` | Bash script linter | Lint your shell scripts before committing |
| `actionlint` | GitHub Actions workflow checker | Before pushing a change to `.github/workflows/` |
| `zizmor` | GitHub Actions security audit | Same moment: injection, over-broad permissions, unpinned actions |
| `updatebrew` | `brew update && brew upgrade && brew cleanup` | Manual Homebrew refresh outside `dotfiles update` |
| `criterion` | Benchmarking library | Performance testing |
| `poppler` | PDF rendering library | Used by other tools for PDF support |

---

## Quick Discovery Commands

When you forget what's available:

```bash
alias-list            # Overview of all alias categories
alias-search git      # Search for git-related aliases
alias-rails           # Show all Rails aliases
alias-phoenix         # Show all Phoenix aliases
alias-git             # Show git aliases

dotfiles health       # Verify all tools are installed
dotfiles doctor       # Auto-fix common issues

help <command>        # tldr examples for any command
```

---

*This guide covers 325+ packages across your dotfiles. Run `dotfiles health` to verify everything is installed. Run `dotfiles update` to keep everything current.*
