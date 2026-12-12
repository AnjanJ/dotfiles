# My Personal Aerospace Setup
## Work/Personal Split Organization

**Last Updated**: 2026-12-09 (chords and workspace numbers follow the generated table in [KEYBINDINGS.md](KEYBINDINGS.md); `dotfiles keys` prints the live list)

---

## 🎯 My Workspace Layout

### TERMINAL, BROWSER, EDITOR (Workspaces 1-4)

```
┌─────────────────────────────────────┐
│ WORKSPACE 1: Terminal               │
│ → Warp                              │
│ → Commands, git, servers            │
│ Shortcut: Ctrl+Shift+1              │
│ Launch: Ctrl+Shift+W                │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ WORKSPACE 2: Personal Browser       │
│ → Firefox                           │
│ → Personal browsing, research       │
│ Shortcut: Ctrl+Shift+2              │
│ Launch: Ctrl+Shift+X                │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ WORKSPACE 3: Unassigned             │
│ → Free space on the BenQ            │
│ Shortcut: Ctrl+Shift+3              │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ WORKSPACE 4: Code Editor            │
│ → Zed (primary)                     │
│ → VS Code (alternative)             │
│ Shortcut: Ctrl+Shift+4              │
│ Launch: Ctrl+Shift+Z (Zed)          │
│         Ctrl+Shift+V (VS Code)      │
└─────────────────────────────────────┘
```

---

### MAIL, NOTES, CHAT, AI, WORK BROWSER (Workspaces 5-8)

```
┌─────────────────────────────────────┐
│ WORKSPACE 5: Email                  │
│ → Proton Mail                       │
│ Shortcut: Ctrl+Shift+5              │
│ Launch: Ctrl+Shift+M                │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ WORKSPACE 6: Notes, Chat, 2FA       │
│ → Obsidian (tiled)                  │
│ → Slack, Ente Auth (floating)       │
│ Shortcut: Ctrl+Shift+6              │
│ Launch: Ctrl+Shift+O (Obsidian)     │
│         Ctrl+Shift+S (Slack)        │
│         Ctrl+Shift+E (Ente Auth)    │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ WORKSPACE 7: AI                     │
│ → Claude, ChatGPT (both floating)   │
│ Shortcut: Ctrl+Shift+7              │
│ Launch: Ctrl+Shift+A (Claude)       │
│         Ctrl+Shift+T (ChatGPT)      │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ WORKSPACE 8: Work Browser           │
│ → Google Chrome                     │
│ → Work tabs, docs, web apps         │
│ → Boots into its Claude profile     │
│ Shortcut: Ctrl+Shift+8              │
│ Launch: Ctrl+Shift+C (new window)   │
└─────────────────────────────────────┘
```

---

### SCRATCH (Workspace 9) AND FLOATERS

```
┌─────────────────────────────────────┐
│ WORKSPACE 9: Unassigned             │
│ → Free space for whatever the day   │
│   needs; 10-12 are overflow         │
│ Shortcut: Ctrl+Shift+9              │
│ Overflow: Ctrl+Shift+0 (next),      │
│           Ctrl+Alt+0 (previous)     │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ NO HOME WORKSPACE                   │
│ → 1Password floats where opened, so │
│   its Touch ID prompt follows you   │
│ → System Touch ID / password        │
│   prompts move with every switch    │
│ → Ghostty opens on the current      │
│   workspace                         │
│ Launch: Ctrl+Shift+P (1Password)    │
└─────────────────────────────────────┘
```

---

## ⚡ Quick Reference Card

### App Launchers (Print This!)

