#!/bin/bash
# Builds "dist/Boat Menubar.app" for Apple silicon.
# With MACOS_SIGNING_KEY (a PEM file) it signs with the release certificate in signing/, so macOS sees
# every release as the same app. Without it the build is ad-hoc signed and for local development only.
set -euo pipefail
cd "$(dirname "$0")/.."
app="dist/Boat Menubar.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Frameworks"
flags=(--disable-keychain --disable-netrc -c release --triple arm64-apple-macosx13.0 -Xlinker -rpath -Xlinker '@executable_path/../Frameworks')
# Swift 6.4's package build records the oldest supported macOS as the SDK, which gives the app an old
# look (swift-package-manager issue 10696). Naming the SDK for the linker records the real one.
flags+=(-Xswiftc -Xclang-linker -Xswiftc -isysroot -Xswiftc -Xclang-linker -Xswiftc "$(xcrun --sdk macosx --show-sdk-path)")
swift build "${flags[@]}"
products=$(swift build "${flags[@]}" --show-bin-path)
cp "$products/BoatMenubar" "$app/Contents/MacOS/BoatMenubar"
# Debug records name the folders of the computer that built it.
strip -S -x "$app/Contents/MacOS/BoatMenubar"
sdk=$(vtool -show-build "$app/Contents/MacOS/BoatMenubar" | awk '$1 == "sdk" { print $2 }')
[[ "$sdk" == "$(xcrun --sdk macosx --show-sdk-version)" ]] || { echo "the app records macOS SDK $sdk, not the one it was built with" >&2; exit 1; }
ditto "$products/Sparkle.framework" "$app/Contents/Frameworks/Sparkle.framework"
install -m 644 Resources/Info.plist "$app/Contents/Info.plist"
if [[ -n "${MACOS_SIGNING_KEY:-}" ]]; then
  # rcodesign signs with a key file, so no keychain or Apple account is involved.
  tool=0.29.0
  tool_sha256=d98372d5524226ccf9dc0eda03d4e4f5826182dabb2fc3f2bd303ed9113a748d
  tools="$HOME/Library/Caches/apple-codesign-$tool"
  rcodesign="$tools/apple-codesign-$tool-macos-universal/rcodesign"
  if [[ ! -x "$rcodesign" ]]; then
    download=$(mktemp -d)
    trap 'rm -rf "$download"' EXIT
    curl --proto '=https' --tlsv1.2 -fsSL --retry 3 -o "$download/tool.tar.gz" \
      "https://github.com/indygreg/apple-platform-rs/releases/download/apple-codesign%2F$tool/apple-codesign-$tool-macos-universal.tar.gz"
    echo "$tool_sha256  $download/tool.tar.gz" | shasum -a 256 -c - >/dev/null
    mkdir -p "$tools"
    tar -xzf "$download/tool.tar.gz" -C "$tools"
  fi
  certificate=signing/release.pem
  # Sparkle's framework keeps the signature it ships with.
  "$rcodesign" sign --pem-file "$MACOS_SIGNING_KEY" --pem-file "$certificate" \
    --exclude 'Contents/Frameworks/**' "$app" >/dev/null 2>&1 || { echo "rcodesign could not sign $app" >&2; exit 1; }
  leaf=$(/usr/bin/openssl x509 -in "$certificate" -noout -fingerprint -sha1 | sed 's/.*=//; s/://g' | tr 'A-F' 'a-f')
  codesign --verify --strict -R="identifier \"$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")\" and certificate leaf = H\"$leaf\"" "$app"
  signed="release certificate"
else
  codesign --force --sign - "$app"
  signed="ad-hoc, for development only"
fi
codesign --verify --deep --strict "$app"
echo "Built $app ($signed)"
