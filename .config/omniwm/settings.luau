--!strict
local settings: OmniWMSettings = {
    appRules = {
        {
            bundleId = "com.openai.codex",
            id = "6A31F08A-4051-4354-B439-42F4C71894A3",
            minHeight = 600,
            minWidth = 800,
        },
        {
            bundleId = "com.eltima.cmd1.pro.mas",
            id = "4BA546DA-2875-4BEF-B13F-1539E833B1A0",
            minHeight = 550,
            minWidth = 950,
        },
        {
            bundleId = "com.google.Chrome",
            id = "486CEFA6-69AA-4A3C-AF27-BCD38F4F138B",
            minHeight = 375,
            minWidth = 500,
        },
        {
            bundleId = "dev.zed.Zed",
            id = "979F05F4-FFA2-4EDD-B23F-08A9944C759F",
            minHeight = 240,
            minWidth = 360,
        },
        {
            bundleId = "com.apple.Safari",
            id = "81426D13-C1A5-475E-AFBC-00BBA05042D0",
            minHeight = 220,
            minWidth = 574,
        },
        {
            bundleId = "app.zen-browser.zen",
            id = "1CF39647-F30D-4E76-9686-79B551F1B094",
            minHeight = 495,
            minWidth = 500,
        },
        {
            bundleId = "org.mozilla.firefox",
            id = "005C00D3-F665-47F8-BDAE-D80790E9E46B",
            minHeight = 120,
            minWidth = 500,
        },
        {
            bundleId = "company.thebrowser.dia",
            id = "C21156B1-0224-4998-97E3-8F4FA65B9F3B",
            minHeight = 420,
            minWidth = 500,
        },
        {
            bundleId = "com.spotify.client",
            id = "2DE9390B-0DB4-4D0C-9ABA-06F76F1D4EA9",
            minHeight = 600,
            minWidth = 800,
        },
        {
            bundleId = "com.hnc.Discord",
            id = "AF752D95-8497-4844-BE20-4C93E73BAEF2",
            minHeight = 500,
            minWidth = 800,
        },
        {
            bundleId = "com.mitchellh.ghostty",
            id = "7876C9EF-437E-4D4F-9C27-B1B02F4AABCE",
            minHeight = 48,
            minWidth = 90,
        },
        {
            bundleId = "com.microsoft.Outlook",
            id = "8ECAB78B-BCDD-4245-BC25-1609A49B1C86",
            minHeight = 650,
            minWidth = 930,
        },
        {
            bundleId = "com.apple.MobileSMS",
            id = "552FB77D-BF0E-4737-90A6-B5BC6986C579",
            minHeight = 320,
            minWidth = 660,
        },
        {
            bundleId = "dev.warp.Warp-Stable",
            assignToWorkspace = "1",
        },
        {
            bundleId = "org.mozilla.firefox",
            assignToWorkspace = "2",
        },
        {
            bundleId = "com.google.Chrome",
            assignToWorkspace = "3",
        },
        {
            bundleId = "com.apple.Safari",
            assignToWorkspace = "3",
        },
        {
            bundleId = "app.zen-browser.zen",
            assignToWorkspace = "3",
        },
        {
            bundleId = "net.imput.helium",
            assignToWorkspace = "3",
        },
        {
            bundleId = "net.librewolf.librewolf",
            assignToWorkspace = "3",
        },
        {
            bundleId = "com.duckduckgo.macos.browser",
            assignToWorkspace = "3",
        },
        {
            bundleId = "com.ardia.browser",
            assignToWorkspace = "3",
        },
        {
            bundleId = "at.studio.AsideBrowser",
            assignToWorkspace = "3",
        },
        {
            bundleId = "com.phibrowser.Mac",
            assignToWorkspace = "3",
        },
        {
            bundleId = "company.thebrowser.dia",
            assignToWorkspace = "3",
        },
        {
            bundleId = "dev.zed.Zed",
            assignToWorkspace = "4",
        },
        {
            bundleId = "com.microsoft.VSCode",
            assignToWorkspace = "4",
        },
        {
            bundleId = "com.apple.dt.Xcode",
            assignToWorkspace = "4",
        },
        {
            bundleId = "com.superlogical.rex",
            assignToWorkspace = "5",
            layout = "float",
        },
        {
            bundleId = "com.docker.docker",
            assignToWorkspace = "5",
            layout = "float",
        },
        {
            bundleId = "com.electron.ollama",
            assignToWorkspace = "5",
            layout = "float",
        },
        {
            bundleId = "com.anthropic.claudefordesktop",
            assignToWorkspace = "5",
            layout = "float",
        },
        {
            bundleId = "com.openai.codex",
            assignToWorkspace = "5",
            layout = "float",
        },
        {
            bundleId = "md.obsidian",
            assignToWorkspace = "6",
        },
        {
            bundleId = "notion.id",
            assignToWorkspace = "6",
        },
        {
            bundleId = "com.iconfactory.Tot",
            assignToWorkspace = "6",
        },
        {
            bundleId = "com.tinyspeck.slackmacgap",
            assignToWorkspace = "7",
            layout = "float",
        },
        {
            bundleId = "ch.protonmail.desktop",
            assignToWorkspace = "7",
        },
        {
            bundleId = "com.microsoft.Outlook",
            assignToWorkspace = "7",
        },
        {
            bundleId = "com.hnc.Discord",
            assignToWorkspace = "7",
        },
        {
            bundleId = "ru.keepcoder.Telegram",
            assignToWorkspace = "7",
        },
        {
            bundleId = "net.whatsapp.WhatsApp",
            assignToWorkspace = "7",
        },
        {
            bundleId = "org.whispersystems.signal-desktop",
            assignToWorkspace = "7",
        },
        {
            bundleId = "com.apple.MobileSMS",
            assignToWorkspace = "7",
        },
        {
            bundleId = "us.zoom.xos",
            assignToWorkspace = "7",
        },
        {
            bundleId = "com.1password.1password",
            assignToWorkspace = "8",
            layout = "float",
            titleSubstring = "1Password",
        },
        {
            bundleId = "com.dashlane.dashlanephonefinal",
            assignToWorkspace = "8",
        },
        {
            bundleId = "io.ente.auth.mac",
            assignToWorkspace = "8",
            layout = "float",
        },
        {
            bundleId = "com.apple.systempreferences",
            layout = "float",
        },
        {
            bundleId = "com.apple.systemsettings",
            layout = "float",
        },
        {
            bundleId = "com.apple.calculator",
            layout = "float",
        },
        {
            bundleId = "com.apple.ActivityMonitor",
            layout = "float",
        },
        {
            bundleId = "com.apple.AppStore",
            layout = "float",
        },
        {
            bundleId = "com.apple.SoftwareUpdate",
            layout = "float",
        },
        {
            bundleId = "com.apple.FaceTime",
            layout = "float",
        },
        {
            bundleId = "com.apple.PhotoBooth",
            layout = "float",
        },
        {
            bundleId = "com.apple.archiveutility",
            layout = "float",
        },
        {
            bundleId = "com.apple.DiskUtility",
            layout = "float",
        },
        {
            bundleId = "com.apple.ColorSyncUtility",
            layout = "float",
        },
        {
            bundleId = "com.apple.FontBook",
            layout = "float",
        },
        {
            bundleId = "us.zoom.xos",
            layout = "float",
        },
        {
            bundleId = "ru.keepcoder.Telegram",
            layout = "float",
        },
        {
            bundleId = "net.whatsapp.WhatsApp",
            layout = "float",
        },
        {
            bundleId = "com.hnc.Discord",
            layout = "float",
        },
        {
            bundleId = "org.whispersystems.signal-desktop",
            layout = "float",
        },
        {
            bundleId = "com.apple.MobileSMS",
            layout = "float",
        },
        {
            bundleId = "com.apple.Music",
            layout = "float",
        },
        {
            bundleId = "org.localsend.localsendApp",
            layout = "float",
        },
        {
            bundleId = "com.apple.finder",
            layout = "float",
        },
        {
            bundleId = "com.github.wez.wezterm",
            assignToWorkspace = "1",
        },
        {
            bundleId = "com.apple.Terminal",
            assignToWorkspace = "1",
        },
        {
            bundleId = "com.pauldavis.crest",
            assignToWorkspace = "3",
        },
        {
            bundleId = "com.sublimetext.4",
            assignToWorkspace = "4",
        },
        {
            bundleId = "com.anthropic.aibo.macOS",
            assignToWorkspace = "5",
            layout = "float",
        },
        {
            bundleId = "io.beekeeperstudio.desktop",
            assignToWorkspace = "5",
            layout = "float",
        },
        {
            bundleId = "at.eggerapps.Postico",
            assignToWorkspace = "5",
            layout = "float",
        },
        {
            bundleId = "org.RedisLabs.RedisInsight-V2",
            assignToWorkspace = "5",
            layout = "float",
        },
        {
            bundleId = "com.apple.Console",
            assignToWorkspace = "5",
            layout = "float",
        },
        {
            bundleId = "com.apple.Notes",
            assignToWorkspace = "6",
        },
        {
            bundleId = "com.apple.journal",
            assignToWorkspace = "6",
        },
        {
            bundleId = "com.apple.freeform",
            assignToWorkspace = "6",
        },
        {
            bundleId = "com.apple.Numbers",
            assignToWorkspace = "6",
        },
        {
            bundleId = "org.libreoffice.script",
            assignToWorkspace = "6",
        },
        {
            bundleId = "com.apple.mail",
            assignToWorkspace = "7",
        },
        {
            bundleId = "de.tutao.tutanota",
            assignToWorkspace = "7",
        },
        {
            bundleId = "com.apple.iCal",
            assignToWorkspace = "7",
        },
        {
            bundleId = "com.apple.AddressBook",
            assignToWorkspace = "7",
        },
        {
            bundleId = "com.apple.mobilephone",
            assignToWorkspace = "7",
        },
        {
            bundleId = "com.apple.FaceTime",
            assignToWorkspace = "7",
        },
        {
            bundleId = "me.proton.pass.electron",
            assignToWorkspace = "8",
        },
        {
            bundleId = "com.apple.Passwords",
            assignToWorkspace = "8",
        },
        {
            bundleId = "com.twofas.org.browser",
            assignToWorkspace = "8",
        },
        {
            bundleId = "me.proton.authenticator",
            assignToWorkspace = "8",
        },
        {
            bundleId = "com.apple.iBooksX",
            assignToWorkspace = "17",
            layout = "float",
        },
        {
            bundleId = "com.amazon.Lassen",
            assignToWorkspace = "17",
            layout = "float",
        },
        {
            bundleId = "io.github.edrlab.thorium",
            assignToWorkspace = "17",
            layout = "float",
        },
        {
            bundleId = "net.kovidgoyal.calibre",
            assignToWorkspace = "17",
            layout = "float",
        },
        {
            bundleId = "com.apple.Preview",
            assignToWorkspace = "17",
            layout = "float",
        },
        {
            bundleId = "com.apple.news",
            assignToWorkspace = "17",
            layout = "float",
        },
        {
            bundleId = "org.videolan.vlc",
            layout = "float",
        },
        {
            bundleId = "com.apple.QuickTimePlayerX",
            layout = "float",
        },
        {
            bundleId = "com.apple.TV",
            layout = "float",
        },
        {
            bundleId = "com.apple.podcasts",
            layout = "float",
        },
        {
            bundleId = "com.westbridge.stremio5-mac",
            layout = "float",
        },
        {
            bundleId = "com.apple.Photos",
            layout = "float",
        },
        {
            bundleId = "au.id.haroldchu.mac.Bandwidth",
            layout = "float",
        },
        {
            bundleId = "com.sindresorhus.Gifski",
            layout = "float",
        },
        {
            bundleId = "com.fasthatchapps.gifgrabberosx",
            layout = "float",
        },
        {
            bundleId = "com.valerijs.boguckis.store.TextSniper",
            layout = "float",
        },
        {
            bundleId = "io.balena.etcher",
            layout = "float",
        },
        {
            bundleId = "com.raspberrypi.rpi-imager",
            layout = "float",
        },
        {
            bundleId = "org.qbittorrent.qBittorrent",
            layout = "float",
        },
        {
            bundleId = "io.tailscale.ipn.macos",
            layout = "float",
        },
        {
            bundleId = "ch.protonvpn.mac",
            layout = "float",
        },
        {
            bundleId = "com.getdropbox.dropbox",
            layout = "float",
        },
        {
            bundleId = "ch.protonmail.drive",
            layout = "float",
        },
        {
            bundleId = "com.ysoft.safeqclient",
            layout = "float",
        },
        {
            bundleId = "com.apple.TestFlight",
            layout = "float",
        },
        {
            bundleId = "developer.apple.wwdc-Release",
            layout = "float",
        },
        {
            bundleId = "com.apple.Dictionary",
            layout = "float",
        },
        {
            bundleId = "com.apple.clock",
            layout = "float",
        },
        {
            bundleId = "com.apple.weather",
            layout = "float",
        },
        {
            bundleId = "com.apple.stocks",
            layout = "float",
        },
        {
            bundleId = "com.apple.findmy",
            layout = "float",
        },
        {
            bundleId = "com.apple.Home",
            layout = "float",
        },
        {
            bundleId = "com.apple.ScreenContinuity",
            layout = "float",
        },
        {
            bundleId = "com.apple.Stickies",
            layout = "float",
        },
        {
            bundleId = "com.apple.reminders",
            layout = "float",
        },
        {
            bundleId = "com.apple.TextEdit",
            layout = "float",
        },
        {
            bundleId = "com.apple.DigitalColorMeter",
            layout = "float",
        },
        {
            bundleId = "com.apple.Magnifier",
            layout = "float",
        },
        {
            bundleId = "com.apple.SystemProfiler",
            layout = "float",
        },
        {
            bundleId = "com.apple.printcenter",
            layout = "float",
        },
        {
            bundleId = "com.apple.audio.AudioMIDISetup",
            layout = "float",
        },
        {
            bundleId = "com.apple.BluetoothFileExchange",
            layout = "float",
        },
        {
            bundleId = "com.apple.airport.airportutility",
            layout = "float",
        },
        {
            bundleId = "com.apple.MigrateAssistant",
            layout = "float",
        },
        {
            bundleId = "com.apple.ScriptEditor2",
            layout = "float",
        },
        {
            bundleId = "com.apple.Automator",
            layout = "float",
        },
        {
            bundleId = "com.apple.shortcuts",
            layout = "float",
        },
        {
            bundleId = "com.apple.grapher",
            layout = "float",
        },
        {
            bundleId = "com.apple.Chess",
            layout = "float",
        },
        {
            bundleId = "com.apple.games",
            layout = "float",
        },
        {
            bundleId = "com.apple.GenerativePlaygroundApp",
            layout = "float",
        },
        {
            bundleId = "com.hughhowey.neo",
            layout = "float",
        },
        {
            bundleId = "com.index0.app",
            layout = "float",
        },
    },
    appTheming = {
        custom = {},
        ghostty = {
            enabled = false,
        },
        kitty = {
            enabled = false,
        },
        neovim = {
            enabled = false,
        },
        terminalColors = "palette",
    },
    appearance = {
        tabRailAppIcons = false,
        tabRailMode = "reserved",
    },
    borders = {
        aboveWindows = false,
        color = {
            alpha = 1,
            blue = 0.979300037944676,
            green = 1,
            red = 0.08458520228437894,
        },
        enabled = true,
        inactiveWindowDimming = {
            direction = "dark",
            enabled = false,
            strength = 0.05,
        },
        width = 3,
    },
    clipboard = {
        historyEnabled = false,
        ignoredTypes = {},
        maxItemBytes = 8388608,
        maxItems = 200,
        maxTotalBytes = 67108864,
    },
    commandPalette = {
        disabledModes = {},
        openExpanded = false,
        searchedModes = {
            "windows",
            "applications",
            "commands",
            "files",
        },
        unifiedSearch = false,
    },
    dwindle = {
        defaultSplitRatio = 1,
        moveToRootStable = true,
        singleWindowFit = "fill",
        smartSplit = false,
        splitWidthMultiplier = 1,
        useGlobalGaps = true,
    },
    focus = {
        clickFocusWithoutScrolling = false,
        crossesMonitorAtEdge = false,
        edgeNavigationEnabled = true,
        edgeNavigationInterval = 1.5,
        followsMouse = false,
        followsMouseOnlyFullyVisible = false,
        followsWindowToMonitor = false,
        lockModifier = "off",
        moveCrossesMonitorAtEdge = false,
        moveMouseToFocusedWindow = true,
        parkingEdgeMasksEnabled = true,
        raiseOnMouseFocus = false,
    },
    gaps = {
        fullscreenUsesOuterGaps = false,
        outer = {
            bottom = 0,
            left = 0,
            right = 0,
            top = 0,
        },
        size = 6,
    },
    general = {
        animationSpeed = 1,
        animationsEnabled = true,
        defaultLayoutType = "niri",
        focusBorderFadeIn = false,
        focusBorderFadeInDuration = 0.12,
        hotkeysEnabled = true,
        hyperKeyModifiers = "Control+Option+Shift+Command",
        ipcEnabled = true,
        pausePalettePasteDuringSecureInput = true,
        preventSleepEnabled = false,
        restoreReopenedAppWindows = false,
        showSecureInputExplanation = true,
        slideWorkspaceSwitches = false,
        systemHyperTrigger = "None",
        updateChecksEnabled = true,
        workspaceAutoBackAndForth = false,
        workspaceSwitchWrapAround = true,
    },
    gestures = {
        dwindleGroupDragAcrossDisplays = "group",
        fingerCount = 3,
        invertDirection = true,
        mouseResizeModifier = "off",
        mouseWheelSensitivity = 1,
        overviewGestureEnabled = false,
        overviewGestureFingerCount = 4,
        scrollEnabled = true,
        scrollModifierKey = "optionShift",
        scrollSensitivity = 5,
        trackpadScrollStyle = "snap",
        windowGestureSensitivity = 1,
        windowMoveEnabled = false,
        windowMoveFingerCount = 4,
        windowMoveSensitivity = 2,
        windowResizeEnabled = false,
        windowResizeFingerCount = 3,
        workspaceSwipeAxis = "vertical",
        workspaceSwipeEdgeBehavior = "cycle",
        workspaceSwipeEnabled = false,
        workspaceSwipeFingerCount = 3,
        workspaceSwipeSensitivity = 1,
    },
    hiddenBar = {
        enabled = false,
        hiddenBundleIDs = {},
        nativeMenuBundleIDs = {},
        rehideIntervalSeconds = 5,
    },
    hotkeys = {
        {
            binding = "Unassigned",
            id = "toggleScratchpad.1",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.1",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.2",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.2",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.3",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.3",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.4",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.4",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.5",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.5",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.6",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.6",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.7",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.7",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.8",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.8",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.9",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.9",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.10",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.10",
        },
        {
            binding = "Control+Shift+1",
            id = "switchWorkspace.0",
        },
        {
            binding = "Control+Option+1",
            id = "moveToWorkspace.0",
        },
        {
            binding = "Control+Shift+2",
            id = "switchWorkspace.1",
        },
        {
            binding = "Control+Option+2",
            id = "moveToWorkspace.1",
        },
        {
            binding = "Control+Shift+3",
            id = "switchWorkspace.2",
        },
        {
            binding = "Control+Option+3",
            id = "moveToWorkspace.2",
        },
        {
            binding = "Control+Shift+4",
            id = "switchWorkspace.3",
        },
        {
            binding = "Control+Option+4",
            id = "moveToWorkspace.3",
        },
        {
            binding = "Control+Shift+5",
            id = "switchWorkspace.4",
        },
        {
            binding = "Control+Option+5",
            id = "moveToWorkspace.4",
        },
        {
            binding = "Control+Shift+6",
            id = "switchWorkspace.5",
        },
        {
            binding = "Control+Option+6",
            id = "moveToWorkspace.5",
        },
        {
            binding = "Control+Shift+7",
            id = "switchWorkspace.6",
        },
        {
            binding = "Control+Option+7",
            id = "moveToWorkspace.6",
        },
        {
            binding = "Control+Shift+8",
            id = "switchWorkspace.7",
        },
        {
            binding = "Control+Option+8",
            id = "moveToWorkspace.7",
        },
        {
            binding = "Control+Shift+9",
            id = "switchWorkspace.8",
        },
        {
            binding = "Control+Option+9",
            id = "moveToWorkspace.8",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.1",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.1",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.2",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.2",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.3",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.3",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.4",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.4",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.5",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.5",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.6",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.6",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.7",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.7",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.8",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.8",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.9",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.9",
        },
        {
            binding = "Control+Shift+Tab",
            id = "workspaceBackAndForth",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.next",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.previous",
        },
        {
            binding = "Control+Shift+H",
            id = "focus.left",
        },
        {
            binding = "Control+Shift+J",
            id = "focus.down",
        },
        {
            binding = "Control+Shift+K",
            id = "focus.up",
        },
        {
            binding = "Control+Shift+L",
            id = "focus.right",
        },
        {
            binding = "Unassigned",
            id = "focusPrevious",
        },
        {
            binding = "Unassigned",
            id = "focusDownOrLeft",
        },
        {
            binding = "Unassigned",
            id = "focusUpOrRight",
        },
        {
            binding = "Unassigned",
            id = "focusWindowTop",
        },
        {
            binding = "Unassigned",
            id = "focusWindowBottom",
        },
        {
            binding = "Unassigned",
            id = "focusWindowDownOrTop",
        },
        {
            binding = "Unassigned",
            id = "focusWindowUpOrBottom",
        },
        {
            binding = "Unassigned",
            id = "focusWindowOrWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "focusWindowOrWorkspaceUp",
        },
        {
            binding = "Unassigned",
            id = "alignColumn.left",
        },
        {
            binding = "Unassigned",
            id = "alignColumn.center",
        },
        {
            binding = "Unassigned",
            id = "alignColumn.right",
        },
        {
            binding = "Unassigned",
            id = "centerVisibleColumns",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToWorkspaceUp",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspaceUp",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.0",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.1",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.2",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.3",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.4",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.5",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.6",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.7",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.8",
        },
        {
            binding = "Control+Option+H",
            id = "move.left",
        },
        {
            binding = "Control+Option+J",
            id = "move.down",
        },
        {
            binding = "Control+Option+K",
            id = "move.up",
        },
        {
            binding = "Control+Option+L",
            id = "move.right",
        },
        {
            binding = "Unassigned",
            id = "moveWindowDown",
        },
        {
            binding = "Unassigned",
            id = "moveWindowUp",
        },
        {
            binding = "Unassigned",
            id = "moveWindowDownOrToWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "moveWindowUpOrToWorkspaceUp",
        },
        {
            binding = "Unassigned",
            id = "consumeWindowIntoColumn",
        },
        {
            binding = "Unassigned",
            id = "expelWindowFromColumn",
        },
        {
            binding = "Option+Shift+L",
            id = "focusMonitorNext",
        },
        {
            binding = "Option+Shift+H",
            id = "focusMonitorPrevious",
        },
        {
            binding = "Unassigned",
            id = "focusMonitorLast",
        },
        {
            binding = "Unassigned",
            id = "moveWorkspaceToMonitor.left",
        },
        {
            binding = "Unassigned",
            id = "moveWorkspaceToMonitor.right",
        },
        {
            binding = "Unassigned",
            id = "moveWorkspaceToMonitor.up",
        },
        {
            binding = "Unassigned",
            id = "moveWorkspaceToMonitor.down",
        },
        {
            binding = "Control+Shift+Command+H",
            id = "moveWindowToMonitor.left",
        },
        {
            binding = "Control+Shift+Command+L",
            id = "moveWindowToMonitor.right",
        },
        {
            binding = "Control+Shift+Command+K",
            id = "moveWindowToMonitor.up",
        },
        {
            binding = "Control+Shift+Command+J",
            id = "moveWindowToMonitor.down",
        },
        {
            binding = "Control+Shift+F",
            id = "toggleFullscreen",
        },
        {
            binding = "Unassigned",
            id = "toggleNativeFullscreen",
        },
        {
            binding = "Unassigned",
            id = "moveColumn.left",
        },
        {
            binding = "Unassigned",
            id = "moveColumn.right",
        },
        {
            binding = "Unassigned",
            id = "moveColumn.up",
        },
        {
            binding = "Unassigned",
            id = "moveColumn.down",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToFirst",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToLast",
        },
        {
            binding = "Unassigned",
            id = "toggleColumnTabbed",
        },
        {
            binding = "Unassigned",
            id = "focusColumnFirst",
        },
        {
            binding = "Unassigned",
            id = "focusColumnLast",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.0",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.1",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.2",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.3",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.4",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.5",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.6",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.7",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.8",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.1",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.2",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.3",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.4",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.5",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.6",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.7",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.8",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.9",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.1",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.2",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.3",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.4",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.5",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.6",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.7",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.8",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.9",
        },
        {
            binding = "Control+Shift+Comma",
            id = "cycleSizeForward",
        },
        {
            binding = "Unassigned",
            id = "cycleSizeBackward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowPrimarySpanForward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowPrimarySpanBackward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowSecondarySpanForward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowSecondarySpanBackward",
        },
        {
            binding = "Unassigned",
            id = "toggleContainerFullPrimarySpan",
        },
        {
            binding = "Unassigned",
            id = "expandContainerToAvailablePrimarySpan",
        },
        {
            binding = "Unassigned",
            id = "resetWindowSecondarySpan",
        },
        {
            binding = "Unassigned",
            id = "resizeContainerPrimarySpan.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeContainerPrimarySpan.grow",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowPrimarySpan.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowPrimarySpan.grow",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowSecondarySpan.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowSecondarySpan.grow",
        },
        {
            binding = "Unassigned",
            id = "balanceSizes",
        },
        {
            binding = "Unassigned",
            id = "moveToRoot",
        },
        {
            binding = "Unassigned",
            id = "toggleSplit",
        },
        {
            binding = "Unassigned",
            id = "swapSplit",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.0",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.1",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.2",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.3",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.4",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.5",
        },
        {
            binding = "Unassigned",
            id = "resizeGrow.horizontal",
        },
        {
            binding = "Unassigned",
            id = "resizeGrow.vertical",
        },
        {
            binding = "Unassigned",
            id = "resizeShrink.horizontal",
        },
        {
            binding = "Unassigned",
            id = "resizeShrink.vertical",
        },
        {
            binding = "Control+Shift+Equal",
            id = "resizeFocusedWindow.grow",
        },
        {
            binding = "Control+Shift+Minus",
            id = "resizeFocusedWindow.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeInDirection.left",
        },
        {
            binding = "Unassigned",
            id = "resizeInDirection.right",
        },
        {
            binding = "Unassigned",
            id = "resizeInDirection.up",
        },
        {
            binding = "Unassigned",
            id = "resizeInDirection.down",
        },
        {
            binding = "Unassigned",
            id = "preselect.left",
        },
        {
            binding = "Unassigned",
            id = "preselect.right",
        },
        {
            binding = "Unassigned",
            id = "preselect.up",
        },
        {
            binding = "Unassigned",
            id = "preselect.down",
        },
        {
            binding = "Unassigned",
            id = "preselectClear",
        },
        {
            binding = "Unassigned",
            id = "volumeUp",
        },
        {
            binding = "Unassigned",
            id = "volumeDown",
        },
        {
            binding = "Unassigned",
            id = "volumeMute",
        },
        {
            binding = "Unassigned",
            id = "mediaPlayPause",
        },
        {
            binding = "Unassigned",
            id = "mediaNext",
        },
        {
            binding = "Unassigned",
            id = "mediaPrevious",
        },
        {
            binding = "Unassigned",
            id = "toggleShortcutPause",
        },
        {
            binding = "Unassigned",
            id = "beginPrefix",
        },
        {
            binding = "Unassigned",
            id = "toggleWindowMode",
        },
        {
            binding = "Unassigned",
            id = "exitKeyboardMode",
        },
        {
            binding = "Unassigned",
            id = "openShellApp.example",
        },
        {
            binding = "Unassigned",
            id = "newShellAppWindow.example",
        },
        {
            binding = "Unassigned",
            id = "undo",
        },
        {
            binding = "Unassigned",
            id = "redo",
        },
        {
            binding = "Default",
            id = "palette.mode.windows",
        },
        {
            binding = "Default",
            id = "palette.mode.menu",
        },
        {
            binding = "Default",
            id = "palette.mode.clipboard",
        },
        {
            binding = "Default",
            id = "palette.mode.commands",
        },
        {
            binding = "Default",
            id = "palette.mode.applications",
        },
        {
            binding = "Default",
            id = "palette.mode.files",
        },
        {
            binding = "Default",
            id = "palette.topHit.1",
        },
        {
            binding = "Default",
            id = "palette.topHit.2",
        },
        {
            binding = "Default",
            id = "palette.topHit.3",
        },
        {
            binding = "Default",
            id = "palette.nextGroup",
        },
        {
            binding = "Default",
            id = "palette.previousGroup",
        },
        {
            binding = "Default",
            id = "palette.nextResult",
        },
        {
            binding = "Default",
            id = "palette.previousResult",
        },
        {
            binding = "Default",
            id = "palette.togglePreview",
        },
        {
            binding = "Default",
            id = "palette.quickLook",
        },
        {
            binding = "Default",
            id = "palette.reveal",
        },
        {
            binding = "Default",
            id = "palette.alternate",
        },
        {
            binding = "Default",
            id = "palette.setMark",
        },
        {
            binding = "Default",
            id = "palette.removeMark",
        },
        {
            binding = "Default",
            id = "overview.nextDisplay",
        },
        {
            binding = "Default",
            id = "overview.previousDisplay",
        },
        {
            binding = "Default",
            id = "overview.nextSelection",
        },
        {
            binding = "Default",
            id = "overview.previousSelection",
        },
        {
            binding = "Default",
            id = "overview.closeSelection",
        },
        {
            binding = "Control+Option+Space",
            id = "openCommandPalette",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.windows",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.menu",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.clipboard",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.commands",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.applications",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.files",
        },
        {
            binding = "Unassigned",
            id = "raiseAllFloatingWindows",
        },
        {
            binding = "Unassigned",
            id = "toggleFloatingFocus",
        },
        {
            binding = "Control+Shift+U",
            id = "rescueOffscreenWindows",
        },
        {
            binding = "Control+Shift+D",
            id = "toggleFocusedWindowFloating",
        },
        {
            binding = "Unassigned",
            id = "closeFocusedWindow",
        },
        {
            binding = "Control+Option+M",
            id = "openMenuAnywhere",
        },
        {
            binding = "Unassigned",
            id = "openSettings",
        },
        {
            binding = "Unassigned",
            id = "openCommunity",
        },
        {
            binding = "Unassigned",
            id = "setWindowMark",
        },
        {
            binding = "Unassigned",
            id = "removeWindowMark",
        },
        {
            binding = "Unassigned",
            id = "toggleInactiveDimming",
        },
        {
            binding = "Control+Shift+Y",
            id = "toggleWorkspaceBarVisibility",
        },
        {
            binding = "Unassigned",
            id = "toggleHiddenBarPanel",
        },
        {
            binding = "Control+Shift+Grave",
            id = "toggleQuakeTerminal",
        },
        {
            binding = "Control+Shift+Slash",
            id = "toggleWorkspaceLayout",
        },
        {
            binding = "Control+Shift+G",
            id = "toggleOverview",
        },
        {
            binding = "Unassigned",
            id = "toggleSystemStats",
        },
    },
    island = {
        enabled = false,
    },
    keyboardModes = {},
    launcher = {
        appFolders = {},
        cliFolders = {},
        entries = {},
        shell = "system",
        shellExecutable = "",
        terminal = "terminal",
    },
    monitorBarOverrides = {},
    monitorBorderOverrides = {},
    monitorDwindleOverrides = {},
    monitorGapOverrides = {},
    monitorNiriOverrides = {},
    monitorOrientationOverrides = {},
    mouseWarp = {
        constrainToArrangement = false,
        crossingAlignment = "proportional",
        enabled = true,
        margin = 1,
    },
    niri = {
        allowOverscroll = false,
        alwaysCenterSingleColumn = false,
        centerFocusedColumn = "never",
        containerPrimarySpanPresets = {
            0.3333333333333333,
            0.5,
            0.6666666666666666,
        },
        defaultContainerPrimarySpan = 0.5,
        edgeGaps = true,
        edgePeekPercent = 0,
        fitToVisibleContainerCount = false,
        infiniteLoop = false,
        keepExistingWindowWidth = false,
        keepSizeOnUnstack = false,
        keepSizesOnDisplayMove = false,
        keepSizesOnSettingsChange = false,
        keepStripEndsOnScreen = false,
        moveWindowStacksIntoColumn = true,
        overscrollVisibleStripPercent = 5,
        resizeStepPercent = 5,
        showSharedEdgePreviews = false,
        shrinkToFit = false,
        singleWindowFit = "fill",
        visibleContainerCount = 2,
    },
    overview = {
        backdrop = {
            alpha = 0,
            blue = 0.08,
            green = 0.05,
            red = 0.05,
        },
        enabled = true,
        invertScrollDirection = false,
        matchFocusBorder = true,
        mouseScrollSpeed = 1,
        windowBorders = {
            hovered = {
                alpha = 1,
                blue = 1,
                green = 0.6,
                red = 0.4,
            },
            normal = {
                alpha = 0.5,
                blue = 0.35,
                green = 0.3,
                red = 0.3,
            },
            selected = {
                alpha = 1,
                blue = 0.4,
                green = 0.8,
                red = 0.3,
            },
        },
        zoom = 1,
    },
    quakeTerminal = {
        animationDuration = 0.2,
        autoHide = false,
        backgroundBlurRadius = 0,
        backgroundEffect = "standardBlur",
        enabled = true,
        heightPercent = 50,
        monitorMode = "focusedWindow",
        opacity = 1,
        position = "center",
        provider = "ghostty",
        widthPercent = 50,
    },
    routing = {
        arrangements = {
            {
                id = "31FA4800-08E7-437A-B45A-267863BDDA42",
                monitors = {
                    {
                        gridColumn = 0,
                        gridRow = 0,
                        monitorDisplayUUID = "CE80948F-7A5F-4720-A74A-F4CB86B2ED8A",
                        monitorName = "BenQ GW3290QT",
                    },
                    {
                        gridColumn = 0,
                        gridRow = 1,
                        monitorDisplayUUID = "37D8832A-2D66-02CA-B9F7-8F30A301B230",
                        monitorName = "Built-in Retina Display",
                    },
                },
            },
        },
        mode = "custom",
    },
    scratchpads = {
        labels = {},
    },
    shellPermissions = {
        links = {},
        programs = {},
        services = {
            lyrics = true,
            weather = true,
        },
        widgets = {},
    },
    statusBar = {
        enabled = true,
        showAppNames = true,
        showIcon = true,
        showLayout = false,
        showWorkspaceName = true,
        useWorkspaceId = true,
    },
    statusMenu = {
        hiddenControls = {},
        hiddenMenuItems = {},
        showControlHelp = true,
        showControls = true,
        showMenuItems = true,
    },
    windowSwitcher = {
        commandTab = "activeWorkspace",
        enabled = false,
        optionTab = "allWorkspaces",
        order = "omniLayout",
        scope = "allWorkspaces",
        showFooter = true,
    },
    workspaceBar = {
        autoHide = false,
        autoHideHideDelayMilliseconds = 0,
        autoHideRevealDelayMilliseconds = 0,
        backgroundOpacity = 0.1,
        deduplicateAppIcons = false,
        edgeReveal = true,
        enabled = true,
        excludedBundleIDs = {},
        fullWidth = false,
        fullWidthIgnoresDock = false,
        fullWidthNotchMode = "rightOfNotch",
        height = 24,
        hideEmptyWorkspaces = false,
        hideInNativeFullscreen = false,
        hoverPreviewsEnabled = true,
        iconOverrides = {},
        notchActiveZoneWidth = 180,
        notchMode = "moveBelowMenuBar",
        notificationBadgeRefreshIntervalSeconds = 5,
        notificationBadges = "off",
        position = "overlappingMenuBar",
        reserveLayoutSpace = false,
        revealHoldMilliseconds = 200,
        revealModifier = "off",
        showAccentHighlights = true,
        showFloatingWindows = false,
        showItemBackgrounds = true,
        showLabels = true,
        solidBlackBackground = false,
        systemStatsButton = false,
        transparentBackground = false,
        windowLevel = "popup",
        xOffset = 0,
        yOffset = 0,
    },
    workspaces = {
        {
            id = "AD36F001-C57E-41A5-AC1D-DF5249D007F0",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "1",
        },
        {
            id = "454CECD4-5E9D-4ED1-95D7-979D48817F5F",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "2",
        },
        {
            id = "BEB842B5-E894-4791-9FD1-397C3CDD3538",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "3",
        },
        {
            id = "248AA883-2261-4D45-943C-79C0E46A232B",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "4",
        },
        {
            id = "8B8C45D6-CE9E-41D9-BD50-BE4989D5E3DE",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "5",
        },
        {
            id = "5953F2BF-A378-4266-91B2-287174C4FA4D",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "6",
        },
        {
            id = "A7D5E104-6985-4516-8ED5-07F144F2A33D",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "7",
        },
        {
            id = "0E18F6B0-345A-4078-8B21-33641F07A861",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "8",
        },
        {
            id = "8D4D711C-2B2F-4FEC-86BF-FA952037738A",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "9",
        },
        {
            id = "92B3FB4D-8F04-43D2-8EE3-20D6BD6FBC4A",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "10",
        },
        {
            id = "2B7C6DAE-6419-4748-A5B1-6815FD8CA77A",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "11",
        },
        {
            id = "C73A1341-FE4A-4BC2-9139-E1858F87E4BD",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "12",
        },
        {
            id = "26EF42A9-E79D-4C36-BAA8-6AD1FF01828A",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "13",
        },
        {
            id = "D49B9E3E-9203-4A16-B724-E8226EA45846",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "14",
        },
        {
            id = "7618D133-723B-4528-84AE-5A465D5C1DD0",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "15",
        },
        {
            displayName = "a",
            id = "C474DDDF-DAE9-46B1-968A-71253B7C435A",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "16",
        },
        {
            displayName = "b",
            id = "11A8651F-8F95-478F-BFB6-9F0A44D83A78",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "17",
        },
        {
            displayName = "x",
            id = "BD56C000-E6C7-44CF-8B6D-971EA956C844",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "18",
        },
        {
            displayName = "y",
            id = "F4122C78-6897-401D-92D9-0674113E7750",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "19",
        },
        {
            displayName = "z",
            id = "5BA69B8D-C88B-445F-94A6-B5EE3A2EB94A",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "20",
        },
    },
}
return settings
