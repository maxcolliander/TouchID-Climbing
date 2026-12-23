#!/bin/bash
# Removes everything install.sh added, and leaves Touch ID on.
set -euo pipefail

app="/Applications/Touch ID Rest Day.app"
bundle_id="com.maxcolliander.touchid-rest-day"

if [[ -d $app ]]; then
  "$app/Contents/MacOS/TouchIDRestDay" --remove-login-item || echo "Remove it from Login Items in System Settings."
fi
pkill -x TouchIDRestDay || true

echo "Type your Mac password to switch Touch ID on and remove the app's permission:"
sudo /usr/bin/bioutil -w -s -f 1
sudo rm -f /etc/sudoers.d/touchid-rest-day

tccutil reset Calendar "$bundle_id" >/dev/null 2>&1 || true
rm -rf "$app"
defaults delete "$bundle_id" 2>/dev/null || true
echo "Removed. Touch ID is on."
