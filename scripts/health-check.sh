#!/usr/bin/env bash

# ============================================
# DOTFILES HEALTH CHECK SCRIPT
# ============================================
# Verifies that all tools are installed and configured correctly
# Usage: bash scripts/health-check.sh
# ============================================

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$DOTFILES_DIR/scripts/_helpers.sh"

# Counters
PASSED=0
FAILED=0
WARNINGS=0

# Helper functions
print_header() {
    echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"
}

check_command() {
    local cmd="$1"
    local name="$2"
    local required="${3:-true}"

    if command -v "$cmd" &> /dev/null; then
        local version
        version=$($cmd --version 2>&1 | head -n 1)
        echo -e "${GREEN}✓${NC} $name: ${GREEN}installed${NC} ($version)"
        PASSED=$((PASSED + 1))
        return 0
    else
        if [[ "$required" == "true" ]]; then
            echo -e "${RED}✗${NC} $name: ${RED}NOT FOUND${NC}"
            FAILED=$((FAILED + 1))
        else
            echo -e "${YELLOW}⚠${NC} $name: ${YELLOW}not installed (optional)${NC}"
            WARNINGS=$((WARNINGS + 1))
        fi
        return 1
    fi
}

check_file() {
    local file="$1"
    local name="$2"
    local type="${3:-file}"  # file, link, or dir
    local expected_target="${4:-}"  # optional: expected symlink target

    if [[ "$type" == "link" ]]; then
        if [ -L "$file" ]; then
            local target
            target=$(readlink "$file")
            if [[ -n "$expected_target" && "$target" != "$expected_target" ]]; then
                echo -e "${RED}✗${NC} $name: ${RED}wrong target${NC} → $target (expected $expected_target)"
                FAILED=$((FAILED + 1))
                return 1
            fi
            echo -e "${GREEN}✓${NC} $name: ${GREEN}linked${NC} → $target"
            PASSED=$((PASSED + 1))
            return 0
        else
            echo -e "${RED}✗${NC} $name: ${RED}not a symlink${NC}"
            FAILED=$((FAILED + 1))
            return 1
        fi
    elif [[ "$type" == "dir" ]]; then
        if [ -d "$file" ]; then
            echo -e "${GREEN}✓${NC} $name: ${GREEN}exists${NC}"
            PASSED=$((PASSED + 1))
            return 0
        else
            echo -e "${RED}✗${NC} $name: ${RED}not found${NC}"
            FAILED=$((FAILED + 1))
            return 1
        fi
    else
        if [ -f "$file" ]; then
            echo -e "${GREEN}✓${NC} $name: ${GREEN}exists${NC}"
            PASSED=$((PASSED + 1))
            return 0
        else
            echo -e "${RED}✗${NC} $name: ${RED}not found${NC}"
            FAILED=$((FAILED + 1))
            return 1
        fi
    fi
}

check_mise_tool() {
    local tool="$1"
    local name="$2"

    if mise list "$tool" 2>/dev/null | grep -q "$tool"; then
        local version
        version=$(mise current "$tool" 2>/dev/null)
        echo -e "${GREEN}✓${NC} $name: ${GREEN}installed${NC} (${version})"
        PASSED=$((PASSED + 1))
        return 0
    else
        echo -e "${RED}✗${NC} $name: ${RED}not installed${NC}"
        FAILED=$((FAILED + 1))
        return 1
    fi
}

check_brew_package() {
    local package="$1"
    local name="$2"

    # Match against the full installed list (formulae + casks) rather than
    # `brew list <name>`, which fails for tapped casks like
    # nikitabobko/tap/aerospace even when they're installed — the cask
    # appears in `brew list --cask` output as its short token but can't be
    # queried by that token directly. Compare the last path segment so
    # "nikitabobko/tap/aerospace" and "aerospace" both match.
    local token="${package##*/}"
    if brew list --formula 2>/dev/null | grep -qx "$token" \
        || brew list --cask 2>/dev/null | grep -qx "$token"; then
        local version
        version=$(brew list --versions "$token" 2>/dev/null | awk '{print $2}')
        if [[ -n "$version" ]]; then
            echo -e "${GREEN}✓${NC} $name: ${GREEN}installed${NC} (${version})"
        else
            echo -e "${GREEN}✓${NC} $name: ${GREEN}installed${NC}"
        fi
        PASSED=$((PASSED + 1))
        return 0
    else
        echo -e "${RED}✗${NC} $name: ${RED}not installed${NC}"
        FAILED=$((FAILED + 1))
        return 1
    fi
}