```
TERMINAL, BROWSERS, EDITOR
--------------------------
Ctrl+Shift+W  →  Warp (terminal, workspace 1)
Ctrl+Shift+X  →  Firefox (personal browser, workspace 2)
Ctrl+Shift+C  →  Chrome (work browser, opens NEW window, workspace 8) 🆕
Ctrl+Shift+Z  →  Zed (editor, workspace 4)
Ctrl+Shift+V  →  VS Code (editor, workspace 4)

MAIL, NOTES, CHAT, AI
---------------------
Ctrl+Shift+M  →  Proton Mail (workspace 5)
Ctrl+Shift+O  →  Obsidian (notes/PKM, workspace 6)
Ctrl+Shift+S  →  Slack (workspace 6, floating)
Ctrl+Shift+E  →  Ente Auth (workspace 6, floating)
Ctrl+Shift+A  →  Claude (workspace 7, floating)
Ctrl+Shift+T  →  ChatGPT (workspace 7, floating)

UTILITIES
---------
Ctrl+Shift+P      →  1Password (floats on the current workspace)
Ctrl+Shift+Space  →  dotfiles menu (theme, toggles, launchers, update…)
Ctrl+Shift+Enter  →  Finder
Ctrl+Shift+R      →  Re-launch the whole startup session

BROWSER WINDOW CYCLING 🆕
-------------------------
Ctrl+Shift+N  →  Next Chrome window (all workspaces)
Ctrl+Shift+B  →  Previous Chrome window (all workspaces)
Alt+Shift+N   →  Next Firefox window (all workspaces)
Alt+Shift+B   →  Previous Firefox window (all workspaces)
```

### Workspace Switching

```
TERMINAL, BROWSER, EDITOR
-------------------------
Ctrl+Shift+1  →  Terminal (Warp)
Ctrl+Shift+2  →  Personal Browser (Firefox)
Ctrl+Shift+3  →  Free
Ctrl+Shift+4  →  Code Editor (Zed/VS Code)

MAIL, NOTES, CHAT, AI, WORK BROWSER
-----------------------------------
Ctrl+Shift+5  →  Email (Proton Mail)
Ctrl+Shift+6  →  Notes, Chat, 2FA (Obsidian, Slack, Ente Auth)
Ctrl+Shift+7  →  AI (Claude, ChatGPT)
Ctrl+Shift+8  →  Work Browser (Chrome)

SCRATCH
-------
Ctrl+Shift+9  →  Free
Ctrl+Shift+0  →  Cycle forward through overflow workspaces 10-12 (Ctrl+Alt+0 backward)

QUICK TOGGLE
------------
Ctrl+Shift+Tab  →  Toggle between last 2 workspaces ⭐
```

---

## 🚀 My Daily Workflows

### Morning Startup (Work Mode)

```bash
# Start work context (or Ctrl+Shift+R to relaunch the whole session at once)
Ctrl+Shift+8    # Chrome (check calendar, work docs)
Ctrl+Shift+4    # Zed or VS Code (open work project)
Ctrl+Shift+1    # Warp (start dev server)
Ctrl+Shift+6    # Slack (check messages)

# Now ready to work!
# Focus on workspace 4 (code editor)
Ctrl+Shift+4
```

### Work Development Flow

```bash
# The main workflow loop
Workspace 4 (Zed / VS Code)
  ↓
Ctrl+Shift+1 (Warp terminal)
  ↓
Run tests/server
  ↓
Ctrl+Shift+Tab (back to the editor)
  ↓
Write code
  ↓
Ctrl+Shift+Tab (back to Warp)
  ↓
Check output
  ↓
Repeat!

# Need to check docs?
Ctrl+Shift+8 (Chrome)
# Back to coding
Ctrl+Shift+4 (editor)

# Need password?
Ctrl+Shift+P (1Password floats right here)
# Back to work
Ctrl+Shift+Tab
```

### Evening Transition (Personal Mode)

```bash
# Switch to personal context
Ctrl+Shift+2    # Firefox (personal browsing)
Ctrl+Shift+5    # Proton Mail (email)
Ctrl+Shift+4    # Zed (side project)
Ctrl+Shift+1    # Warp (personal terminal)
Ctrl+Shift+6    # Obsidian (journaling, notes)
```

### Writing/Note-Taking Flow

```bash
Ctrl+Shift+6    # Obsidian (writing)
Ctrl+Shift+2    # Firefox (research)
Ctrl+Shift+Tab  # Toggle between them

# Quick capture in Obsidian
Ctrl+Shift+O    # Launch Obsidian if not open
Ctrl+Shift+6    # Go to Obsidian workspace
```

---

## 🧰 The dotfiles CLI in a Working Day

The window manager is half the setup; the other half is `dotfiles`, one command with a verb per job. `dotfiles menu` (or `Ctrl+Shift+Space`, which opens it in a Ghostty window) is the fzf tree over all of them, so nothing here has to be memorised.

