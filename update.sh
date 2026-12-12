#!/usr/bin/env bash

# ============================================
# DOTFILES UPDATE SCRIPT
# ============================================
# Keeps your system and dotfiles repo in sync.
#
# What it does:
#   1. Pull latest dotfiles from git (marks aerospace/sketchybar for restart
#      when their configs changed)
#   2. Take a local APFS snapshot, brew update, ask keep-or-remove for any
#      package Homebrew dropped and install/update what homebrew-tap/ keeps
#      (dotfiles tap check/install/update), then upgrade Homebrew packages
#      (rebuilding bat's theme cache when the new bat refuses the old one),
#      install what the Brewfile lists and this machine lacks & snapshot
#      diff (preserves organized Brewfile)
#   3. Refresh symlinks, run pending migrations, render the Claude Code
#      settings from the tracked base, render the current theme again so
#      generated files (editor settings included) follow what was pulled,
#      hand .csv and .tsv to Sublime Text where it is installed (asks once,
#      never under --yes), and move Neovim's plugins to a pulled
#      lazy-lock.json
#   4. Upgrade mise tools (config auto-syncs via symlink)
#   5. Restart only what was marked (dotfiles restart --pending), run hooks
#   6. Commit & push package changes (Brewfile, mise config, homebrew-tap/)
#
# Around all of that: a transcript in ~/.local/state/dotfiles/update.log
# (previous run kept as update.log.1) and a lock so two updates cannot
# overlap.
#
# Usage: bash update.sh [--interactive] [--yes] [--no-snapshot]
# ============================================

INTERACTIVE=false
UNATTENDED=false
TAKE_SNAPSHOT=true

for arg in "$@"; do
    case $arg in
        --interactive) INTERACTIVE=true ;;
        --yes|-y) UNATTENDED=true ;;
        --no-snapshot) TAKE_SNAPSHOT=false ;;
        --help)
            echo "Usage: bash update.sh [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --interactive  Prompt before each step"
            echo "  --yes, -y      Unattended: never prompt (cron, ssh, CI)"
            echo "  --no-snapshot  Skip the tmutil local snapshot before brew upgrade"
            echo "  --help         Show this help message"
            echo ""
            echo "Transcript: ~/.local/state/dotfiles/update.log"
            exit 0
            ;;
        *) echo "Warning: unknown option '$arg' ignored (see --help)" >&2 ;;
    esac
done

# --yes is a promise not to ask anything. It beats --interactive, and hooks
# and migrations can read it to skip their own prompts.
if [[ "$UNATTENDED" == true ]]; then
    INTERACTIVE=false
    export DOTFILES_UPDATE_UNATTENDED=1
fi

set -euo pipefail

# Get dotfiles directory
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Shared colors & print functions
source "$DOTFILES_DIR/scripts/_helpers.sh"

# Check if running on macOS
if [[ "$(uname)" != "Darwin" ]]; then
    print_error "This script is only for macOS"
    exit 1
fi

STATE_DIR="${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}"
# 700: transcripts and logs name paths, packages and hosts (see the
# private-state-dir migration).
mkdir -p "$STATE_DIR" && chmod 700 "$STATE_DIR"
UPDATE_LOG="$STATE_DIR/update.log"

# ── Lock ──────────────────────────────────────
# mkdir is atomic, and stock bash has no flock. A pid inside tells a stale
# lock (crashed run, closed terminal) from a live one. Taken before the
# transcript below rotates update.log, so a second run cannot clobber a
# live run's transcript; the re-exec under script(1) keeps this pid (script
# runs the new bash as its child), so the child does not take it again.
LOCK_DIR="$STATE_DIR/update.lock"
if [[ -n "${DOTFILES_UPDATE_LOCKED:-}" ]]; then
    :
elif ! mkdir "$LOCK_DIR" 2>/dev/null; then
    _lock_pid=$(cat "$LOCK_DIR/pid" 2>/dev/null || true)
    if [[ -n "$_lock_pid" ]] && kill -0 "$_lock_pid" 2>/dev/null; then
        print_error "Another update is already running (pid $_lock_pid)"
        echo "  Its transcript: $UPDATE_LOG"
        exit 1
    fi
    print_warning "Removing stale update lock (pid ${_lock_pid:-unknown} is gone)"
    rm -rf "$LOCK_DIR"
    mkdir "$LOCK_DIR"
fi
if [[ -z "${DOTFILES_UPDATE_LOCKED:-}" ]]; then
    echo $$ > "$LOCK_DIR/pid"
    export DOTFILES_UPDATE_LOCKED=1
