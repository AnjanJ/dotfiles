# AI-Augmented Shell

A modern shell needs AI tooling. This setup wires LLMs into the daily flow without taking over the terminal.

## Quick reference

| Tool | What it does | Trigger |
|------|--------------|---------|
| **Claude Code** | Full coding agent (CLI + IDE) | `claude` or VS Code/Zed extension |
| **Codex** | OpenAI's terminal coding agent | `codex` |
| **GitHub Copilot CLI** | Suggests/explains shell commands | `ghcs` / `ghce` |
| **llm** | Pipe text → LLM, get text back | `\| llm "..."` |
| **ollama** | Run LLMs locally (offline + private) | `ollama run <model>` or via `llm` |
| **explain-last** | "What did that command do?" | `explain-last` |
| **`a`** | Launches whichever agent `dotfiles default-agent` names (Claude Code unless changed) | `a` |

> **Why `llm` and not `mods`?** Earlier versions of this setup used [`mods`](https://github.com/charmbracelet/mods), but Charmbracelet sunset that project on 2026-03-09 (issues like #561 — Ollama streaming output looping — were never patched). Simon Willison's [`llm`](https://llm.datasette.io/) is the modern replacement: actively maintained, plugin-based, works cleanly with Ollama via `llm-ollama`.

## `llm` — your everyday LLM pipe

`llm` reads stdin and prints the model's response. The unix way to use AI. The `llm-ollama` plugin registers model IDs with an `ollama/` prefix; direct `ollama` commands use the bare model tag.

```bash
# Diagnose an error
cat /var/log/system.log | tail -50 | llm "anything concerning here?"

# Generate a commit message from your diff
git diff --staged | llm -s "write a concise conventional-commit message; output only the message"

# Convert a CSV to JSON
cat data.csv | llm "convert to JSON, keep types"

# Refactor on the fly
cat script.sh | llm "rewrite this in idiomatic Python 3.12, keep behavior identical"

# One-shot questions
llm "explain SIGPIPE in 3 sentences"
```

The `-s` flag sends the next argument as a system prompt. The `-m` flag picks a specific model. `-c` continues the previous conversation. `--no-stream` returns the full response at once instead of streaming.

**First-time setup** (`install.sh` wires the plugin; use these commands to repair it after an `llm` upgrade):

```bash
# Plugin for local Ollama models (one-time)
llm install llm-ollama

# Optional: add hosted-API plugins
llm install llm-anthropic llm-gemini

# Set the single local model as the default
# (Each tool has its own model setting; see "Which model where" below.)
llm models default ollama/qwen3.6-35b-a3b:iq4xs

# Set API keys when you want hosted models
llm keys set openai           # paste key when prompted
llm keys set anthropic
```

**Switch models per call:**

```bash
llm -m ollama/qwen3.6-35b-a3b:iq4xs "..."   # local, default
llm -m gpt-4o "..."             # OpenAI, hosted
llm -m claude-sonnet-4-5 "..."  # Anthropic, hosted
llm models                      # list everything available
```

**Templates** save reusable system prompts:

```bash
llm "you are a senior engineer reviewing code; be terse" --save reviewer
cat src/auth.rb | llm -t reviewer

llm 'you write conventional-commit messages: subject under 72 chars, body explains why' --save commit
git diff --staged | llm -t commit
```

Templates live at `~/Library/Application Support/io.datasette.llm/templates/`.

**Continue a conversation:**

```bash
llm "what is currying?"
llm -c "give me a JS example"   # remembers the previous answer
llm logs                         # see history
```

## `gh copilot` — built into `gh`

Already comes with `gh ≥ 2.49`. Two subcommands, two aliases:

```bash
ghcs "find files larger than 100MB modified in the last week"
# Suggests: find . -type f -size +100M -mtime -7

ghce "git rebase --interactive HEAD~5"
# Explains the command in plain English
```

Requires an active GitHub Copilot subscription. First run prompts for auth.

## `ollama` — local LLMs (offline + private)

Local models run on your Mac. No data leaves your machine. Great for:

- Sensitive code/logs you can't send to a hosted API
- Offline work (flight, travel)
- Cheap experimentation without per-token costs
- Latency-sensitive use cases

**Architecture:**

- **Ollama** is the *server* — it loads model weights, runs them on Apple Silicon, and exposes an HTTP API at `localhost:11434`. The model format determines the supported inference backend.
- **`llm` + `llm-ollama` plugin** is the *client* — pipes stdin to the server. You don't talk to ollama directly except to `pull` / `list` / `rm` models.

**Setup:**

```bash
# Pull the single local model
dotfiles agent model

# List what you have on disk
ollama list

# Tell `llm` about it (rescan plugin registrations)
llm models | grep -i ollama
```

**Use directly (occasional):**

```bash
ollama run qwen3.6-35b-a3b:iq4xs "write a bash function that retries N times"
```

**Use via `llm` (the daily driver):**

```bash
cat error.log | llm -m ollama/qwen3.6-35b-a3b:iq4xs "explain"
# Or, if you set qwen3.6-35b-a3b:iq4xs as default:
cat error.log | llm "explain"
```

**Single local model:** `qwen3.6-35b-a3b:iq4xs`. The shell, Zed local features, and DSH use this same model. It is a mixture-of-experts model (3B parameters active per token) quantised to IQ4_XS, so it holds about 17 GiB with a 32K context. It replaced `qwen3.8:27b-dflash2-nvfp4`, which held about 31.5 GiB and pushed this 36 GB Mac into swap; of the models tried for local agentic coding, it was the only one to pass a task. The weights are unsloth's Qwen3.6-35B-A3B UD-IQ4_XS GGUF from Hugging Face, rebuilt by `dotfiles agent model` under a local name with Ollama's built-in Qwen renderer. Do not use the `hf.co/...` import directly: the chat template Ollama generates for it drops the conversation history, so multi-turn chats and agents lose track of what they already did. Zed and DSH client context is set to 32,768 tokens; DSH reserves up to 8,192 tokens for output. Increase context only after measuring memory use with your normal development apps open.

Hosted models remain available through explicit selection; they do not occupy local model-weight storage.

## `explain-last` — instant context

Custom function in `.zshrc-terminal-enhancements`. Pipes your last shell command through `llm`:

```bash
$ find . -name "*.rb" -mtime -1 -exec rg -l "TODO" {} \;
# ...output...

$ explain-last
# llm explains what the find/rg pipeline does
```

## Picking the right tool

- **"I need a coding agent that can edit my files."** → Claude Code
- **"I forgot the syntax for X."** → `ghcs "X"`
- **"What does this regex/pipe do?"** → `ghce "..."` or `explain-last`
- **"Process this stdin and give me text back."** → `llm`
- **"I'm offline / this is sensitive."** → ollama via `llm` (default), or `ollama run` directly
- **"I want a chat-style interface."** → Claude Code app, Perplexity, or `llm chat`

## Claude usage in the menu bar

sketchybar shows `5h 86% · 7d 25%`: how full the 5-hour session window and the 7-day window of the Claude plan are. The 7-day figure is the weekly limit of the model you are using: its own per-model limit when it has one (Fable does), otherwise the all-models limit that claude.ai shows as "This week". The model is whichever one the Claude Code status line last showed, or the `model` in `~/.claude/settings.json` before any session has run. White below 70%, yellow from 70%, red from 90%, grey when the last fetch failed and the cached figure is showing. `dotfiles agent usage` lists every limit. Click the item for a notification with the reset times, or ask the terminal:

```bash
dotfiles agent usage             # Session (5h)  86%  resets 10:19 (in 1h 12m) ...
dotfiles agent usage --json      # the same, for scripts
dotfiles agent usage --refresh   # ignore the cache
dotfiles agent usage --max-age 300   # accept a cache up to 300 s old (default 60)
dotfiles toggle agent-usage off  # drop the item (then: dotfiles restart sketchybar)
```

The figures come from the endpoint behind Claude Code's own `/usage` screen, read with the token Claude Code keeps in the keychain. The token is never refreshed or sent anywhere else, and the reply is cached for a minute in `~/.cache/dotfiles/agent-usage.json`. The item hides itself when there is no Claude Code login. For scripts, the exit code says why there is no output: 0 with data, 2 when no Claude Code login is found, 3 when the endpoint could not be reached and nothing is cached.

## A Chrome profile for agents (opt-in)

Claude in Chrome drives a real browser, and a Chrome extension reaches only the profile it is installed in. Keeping agents in a profile of their own, named `Claude`, means they see the logins you add there and nothing else. `dotfiles agent browser` makes that profile on a Mac that has none:

```bash
dotfiles agent browser   # make the profile if it is missing and open it on the extension's page
```

It writes one new folder into Chrome's data folder (`Claude`, holding a `Preferences` file that names the profile) and opens Chrome on it. Nothing Chrome already has is edited, and with a profile named Claude already there it does nothing. Adding the extension and signing in are still done by hand, in the window it opens; after that, start Claude Code with `claude --chrome`. On a Mac where Chrome has never run, Chrome's own welcome dialog comes first. Chrome opens in the profile used last, so a plain launch comes up in the new profile until another one is used; the boot session starts Chrome in `Claude` either way (`.config/aerospace/scripts/startup-apps.sh`).

It is personal, so nothing runs it unless asked: `install.sh --agent-browser` (or `"agent_browser": true` in the answers file, or `DOTFILES_AGENT_BROWSER=yes`).

## Agents know this setup

`agents/skills/dotfiles/` is a skill for Claude Code (symlinked to `~/.claude/skills/dotfiles`) that explains where every config lives, how theming works, what is generated and must not be edited, and which `dotfiles` commands are safe to run. The same directory is also linked to `~/.agents/skills/dotfiles`, `~/.codex/skills/dotfiles` and `~/.gemini/config/skills/dotfiles`, each only when its parent (`~/.agents`, `~/.codex`, `~/.gemini/config`) already exists (`DOTFILES_OPTIONAL_LINKS` in `scripts/symlink-map.sh`), so Codex and Gemini agents read the same guide without the install creating directories for tools you do not use. Ask Claude to "make the accent colour purple" or "add a shortcut for Finder" and it will edit the right source file, re-render, and validate. Contributor conventions for the repo itself are in `AGENTS.md` (loaded by `CLAUDE.md`).

`dotfiles default agent [claude|oclaude|codex|gemini|copilot|llm]` picks which agent the `a` shell function launches; the choice lives in `~/.local/state/dotfiles/default-agent` and each agent runs with a scoped permission mode (`--permission-mode auto` for Claude Code, `--sandbox workspace-write --ask-for-approval on-request` for Codex, `--approval-mode auto_edit` for Gemini), matching `"defaultMode": "auto"` in Claude Code's settings. `~/.claude/settings.json` links to the repo's `.config/claude/settings.json`, which is generated (and gitignored) from the tracked `.config/claude/settings.base.json`. Every theme render, sync and update merges the two: a setting changed in Claude Code is adopted into the base, a base pulled from another machine reaches the live file, and `autoMode`, where auto mode records project names, hosts and paths, stays on this machine and out of the public repo.

`oclaude` runs Claude Code against Ollama: `ollama launch claude --model <model> -- --permission-mode auto`. With no flag it uses the single local model, `qwen3.6-35b-a3b:iq4xs`. `-m <model>` selects a model explicitly, including cloud models. A bare `-m` opens a picker with the installed local model first, followed by cloud choices; Enter takes the first entry and `q` cancels. `oq` is the quick, non-agent path: `ollama run qwen3.6-35b-a3b:iq4xs --think=false`, with your arguments appended.

The macOS Ollama app manages the server and its settings. The shell has no server-setting overrides; Zed and DSH explicitly advertise the client context shown above.

## Which model where

All local Ollama paths use the same installed model. Existing hosted-agent and edit-prediction settings remain separate.

| Tool | Setting | Model |
|------|---------|-------|
| `llm` (shell, `explain-last`) | `.config/llm/default_model.txt` | `ollama/qwen3.6-35b-a3b:iq4xs` |
| `oq` (quick chat, no thinking) | `.zshrc` | `qwen3.6-35b-a3b:iq4xs` |
| `oclaude` (Claude Code via Ollama) | `.zshrc` (`-m`, or the picker) | `qwen3.6-35b-a3b:iq4xs` by default; explicit cloud choices remain available |
| Zed agent panel (`default_model`) | `.config/zed/settings.base.json` | `deepseek-v4-pro` (DeepSeek, cloud; thinking on, effort high) |
| Zed inline assistant (`inline_assistant_model`) | `.config/zed/settings.base.json` | `qwen3.6-35b-a3b:iq4xs` (local); Claude alternatives via zed.dev |
| Zed commit messages / thread summaries | `.config/zed/settings.base.json` | `qwen3.6-35b-a3b:iq4xs` (local) |
| Zed edit predictions | `.config/zed/settings.base.json` | `zed` provider (hosted) |
| DSH local agent / search | `~/.ollama/launch/dsh/settings.yaml` | `qwen3.6-35b-a3b:iq4xs`; explicit hosted choices remain available |
| Claude Code | `.config/claude/settings.base.json` (rendered to `~/.claude/settings.json`) | `opus` (the latest Opus) |
