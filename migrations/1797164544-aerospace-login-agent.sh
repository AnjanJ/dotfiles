#!/usr/bin/env bash
# Migration: AeroSpace opens at login from the dotfiles agent
#
# aerospace.toml now says start-at-login = false, so whether AeroSpace
# starts at login can differ from one machine to the next (`dotfiles
# aerospace on|off`). The com.dotfiles.aerospace agent takes over: it
# opens AeroSpace at login while the `aerospace` flag is on, which it is
# unless this machine switched it off. A running AeroSpace still has its
# own login item until it reads the new config, so it is marked for the
# reload that sync and update run once the migrations are done; until
# then both open it at login, and opening it twice does nothing.
# Runs once per machine with DOTFILES_DIR exported. Idempotent.
set -euo pipefail

source "$DOTFILES_DIR/scripts/aerospace.sh"

if [[ "$(aerospace_agent_write)" == written ]]; then
    echo "    AeroSpace login agent written: $AEROSPACE_AGENT_PLIST"
fi
if aerospace_running; then
    bash "$DOTFILES_DIR/bin/dotfiles-restart" --later aerospace
fi