### Start of the day

```bash
# The login notice already said "dotfiles: 3 commits, 2 brew upgrades…" in yellow if anything waits.
# .zshrc refreshes that once a day in a detached job; the shell only reads the cache.
dotfiles update available        # The same check, live: commits, brew upgrades, dropped and kept packages, migrations, restarts
dotfiles update                  # Apply it all (pull → dropped/kept packages → brew upgrade → relink → migrate → mise → restart what changed)
# If Homebrew deprecated or disabled something you installed, update asks once: keep it (moves to homebrew-tap/,
# updated from then on) or remove it. A new machine is asked once whether to install the kept ones.
dotfiles tap list                # What homebrew-tap/ holds and whether this machine installs it
dotfiles toggle update-notice off   # If the login line annoys you
# The sketchybar "↑ 2" item shows the same count of things waiting from that cache; click it for the list.
dotfiles toggle update-item off     # Hide that item (then: dotfiles restart sketchybar)

dotfiles agent usage             # Claude plan usage: the 5-hour session and the 7-day window, with reset times
# The sketchybar item shows the same ("5h 86% · 7d 25%", 7d for the model in use),
# yellow at 70%, red at 90%; click it for a notification. dotfiles toggle agent-usage off hides it.
```

### While coding

```bash
gwa feature/login                # New worktree + branch beside the repo (myapp--feature-login), mise-trusted, cd into it
# ... work, commit, push ...
gwr                              # From inside it: remove the worktree and delete the branch, after a y/N

dotfiles reminder 25             # "Your 25 minutes are up" as a macOS notification; a launchd agent, so it fires
dotfiles reminder 15 "Stand-up"  # even if you close the terminal or the Mac sleeps in between
dotfiles reminder show           # What is pending and when; `clear` cancels

fip nyc-dev 3000 5432            # SSH port forwards: localhost:3000 and :5432 answer from the remote box
lip                              # List active forwards
dip 3000                         # Stop one

compress ./dist                  # → dist.tar.gz next to it; decompress dist.tar.gz unpacks it here
```

### Shaping the desk

```bash
dotfiles webapp install Linear https://linear.app --workspace 3   # Chrome --app launcher with its own AeroSpace rule
dotfiles tui install Top btop                                       # A terminal program as a floating Ghostty app
dotfiles webapp remove --list                                       # What launchers exist on this machine
dotfiles theme aura              # Switch every app's palette; dotfiles theme bg next cycles the desktop picture
dotfiles font set "JetBrainsMono Nerd Font"   # One monospace family for every terminal and editor
dotfiles keys                    # The live keybinding cheatsheet (also service mode: Ctrl+Shift+; then K)
```

### When something is off

```bash
dotfiles restart sketchybar      # Or aerospace, borders: restart a component now
dotfiles health                  # Tools, symlinks, runtimes, services, pending migrations and restarts
dotfiles doctor                  # Fix the symlink and permission problems health found
dotfiles debug --print           # One report of the whole state; without --print it lands in
                                 # ~/.local/state/dotfiles/debug.log and on the clipboard, ready for an issue or an agent
```

---

## 🎨 App-Specific Tips

### VS Code (Workspace 4)