fi

# ── Transcript ────────────────────────────────
# Re-exec under script(1) so the whole run, brew's progress bars included,
# lands in update.log while still showing on the terminal. Without a tty
# (cron, ssh -T) script would give brew a pty it does not have on the
# terminal side, so a plain tee is the honest transcript there.
if [[ -z "${DOTFILES_UPDATE_LOGGED:-}" ]]; then
    export DOTFILES_UPDATE_LOGGED=1
    [[ -f "$UPDATE_LOG" ]] && mv -f "$UPDATE_LOG" "$UPDATE_LOG.1"
    echo "# dotfiles update $(date '+%Y-%m-%d %H:%M:%S') $*" > "$UPDATE_LOG"
    if [[ -t 1 ]] && command -v script >/dev/null 2>&1; then
        exec script -q -a "$UPDATE_LOG" "$BASH" "$0" "$@"
    else
        exec > >(tee -a "$UPDATE_LOG") 2>&1
    fi
fi

# A failed run should end with where to look, not a bare exit code.
# Cancelling at the prompt is not a failure and stays quiet.
CANCELLED=false
_update_exit() {
    local rc=$?
    rm -rf "$LOCK_DIR"
    # A run that dies between the auto-stash and its pop (a pull that
    # cannot reach origin, say) must not leave the working tree emptied.
    if [[ "${DID_STASH:-false}" == true && "${STASH_RESTORED:-false}" != true ]]; then
        if git -C "$DOTFILES_DIR" stash pop >/dev/null 2>&1; then
            print_warning "Restored the auto-stashed working tree changes"
        else
            print_error "Could not restore the auto-stash; run: git -C $DOTFILES_DIR stash pop"
        fi
    fi
    if [[ $rc -ne 0 && "$CANCELLED" != true ]]; then
        print_error "Update failed (exit $rc). Transcript: $UPDATE_LOG"
        echo "  Run \`dotfiles debug\` for a report to paste into an issue or hand to an agent,"
        echo "  \`dotfiles health\` for the current state, then \`dotfiles update\` again."
    fi
    exit "$rc"
}
trap _update_exit EXIT

# Hold off idle sleep for the length of the run (brew upgrade on a laptop
# lid-closed at the wrong moment leaves half-linked kegs). -w ends the
# assertion when this pid exits, so nothing is left behind.
if command -v caffeinate >/dev/null 2>&1; then
    caffeinate -i -w $$ >/dev/null 2>&1 &
fi

echo ""
echo ""
echo "  AJ's Dotfiles Update"
echo "  =========================================="
echo ""
echo "  This will:"
echo "    - Pull latest changes from git"
echo "    - Take a local APFS snapshot, then upgrade Homebrew & snapshot Brewfile"
echo "    - Install Brewfile packages this machine lacks"
echo "    - Ask about packages Homebrew dropped; install and update homebrew-tap/"
echo "    - Refresh symlinks, run migrations"
echo "    - Upgrade mise tools"
echo "    - Restart whatever changed (aerospace, sketchybar, borders)"
echo "    - Push package changes back to repo"
echo ""
echo "  Transcript: $UPDATE_LOG"
echo ""

if [[ "$INTERACTIVE" == true ]]; then
    read -r -p "Continue with update? (y/n) " -n 1
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_warning "Update cancelled"
        CANCELLED=true
        exit 1
    fi
fi

# ============================================
# 1. GIT PULL
# ============================================
echo ""
print_step "Step 1: Pulling latest changes..."

cd "$DOTFILES_DIR"

# Only main follows origin. On a feature branch the pull would merge
# origin/main into work in progress, so skip it and say so.
DID_STASH=false
_before_pull=$(git rev-parse HEAD)
_branch=$(git branch --show-current)
if [[ "$_branch" != "main" ]]; then
    print_warning "On branch '${_branch:-detached HEAD}', not main: repository not pulled (switch to main to pull)"
else
    # Stash uncommitted changes so git pull doesn't conflict, then restore them
    if [[ -n $(git status -s) ]]; then
        print_warning "Uncommitted changes detected — stashing temporarily for pull"
        git stash push -m "Auto-stash before update $(date +%Y%m%d_%H%M%S)"
        DID_STASH=true
    fi

    # Fast-forward only: a local main that has diverged from origin is left
    # for a human, never merged here. The exit trap restores the stash.
    if ! git pull --ff-only origin main; then
        print_error "Could not fast-forward main to origin/main (diverged, or origin unreachable); nothing was merged"
        exit 1
    fi
    print_success "Repository updated"