# ============================================
# START HEALTH CHECK
# ============================================

echo ""
echo ""
echo "  AJ's Dotfiles Health Check"
echo "  =========================================="

# ============================================
# 1. CORE TOOLS
# ============================================
print_header "1. Core Tools"

check_command brew "Homebrew"
check_command git "Git"
check_command zsh "Zsh"
check_command mise "mise"
check_command starship "Starship"

# ============================================
# 2. TERMINAL & MULTIPLEXERS
# ============================================
print_header "2. Terminal & Multiplexers"

check_command zellij "Zellij" false
check_brew_package ghostty "Ghostty"

# ============================================
# 3. WINDOW MANAGEMENT
# ============================================
print_header "3. Window Management"

check_brew_package aerospace "Aerospace"
check_file ~/.config/aerospace/aerospace.toml "Aerospace config"

# Check if Aerospace is running. pgrep -x is case-sensitive and the process
# is named AeroSpace, with a capital S.
if pgrep -x "AeroSpace" > /dev/null; then
    echo -e "${GREEN}✓${NC} Aerospace: ${GREEN}running${NC}"
    PASSED=$((PASSED + 1))
    # After an upgrade the app keeps running the old build until it is quit
    # and opened again (see aerospace_stale_app in _helpers.sh).
    if aerospace_builds=$(aerospace_stale_app); then
        { read -r aerospace_running; read -r aerospace_installed; } <<< "$aerospace_builds"
        echo -e "${YELLOW}⚠${NC} Aerospace: ${YELLOW}$aerospace_running running, $aerospace_installed installed${NC} (quit AeroSpace from its menu-bar icon and open it again)"
        WARNINGS=$((WARNINGS + 1))
    fi
else
    echo -e "${YELLOW}⚠${NC} Aerospace: ${YELLOW}not running${NC}"
    WARNINGS=$((WARNINGS + 1))
fi

# The four-finger swipe through workspaces (scripts/aerospace-swipe.sh).
# Nothing to say without AeroSpace: the line above covers that.
read -r swipe_state swipe_have swipe_pinned <<< "$(bash "$DOTFILES_DIR/scripts/aerospace-swipe.sh" status 2>/dev/null || true)"
case "$swipe_state" in
    running)
        echo -e "${GREEN}✓${NC} AeroSpace swipe: ${GREEN}running${NC} ($swipe_have)"
        PASSED=$((PASSED + 1)) ;;
    off)
        echo -e "${GREEN}✓${NC} AeroSpace swipe: off (dotfiles toggle aerospace-swipe on)"
        PASSED=$((PASSED + 1)) ;;
    waiting)
        echo -e "${YELLOW}⚠${NC} AeroSpace swipe: ${YELLOW}waiting for Accessibility${NC} (System Settings > Privacy & Security > Accessibility: allow AerospaceSwipe)"
        WARNINGS=$((WARNINGS + 1)) ;;
    stopped)
        echo -e "${YELLOW}⚠${NC} AeroSpace swipe: ${YELLOW}installed, not running${NC} (dotfiles restart aerospace-swipe; log: ~/.local/state/dotfiles/aerospace-swipe.log)"
        WARNINGS=$((WARNINGS + 1)) ;;
    stale)
        echo -e "${YELLOW}⚠${NC} AeroSpace swipe: ${YELLOW}build $swipe_have, pinned $swipe_pinned${NC} (dotfiles sync rebuilds it)"
        WARNINGS=$((WARNINGS + 1)) ;;
    missing)
        echo -e "${YELLOW}⚠${NC} AeroSpace swipe: ${YELLOW}not installed${NC} (dotfiles sync builds it)"
        WARNINGS=$((WARNINGS + 1)) ;;
esac

# ============================================
# 4. EDITORS
# ============================================
print_header "4. Editors"

check_command nvim "Neovim"
check_command zed "Zed" false

# Check Neovim config
check_file ~/.config/nvim/init.lua "Neovim config"

# Check if lazy.nvim is installed
if [ -d ~/.local/share/nvim/lazy ]; then
    echo -e "${GREEN}✓${NC} Lazy.nvim: ${GREEN}installed${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${YELLOW}⚠${NC} Lazy.nvim: ${YELLOW}not installed (will install on first nvim launch)${NC}"
    WARNINGS=$((WARNINGS + 1))
fi

