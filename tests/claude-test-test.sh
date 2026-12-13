#!/usr/bin/env bash
# doc: Claude test gate — claude-test records test runs; Claude Code hooks refuse an unrecorded test runner, Claude's own acknowledgements, and any merge, release, publish, dispatch or default-branch push while a test is red locally or in CI, except a git push or merge in a repository with no tests and no CI
# ============================================
# CLAUDE TEST GATE SUITE — bin/claude-test
# ============================================
# The global rule (.config/claude/CLAUDE.md) is that a failing test stops the
# repository it fails in. claude-test is the part a hook can enforce: it records every
# test run in the repository's git directory, the guard hook makes Claude
# run tests through it, and the forward hook reads those records and the
# repository's CI before letting a merge, release or default-branch push
# through. gh is a stub that answers from fixture files, so nothing here
# reaches GitHub.
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_command python3
require_command git
require_command jq

CT="$ROOT/bin/claude-test"
STUB="$TEST_TMP/stub-bin"
FIX="$TEST_TMP/gh-fixtures"
mkdir -p "$STUB" "$FIX"
export GH_FIXTURES="$FIX"
export GH_LOG="$TEST_TMP/gh.log"
export XDG_STATE_HOME="$TEST_TMP/state"
export PATH="$STUB:$PATH"
export GIT_CONFIG_NOSYSTEM=1
# The guard reads where the session started; set only where a test says so.
unset CLAUDE_PROJECT_DIR

# gh stub: `gh api [options] <path>` prints the fixture named after the
# path; a .exit file next to it makes the call fail with that code and the
# .err text. Any other path is a 404, like the real thing.
cat >"$STUB/gh" <<'STUB'
#!/usr/bin/env bash
echo "$*" >>"$GH_LOG"
if [[ "${1:-}" != "api" ]]; then
    echo "stub gh: only api is stubbed" >&2
    exit 1
fi
shift
path=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --jq | -q | -X | --method | -H | --header | -f | -F | --field | --raw-field | --input) shift 2 ;;
        -*) shift ;;
        *)
            [[ -z "$path" ]] && path="$1"
            shift
            ;;
    esac
done
key=$(printf '%s' "$path" | tr '/?&=:' '_____')
if [[ -f "$GH_FIXTURES/$key.exit" ]]; then
    cat "$GH_FIXTURES/$key.err" >&2 2>/dev/null || true
    exit "$(cat "$GH_FIXTURES/$key.exit")"
fi
if [[ -f "$GH_FIXTURES/$key" ]]; then
    cat "$GH_FIXTURES/$key"
    exit 0
fi
echo "gh: Not Found (HTTP 404) $path" >&2
exit 1
STUB
chmod +x "$STUB/gh"

# A test runner whose exit status is a file, so a suite can make it fail
# and pass without changing the command line (the record is keyed on it).
cat >"$STUB/rspec" <<'STUB'
#!/usr/bin/env bash
echo "rspec ran with DB=${DB:-unset}"
exit "$(cat "$TEST_TMP/rspec.exit" 2>/dev/null || echo 0)"
STUB
chmod +x "$STUB/rspec"
rspec_exits() { echo "$1" >"$TEST_TMP/rspec.exit"; }

fixture_key() { printf '%s' "$1" | tr '/?&=:' '_____'; }
fixture() { # path content
    printf '%s\n' "$2" >"$FIX/$(fixture_key "$1")"
}
fixture_fails() { # path exit-code stderr
    local key
    key=$(fixture_key "$1")
    echo "$2" >"$FIX/$key.exit"
    echo "$3" >"$FIX/$key.err"
}
checks() { # sha tsv-rows (id, name, status, conclusion, url)
    rm -f "$FIX/$(fixture_key "repos/acme/widgets/commits/$1/check-runs?per_page=100").exit" \
        "$FIX/$(fixture_key "repos/acme/widgets/commits/$1/status").exit"
    fixture "repos/acme/widgets/commits/$1/check-runs?per_page=100" "$2"
    fixture "repos/acme/widgets/commits/$1/status" ""
}
green() { checks "$1" "$(printf '11\tTests\tcompleted\tsuccess\thttps://github.com/acme/widgets/actions/runs/1/job/11')"; }
red() { checks "$1" "$(printf '%s\tpublish\tcompleted\tfailure\thttps://github.com/acme/widgets/actions/runs/9/job/%s' "$2" "$2")"; }
pending() { checks "$1" "$(printf '12\tTests\tin_progress\t\thttps://github.com/acme/widgets/actions/runs/2/job/12')"; }
no_checks() {
    rm -f "$FIX/$(fixture_key "repos/acme/widgets/commits/$1/check-runs?per_page=100")"
    fixture_fails "repos/acme/widgets/commits/$1/check-runs?per_page=100" 1 "gh: No commit found for SHA: $1 (HTTP 422)"
    fixture_fails "repos/acme/widgets/commits/$1/status" 1 "gh: No commit found for SHA: $1 (HTTP 422)"
}

hook() { # mode command [cwd]
    jq -n --arg c "$2" --arg d "${3:-$REPO}" '{tool_name:"Bash",tool_input:{command:$c},cwd:$d}' | "$CT" hook "$1"
}
denied() { # mode command label [cwd]
    local out
    out=$(hook "$1" "$2" "${4:-$REPO}")
    assert_contains "$out" '"permissionDecision": "deny"' "$3"
    LAST="$out"
}
allowed() { # mode command label [cwd]
    local out
    out=$(hook "$1" "$2" "${4:-$REPO}")
    assert_eq "$out" "" "$3"
}

# ── A repository on GitHub, as far as the gate can tell ──
REPO="$TEST_TMP/widgets"
git init -q -b main "$REPO"
git -C "$REPO" config user.email test@example.test
git -C "$REPO" config user.name Test
git -C "$REPO" config commit.gpgsign false
git -C "$REPO" config tag.gpgsign false
# A CI workflow puts it under the forward gate; one with no tests and no CI
# skips it (section "repositories with no tests or CI").
mkdir -p "$REPO/.github/workflows"
echo "name: Tests" >"$REPO/.github/workflows/test.yml"
git -C "$REPO" add .github
git -C "$REPO" commit -q -m one
git -C "$REPO" remote add origin https://github.com/acme/widgets.git
git -C "$REPO" update-ref refs/remotes/origin/main HEAD
git -C "$REPO" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
MAIN=$(git -C "$REPO" rev-parse HEAD)
git -C "$REPO" switch -q -c feature
git -C "$REPO" commit -q --allow-empty -m two
FEATURE=$(git -C "$REPO" rev-parse HEAD)
git -C "$REPO" tag v1
fixture "repos/acme/widgets" "main"
fixture "repos/acme/widgets/commits/main" "$MAIN"
fixture "repos/acme/widgets/pulls/5" "$FEATURE"
fixture "repos/acme/widgets/actions/runs/77" "$FEATURE"
green "$MAIN"
green "$FEATURE"

