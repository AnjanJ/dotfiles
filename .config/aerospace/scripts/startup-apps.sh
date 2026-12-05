#!/usr/bin/env bash
#
# startup-apps.sh — restore the standard workspace session.
#
# Launches the apps that should be open after a boot. Placement is NOT done
# here: the [[on-window-detected]] rules in aerospace.toml route each window
# to its home workspace the moment it appears, so launch order is irrelevant.
#
# A home workspace does not put an app on this list. Proton Mail (ws 5) and
# Ente Auth (ws 6) are opened by hand, with ctrl-shift-m and ctrl-shift-e,
# and land on their workspaces all the same.
#
# Run automatically from `after-startup-command` in aerospace.toml, or by
# hand any time with:  restore-session
#
# Apps already running are left alone (`open -a` focuses rather than
# duplicating), so re-running this is safe.
#
# Bash 3.2 compatible.

set -uo pipefail

# `dotfiles toggle startup-apps` turns the session restore off without
# editing this file or aerospace.toml.
if ! "$HOME/bin/dotfiles-toggle" --enabled startup-apps 2>/dev/null; then
  echo "startup-apps is toggled off (dotfiles toggle startup-apps)"
  exit 0
fi

# Seconds to wait between launches. Cold boot needs breathing room —
# the whole list starting at once makes AeroSpace miss window-detected events.
STAGGER="${AEROSPACE_STARTUP_STAGGER:-1.5}"

# The Chrome profile to start in, by the name Chrome shows for it.
CHROME_PROFILE="${AEROSPACE_STARTUP_CHROME_PROFILE:-Claude}"

# Give AeroSpace time to finish coming up before the first window lands.
sleep "${AEROSPACE_STARTUP_DELAY:-2}"

# Workspace assignments live in aerospace.toml. Listed here in workspace
# order purely so the screen fills in a predictable sequence.
APPS=(
  "Warp"          # ws 1 — terminal
  "Firefox"       # ws 2 — personal browser
  "Zed"           # ws 4 — editor
  "Obsidian"      # ws 6 — notes
  "Slack"         # ws 6 — chat (floating)
  "1Password"     # no home ws — floats where opened, so its Touch ID
                  # prompt follows you (see aerospace.toml)
  "Claude"        # ws 7 — AI (floating)
  "ChatGPT"       # ws 7 — AI (floating)
  "Google Chrome" # ws 8 — started in its $CHROME_PROFILE profile (launch_chrome)
)

# launch <app> [arguments for open...]
launch() {
  local app="$1"
  shift
  if open -a "$app" "$@" 2>/dev/null; then
    echo "launched: $app${*:+ ($*)}"
  else
    echo "skipped (not found): $app" >&2
  fi
}

# Directory of the Chrome profile with the given name. Chrome calls the
# directories "Default", "Profile 1", "Profile 2"… in the order the
# profiles were made, so one profile has a different directory on each
# machine; Chrome's Local State maps directory to name. Prints nothing when
# no profile has that name, Chrome has never run, or jq is missing.
chrome_profile_dir() {
  local state="$HOME/Library/Application Support/Google/Chrome/Local State"
  [[ -r "$state" ]] || return 0
  jq -r --arg name "$1" \
    '(.profile.info_cache // {}) | to_entries[] | select(.value.name == $name) | .key' \
    "$state" 2>/dev/null | head -n 1
}

# Left to itself Chrome comes up in whichever profile was used last. The
# flag only counts on a cold start: when Chrome is already running,
# `open -a` brings it forward and drops the arguments, so a re-run leaves
# it alone like every other app here.
launch_chrome() {
  local dir
  dir=$(chrome_profile_dir "$CHROME_PROFILE")
  if [[ -n "$dir" ]]; then
    launch "Google Chrome" --args "--profile-directory=$dir"
  else
    echo "Chrome has no profile named '$CHROME_PROFILE'; opening it as it was last used" >&2
    launch "Google Chrome"
  fi
}

for app in "${APPS[@]}"; do
  case "$app" in
    "Google Chrome") launch_chrome ;;
    *) launch "$app" ;;
  esac
  sleep "$STAGGER"
done

# Land on the terminal, the way a fresh session should start.
aerospace workspace 1 2>/dev/null || true

echo "session restored"
