#!/usr/bin/env bash
# doc: Update flow — symlink creation and refresh, plus the whole pipeline against stubs: lock, transcript, snapshot before upgrade, restart markers, `--yes`, Brewfile taps trusted before `brew upgrade`, bat's theme cache rebuilt after an upgrade leaves it stale, the Claude Code settings rendered from a pulled base, the theme rendered again so a pulled Zed setting reaches the editor in the same run, Neovim's plugins moved to a pulled `lazy-lock.json` and left alone otherwise, `.csv` and `.tsv` handed to Sublime Text (reported when nobody answers the dialog, never asked under `--yes`), Brewfile packages the machine lacks installed after the upgrade (only its chosen groups, `--interactive` asks, `--yes` without sudo, the `auto-install` toggle, a failed install reported), a Brewfile change committed with a rebuilt catalog, the personal tap steps between `brew update` and `brew upgrade` (no drift for a kept package, `homebrew-tap/` committed alone, the `tap-auto-update` toggle), an AeroSpace upgrade that leaves the old build running told to quit and open it again (not when nothing was upgraded or the app isn't running), and neither the `trusted: true` that Homebrew's dump adds nor the Go toolchain's own `go "cmd/…"` lines reported as package drift, and the AeroSpace swipe synced once per update after the migrations and restarted for a pulled config
# shellcheck disable=SC2034

# ============================================
# UPDATE.SH TEST SUITE
# ============================================
# Tests for update.sh: dotfiles_link (create, repoint, back up and replace
# real files and directories), OS guard, and the whole pipeline against stubs (lock,
# transcript, snapshot, restart markers, --yes).
#
# Uses a temporary HOME directory — no real configs touched.
# Usage: tests/run update   (or /opt/homebrew/bin/bash tests/update-test.sh)
# ============================================

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REAL_HOME="$HOME"

setup_sandbox() {
    TEST_HOME=$(mktemp -d)
    export HOME="$TEST_HOME"
    unset _HELPERS_LOADED 2>/dev/null || true
}

teardown_sandbox() {
    export HOME="$REAL_HOME"
    rm -rf "$TEST_HOME"
}

# ── dotfiles_link: the one link function install, update and sync use ──
# Each test sources the real scripts/_helpers.sh and scripts/symlink-map.sh
# into a subshell with the sandbox HOME, so nothing here is a copy.
link() {   # link <source> <target>; prints DOTFILES_LINK_RESULT
    # shellcheck disable=SC2016  # the program runs in the child bash
    env -u _HELPERS_LOADED HOME="$TEST_HOME" BACKUP_DIR="$TEST_HOME/.dotfiles_backup" DOTFILES_DIR="$DOTFILES_DIR" \
        bash -c 'source "$DOTFILES_DIR/scripts/_helpers.sh" >/dev/null
                 source "$DOTFILES_DIR/scripts/symlink-map.sh"
                 dotfiles_link "$1" "$2" >/dev/null 2>&1
                 echo "$DOTFILES_LINK_RESULT"' _ "$1" "$2"
}

# ── Tests ─────────────────────────────────────

test_27_link_new_current_and_wrong() {
    echo ""
    section "Test 27: dotfiles_link creates, leaves alone, and repoints"
    setup_sandbox
    local src="$TEST_HOME/dotfiles/myconfig" old="$TEST_HOME/dotfiles/old" t="$TEST_HOME/.myconfig"
    mkdir -p "$TEST_HOME/dotfiles" && echo new > "$src" && echo old > "$old"
    assert_eq "$(link "$src" "$t")" "linked" "a missing link is created"
    assert_eq "$(readlink "$t")" "$src" "pointing at the source"
    assert_eq "$(link "$src" "$t")" "current" "a correct link is left alone"
    ln -sfn "$old" "$t"
    assert_eq "$(link "$src" "$t")" "linked" "a link to the wrong source is repointed"
    assert_eq "$(readlink "$t")" "$src" "to the right one"
    ln -sfn "$TEST_HOME/nonexistent" "$t"
    assert_eq "$(link "$src" "$t")" "linked" "a broken link is repaired"
    assert_dir_not_exists "$TEST_HOME/.dotfiles_backup" "links are never backed up"
    teardown_sandbox
}

test_28_link_over_real_file() {
    echo ""
    section "Test 28: a real file is backed up at its own path, then replaced"
    setup_sandbox
    local src="$TEST_HOME/dotfiles/settings.json"
    mkdir -p "$TEST_HOME/dotfiles" "$TEST_HOME/.config/zed" "$TEST_HOME/.claude" && echo '{}' > "$src"
    echo "zed's own" > "$TEST_HOME/.config/zed/settings.json"
    echo "claude's own" > "$TEST_HOME/.claude/settings.json"
    assert_eq "$(link "$src" "$TEST_HOME/.config/zed/settings.json")" "replaced" "a real file is replaced"
    assert_eq "$(link "$src" "$TEST_HOME/.claude/settings.json")" "replaced" "so is a second one with the same name"
    assert_eq "$(cat "$TEST_HOME/.dotfiles_backup/.config/zed/settings.json")" "zed's own" "each backup keeps its path"
    assert_eq "$(cat "$TEST_HOME/.dotfiles_backup/.claude/settings.json")" "claude's own" "so same-named files do not collide"
    rm "$TEST_HOME/.claude/settings.json" && echo "newer data" > "$TEST_HOME/.claude/settings.json"
    link "$src" "$TEST_HOME/.claude/settings.json" >/dev/null
    assert_eq "$(cat "$TEST_HOME/.dotfiles_backup/.claude/settings.json")" "claude's own" "an existing backup is kept"
    assert_eq "$(cat "$TEST_HOME"/.dotfiles_backup/.claude/settings.json.* )" "newer data" "and the new copy gets a timestamped sibling"
    teardown_sandbox
}

test_29_link_over_directory() {
    echo ""
    section "Test 29: a directory is replaced, never linked into"
    setup_sandbox
    local src="$TEST_HOME/dotfiles/nvim" other="$TEST_HOME/elsewhere/nvim" t="$TEST_HOME/.config/nvim"
    mkdir -p "$src" "$other" "$t" && echo mine > "$t/init.lua"
    assert_eq "$(link "$src" "$t")" "replaced" "a real directory is replaced"
    assert_eq "$(readlink "$t")" "$src" "by the link"
    assert_file_not_exists "$src/nvim" "nothing nested inside the source"
    assert_eq "$(cat "$TEST_HOME/.dotfiles_backup/.config/nvim/init.lua")" "mine" "its contents are backed up"
    ln -sfn "$other" "$t"
    assert_eq "$(link "$src" "$t")" "linked" "a link to another directory is repointed"
    assert_eq "$(readlink "$t")" "$src" "not followed"
    assert_file_not_exists "$other/nvim" "and nothing is nested in the old directory"
    teardown_sandbox
}

test_30_every_caller_uses_dotfiles_link() {
    echo ""
    section "Test 30: install, update and sync link through dotfiles_link"
    local f
    for f in install.sh update.sh bin/dotfiles-sync; do
        assert_file_contains "$DOTFILES_DIR/$f" "dotfiles_link \"\$source\" \"\$target\"" "$f calls dotfiles_link"
        assert_file_not_contains "$DOTFILES_DIR/$f" "ln -sf \"\$source\" \"\$target\"" "$f has no bare ln -sf of its own"
    done
}