# The plugins are meant to sit at the commits the tracked lockfile names,
# so every machine has the same ones.
if [ -d ~/.local/share/nvim/lazy ] && [ -f "$DOTFILES_DIR/.config/nvim/lazy-lock.json" ] && command -v jq >/dev/null 2>&1; then
    _nvim_drift=$(bash "$DOTFILES_DIR/scripts/nvim-plugins.sh" drift 2>/dev/null || true)
    if [[ -z "$_nvim_drift" ]]; then
        echo -e "${GREEN}✓${NC} Neovim plugins: ${GREEN}at the commits in lazy-lock.json${NC}"
        PASSED=$((PASSED + 1))
    else
        echo -e "${YELLOW}⚠${NC} Neovim plugins: ${YELLOW}$(grep -c . <<< "$_nvim_drift") not at their locked commit (in Neovim: :Lazy restore; after a :Lazy update, commit lazy-lock.json)${NC}"
        WARNINGS=$((WARNINGS + 1))
    fi
fi

# Zed config links are covered by the managed-symlink sweep in section 5.

# Sublime Text, where it is installed: its links are in the same sweep.
# Package Control is what fetches the packages the setup is written for
# (the list is in .config/sublime-text/Dotfiles/); without it Markdown,
# CSV and TSV open as plain text.
if [[ -d "${SUBLIME_APP:-/Applications/Sublime Text.app}" || -d "$HOME/Applications/Sublime Text.app" ]]; then
    _st_data="$HOME/Library/Application Support/Sublime Text"
    if [[ -f "$_st_data/Installed Packages/Package Control.sublime-package" || -d "$_st_data/Packages/Package Control" ]]; then
        echo -e "${GREEN}✓${NC} Sublime Text Package Control: ${GREEN}installed${NC}"
        PASSED=$((PASSED + 1))
    else
        echo -e "${YELLOW}⚠${NC} Sublime Text Package Control: ${YELLOW}not installed (run: dotfiles sync, or Tools → Install Package Control)${NC}"
        WARNINGS=$((WARNINGS + 1))
    fi
fi

# ============================================
# 5. MANAGED SYMLINKS
# ============================================
print_header "5. Managed Symlinks"

# Sweeps every link in scripts/symlink-map.sh — the same single source
# of truth install/update/sync/doctor use. A file added to the repo but
# never linked on this machine (e.g. a new bin/ script) fails here
# instead of passing silently.
_check_managed_link() {
    check_file "$2" "$3" link "$1"
}
source "$DOTFILES_DIR/scripts/symlink-map.sh"
dotfiles_for_each_link _check_managed_link

# ============================================
# 5b. THEME ASSETS
# ============================================
# `dotfiles theme` renders themes/<name>/colors.toml into
# ~/.local/state/dotfiles/current/theme/ and copies a few files to apps
# that cannot read from there. A theme applied on another machine and
# then synced here leaves those missing, which shows up as an unthemed
# app rather than an error — so check them explicitly.
print_header "5b. Theme Assets"

