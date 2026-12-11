#!/usr/bin/env bash

# ============================================
# SHARED HELPERS — Colors & Print Functions
# ============================================
# Sourced by: install.sh, scripts/*.sh, bin/_work-helpers
# Not meant to be run directly.
# ============================================

# Source guard — prevent double-sourcing
[[ -n "${_HELPERS_LOADED:-}" ]] && return 0
_HELPERS_LOADED=1

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_step() {
    echo -e "${BLUE}==>${NC} ${GREEN}$1${NC}"
}

print_warning() {
    echo -e "${YELLOW}Warning:${NC} $1"
}

print_error() {
    echo -e "${RED}Error:${NC} $1"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_fail() {
    echo -e "${RED}✗${NC} $1"
}

# ── Shared Constants ──────────────────────────

BACKUP_DIR="${BACKUP_DIR:-$HOME/.dotfiles_backup}"

# ── Backup ────────────────────────────────────
# Copies a real file or directory that is about to be replaced into
# $BACKUP_DIR at its path relative to $HOME (~/.config/zed/settings.json →
# $BACKUP_DIR/.config/zed/settings.json), so targets that share a name
# never share a backup. Symlinks are ours and are skipped. A backup that
# already exists is kept and the new copy gets a timestamp suffix: a real
# file showing up again at a managed path is new data, never a duplicate.

backup_if_needed() {
    local target="$1"

    # Nothing to back up
    [[ -e "$target" ]] || return 0

    # Symlinks are ours — no backup needed
    [[ -L "$target" ]] && return 0

    local rel="${target#"$HOME"/}"
    [[ "$rel" == "$target" ]] && rel="${target#/}"
    local dest="$BACKUP_DIR/$rel"
    [[ -e "$dest" || -L "$dest" ]] && dest="$dest.$(date +%Y%m%d-%H%M%S)"
    mkdir -p "$(dirname "$dest")"
    cp -R "$target" "$dest"
    print_warning "Backed up $target → $dest"
}

# ── bat cache ─────────────────────────────────
# bat keeps a binary cache of the custom themes in ~/.config/bat/themes
# (`dotfiles theme` builds it for a theme that ships a .tmTheme) and
# refuses one built by another bat version. Every call then prints an
# error instead of the file, `cat` included, which is aliased to bat,
# while `bat --version` still works. True when bat fails with its custom
# assets and runs without them, which is that case and no other failure.

bat_cache_stale() {
    command -v bat >/dev/null 2>&1 || return 1
    bat --plain /dev/null >/dev/null 2>&1 && return 1
    bat --no-custom-assets --plain /dev/null >/dev/null 2>&1
}

# ── AeroSpace builds ──────────────────────────
# Upgrading AeroSpace replaces the app and its `aerospace` command on disk,
# but the app that is running stays the old build until it is quit and
# opened again: `aerospace reload-config` reloads the config, not the app.

# The version folders Homebrew keeps for the aerospace cask, one per line,
# none when it isn't installed as a cask. A file read, so taking it before
# and after `brew upgrade` tells whether the upgrade moved AeroSpace without
# asking the app anything.
aerospace_installed_builds() {
    local caskroom dir
    caskroom=$(brew --caskroom 2>/dev/null) || return 0
    for dir in "$caskroom"/aerospace/*/; do
        [[ -d "$dir" ]] || continue
        dir=${dir%/}
        printf '%s\n' "${dir##*/}"
    done
}

# True when the AeroSpace app that is running is another build than the
# installed `aerospace` command. `aerospace --version` prints both on stdout
# (0.21 and 0.22 alike), the running one as "Unknown. The server is not
# responding" when the app isn't running, which counts as no mismatch.
# Prints the running build, then the installed one: the version alone,
# unless only the build hash after it tells them apart.
aerospace_stale_app() {
    command -v aerospace >/dev/null 2>&1 || return 1
    local out running installed
    out=$(aerospace --version 2>/dev/null) || return 1
    installed=$(printf '%s\n' "$out" | sed -n 's/^aerospace CLI client version: //p')
    running=$(printf '%s\n' "$out" | sed -n 's/^AeroSpace\.app server version: //p')
    [[ -n "$installed" && -n "$running" && "$running" != Unknown* && "$running" != "$installed" ]] || return 1
    if [[ "${running%% *}" != "${installed%% *}" ]]; then
        running=${running%% *}
        installed=${installed%% *}
    fi
    printf '%s\n%s\n' "$running" "$installed"
}