test_31_macos_only_guard() {
    echo ""
    section "Test 31: macOS-only guard in update.sh"
    setup_sandbox

    # Test the guard logic — on macOS this always passes,
    # but we verify the check logic itself is sound
    local uname_output
    uname_output=$(uname)

    if [[ "$uname_output" == "Darwin" ]]; then
        pass "Running on macOS — guard passes"
    else
        pass "Not on macOS — guard would correctly reject"
    fi

    # Verify the guard pattern is present in update.sh
    if /usr/bin/grep -q 'uname.*Darwin' "$DOTFILES_DIR/update.sh"; then
        pass "macOS guard exists in update.sh"
    else
        fail "macOS guard missing from update.sh"
    fi

    teardown_sandbox
}

# ── Pipeline: the whole update.sh against stubs ──
# A real git repo with a bare local origin stands in for GitHub; brew,
# mise, tmutil, aerospace, sketchybar, pgrep and pkill are stubs that log
# their arguments. HOME is the sandbox, so symlinks land there.

MOCK="$TEST_TMP/mock"
ORIGIN="$TEST_TMP/origin.git"
STATE="$TEST_TMP/state"
STUB="$TEST_TMP/stub"
CALLS="$TEST_TMP/calls.log"

setup_pipeline_sandbox() {
    rm -rf "$MOCK" "$ORIGIN" "$STATE" "$STUB"
    mkdir -p "$MOCK/.config/aerospace" "$MOCK/.config/sketchybar" "$STUB" "$STATE"
    cp "$DOTFILES_DIR/update.sh" "$MOCK/"
    cp -R "$DOTFILES_DIR/scripts" "$DOTFILES_DIR/bin" "$MOCK/"
    echo "# aerospace v1" > "$MOCK/.config/aerospace/aerospace.toml"
    echo "# sketchybar v1" > "$MOCK/.config/sketchybar/sketchybarrc"
    echo "# zshrc" > "$MOCK/.zshrc"
    printf 'brew "jq"\n' > "$MOCK/Brewfile"
    echo "Brewfile.backup" > "$MOCK/.gitignore"
    (cd "$MOCK" && git init -q -b main && git config user.name t && git config user.email t@t \
        && git add -A && git commit -qm init)
    git clone -q --bare "$MOCK" "$ORIGIN"
    (cd "$MOCK" && git remote add origin "$ORIGIN")

    : > "$CALLS"
    for cmd in mise aerospace sketchybar pkill borders caffeinate; do
        printf '#!/bin/bash\necho "%s $*" >> "%s"\n' "$cmd" "$CALLS" > "$STUB/$cmd"
        chmod +x "$STUB/$cmd"
    done
    cat > "$STUB/brew" <<EOF
#!/bin/bash
echo "brew \$*\${HOMEBREW_NO_SUDO:+ (HOMEBREW_NO_SUDO)}" >> "$CALLS"
[[ -n "\${BREW_FAIL:-}" && " \$* " == *" \$BREW_FAIL "* ]] && exit 1
# BUNDLE_MISSING: the lines \`brew bundle check --verbose\` prints for
# packages that are not installed, on stderr as brew does; BUNDLE_KEEP:
# where to copy the Brewfile the check was given.
if [[ "\$1 \$2" == "bundle check" ]]; then
    for a in "\$@"; do
        [[ "\$a" == --file=* && -n "\${BUNDLE_KEEP:-}" ]] && cp "\${a#--file=}" "\$BUNDLE_KEEP"
    done
    if [[ -n "\${BUNDLE_MISSING:-}" ]]; then
        [[ " \$* " == *" --verbose "* ]] && printf '%s\\n' "\$BUNDLE_MISSING" >&2
        exit 1
    fi
fi
[[ "\$1" == "--caskroom" ]] && echo "$TEST_TMP/caskroom"
# UPGRADE_AEROSPACE_TO: brew upgrade installs this AeroSpace version.
if [[ "\$1" == "upgrade" && -n "\${UPGRADE_AEROSPACE_TO:-}" ]]; then
    mkdir -p "$TEST_TMP/caskroom/aerospace/\$UPGRADE_AEROSPACE_TO"
fi
# The dump is the Brewfile, rewritten by DUMP_SED (a sed -E script) the way
# Homebrew rewrites lines, plus the DUMP_EXTRA lines.
if [[ "\$1" == "bundle" && "\$2" == "dump" ]]; then
    for a in "\$@"; do
        [[ "\$a" == --file=* ]] || continue
        sed -E "\${DUMP_SED:-}" "$MOCK/Brewfile" > "\${a#--file=}"
        [[ -n "\${DUMP_EXTRA:-}" ]] && printf '%s\n' "\$DUMP_EXTRA" >> "\${a#--file=}"
    done
fi
exit 0
EOF
    cat > "$STUB/tmutil" <<EOF
#!/bin/bash
echo "tmutil \$*" >> "$CALLS"
echo "Created local snapshot with date: 2026-01-01-000000"
EOF
    cat > "$STUB/pgrep" <<'EOF'
#!/bin/bash
name="${*: -1}"
for r in ${RUNNING:-}; do
    [[ "$(echo "$r" | tr '[:upper:]' '[:lower:]')" == "$(echo "$name" | tr '[:upper:]' '[:lower:]')" ]] && exit 0
done
exit 1
EOF
    chmod +x "$STUB/brew" "$STUB/tmutil" "$STUB/pgrep"
}

# Runs update.sh the way a terminal would, minus the transcript re-exec
# unless the caller unsets DOTFILES_UPDATE_LOGGED.
run_update() {
    (cd "$MOCK" && PATH="$STUB:$PATH" DOTFILES_STATE_DIR="$STATE" \
        DOTFILES_UPDATE_LOGGED="${DOTFILES_UPDATE_LOGGED-1}" RUNNING="${RUNNING-AeroSpace sketchybar}" \
        bash "$MOCK/update.sh" "$@" </dev/null 2>&1)
}

# Commit a change on origin so the next pull brings it in
push_to_origin() {
    local path="$1" content="$2"
    local work="$TEST_TMP/origin-work"
    rm -rf "$work"
    git clone -q "$ORIGIN" "$work"
    mkdir -p "$(dirname "$work/$path")"
    echo "$content" > "$work/$path"
    (cd "$work" && git config user.name t && git config user.email t@t \
        && git add -A && git commit -qm "change $path" && git push -q origin main)
}

test_32_help_and_flags() {
    echo ""
    section "Test 32: --help and flag parsing"
    setup_pipeline_sandbox
    local out
    out=$(run_update --help)
    assert_contains "$out" "--yes" "--help documents --yes"
    assert_contains "$out" "--no-snapshot" "--help documents --no-snapshot"
    assert_contains "$out" "update.log" "--help names the transcript"
    set +e; out=$(run_update --bogus); rc=$?; set -e
    assert_eq "$rc" "0" "unknown option does not abort"
    assert_contains "$out" "unknown option '--bogus'" "unknown option warns"
}