theme_state="$HOME/.local/state/dotfiles/current"
if [[ -f "$HOME/.dotfiles-theme" ]]; then
    active_theme=$(cat "$HOME/.dotfiles-theme")
    theme_dir="$DOTFILES_DIR/themes/$active_theme"
    if [[ -f "$theme_dir/theme.conf" && -f "$theme_dir/colors.toml" ]]; then
        echo -e "${GREEN}✓${NC} Active theme: ${GREEN}$active_theme${NC}"
        PASSED=$((PASSED + 1))
        if [[ "$(cat "$theme_state/theme.name" 2>/dev/null)" == "$active_theme" ]]; then
            echo -e "${GREEN}✓${NC} Rendered theme matches: $theme_state/theme"
            PASSED=$((PASSED + 1))
        else
            echo -e "${RED}✗${NC} Rendered theme is not '$active_theme' (run: dotfiles theme $active_theme)"
            FAILED=$((FAILED + 1))
        fi
        for tpl in "$DOTFILES_DIR"/themes/_templates/*.tpl; do
            [[ -f "$tpl" ]] || continue
            check_file "$theme_state/theme/$(basename "$tpl" .tpl)" "rendered $(basename "$tpl" .tpl)"
        done
        check_file "$theme_state/theme/background.png" "generated background.png"
        check_file "$DOTFILES_DIR/.config/ghostty/theme.generated" "Ghostty theme.generated"
        check_file "$DOTFILES_DIR/.config/ghostty/font.generated" "Ghostty font.generated"
        check_file "$DOTFILES_DIR/.config/zellij/themes/dotfiles.kdl" "Zellij themes/dotfiles.kdl"
        check_file "$DOTFILES_DIR/.config/sketchybar/colors.sh" "sketchybar colors.sh"
        check_file "$DOTFILES_DIR/.config/borders/colors.sh" "borders colors.sh"
        check_file "$DOTFILES_DIR/.config/sublime-text/Dotfiles/Reading.sublime-color-scheme" "Sublime Text Reading.sublime-color-scheme"
        check_file "$DOTFILES_DIR/.config/sublime-text/Dotfiles/Code.sublime-color-scheme" "Sublime Text Code.sublime-color-scheme"
        check_file "$DOTFILES_DIR/.config/sublime-text/Dotfiles/Preferences.sublime-settings" "Sublime Text Preferences.sublime-settings"
        check_file "$HOME/.zshrc-theme-env" "fzf colours (~/.zshrc-theme-env)"
        command -v eza >/dev/null 2>&1 && check_file "$HOME/.config/eza/theme.yml" "eza colours (~/.config/eza/theme.yml)"
        command -v glow >/dev/null 2>&1 && check_file "$HOME/Library/Preferences/glow/glow.yml" "glow style and width (~/Library/Preferences/glow/glow.yml)"
        for asset in "$theme_dir"/bat/*.tmTheme; do
            [[ -f "$asset" ]] || continue
            check_file "$HOME/.config/bat/themes/$(basename "$asset")" "bat theme $(basename "$asset")"
        done
        for asset in "$theme_dir"/zed/*.json; do
            [[ -f "$asset" ]] || continue
            check_file "$HOME/.config/zed/themes/$(basename "$asset")" "Zed theme $(basename "$asset")"
        done
    else
        echo -e "${RED}✗${NC} Active theme '$active_theme' is missing themes/$active_theme/theme.conf or colors.toml"
        FAILED=$((FAILED + 1))
    fi
else
    echo -e "${YELLOW}⚠${NC} No theme applied yet (run: dotfiles theme <name>)"
    WARNINGS=$((WARNINGS + 1))
fi

# Pending migrations mean a repo change has not been applied on this machine
if bash "$DOTFILES_DIR/bin/dotfiles-migrate" --pending >/dev/null 2>&1; then
    echo -e "${YELLOW}⚠${NC} Pending migrations (run: dotfiles migrate)"
    WARNINGS=$((WARNINGS + 1))
else
    echo -e "${GREEN}✓${NC} Migrations: up to date"
    PASSED=$((PASSED + 1))
fi

# A restart marker left behind means an update or sync was interrupted
# before step 5, or a migration asked and nothing has consumed it yet
if _pending_restarts=$(bash "$DOTFILES_DIR/bin/dotfiles-restart" --list 2>/dev/null); then
    echo -e "${YELLOW}⚠${NC} Pending restarts: $(echo "$_pending_restarts" | tr '\n' ' ')(run: dotfiles restart --pending)"
    WARNINGS=$((WARNINGS + 1))
else
    echo -e "${GREEN}✓${NC} Restarts: nothing pending"
    PASSED=$((PASSED + 1))
fi

# Commits on origin and outdated brew packages, from the cache the login
# notice reads (no network here; `dotfiles update available` refreshes it)
if [[ -f "${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}/update-available" ]]; then
    if _waiting=$(bash "$DOTFILES_DIR/bin/dotfiles-update-available" --cached --short 2>/dev/null); then
        echo -e "${YELLOW}⚠${NC} Updates waiting: $_waiting"
        WARNINGS=$((WARNINGS + 1))
    else
        echo -e "${GREEN}✓${NC} Updates: nothing waiting at the last check"
        PASSED=$((PASSED + 1))
    fi
else
    echo -e "${YELLOW}⚠${NC} Updates: not checked yet (run: dotfiles update available)"
    WARNINGS=$((WARNINGS + 1))
fi

# ============================================
# 6. LANGUAGE RUNTIMES (mise)
# ============================================
print_header "6. Language Runtimes (mise)"

if command -v mise &> /dev/null; then
    check_mise_tool ruby "Ruby"
    check_mise_tool node "Node.js"
    check_mise_tool elixir "Elixir"
    check_mise_tool python "Python"
    check_mise_tool go "Go"
    check_mise_tool rust "Rust"
    check_mise_tool erlang "Erlang/OTP"
    check_mise_tool yarn "Yarn"
    check_mise_tool java "Java"
else
    echo -e "${RED}✗${NC} mise not found, skipping language runtime checks"
    ((FAILED+=9))
fi

# Zig (installed via Homebrew, not mise)
check_command zig "Zig" false

# ============================================
# 6b. PROJECT TOOLCHAIN DRIFT
# ============================================
# Catches the class of bug where a project pins a tool version (in
# .tool-versions / mise.toml / .ruby-version etc.) that isn't actually
# installed, so mise silently falls back to the global version and the
# project runs on the wrong toolchain. Five Ruby projects did exactly
# this for months. Scans project roots under the configured code dirs;
# `mise ls --missing` resolves each dir's config and reports only the
# gaps. Warnings (not failures) — a spare-repo drift shouldn't fail an
# otherwise-healthy machine.
print_header "6b. Project Toolchain Drift"

if command -v mise &> /dev/null; then
    # Where projects live. Override by exporting DOTFILES_CODE_DIRS as a
    # space-separated list before running health.
    code_dirs="${DOTFILES_CODE_DIRS:-$HOME/code $HOME/work/code}"
    drift_found=0
    scanned=0

    for base in $code_dirs; do
        [[ -d "$base" ]] || continue
        # One level deep: each immediate subdir is a project root.
        for proj in "$base"/*/; do
            [[ -d "$proj" ]] || continue
            # Only bother if the project pins something. Test each file
            # individually — `ls a b c` has shell-dependent exit status
            # when some paths are missing, so it's not a reliable
            # "any of these exist" check.
            pinned=false
            for vf in .tool-versions .ruby-version .nvmrc mise.toml .mise.toml; do
                if [[ -f "$proj$vf" ]]; then pinned=true; break; fi
            done
            [[ "$pinned" == true ]] || continue
            scanned=$((scanned + 1))
            missing=$(cd "$proj" && mise ls --missing 2>/dev/null)
            if [[ -n "$missing" ]]; then
                drift_found=1
                echo -e "${YELLOW}⚠${NC} $(basename "$proj"): ${YELLOW}pinned tool not installed${NC}"
                # Indent each missing tool line for readability.
                echo "$missing" | awk '{printf "     %s %s\n", $1, $2}'
                WARNINGS=$((WARNINGS + 1))
            fi
        done
    done

    if [[ "$scanned" -eq 0 ]]; then
        echo -e "${GREEN}✓${NC} No pinned projects found under: $code_dirs"
    elif [[ "$drift_found" -eq 0 ]]; then
        echo -e "${GREEN}✓${NC} All $scanned pinned project(s) resolve to installed versions"
        PASSED=$((PASSED + 1))
    else
        echo -e "     ${YELLOW}Fix: cd into the project and run 'mise install'${NC}"
    fi