fi

# A pulled change to a live config needs its app restarted, but not now:
# step 5 restarts everything marked, once, after symlinks and migrations.
_pulled=$(git diff --name-only "$_before_pull" HEAD -- .config/aerospace .config/sketchybar .config/borders .config/aerospace-swipe 2>/dev/null || true)
for _component in aerospace sketchybar borders aerospace-swipe; do
    if grep -q "^\.config/$_component/" <<< "$_pulled"; then
        bash "$DOTFILES_DIR/bin/dotfiles-restart" --later "$_component"
        print_success "$_component config changed — will restart in step 5"
    fi
done

# A pulled lazy-lock.json means the Neovim plugins were updated on another
# machine (or pinned for the first time): step 3 moves this one to it.
_nvim_lock_pulled=false
if [[ -n "$(git diff --name-only "$_before_pull" HEAD -- .config/nvim/lazy-lock.json 2>/dev/null || true)" ]]; then
    _nvim_lock_pulled=true
fi

# Restore stashed changes immediately after pull
if [[ "$DID_STASH" == true ]]; then
    # Popped either way, so the exit trap does not try again on a tree
    # that now holds conflict markers.
    STASH_RESTORED=true
    if git stash pop; then
        print_success "Uncommitted changes restored"
    else
        print_warning "Restoring your uncommitted changes conflicted: resolve the files above, then run: git -C $DOTFILES_DIR stash drop"
    fi
fi

# ============================================
# 2. UPDATE HOMEBREW & SNAPSHOT BREWFILE
# ============================================
echo ""
print_step "Step 2: Updating Homebrew packages..."

# A local APFS snapshot is the rollback point for a bad upgrade: mount it
# or restore from Time Machine's browser. macOS thins them itself when
# space is tight, so it costs nothing to keep taking one per update.
if [[ "$TAKE_SNAPSHOT" == true ]]; then
    if _snapshot=$(tmutil localsnapshot 2>&1) && [[ "$_snapshot" == *"Created local snapshot"* ]]; then
        print_success "Local snapshot taken (${_snapshot##*date: })"
        echo "  Roll back: tmutil listlocalsnapshots /"
    else
        print_warning "Could not take a local snapshot — continuing without one"
    fi
else
    print_warning "Skipping local snapshot (--no-snapshot)"
fi

# Homebrew steps warn and carry on: one failing cask, or no network, must
# not stop the symlinks, migrations, mise and restarts that follow. They
# are collected here and make the run exit non-zero at the very end.
FAILED_STEPS=()

# Update Homebrew itself
if ! brew update; then
    print_warning "brew update failed; continuing with the recipes already here"
    FAILED_STEPS+=("brew update")
fi

# Homebrew 7 refuses packages from untrusted third-party taps, and one
# refusal fails `brew bundle` and `dotfiles cleanup` outright. install.sh
# trusts the Brewfile's taps once; a tap added since, or a machine set up
# before Homebrew 7, needs it here.
source "$DOTFILES_DIR/scripts/package-utils.sh"
if ! _untrusted=$(trust_brewfile_taps "$DOTFILES_DIR/Brewfile"); then
    print_warning "Could not trust these Brewfile taps: $_untrusted (brew bundle may refuse their packages)"
fi

# Packages Homebrew deprecated or disabled: ask once whether to keep each
# (it moves to your personal tap) or remove it, then move what the tap
# holds to its newest upstream versions so the upgrade below installs
# them. --yes never asks; it lists them and the login notice remembers.
_tap_args=()
[[ "$UNATTENDED" == true ]] && _tap_args+=(--yes)
bash "$DOTFILES_DIR/bin/dotfiles-tap-check" ${_tap_args[@]+"${_tap_args[@]}"} \
    || print_warning "Could not check for packages Homebrew dropped; continuing"
# Packages kept in homebrew-tap/ (on any machine) that this one lacks: asks
# once per machine whether to install them, then installs new ones as they
# arrive. Also refreshes Homebrew's copy of the tap from the folder.
bash "$DOTFILES_DIR/bin/dotfiles-tap-install" ${_tap_args[@]+"${_tap_args[@]}"} \
    || print_warning "Could not install the packages kept in homebrew-tap/; continuing"
if bash "$DOTFILES_DIR/bin/dotfiles-toggle" --enabled tap-auto-update; then
    bash "$DOTFILES_DIR/bin/dotfiles-tap-update" \
        || print_warning "Could not update your tap's packages; continuing"