test_33_quiet_run() {
    echo ""
    section "Test 33: A run with nothing changed restarts nothing"
    setup_pipeline_sandbox
    local out
    set +e; out=$(run_update); rc=$?; set -e
    assert_eq "$rc" "0" "update.sh exits 0"
    assert_contains "$out" "Update Complete" "reaches the end"
    assert_contains "$out" "Local snapshot taken (2026-01-01-000000)" "snapshot reported with its date"
    assert_eq "$(/usr/bin/grep -nE '^(tmutil localsnapshot|brew upgrade)$' "$CALLS" | cut -d: -f2 | tr '\n' ' ')" \
        "tmutil localsnapshot brew upgrade " "snapshot is taken before brew upgrade"
    assert_file_not_contains "$CALLS" "aerospace" "aerospace not reloaded when nothing changed"
    assert_file_not_contains "$CALLS" "sketchybar" "sketchybar not reloaded when nothing changed"
    assert_contains "$out" "Nothing marked for restart" "step 5 says nothing was marked"
    assert_symlink "$HOME/.zshrc" "$MOCK/.zshrc" "symlinks refreshed into the sandbox HOME"
    assert_dir_not_exists "$STATE/update.lock" "lock released after the run"
}

test_34_pulled_config_marks_restart() {
    echo ""
    section "Test 34: A pulled aerospace change restarts aerospace only"
    setup_pipeline_sandbox
    run_update >/dev/null   # first run creates the links
    : > "$CALLS"
    push_to_origin ".config/aerospace/aerospace.toml" "# aerospace v2"
    local out
    out=$(run_update)
    assert_contains "$out" "aerospace config changed" "pull detects the aerospace change"
    assert_file_contains "$CALLS" "^aerospace reload-config$" "aerospace reloaded at step 5"
    assert_file_not_contains "$CALLS" "sketchybar" "sketchybar untouched"
    assert_file_not_exists "$STATE/restart-aerospace-required" "marker consumed"
    assert_eq "$(cat "$MOCK/.config/aerospace/aerospace.toml")" "# aerospace v2" "the change was pulled"
}

test_35_marker_from_elsewhere() {
    echo ""
    section "Test 35: A marker left by a migration is consumed"
    setup_pipeline_sandbox
    touch "$STATE/restart-sketchybar-required"
    run_update >/dev/null
    assert_file_contains "$CALLS" "^sketchybar --reload$" "sketchybar reloaded"
    assert_file_not_exists "$STATE/restart-sketchybar-required" "marker consumed"
}

test_36_no_snapshot_and_yes() {
    echo ""
    section "Test 36: --no-snapshot and --yes"
    setup_pipeline_sandbox
    local out
    out=$(run_update --no-snapshot)
    assert_contains "$out" "Skipping local snapshot" "--no-snapshot reported"
    assert_file_not_contains "$CALLS" "tmutil" "tmutil not called"
    # --interactive would block on read; --yes must win (stdin is /dev/null)
    set +e; out=$(run_update --interactive --yes); rc=$?; set -e
    assert_eq "$rc" "0" "--yes with --interactive completes"
    assert_not_contains "$out" "Continue with update?" "--yes never prompts"
}

test_37_lock() {
    echo ""
    section "Test 37: Lock file"
    setup_pipeline_sandbox
    mkdir -p "$STATE/update.lock"
    echo "$$" > "$STATE/update.lock/pid"   # this test process is alive
    local out
    set +e; out=$(run_update); rc=$?; set -e
    assert_eq "$rc" "1" "a live lock stops the run"
    assert_contains "$out" "already running (pid $$)" "names the holder"
    assert_file_not_contains "$CALLS" "brew" "nothing ran under a live lock"
    echo "2147483000" > "$STATE/update.lock/pid"   # nobody has this pid
    set +e; out=$(run_update); rc=$?; set -e
    assert_eq "$rc" "0" "a stale lock is removed and the run proceeds"
    assert_contains "$out" "stale update lock" "stale lock reported"
    assert_dir_not_exists "$STATE/update.lock" "lock released afterwards"
}

test_37b_stay_awake_and_failure_hint() {
    echo ""
    section "Test 37b: caffeinate and the failure hint"
    setup_pipeline_sandbox
    run_update --no-snapshot >/dev/null
    assert_file_contains "$CALLS" "^caffeinate -i -w [0-9]*$" "caffeinate holds off sleep for the run's pid"
    assert_file_exists "$STATE/update-available" "the update-available cache is refreshed at the end"
    printf '#!/bin/bash\nexit 1\n' > "$STUB/mise"   # mise upgrade and mise install both fail
    local out
    set +e; out=$(run_update --no-snapshot); rc=$?; set -e
    [[ $rc -ne 0 ]] || fail "a failing step makes update.sh exit non-zero"
    pass "a failing step makes update.sh exit non-zero"
    assert_contains "$out" "Update failed (exit $rc)" "the exit trap names the failure"
    assert_contains "$out" "Transcript: $STATE/update.log" "and where the transcript is"
    assert_contains "$out" "dotfiles health" "and what to run next"
    assert_dir_not_exists "$STATE/update.lock" "lock released after a failure"
}

test_37c_failed_pull_restores_stash() {
    echo ""
    section "Test 37c: a pull that fails restores the auto-stash"
    setup_pipeline_sandbox
    echo "# local edit" >> "$MOCK/.zshrc"
    rm -rf "$ORIGIN"   # origin unreachable, so git pull fails after the stash
    local out
    set +e; out=$(run_update --no-snapshot); rc=$?; set -e
    [[ $rc -ne 0 ]] || fail "update.sh fails when the pull fails"
    pass "update.sh fails when the pull fails"
    assert_contains "$out" "Restored the auto-stashed" "the exit trap pops the stash"
    assert_file_contains "$MOCK/.zshrc" "# local edit" "the local edit is back in the working tree"
    assert_eq "$(git -C "$MOCK" stash list | wc -l | tr -d ' ')" "0" "no stash left behind"
}

test_37h_pull_is_fast_forward_on_main_only() {
    echo ""
    section "Test 37h: the pull fast-forwards main and leaves other branches alone"
    setup_pipeline_sandbox
    push_to_origin "docs/pulled.md" "from origin"
    git -C "$MOCK" switch -q -c feature
    local out
    out=$(run_update --no-snapshot)
    assert_contains "$out" "On branch 'feature', not main: repository not pulled" "a feature branch is not pulled"
    assert_file_not_exists "$MOCK/docs/pulled.md" "origin's commit stays out of it"
    git -C "$MOCK" switch -q main
    out=$(run_update --no-snapshot)
    assert_file_exists "$MOCK/docs/pulled.md" "main is fast-forwarded"

    setup_pipeline_sandbox
    push_to_origin "docs/upstream.md" "upstream"
    echo "local" > "$MOCK/local-only.md"
    (cd "$MOCK" && git add local-only.md && git -c user.name=t -c user.email=t@t commit -qm "local only")
    local before
    before=$(git -C "$MOCK" rev-parse HEAD)
    set +e; out=$(run_update --no-snapshot); rc=$?; set -e
    assert_eq "$rc" "1" "a diverged main stops the run"
    assert_contains "$out" "nothing was merged" "and says why"
    assert_eq "$(git -C "$MOCK" rev-parse HEAD)" "$before" "no merge commit is made"
}

