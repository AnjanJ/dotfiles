#!/usr/bin/env bash

# ============================================
# THEME BACKGROUNDS
# ============================================
# Desktop pictures that follow the theme. Sourced by apply-theme.sh and
# bin/dotfiles-theme-bg; not meant to be run directly, no `set -e`.
#
# Sources, in cycling order:
#   themes/<name>/backgrounds/*             tracked images (optional)
#   ~/.config/dotfiles/backgrounds/<name>/* your own for that theme
#   ~/.config/dotfiles/backgrounds/*        your own for every theme: one
#       folder to fill instead of one per theme. Only the files directly
#       in it; its subfolders are the per-theme ones above
#   ~/.local/state/dotfiles/daily/*         pictures of the day fetched by
#       `dotfiles theme bg daily`, newest first, for every theme. Listed
#       and offered by the picker, but not part of the cycle: `next` and a
#       theme switch would otherwise land on an old picture of the day
#   ~/.local/state/dotfiles/current/theme/background.png
#       a gradient generated from the palette at apply time, so every
#       theme has a matching desktop without a binary in git
# Nothing under ~/.config/dotfiles or ~/.local/state is ever committed.
#
# ~/.local/state/dotfiles/current/background is a symlink to the one in
# use. Setting the picture goes through, in this order:
#   every Space    for every screen at once: macOS's wallpaper store gets
#                  the picture as its one entry for every Space and screen,
#                  as System Settings' "Show on all Spaces" leaves it, and
#                  WallpaperAgent is restarted to read it (the screens
#                  blink). This reaches the Spaces not in front, screens
#                  not plugged in and Spaces made later; the calls below
#                  reach only the Space each screen has in front, and
#                  undo the shared entry. `dotfiles toggle
#                  background-all-spaces off` skips it
#   desktoppr      when it is installed (Brewfile; a pkg that wants sudo)
#   AppKit         NSWorkspace's setDesktopImageURL, called from osascript's
#                  JavaScript. It is what desktoppr calls. No application is
#                  controlled, so macOS asks for nothing and a background
#                  job can use it
#   System Events  via osascript under a 5s watchdog, every screen only
#                  (macOS asks once to allow Automation)
# `dotfiles toggle background off` or DOTFILES_NO_BACKGROUND=1 keeps the
# desktop alone; the link is still recorded so `next` keeps cycling.
#
# One screen can be given its own picture (desktoppr or AppKit), on the
# Space in front only: with "Show on all Spaces" the shared entry wins on
# every screen, so a picture of its own ends the shared one. Screens are
# numbered from 0 in AppKit's NSScreen.screens order: desktoppr indexes that
# array, and AeroSpace's %{monitor-appkit-nsscreen-screens-id} is the same
# order counted from 1, which is where the names come from. The link is the
# choice for every screen and is left alone by a one-screen set; what each
# screen shows is read back from desktoppr or AppKit.
#
# Pure bash 3.2 + awk + sips (ships with macOS).
# ============================================

THEME_BG_STATE_DIR="${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}"
THEME_BG_LINK="$THEME_BG_STATE_DIR/current/background"
THEME_BG_USER_DIR="${DOTFILES_BACKGROUNDS_DIR:-$HOME/.config/dotfiles/backgrounds}"
# `dotfiles theme bg daily`: where its pictures are kept, and the LaunchAgent
# whose presence means it is switched on.
THEME_BG_DAILY_DIR="$THEME_BG_STATE_DIR/daily"
THEME_BG_DAILY_PLIST="${DOTFILES_LAUNCH_AGENTS_DIR:-$HOME/Library/LaunchAgents}/com.dotfiles.daily-background.plist"
# macOS's wallpaper store, which WallpaperAgent reads when it starts, and
# the copy of it kept from before the last write.
THEME_BG_STORE="$HOME/Library/Application Support/com.apple.wallpaper/Store/Index.plist"
THEME_BG_STORE_BACKUP="$THEME_BG_STATE_DIR/wallpaper-store.backup.plist"

