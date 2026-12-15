--!strict
-- Shortcuts settings.luau cannot hold: its `hotkeys` list binds each action
-- id once, has ids for workspaces 1-9 only, and cannot launch a program.
-- The rest of the keys live in settings.luau, where OmniWM's Settings
-- window shows them. Cheat sheet: KEYS.md next to this file (Ctrl+Shift+;).

local key = omniwm.keymap.set
local cmd = omniwm.cmd
local act = omniwm.act

-- ── Workspaces 10-14: the external screen ────────────────────
-- Cmd added to the 1-9 chords. macOS's own Ctrl+Shift+Cmd+3/4 (screenshot
-- to the clipboard) are switched off for this.
for n = 1, 5 do
    key("Control+Shift+Command+" .. n, cmd.switchWorkspace(9 + n))
    key("Control+Option+Command+" .. n, cmd.moveToWorkspace(9 + n))
end

-- ── Workspace "0": the tenth on the built-in screen ──────────
-- OmniWM numbers workspaces from 1, so it is workspace 15 with the
-- display name "0" (settings.luau); the bar and these keys say 0.
key("Control+Shift+0", cmd.switchWorkspace(15))
key("Control+Option+0", cmd.moveToWorkspace(15))

-- settings.luau has focusMonitorNext on Option+Shift+L already, and an id
-- can be bound only once there.
key("Option+Shift+M", cmd.focusMonitor("next"))

-- ── App launchers ────────────────────────────────────────────
-- Each app's home workspace comes from appRules in settings.luau, so these
-- only start the app. OmniWM runs argv directly, without a shell.
local function open(...: string)
    return act.launch({ "/usr/bin/open", ... })
end

key("Control+Shift+W", open("-a", "Warp"))
key("Control+Shift+X", open("-a", "Firefox"))
key("Control+Shift+C", open("-na", "Google Chrome", "--args", "--new-window"))
key("Control+Shift+Z", open("-a", "Zed"))
key("Control+Shift+V", open("-a", "Visual Studio Code"))
key("Control+Shift+M", open("-a", "Proton Mail"))
key("Control+Shift+P", open("-a", "1Password"))
key("Control+Shift+O", open("-a", "Obsidian"))
key("Control+Shift+S", open("-a", "Slack"))
key("Control+Shift+A", open("-a", "Claude"))
key("Control+Shift+T", open("-a", "ChatGPT"))
key("Control+Shift+E", open("-a", "Ente Auth"))
key("Control+Shift+Return", open("-a", "Finder"))
key("Control+Shift+Space", open("-na", "Ghostty", "--args", "--title=dotfiles-menu",
    "-e", "/bin/zsh", "-lic", "DOTFILES_MENU_HOLD=1 dotfiles menu"))
key("Control+Shift+Semicolon", open("-na", "Ghostty", "--args", "--title=omniwm-keys",
    "-e", "/bin/zsh", "-lic", "glow -p ~/.config/omniwm/KEYS.md"))

-- Restore the session: the same script AeroSpace ran at startup. It only
-- launches apps; appRules place them. sh expands $HOME.
key("Control+Shift+R", act.launch({ "/bin/sh", "-c", "\"$HOME/.config/aerospace/scripts/startup-apps.sh\"" }))

-- ── Cycle one app's windows across every workspace ───────────
local function cycle(bundleId: string, step: number)
    return function(ctx)
        local ids = {}
        for _, w in ctx.windows or {} do
            if w.bundleId == bundleId and not w.minimized then
                table.insert(ids, w.id)
            end
        end
        if #ids == 0 then
            return
        end
        table.sort(ids)
        local at = 0
        for i, id in ids do
            if id == ctx.windowId then
                at = i
            end
        end
        local nextIndex = ((at - 1 + step) % #ids) + 1
        if at == 0 then
            nextIndex = 1
        end
        omniwm.dispatch("window", "focus", ids[nextIndex])
    end
end

key("Control+Shift+N", cycle("com.google.Chrome", 1), { reads = { "windows" } })
key("Control+Shift+B", cycle("com.google.Chrome", -1), { reads = { "windows" } })
key("Option+Shift+N", cycle("org.mozilla.firefox", 1), { reads = { "windows" } })
key("Option+Shift+B", cycle("org.mozilla.firefox", -1), { reads = { "windows" } })

-- ── App session at login ─────────────────────────────────────
-- AeroSpace opened the session from after-startup-command; OmniWM has no
-- startup event, and this file runs again on every config reload, so
-- login-session.sh opens it only once per login. Ctrl+Shift+R still runs
-- the session by hand. omniwm.launch is refused while this file loads,
-- so a one-shot timer runs it just after. Backgrounded: the session
-- takes ~15 seconds.
omniwm.timer({ afterSeconds = 1 }, function()
    omniwm.launch({ "/bin/sh", "-c", "\"$HOME/.config/omniwm/login-session.sh\" </dev/null >/dev/null 2>&1 &" })
end)