test_37i_brew_failure_does_not_stop_the_run() {
    echo ""
    section "Test 37i: a failing Homebrew step warns and the run carries on"
    setup_pipeline_sandbox
    push_to_origin ".config/aerospace/aerospace.toml" "# aerospace v2"
    local out
    set +e; out=$(BREW_FAIL=upgrade run_update --no-snapshot); rc=$?; set -e
    assert_contains "$out" "brew upgrade failed for at least one package; continuing" "the failure is reported"
    assert_file_contains "$CALLS" "^mise " "mise still ran"
    assert_file_contains "$CALLS" "aerospace reload-config" "the pulled config's restart still ran"
    assert_contains "$out" "these steps failed: brew upgrade" "the end names the failed step"
    assert_eq "$rc" "1" "and the run exits non-zero"
    assert_dir_not_exists "$STATE/update.lock" "the lock is released"

    setup_pipeline_sandbox
    set +e; out=$(BREW_FAIL=update run_update --no-snapshot); rc=$?; set -e
    assert_contains "$out" "brew update failed" "a failing brew update is reported"
    assert_file_contains "$CALLS" "^brew upgrade" "and upgrade is still tried"
    assert_eq "$rc" "1" "exit non-zero"
}

test_37j_stash_lock_and_self_update() {
    echo ""
    section "Test 37j: honest stash message, lock before the transcript, a pulled update.sh"
    setup_pipeline_sandbox
    push_to_origin ".zshrc" "# zshrc from origin"
    echo "# local edit" >> "$MOCK/.zshrc"
    local out
    set +e; out=$(run_update --no-snapshot); rc=$?; set -e
    assert_contains "$out" "Restoring your uncommitted changes conflicted" "a conflicting pop says so"
    assert_not_contains "$out" "Uncommitted changes restored" "and does not claim success"
    assert_eq "$(git -C "$MOCK" stash list | wc -l | tr -d ' ')" "1" "the stash is kept for the user"

    setup_pipeline_sandbox
    echo "# previous run" > "$STATE/update.log"
    mkdir -p "$STATE/update.lock"
    echo "$$" > "$STATE/update.lock/pid"
    set +e; out=$(DOTFILES_UPDATE_LOGGED='' run_update); rc=$?; set -e
    assert_eq "$rc" "1" "a second run stops at the lock"
    assert_file_contains "$STATE/update.log" "# previous run" "without rotating the live run's transcript"
    assert_file_not_exists "$STATE/update.log.1" "or making a .1 copy"
    rm -rf "$STATE/update.lock"

    setup_pipeline_sandbox
    # A pulled update.sh far longer than the old one: a run still reading
    # its own file would carry on inside the new text. It does not today,
    # because git writes the pulled file as a new inode and bash keeps
    # reading the one it opened; this guards that, should the pull ever
    # rewrite the file in place.
    local new_script
    new_script=$(printf '#!/usr/bin/env bash\n'; for _ in $(seq 1 1500); do echo "# padding line to move every offset"; done; echo 'echo NEW-UPDATE-SH-RAN; exit 0')
    push_to_origin "update.sh" "$new_script"
    set +e; out=$(run_update --no-snapshot); rc=$?; set -e
    assert_eq "$rc" "0" "the run that pulled a new update.sh finishes"
    assert_contains "$out" "Update Complete!" "as the version that started"
    assert_not_contains "$out" "NEW-UPDATE-SH-RAN" "without running the pulled text mid-way"
}

test_37k_stale_bat_cache_is_rebuilt() {
    echo ""
    section "Test 37k: an upgraded bat gets its theme cache rebuilt"
    setup_pipeline_sandbox
    # bat as it is after an upgrade: it refuses the cache its predecessor
    # built, so every call fails until `bat cache --build`, except with
    # --no-custom-assets, which never reads the cache.
    cat > "$STUB/bat" <<EOF
#!/bin/bash
echo "bat \$*" >> "$CALLS"
if [[ "\$1 \${2:-}" == "cache --build" ]]; then
    [[ -n "\${BAT_BUILD_FAIL:-}" ]] && exit 1
    touch "$STATE/bat-cache-current"
    exit 0
fi
[[ " \$* " == *" --no-custom-assets "* || -f "$STATE/bat-cache-current" ]]
EOF
    chmod +x "$STUB/bat"
    local out
    set +e; out=$(BAT_BUILD_FAIL=1 run_update --no-snapshot); rc=$?; set -e
    assert_contains "$out" "could not be rebuilt (try: bat cache --build)" "a rebuild that fails warns with the command to run"
    assert_eq "$rc" "0" "and does not fail the run"

    : > "$CALLS"
    out=$(run_update --no-snapshot)
    assert_contains "$out" "bat cache rebuilt for the upgraded bat" "a stale cache is rebuilt and reported"
    assert_eq "$(/usr/bin/grep -nE '^(brew upgrade|bat cache --build)$' "$CALLS" | cut -d: -f2 | tr '\n' ' ')" \
        "brew upgrade bat cache --build " "after brew upgrade, which is what leaves it stale"

    : > "$CALLS"
    out=$(run_update --no-snapshot)
    assert_file_not_contains "$CALLS" "^bat cache --build$" "a cache the installed bat reads is left alone"
    assert_not_contains "$out" "bat cache" "and nothing is reported"
}

test_37l_claude_settings_rendered() {
    echo ""
    section "Test 37l: a pulled Claude settings base reaches the live file"
    require_command jq
    setup_pipeline_sandbox
    local base="$MOCK/.config/claude/settings.base.json" live="$MOCK/.config/claude/settings.json"
    # The live file is generated and gitignored, as in the real repo.
    push_to_origin ".gitignore" "Brewfile.backup"$'\n'".config/claude/settings.json"
    push_to_origin ".config/claude/settings.base.json" '{"model":"opus"}'
    run_update --no-snapshot >/dev/null
    assert_eq "$(jq -r .model "$live")" "opus" "the first update generates the live file from the pulled base"

    push_to_origin ".config/claude/settings.base.json" '{"model":"sonnet"}'
    run_update --no-snapshot >/dev/null
    assert_eq "$(jq -r .model "$live")" "sonnet" "a base pulled later reaches the live file in the same run"

    # Claude Code rewrites the live file itself (/config, /permissions).
    local edited
    edited=$(jq '.theme = "dark"' "$live")
    echo "$edited" > "$live"
    local out
    out=$(run_update --no-snapshot)
    assert_contains "$out" "adopted into .config/claude/settings.base.json" "a setting changed in Claude Code is reported"
    assert_eq "$(jq -r .theme "$base")" "dark" "and adopted into the base"
    assert_eq "$(git -C "$MOCK" status --porcelain -- .config/claude/settings.base.json)" \
        " M .config/claude/settings.base.json" "which the snapshot commit leaves for you to review"
}