fi

# Upgrade already-installed packages. AeroSpace's builds are read on either
# side: an upgrade leaves the old app running, which step 5 reports.
_aerospace_builds_before=$(aerospace_installed_builds)
if brew upgrade; then
    print_success "Homebrew packages upgraded"
else
    print_warning "brew upgrade failed for at least one package; continuing"
    FAILED_STEPS+=("brew upgrade")
fi
_aerospace_upgraded=false
if [[ "$(aerospace_installed_builds)" != "$_aerospace_builds_before" ]]; then
    _aerospace_upgraded=true
fi
brew cleanup || print_warning "brew cleanup failed; continuing"

# An upgraded bat refuses the theme cache its predecessor built and prints
# an error instead of the file, for `cat` too (it is aliased to bat). Only
# a theme apply builds that cache, so an upgrade has to rebuild it here.
if bat_cache_stale; then
    if bat cache --build >/dev/null 2>&1 && ! bat_cache_stale; then
        print_success "bat cache rebuilt for the upgraded bat"
    else
        print_warning "bat's theme cache is stale and could not be rebuilt (try: bat cache --build)"
    fi
fi

# Packages the Brewfile lists and this machine lacks. A package added on
# another machine arrives in step 1 as a Brewfile line and nothing more:
# only --interactive used to offer to install it, so a machine that ran a
# plain update never got it. brew upgrade has already run, so --no-upgrade
# keeps this to what is missing, and the groups chosen at install time
# (~/.dotfiles-packages) still decide what this machine is meant to have.
# --interactive asks first; `dotfiles toggle auto-install off` lists the
# packages and installs nothing.
# _bundle_missing <brewfile>: one "→ Cask x needs to be installed." line per
# package. brew prints them on stderr (reading stdout alone showed an empty
# list), in colour on a terminal.
_bundle_missing() {
    brew bundle check --verbose --no-upgrade --file="$1" 2>&1 \
        | sed $'s/\x1b\\[[0-9;]*m//g' | grep '^→' || true
}
_bundle_file="$DOTFILES_DIR/Brewfile"
_bundle_tmp=""
if [[ -f "$PACKAGES_STATE_FILE" ]]; then
    _saved_selections=$(get_saved_groups || true)
    if [[ -n "$_saved_selections" ]]; then
        _bundle_tmp=$(generate_filtered_brewfile "$DOTFILES_DIR/Brewfile" "$_saved_selections")
        _bundle_file="$_bundle_tmp"
    fi
fi
if brew bundle check --no-upgrade --file="$_bundle_file" >/dev/null 2>&1; then
    print_success "Every Brewfile package for this machine is installed"
else
    echo ""
    echo "  The Brewfile lists these and this machine lacks them:"
    _missing=$(_bundle_missing "$_bundle_file")
    if [[ -n "$_missing" ]]; then
        while IFS= read -r line; do
            echo -e "    ${YELLOW}${line}${NC}"
        done <<< "$_missing"
    else
        echo "    (brew bundle check --verbose names them)"
    fi
    _install_missing=true
    if [[ "$INTERACTIVE" == true ]]; then
        REPLY=""
        read -r -p "Install them? This may require your password. (y/n) " -n 1 || true
        echo
        [[ $REPLY =~ ^[Yy]$ ]] || _install_missing=false
    elif ! bash "$DOTFILES_DIR/bin/dotfiles-toggle" --enabled auto-install; then
        _install_missing=false
    fi
    if [[ "$_install_missing" != true ]]; then
        print_warning "Not installed. To install them: brew bundle install --no-upgrade --file=$DOTFILES_DIR/Brewfile"
    else
        # --yes is a promise not to ask, and a package that needs sudo asks
        # for a password. HOMEBREW_NO_SUDO makes Homebrew fail that one
        # package at once instead, so it is reported and the rest install.
        _bundle_env=()
        [[ "$UNATTENDED" == true ]] && _bundle_env+=(HOMEBREW_NO_SUDO=1)
        if env ${_bundle_env[@]+"${_bundle_env[@]}"} brew bundle install --no-upgrade --file="$_bundle_file"; then
            print_success "Missing Brewfile packages installed"
        else
            # Which ones: whatever is still missing now. The end of the run
            # names them too, so the failure says what to look at without
            # a search through the transcript.
            _still_missing=$(_bundle_missing "$_bundle_file")
            _failed_names=$(sed -E 's/^→ [A-Za-z]+ //; s/ needs to be .*$//' <<< "$_still_missing" | paste -sd, - | sed 's/,/, /g')
            print_warning "brew bundle could not install everything the Brewfile lists; continuing"
            if [[ -n "$_still_missing" ]]; then
                echo "  Still not installed:"
                while IFS= read -r line; do
                    echo -e "    ${YELLOW}${line}${NC}"
                done <<< "$_still_missing"
            fi
            FAILED_STEPS+=("brew bundle install${_failed_names:+ ($_failed_names)}")
        fi
    fi
