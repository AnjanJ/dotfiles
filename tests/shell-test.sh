#!/usr/bin/env bash
# doc: Shell helpers — the zsh functions in `.zshrc-terminal-enhancements` run under zsh: `gwa`/`gwr` worktrees against a temp repo with a mise stub, `compress`/`decompress` round trip, `fip`/`dip`/`lip` against ssh/pkill/pgrep stubs, usage errors, and `cat` on a single `.csv` or `.tsv` at a terminal (under `script`) printing the `csvlens` hint first while piped output, other files and a missing `csvlens` get none; section 11's atuin block, against a fake `atuin`, leaves the up arrow (both cursor-key modes) on zsh's previous command and gives Ctrl+R to atuin's search
# ============================================
# SHELL SUITE — the zsh helper functions
# ============================================
# The functions live in .zshrc-terminal-enhancements and are zsh, so
# each case runs `zsh -c` with just that file's section 13 sourced,
# against stubs for mise, ssh, pkill and pgrep.
# ============================================
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"
require_command zsh

FNS="$TEST_TMP/fns.zsh"
# Only section 13: the rest of the file initialises tools this sandbox lacks
awk '/^# 13\. WORKTREES/{p=1} /^# END OF TERMINAL ENHANCEMENTS/{p=0} p' "$ROOT/.zshrc-terminal-enhancements" > "$FNS"
[[ -s "$FNS" ]] || fail "section 13 extracted from .zshrc-terminal-enhancements"
pass "section 13 extracted from .zshrc-terminal-enhancements"

STUB="$TEST_TMP/stub"
CALLS="$TEST_TMP/calls"
mkdir -p "$STUB"
: > "$CALLS"
for c in mise ssh pkill pgrep; do
    # shellcheck disable=SC2016  # $* and STUB_RC are for the stub, not this shell
    printf '#!/bin/bash\necho "%s $*" >> "%s"\nexit "${STUB_RC:-0}"\n' "$c" "$CALLS" > "$STUB/$c"
    chmod +x "$STUB/$c"
done
z() { PATH="$STUB:$PATH" zsh -c "source '$FNS'; $*" 2>&1; }

section "worktrees"
REPO="$TEST_TMP/proj"
mkdir -p "$REPO" && (cd "$REPO" && git init -q -b main && git config user.name t && git config user.email t@t && echo a > a && git add a && git commit -qm init)
out=$(z "cd '$REPO' && gwa feature-x && pwd && git branch --show-current")
assert_contains "$out" "$TEST_TMP/proj--feature-x" "gwa creates <repo>--<branch> beside the repo and cds into it"
assert_contains "$out" "feature-x" "on the new branch"
assert_file_contains "$CALLS" "^mise trust .*/proj--feature-x$" "mise trust called on the worktree"
assert_dir_exists "$TEST_TMP/proj--feature-x" "worktree directory exists"
out=$(z "cd '$REPO' && gwa fix/slash && pwd")
assert_contains "$out" "$TEST_TMP/proj--fix-slash" "a slash in the branch becomes a dash in the directory"
set +e; out=$(z "cd '$TEST_TMP' && gwa nope"); rc=$?; set -e
assert_eq "$rc" "1" "gwa outside a repo fails"
assert_contains "$out" "Not in a git repository" "and says why"
set +e; out=$(z "cd '$REPO' && gwa"); rc=$?; set -e
assert_eq "$rc" "1" "gwa without a branch is a usage error"

