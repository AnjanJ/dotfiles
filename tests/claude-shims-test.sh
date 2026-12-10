#!/usr/bin/env bash
# doc: Claude shims — the git and gh in bin/claude-shims hand every call that can't move a repository forward straight to the real binary, ask claude-test gate about pushes, merges, releases, dispatches and API writes (also from scripts, xargs and find -exec), and refuse when the gate refuses, fails or is missing
# ============================================
# CLAUDE SHIMS SUITE — bin/claude-shim, bin/claude-shims/{git,gh}
# ============================================
# A fake checkout holds the real shim and its links, and a stand-in
# claude-test whose answer is a file. Stand-in git and gh log their
# arguments, one per line, so a test can tell what reached them. The gate's
# own rules are tested in claude-test-test.sh, end to end included.
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command python3
require_command jq

CO="$TEST_TMP/checkout"
SHIMS="$CO/bin/claude-shims"
REAL="$TEST_TMP/real-bin"
mkdir -p "$SHIMS" "$REAL"
cp "$ROOT/bin/claude-shim" "$CO/bin/claude-shim"
ln -s ../claude-shim "$SHIMS/git"
ln -s ../claude-shim "$SHIMS/gh"
export GATE_LOG="$TEST_TMP/gate.log" REAL_LOG="$TEST_TMP/real.log" GATE_RC_FILE="$TEST_TMP/gate.rc"
# The shim's loop guards travel in the environment; start from none.
unset CLAUDE_SHIM_TRAIL CLAUDE_SHIM_DEPTH

cat >"$CO/bin/claude-test" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$GATE_LOG"
exit "$(cat "$GATE_RC_FILE" 2>/dev/null || echo 0)"
STUB
chmod +x "$CO/bin/claude-test"
for n in git gh; do
    cat >"$REAL/$n" <<STUB
#!/usr/bin/env bash
{ printf '$n'; for a in "\$@"; do printf ' [%s]' "\$a"; done; echo; } >>"\$REAL_LOG"
STUB
    chmod +x "$REAL/$n"
done

gate_says() { echo "$1" >"$GATE_RC_FILE"; }
fresh() { rm -f "$GATE_LOG" "$REAL_LOG"; }
shimmed() { # command... : run with the shims first, then the stand-ins
    PATH="$SHIMS:$REAL:$PATH" "$@"
}
real_log() { cat "$REAL_LOG" 2>/dev/null || true; }
gate_log() { cat "$GATE_LOG" 2>/dev/null || true; }

section "calls that move nothing go straight through"

gate_says 1 # a refusing gate proves these never ask it
for call in "status" "-C /tmp log --oneline" "fetch origin" "commit -m wip" "--no-pager diff" "-c core.pager=cat show"; do
    fresh
    # shellcheck disable=SC2086 # one word per argument, on purpose
    shimmed git $call
    assert_eq "$(gate_log)" "" "git $call never asks the gate"
done
fresh
shimmed git commit -m "two words"
assert_eq "$(real_log)" "git [commit] [-m] [two words]" "arguments reach the real git unchanged"
for call in "pr view 5" "pr checks 5" "release list" "workflow list" "api repos/acme/widgets" "api --paginate repos/acme/widgets/pulls"; do
    fresh
    # shellcheck disable=SC2086
    shimmed gh $call
    assert_eq "$(gate_log)" "" "gh $call never asks the gate"
done
assert_eq "$(real_log)" "gh [api] [--paginate] [repos/acme/widgets/pulls]" "and they reach the real gh"

section "forward steps ask the gate"

gate_says 0
check_gated() { # label command...
    local label=$1
    shift
    fresh
    shimmed "$@"
    assert_eq "$(gate_log)" "gate -- $*" "$label asks the gate"
    assert_eq "$(real_log)" "$1$(printf ' [%s]' "${@:2}")" "and runs once it agrees"
}
check_gated "git push" git push origin main
check_gated "git push after -c" git -c push.default=simple push
check_gated "git push after -C" git -C /tmp push origin main
check_gated "git merge after --no-pager" git --no-pager merge topic
check_gated "gh pr merge" gh pr merge 5 --merge
check_gated "gh release create" gh release create v1.0.0
check_gated "gh release upload" gh release upload v1.0.0 a.tgz
check_gated "gh workflow run" gh workflow run ci.yml
check_gated "gh api -X PUT" gh api -X PUT repos/acme/widgets/pulls/5/merge
check_gated "gh api --method=POST" gh api --method=POST repos/acme/widgets/dispatches
check_gated "gh api -f" gh api repos/acme/widgets/releases -f tag_name=v1

section "a refusal stops the call"

