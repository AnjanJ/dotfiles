#!/usr/bin/env bash
# Migration: remove the daily-space toggle's flag file
#
# `dotfiles theme bg daily` no longer takes a space picture from Wallhaven:
# its search hands back whatever uploaders tagged "space", religious text
# over a starfield included. The daily-space toggle went with it. A machine
# that switched it off still has the flag file, and `dotfiles toggle --list`
# shows any flag file it finds, so a flag nothing reads would stay listed
# there as "off" for good.
set -euo pipefail

flag="${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}/toggles/daily-space.off"
if [[ -f "$flag" ]]; then
    rm -f "$flag"
    echo "    removed the daily-space toggle (space pictures from Wallhaven are gone)"
fi