fi
[[ -n "$_bundle_tmp" ]] && rm -f "$_bundle_tmp"

# Snapshot: dump current system state for comparison
echo ""
print_step "Step 2b: Snapshotting installed packages..."

# Rotate backup
if [[ -f "$DOTFILES_DIR/Brewfile.backup" ]]; then
    rm "$DOTFILES_DIR/Brewfile.backup"
fi
cp "$DOTFILES_DIR/Brewfile" "$DOTFILES_DIR/Brewfile.backup"
print_success "Previous Brewfile saved to Brewfile.backup"

# Dump current state to a snapshot file (not the main Brewfile — that has @group markers)
# A failed dump must not leave last run's snapshot to be compared as new.
rm -f "$DOTFILES_DIR/Brewfile.snapshot"
if brew bundle dump --file="$DOTFILES_DIR/Brewfile.snapshot" --force; then
    print_success "System snapshot taken (Brewfile.snapshot)"
else
    rm -f "$DOTFILES_DIR/Brewfile.snapshot"
    print_warning "brew bundle dump failed; no package snapshot this run"
    FAILED_STEPS+=("brew bundle dump")
fi
echo "  Tip: Run 'dotfiles cleanup' to find packages not in Brewfile"

# Show what changed vs the organized Brewfile (ignoring @group comments)
if [[ -f "$DOTFILES_DIR/Brewfile.snapshot" ]]; then
    # Compare package lines only. Normalize both files so cosmetic differences
    # (inline comments, indentation, tap-prefixed names) don't show up as drift:
    #   - drop full-line comments and blank lines
    #   - strip trailing inline comments (`brew "jq"  # …`  →  `brew "jq"`)
    #   - resolve `brew "owner/tap/pkg"` → `brew "pkg"` to match what
    #     `brew bundle dump` writes when the tap is already declared
    #   - drop `trusted: true`, which Homebrew 7's dump adds to every tap and
    #     every package from one; it records this machine's tap trust, not a
    #     different package, and left in it showed each one as both added
    #     and missing
    #   - drop `go "cmd/…"`: the dump lists every program in GOBIN, and mise
    #     points GOBIN at the toolchain's own bin, so `go` and `gofmt` show
    #     up as packages. Only Go's own commands have a path under `cmd/`;
    #     an installed module's path starts with its host.
    # Packages kept in the personal tap count as listed: the tap is their
    # record, and they stay out of the public Brewfile on purpose.
    _normalize_brewfile() {
        sed -E \
            -e 's/[[:space:]]*#.*$//' \
            -e 's/[[:space:]]+$//' \
            -e 's/^(brew |cask )"[^"/]+\/[^"/]+\/([^"]+)"/\1"\2"/' \
            -e 's/,[[:space:]]*trusted:[[:space:]]*true([[:space:]]*,|$)/\1/' \
            | grep -v -e '^[[:space:]]*$' -e '^go "cmd/' | sort -u
    }
    source "$DOTFILES_DIR/scripts/personal-tap.sh"
    _brewfile_pkgs=$(ptap_with_brewfile "$DOTFILES_DIR/Brewfile" | _normalize_brewfile)
    _snapshot_pkgs=$(_normalize_brewfile < "$DOTFILES_DIR/Brewfile.snapshot")

    BREW_ADDED_LINES=$(comm -13 <(echo "$_brewfile_pkgs") <(echo "$_snapshot_pkgs") || true)
    BREW_REMOVED_LINES=$(comm -23 <(echo "$_brewfile_pkgs") <(echo "$_snapshot_pkgs") || true)
    BREW_ADDED_COUNT=$(echo "$BREW_ADDED_LINES" | grep -c . || true)
    BREW_REMOVED_COUNT=$(echo "$BREW_REMOVED_LINES" | grep -c . || true)

    if [[ "$BREW_ADDED_COUNT" -gt 0 || "$BREW_REMOVED_COUNT" -gt 0 ]]; then
        echo -e "  ${YELLOW}+${BREW_ADDED_COUNT} new on system, -${BREW_REMOVED_COUNT} in Brewfile but not installed${NC}"
        if [[ -n "$BREW_ADDED_LINES" ]]; then
            while IFS= read -r line; do
                [[ -z "$line" ]] && continue
                echo -e "    ${GREEN}+ $line${NC}"
            done <<< "$BREW_ADDED_LINES"
        fi
        if [[ -n "$BREW_REMOVED_LINES" ]]; then
            while IFS= read -r line; do
                [[ -z "$line" ]] && continue
                echo -e "    ${RED}- $line${NC}"
            done <<< "$BREW_REMOVED_LINES"
        fi
    else
        echo -e "  ${GREEN}No changes since last snapshot${NC}"
    fi

    rm -f "$DOTFILES_DIR/Brewfile.snapshot"