else
    echo -e "${YELLOW}⚠${NC} mise not found — skipping toolchain drift scan"
    WARNINGS=$((WARNINGS + 1))
fi

# ============================================
# 7. CLI UTILITIES
# ============================================
print_header "7. CLI Utilities"

check_command rg "ripgrep"
check_command fd "fd"
check_command fzf "fzf"
check_command bat "bat"
# `bat --version` above passes even when bat cannot print a file: a theme
# cache built by another bat version is refused (see bat_cache_stale).
if command -v bat &> /dev/null; then
    if bat --plain /dev/null &> /dev/null; then
        echo -e "${GREEN}✓${NC} bat cache: readable by the installed bat"
        PASSED=$((PASSED + 1))
    elif bat_cache_stale; then
        echo -e "${RED}✗${NC} bat cache: ${RED}built by another bat version${NC}, so bat and the cat alias print an error (run: bat cache --build)"
        FAILED=$((FAILED + 1))
    else
        echo -e "${RED}✗${NC} bat: ${RED}cannot print a file${NC} (see why: bat --plain /dev/null)"
        FAILED=$((FAILED + 1))
    fi
fi
check_command eza "eza"
check_command tree "tree"
check_command lazygit "lazygit"
check_command direnv "direnv"
check_command zoxide "zoxide"
check_command starship "Starship"
check_command atuin "atuin" false
check_command gh "GitHub CLI" false
check_command sketchybar "SketchyBar" false
check_command borders "JankyBorders" false
check_command wezterm "WezTerm" false

# ============================================
# 8. DATABASES
# ============================================
print_header "8. Databases"

check_command psql "PostgreSQL"
check_command mysql "MySQL"
check_command redis-cli "Redis"
check_command litecli "litecli (SQLite)" false

