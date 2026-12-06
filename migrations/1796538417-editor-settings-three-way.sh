#!/usr/bin/env bash
# Migration: seed the comparison copies for the Zed and VS Code settings
#
# The renders tell an in-app edit from a pulled base by comparing the live
# settings.json with a copy of what was rendered last time (see the notes
# above _render_zed_settings in scripts/apply-theme.sh). A machine that
# pulls this change has no copy yet, and without one every difference
# counts as an in-app edit: the stale live file would be copied over the
# base that was just pulled, undoing whatever the pull changed in it.
#
# So seed each copy with the base as it was before this change arrived
# (the parent of the commit that added this file), which is what the live
# file was rendered from. A real in-app edit still differs from that and
# is still adopted by the next render. Where git cannot say (no history,
# a shallow clone), the live file itself is the copy: the pulled base
# wins, and an in-app edit made since the last render is not adopted.
set -euo pipefail

state="${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}"
self="migrations/$(basename "${BASH_SOURCE[0]}")"
added=$(git -C "$DOTFILES_DIR" log --diff-filter=A --format=%H -1 -- "$self" 2>/dev/null || true)

mkdir -p "$state"
for pair in "zed:.config/zed" "vscode:.config/vscode"; do
    name="${pair%%:*}"
    dir="${pair##*:}"
    copy="$state/$name-settings.rendered.json"
    live="$DOTFILES_DIR/$dir/settings.json"
    # Nothing rendered yet means nothing stale to guard against, and an
    # existing copy was written by a render that already knows the rules.
    if [[ -f "$copy" || ! -f "$live" ]]; then
        continue
    fi
    if [[ -n "$added" ]] && git -C "$DOTFILES_DIR" show "$added^:$dir/settings.base.json" > "$copy.tmp" 2>/dev/null; then
        mv "$copy.tmp" "$copy"
        echo "    seeded $name-settings.rendered.json from the base before this update"
    else
        rm -f "$copy.tmp"
        cp "$live" "$copy"
        echo "    seeded $name-settings.rendered.json from $dir/settings.json"
    fi
done