for rc in 1 2; do
    gate_says "$rc"
    fresh
    status=0
    err=$(shimmed git push origin main 2>&1) || status=$?
    assert_eq "$status" 1 "gate exit $rc: the shim exits 1"
    assert_eq "$(real_log)" "" "gate exit $rc: the real git never runs"
    assert_contains "$err" "not running \`git push origin main\`" "gate exit $rc: and it says what it didn't run"
done
fresh
status=0
shimmed gh pr merge 5 >/dev/null 2>&1 || status=$?
assert_eq "$status:$(real_log)" "1:" "a refused gh pr merge never reaches gh"

mv "$CO/bin/claude-test" "$TEST_TMP/claude-test.away"
fresh
status=0
err=$(shimmed git push origin main 2>&1) || status=$?
assert_eq "$status:$(real_log)" "1:" "with claude-test missing, a push is refused"
assert_contains "$err" "fail closed" "and says it failed closed"
fresh
shimmed git status
assert_eq "$(real_log)" "git [status]" "while git status still runs"
mv "$TEST_TMP/claude-test.away" "$CO/bin/claude-test"

section "scripts, xargs and find -exec"

gate_says 1
fresh
status=0
shimmed bash -c 'set -e; git status; git push origin main; echo after >>"$REAL_LOG"' 2>/dev/null || status=$?
assert_eq "$status" 1 "a script's push is refused and stops a set -e script"
assert_eq "$(real_log)" "git [status]" "after running its earlier steps, and nothing after"
fresh
echo main | shimmed xargs git push origin 2>/dev/null || true
assert_eq "$(gate_log)" "gate -- git push origin main" "xargs hands the gate the argument from stdin"
assert_eq "$(real_log)" "" "and the refused push never runs"
fresh
shimmed find "$TEST_TMP" -maxdepth 0 -exec git push origin main \; 2>/dev/null || true
assert_eq "$(gate_log)" "gate -- git push origin main" "find -exec reaches the gate too"

section "finding the real binary"

gate_says 0
cp -R "$CO" "$TEST_TMP/checkout2"
fresh
PATH="$TEST_TMP/checkout2/bin/claude-shims:$SHIMS:$REAL:$PATH" git status &
pid=$!
for _ in $(seq 1 50); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
done
if kill -0 "$pid" 2>/dev/null; then
    kill -9 "$pid"
    fail "two shim folders on PATH do not loop" "git status was still running after 5 s"
fi
wait "$pid"
assert_eq "$(real_log)" "git [status]" "two shim folders on PATH do not loop: the real git runs once"

within_5s() { # label command... : run in the background, fail the suite if it is still running after 5 s
    local label=$1
    shift
    "$@" &
    local p=$!
    for _ in $(seq 1 50); do
        kill -0 "$p" 2>/dev/null || break
        sleep 0.1
    done
    if kill -0 "$p" 2>/dev/null; then
        kill -9 "$p"
        fail "$label" "still running after 5 s"
    fi
    wait "$p" || true
}

# A test's stub git, first on PATH after the shims, that execs the git it found
# with `command -v git`: in a Claude Code session that is the shim itself.
WRAP="$TEST_TMP/wrap"
mkdir -p "$WRAP"
cat >"$WRAP/git" <<STUB
#!/bin/sh
echo wrapped >>"\$REAL_LOG"
exec "$SHIMS/git" "\$@"
STUB
chmod +x "$WRAP/git"
fresh
within_5s "a wrapper that calls the shim back does not loop" env PATH="$SHIMS:$WRAP:$REAL:$PATH" git status
assert_eq "$(real_log)" "wrapped
git [status]" "a wrapper that calls the shim back by full path runs once, then the real git does"
fresh
within_5s "a push through that wrapper does not loop" env PATH="$SHIMS:$WRAP:$REAL:$PATH" git push origin main
assert_contains "$(gate_log)" "gate -- git push origin main" "a push through that wrapper still asks the gate"
assert_contains "$(real_log)" "git [push] [origin] [main]" "and then reaches the real git"

# A wrapper with no #! line isn't remembered on the trail; the depth limit
# stops it with an error instead of a hang.
NOSHEBANG="$TEST_TMP/noshebang"
mkdir -p "$NOSHEBANG"
printf 'exec "%s" "$@"\n' "$SHIMS/git" >"$NOSHEBANG/git"
chmod +x "$NOSHEBANG/git"
fresh
within_5s "a wrapper the trail can't see is stopped" sh -c 'PATH="$1:$2:$3:$PATH" git status >"$4" 2>&1; echo $? >"$5"' _ \
    "$SHIMS" "$NOSHEBANG" "$REAL" "$TEST_TMP/noshebang.out" "$TEST_TMP/noshebang.rc"
