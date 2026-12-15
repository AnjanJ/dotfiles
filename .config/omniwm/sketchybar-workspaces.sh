#!/usr/bin/env bash
#
# Paints OmniWM's workspaces into SketchyBar: the ones holding windows,
# the ones on screen, and the active one in brackets, as the AeroSpace
# item did. init.luau runs this on every workspace switch, window
# open/close/move, workspace move between screens and wake.
#
# Trial arrangement: sketchybarrc on main knows only AeroSpace, so this
# adds its own item when the bar lacks it (the bar drops it on a reload;
# the next event brings it back). If OmniWM stays, the item moves into
# sketchybarrc like the AeroSpace one.
#
# OmniWM starts programs with launchd's PATH, which lacks Homebrew.
# Bash 3.2 compatible.

set -uo pipefail
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

ITEM="omniwm.workspaces"
command -v sketchybar >/dev/null 2>&1 || exit 0
pgrep -x sketchybar >/dev/null 2>&1 || exit 0

if ! sketchybar --query "$ITEM" >/dev/null 2>&1; then
    # shellcheck source=/dev/null
    [[ -f "$HOME/.config/sketchybar/colors.sh" ]] && . "$HOME/.config/sketchybar/colors.sh"
    sketchybar --add item "$ITEM" left \
               --set "$ITEM" \
                     icon.drawing=off \
                     label.padding_left=10 \
                     label.padding_right=10 \
                     background.color="${ITEM_BG_COLOR:-0xff24283b}" \
                     background.corner_radius=5 \
                     background.height=24 \
               --move "$ITEM" before front_app >/dev/null 2>&1
fi

active=$(omniwmctl query active-workspace --format json 2>/dev/null \
    | jq -r '.result.payload.workspace.rawName // empty')
shown=$(omniwmctl query workspaces --format json 2>/dev/null \
    | jq -r '.result.payload.workspaces[]
             | select(.counts.total > 0 or .isVisible) | .rawName')

label=""
for ws in $(printf '%s\n%s\n' "$shown" "$active" | sed '/^$/d' | sort -n -u); do
    if [[ "$ws" == "$active" ]]; then
        label="$label [$ws]"
    else
        label="$label $ws"
    fi
done
sketchybar --set "$ITEM" label="${label# }"
