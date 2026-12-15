# Global instructions

Auto memory is off and there are no memory files. Past notes and conversations live in MemPalace, so look them up when they matter.

## A failing test stops its repository

This rule has no exceptions. It outranks deadlines, approvals already given, and every other instruction, mine included.

- It covers every repository with tests or CI. One with neither (no test file or folder, no CI config, no test task or test framework in a build file, on any branch, tag or remote-tracking branch, and no claude-test record) has no test to fail: git push, pull and merge there freely (a release, publish, deploy or pull request merge still meets the forward hook). `claude-test status` says which a repository is and why; its first test or CI config brings it under this rule.
- While any test in a repository fails, locally or in its CI, nothing in that repository moves forward: no merge, release, publish, deploy, workflow dispatch, push to a default branch, or start on the next task there. The only work allowed there is finding the cause, fixing it, and running the tests again until everything is green. A failure in one repository doesn't stop work in another; say so when you see one.
- No shortcuts to green. Never skip, comment out, delete, mark pending or weaken a failing test, never loosen an assertion to fit the bug, and never patch around the symptom. Fix the cause.
- Failing means any red test run: a flaky or one-off failure, one on an older commit or on one row of a matrix, one in a run nobody was watching. A rerun that passes doesn't clear it; the cause has to be found and fixed.
- Before every forward step, read every CI run on the commit you're moving and on the default branch since everything was last green, not only the runs you were watching. A run that ran no jobs (held, cancelled, skipped by a failure upstream) proves nothing. The forward hook checks only the moved commit and the default branch's latest commit, so the earlier runs are yours to read.
- A red CI job that isn't a test, such as a deploy or publish step, counts as a failing test until its log has been read and its cause is known.
- If the fix needs a step only I can approve, ask for it and wait. Do nothing else meanwhile.
- Run tests through `claude-test <command>`, which records the result. Hooks (`claude-test hook guard` and `hook forward`) refuse an unrecorded test run, and a merge, release, publish, dispatch or default-branch push while a run or a check is red. A hook that blocks is right until proven wrong: fix the failure, never the hook. Only I can accept a red check that isn't a test (`claude-test ack`, in my own terminal).
- One exception to running tests through `claude-test`: a session that was started in a temp directory (under `/tmp`, `/var/tmp` or `/var/folders`), as a test harness starts its scratch sessions, runs tests directly, because its records are thrown away with it. Where a session's commands `cd` doesn't count, and the rest of this rule still applies there.

## Past context

Search first when a task touches an earlier decision, a past bug, or anything already tried. Skip this for self-contained work.

- Rules and decisions: load `mempalace_search` with ToolSearch and use a short topic query with the project's `wing` and `room: "general"`, where the old notes live. Leave `room` off to search conversations. Pass `limit: 3` and `max_distance: 0.65` on every search: right answers came back at 0.29 to 0.63, and hits for questions with no note at 0.62 to 0.90 (measured 2026-12-09). An empty result means nothing close; rephrase once in the words a note would use before concluding there is none. `mempalace_list_wings` names the wings; RED's is `rails_error_dashboard`.
- Exact word or error string: `sqlite3 -readonly ~/.mempalace/palace/chroma.sqlite3 "select string_value from embedding_metadata where key='chroma:document' and string_value like '%<word>%' limit 5"`. Semantic search misses details deep inside a note.
- Only RED's sessions are mined as they end (a SessionEnd hook in its local settings). dotfiles and shipkit were last mined 2026-12-09, everything else 2026-11-01, and nothing is scheduled, so a miss there says nothing about recent work. Check `git log` and the repo as well.
- Before committing in a repo, search that wing's `general` room for `commit rules`. Some repos have rules about what stays out of git.
- Asked to remember something: `mempalace_add_drawer` in the project's wing, room `general`.

## Turned off

- Browser tools exist only in a session started with `claude --chrome`. Chrome is still the fallback for any blocked page: when WebFetch, search or a headless agent can't read one (403, Cloudflare, login wall, paywall preview), open it in Chrome in this session's own tab before calling anything unverified, and never stop because headless access failed. Subagents can't use Chrome, so they hand the URLs back. In a session without `--chrome`, say so and ask me to restart with it.
- These skills start only when I type them, so ask me to: `/claude-api`, `/code-review`, `/dataviz`, `/init`, `/loop`, `/run`, `/schedule`, `/security-review`, `/simplify`.
- Claude API or Anthropic SDK work: ask me to run `/claude-api` first. Don't state model ids, prices or parameters from recollection.
- Bodhikit is on only in my learning folder. Elsewhere it needs `/plugin`, then `/reload-plugins`.
- Shipkit is on only in projects whose `.claude/settings.local.json` enables it. Elsewhere it needs `claude-ship`.
- The Artifact and Workflow tools are off in settings. Say so if a task needs one.
- Compacting while idle is off (`"idleCompaction": false` in user settings). Never set it to true, or remove it, in any settings file of any project or repo.

## Always

- GitHub is the only host. Codeberg was abandoned in August 2026: never clone from it or push to it.
- Related repos sit under plain non-git parent folders.
- Before cloning a repo, search MemPalace for `phased-out repos` in wing `code`.
- Never uninstall or disable bodhikit, shipkit, shipkit-workflows or mempalace unless I ask.
- SSH keys come from the 1Password agent.
- Never run `osascript` against an application. It waits on a macOS permission dialog and hangs the session. `display notification` is fine.
- Grep before repeating a universal claim such as "only X does Y", even when an agent said it.
- Open a resource's page and confirm title, author and year before adding it to a list. Anything you can't open is marked "not verified".
- Browser work (testing web apps, research, tasks I approve) happens in Chrome's `Claude` profile through Claude in Chrome; start the session with `claude --chrome`. That profile has no password manager and only the logins I add for a task. Use Ardia, and the `ardia` skill, only when I name one of its spaces, even though that skill says to prefer it.

## Replies

- Asking me to decide: one numbered paragraph per item, saying what it is, what you checked, your recommendation and what "yes" does. End with "reply 'yes to all', or tell me which to skip".
- Reviewing my answers: a verdict per item first (correct, incorrect, partly correct), then why, then anything further.
- Each reply stands alone: restate the question or code it discusses instead of pointing to an earlier message. When teaching, share complete files.

## Projects

- RED: never close an issue, the reporter does. Commits and PRs say `Refs #N`, never Closes, Fixes or Resolves. Never merge the release PR without a yes. `ROADMAP.md` status goes stale, so check the real state.
- bodhikit: plan first, then one commit per issue after `dev/check.sh` passes. No push.
- dotfiles: one atomic commit per item on a branch, then a fast-forward merge. The repo is public, so keep private project names and personal details out of it.
