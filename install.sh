#!/bin/bash
# Builds Touch ID Bouldering, lets it switch Touch ID, checks that this works, and opens it.
# Run it again to update.
set -euo pipefail
cd "$(dirname "$0")"

name="Touch ID Bouldering"
app="/Applications/$name.app"
bundle_id="com.maxcolliander.touchid-bouldering"

./build.sh

user=$(id -un)
if [[ ! $user =~ ^[A-Za-z0-9._-]+$ ]]; then
  echo "Can't write a sudo rule for an account called \"$user\"." >&2
  exit 1
fi
rule=$(mktemp)
trap 'rm -f "$rule"' EXIT
cat >"$rule" <<RULE
# From Touch ID Bouldering: $user may switch Touch ID off and on without a password, and nothing else.
$user ALL=(root) NOPASSWD: /usr/bin/bioutil -w -s -f 0, /usr/bin/bioutil -w -s -f 1
RULE
/usr/sbin/visudo -cqf "$rule"

echo
echo "The app needs permission to switch Touch ID. Type your Mac password to give it (only this once):"
sudo install -o root -g wheel -m 0440 "$rule" /etc/sudoers.d/touchid-bouldering

echo
echo "Switching Touch ID off and on, to check that it works on this Mac:"
sudo -k # Forget the password you just typed, so that the check relies on the new rule alone.
if ! "build/$name.app/Contents/MacOS/TouchIDBouldering" --check; then
  echo "So the app wasn't installed. ./uninstall.sh removes the permission again." >&2
  exit 1
fi

pkill -x TouchIDBouldering || true
if [[ -d $app ]]; then
  # To macOS, a new build is a new app, so it has to ask about the calendar again.
  tccutil reset Calendar "$bundle_id" >/dev/null || true
  rm -rf "$app"
fi
mv "build/$name.app" "$app"
open "$app"

echo
echo "Done. Allow calendar access when macOS asks, then look for the fingerprint in the menu bar."