fi

# ============================================
# 3. REFRESH SYMLINKS
# ============================================
echo ""
print_step "Step 3: Refreshing symlinks..."

# Helper function to create symlink
create_symlink() {
    local source="$1"
    local target="$2"
    local name="$3"

    dotfiles_link "$source" "$target"
    if [ "$DOTFILES_LINK_RESULT" = current ]; then
        print_success "$name already up to date"
    else
        [ "$DOTFILES_LINK_RESULT" = replaced ] && print_warning "$name: replaced an existing file or directory (backed up)"
        print_success "$name refreshed"
        # A relinked live config is a changed live config to its app
        case "$source" in
            */.config/aerospace*)  bash "$DOTFILES_DIR/bin/dotfiles-restart" --later aerospace ;;
            */.config/sketchybar*) bash "$DOTFILES_DIR/bin/dotfiles-restart" --later sketchybar ;;
            */.config/borders*)    bash "$DOTFILES_DIR/bin/dotfiles-restart" --later borders ;;
        esac
    fi
}

# Sublime Text may have been installed since the last run (step 2, or by
# hand) without ever being opened: give it its folders so it is linked now.
bash "$DOTFILES_DIR/scripts/sublime-setup.sh" || print_warning "Sublime Text folders not prepared"

# The full list of managed links lives in scripts/symlink-map.sh —
# the single source of truth shared with install/sync/doctor/health.
source "$DOTFILES_DIR/scripts/symlink-map.sh"
dotfiles_for_each_link create_symlink

# One-off repairs a relink cannot express (see bin/dotfiles-migrate)
bash "$DOTFILES_DIR/bin/dotfiles-migrate" || print_warning "Some migrations failed; they will retry next update"

# ~/.claude/settings.json is generated from the tracked base, so the base
# pulled in step 1 reaches Claude Code only when it is rendered again, and
# a setting changed in Claude Code is adopted into the base (left
# uncommitted: step 6 publishes package files only). After the migrations,
# since one of them sets this arrangement up on a machine that lacks it.
bash "$DOTFILES_DIR/scripts/claude-settings.sh" || print_warning "Claude settings not rendered"

print_success "Symlinks refreshed"

# Everything `dotfiles theme` generates is built from files step 1 may
# have just pulled: the rendered theme, the Zed and VS Code settings.json
# (from their settings.base.json), Sublime Text's colour scheme and
# preferences. Render the current theme again so they follow, as `dotfiles
# sync` does; without this a machine that only ever ran update kept old
# generated files until the next sync or theme switch. Run as its own
# process, the way `dotfiles theme` runs it: a failed render must not end
# the update.
if [[ -d "$DOTFILES_DIR/themes/_templates" ]]; then
    _current_theme=$(source "$DOTFILES_DIR/scripts/theme-utils.sh" && get_current_theme)
    if bash "$DOTFILES_DIR/scripts/apply-theme.sh" "$_current_theme" "true"; then
        print_success "Theme rendered"
    else
        print_warning "Theme not rendered (try: dotfiles theme)"
    fi
fi

# .csv and .tsv open with Sublime Text wherever it is installed, and step
# 2 may have just installed it. install.sh sets this on a new machine; one
# set up before Sublime Text joined the Brewfile only ever runs update.
# The command does nothing when the defaults are already right, so a run
# asks at most once: macOS (26.4 and later) has the person at the machine
# confirm the change, and the wait for that answer is capped. Under --yes
# nobody is there to answer, so the change is named and left for later.
if [[ "$UNATTENDED" == true ]]; then
    _default_app=$(bash "$DOTFILES_DIR/bin/dotfiles-default-app" 2>/dev/null || true)
    if [[ "$_default_app" == *"dotfiles default app --set"* ]]; then
        print_warning "CSV and TSV files do not open with Sublime Text yet. At the machine: dotfiles default app --set"
    fi
