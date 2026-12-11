#!/bin/bash

# Paints the workspace list. $1 is the focused workspace, or empty to ask
# aerospace for it.
paint_workspaces() {
    local focused="$1" workspaces label ws
    if [[ -z "$focused" ]]; then
        focused=$(aerospace list-workspaces --focused)
    fi

    # Workspaces that actually contain windows. `--all` returns all nine
    # regardless of contents, which defeats the emptiness check below and
    # permanently shows the unassigned scratch workspaces.
    workspaces=$(aerospace list-workspaces --monitor all --empty no)

    # The focused workspace must always be shown, even when empty -- otherwise
    # switching to an empty scratch workspace makes the indicator vanish.
    # -V (version sort) not -u alone: a plain lexical sort orders these as
    # 1, 10, 11, 2 once workspaces above 9 exist.
    workspaces=$(printf '%s\n%s\n' "$workspaces" "$focused" | sort -V -u)

    # Build the label from the workspace list itself rather than a hardcoded
    # 1..9 range -- overflow workspaces (10, 11, ...) exist and a fixed range
    # silently drops them, leaving no highlight at all while focused there.
    label=""
    while IFS= read -r ws; do
        [[ -z "$ws" ]] && continue
        if [[ "$ws" == "$focused" ]]; then
            # Sketchybar labels are PLAIN TEXT -- markup like <b> renders
            # literally as "<b>[1]</b>", so the brackets do the emphasising.
            label="$label [$ws]"
        else
            label="$label $ws"
        fi
    done <<< "$workspaces"

    # Each entry above starts with a space; the first one's would sit inside
    # the item's padding and show as a gap before the first workspace.
    label="${label# }"

    sketchybar --set "$NAME" label="$label"
}

# FOCUSED_WORKSPACE is exported by the trigger in aerospace.toml. Any other
# event (the first paint, a screen change, a wake) leaves it empty, so the
# function asks aerospace.
paint_workspaces "${FOCUSED_WORKSPACE:-}"

# A screen plugged in or unplugged moves workspaces between screens without a
# workspace change, so AeroSpace's trigger never fires; sketchybar's own
# display_change does (screen added, removed, moved or resized), and so does
# system_woke, after which screens reconnect. Its event can arrive before
# AeroSpace has re-sorted the workspaces, so paint again once it has had time.
case "${SENDER:-}" in
    display_change | system_woke)
        sleep 1
        paint_workspaces ""
        sleep 2
        paint_workspaces ""
        ;;
esac
