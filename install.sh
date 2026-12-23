#!/bin/bash
# Builds Touch ID Climbing, lets it switch Touch ID, checks that this works, and opens it.
# Run it again to update.
set -euo pipefail
cd "$(dirname "$0")"

name="Touch ID Climbing"
app="/Applications/$name.app"
bundle_id="com.maxcolliander.touchid-climbing"

if [[ $(sysctl -n hw.optional.arm64 2>/dev/null) != 1 ]]; then
  echo "This needs a Mac with an M-series chip." >&2
  exit 1
fi
if ! dseditgroup -o checkmember -m "$(id -un)" admin >/dev/null; then
  echo "This needs an administrator account, because macOS only lets administrators switch Touch ID." >&2
  exit 1
fi
if ! xcode-select -p >/dev/null 2>&1; then
  echo "This needs Apple's command line tools. Install them with: xcode-select --install" >&2
  exit 1
fi

./build.sh
"build/$name.app/Contents/MacOS/TouchIDClimbing" --preflight

rule=$(mktemp)
trap 'rm -f "$rule"' EXIT
cat >"$rule" <<RULE
# From Touch ID Climbing: this user ID may switch unlocking with Touch ID off and on without a password, and nothing else.
#$(id -u) ALL=(root) NOPASSWD: /usr/bin/bioutil -w -s -u 0, /usr/bin/bioutil -w -s -u 1
RULE
/usr/sbin/visudo -cqf "$rule"

echo
echo "The app needs permission to switch Touch ID. Type your Mac password to give it (only this once):"
sudo install -o root -g wheel -m 0440 "$rule" /etc/sudoers.d/touchid-climbing

echo
echo "Switching Touch ID off and on, to check that it works on this Mac:"
sudo -k # Forget the password you just typed, so that the check relies on the new rule alone.
if ! "build/$name.app/Contents/MacOS/TouchIDClimbing" --check; then
  echo "So the app wasn't installed. ./uninstall.sh removes the permission again." >&2
  exit 1
fi

pkill -x TouchIDClimbing || true
if [[ -d $app ]]; then
  # To macOS, a new build is a new app, so it has to ask for its permissions again.
  tccutil reset Calendar "$bundle_id" >/dev/null || true
  tccutil reset Accessibility "$bundle_id" >/dev/null || true
  rm -rf "$app"
fi
mv "build/$name.app" "$app"
open "$app"

echo
echo "Done. Allow calendar access when macOS asks, then look for the fingerprint in the menu bar."
