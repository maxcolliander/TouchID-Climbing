#!/bin/bash
# Builds build/Touch ID Bouldering.app without installing it.
set -euo pipefail
cd "$(dirname "$0")"

app="build/Touch ID Bouldering.app"
swift build --configuration release --product TouchIDBouldering
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$(swift build --configuration release --show-bin-path)/TouchIDBouldering" "$app/Contents/MacOS/"
cp App/Info.plist "$app/Contents/"
# An ad-hoc signature is enough on the Mac that built it, and needs no developer account.
codesign --force --sign - "$app"