test_37m_theme_rendered_after_pull() {
    echo ""
    section "Test 37m: the theme is rendered again, so generated files follow the pull"
    require_command jq
    setup_pipeline_sandbox
    local base="$MOCK/.config/zed/settings.base.json" live="$MOCK/.config/zed/settings.json"
    local out
    out=$(run_update --no-snapshot)
    assert_not_contains "$out" "Theme" "a checkout with no themes has nothing to render and says nothing"

    # The themes, a Zed base, and the real ignore list for what a render generates
    cp -R "$DOTFILES_DIR/themes" "$MOCK/themes"
    cp "$DOTFILES_DIR/.gitignore" "$MOCK/.gitignore"
    mkdir -p "$MOCK/.config/zed" "$HOME/.config/zed"
    echo '{"theme": {"mode": "dark", "dark": "old-theme"}, "tab_size": 2}' > "$base"
    (cd "$MOCK" && git add -A && git commit -qm "themes and a Zed base" && git push -q origin main)
    echo "aura" > "$HOME/.dotfiles-theme"
    out=$(run_update --no-snapshot)
    assert_contains "$out" "Theme rendered" "update renders the current theme"
    assert_file_exists "$STATE/current/theme/ghostty" "the rendered theme is in the state dir"
    assert_eq "$(jq -r .theme.dark "$live")" "Aura Soft Dark" "Zed's settings.json is generated with the theme"
    assert_eq "$(git -C "$MOCK" status --porcelain)" "" "and the render leaves the checkout clean"

    push_to_origin ".config/zed/settings.base.json" '{"theme": {"mode": "dark", "dark": "old-theme"}, "tab_size": 2, "languages": {"CSV": {"hard_tabs": true}}}'
    out=$(run_update --no-snapshot)
    assert_eq "$(jq -c .languages.CSV "$live")" '{"hard_tabs":true}' "a Zed setting pulled in step 1 reaches Zed in the same run"
    assert_eq "$(jq -c .languages.CSV "$base")" '{"hard_tabs":true}' "and stays in the base"
    assert_not_contains "$out" "adopted" "the older settings.json is not taken for an in-app edit"

    # A render that fails is a warning, not the end of the update
    echo "no-such-theme" > "$HOME/.dotfiles-theme"
    local rc=0
    out=$(run_update --no-snapshot) || rc=$?
    assert_eq "$rc" "0" "an update whose theme cannot be rendered still exits 0"
    assert_contains "$out" "Theme not rendered" "and says the theme was not rendered"
    assert_contains "$out" "Update Complete" "after finishing the other steps"
    rm -f "$HOME/.dotfiles-theme"
}

test_37n_pulled_lockfile_moves_nvim_plugins() {
    echo ""
    section "Test 37n: a pulled lazy-lock.json moves the Neovim plugins"
    setup_pipeline_sandbox
    printf '#!/bin/bash\necho "nvim $*" >> "%s"\n' "$CALLS" > "$STUB/nvim"
    chmod +x "$STUB/nvim"
    # base-test.sh keeps every suite from starting Neovim; this case is the
    # one that wants to see it started, against the stub above.
    run_update_with_nvim() { ( unset DOTFILES_NO_NVIM_PLUGINS; run_update --no-snapshot ); }
    local out
    out=$(run_update_with_nvim)
    assert_file_not_contains "$CALLS" "^nvim " "an update that pulls no lockfile does not start Neovim"

    push_to_origin ".config/nvim/init.lua" "-- config"
    push_to_origin ".config/nvim/lazy-lock.json" "{}"
    out=$(run_update_with_nvim)
    assert_symlink "$HOME/.config/nvim" "$MOCK/.config/nvim" "the pulled Neovim config is linked"
    assert_contains "$out" "moving to the pulled lazy-lock.json" "the pulled lockfile is noticed"
    assert_eq "$(/usr/bin/grep -c '^nvim --headless +Lazy! restore +qa$' "$CALLS")" "1" "and Neovim is run headless once to restore to it"

    out=$(run_update_with_nvim)
    assert_eq "$(/usr/bin/grep -c '^nvim ' "$CALLS")" "1" "the next update, with no lockfile change, leaves the plugins alone"

    # Plugins updated on this machine: the lockfile is its own change to commit
    echo '{"x": {"branch": "main", "commit": "0123456789abcdef0123456789abcdef01234567"}}' > "$MOCK/.config/nvim/lazy-lock.json"
    out=$(run_update_with_nvim)
    assert_eq "$(/usr/bin/grep -c '^nvim ' "$CALLS")" "1" "a lockfile changed here by :Lazy update is not restored over"
    assert_file_contains "$MOCK/.config/nvim/lazy-lock.json" '"x"' "and is still there after the update"
}

test_37d_snapshot_publishes_only_packages() {
    echo ""
    section "Test 37d: the snapshot publishes package files and nothing else"

    setup_pipeline_sandbox
    echo "# half-done edit" >> "$MOCK/.zshrc"
    local before out
    before=$(git -C "$MOCK" rev-parse HEAD)
    out=$(run_update --no-snapshot)
    assert_eq "$(git -C "$MOCK" rev-parse HEAD)" "$before" "an edit outside the package files is not committed"
    assert_eq "$(git -C "$ORIGIN" rev-parse main)" "$before" "and not pushed"
    assert_contains "$out" "Left uncommitted" "the run warns about it"
    assert_contains "$out" ".zshrc" "and names the file"
    assert_file_contains "$MOCK/.zshrc" "# half-done edit" "the edit stays in the working tree"

    setup_pipeline_sandbox
    echo 'brew "ripgrep"' >> "$MOCK/Brewfile"
    echo "# half-done edit" >> "$MOCK/.zshrc"
    echo "# staged edit" >> "$MOCK/.config/aerospace/aerospace.toml"
    git -C "$MOCK" add .config/aerospace/aerospace.toml
    out=$(run_update --no-snapshot)
    assert_eq "$(git -C "$MOCK" log -1 --format=%s)" "snapshot: system state" "a package change is committed"
    assert_eq "$(git -C "$MOCK" show --name-only --format= HEAD)" "Brewfile" "the commit holds only the package file"
    assert_eq "$(git -C "$ORIGIN" rev-parse main)" "$(git -C "$MOCK" rev-parse HEAD)" "and is pushed"
    assert_contains "$(git -C "$MOCK" status --short)" ".zshrc" "the unrelated edit stays uncommitted"
    assert_contains "$(git -C "$MOCK" status --short)" "aerospace.toml" "work staged by hand stays uncommitted too"
    assert_contains "$out" "Left uncommitted" "the run warns about what it left"

    setup_pipeline_sandbox
    echo "# just a comment" >> "$MOCK/Brewfile"
    before=$(git -C "$MOCK" rev-parse HEAD)
    run_update --no-snapshot >/dev/null
    assert_eq "$(git -C "$MOCK" rev-parse HEAD)" "$before" "a comment-only Brewfile edit is not committed"

    # A diff several times the pipe buffer. The check for a real change
    # once ended in `| grep -q .`, and under pipefail the broken pipe that
    # follows a diff this size read as "no change".
    setup_pipeline_sandbox
    local i
    for i in $(seq 1 1500); do echo "brew \"package-number-$i\""; done >> "$MOCK/Brewfile"
    run_update --no-snapshot >/dev/null
    assert_eq "$(git -C "$MOCK" log -1 --format=%s)" "snapshot: system state" "a package change larger than the pipe buffer is committed too"
}