section "recorder"

cd "$REPO"
rc=0
"$CT" true 2>/dev/null || rc=$?
assert_eq "$rc" 0 "a passing command exits 0"
rc=0
"$CT" sh -c 'exit 7' 2>/dev/null || rc=$?
assert_eq "$rc" 7 "claude-test exits with the command's status"
rc=0
out=$("$CT" status) || rc=$?
assert_contains "$out" "fail" "status lists the failed run"
assert_eq "$rc" 1 "status exits 1 while a run is red"
rm -rf "$(git rev-parse --git-common-dir)/claude-test"

rspec_exits 1
"$CT" rspec spec/a_spec.rb >/dev/null 2>&1 || true
rspec_exits 0
"$CT" rspec spec/b_spec.rb >/dev/null 2>&1
rc=0
"$CT" status >/dev/null || rc=$?
assert_eq "$rc" 1 "a pass of other files leaves a failure in place"
"$CT" rspec --seed 4 --format progress >/dev/null 2>&1
rc=0
"$CT" status >/dev/null || rc=$?
assert_eq "$rc" 0 "the full suite passing clears a narrower failure"

rspec_exits 1
"$CT" DB=mysql rspec >/dev/null 2>&1 || true
rspec_exits 0
"$CT" rspec >/dev/null 2>&1
rc=0
"$CT" status >/dev/null || rc=$?
assert_eq "$rc" 1 "a full pass without DB=mysql leaves the DB=mysql failure"
out=$("$CT" DB=mysql rspec 2>/dev/null)
assert_contains "$out" "DB=mysql" "VAR=value after claude-test reaches the command"
rc=0
"$CT" status >/dev/null || rc=$?
assert_eq "$rc" 0 "the same environment passing clears it"

cat >"$STUB/make" <<'STUB'
#!/usr/bin/env bash
exit "$(cat "$TEST_TMP/make.exit" 2>/dev/null || echo 0)"
STUB
chmod +x "$STUB/make"
echo 2 >"$TEST_TMP/make.exit"
"$CT" make -j4 test >/dev/null 2>&1 || true
echo 0 >"$TEST_TMP/make.exit"
"$CT" make test >/dev/null 2>&1
rc=0
"$CT" status >/dev/null || rc=$?
assert_eq "$rc" 0 "a plain make test passing clears a narrower make test failure"
rm -f "$STUB/make"

# A command's result is kept per commit: running it on another commit adds a
# record beside the earlier one instead of replacing it.
git switch -q -c recorded
rspec_exits 1
"$CT" rspec spec/c_spec.rb >/dev/null 2>&1 || true
git commit -q --allow-empty -m recorded-two
rspec_exits 0
"$CT" rspec spec/c_spec.rb >/dev/null 2>&1
rc=0
"$CT" status >/dev/null || rc=$?
assert_eq "$rc" 0 "the same command passing on a later commit clears its failure on an earlier one"
git commit -q --allow-empty -m recorded-three
rspec_exits 1
"$CT" rspec spec/c_spec.rb >/dev/null 2>&1 || true
rc=0
out=$("$CT" status) || rc=$?
assert_eq "$rc" 1 "a failure on a later commit stops, whatever passed on an earlier one"
assert_contains "$out" "$(git rev-parse --short=8 HEAD)" "status names the commit a run was on"
rspec_exits 0
records="$(git rev-parse --git-common-dir)/claude-test/records"
for _ in $(seq 22); do
    git commit -q --allow-empty -m recorded-more
    "$CT" rspec spec/c_spec.rb >/dev/null 2>&1
