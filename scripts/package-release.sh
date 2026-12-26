#!/bin/bash
# Packs "dist/Boat Menubar.app" the way users download it: the archive, its checksum, and the Sparkle
# feed, both signed with the Ed25519 key the installed apps trust.
#   scripts/package-release.sh OUTPUT_DIR ED25519_KEY_FILE
set -euo pipefail
[[ $# -eq 2 ]] || { sed -n '4p' "$0" >&2; exit 2; }
out=$(cd "$1" && pwd)
key=$2
cd "$(dirname "$0")/.."
# From the same Sparkle download the app is built with.
sign_update=.build/artifacts/boat-menubar/Sparkle/bin/sign_update
[[ -x "$sign_update" ]] || sign_update=$(find .build/artifacts -path '*/Sparkle/bin/sign_update' | head -1)
app="dist/Boat Menubar.app"
[[ "$(lipo -archs "$app/Contents/MacOS/BoatMenubar")" == arm64 ]] || { echo "$app is not an Apple silicon build." >&2; exit 1; }
get() { /usr/libexec/PlistBuddy -c "Print :$1" "$app/Contents/Info.plist"; }
version=$(get CFBundleShortVersionString)
build=$(get CFBundleVersion)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ && "$build" =~ ^[0-9]+$ ]] || { echo "Bad version in $app." >&2; exit 1; }
[[ "$(swift scripts/release-key.swift "$key")" == "$(get SUPublicEDKey)" ]] || { echo "Signing key does not match app." >&2; exit 1; }
codesign --verify --deep --strict "$app"
archive="Boat-Menubar-$version.tgz"
COPYFILE_DISABLE=1 tar --uid 0 --gid 0 -czf "$out/$archive" -C dist "Boat Menubar.app"
(cd "$out" && shasum -a 256 "$archive" >"$archive.sha256")
signature=$("$sign_update" --ed-key-file "$key" -p "$out/$archive")
"$sign_update" --ed-key-file "$key" --verify "$out/$archive" "$signature"
length=$(stat -f %z "$out/$archive")
cat >"$out/appcast.xml" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel><title>Boat Menubar updates</title>
    <item>
      <title>Boat Menubar $version</title>
      <sparkle:version>$build</sparkle:version>
      <sparkle:shortVersionString>$version</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>13.0</sparkle:minimumSystemVersion>
      <!-- Universal releases, up to 0.4.2, skip this item on Intel Macs. -->
      <sparkle:hardwareRequirements>arm64</sparkle:hardwareRequirements>
      <enclosure url="${BOAT_MENUBAR_DOWNLOAD_BASE:-https://github.com/amxv/boat-menubar/releases/download/v$version}/$archive" length="$length" type="application/octet-stream" sparkle:edSignature="$signature"/>
    </item>
  </channel>
</rss>
XML
"$sign_update" --ed-key-file "$key" "$out/appcast.xml"
"$sign_update" --ed-key-file "$key" --verify "$out/appcast.xml"