out=$(z "cd '$TEST_TMP/proj--feature-x' && GWR_YES=1 gwr && pwd && git branch --list feature-x")
assert_contains "$out" "$TEST_TMP/proj" "gwr returns to the main checkout"
assert_dir_not_exists "$TEST_TMP/proj--feature-x" "worktree removed"
assert_eq "$(z "cd '$REPO' && git branch --list feature-x")" "" "branch deleted"
set +e; out=$(z "cd '$REPO' && GWR_YES=1 gwr"); rc=$?; set -e
assert_eq "$rc" "1" "gwr refuses a directory that is not <repo>--<branch>"
assert_contains "$out" "is not a gwa worktree" "and says why"
set +e; out=$(z "cd '$TEST_TMP/proj--fix-slash' && gwr </dev/null"); rc=$?; set -e
assert_eq "$rc" "1" "gwr without confirmation does nothing"
assert_dir_exists "$TEST_TMP/proj--fix-slash" "worktree kept"

section "archives"
mkdir -p "$TEST_TMP/pack/sub" && echo hello > "$TEST_TMP/pack/sub/file"
out=$(z "cd '$TEST_TMP' && compress pack/")
assert_eq "$out" "pack.tar.gz" "compress names the archive after the directory, trailing slash dropped"
assert_file_exists "$TEST_TMP/pack.tar.gz" "archive written"
mkdir -p "$TEST_TMP/unpack"
z "cd '$TEST_TMP/unpack' && decompress ../pack.tar.gz" >/dev/null
assert_eq "$(cat "$TEST_TMP/unpack/pack/sub/file")" "hello" "decompress restores the tree"
set +e; out=$(z "compress"); rc=$?; set -e
assert_eq "$rc" "1" "compress without an argument is a usage error"

section "ssh port forwards"
: > "$CALLS"
out=$(z "fip nyc-dev 3000 5432")
assert_contains "$out" "Forwarding localhost:3000 -> nyc-dev:3000" "fip reports each port"
assert_contains "$out" "Forwarding localhost:5432 -> nyc-dev:5432" "…every port"
assert_file_contains "$CALLS" "^ssh -f -N -L 3000:localhost:3000 nyc-dev$" "ssh called with a background tunnel"
out=$(z "dip 3000")
assert_eq "$out" "Stopped forwarding port 3000" "dip stops a forward"
assert_file_contains "$CALLS" "^pkill -f ssh.*-L 3000:localhost:3000$" "pkill matched the tunnel"
out=$(STUB_RC=1 z "dip 4000")
assert_eq "$out" "No forwarding on port 4000" "dip reports an absent forward"
out=$(STUB_RC=1 z "lip")
assert_eq "$out" "No active forwards" "lip with nothing running"
set +e; out=$(z "fip host"); rc=$?; set -e
assert_eq "$rc" "1" "fip needs a host and a port"

section "cat on a CSV or TSV says how to see it as a table"
# Section 3 of the same file, with stand-ins for bat and csvlens. The hint
# is for a person at a terminal, so the cases that expect it run under
# `script`, which gives the shell a terminal; the others are captured
# through a pipe like any script would see it.
CATFN="$TEST_TMP/cat.zsh"
awk '/^# 3\. BAT/{p=1} /^# 4\. EZA/{p=0} p' "$ROOT/.zshrc-terminal-enhancements" > "$CATFN"
[[ -s "$CATFN" ]] || fail "section 3 extracted from .zshrc-terminal-enhancements"
CATSTUB="$TEST_TMP/catstub"
D="$TEST_TMP/data"
mkdir -p "$CATSTUB" "$D"
# shellcheck disable=SC2016  # $* is for the stub
printf '#!/bin/bash\necho "bat $*"\n' > "$CATSTUB/bat"
printf '#!/bin/bash\nexit 0\n' > "$CATSTUB/csvlens"
chmod +x "$CATSTUB/bat" "$CATSTUB/csvlens"
printf 'a,b\n1,2\n' > "$D/sales.csv"
printf 'a\tb\n' > "$D/Report.TSV"
printf 'a,b\n' > "$D/my data.csv"
printf '# notes\n' > "$D/notes.md"
# at_terminal <zsh code>: run it in section 3's shell with a terminal on stdout and stderr
# (script wants a terminal or /dev/null to read from; a test runner's stdin is neither)
at_terminal() { (cd "$D" && PATH="$CATSTUB:/usr/bin:/bin" script -q /dev/null zsh -c "source '$CATFN'; $*" </dev/null 2>&1 | tr -d '\r'); }
piped() { (cd "$D" && PATH="$CATSTUB:/usr/bin:/bin" zsh -c "source '$CATFN'; $*" 2>&1); }

