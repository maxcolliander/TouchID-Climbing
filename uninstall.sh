#!/bin/bash
# Removes everything install.sh added, and leaves Touch ID on.
set -euo pipefail

app="/Applications/Touch ID Climbing.app"
bundle_id="com.maxcolliander.touchid-climbing"

if [[ -d $app ]]; then
  "$app/Contents/MacOS/TouchIDClimbing" --remove-login-item || echo "Remove it from Login Items in System Settings."
fi
pkill -x TouchIDClimbing || true

echo "Type your Mac password to switch Touch ID on and remove the app's permission:"
sudo /usr/bin/bioutil -w -s -u 1
sudo rm -f /etc/sudoers.d/touchid-climbing

tccutil reset Calendar "$bundle_id" >/dev/null 2>&1 || true
tccutil reset Accessibility "$bundle_id" >/dev/null 2>&1 || true
rm -rf "$app"
defaults delete "$bundle_id" 2>/dev/null || true
echo "Removed. Touch ID is on."