assert_eq "$(cat "$TEST_TMP/noshebang.rc")" 1 "a loop the trail can't see stops with exit 1"
assert_contains "$(cat "$TEST_TMP/noshebang.out")" "stopping instead of looping" "and says why"
assert_eq "$(real_log)" "" "and the real git never runs"

status=0
err=$(PATH="$SHIMS:$TEST_TMP/empty" /bin/bash "$SHIMS/git" status 2>&1) || status=$?
assert_eq "$status" 127 "with no real git on PATH the shim exits 127"
assert_contains "$err" "no git on PATH" "and says why"

status=0
err=$(/bin/bash "$CO/bin/claude-shim" status 2>&1) || status=$?
assert_eq "$status" 2 "run under its own name it refuses"

section "bash 3.2"

gate_says 0
fresh
PATH="$SHIMS:$REAL:$PATH" /bin/bash "$SHIMS/git" -C /tmp push origin main
assert_eq "$(gate_log)" "gate -- git -C /tmp push origin main" "under /bin/bash the shim still finds the subcommand"
fresh
PATH="$SHIMS:$REAL:$PATH" /bin/bash "$SHIMS/gh" api -X PUT repos/acme/widgets/pulls/5/merge
assert_eq "$(gate_log)" "gate -- gh api -X PUT repos/acme/widgets/pulls/5/merge" "and a gh api write"

section "the SessionStart hook puts the shims first"

# Claude Code runs CLAUDE_ENV_FILE before each Bash command; SessionStart runs
# again on resume, /clear and compaction and appends to the same file.
CT="$ROOT/bin/claude-test"
SD="$(cd "$ROOT/bin/claude-shims" && pwd -P)"
ENVF="$TEST_TMP/session-env.sh"
rc=0
out=$(echo '{"source":"startup"}' | CLAUDE_ENV_FILE="$ENVF" "$CT" hook session-start) || rc=$?
assert_eq "$rc:$out" "0:" "the hook exits 0 and prints nothing (its stdout would become context)"
assert_eq "$(wc -l <"$ENVF" | tr -d ' ')" 1 "it writes one line"
echo '{"source":"resume"}' | CLAUDE_ENV_FILE="$ENVF" "$CT" hook session-start
assert_eq "$(wc -l <"$ENVF" | tr -d ' ')" 2 "a resume appends a second"
shells=(/bin/bash /opt/homebrew/bin/bash /bin/zsh)
for sh in "${shells[@]}"; do
    [[ -x "$sh" ]] || continue
    for start in "/a:/b" "/a:$SD:/b" "$SD:/a:/b" "/a::$SD:$SD:/b"; do
        # shellcheck disable=SC2016 # $PATH_START, $ENVF and $PATH are for the inner shell to expand
        got=$(PATH_START="$start" ENVF="$ENVF" "$sh" -c 'PATH=$PATH_START; . "$ENVF"; printf "%s" "$PATH"')
        assert_eq "$got" "$SD:/a:/b" "$sh: from $start the shims end up first, once"
    done
done
got=$(ENVF="$ENVF" /bin/bash -c 'PATH=/usr/bin:/bin; . "$ENVF"; command -v git')
assert_eq "$got" "$SD/git" "after it, git is the shim"

rm -f "$ENVF"
rc=0
out=$(echo '{}' | env -u CLAUDE_ENV_FILE "$CT" hook session-start 2>&1) || rc=$?
assert_eq "$rc:$out" "0:" "without CLAUDE_ENV_FILE it does nothing"
for odd in "no-shims" "has space"; do
    mkdir -p "$TEST_TMP/$odd/bin"
    cp "$CT" "$TEST_TMP/$odd/bin/claude-test"
done
mkdir -p "$TEST_TMP/has space/bin/claude-shims"
cp "$ROOT/bin/claude-shim" "$TEST_TMP/has space/bin/claude-shims/git"
for odd in "no-shims" "has space"; do
    rc=0
    err=$(echo '{}' | CLAUDE_ENV_FILE="$ENVF" "$TEST_TMP/$odd/bin/claude-test" hook session-start 2>&1 >/dev/null) || rc=$?
    assert_eq "$rc" 0 "$odd: the hook still exits 0"
    assert_file_not_exists "$ENVF" "$odd: and writes nothing"
    assert_contains "$err" "left alone" "$odd: and says why on stderr"
done

settings="$ROOT/.config/claude/settings.base.json"
assert_eq "$(jq -r '[.hooks.SessionStart[].hooks[] | select(.command == "\"$HOME/bin/claude-test\" hook session-start")] | length' "$settings")" 1 "settings.base.json runs the hook at session start"
assert_eq "$(jq -r '[.hooks.SessionStart[] | select(.hooks[].command | test("session-start")) | has("matcher")] | any' "$settings")" false "with no matcher, so resume, /clear and compaction run it too"