out=$(at_terminal 'cat sales.csv')
assert_contains "$out" "table view: csvlens sales.csv" "a .csv at a terminal is preceded by the csvlens hint"
assert_contains "$out" "bat --style=auto sales.csv" "and is still shown by bat"
assert_contains "$(at_terminal 'cat Report.TSV')" "table view: csvlens -t Report.TSV" "a .tsv gets the tab-separated form, whatever the case of its extension"
assert_contains "$(at_terminal "cat 'my data.csv'")" "table view: csvlens 'my data.csv'" "a name with a space is quoted so the hint can be pasted"
assert_not_contains "$(at_terminal 'cat notes.md')" "table view" "another kind of file gets no hint"
assert_not_contains "$(at_terminal 'cat sales.csv notes.md')" "table view" "nor do several files at once"
assert_not_contains "$(at_terminal 'cat missing.csv')" "table view" "nor a file that is not there"
out=$(piped 'cat sales.csv')
assert_eq "$out" "bat --style=auto sales.csv" "piped or captured, a .csv gets bat's output and nothing else"
rm -f "$CATSTUB/csvlens"
assert_not_contains "$(at_terminal 'cat sales.csv')" "table view" "without csvlens installed there is nothing to hint at"
printf '#!/bin/bash\nexit 0\n' > "$CATSTUB/csvlens"
chmod +x "$CATSTUB/csvlens"
out=$(cd "$D" && PATH="$CATSTUB:/usr/bin:/bin" zsh -c "alias cat='bat --style=auto'; source '$CATFN'; cat notes.md" 2>&1)
assert_eq "$out" "bat --style=auto notes.md" "a shell that still has the old cat alias takes the function without an error"

section "the up arrow recalls the last command; Ctrl+R is atuin's"
# Section 11's atuin block against a fake atuin that, like the real one,
# prints a Ctrl+R binding and binds the up arrow to its search screen unless
# its bind_up_arrow setting (ATUIN_BIND_UP_ARROW) says false.
ATUINFN="$TEST_TMP/atuin.zsh"
awk '/^if command -v atuin/{p=1} p{print} p && /^fi$/{exit}' "$ROOT/.zshrc-terminal-enhancements" > "$ATUINFN"
[[ -s "$ATUINFN" ]] || fail "the atuin block extracted from .zshrc-terminal-enhancements"
ATUINSTUB="$TEST_TMP/atuinstub"
mkdir -p "$ATUINSTUB"
cat > "$ATUINSTUB/atuin" <<'F'
#!/bin/bash
[[ "$1 $2" == "init zsh" ]] || exit 1
echo "bindkey '^R' atuin-search"
if [[ "${ATUIN_BIND_UP_ARROW:-true}" != false ]]; then
    echo "bindkey '^[[A' atuin-up-search"
    echo "bindkey '^[OA' atuin-up-search"
fi
F
chmod +x "$ATUINSTUB/atuin"
out=$(PATH="$ATUINSTUB:/usr/bin:/bin" zsh -c "source '$ATUINFN'; bindkey '^[[A'; bindkey '^[OA'; bindkey '^R'" 2>&1)
assert_contains "$out" '"^[[A" up-line-or-history' "the up arrow stays zsh's previous command"
assert_contains "$out" '"^[OA" up-line-or-history' "in the terminal's other cursor-key mode too"
assert_not_contains "$out" "atuin-up-search" "atuin's search screen is not on the up arrow"
assert_contains "$out" '"^R" atuin-search' "Ctrl+R opens atuin's search"