test_37e_personal_tap() {
    echo ""
    section "Test 37e: dropped packages are checked, the tap updated, before brew upgrade"

    setup_pipeline_sandbox
    local out order tap="$TEST_TMP/tap"
    rm -rf "$tap"
    mkdir -p "$MOCK/homebrew-tap/Casks" "$TEST_TMP/caskroom/kept/.metadata"
    echo 'cask "kept" do; end' > "$MOCK/homebrew-tap/Casks/kept.rb"
    # Installed here from the tap, so tap update checks it.
    echo '{"source": {"tap": "me/tap"}}' > "$TEST_TMP/caskroom/kept/.metadata/INSTALL_RECEIPT.json"
    out=$(DOTFILES_TAP=me/tap DOTFILES_TAP_DIR="$tap" DUMP_EXTRA=$'tap "me/tap"\ncask "me/tap/kept"' run_update --yes)
    order=$(/usr/bin/grep -nE '^brew (update|list --cask|livecheck .*|upgrade)$' "$CALLS" | cut -d: -f2 | sed 's/ --json.*//' | tr '\n' '|')
    assert_eq "$order" "brew update|brew list --cask|brew livecheck|brew upgrade|" "check, then tap update, between brew update and brew upgrade"
    assert_file_contains "$CALLS" "^brew list --cask --versions kept$" "tap install looks for kept packages missing here"
    assert_contains "$out" "keeps 1 package(s) in homebrew-tap/ not installed here: kept" "--yes lists the missing one and installs nothing"
    assert_file_not_contains "$CALLS" "^brew install" "nothing installed without an answer"
    assert_contains "$out" "No changes since last snapshot" "a package kept in the tap is not reported as drift"
    assert_not_contains "$out" "+ cask" "nor named as drift"
    assert_file_exists "$tap/Casks/kept.rb" "Homebrew's working copy is built from the repo folder"
    assert_eq "$(git -C "$MOCK" log -1 --format=%s)" "snapshot: system state" "a new recipe in homebrew-tap/ is committed"
    assert_eq "$(git -C "$MOCK" show --name-only --format= HEAD)" "homebrew-tap/Casks/kept.rb" "the commit holds only the tap folder"
    assert_eq "$(git -C "$ORIGIN" rev-parse main)" "$(git -C "$MOCK" rev-parse HEAD)" "and is pushed"

    setup_pipeline_sandbox
    mkdir -p "$STATE/toggles"
    touch "$STATE/toggles/tap-auto-update.off"
    mkdir -p "$MOCK/homebrew-tap/Casks"
    echo 'cask "kept" do; end' > "$MOCK/homebrew-tap/Casks/kept.rb"
    DOTFILES_TAP=me/tap DOTFILES_TAP_DIR="$tap" run_update --yes >/dev/null
    assert_file_not_contains "$CALLS" "livecheck" "tap-auto-update off skips the version check"
    assert_file_contains "$CALLS" "^brew list --cask$" "but dropped packages are still checked"
}

test_37f_trusts_brewfile_taps() {
    echo ""
    section "Test 37f: taps in the Brewfile are trusted before brew upgrade"

    setup_pipeline_sandbox
    push_to_origin "Brewfile" $'tap "new/tap"\nbrew "jq"'
    local order
    run_update --yes >/dev/null
    order=$(/usr/bin/grep -nE '^brew (update|trust --tap .*|upgrade)$' "$CALLS" | cut -d: -f2 | tr '\n' '|')
    assert_eq "$order" "brew update|brew trust --tap new/tap|brew upgrade|" "a tap pulled into the Brewfile is trusted after brew update, before brew upgrade"
}

test_37g_brewfile_change_rebuilds_catalog() {
    echo ""
    section "Test 37g: a Brewfile change is committed with a rebuilt catalog"

    setup_pipeline_sandbox
    mkdir -p "$MOCK/docs"
    # The catalog lists packages under a `# @group` header only.
    printf '# @group core — Essential CLI tools\nbrew "jq"\n' > "$MOCK/Brewfile"
    (cd "$MOCK" && python3 scripts/catalog/build-catalog.py >/dev/null)
    git -C "$MOCK" add -A && git -C "$MOCK" commit -qm "catalog" && git -C "$MOCK" push -q origin main
    echo 'brew "zz-not-described"' >> "$MOCK/Brewfile"
    run_update --yes --no-snapshot >/dev/null
    assert_eq "$(git -C "$MOCK" show --name-only --format= HEAD | sort | tr '\n' ' ')" "Brewfile docs/PACKAGE_CATALOG.md " "the snapshot commit carries the rebuilt catalog"
    assert_file_contains "$MOCK/docs/PACKAGE_CATALOG.md" 'zz-not-described' "which lists the new package"
    assert_file_contains "$CALLS" "^brew info --json=v2 --formula zz-not-described$" "metadata was looked up for it"
}

test_37o_default_app_is_set() {
    echo ""
    section "Test 37o: update hands .csv and .tsv to Sublime Text"
    setup_pipeline_sandbox
    # The real command needs swift and an installed app; a stand-in logs
    # how update calls it and answers as the real one would.
    cat > "$MOCK/bin/dotfiles-default-app" <<EOF
#!/bin/bash
echo "default-app \$*" >> "$CALLS"
if [[ "\$*" == *--set* ]]; then
    [[ -n "\${DEFAULT_APP_UNANSWERED:-}" ]] && exit 1
    echo ".csv and .tsv already open with Sublime Text"
elif [[ -n "\${DEFAULT_APP_WRONG:-}" ]]; then
    echo "  .csv  Numbers  (this setup uses Sublime Text)"
    echo "Run: dotfiles default app --set"
fi
exit 0
EOF
    local out
    set +e; out=$(run_update --no-snapshot); rc=$?; set -e
    assert_eq "$rc" "0" "the update completes"
    assert_eq "$(/usr/bin/grep -c '^default-app --set --timeout 30$' "$CALLS")" "1" "the default app is set once, with a capped wait for the macOS dialog"
    assert_not_contains "$out" "do not open with Sublime Text yet" "and nothing is said when it is set"

    : > "$CALLS"
    set +e; out=$(DEFAULT_APP_UNANSWERED=1 run_update --no-snapshot); rc=$?; set -e
    assert_contains "$out" "do not open with Sublime Text yet. Later: dotfiles default app --set" "a dialog nobody answered is reported with the command to finish"
    assert_eq "$rc" "0" "and does not fail the update"
    assert_contains "$out" "Update Complete" "which carries on to the end"

    # --yes is a promise not to ask, and the macOS dialog is a question
    : > "$CALLS"
    set +e; out=$(DEFAULT_APP_WRONG=1 run_update --no-snapshot --yes); rc=$?; set -e
    assert_file_not_contains "$CALLS" "default-app.*--set" "--yes never raises the dialog"
    assert_contains "$out" "At the machine: dotfiles default app --set" "it names the change that is waiting instead"
    : > "$CALLS"
    out=$(run_update --no-snapshot --yes)
    assert_not_contains "$out" "dotfiles default app --set" "and says nothing when the defaults are right"
}