# Check if PostgreSQL is running
if pg_isready &> /dev/null; then
    echo -e "${GREEN}✓${NC} PostgreSQL: ${GREEN}running${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${YELLOW}⚠${NC} PostgreSQL: ${YELLOW}not running${NC}"
    WARNINGS=$((WARNINGS + 1))
fi

# Check if MySQL is running
if mysqladmin ping &> /dev/null 2>&1; then
    echo -e "${GREEN}✓${NC} MySQL: ${GREEN}running${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${YELLOW}⚠${NC} MySQL: ${YELLOW}not running${NC}"
    WARNINGS=$((WARNINGS + 1))
fi

# Check if Redis is running
if redis-cli ping &> /dev/null; then
    echo -e "${GREEN}✓${NC} Redis: ${GREEN}running${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${YELLOW}⚠${NC} Redis: ${YELLOW}not running${NC}"
    WARNINGS=$((WARNINGS + 1))
fi

# ============================================
# 9. FRAMEWORK TOOLS
# ============================================
print_header "9. Framework Tools"

if command -v mise &> /dev/null && mise current ruby &> /dev/null; then
    # Check Ruby tools
    if command -v bundle &> /dev/null; then
        echo -e "${GREEN}✓${NC} Bundler: ${GREEN}installed${NC} ($(bundle --version))"
        PASSED=$((PASSED + 1))
    else
        echo -e "${RED}✗${NC} Bundler: ${RED}not found${NC}"
        FAILED=$((FAILED + 1))
    fi

    # macOS ships a /usr/bin/rails STUB that exists, is executable, and exits
    # 0 while printing "Rails is not currently installed on this system."
    # So neither `command -v rails` nor its exit code can tell you anything —
    # the old check reported "installed" and then printed that very error as
    # the version string. Match the actual version output instead.
    _rails_version=$(rails --version 2>/dev/null | grep -oE '^Rails [0-9]+\.[0-9]+\.[0-9.]+' || true)

    if [[ -n "$_rails_version" ]]; then
        echo -e "${GREEN}✓${NC} Rails: ${GREEN}installed${NC} ($_rails_version)"
        PASSED=$((PASSED + 1))
    elif [[ "$(command -v rails)" == "/usr/bin/rails" ]]; then
        echo -e "${YELLOW}⚠${NC} Rails: ${YELLOW}not installed (only the macOS system stub) — 'gem install rails'${NC}"
        WARNINGS=$((WARNINGS + 1))
    else
        echo -e "${YELLOW}⚠${NC} Rails: ${YELLOW}not installed (optional) — 'gem install rails'${NC}"
        WARNINGS=$((WARNINGS + 1))
    fi
fi

if command -v mise &> /dev/null && mise current elixir &> /dev/null; then
    # Check Elixir tools
    if command -v mix &> /dev/null; then
        echo -e "${GREEN}✓${NC} Mix: ${GREEN}installed${NC} (Elixir $(elixir --version | grep Elixir | awk '{print $2}'))"
        PASSED=$((PASSED + 1))
    else
        echo -e "${RED}✗${NC} Mix: ${RED}not found${NC}"
        FAILED=$((FAILED + 1))
    fi

    if mix phx.new --version &> /dev/null; then
        echo -e "${GREEN}✓${NC} Phoenix: ${GREEN}installed${NC}"
        PASSED=$((PASSED + 1))
    else
        echo -e "${YELLOW}⚠${NC} Phoenix: ${YELLOW}not installed (optional)${NC}"
        WARNINGS=$((WARNINGS + 1))
    fi
fi

# ============================================
# 10. CUSTOM SCRIPTS (~/bin)
# ============================================
print_header "10. Custom Scripts (~/bin)"

# Individual bin/ links are covered by the managed-symlink sweep in
# section 5 (every file in the repo's bin/ is checked, not a hardcoded
# subset that goes stale when scripts are added).

# Check ~/bin is in PATH
if echo "$PATH" | tr ':' '\n' | grep -q "$HOME/bin"; then
    echo -e "${GREEN}✓${NC} ~/bin in PATH: ${GREEN}yes${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${YELLOW}⚠${NC} ~/bin in PATH: ${YELLOW}not found (add to .zshrc)${NC}"
    WARNINGS=$((WARNINGS + 1))
fi

# ============================================
# 11. SHELL INTEGRATION
# ============================================
print_header "11. Shell Integration"

# Check if mise is activated in shell
if grep -q "mise activate" ~/.zshrc; then
    echo -e "${GREEN}✓${NC} mise activation: ${GREEN}configured${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${RED}✗${NC} mise activation: ${RED}not found in .zshrc${NC}"
    FAILED=$((FAILED + 1))
