#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${SPARKLE_BIN:?Set SPARKLE_BIN to the matching Sparkle release bin directory}"
app="dist/Boat Menubar.app"
plist="$app/Contents/Info.plist"
get() { /usr/libexec/PlistBuddy -c "Print :$1" "$plist"; }
version=$(get CFBundleShortVersionString)
build=$(get CFBundleVersion)
key="${BOAT_MENUBAR_SIGNING_KEY:-$HOME/.config/boat-menubar-release/ed25519}"
[[ -r "$key" ]] || { echo "Release signing key missing at $key" >&2; exit 1; }
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && "$build" =~ ^[0-9]+$ ]]
public_key=$(swift scripts/release-key.swift "$key")
[[ "$public_key" == "$(get SUPublicEDKey)" ]] || { echo "Signing key does not match app." >&2; exit 1; }
codesign --verify --deep --strict "$app"
out=docs/public/releases
mkdir -p "$out"
archive="Boat-Menubar-$version.tgz"
[[ ! -e "$out/$archive" ]] || { echo "The versioned archive already exists." >&2; exit 1; }
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
COPYFILE_DISABLE=1 tar -czf "$stage/$archive" -C dist "Boat Menubar.app"
(cd "$stage" && shasum -a 256 "$archive" > "$archive.sha256")
signature=$("$SPARKLE_BIN/sign_update" --ed-key-file "$key" -p "$stage/$archive")
"$SPARKLE_BIN/sign_update" --ed-key-file "$key" --verify "$stage/$archive" "$signature"
length=$(stat -f %z "$stage/$archive")
cat > "$stage/appcast.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel><title>Boat Menubar updates</title>
    <item>
      <title>Boat Menubar $version</title>
      <sparkle:version>$build</sparkle:version>
      <sparkle:shortVersionString>$version</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>13.0</sparkle:minimumSystemVersion>
      <enclosure url="https://boat-menubar.ashray.xyz/releases/$archive" length="$length" type="application/octet-stream" sparkle:edSignature="$signature"/>
    </item>
  </channel>
</rss>
XML
"$SPARKLE_BIN/sign_update" --ed-key-file "$key" "$stage/appcast.xml"
echo "$version" > "$stage/current"
mv "$stage/$archive" "$stage/$archive.sha256" "$stage/appcast.xml" "$stage/current" "$out/"
