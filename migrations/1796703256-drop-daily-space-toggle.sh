#!/usr/bin/env bash
# Migration: clear the daily-space toggle's old flag file
#
# `dotfiles theme bg daily` no longer takes a space picture from Wallhaven:
# its search hands back whatever uploaders tagged "space", religious text
# over a starfield included. The daily-space toggle went with it, and came
# back for NOIRLab's Image of the Week, whose staff choose every picture.
# A flag file from before said no to Wallhaven, not to NOIRLab, so it is
# removed: space pictures are on, and `dotfiles toggle daily-space off`
# turns them off again. (Machines that ran this while the toggle was gone
# had a flag nothing read; `dotfiles toggle --list` lists every flag file.)
set -euo pipefail

flag="${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}/toggles/daily-space.off"
if [[ -f "$flag" ]]; then
    rm -f "$flag"
    echo "    cleared daily-space: space pictures now come from NOIRLab, not Wallhaven (dotfiles toggle daily-space off to stop them)"
fi
