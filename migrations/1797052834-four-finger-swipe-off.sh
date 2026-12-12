#!/usr/bin/env bash
# Migration: turn off macOS's four-finger left/right swipe between Spaces
#
# The swipe moves to the next macOS Space. With "Displays have separate
# Spaces" off, as AeroSpace recommends, one Space covers every display, so
# the swipe switched every screen at once and left the desktop AeroSpace
# tiles. AeroSpace's workspaces live inside one Space and never use the
# gesture. Turning it back on in System Settings > Trackpad > More Gestures
# ("Swipe between full-screen applications") is kept: this runs once.
#
# System Settings writes the choice to both trackpad domains and to the
# current host's global domain, so all three are set. A key that was never
# written means the macOS default, which is the swipe on.
set -euo pipefail

ACTIVATE_SETTINGS="${ACTIVATE_SETTINGS:-/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings}"

changed=false
for domain in com.apple.AppleMultitouchTrackpad com.apple.driver.AppleBluetoothMultitouch.trackpad; do
    if [[ "$(defaults read "$domain" TrackpadFourFingerHorizSwipeGesture 2>/dev/null || true)" != 0 ]]; then
        defaults write "$domain" TrackpadFourFingerHorizSwipeGesture -int 0
        changed=true
    fi
done
if [[ "$(defaults -currentHost read NSGlobalDomain com.apple.trackpad.fourFingerHorizSwipeGesture 2>/dev/null || true)" != 0 ]]; then
    defaults -currentHost write NSGlobalDomain com.apple.trackpad.fourFingerHorizSwipeGesture -int 0
    changed=true
fi

if [[ "$changed" == true ]]; then
    # Reloads the trackpad settings now rather than at the next login; if it
    # can't, they apply then.
    "$ACTIVATE_SETTINGS" -u >/dev/null 2>&1 || true
    echo "    four-finger swipe between Spaces off: it switched every screen at once (System Settings > Trackpad > More Gestures turns it back on)"
fi