else
    bash "$DOTFILES_DIR/bin/dotfiles-default-app" --set --timeout 30 \
        || print_warning "CSV and TSV files do not open with Sublime Text yet. Later: dotfiles default app --set"
fi

# Neovim's plugins follow the lockfile step 1 pulled (see the note there).
# Only then: a lockfile changed on this machine by :Lazy update is this
# machine's to commit, not something to undo.
if [[ "$_nvim_lock_pulled" == true ]]; then
    print_step "Neovim plugins: moving to the pulled lazy-lock.json..."
    bash "$DOTFILES_DIR/scripts/nvim-plugins.sh" restore || true
fi

# The trackpad swipe for AeroSpace: built when the pinned commit isn't the
# one installed, removed when toggled off, otherwise silent. After the
# migrations, which turn macOS's own four-finger swipe off.
bash "$DOTFILES_DIR/scripts/aerospace-swipe.sh" sync || true

# ============================================
# 4. UPDATE MISE TOOLS
# ============================================
echo ""
print_step "Step 4: Updating mise tools..."

# Trust the config again (in case it changed)
mise trust ~/.config/mise/config.toml 2>/dev/null || true

# Update mise itself
mise self-update --yes 2>/dev/null || print_warning "mise self-update not available"

# Upgrade all installed tools
# Note: mise config is symlinked to the repo, so any changes
# (e.g. 'mise use python@3.13') are already tracked automatically.
mise upgrade --yes 2>/dev/null || mise install

print_success "mise tools updated"

# ── 4b. uv tools (MemPalace) ──────────────────
# Only when MemPalace is installed (`dotfiles mempalace setup` is opt-in).
# `uv tool upgrade` keeps whatever version pin it was installed with. A
# real upgrade marks the shared hub for Step 5, since a running hub keeps
# the old code until it restarts. The hub's log is trimmed here too.
if command -v uv >/dev/null 2>&1 && grep -q '^mempalace ' <<< "$(uv tool list 2>/dev/null)"; then
    mp_before=$(uv tool list 2>/dev/null | awk '$1 == "mempalace" { print $2 }')
    if uv tool upgrade mempalace >/dev/null 2>&1; then
        mp_after=$(uv tool list 2>/dev/null | awk '$1 == "mempalace" { print $2 }')
        if [[ "$mp_before" != "$mp_after" ]]; then
            print_success "MemPalace $mp_before → $mp_after"
            bash "$DOTFILES_DIR/bin/dotfiles-restart" --later mempalace-hub >/dev/null
        else
            print_success "MemPalace $mp_after is current"
        fi
    else
        print_warning "MemPalace upgrade failed; it keeps running $mp_before (try: uv tool upgrade mempalace)"
    fi
    mp_log="$STATE_DIR/mempalace-hub.log"
    if [[ -f "$mp_log" ]]; then
        # In place, not mv: launchd holds the file open for the hub.
        tail -n 5000 "$mp_log" > "$mp_log.tmp" && cat "$mp_log.tmp" > "$mp_log" && rm -f "$mp_log.tmp"
    fi
fi

# ============================================
# 5. RESTART WHAT CHANGED
# ============================================
# Only components marked during this run (pulled config, refreshed link,
# a migration's `dotfiles restart --later`) are touched. The old
# unconditional `aerospace reload-config` reloaded on every run, and
# because the process is spelled AeroSpace its pgrep guard never matched.
echo ""
print_step "Step 5: Restarting what changed..."

bash "$DOTFILES_DIR/bin/dotfiles-restart" --pending

# A restart above reloads AeroSpace's config, not the app. When brew upgrade
# replaced AeroSpace, the old build keeps running until it is quit and opened
# again; quitting it mid-update would reshuffle every window, so say so.
_aerospace_relaunch=""
if [[ "$_aerospace_upgraded" == true ]] && _aerospace_builds=$(aerospace_stale_app); then
    { read -r _aerospace_running; read -r _aerospace_installed; } <<< "$_aerospace_builds"
    _aerospace_relaunch="Quit AeroSpace from its menu-bar icon and open it again: $_aerospace_installed is installed, $_aerospace_running is still running"
    print_warning "$_aerospace_relaunch"
fi

bash "$DOTFILES_DIR/bin/dotfiles-hook" post-update