# theme_background_generate <colors.toml> <out.png> [vars-file]
# Four palette corners (background, an accent tint, the darker step and
# its tint) on a 32x20 grid, upscaled by sips with smoothing to a
# 2560x1600 PNG. The tiny source is an uncompressed TGA written with
# printf: 18 header bytes then BGR triples.
theme_background_generate() {
    local colors="$1" out="$2" vars="${3:-}"
    local tpl corners tga w=32 h=20
    [[ -f "$colors" ]] || return 1
    command -v sips >/dev/null 2>&1 || return 1
    tpl=$(mktemp "${TMPDIR:-/tmp}/dotfiles-bg.XXXXXX")
    printf '{{ background }} {{ mix background accent 14%% }} {{ darker_background }} {{ mix darker_background accent 22%% }}' > "$tpl"
    corners=$(theme_render "$colors" "$vars" "$tpl" /dev/stdout 2>/dev/null)
    rm -f "$tpl"
    [[ "$corners" =~ ^#[0-9a-fA-F]{6}\ #[0-9a-fA-F]{6}\ #[0-9a-fA-F]{6}\ #[0-9a-fA-F]{6}$ ]] || return 1

    tga="${out%.png}.tga"
    mkdir -p "$(dirname "$out")"
    {
        printf '\000\000\002\000\000\000\000\000\000\000\000\000'
        # width and height as little-endian 16-bit, via %b so the format
        # string stays constant
        printf '%b' "\\0$(printf '%03o' $((w % 256)))\\0$(printf '%03o' $((w / 256)))\\0$(printf '%03o' $((h % 256)))\\0$(printf '%03o' $((h / 256)))"
        printf '\030\040'
        awk -v W="$w" -v H="$h" -v c="$corners" '
            function hx(s, i) { return index("0123456789abcdef", tolower(substr(s, i, 1))) * 16 + index("0123456789abcdef", tolower(substr(s, i + 1, 1))) - 17 }
            BEGIN {
                split(c, p, " ")
                for (k = 1; k <= 4; k++) { R[k] = hx(p[k], 2); G[k] = hx(p[k], 4); B[k] = hx(p[k], 6) }
                for (y = 0; y < H; y++) {
                    v = y / (H - 1)
                    for (x = 0; x < W; x++) {
                        u = x / (W - 1)
                        r = (1-u)*(1-v)*R[1] + u*(1-v)*R[2] + (1-u)*v*R[3] + u*v*R[4]
                        g = (1-u)*(1-v)*G[1] + u*(1-v)*G[2] + (1-u)*v*G[3] + u*v*G[4]
                        b = (1-u)*(1-v)*B[1] + u*(1-v)*B[2] + (1-u)*v*B[3] + u*v*B[4]
                        printf "%c%c%c", int(b + 0.5), int(g + 0.5), int(r + 0.5)
                    }
                }
            }'
    } > "$tga"
    if sips -s format png -z 1600 2560 "$tga" --out "$out" >/dev/null 2>&1 && [[ -s "$out" ]]; then
        rm -f "$tga"
        return 0
    fi
    rm -f "$tga" "$out"
    return 1
}

# theme_background_sources <theme> [with-daily] — one path per line, cycling
# order; with-daily adds the pictures of the day, for listing and picking.
theme_background_sources() {
    local theme="$1" with_daily="${2:-}" dir f theme_dir
    theme_dir="$(theme_dir_of "$theme" 2>/dev/null || echo "$DOTFILES_DIR/themes/$theme")"
    for dir in "$theme_dir/backgrounds" "$THEME_BG_USER_DIR/$theme" "$THEME_BG_USER_DIR"; do
        [[ -d "$dir" ]] || continue
        for f in "$dir"/*; do
            [[ -f "$f" ]] || continue
            case "$(printf '%s' "${f##*.}" | tr '[:upper:]' '[:lower:]')" in
                jpg|jpeg|png|gif|bmp|webp|heic|tiff|tif) printf '%s\n' "$f" ;;
            esac
        done
    done
    # Pictures of the day are named by date, so the last in name order is
    # the newest: walk them backwards.
    local daily=() i
    for f in "$THEME_BG_DAILY_DIR"/*; do
        [[ "$with_daily" == "with-daily" && -f "$f" ]] || continue
        case "$(printf '%s' "${f##*.}" | tr '[:upper:]' '[:lower:]')" in
            jpg|jpeg|png) daily+=("$f") ;;
        esac
    done
    i=${#daily[@]}
    while [[ $i -gt 0 ]]; do
        i=$((i - 1))
        printf '%s\n' "${daily[$i]}"
    done
    f="$THEME_BG_STATE_DIR/current/theme/background.png"
    [[ -f "$f" ]] && printf '%s\n' "$f"
    return 0
}

# theme_background_daily_on — `dotfiles theme bg daily --install` was run
theme_background_daily_on() {
    [[ -f "$THEME_BG_DAILY_PLIST" ]]
}

# theme_background_is_daily <path> — the path is a picture of the day
theme_background_is_daily() {
    [[ -n "$1" && "$1" == "$THEME_BG_DAILY_DIR"/* ]]
}

theme_background_current() {
    [[ -L "$THEME_BG_LINK" ]] && readlink "$THEME_BG_LINK"
    return 0
}

# theme_background_enabled — false when the desktop is to be left alone
theme_background_enabled() {
    [[ -z "${DOTFILES_NO_BACKGROUND:-}" ]] || return 1
    [[ "$(uname -s)" == "Darwin" ]] || return 1
    if [[ -f "$DOTFILES_DIR/bin/dotfiles-toggle" ]] \
        && ! bash "$DOTFILES_DIR/bin/dotfiles-toggle" --enabled background; then
        return 1
    fi
    return 0
}

# theme_background_screens — "index<TAB>name" per connected screen, lowest
# index first. Nothing when AeroSpace is not there to name them; screens
# can then only be given by number.
theme_background_screens() {
    command -v aerospace >/dev/null 2>&1 || return 0
    aerospace list-monitors --format '%{monitor-appkit-nsscreen-screens-id}|%{monitor-name}' 2>/dev/null \
        | awk -F'|' '$1 ~ /^[0-9]+$/ { printf "%d\t%s\n", $1 - 1, $2 }' | sort -n
    return 0
}

# theme_background_screen_index <n|name> — the index of the screen given by
# number or by part of its name (any case). Returns 1, with the reason on
# stderr, for a number or name no connected screen has, or a name that
# fits more than one.
theme_background_screen_index() {
    local want="$1" screens matches count
    screens=$(theme_background_screens)
    if [[ "$want" =~ ^[0-9]+$ ]]; then
        if [[ -n "$screens" ]] && ! printf '%s\n' "$screens" | awk -F'\t' -v w="$want" '$1 == w { found = 1 } END { exit !found }'; then
            echo "No screen $want. Connected: $(printf '%s\n' "$screens" | awk -F'\t' '{ printf "%s%s (%s)", sep, $1, $2; sep = ", " }')" >&2
            return 1
        fi
        printf '%s\n' "$want"
        return 0
    fi
    if [[ -z "$screens" ]]; then
        echo "Screens can only be named while AeroSpace is running; give a number instead (0 is the first)" >&2
        return 1
    fi
    matches=$(printf '%s\n' "$screens" | awk -F'\t' -v w="$want" 'BEGIN { w = tolower(w) } index(tolower($2), w) { print $1 }')
    count=$(printf '%s\n' "$matches" | awk 'NF { n++ } END { print n + 0 }')
    case "$count" in
        1) printf '%s\n' "$matches" ;;
        0)
            echo "No screen named like '$want'. Connected: $(printf '%s\n' "$screens" | awk -F'\t' '{ printf "%s%s (%s)", sep, $1, $2; sep = ", " }')" >&2
            return 1
            ;;
        *)
            echo "'$want' fits more than one screen: $(printf '%s\n' "$screens" | awk -F'\t' '{ printf "%s%s (%s)", sep, $1, $2; sep = ", " }')" >&2
            return 1
            ;;
    esac
}

# theme_background_appkit read | set <image> [screen index]
# The desktop picture through AppKit, in osascript's JavaScript. `read`
# prints one path per screen in NSScreen order; `set` puts the image on
# every screen, or on the one given. Returns 1 when AppKit refuses or
# there is no such screen, 2 when it has not answered in 10 seconds.
theme_background_appkit() {
    local out pid rc i=0
    command -v osascript >/dev/null 2>&1 || return 1
    out=$(mktemp "${TMPDIR:-/tmp}/dotfiles-bg.XXXXXX")
    # shellcheck disable=SC2016  # JavaScript, not shell: $ is AppKit's bridge
    osascript -l JavaScript -e 'function run(argv) {
        ObjC.import("AppKit");
        var ws = $.NSWorkspace.sharedWorkspace, screens = $.NSScreen.screens, n = screens.count, i, s, u;
        if (argv[0] === "read") {
            var paths = [];
            for (i = 0; i < n; i++) {
                u = ws.desktopImageURLForScreen(screens.objectAtIndex(i));
                paths.push(u.isNil() ? "" : ObjC.unwrap(u.path));
            }
            return paths.join("\n");
        }
        var only = argv.length > 2 && argv[2] !== "" ? parseInt(argv[2], 10) : -1, ok = true;
        if (only >= n) { throw new Error("no screen " + only); }
        u = $.NSURL.fileURLWithPath(argv[1]);
        for (i = 0; i < n; i++) {
            if (only >= 0 && i !== only) { continue; }
            s = screens.objectAtIndex(i);
            if (!ws.setDesktopImageURLForScreenOptionsError(u, s, ws.desktopImageOptionsForScreen(s), Ref())) { ok = false; }
        }
        if (!ok) { throw new Error("not set"); }
        return "";
    }' "$@" > "$out" 2>/dev/null &
    pid=$!
    while kill -0 "$pid" 2>/dev/null && [[ $i -lt 100 ]]; do
        sleep 0.1
        i=$((i + 1))
    done
    if kill -0 "$pid" 2>/dev/null; then
        kill "$pid" 2>/dev/null || true
        rm -f "$out"
        return 2
    fi
    wait "$pid"
    rc=$?
    [[ $rc -eq 0 ]] && cat "$out"
    rm -f "$out"
    return $rc
}

# theme_background_shown — what each screen shows now, one path per line in
# screen order, from desktoppr or AppKit. Nothing when neither answers.
theme_background_shown() {
    if command -v desktoppr >/dev/null 2>&1; then
        desktoppr 2>/dev/null && return 0
    fi
    theme_background_appkit read 2>/dev/null
    return 0
}

# theme_background_all_spaces_on — a picture for every screen goes into
# the store's entry for every Space (the toggle background-all-spaces)
theme_background_all_spaces_on() {
    [[ ! -f "$DOTFILES_DIR/bin/dotfiles-toggle" ]] \
        || bash "$DOTFILES_DIR/bin/dotfiles-toggle" --enabled background-all-spaces
}

# _theme_bg_file_url <path> — its file:// URL, percent-encoded byte by byte
# as NSURL reads it. Byte by byte under LC_ALL=C, masked to 0-255 because
# bash 3.2 gives a byte over 127 as a negative number.
_theme_bg_file_url() {
    local path="$1" out="" c i=0 LC_ALL=C
    while [[ $i -lt ${#path} ]]; do
        c="${path:$i:1}"
        case "$c" in
            [A-Za-z0-9/._~-]) out="$out$c" ;;
            *) out="$out$(printf '%%%02X' "$(($(printf '%d' "'$c") & 255))")" ;;
        esac
        i=$((i + 1))
    done
    printf 'file://%s' "$out"
}

# _theme_bg_plist <xml body> — a whole XML property list around the body
_theme_bg_plist() {
    printf '<?xml version="1.0" encoding="UTF-8"?><!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd"><plist version="1.0">%s</plist>' "$1"
}

# _theme_bg_store_entry <image> — the store's desktop entry for a picture,
# in the shape System Settings writes: an image choice whose configuration
# is a binary property list naming the file, "Fill Screen" placement
# (Crop), and the time it was set.
_theme_bg_store_entry() {
    local url config options now
    url="$(_theme_bg_file_url "$1")"
    config=$(_theme_bg_plist "<dict><key>type</key><string>imageFile</string><key>url</key><dict><key>relative</key><string>$url</string></dict></dict>" \
        | plutil -convert binary1 -o - - | base64) || return 1
    options=$(_theme_bg_plist '<dict><key>values</key><dict><key>placement</key><dict><key>picker</key><dict><key>_0</key><dict><key>id</key><string>Crop</string></dict></dict></dict></dict></dict>' \
        | plutil -convert binary1 -o - - | base64) || return 1
    now=$(date -u '+%Y-%m-%dT%H:%M:%SZ')
    # shellcheck disable=SC2016  # $null is the store's own word, not a variable
    _theme_bg_plist "$(printf '<dict><key>Content</key><dict><key>Choices</key><array><dict><key>Configuration</key><data>%s</data><key>Files</key><array/><key>Provider</key><string>com.apple.wallpaper.choice.image</string></dict></array><key>EncodedOptionValues</key><data>%s</data><key>Shuffle</key><string>$null</string></dict><key>LastSet</key><date>%s</date><key>LastUse</key><date>%s</date></dict>' "$config" "$options" "$now" "$now")"
}

# theme_background_share <image> — the picture on every Space of every
# screen at once, plugged in or not, and on Spaces made later. There is no
# public call for this: the picture is written into macOS's wallpaper
# store as its one entry for every Space and screen, the shape System
# Settings' "Show on all Spaces" leaves, every per-Space and per-screen
# entry is cleared as that switch clears them, and WallpaperAgent is
# restarted so it reads the store. Afterwards every screen must show the
# picture (compared as files, since macOS may spell a name differently);
# when one does not, or the store is not in the shape this was written
# for, the store is put back as it was and 1 is returned.
theme_background_share() {
    local img="$1" store="$THEME_BG_STORE" tmp entry shown picture ok tries=0
    command -v plutil >/dev/null 2>&1 || return 1
    [[ -f "$store" && -f "$img" ]] || return 1
    [[ "$(plutil -type AllSpacesAndDisplays "$store" 2>/dev/null)" == "dictionary" \
        && "$(plutil -type SystemDefault "$store" 2>/dev/null)" == "dictionary" ]] || return 1
    entry="$(_theme_bg_store_entry "$img")" || return 1
    # Beside the store, so the swap below is a rename WallpaperAgent cannot
    # catch half done.
    tmp="$(dirname "$store")/.dotfiles-Index.plist.$$"
    if ! { cp "$store" "$tmp" \
        && plutil -replace AllSpacesAndDisplays.Type -string individual "$tmp" \
        && plutil -replace AllSpacesAndDisplays.Desktop -xml "$entry" "$tmp" \
        && plutil -replace SystemDefault.Desktop -xml "$entry" "$tmp" \
        && plutil -replace Displays -dictionary "$tmp" \
        && plutil -replace Spaces -dictionary "$tmp" \
        && plutil -lint -s "$tmp"; } >/dev/null 2>&1; then
        rm -f "$tmp"
        return 1
    fi
    mkdir -p "$(dirname "$THEME_BG_STORE_BACKUP")"
    cp "$store" "$THEME_BG_STORE_BACKUP"
    mv -f "$tmp" "$store"
    killall WallpaperAgent >/dev/null 2>&1 || true
    while [[ $tries -lt 20 ]]; do
        sleep 0.25
        tries=$((tries + 1))
        shown="$(theme_background_shown)"
        [[ -n "$shown" ]] || continue
        ok=true
        while IFS= read -r picture; do
            [[ "$picture" -ef "$img" ]] || ok=false
        done <<EOF_SHOWN
$shown
EOF_SHOWN
        [[ "$ok" == true ]] && return 0
    done
    cp "$THEME_BG_STORE_BACKUP" "$store"
    killall WallpaperAgent >/dev/null 2>&1 || true
    return 1
}

# theme_background_apply <image> [screen index] — put it on every desktop,
# or on one screen (best effort). Every screen goes through the store's
# entry for every Space first, then the calls that reach only the Space in
# front when that cannot be done. Returns 2 on the System Events timeout
# and 3 when one screen is asked for and neither desktoppr nor AppKit set
# it: System Events numbers its desktops its own way, so that fallback
# could land on the wrong screen.
theme_background_apply() {
    local img="$1" screen="${2:-}" esc pid i=0
    theme_background_enabled || return 0
    if [[ -z "$screen" ]] && theme_background_all_spaces_on && theme_background_share "$img"; then
        return 0
    fi
    if command -v desktoppr >/dev/null 2>&1; then
        if [[ -n "$screen" ]]; then
            desktoppr "$screen" "$img" >/dev/null 2>&1 && return 0
        else
            desktoppr "$img" >/dev/null 2>&1 && return 0
        fi
        return 1
    fi
    # shellcheck disable=SC2086  # the screen is a number, or nothing at all
    theme_background_appkit set "$img" $screen >/dev/null && return 0
    [[ -z "$screen" ]] || return 3
    # A background job must not raise the Automation dialog: nobody is
    # there to answer it, and it would come back at every run.
    [[ -z "${DOTFILES_BG_NO_AUTOMATION:-}" ]] || return 1
    esc="${img//\\/\\\\}"
    esc="${esc//\"/\\\"}"
    osascript -e "tell application \"System Events\" to tell every desktop to set picture to POSIX file \"$esc\"" >/dev/null 2>&1 &
    pid=$!
    while kill -0 "$pid" 2>/dev/null && [[ $i -lt 50 ]]; do
        sleep 0.1
        i=$((i + 1))
    done
    if kill -0 "$pid" 2>/dev/null; then
        kill "$pid" 2>/dev/null || true
        return 2
    fi
    wait "$pid"
}

# theme_background_set <image> [screen index] — record the choice, then
# apply it. Returns 0 on success, 1 for a bad file or failed setter, 2 on
# the osascript timeout (the link is still updated in both failure cases),
# 3 when one screen could not be set. With a screen index
# nothing is recorded: the link stays the choice for every screen.
theme_background_set() {
    local img="$1" screen="${2:-}" rc
    [[ -f "$img" ]] || return 1
    # Absolute, but not canonicalised: the link must equal the path the
    # candidate list produces, or `next` never finds its place in it.
    [[ "$img" == /* ]] || img="$PWD/$img"
    if [[ -z "$screen" ]]; then
        mkdir -p "$(dirname "$THEME_BG_LINK")"
        ln -nsf "$img" "$THEME_BG_LINK"
    fi
    theme_background_apply "$img" "$screen"
    rc=$?
    return $rc
}

# theme_background_next <theme> — the source after the current one (wraps)
theme_background_next() {
    local theme="$1" current chosen="" first="" prev_matched=false f
    current="$(theme_background_current)"
    while IFS= read -r f; do
        [[ -n "$f" ]] || continue
        [[ -n "$first" ]] || first="$f"
        if [[ "$prev_matched" == true ]]; then
            chosen="$f"
            break
        fi
        [[ "$f" == "$current" ]] && prev_matched=true
    done <<EOF_SOURCES
$(theme_background_sources "$theme")
EOF_SOURCES
    [[ -n "$chosen" ]] || chosen="$first"
    [[ -n "$chosen" ]] || return 1
    theme_background_set "$chosen"
}