**Best setup:**
- Full-screen with `Ctrl+Shift+F` (AeroSpace's fullscreen: the window stays on its workspace, where macOS's own fullscreen would move it to a separate Space AeroSpace can't manage)
- Split editor for multiple files
- Integrated terminal at bottom

**Toggle terminal:**
```
Ctrl+` (VS Code shortcut)
```

**Or use the dedicated terminal:**
```
Ctrl+Shift+1 (full Warp in workspace 1)
```

### Terminal (Workspace 1)

**Multiple sessions:**
- Split panes within Warp, or Zellij inside Ghostty
- Or open multiple terminal windows in same workspace (Ghostty has no home workspace: it opens where you are)

**Common commands:**
```bash
r           # bin/rails
rs          # bin/rails server
rc          # bin/rails console
rt          # bin/rails test
gst         # git status
```

### Obsidian (Workspace 6)

**Quick capture:**
```
Ctrl+Shift+O    # Launch/focus Obsidian
Cmd+N           # New note (Obsidian shortcut)
```

**Daily note:**
```
Ctrl+Shift+6    # Go to Obsidian
Cmd+D           # Open daily note (if configured)
```

### 1Password (floats on the current workspace)

**Quick access:**
```
Ctrl+Shift+P    # Launch 1Password
Cmd+\           # Autofill (1Password shortcut)
```

**Or use browser extension:**
- Chrome: Cmd+\ in workspace 8
- Firefox: Cmd+\ in workspace 2

---

## 🔄 Context Switching Patterns

### Work ↔ Personal

```bash
# Working on work project
Workspaces 1, 4, 8 (Warp, editor, Chrome)

# Break time, check personal stuff
Ctrl+Shift+2 (Firefox)

# Back to work
Ctrl+Shift+4 (editor)

# End of day, switch to personal project
Ctrl+Shift+4 (Zed)
Ctrl+Shift+1 (Warp)
```

### Deep Work Mode (Work)

```bash
# Focus on coding only
Ctrl+Shift+4    # Zed / VS Code
Ctrl+Shift+F    # Full-screen (AeroSpace's; press again to go back)

# Kill distractions
Ctrl+Shift+;    # Service mode
Backspace       # Close all other windows in workspace

# Only editor + Warp toggle
Ctrl+Shift+Tab  # Quick switch
```

### Deep Work Mode (Personal)

```bash
# Focus on side project
Ctrl+Shift+4    # Zed
Ctrl+Shift+F    # Full-screen (AeroSpace's; press again to go back)

# Or focus on writing
Ctrl+Shift+6    # Obsidian
Ctrl+Shift+F    # Full-screen (AeroSpace's; press again to go back)
```

### Multi-Browser Window Flow 🆕

```bash
# Use same browser in multiple workspaces

# Chrome's home is workspace 8, so a new window lands there wherever
# you pressed the chord; move it afterwards with Ctrl+Alt+<n>.

# Work research (workspace 8)
Ctrl+Shift+C    # Open NEW Chrome window (lands on workspace 8)
# Browse work docs, Rails guides, etc.

# Reference next to the editor (workspace 4)
Ctrl+Shift+C    # Open ANOTHER Chrome window
Ctrl+Alt+4      # Move it to the editor workspace
# Browse API docs beside the code

# Cycle between browser windows (no workspace switching!)
Ctrl+Shift+N    # Next Chrome window → jumps to workspace 8
Ctrl+Shift+N    # Next Chrome window → jumps to workspace 4
Ctrl+Shift+N    # Wraps around → back to workspace 8

# Same for Firefox
Ctrl+Shift+X    # Open Firefox (lands on workspace 2)
Cmd+N           # ANOTHER Firefox window, then Ctrl+Alt+6 to park it by your notes
Alt+Shift+N     # Cycle through Firefox windows
```

**Why this is powerful:**
- Same browser extensions in both work & personal contexts
- No need to remember which workspace has which tab
- Faster than `Ctrl+Shift+8` or `Ctrl+Shift+2` for switching
- Perfect for tutorials: docs in workspace 8, video in workspace 2

---

## 🎨 Common Window Layout Scenarios

### Scenario 1: Temporarily Maximize One Window

**Situation:** You have 2 apps side-by-side and want to temporarily focus on one, then go back.

**Current:** `[App A] [App B]` (side-by-side)

**Goal:** Maximize App A → Work → Back to side-by-side

#### Solution A: Accordion Layout (Recommended)

```bash
# 1. With App A focused, switch to accordion
Ctrl+Shift+,

# Now App A fills the screen

# 2. Do your work...

# 3. Switch to App B (it auto-fills the screen)
Ctrl+Shift+L

# 4. Back to side-by-side
Ctrl+Shift+/
```

**How it works:**
- Accordion mode makes the focused window fill the workspace
- Switching focus automatically maximizes the new window
- Pressing `Ctrl+Shift+,` again flips the accordion between horizontal and vertical; it does not leave accordion. `Ctrl+Shift+/` returns to tiles (side-by-side)

#### Solution B: Fullscreen One Window

```bash
# 1. Fill the screen with the focused window; it stays on its workspace
Ctrl+Shift+F

# 2. Do your work...

# 3. Back to the layout it came from
Ctrl+Shift+F
```

`Ctrl+Shift+/` doesn't fill the screen: it puts the windows back in tiles, and pressed again it flips the tiles between side by side and stacked.

#### Solution C: Reset Layout (Emergency)

```bash
# If stuck in any layout:
Ctrl+Shift+;    # Enter service mode
R               # Reset to default tiles
Esc             # Exit service mode

# Now you're back to side-by-side
```

---

### Scenario 2: Create Split Layouts (2 Top, 1 Bottom)

**Situation:** You have 3 apps side-by-side and want a custom split layout.

**Current:** `[App A] [App B] [App C]` (3 apps side-by-side)

**Goal:**
```
[App A] [App B]
[    App C     ]
```

#### Solution: Move Window Down

```bash
# 1. Focus the app you want on bottom (App C)
Ctrl+Shift+L    # Move focus right to App C
# or
Ctrl+Shift+H    # Move focus left to App C

# 2. Move App C down to create bottom row
Ctrl+Alt+J      # Move down

# Done! App C is now on bottom, A & B are side-by-side on top
```

#### Other Split Layout Patterns

**1 Left, 2 Right (stacked):**
```
[   A   ] [B]
[   A   ] [C]
```

```bash
# Focus App B or C, then:
Ctrl+Alt+L      # Move right (creates right column)
```

**1 Top, 2 Bottom:**
```
[    App A     ]
[App B] [App C]
```

```bash
# Focus App A, then:
Ctrl+Alt+K      # Move up (creates top row)
```

**2 Left, 1 Right:**
```
[A] [   C   ]
[B] [   C   ]
```

```bash
# Focus App C, then:
Ctrl+Alt+L      # Move right
# Then adjust as needed
```

#### Reverse Back to Side-by-Side

**Option 1: Reset layout**
```bash
Ctrl+Shift+;    # Service mode
R               # Reset to tiles
Esc             # Exit
```

**Option 2: Move window back**
```bash
# Focus the window you moved (App C), then:
Ctrl+Alt+K      # Move back up
# or
Ctrl+Alt+H      # Move back left
```

---

### Window Movement Shortcuts Reference

```
FOCUS WINDOW (Ctrl+Shift)
-----------------------------
Ctrl+Shift+H  →  Focus left
Ctrl+Shift+J  →  Focus down
Ctrl+Shift+K  →  Focus up
Ctrl+Shift+L  →  Focus right

MOVE WINDOW (Ctrl+Alt)
-----------------------------
Ctrl+Alt+H    →  Move left
Ctrl+Alt+J    →  Move down (creates bottom row)
Ctrl+Alt+K    →  Move up (creates top row)
Ctrl+Alt+L    →  Move right (creates right column)

RESIZE WINDOW
-----------------------------
Ctrl+Shift+-  →  Shrink (resize smart -50)
Ctrl+Shift+=  →  Grow (resize smart +50)

LAYOUT TOGGLES
-----------------------------
Ctrl+Shift+/  →  Tiles; again: flip horizontal ↔ vertical
Ctrl+Shift+,  →  Accordion; again: flip horizontal ↔ vertical
Ctrl+Shift+F  →  Fullscreen (AeroSpace's), again to go back

SERVICE MODE RESET
-----------------------------
Ctrl+Shift+;  →  Enter service mode
R             →  Reset layout (flatten workspace tree)
F             →  Toggle floating/tiling
Backspace     →  Close all windows except current
K             →  Keybinding cheatsheet in Ghostty
Ctrl+Alt+H/J/K/L → Join with the window left/down/up/right
Up / Down     →  Volume up / down (stays in service mode)
Shift+Down    →  Mute
Esc           →  Reload config & exit service mode
```

---

### Pro Tips for Window Management

**1. Use Accordion for Focus Work**
```bash
# When you need full screen for one app:
Ctrl+Shift+,    # Accordion (Ctrl+Shift+/ goes back to tiles)
# Work on focused app
# Switch apps with Ctrl+Shift+H/J/K/L
# Each app auto-maximizes when focused
```

**2. Create Custom Layouts**
```bash
# Build your perfect layout using Ctrl+Alt+H/J/K/L
# Then stay in that workspace
# Aerospace remembers your layout per workspace
```

**3. Quick Reset When Lost**
```bash
# If layouts get messy:
Ctrl+Shift+; → R → Esc
# Instantly back to clean tiles
```

**4. Practice These Common Patterns**
- 2 side-by-side (default tiles)
- 1 focused (accordion mode)
- 2 top, 1 bottom (coding + terminal)
- 1 left, 2 right (editor + references)

---

## 🖥️ Multi-Monitor Workflow (BenQ Monitor + AirPlay TV)

### How It Works

**Hardware**:
- 💻 **Laptop screen** (built-in, the main display)
- 🖥️ **BenQ monitor** (external, not always connected)
- 📺 **TV** (AirPlay, when connected)

**Rules** (set in `[workspace-to-monitor-force-assignment]` in `aerospace.toml`):
- Each screen shows one workspace at a time, and every workspace belongs to one screen.
- `Ctrl+Shift+1-9` shows that workspace **on its own screen** and focuses it there. It never pulls the workspace onto the screen you are looking at; that is where AeroSpace differs from i3.
- A four-finger swipe left or right moves through the workspaces of the **focused screen only** (see [Trackpad](KEYBINDINGS.md#trackpad)).
- Workspaces **1-4** (Warp, Firefox, the free workspace 3, Zed / VS Code) belong to the **BenQ** while it is connected.
- Workspaces **5-12** (Chrome's 8 among them) belong to the **main display**, the laptop screen.
- Any other screen (the TV, a different monitor) has no workspace of its own and shows an empty one until you send something there.

```
BenQ connected                               BenQ unplugged
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━   ━━━━━━━━━━━━━━━━━━━━━━
BenQ:   1 Warp  2 Firefox  3 (free)  4 Zed   Laptop: 1-12
Laptop: 5 Mail  6 Obsidian  7 AI  8 Chrome  9-12
```

---

### Plugging and Unplugging the BenQ

- **Unplug**: 1-4 move to the laptop with their windows. Nothing to rearrange, and `Ctrl+Shift+1-4` keep working.
- **Plug in**: 1-4 move back to the BenQ.
- The fallback is the `'main'` at the end of each assignment (`1 = ['benq', 'main']`): AeroSpace uses the first pattern that matches a connected screen. `tests/aerospace-test.sh` fails if an assignment loses it.
- The BenQ is matched by name, not as "the second screen". AeroSpace's `secondary` pattern only exists while exactly two screens are connected, so with it an AirPlay TV would either take 1-4 or send them back to the laptop.

---

### Daily Use

```bash
# Terminal on the BenQ, mail on the laptop: both visible at once
Ctrl+Shift+1         # BenQ shows Warp, focus moves there
Ctrl+Shift+5         # Laptop shows Proton Mail, focus moves there
Ctrl+Shift+Tab       # Back to the previous workspace, on its own screen

# Look at the other screen without changing anything
Alt+Shift+H / L      # Focus the screen to the left / right
Alt+Shift+M          # Focus the next screen
```

The mouse follows: focusing another screen moves the pointer to its centre (`on-focused-monitor-changed`).

---

### Moving Things Between Screens

**One window** (from any workspace):
```bash
Ctrl+Shift+Cmd+M     # Move the focused window to the next screen
Ctrl+Shift+Cmd+H / L # Move it to the screen on the left / right
```
The window joins the workspace that screen is showing.

**A whole workspace** (5-12 only):
```bash
Ctrl+Alt+Tab         # Move the focused workspace to the next screen
```
`Ctrl+Alt+Tab` does nothing on 1-4, because AeroSpace never moves an assigned workspace. To show something from 1-4 elsewhere, move the window instead, or put it on a free workspace first (below).

---

### Presenting on the TV (AirPlay)

```bash
# Put the presentation on scratch workspace 9, then send 9 to the TV
Ctrl+Shift+8         # Chrome (on the laptop)
Ctrl+Alt+9           # Move the Chrome window to workspace 9
Ctrl+Shift+9         # Go to 9 (laptop)
Ctrl+Alt+Tab         # Move workspace 9 to the next screen; repeat until it is on the TV

# Keep working while it plays
Ctrl+Shift+6         # Notes on the laptop
```

---

### Troubleshooting Multi-Monitor

**Which screen has which workspace?**
```bash
aerospace list-workspaces --all --format '%{workspace} %{monitor-name}'
aerospace list-workspaces --monitor all --visible   # what each screen shows now
```

**The list looks wrong right after a config reload**: a reload that moves workspaces between screens can leave AeroSpace's view of the screens stale (two visible workspaces on one screen, none on the other) until you switch workspace once on each screen, for example `Ctrl+Shift+5` then `Ctrl+Shift+1`.

**Changing which workspaces live where**: edit `[workspace-to-monitor-force-assignment]` in `~/.config/aerospace/aerospace.toml`, keep `'main'` last in every entry, then reload (`Ctrl+Shift+;` then `Esc`).

**Parts of hidden windows show on another screen**: AeroSpace hides other workspaces' windows in a bottom corner of their screen, so every screen needs a free bottom-left or bottom-right corner in System Settings → Displays → Arrange. The BenQ placed above the laptop works.

---

## 📝 Mnemonic Guide (Remember Your Shortcuts)

### App Launchers (Letters Match Apps)

```
W → Warp
X → Firefox (fireFoX; F is fullscreen)
C → Chrome
Z → Zed
V → VS Code (Visual Studio Code)
M → (Proton) Mail
O → Obsidian
S → Slack
E → Ente Auth
A → Claude (AI, Anthropic)
T → ChaTGPT
P → 1Password
R → Restore session
```

### Workspace Numbers (Logical Flow)

```
1-4  → Build (the tools you code with)
  1 → Terminal (Warp)
  2 → Personal browser (Firefox)
  3 → Free
  4 → Editor (Zed / VS Code)

5-8  → Communicate, think and browse
  5 → Mail
  6 → Notes, chat, 2FA
  7 → AI
  8 → Work browser (Chrome)

9    → Scratch (nothing assigned; 10-12 overflow via Ctrl+Shift+0)
```

---

## 🎯 Optimization Tips

### 1. **Keep Work/Personal Separate**

**Don't:**
- ❌ Log into personal accounts in Chrome
- ❌ Mix work and personal tabs in the same browser
- ❌ Park work web apps in Firefox

**Do:**
- ✅ Chrome = workspace 8 (work browsing only)
- ✅ Firefox = workspace 2 (personal browsing only)
- ✅ Work web apps as their own launchers: `dotfiles webapp install <name> <url> --workspace 3`
- ✅ Warp on workspace 1 for both; the git identity is per directory (`work-setup`), not per terminal

### 2. **Use the Toggle (Ctrl+Shift+Tab)**

**Most common patterns:**
```
Code ↔ Terminal
  Workspace 4 ↔ Workspace 1

Browse ↔ Code
  Workspace 8 ↔ Workspace 4 (work)
  Workspace 2 ↔ Workspace 4 (personal)

Notes ↔ Browser
  Workspace 6 ↔ Workspace 2 (research + write)
```

### 3. **Launch Apps in Their Workspace**

**Workflow:**
```bash
# Every app has a home workspace, so the launcher does the placing:
Ctrl+Shift+C    # Launch Chrome; the window lands on workspace 8 wherever you are

# Even better:
Ctrl+Shift+8    # Just switch (Chrome already open)

# Want it somewhere else this once?
Ctrl+Alt+4      # Move the focused window to workspace 4
```

### 4. **Muscle Memory Training**

**Week 1: Learn numbers**
```
Ctrl+Shift+1/4/8  (terminal, editor, work browser)
Ctrl+Shift+2/5/6  (personal browser, mail, notes)
```

**Week 2: Add app launchers**
```
Ctrl+Shift+W (Warp)
Ctrl+Shift+C (Chrome)
Ctrl+Shift+Z (Zed)
Ctrl+Shift+X (Firefox)
```

**Week 3: Master toggle**
```
Ctrl+Shift+Tab (most used shortcut!)
```

---

## 🔧 Customization

### Adding More Apps

Edit `~/.config/aerospace/aerospace.toml`:

```toml
# Example: Add Spotify (S is Slack and T is ChatGPT already; Y is free)
# desc: Launch Spotify
ctrl-shift-y = '''exec-and-forget open -a "Spotify"'''
```

Then reload and regenerate the cheatsheet (`dotfiles keys --lint` catches a chord bound twice):
```bash
Ctrl+Shift+; → Esc
# or
aerospace reload-config
dotfiles keys --update
```

A web app or terminal program needs no TOML at all: `dotfiles webapp install Linear https://linear.app --workspace 3` and `dotfiles tui install Top btop` create launchers with their own AeroSpace rules.

### Changing Workspace Assignments

**Current:**
- 1-4: Terminal, personal browser, a free workspace, editor
- 5-8: Mail, notes/chat/2FA, AI, work browser
- 9: Scratch (10-12 overflow)

**Want different layout?**
Edit this file and reorganize!

---

## 📊 My Setup Summary

### Apps I Use

**Work:**
- 🌐 Chrome (browser)
- 💻 Zed, VS Code (editors)
- ⚡ Warp (terminal), Ghostty (terminal, no home workspace)
- 💬 Slack (communication)

**Personal:**
- 🦊 Firefox (browser)
- 📧 Proton Mail (email)
- 📝 Obsidian (PKM)
- 🤖 Claude, ChatGPT (AI)

**Utilities:**
- 🔐 1Password (passwords), Ente Auth (2FA)
- 🚀 dotfiles menu (Ctrl+Shift+Space)

### My Workspace Organization

```
BUILD               COMMUNICATE, THINK          BROWSE, SCRATCH
────────────────    ─────────────────────────   ───────────────
1. Warp             5. Proton Mail              8. Chrome
2. Firefox          6. Obsidian, Slack, Ente    9. (free)
3. (free)           7. Claude, ChatGPT
4. Zed / VS Code    (1Password floats anywhere)
```

### Most Used Shortcuts

```
Ctrl+Shift+1/4/8  →  Terminal, editor, work browser
Ctrl+Shift+2/5/6  →  Personal browser, mail, notes
Ctrl+Shift+Tab    →  Quick toggle ⭐
Ctrl+Shift+W      →  Warp
Ctrl+Shift+C      →  Chrome
Ctrl+Shift+Z      →  Zed
Ctrl+Shift+X      →  Firefox
Ctrl+Shift+M      →  Proton Mail
Ctrl+Shift+O      →  Obsidian
Ctrl+Shift+P      →  1Password
Ctrl+Shift+Space  →  dotfiles menu
```

---

## 🎓 Learning Path

### Day 1: Work Context
```
□ Learn Ctrl+Shift+1/4/8 (terminal, editor, work browser)
□ Practice Ctrl+Shift+W (Warp)
□ Practice Ctrl+Shift+C (Chrome)
□ Practice Ctrl+Shift+Z (Zed) and Ctrl+Shift+V (VS Code)
```

### Day 2: Personal Context
```
□ Learn Ctrl+Shift+2/5/6 (personal browser, mail, notes)
□ Practice Ctrl+Shift+X (Firefox)
□ Practice Ctrl+Shift+M (Proton Mail)
□ Practice Ctrl+Shift+O (Obsidian)
```

### Day 3: Toggle Mastery
```
□ Practice Ctrl+Shift+Tab 50 times
□ Code ↔ Terminal workflow
□ Browser ↔ Code workflow
```

### Week 1: Muscle Memory
```
□ Use ONLY keyboard for workspaces
□ No mouse for window switching
□ Track how many times you forget
```

---

## 🎯 Success Metrics

Track your progress:

```
□ Day 1:  Launched apps with keyboard shortcuts
□ Day 3:  Work/Personal separation feels natural
□ Day 7:  Shortcuts are muscle memory
□ Day 14: Never use mouse for windows
□ Day 21: Teaching someone else your setup
□ Day 30: Can't imagine any other way
```

---

**This is YOUR personalized setup!** 🎉

**Config location:** `~/.config/aerospace/aerospace.toml`

**Quick test:**
```bash
Ctrl+Shift+W    # Should launch Warp
Ctrl+Shift+1    # Should go to workspace 1
Ctrl+Shift+C    # Should launch Chrome on workspace 8
Ctrl+Shift+Z    # Should launch Zed on workspace 4
Ctrl+Shift+X    # Should launch Firefox on workspace 2
Ctrl+Shift+M    # Should launch Proton Mail on workspace 5
```

**Everything working?** Start building that muscle memory! 💪