# ============================================
# 6. COMMIT & PUSH CHANGES
# ============================================
echo ""
print_step "Step 6: Syncing dotfiles repo..."

cd "$DOTFILES_DIR"

CURRENT_BRANCH=$(git branch --show-current)

if ! bash "$DOTFILES_DIR/bin/dotfiles-toggle" --enabled auto-commit; then
    print_warning "auto-commit is toggled off (dotfiles toggle auto-commit) — leaving changes uncommitted"
elif [[ "$CURRENT_BRANCH" != "main" ]]; then
    print_warning "On branch '$CURRENT_BRANCH' — skipping auto-commit/push (only runs on main)"
elif [[ -n $(git status -s) ]]; then
    # Publish only the files this script updates itself. Anything else in the
    # tree is someone's unfinished work, and this repo is public. The commit
    # names its paths so that work stays put even if it is already staged.
    # Comment-only or whitespace-only package edits are churn, not a snapshot.
    SNAPSHOT_FILES=()
    for f in Brewfile .config/mise/config.toml; do
        # grep -q reads a process substitution, not the end of the pipe: it
        # leaves at the first line, the greps before it die of a broken
        # pipe once the diff outgrows the pipe buffer, and under pipefail
        # that read as "no change", so a large package change was never
        # committed.
        if grep -q . < <(git diff HEAD -- "$f" | grep -E '^[+-][^+-]' | grep -vE '^[+-]\s*(#|$)'); then
            SNAPSHOT_FILES+=("$f")
        fi
    done
    # The personal tap's recipes are written by `dotfiles tap check` and
    # `dotfiles tap update` (step 2). A newly kept package is a new file, so
    # stage the folder first: a commit naming an untracked path fails.
    if [[ -n $(git status --porcelain -- homebrew-tap) ]]; then
        git add -A -- homebrew-tap
        SNAPSHOT_FILES+=(homebrew-tap)
    fi
    # docs/PACKAGE_CATALOG.md is generated from the Brewfile and CI fails
    # when it lags, so a Brewfile change ships with a rebuilt catalog;
    # --fetch adds descriptions for packages that have none yet.
    if [[ " ${SNAPSHOT_FILES[*]} " == *" Brewfile "* && -f scripts/catalog/build-catalog.py \
        && -f docs/PACKAGE_CATALOG.md ]] && command -v python3 >/dev/null 2>&1; then
        if python3 scripts/catalog/build-catalog.py --fetch >/dev/null 2>&1; then
            for f in docs/PACKAGE_CATALOG.md scripts/catalog/meta; do
                if [[ -n $(git status --porcelain -- "$f") ]]; then
                    SNAPSHOT_FILES+=("$f")
                fi
            done
        else
            print_warning "Could not rebuild docs/PACKAGE_CATALOG.md; run: python3 scripts/catalog/build-catalog.py --fetch"
        fi
    fi

    if [[ ${#SNAPSHOT_FILES[@]} -gt 0 ]]; then
        CHANGES=$(git diff HEAD --stat -- "${SNAPSHOT_FILES[@]}" | tail -1)
        git commit -m "snapshot: system state

$CHANGES" -- "${SNAPSHOT_FILES[@]}"
        git push origin main
        print_success "Changes pushed to repo"
    else
        print_success "No package changes — skipping snapshot commit"
    fi

    LEFT_BEHIND=$(git status --short)
    if [[ -n "$LEFT_BEHIND" ]]; then
        print_warning "Left uncommitted, commit these yourself:"
        echo "$LEFT_BEHIND"
    fi
else
    print_success "Repo already in sync"
fi

# ============================================
# UPDATE COMPLETE
# ============================================
# Refresh the cache behind the login notice so the next shell does not
# announce the commits and packages this run just applied.
bash "$DOTFILES_DIR/bin/dotfiles-update-available" --quiet >/dev/null 2>&1 || true

if [[ ${#FAILED_STEPS[@]} -gt 0 ]]; then
    echo ""
    _failed=$(printf '%s, ' "${FAILED_STEPS[@]}")
    print_error "Finished, but these steps failed: ${_failed%, }"
    echo "  Everything else ran. Their output is in the transcript."
    exit 1
fi

echo ""
echo "  =========================================="
echo "  Update Complete!"
echo "  =========================================="
echo ""
echo "   Restart your terminal or run: source ~/.zshrc"
if [[ -n "$_aerospace_relaunch" ]]; then
    echo "   $_aerospace_relaunch"
fi
echo "   Transcript: $UPDATE_LOG"
echo ""
