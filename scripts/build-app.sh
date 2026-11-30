#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app="dist/Boat Menubar.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Frameworks"
binaries=()
for arch in arm64 x86_64; do
  flags=(--disable-keychain --disable-netrc -c release --triple "$arch-apple-macosx13.0" -Xlinker -rpath -Xlinker '@executable_path/../Frameworks')
  swift build "${flags[@]}"
  products=$(swift build "${flags[@]}" --show-bin-path)
  binaries+=("$products/BoatMenubar")
done
lipo -create "${binaries[@]}" -output "$app/Contents/MacOS/BoatMenubar"
ditto "$products/Sparkle.framework" "$app/Contents/Frameworks/Sparkle.framework"
install -m 644 Resources/Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
echo "Built $app"
