#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
app="dist/Boat Menubar.app"
mkdir -p "$app/Contents/MacOS"
install -m 755 "$(swift build -c release --show-bin-path)/BoatMenubar" "$app/Contents/MacOS/BoatMenubar"
install -m 644 Resources/Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app"
echo "Built $app"