fi

# Check if starship is initialized
if grep -q "starship init" ~/.zshrc; then
    echo -e "${GREEN}✓${NC} Starship init: ${GREEN}configured${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${RED}✗${NC} Starship init: ${RED}not found in .zshrc${NC}"
    FAILED=$((FAILED + 1))
fi

# Check default shell
if [[ "$SHELL" == *"zsh"* ]]; then
    echo -e "${GREEN}✓${NC} Default shell: ${GREEN}zsh${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${YELLOW}⚠${NC} Default shell: ${YELLOW}not zsh (current: $SHELL)${NC}"
    WARNINGS=$((WARNINGS + 1))
fi

# ============================================
# 12. WORK IDENTITY (optional)
# ============================================
print_header "12. Work Identity (optional)"

# Source work helpers for detection functions
source "$DOTFILES_DIR/bin/_work-helpers" 2>/dev/null

if is_work_configured 2>/dev/null; then
    local_work_email=$(get_work_email)
    local_work_dir=$(get_work_dir)
    echo -e "${GREEN}✓${NC} Work identity: ${GREEN}configured${NC} ($local_work_email)"
    PASSED=$((PASSED + 1))

    if [[ -n "$local_work_dir" && -d "$local_work_dir" ]]; then
        echo -e "${GREEN}✓${NC} Work directory: ${GREEN}$local_work_dir${NC}"
        PASSED=$((PASSED + 1))
    elif [[ -n "$local_work_dir" ]]; then
        echo -e "${YELLOW}⚠${NC} Work directory: ${YELLOW}$local_work_dir (not found)${NC}"
        WARNINGS=$((WARNINGS + 1))
    fi

    # Check work SSH hosts
    local_work_hosts=$(get_work_ssh_hosts)
    if [[ -n "$local_work_hosts" ]]; then
        while IFS= read -r host; do
            echo -e "${GREEN}✓${NC} SSH host: ${GREEN}$host${NC}"
            PASSED=$((PASSED + 1))
        done <<< "$local_work_hosts"
    fi

    check_file ~/.zshrc-work ".zshrc-work" file
else
    echo -e "${YELLOW}⚠${NC} Work identity: ${YELLOW}not configured (optional — run work-setup)${NC}"
    WARNINGS=$((WARNINGS + 1))
fi

# ============================================
# 13. COMMIT PRIVACY (this repo is public)
# ============================================
print_header "13. Commit Privacy"

# scripts/git-hooks stop a commit containing a word from the private list;
# a migration points this checkout's core.hooksPath at them.
if [[ "$(git -C "$DOTFILES_DIR" config --local core.hooksPath 2>/dev/null || true)" == "scripts/git-hooks" ]]; then
    echo -e "${GREEN}✓${NC} Commit hooks: ${GREEN}scripts/git-hooks${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${YELLOW}⚠${NC} Commit hooks: ${YELLOW}not in use (run: dotfiles migrate)${NC}"
    WARNINGS=$((WARNINGS + 1))