done
kept=$(grep -l '"command": "rspec spec/c_spec.rb"' "$records"/*.json | wc -l | tr -d ' ')
assert_eq "$kept" 20 "a command's passes are kept for its 20 newest commits"
out=$("$CT" status)
assert_contains "$out" "$(git rev-parse --short=8 HEAD)" "the newest of them among them"
git switch -q feature
rm -rf "$(git rev-parse --git-common-dir)/claude-test"

mkdir -p "$TEST_TMP/norepo"
cd "$TEST_TMP/norepo"
rc=0
err=$("$CT" true 2>&1) || rc=$?
assert_eq "$rc" 0 "outside a repository the command still runs"
assert_contains "$err" "isn't recorded" "outside a repository nothing is recorded, and it says so"
cd "$REPO"

section "guard: test runners go through claude-test"

for cmd in \
    "bundle exec rspec" \
    "rspec spec/models/user_spec.rb:12" \
    "cd app && env -u RAILS_VERSION mise exec ruby@3.4.5 -- bundle exec rspec 2>&1 | tail -3" \
    "X=1 bundle exec rspec" \
    "bin/rails test" \
    "python3 -m pytest -q" \
    "python3 -m unittest discover -s tests" \
    "python3 -I -m unittest" \
    "python3 -B -W ignore -m pytest -q" \
    "python3 -X dev -Im pytest" \
    "python3.12 -mpytest" \
    "go test ./..." \
    "npm test" \
    "npm run test:unit" \
    "cargo test" \
    "mix test" \
    "/opt/homebrew/bin/bash tests/run docs" \
    "/usr/bin/bash --noprofile --norc -e -o pipefail tests/run" \
    "bin/with-ruby bin/pre-release-test all" \
    "./dev/check.sh" \
    'bash -c "bundle exec rspec"' \
    "echo \$(bundle exec rspec)" \
    "taskpolicy -c background bundle exec rspec --seed 1" \
    "timeout 60 pytest" \
    "swift test" \
    "swift test --filter ParserTests" \
    "xcodebuild test -scheme App" \
    "xcodebuild -scheme App -destination 'platform=macOS' test" \
    "xcrun --sdk macosx xcodebuild test-without-building -scheme App" \
    "make test" \
    "make -C app test" \
    "ruby -Itest test/models/user_test.rb" \
    "ls spec | xargs -n 1 rspec"; do
    denied guard "$cmd" "refuses: $cmd"
done
assert_contains "$LAST" "claude-test" "the refusal says to run it through claude-test"

for cmd in \
    "claude-test bundle exec rspec" \
    "claude-test env -u X bundle exec rspec 2>&1 | tail -5" \
    "grep -rn rspec spec" \
    'git commit -m "run rspec and tests/run"' \
    "echo 'npm test'" \
    "cat tests/run" \
    "bash -n tests/run" \
    "shellcheck tests/run" \
    "rspec --version" \
    "# bundle exec rspec" \
    "rg 'go test' ." \
    "ls spec" \
    "swift build" \
    "xcodebuild -list" \
    "make build" \
    "make -n test" \
    "ruby -c test/models/user_test.rb" \
    "ruby script/seed.rb" \
    "python3 -c 'import unittest'" \
    "python3 -I scripts/report.py" \
    "python3 -m pip install pytest" \
    "python3 -W ignore -m http.server" \
    "python3 -m unittest --help"; do
    allowed guard "$cmd" "allows: $cmd"
done
heredoc=$(printf "cat > notes.md <<'EOF'\nbundle exec rspec\nEOF\necho done")
allowed guard "$heredoc" "allows a heredoc whose body names a runner"
denied guard "DB=mysql claude-test rspec" "refuses VAR=value in front of claude-test"
assert_contains "$LAST" "after claude-test" "and says to put it after claude-test"

# A session started in a scratch directory (a test harness starts Claude Code
# there) runs its tests as it likes; a session started anywhere else is held
# to claude-test wherever its commands cd, and the records stay out of reach.
export CLAUDE_PROJECT_DIR=/tmp/harness-scratch/project
allowed guard "make test" "a session started in a temp directory runs tests as it likes"
allowed guard "python3 -m unittest discover -s tests" "with any runner"
denied guard "ls .git/claude-test/records" "but still can't touch the records"
denied guard "claude-test ack https://github.com/acme/widgets/actions/runs/9/job/31 why" "or acknowledge a check"
export CLAUDE_PROJECT_DIR=/tmp
allowed guard "make test" "the temp directory itself counts"
export CLAUDE_PROJECT_DIR=/var/folders/xy/abc/T/run.1/project
allowed guard "bundle exec rspec" "so does the per-user temp directory"
export CLAUDE_PROJECT_DIR=/opt/widgets
denied guard "make test" "a session started anywhere else is held to claude-test"
denied guard "make test" "even when its command runs in a temp directory" "/tmp"
CLAUDE_PROJECT_DIR="$(cd /tmp && pwd -P)foo/widgets"
export CLAUDE_PROJECT_DIR
denied guard "make test" "and a folder whose name only starts like the temp directory isn't one"
unset CLAUDE_PROJECT_DIR

section "acknowledgements are the maintainer's"

url="https://github.com/acme/widgets/actions/runs/9/job/31"
for cmd in \
    "claude-test ack $url 'not a test'" \
    "cd x && claude-test ack $url 'not a test'" \
    "script -q /dev/null claude-test ack $url why" \
    "bash -c \"claude-test ack $url why\"" \
    "echo x > ~/.local/state/claude-test/acks/acme__widgets__31.json"; do
    denied guard "$cmd" "refuses Claude: $cmd"
done
assert_contains "$LAST" "own terminal" "the refusal sends it to the maintainer's terminal"
allowed guard 'git commit -m "document claude-test ack"' "allows prose that mentions it"

for cmd in \
    "rm .git/claude-test/records/*.json" \
    "rm -rf \"\$(git rev-parse --git-common-dir)/claude-test/records\"" \
    "echo '{\"status\":\"pass\"}' > ../repo/.git/claude-test/records/abc.json"; do
    denied guard "$cmd" "refuses Claude touching the records: $cmd"
done
assert_contains "$LAST" "claude-test status" "the refusal points at claude-test status"
allowed guard "claude-test status" "allows claude-test status"

# Message text that names the acknowledgements or the records runs nothing, so
# it goes; the same words anywhere a shell could act on them are refused.
nl=$'\n'
for cmd in \
    "git commit -m 'docs: runs are kept under claude-test/records'" \
    "git commit -am \"fix: claude-test/acks are the maintainer's\"" \
    "git -C repo commit --message='claude-test/records' && git log -1" \
    "git commit -q -F - <<'MSG' && git log --oneline -1${nl}fix: say where claude-test/records live${nl}MSG" \
    "git commit -m \"\$(cat <<'EOF'${nl}docs: claude-test/acks and claude-test/records${nl}EOF${nl})\"" \
    "git tag -a v1 -m 'claude-test/records'" \
    "gh pr create --title 'gate' --body 'records stay in claude-test/records'" \
    "gh issue comment 5 --body \"see claude-test/acks\"" \
    "gh pr create --body-file - <<'EOF'${nl}claude-test/records${nl}EOF" \
    "gh release create v1 --notes 'claude-test/records'"; do
    allowed guard "$cmd" "allows message text: $cmd"
done
for cmd in \
    "git commit -m 'x' && rm -rf .git/claude-test/records" \
    "git commit -m 'claude-test/records'; rm -rf .git/claude-test/records" \
    "git commit -m 'claude-test/records' && rm -rf .git/claude-test/re\\cords" \
    "git commit -m \"\$(rm -rf .git/claude-test/records)\"" \
    "git commit -m \"\`ls .git/claude-test/records\`\"" \
    "git commit -m 'claude-test/records' -m \"\$(date)\"" \
    "git commit -F - <<EOF${nl}\$(rm -rf .git/claude-test/records)${nl}EOF" \
    "git commit -F .git/claude-test/records/abc.json" \
    "git commit --file .git/claude-test/records/abc.json" \
    "git commit -m 'note' -- .git/claude-test/records" \
    "git commit -m \"\$(cat <<'EOF'${nl}ok${nl}EOF${nl}rm -rf .git/claude-test/records${nl}EOF${nl})\"" \
    "git commit -F - <<'A' ; cat > .git/claude-test/records/x.json <<'B'${nl}claude-test/records${nl}A${nl}{}${nl}B" \
    "cat > notes.md <<'EOF'${nl}claude-test/records${nl}EOF" \
    "echo 'claude-test/records'" \
    "tar --remove-files -cf /dev/null -m '.git/claude-test/records'" \
    "bash -c \"git commit -m 'claude-test/records'\"" \
    "gh pr create --body-file .git/claude-test/records/abc.json"; do
    denied guard "$cmd" "refuses the path outside message text: $cmd"
done
deny_rules=$(jq -r '.permissions.deny[]' "$ROOT/.config/claude/settings.base.json")
assert_contains "$deny_rules" "Edit(~/.local/state/claude-test/**)" "settings deny Claude's file tools the acknowledgements"
assert_contains "$deny_rules" "Edit(//**/.git/claude-test/**)" "and the records, in any repository"

rc=0
"$CT" ack "$url" "not a test" </dev/null >/dev/null 2>&1 || rc=$?
assert_eq "$rc" 1 "ack refuses without a terminal"
assert_file_not_exists "$XDG_STATE_HOME/claude-test/acks/acme__widgets__31.json" "and records nothing"
rc=0
"$CT" ack "https://example.test/nope" "why" </dev/null >/dev/null 2>&1 || rc=$?
assert_eq "$rc" 2 "ack refuses a URL that isn't a check run"
# In a terminal (script gives it one). The answer is typed after the
# prompt appears: script ends its input with ^D the moment the pipe closes.
in_terminal() { # answer, then the ack arguments
    local answer="$1"
    shift
    if script -q /dev/null true </dev/null >/dev/null 2>&1; then
        { sleep 1; printf '%s\n' "$answer"; sleep 1; } | script -q /dev/null "$CT" ack "$@" >/dev/null 2>&1 || true
    else
        { sleep 1; printf '%s\n' "$answer"; sleep 1; } | script -q -c "$CT ack $1 '$2'" /dev/null >/dev/null 2>&1 || true
    fi
}
in_terminal "wrong/repo" "$url" "publish crashed after the push"
assert_file_not_exists "$XDG_STATE_HOME/claude-test/acks/acme__widgets__31.json" "a wrong confirmation records nothing"
in_terminal "acme/widgets" "$url" "publish crashed after the push"
assert_file_exists "$XDG_STATE_HOME/claude-test/acks/acme__widgets__31.json" "ack in a terminal, confirmed, records the check"
assert_file_contains "$XDG_STATE_HOME/claude-test/acks/acme__widgets__31.json" "publish crashed" "with the reason"
rm -f "$XDG_STATE_HOME/claude-test/acks/acme__widgets__31.json"

section "forward gate: what isn't forward"

for cmd in \
    "git status" \
    "git commit -m x" \
    "git push origin feature" \
    "git push -u origin feature" \
    "git push origin --delete main" \
    "gh pr create --fill" \
    "gh run list" \
    "gh api repos/acme/widgets/pulls/5/merge" \
    "gh api repos/acme/widgets/git/refs -f ref=refs/heads/feature -f sha=$FEATURE" \
    "git merge main" \
    "bash -c 'git status && git push origin feature'" \
    "eval echo deploy" \
    "kamal app logs" \
    "mix hex.build"; do
    allowed forward "$cmd" "allows: $cmd"
done

section "forward gate: green lets it through"

allowed forward "gh pr merge 5 --squash --subject 'x (#5)'" "a pull request merges when it and main are green"
allowed forward "git push origin HEAD:main" "a push to main of a green commit"
allowed forward "gh workflow run upgrade.yml --ref main" "a dispatch on a green main"
allowed forward "echo feature | xargs git push origin" "a push run by xargs goes when HEAD and main are green"

section "forward gate: red stops it"

red "$FEATURE" 31
denied forward "gh pr merge 5 --squash" "a red check on the pull request stops the merge"
assert_contains "$LAST" "publish is failure" "naming the check"
assert_contains "$LAST" "actions/runs/9/job/31" "with its URL"
mkdir -p "$XDG_STATE_HOME/claude-test/acks"
echo '{"url":"x","reason":"not a test","time":0}' >"$XDG_STATE_HOME/claude-test/acks/acme__widgets__31.json"
allowed forward "gh pr merge 5 --squash" "an acknowledged red check no longer stops it"
rm -f "$XDG_STATE_HOME/claude-test/acks/acme__widgets__31.json"
pending "$FEATURE"
denied forward "gh pr merge 5" "a check still running stops it"
assert_contains "$LAST" "in_progress" "and says so"
fixture "repos/acme/widgets/pulls/6" "deadbeef"
no_checks deadbeef
denied forward "gh pr merge 6" "a pull request with no checks at all stops it"
green "$FEATURE"

red "$MAIN" 41
for cmd in \
    "gh workflow run ci.yml" \
    "gh release create v2" \
    "gem push pkg/widgets-1.0.gem" \
    "npm publish" \
    "cargo publish" \
    "bundle exec rake release" \
    "gh api -X PUT repos/acme/widgets/pulls/5/merge -f merge_method=squash" \
    "gh api -X POST repos/acme/widgets/actions/runs/77/pending_deployments -F 'environment_ids[]=1' -f state=approved" \
    "gh api repos/acme/widgets/actions/workflows/ci.yml/dispatches -f ref=main" \
    "gh api -X PATCH repos/acme/widgets/git/refs/heads/main -f sha=$FEATURE" \
    "gh pr merge 5 -R acme/widgets" \
    "git push --tags" \
    "git push origin v1" \
    "git push origin main" \
    "env GIT_TRACE=0 git push origin HEAD:refs/heads/main" \
    "bash -c 'git push origin main'" \
    "bash -lc 'git push origin main'" \
    "nohup sh -c \"git fetch && git push origin main\"" \
    "eval git push origin main" \
    "bin/kamal deploy" \
    "bundle exec kamal deploy -d production" \
    "kamal rollback 4f2a" \
    "mix hex.publish --yes"; do
    denied forward "$cmd" "a red main stops: $cmd"
    assert_contains "$LAST" "publish is failure" "because main's check is red: $cmd"
done
for cmd in "cd $REPO && git push origin main" "git -C $REPO push origin HEAD:main"; do
    denied forward "$cmd" "from another folder too: $cmd" "$TEST_TMP"
    assert_contains "$LAST" "publish is failure" "because main's check is red: $cmd"
done
# xargs adds arguments from stdin, so a push it runs may move main whatever
# the line says; it is checked as one.
for cmd in \
    "echo main | xargs git push origin" \
    "echo main | xargs -I{} git push origin {}" \
    "printf '%s\\n' main | xargs -n 1 git push origin" \
    "echo main | xargs bash -c 'git push origin \"\$0\"'"; do
    denied forward "$cmd" "a red main stops a push run by xargs: $cmd"
    assert_contains "$LAST" "publish is failure" "because main's check is red: $cmd"
done
allowed forward "echo old | xargs git push origin --delete" "deleting a branch through xargs isn't forward, even on a red main"
green "$MAIN"

section "forward gate: local records and direct pushes"

cd "$REPO"
"$CT" sh -c 'exit 3' 2>/dev/null || true
denied forward "gh pr merge 5" "a failed local test run stops a merge"
assert_contains "$LAST" "local test run failed" "naming the local run"
export CLAUDE_PROJECT_DIR=/tmp/harness-scratch/project
denied forward "gh pr merge 5" "in a session started in a temp directory too"
unset CLAUDE_PROJECT_DIR
rm -rf "$(git rev-parse --git-common-dir)/claude-test"

git switch -q main
git commit -q --allow-empty -m three
THREE=$(git rev-parse HEAD)
no_checks "$THREE"
denied forward "git push origin main" "a direct push of a commit CI never saw stops"
assert_contains "$LAST" "no CI checks" "and says why"
denied forward "git push" "so does a bare git push on main"
rspec_exits 0
"$CT" rspec >/dev/null 2>&1
allowed forward "git push origin main" "after the full suite passed on that commit, clean, it goes"
git switch -q -c later
git commit -q --allow-empty -m later
"$CT" rspec >/dev/null 2>&1
git switch -q main
allowed forward "git push origin main" "the full suite passing again on another commit keeps this commit's pass"
echo staged >staged.txt
git add staged.txt
"$CT" rspec >/dev/null 2>&1
git rm -q --cached staged.txt
rm staged.txt
allowed forward "git push origin main" "and so does a pass on this commit with uncommitted changes"
git switch -q -c topic
git commit -q --allow-empty -m four
git switch -q main
no_checks "$(git rev-parse topic)"
denied forward "git merge topic" "merging into main a commit nothing has tested stops"
git switch -q feature

section "forward gate: fails closed"

saved="$FIX"
export GH_FIXTURES="$TEST_TMP/empty-fixtures"
mkdir -p "$GH_FIXTURES"
denied forward "gh pr merge 5 -R acme/widgets" "no answer from GitHub stops it"
assert_contains "$LAST" "fail closed" "and says it failed closed"
"$CT" sh -c 'exit 4' 2>/dev/null || true
denied forward "gh pr merge 5 -R acme/widgets" "a local failure and no answer from GitHub"
assert_contains "$LAST" "local test run failed" "names the local failure"
assert_contains "$LAST" "fail closed" "and the unanswered check, both"
rm -rf "$(git rev-parse --git-common-dir)/claude-test"
export GH_FIXTURES="$saved"

# A command run by xargs whose target only stdin knows can't be checked.
denied forward "echo 5 | xargs gh pr merge --squash" "gh pr merge run by xargs is refused"
assert_contains "$LAST" "which pull request comes from stdin" "as a step the gate can't check"
git switch -q main
denied forward "echo topic | xargs git merge" "so is git merge into main run by xargs"
assert_contains "$LAST" "comes from stdin" "and it says why"
git switch -q feature

# The forward hook runs on every Bash command, so a parser bug must not
# stop ordinary work, yet must still stop anything naming a forward step.
export CLAUDE_TEST_FAULT=parse
allowed forward "ls -la && echo ok" "a line the parser trips on that names no forward step goes"
denied forward "git push origin main" "one that names a forward step is refused"
assert_contains "$LAST" "fail closed" "and says it failed closed"
unset CLAUDE_TEST_FAULT

OTHER="$TEST_TMP/elsewhere"
git init -q -b main "$OTHER"
git -C "$OTHER" remote add origin https://gitlab.example.test/acme/widgets.git
denied forward "gh pr merge 1" "a repository the gate can't place stops it" "$OTHER"

"$CT" sleep 3 >/dev/null 2>&1 &
sleep 1
denied forward "gh pr merge 5" "a test run still going stops it"
assert_contains "$LAST" "still running" "and says so"
wait
rm -rf "$(git rev-parse --git-common-dir)/claude-test"
allowed forward "gh pr merge 5" "once it has passed, nothing stops it"

section "gate for the git/gh shims"

# bin/claude-shims asks `claude-test gate -- <git|gh> <args...>` about a call a
# script made: exit 0 lets it run, 1 refuses it with the reason on stderr.
gate_rc() { # expected-rc label args...
    local want=$1 label=$2 rc=0
    shift 2
    GATE_ERR=$("$CT" gate -- "$@" 2>&1 >/dev/null) || rc=$?
    assert_eq "$rc" "$want" "$label"
}

cd "$REPO"
# Earlier sections moved the local main past $MAIN; the push is of that commit.
LMAIN=$(git rev-parse main)
green "$LMAIN"
gate_rc 0 "a call that moves nothing passes" git status
gate_rc 0 "a push of a feature branch passes" git push origin feature
gate_rc 0 "a push to main passes while its CI is green" git push origin main
red "$LMAIN" 91
gate_rc 1 "a push to main of a commit whose CI is red is refused" git push origin main
assert_contains "$GATE_ERR" "refused \`git push origin main\`" "the refusal names the call"
assert_contains "$GATE_ERR" "publish" "and the red check"
assert_contains "$GATE_ERR" "A failing test stops its repository" "with the forward hook's reason"
green "$LMAIN"
red "$MAIN" 92
git switch -q main
gate_rc 1 "a merge into main while main's CI is red is refused" git merge feature
git switch -q feature
gate_rc 0 "a merge into a feature branch passes" git merge main
green "$MAIN"

rspec_exits 1
"$CT" rspec spec/gate_spec.rb >/dev/null 2>&1 || true
gate_rc 1 "gh pr merge is refused while a local run is red" gh pr merge 5
assert_contains "$GATE_ERR" "local test run" "and says it is the local run"
gate_rc 1 "so is a gh api write that merges" gh api -X PUT repos/acme/widgets/pulls/5/merge
gate_rc 0 "a gh api read passes" gh api repos/acme/widgets/pulls/5
rm -rf "$(git rev-parse --git-common-dir)/claude-test"
gate_rc 0 "with the run cleared, gh pr merge passes" gh pr merge 5

export CLAUDE_TEST_FAULT=parse
gate_rc 1 "a gate that trips refuses (fail closed)" git push origin main
assert_contains "$GATE_ERR" "fail closed" "and says so"
unset CLAUDE_TEST_FAULT

rc=0
"$CT" gate -- ls >/dev/null 2>&1 || rc=$?
assert_eq "$rc" 2 "the gate takes only git or gh"

# The gate's own git and gh calls must not go back through a shim.
mkdir -p "$TEST_TMP/shimdir/claude-shims"
printf '#!/bin/sh\necho called >>"%s/shim-called"\nexit 99\n' "$TEST_TMP" >"$TEST_TMP/shimdir/claude-shims/git"
cp "$TEST_TMP/shimdir/claude-shims/git" "$TEST_TMP/shimdir/claude-shims/gh"
chmod +x "$TEST_TMP/shimdir/claude-shims/git" "$TEST_TMP/shimdir/claude-shims/gh"
rc=0
PATH="$TEST_TMP/shimdir/claude-shims:$PATH" "$CT" gate -- git push origin main >/dev/null 2>&1 || rc=$?
assert_eq "$rc" 0 "the gate runs with a claude-shims folder first on PATH"
assert_file_not_exists "$TEST_TMP/shim-called" "and never calls into it"

# Off GitHub: test suites push to and merge from local bare repositories.
# That publishes nothing and has no CI, so the gate checks local runs only
# (in a repository with tests: one with none skips the gate altogether);
# the forward hook, for a command Claude types, still refuses it.
BARE="$TEST_TMP/bare.git"
LOCAL="$TEST_TMP/local"
git init -q --bare -b main "$BARE"
git init -q -b main "$LOCAL"
git -C "$LOCAL" config user.email test@example.test
git -C "$LOCAL" config user.name Test
git -C "$LOCAL" config commit.gpgsign false
mkdir -p "$LOCAL/spec"
echo "# a test" >"$LOCAL/spec/local_spec.rb"
git -C "$LOCAL" add spec
git -C "$LOCAL" commit -q -m one
git -C "$LOCAL" remote add origin "$BARE"
git -C "$LOCAL" push -q origin main
git -C "$LOCAL" remote set-head origin main
git -C "$LOCAL" branch topic
cd "$LOCAL"
gate_rc 0 "off GitHub, a push to main passes on clean local runs" git push origin main
gate_rc 0 "and so does a merge into main" git merge topic
"$CT" rspec spec/local_spec.rb >/dev/null 2>&1 || true
gate_rc 1 "but not while a local run there is red" git push origin main
assert_contains "$GATE_ERR" "local test run" "and it says so"
gate_rc 1 "gh steps there still fail closed" gh pr merge 5
rm -rf "$(git rev-parse --git-common-dir)/claude-test"
denied forward "git push origin main" "the forward hook still refuses Claude's own push there" "$LOCAL"

# A suite seeding its bare repository by path, from a repository with no
# remote at all (github-auto-test.sh does): the same off-GitHub rule. Before
# 2026-12-10 the gate failed closed here, so the push never ran.
SEED="$TEST_TMP/seed"
git init -q -b main "$SEED"
git -C "$SEED" config user.email test@example.test
git -C "$SEED" config user.name Test
git -C "$SEED" config commit.gpgsign false
mkdir -p "$SEED/spec"
echo "# a test" >"$SEED/spec/seed_spec.rb"
git -C "$SEED" add spec
git -C "$SEED" commit -q -m seed
cd "$SEED"
gate_rc 0 "off GitHub, a push by path to a local repository passes on clean local runs" git push -q "$BARE" main
gate_rc 0 "and so does one to a file:// URL" git push -q "file://$BARE" main
rspec_exits 1
"$CT" rspec spec/seed_spec.rb >/dev/null 2>&1 || true
gate_rc 1 "but not while a local run there is red" git push -q "$BARE" main
rm -rf "$(git rev-parse --git-common-dir)/claude-test"
gate_rc 1 "a push from there to a GitHub URL still fails closed" git push https://github.com/acme/widgets.git main
gate_rc 1 "and so does one to a host:path address" git push git@github.com:acme/widgets.git main
denied forward "git push $BARE main" "the forward hook still refuses Claude's own push by path" "$SEED"
rspec_exits 0
cd "$REPO"

section "shims end to end"

# The real bin/claude-shims in front of real git, with this repository's
# fetch URL on GitHub (stubbed) and its push URL a local bare repository, so
# a push the gate lets through lands there and never touches the network.
PUSHED="$TEST_TMP/pushed.git"
git init -q --bare -b main "$PUSHED"
git -C "$REPO" remote set-url --push origin "$PUSHED"
cd "$REPO"
SHIMMED_PATH="$ROOT/bin/claude-shims:$PATH"
red "$LMAIN" 93
rc=0
PATH="$SHIMMED_PATH" bash -c 'git push -q origin main' >/dev/null 2>&1 || rc=$?
assert_eq "$rc" 1 "a script's push to main on red CI is refused by the real gate"
assert_eq "$(git -C "$PUSHED" rev-parse -q --verify refs/heads/main || true)" "" "and nothing reaches the remote"
green "$LMAIN"
PATH="$SHIMMED_PATH" bash -c 'git push -q origin main'
assert_eq "$(git -C "$PUSHED" rev-parse refs/heads/main)" "$LMAIN" "once CI is green the script's push goes through"
git -C "$REPO" remote set-url --delete --push origin "$PUSHED"

section "a push that names another repository"

# The gate and the hook read the folder a command runs in. --git-dir,
# --work-tree, GIT_DIR and GIT_WORK_TREE name another repository, which they
# would not check: from an off-GitHub folder the gate's off-GitHub rule waved
# through a push of a GitHub repository (2026-12-10), and from a green
# repository the hook checked the wrong one's CI. Both now refuse.
cd "$LOCAL"
gate_rc 1 "the gate refuses --git-dir pointing at another repository" git --git-dir="$REPO/.git" push origin main
assert_contains "$GATE_ERR" "use git -C" "and says what to use instead"
gate_rc 1 "and --git-dir as two words" git --git-dir "$REPO/.git" push origin main
gate_rc 1 "and --work-tree" git --work-tree="$REPO" merge topic
gate_rc 0 "a --git-dir call that moves nothing passes" git --git-dir="$REPO/.git" log
gate_rc 0 "off GitHub, a plain push still passes" git push origin main
denied forward "git --git-dir=$REPO/.git push origin main" "the hook refuses it from there too" "$LOCAL"
assert_contains "$LAST" "use git -C" "for that reason"
denied forward "GIT_DIR=$REPO/.git git push origin main" "and GIT_DIR in front of git" "$LOCAL"
assert_contains "$LAST" "use git -C" "for that reason"
allowed forward "git --git-dir=$REPO/.git log --oneline" "a --git-dir read is still allowed" "$LOCAL"
cd "$REPO"
denied forward "git --git-dir=$LOCAL/.git push origin main" "from a green GitHub repository, --git-dir elsewhere is refused" "$REPO"
assert_contains "$LAST" "use git -C" "rather than checking this repository's CI"
denied forward "export GIT_DIR=$LOCAL/.git; git push origin main" "so is GIT_DIR exported earlier in the line" "$REPO"
assert_contains "$LAST" "use git -C" "for that reason"
denied forward "GIT_DIR=$LOCAL/.git bash -c 'git push origin main'" "and GIT_DIR around bash -c" "$REPO"
assert_contains "$LAST" "use git -C" "for that reason"

section "records and acknowledgements by any path"

# The guard used to look for two exact paths, claude-test/records and
# claude-test/acks. A session read a record with `cd .git/claude-test && find .`
# (2026-12-10); the same split path could delete one, or write an ack.
# shellcheck disable=SC2016 # the commands are the guard's input, as text, unexpanded
for c in \
    "cd .git/claude-test && rm records/*.json" \
    "cat repo/.git/claude-test/*" \
    'cd "$(git rev-parse --git-common-dir)/claude-test" && ls' \
    "find .git/claude-test -name '*.json' -delete" \
    "ls ~/.local/state/claude-test" \
    "cd ~/.local/state && rm -rf claude-test" \
    "cd ~/.local/state/claude-test && touch acks/acme__widgets__31.json"; do
    denied guard "$c" "refuses: $c"
done
assert_contains "$LAST" "Only the maintainer can accept" "a path to the acks gets the ack refusal"
# shellcheck disable=SC2016 # the commands are the guard's input, as text, unexpanded
for c in \
    "claude-test status" \
    '"$HOME/bin/claude-test" status' \
    "~/bin/claude-test status" \
    "sed -n 1,5p bin/claude-test" \
    "cp bin/claude-test /tmp/ct-copy" \
    "grep -n claude-test bin/dotfiles" \
    "git add bin/claude-test tests/claude-test-test.sh" \
    "claude-test /opt/homebrew/bin/bash tests/run claude-test" \
    'git commit -m "explain .git/claude-test/records"' \
    "rm -rf /tmp/scratch"; do
    allowed guard "$c" "still allows: $c"
done

section "the gate reads acks from the account's home"

# A script runs with whatever HOME and XDG_STATE_HOME it sets, so the gate
# reads acknowledgements from the account's own home folder only; the hooks,
# in Claude Code's environment, keep reading XDG_STATE_HOME (2026-12-10).
cd "$REPO"
red "$LMAIN" 95
mkdir -p "$XDG_STATE_HOME/claude-test/acks"
echo '{"url":"x","reason":"written by a script","time":0}' >"$XDG_STATE_HOME/claude-test/acks/acme__widgets__95.json"
allowed forward "git push origin main" "the hook honours an ack in its state folder"
gate_rc 1 "the gate ignores an ack under XDG_STATE_HOME" git push origin main
FAKE_HOME="$TEST_TMP/fake-home"
mkdir -p "$FAKE_HOME/.local/state/claude-test/acks"
cp "$XDG_STATE_HOME/claude-test/acks/acme__widgets__95.json" "$FAKE_HOME/.local/state/claude-test/acks/"
rc=0
env -u XDG_STATE_HOME HOME="$FAKE_HOME" "$CT" gate -- git push origin main >/dev/null 2>&1 || rc=$?
assert_eq "$rc" 1 "and an ack under a HOME the script set"
rm -f "$XDG_STATE_HOME/claude-test/acks/acme__widgets__95.json"
green "$LMAIN"
gate_rc 0 "with the check green again, the push passes" git push origin main

section "repositories with no tests or CI"

# A failing test stops its repository; one with no tests and no CI has none
# to fail. The gate asked such a repository (notes, documents, a site of plain
# pages) for CI checks or a full-suite pass it could never have, so it couldn't
# push (2026-12-14). Its git push to its own remotes and its git merge now
# skip the gate. A sign of tests or CI on any branch, tag or remote-tracking
# branch, or a claude-test record, puts it back under. The stub gh knows
# nothing of acme/notes, so any step that reaches the gate there is refused.
NOTES="$TEST_TMP/notes"
git init -q -b main "$NOTES"
git -C "$NOTES" config user.email test@example.test
git -C "$NOTES" config user.name Test
git -C "$NOTES" config commit.gpgsign false
git -C "$NOTES" config tag.gpgsign false
mkdir -p "$NOTES/docs" "$NOTES/specs" "$NOTES/assets" "$NOTES/tests"
# Files that look like tests by name but aren't code, and build files that
# name no test task.
echo "# Notes" >"$NOTES/README.md"
echo "# What to try" >"$NOTES/docs/test-plan.md"
echo "openapi: 3.1.0" >"$NOTES/specs/openapi.yaml"
echo "png" >"$NOTES/assets/test.png"
echo "# How we would test it" >"$NOTES/tests/README.md"
cat >"$NOTES/package.json" <<'JSON'
{"name": "notes", "scripts": {"test": "echo \"Error: no test specified\" && exit 1", "build": "eleventy"}}
JSON
printf 'build:\n\techo build\n' >"$NOTES/Makefile"
echo "print('latest')" >"$NOTES/latest.py"
git -C "$NOTES" add -A
git -C "$NOTES" commit -q -m notes
git -C "$NOTES" remote add origin https://github.com/acme/notes.git
git -C "$NOTES" update-ref refs/remotes/origin/main HEAD
git -C "$NOTES" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/main
git -C "$NOTES" commit -q --allow-empty -m more
git -C "$NOTES" branch topic
cd "$NOTES"

: >"$GH_LOG"
allowed forward "git push origin main" "a push to main goes through" "$NOTES"
allowed forward "git push" "so does a bare git push on main" "$NOTES"
allowed forward "git push --force origin HEAD:main" "and a force push" "$NOTES"
allowed forward "git push --tags" "and a push of tags" "$NOTES"
allowed forward "git merge topic" "a merge into main goes through" "$NOTES"
allowed forward "bash -c 'git push origin main'" "inside bash -c too" "$NOTES"
allowed forward "echo main | xargs git push origin" "and a push run by xargs to a remote the line names" "$NOTES"
assert_eq "$(cat "$GH_LOG")" "" "without asking GitHub anything"
gate_rc 0 "the gate for scripts lets the push through" git push origin main
gate_rc 0 "and the merge" git merge topic
out=$("$CT" status)
assert_contains "$out" "No tests or CI in this repository" "status says the gate skips it"

denied forward "echo origin | xargs git push" "a push whose remote only stdin knows still meets the gate" "$NOTES"
denied forward "git push https://github.com/acme/widgets.git main" "so does a push to a URL, whose tests its branches don't show" "$NOTES"
denied forward "git push --repo=https://github.com/acme/widgets.git" "or one through --repo" "$NOTES"
denied forward "gh release create v1" "a release still meets the gate" "$NOTES"
denied forward "gh pr merge 1" "and so does a pull request merge" "$NOTES"
denied forward "npm publish" "and a publish" "$NOTES"
denied forward "GIT_DIR=$REPO/.git git push origin main" "a push naming another repository is still refused" "$NOTES"
assert_contains "$LAST" "use git -C" "for that reason"

"$CT" sh -c 'exit 3' 2>/dev/null || true
denied forward "git push origin main" "a failed claude-test run here puts it under the gate" "$NOTES"
assert_contains "$LAST" "local test run failed" "naming the run"
rm -rf "$(git rev-parse --git-common-dir)/claude-test"
allowed forward "git push origin main" "with the record gone it goes through again" "$NOTES"

# One file on a branch that isn't checked out is enough.
probe() { # path content: commit it on branch probe, off main
    git switch -q -c probe main
    mkdir -p "$(dirname "$1")"
    printf '%s\n' "$2" >"$1"
    git add -A
    git commit -q -m probe
    git switch -q main
}
while IFS='|' read -r path content; do
    probe "$path" "$(printf '%b' "$content")"
    denied forward "git push origin main" "$path on another branch puts it under the gate" "$NOTES"
    git branch -q -D probe
done <<'MARKERS'
.github/workflows/ci.yml|on: push
.gitlab-ci.yml|test: {}
.circleci/config.yml|version: 2.1
tests/run|#!/bin/sh
spec/notes_spec.rb|# a test
src/notes.test.ts|// a test
src/__tests__/notes.js|// a test
test_notes.py|# a test
notes_test.go|package notes
NotesTests/NotesTests.swift|// a test
src/NotesTest.java|// a test
tests/notes.bats|@test "x" {}
t/basic.t|# a test
Cargo.toml|[package]
build.zig|// zig
pytest.ini|[pytest]
conftest.py|# fixtures
jest.config.js|module.exports = {}
.rspec|--require spec_helper
package.json|{"scripts": {"test": "vitest run"}}
site/package.json|{"devDependencies": {"jest": "^29.0.0"}}
package.json|{"scripts": {"test:unit": "node --test"}}
package.json|{ this is not json
Makefile|test:\n\t./run-tests
Makefile|check: build\n\t./run-checks
justfile|test:\n    ./run-tests
pyproject.toml|[tool.pytest.ini_options]
requirements-dev.txt|pytest==8.0
Gemfile|gem "rspec"
CMakeLists.txt|enable_testing()
Package.swift|.testTarget(name: "NotesTests")
MARKERS
# The same probe with a file that isn't a sign goes through, so the denials
# above come from the file and not from the branch.
while IFS='|' read -r path content; do
    probe "$path" "$(printf '%b' "$content")"
    allowed forward "git push origin main" "$path on another branch leaves it outside the gate" "$NOTES"
    git branch -q -D probe
done <<'PLAIN'
docs/spec.md|# The spec
specs/api.json|{}
contest.py|print('contest')
src/attest.go|package src
Makefile|build:\n\techo build\ninstall: build
pyproject.toml|[project]\nname = "notes"
package.json|{"scripts": {"build": "eleventy"}, "devDependencies": {"@11ty/eleventy": "^3.0.0"}}
PLAIN

probe spec/notes_spec.rb "# a test"
out=$("$CT" status)
assert_contains "$out" "covers this repository (tests: spec/notes_spec.rb)" "status names what put it under the gate"
git tag -a -m "old tests" old-tests probe
git branch -q -D probe
denied forward "git push origin main" "tests behind an annotated tag put it under the gate" "$NOTES"
git update-ref refs/remotes/origin/old "old-tests^{commit}"
git tag -d old-tests >/dev/null
denied forward "git push origin main" "and so do tests on a remote-tracking branch" "$NOTES"
git update-ref -d refs/remotes/origin/old
allowed forward "git push origin main" "with the tests gone from every ref it goes through again" "$NOTES"

# Off GitHub the gate used to fail closed on any push from such a repository:
# it couldn't tell which GitHub repository was moving.
PLAIN="$TEST_TMP/plain"
git init -q -b main "$PLAIN"
git -C "$PLAIN" config user.email test@example.test
git -C "$PLAIN" config user.name Test
git -C "$PLAIN" config commit.gpgsign false
echo "# Plain" >"$PLAIN/README.md"
git -C "$PLAIN" add README.md
git -C "$PLAIN" commit -q -m plain
git -C "$PLAIN" remote add origin ssh://git@git.example.test/me/plain.git
allowed forward "git push origin main" "a push to a remote off GitHub goes through" "$PLAIN"
allowed forward "git push -u origin main" "a first push with -u too" "$PLAIN"
cd "$PLAIN"
gate_rc 0 "and the gate agrees" git push origin main
cd "$REPO"