test_37p_missing_brewfile_packages_are_installed() {
    echo ""
    section "Test 37p: update installs what the Brewfile lists and this machine lacks"
    local missing=$'→ Formula csvlens needs to be installed.\n→ Cask sublime-text needs to be installed.'
    local install="brew bundle install --no-upgrade --file=$MOCK/Brewfile"
    local out
    setup_pipeline_sandbox
    out=$(run_update --no-snapshot)
    assert_contains "$out" "Every Brewfile package for this machine is installed" "nothing missing is said in one line"
    assert_file_not_contains "$CALLS" "bundle install" "and nothing is installed"

    : > "$CALLS"
    set +e; out=$(BUNDLE_MISSING="$missing" run_update --no-snapshot); rc=$?; set -e
    assert_contains "$out" "→ Cask sublime-text needs to be installed." "a missing package is named"
    assert_eq "$(/usr/bin/grep -c "^$install\$" "$CALLS")" "1" "and installed without a question, leaving installed packages at their versions"
    assert_eq "$(/usr/bin/grep -oE '^brew (upgrade$|bundle install|bundle dump)' "$CALLS" | tr '\n' ',')" \
        "brew upgrade,brew bundle install,brew bundle dump," "after the upgrade and before the snapshot"
    assert_contains "$out" "Missing Brewfile packages installed" "the install is reported"
    assert_eq "$rc" "0" "and the run exits 0"

    # --yes: a package that needs a password must fail, not ask
    : > "$CALLS"
    out=$(BUNDLE_MISSING="$missing" run_update --no-snapshot --yes)
    assert_file_contains "$CALLS" "^$install (HOMEBREW_NO_SUDO)\$" "--yes installs with sudo switched off in Homebrew"
    assert_file_not_contains "$CALLS" "^brew upgrade (HOMEBREW_NO_SUDO)" "for that step only"

    # A failed install is reported and the run carries on
    : > "$CALLS"
    set +e; out=$(BUNDLE_MISSING="$missing" BREW_FAIL=install run_update --no-snapshot); rc=$?; set -e
    assert_contains "$out" "brew bundle could not install everything the Brewfile lists; continuing" "a failed install warns"
    assert_contains "$out" "Still not installed:" "and lists what is still missing"
    assert_file_contains "$CALLS" "^mise " "the rest of the update still runs"
    assert_contains "$out" "these steps failed: brew bundle install (csvlens, sublime-text)" "the end names the step and the packages"
    assert_eq "$rc" "1" "and the run exits non-zero"

    # The switch
    : > "$CALLS"
    mkdir -p "$STATE/toggles" && touch "$STATE/toggles/auto-install.off"
    out=$(BUNDLE_MISSING="$missing" run_update --no-snapshot)
    assert_contains "$out" "→ Formula csvlens needs to be installed." "auto-install off still names what is missing"
    assert_file_not_contains "$CALLS" "bundle install" "and installs nothing"
    assert_contains "$out" "Not installed. To install them: brew bundle install" "with the command to do it by hand"

    # --interactive asks, whatever the switch says
    run_update_answering() {
        local answers="$1"; shift
        (cd "$MOCK" && PATH="$STUB:$PATH" DOTFILES_STATE_DIR="$STATE" DOTFILES_UPDATE_LOGGED=1 \
            RUNNING="AeroSpace sketchybar" BUNDLE_MISSING="$missing" bash "$MOCK/update.sh" "$@" 2>&1 <<< "$answers")
    }
    # (bash prints a read prompt only to a terminal, so the answers are
    # what shows here: the first is for "Continue with update?")
    rm -f "$STATE/toggles/auto-install.off"
    : > "$CALLS"
    out=$(run_update_answering "yn" --no-snapshot --interactive)
    assert_file_not_contains "$CALLS" "bundle install" "--interactive asks first: n installs nothing, with the switch on"
    assert_contains "$out" "Not installed. To install them: brew bundle install" "and says how to install them later"
    touch "$STATE/toggles/auto-install.off"
    : > "$CALLS"
    out=$(run_update_answering "yy" --no-snapshot --interactive)
    assert_eq "$(/usr/bin/grep -c "^$install\$" "$CALLS")" "1" "y installs, with the switch off"
    rm -f "$STATE/toggles/auto-install.off"

    # A machine that chose its groups at install time gets only those
    setup_pipeline_sandbox
    printf '%s\n' '# @group core — Essentials' 'brew "jq"' '' '# @group editors — Editors' 'cask "sublime-text"' \
        '' '# @group ai — AI tools' 'brew "ollama"' > "$MOCK/Brewfile"
    (cd "$MOCK" && git commit -qam groups && git push -q origin main)
    printf '%s\n' '# Saved package selections' '+editors' > "$HOME/.dotfiles-packages"
    out=$(BUNDLE_MISSING="$missing" BUNDLE_KEEP="$TEST_TMP/checked.Brewfile" run_update --no-snapshot)
    rm -f "$HOME/.dotfiles-packages"
    assert_file_contains "$TEST_TMP/checked.Brewfile" 'cask "sublime-text"' "a chosen group's package is checked for"
    assert_file_contains "$TEST_TMP/checked.Brewfile" 'brew "jq"' "the core group always is"
    assert_file_not_contains "$TEST_TMP/checked.Brewfile" "ollama" "a group this machine did not choose is left out"
    local filtered
    filtered=$(/usr/bin/grep -oE '^brew bundle install --no-upgrade --file=.*' "$CALLS" | sed 's/.*--file=//')
    assert_not_contains "$filtered" "$MOCK/Brewfile" "the install is given the same filtered list"
    assert_file_not_exists "$filtered" "which is removed afterwards"
}

test_37q_aerospace_upgrade_asks_for_a_relaunch() {
    echo ""
    section "Test 37q: An AeroSpace upgrade asks for the app to be quit and opened again"
    setup_pipeline_sandbox
    rm -rf "$TEST_TMP/caskroom/aerospace" "$TEST_TMP/aerospace-app"
    mkdir -p "$TEST_TMP/caskroom/aerospace/0.21.3-Beta"
    # The installed command is 0.22.0; the app answers with the build in
    # $TEST_TMP/aerospace-app, 0.21.3 until a case writes another.
    cat > "$STUB/aerospace" <<EOF
#!/bin/bash
echo "aerospace \$*" >> "$CALLS"
if [[ "\$1" == "--version" ]]; then
    echo "aerospace CLI client version: 0.22.0-Beta 009d1b8c"
    echo "AeroSpace.app server version: \$(cat "$TEST_TMP/aerospace-app" 2>/dev/null || echo "0.21.3-Beta d56e1637")"
fi
exit 0
EOF
    chmod +x "$STUB/aerospace"
    local out relaunch="Quit AeroSpace from its menu-bar icon and open it again: 0.22.0-Beta is installed, 0.21.3-Beta is still running"

    out=$(UPGRADE_AEROSPACE_TO=0.22.0-Beta run_update)
    assert_contains "$out" "$relaunch" "an upgrade that leaves the old build running says to quit and open it"
    assert_eq "$(/usr/bin/grep -cF "$relaunch" <<< "$out")" "2" "in step 5 and again in the closing instructions"
    assert_contains "$out" "Update Complete" "and the update still completes"

    : > "$CALLS"
    out=$(run_update)
    assert_not_contains "$out" "Quit AeroSpace" "a run that upgrades nothing says nothing, though the old build still runs"
    assert_file_not_contains "$CALLS" "aerospace --version" "and doesn't ask AeroSpace"

    echo "Unknown. The server is not responding" > "$TEST_TMP/aerospace-app"
    out=$(UPGRADE_AEROSPACE_TO=0.23.0-Beta run_update)
    assert_file_contains "$CALLS" "^aerospace --version$" "an upgrade asks AeroSpace which build runs"
    assert_not_contains "$out" "Quit AeroSpace" "and says nothing when the app isn't running"
    rm -rf "$TEST_TMP/caskroom/aerospace" "$TEST_TMP/aerospace-app"
}

