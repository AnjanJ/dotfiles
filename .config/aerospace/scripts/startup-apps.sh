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
# Nothing here is fatal. This runs at login with nobody watching, on Macs
# that do not all have the same apps: an app that is not installed is
# skipped, and Chrome without the profile, or without jq to look it up,
# starts the way it would by hand. The session always finishes and exits 0.
#
# Bash 3.2 compatible.

set -uo pipefail

# `dotfiles aerospace on` opens AeroSpace in the middle of a day, and its
# after-startup-command lands here as at login. Switching on by hand is
# for tiling the windows already open, so the marker it writes skips the
# session this once. It is read before anything else so that it is
# always used up, and only a fresh one counts: a marker left by an open
# that failed must not cost the next login its session.
SKIP_SESSION="${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}/aerospace-skip-session"
if [[ -f "$SKIP_SESSION" ]]; then
  written=$(cat "$SKIP_SESSION" 2>/dev/null)
  rm -f "$SKIP_SESSION"
  if [[ "$written" =~ ^[0-9]+$ ]] && [[ $(($(date +%s) - written)) -lt 120 ]]; then
    echo "startup-apps: AeroSpace was switched on by hand, so the session was not opened (restore-session opens it)"
    exit 0
  fi
fi

# `dotfiles toggle startup-apps` turns the session restore off without
# editing this file or aerospace.toml. Without the toggle command there is
# no telling which way the flag is set, so nothing is launched either, but
# the message names the missing command instead of a flag nobody set.
TOGGLE="$HOME/bin/dotfiles-toggle"
if [[ ! -x "$TOGGLE" ]]; then
  echo "startup-apps: $TOGGLE is missing, so nothing was launched (dotfiles sync links it)" >&2
  exit 0
fi
if ! "$TOGGLE" --enabled startup-apps 2>/dev/null; then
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
# Returns 1 for an app that is not installed, after saying so. Callers go on
# to the next app either way.
launch() {
  local app="$1"
  shift
  if open -a "$app" "$@" 2>/dev/null; then
    echo "launched: $app${*:+ ($*)}"
  else
    echo "skipped (not found): $app" >&2
    return 1
  fi
}

# Directory of the Chrome profile with the given name. Chrome calls the
# directories "Default", "Profile 1", "Profile 2"… in the order the
# profiles were made, so one profile has a different directory on each
# machine; Chrome's Local State maps directory to name. Prints nothing, and
# still returns 0, when no profile has that name, Chrome has never run, the
# file cannot be read or parsed, or jq is missing.
chrome_profile_dir() {
  local data="$HOME/Library/Application Support/Google/Chrome" dir
  [[ -r "$data/Local State" ]] || return 0
  dir=$(jq -r --arg name "$1" \
    '(.profile.info_cache // {}) | to_entries[] | select(.value.name == $name) | .key' \
    "$data/Local State" 2>/dev/null | head -n 1)
  # Local State can still list a profile whose directory was deleted. Given
  # that directory Chrome would make a new, empty profile in it.
  [[ -n "$dir" && -d "$data/$dir" ]] || return 0
  printf '%s\n' "$dir"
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
  elif launch "Google Chrome"; then
    # Said only once Chrome has opened: without Chrome the skip above is
    # the whole story, and a line about its profiles would mislead.
    echo "note: no Chrome profile named '$CHROME_PROFILE' was found, so Chrome opened as it was last used (dotfiles agent browser makes one named Claude)"
  fi
  return 0
}

for app in "${APPS[@]}"; do
  case "$app" in
    "Google Chrome") launch_chrome ;;
    *) launch "$app" || true ;;
  esac
  sleep "$STAGGER"
done

# Land on the terminal, the way a fresh session should start.
aerospace workspace 1 2>/dev/null || true

echo "session restored"