fi
# Your own list plus any shared ones in private-words.d/ (a team list).
private_config="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles"
private_words="${DOTFILES_PRIVATE_WORDS:-$private_config/private-words}"
private_count=0
private_lists=0
for f in "$private_words" "${DOTFILES_PRIVATE_WORDS_DIR:-$private_config/private-words.d}"/*; do
    case "$(basename "$f")" in .*|*~|*.swp|*.bak) continue ;; esac
    [[ -f "$f" ]] || continue
    private_lists=$((private_lists + 1))
    private_count=$((private_count + $(grep -cvE '^[[:space:]]*(#|$)' "$f" || true)))
done
if [[ "$private_count" -gt 0 ]]; then
    echo -e "${GREEN}✓${NC} Private words: ${GREEN}$private_count listed in $private_lists file(s)${NC}"
    PASSED=$((PASSED + 1))
else
    echo -e "${YELLOW}⚠${NC} Private words: ${YELLOW}none listed (add names to ${private_words/#$HOME/~})${NC}"
    WARNINGS=$((WARNINGS + 1))
fi

# ============================================
# 14. MEMPALACE (only where it is used)
# ============================================
# Shown when the global CLAUDE.md tells Claude to use MemPalace or it is
# installed; machines without it see nothing. Everything is a warning
# except the one privacy rule: the palace must never sit inside a git
# work tree, where a commit could take it to GitHub.
mp_claude_md="$HOME/.claude/CLAUDE.md"
mp_bin=$(PATH="$HOME/.local/bin:$PATH" command -v mempalace-mcp 2>/dev/null || true)
if [[ -n "$mp_bin" ]] || { [[ -f "$mp_claude_md" ]] && grep -qi mempalace "$mp_claude_md"; }; then
    print_header "14. MemPalace"
    if [[ -n "$mp_bin" ]]; then
        echo -e "${GREEN}✓${NC} mempalace-mcp: ${GREEN}$mp_bin${NC}"
        PASSED=$((PASSED + 1))
    else
        echo -e "${YELLOW}⚠${NC} mempalace-mcp: ${YELLOW}not installed, though CLAUDE.md uses MemPalace (run: dotfiles mempalace setup)${NC}"
        WARNINGS=$((WARNINGS + 1))
    fi

    mp_claude_json="${DOTFILES_CLAUDE_JSON:-$HOME/.claude.json}"
    if [[ -f "$mp_claude_json" ]] && command -v jq >/dev/null 2>&1 \
        && jq -e '.mcpServers.mempalace' "$mp_claude_json" >/dev/null 2>&1; then
        echo -e "${GREEN}✓${NC} Claude Code: ${GREEN}mempalace server registered${NC}"
        PASSED=$((PASSED + 1))
    else
        echo -e "${YELLOW}⚠${NC} Claude Code: ${YELLOW}no mempalace server registered (run: dotfiles mempalace setup)${NC}"
        WARNINGS=$((WARNINGS + 1))
    fi

    mp_plist="${DOTFILES_LAUNCH_AGENTS_DIR:-$HOME/Library/LaunchAgents}/com.dotfiles.mempalace-hub.plist"
    if [[ ! -f "$mp_plist" ]]; then
        echo -e "${YELLOW}⚠${NC} Shared hub: ${YELLOW}not set up, so only one Claude Code session at a time can write (run: dotfiles mempalace setup)${NC}"
        WARNINGS=$((WARNINGS + 1))
    elif curl -fsS --max-time 2 "${DOTFILES_MEMPALACE_HEALTH_URL:-http://127.0.0.1:8765/healthz}" >/dev/null 2>&1; then
        echo -e "${GREEN}✓${NC} Shared hub: ${GREEN}running on 127.0.0.1:8765${NC}"
        PASSED=$((PASSED + 1))
    else
        echo -e "${YELLOW}⚠${NC} Shared hub: ${YELLOW}not answering (log: ~/.local/state/dotfiles/mempalace-hub.log; dotfiles restart mempalace-hub)${NC}"
        WARNINGS=$((WARNINGS + 1))
    fi

    mp_dir="$HOME/.mempalace"
    if [[ -d "$mp_dir" ]]; then
        if git -C "$mp_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
            echo -e "${RED}✗${NC} Palace data: ${RED}~/.mempalace is inside a git work tree ($(git -C "$mp_dir" rev-parse --show-toplevel)); move it out before anything is committed${NC}"
            FAILED=$((FAILED + 1))
        elif [[ "$(stat -f %Lp "$mp_dir")" != "700" ]]; then
            echo -e "${YELLOW}⚠${NC} Palace data: ${YELLOW}~/.mempalace is readable by other accounts (chmod 700 ~/.mempalace)${NC}"
            WARNINGS=$((WARNINGS + 1))
        else
            echo -e "${GREEN}✓${NC} Palace data: ${GREEN}private (700) and outside every git repo${NC}"
            PASSED=$((PASSED + 1))
        fi
    fi
fi

# ============================================
# SUMMARY
# ============================================
echo ""
echo ""
echo "  Health Check Summary"
echo "  =========================================="
echo ""

TOTAL=$((PASSED + FAILED + WARNINGS))

echo -e "${GREEN}✓ Passed:${NC}   $PASSED/$TOTAL"
echo -e "${RED}✗ Failed:${NC}   $FAILED/$TOTAL"
echo -e "${YELLOW}⚠ Warnings:${NC} $WARNINGS/$TOTAL"
echo ""

# Determine overall status
if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}🎉 All critical checks passed!${NC}"
    if [ $WARNINGS -gt 0 ]; then
        echo -e "${YELLOW}💡 Some optional components are missing or not running${NC}"
    fi
    echo ""
    exit 0
else
    echo -e "${RED}❌ Some critical checks failed${NC}"
    echo -e "${YELLOW}💡 Run 'bash install.sh' to fix missing components${NC}"
    echo ""
    exit 1
fi