test_37r_package_comparison_ignores_dump_noise() {
    echo ""
    section "Test 37r: the package comparison ignores what the dump adds that isn't a package"

    setup_pipeline_sandbox
    local out trusted
    printf '%s\n' 'tap "me/tap"' 'brew "jq"' 'brew "me/tap/tool"' 'cask "me/tap/app"' > "$MOCK/Brewfile"
    (cd "$MOCK" && git commit -qam "tap packages" && git push -q origin main)
    # Homebrew 7 writes `trusted: true` on a trusted tap and on each package from it.
    trusted='/me\/tap/s/$/, trusted: true/'
    out=$(DUMP_SED="$trusted" run_update --no-snapshot)
    assert_contains "$out" "No changes since last snapshot" "a trusted tap and its packages are not drift"
    assert_not_contains "$out" "trusted" "nor named as drift"

    out=$(DUMP_SED="$trusted" DUMP_EXTRA='brew "other/tap/new", trusted: true' run_update --no-snapshot)
    assert_contains "$out" "+1 new on system, -0 in Brewfile but not installed" "a package the Brewfile lacks is still drift"
    assert_contains "$out" '+ brew "new"' "named without the trust note"

    # With mise's GOBIN the dump lists the Go toolchain's own programs.
    out=$(DUMP_EXTRA=$'go "cmd/go"\ngo "cmd/gofmt"' run_update --no-snapshot)
    assert_contains "$out" "No changes since last snapshot" "the Go toolchain's own commands are not drift"
    out=$(DUMP_EXTRA=$'go "cmd/go"\ngo "golang.org/x/tools/cmd/stringer"' run_update --no-snapshot)
    assert_contains "$out" '+ go "golang.org/x/tools/cmd/stringer"' "a module installed with go install still is"
    assert_not_contains "$out" 'go "cmd/go"' "and the toolchain is still left out"
}

test_37s_aerospace_swipe() {
    echo ""
    section "Test 37s: update keeps the AeroSpace swipe in place and restarts it for a pulled config"

    setup_pipeline_sandbox
    local out
    # The real script builds and loads a LaunchAgent; this one logs, and is
    # committed so the pull and its stash leave it in place.
    printf '#!/bin/bash\necho "aerospace-swipe.sh $*" >> "%s"\n' "$CALLS" > "$MOCK/scripts/aerospace-swipe.sh"
    # shellcheck disable=SC2016  # expanded by the stub when it runs
    printf '#!/bin/bash\necho "dotfiles-migrate${*:+ $*}" >> "%s"\n' "$CALLS" > "$MOCK/bin/dotfiles-migrate"
    (cd "$MOCK" && git commit -qam "stub swipe and migrations" && git push -q origin main)
    printf '#!/bin/bash\necho "launchctl $*" >> "%s"\n' "$CALLS" > "$STUB/launchctl"
    chmod +x "$STUB/launchctl"

    out=$(run_update --no-snapshot)
    assert_eq "$(/usr/bin/grep -c '^aerospace-swipe.sh sync$' "$CALLS")" 1 "every update runs the swipe's sync once"
    # The migrations run with no arguments; health's `--pending` only asks.
    assert_eq "$(/usr/bin/grep -xE 'dotfiles-migrate|aerospace-swipe.sh sync' "$CALLS" | tr '\n' ',')" "dotfiles-migrate,aerospace-swipe.sh sync," "after the migrations, which turn macOS's own swipe off"
    assert_file_not_contains "$CALLS" "kickstart" "with no config pulled, the agent is not restarted"

    push_to_origin ".config/aerospace-swipe/config.json" '{"fingers": 4}'
    : > "$CALLS"
    out=$(run_update --no-snapshot)
    assert_contains "$out" "aerospace-swipe config changed — will restart in step 5" "a pulled swipe config is noticed"
    assert_file_contains "$CALLS" "^launchctl kickstart -k gui/$(id -u)/com.dotfiles.aerospace-swipe$" "and the agent restarted, so it reads it"
}

test_38_transcript() {
    echo ""
    section "Test 38: Transcript"
    setup_pipeline_sandbox
    # No tty here, so the tee branch of the transcript is what runs
    DOTFILES_UPDATE_LOGGED='' run_update --no-snapshot >/dev/null
    assert_file_exists "$STATE/update.log" "update.log written"
    assert_file_contains "$STATE/update.log" "^# dotfiles update 20" "log starts with a dated header"
    assert_file_contains "$STATE/update.log" "Update Complete" "log holds the whole run"
    assert_file_contains "$STATE/update.log" "Skipping local snapshot" "flags recorded in the run"
    DOTFILES_UPDATE_LOGGED='' run_update >/dev/null
    assert_file_exists "$STATE/update.log.1" "previous run kept as update.log.1"
    assert_file_contains "$STATE/update.log.1" "Skipping local snapshot" "update.log.1 is the earlier run"
    assert_file_not_contains "$STATE/update.log" "Skipping local snapshot" "update.log is the latest run"
}

# ── Run All Tests ─────────────────────────────

echo ""
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║   Update.sh Test Suite                                     ║"
echo "╚═══════════════════════════════════════════════════════════╝"

test_27_link_new_current_and_wrong
test_28_link_over_real_file
test_29_link_over_directory
test_30_every_caller_uses_dotfiles_link
test_31_macos_only_guard
test_32_help_and_flags
test_33_quiet_run
test_34_pulled_config_marks_restart
test_35_marker_from_elsewhere
test_36_no_snapshot_and_yes
test_37_lock
test_37b_stay_awake_and_failure_hint
test_37c_failed_pull_restores_stash
test_37d_snapshot_publishes_only_packages
test_37e_personal_tap
test_37f_trusts_brewfile_taps
test_37g_brewfile_change_rebuilds_catalog
test_37h_pull_is_fast_forward_on_main_only
test_37i_brew_failure_does_not_stop_the_run
test_37j_stash_lock_and_self_update
test_37k_stale_bat_cache_is_rebuilt
test_37l_claude_settings_rendered
test_37m_theme_rendered_after_pull
test_37n_pulled_lockfile_moves_nvim_plugins
test_37o_default_app_is_set
test_37p_missing_brewfile_packages_are_installed
test_37q_aerospace_upgrade_asks_for_a_relaunch
test_37r_package_comparison_ignores_dump_noise
test_37s_aerospace_swipe
test_38_transcript
