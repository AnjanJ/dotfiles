#!/usr/bin/env bash
#
# login-session.sh — open the app session once per login under OmniWM.
#
# init.luau starts this every time OmniWM loads its config, which is at
# login but also after every edit to settings.luau or init.luau and after
# an OmniWM restart. Only the first of those in a login session should
# open the apps: `open -a` on a running app brings it forward, which
# would pull you to its workspace in the middle of the day. loginwindow's
# PID is new for every login, so it marks the session.
#
# The apps and the startup-apps toggle are the AeroSpace session's
# (startup-apps.sh); appRules in settings.luau put each window on its
# home workspace as it opens. Ctrl+Shift+R runs the session by hand.

set -euo pipefail

state="${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}"
mkdir -p "$state"
exec >>"$state/omniwm-session.log" 2>&1

login=$(pgrep -u "$(id -u)" -x loginwindow | head -n 1 || true)
if [[ -z "$login" ]]; then
  echo "$(date '+%F %T') no loginwindow process, so the session was not opened"
  exit 0
fi

stamp="$state/omniwm-session-login"
if [[ "$(cat "$stamp" 2>/dev/null || true)" == "$login" ]]; then
  exit 0
fi
printf '%s\n' "$login" >"$stamp"

echo "$(date '+%F %T') opening the session for login $login"
exec "$HOME/.config/aerospace/scripts/startup-apps.sh"
