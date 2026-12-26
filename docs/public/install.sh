#!/bin/bash
# Installs the latest Boat Menubar release into ~/Applications and opens it. The app then updates itself.
# Releases are signed with Boat Menubar's own certificate, which never changes, so macOS sees every
# update as the same app. It is not notarization; curl and tar add no quarantine mark.
# scripts/release-mac.sh and the tests set BOAT_MENUBAR_VERSION, BOAT_MENUBAR_DOWNLOAD_BASE and
# BOAT_MENUBAR_NO_LAUNCH=1.
set -euo pipefail
# SHA-1 of the release certificate. scripts/provision-signing.mjs writes it here.
certificate='a2f52304a6a73d93b58ae600581a1d6c7eb81109'

install_boat_menubar() (
  set -euo pipefail
  die() { echo "Boat Menubar: $*" >&2; exit 1; }
  [[ "$(uname -s)" == Darwin ]] || die "macOS is required."
  [[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 13 ]] || die "macOS 13 or later is required."

  # 1 on Apple silicon, also in a terminal that runs under Rosetta.
  [[ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" == 1 ]] || die "An Apple silicon Mac is required. Intel Macs stay on version 0.4.2."

  local repo=https://github.com/amxv/boat-menubar base version asset stage apps destination lock identifier old_pid
  local protocols='=https'
  local locked=0 backed_up=0
  apps="$HOME/Applications"
  destination="$apps/Boat Menubar.app"
  identifier=xyz.ashray.boat-menubar
  lock="$apps/.boat-menubar-install.lock"
  mkdir -p "$apps"
  stage=$(mktemp -d "$apps/.boat-menubar.XXXXXX")
  cleanup() {
    if (( backed_up )) && [[ ! -e "$destination" && -d "$stage/previous.app" ]]; then
      mv "$stage/previous.app" "$destination" || return
    fi
    rm -rf "$stage"
    if (( locked )); then rmdir "$lock"; fi
  }
  trap cleanup EXIT
  trap 'exit 1' INT TERM HUP
  version=${BOAT_MENUBAR_VERSION:-}
  if [[ -z "$version" ]]; then
    version=$(curl --proto '=https' --tlsv1.2 -fsSIL -o /dev/null -w '%{url_effective}' "$repo/releases/latest")
    version=${version##*/v}
  fi
  [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "Invalid release version."
  asset="Boat-Menubar-$version.tgz"
  base="$repo/releases/download/v$version"
  if [[ -n "${BOAT_MENUBAR_DOWNLOAD_BASE:-}" ]]; then protocols='=https,file'; base=$BOAT_MENUBAR_DOWNLOAD_BASE; fi
  download() { curl --proto "$protocols" --tlsv1.2 --fail --silent --show-error --location --retry 2 "$@"; }
  cd "$stage"
  download "$base/$asset" -o "$asset"
  download "$base/$asset.sha256" -o checksum
  local expected actual
  expected=$(awk 'NR == 1 { print $1 }' checksum)
  actual=$(shasum -a 256 "$asset" | awk '{ print $1 }')
  [[ -n "$expected" && "$expected" == "$actual" ]] || die "Release checksum mismatch."
  tar -xzf "$asset"
  local bundle="$stage/Boat Menubar.app"
  # The checksum only shows that the download is complete. The certificate shows who built it.
  codesign --verify --deep --strict "$bundle" &&
    codesign --verify --strict -R="identifier \"$identifier\" and certificate leaf = H\"$certificate\"" "$bundle" ||
    die "The release is not signed with Boat Menubar's certificate."
  plist() { /usr/libexec/PlistBuddy -c "Print :$2" "$1/Contents/Info.plist"; }
  [[ "$(plist "$bundle" CFBundleIdentifier)" == "$identifier" && "$(plist "$bundle" CFBundleShortVersionString)" == "$version" ]] || die "Unexpected release bundle."
  mkdir "$lock" || die "Another install is in progress."
  locked=1
  if [[ -e "$destination" || -L "$destination" ]]; then
    [[ ! -L "$destination" && "$(plist "$destination" CFBundleIdentifier)" == "$identifier" ]] || die "Another app occupies $destination."
    local installed_build incoming_build
    installed_build=$(plist "$destination" CFBundleVersion)
    incoming_build=$(plist "$bundle" CFBundleVersion)
    if [[ "$installed_build" =~ ^[0-9]+$ ]] && (( installed_build >= incoming_build )); then
      [[ "${BOAT_MENUBAR_NO_LAUNCH:-0}" == 1 ]] || open "$destination"
      echo "Boat Menubar is already up to date."
      return
    fi
    # What macOS itself compares before it treats an update as the same app. Releases before 0.4.2 were
    # ad-hoc signed and have no fixed identity.
    local identity
    identity=$(codesign -d -r- "$destination" 2>/dev/null | sed -n 's/^designated => //p')
    [[ -z "$identity" ]] || codesign --verify --strict -R="$identity" "$bundle" ||
      die "The new release is signed differently from the installed one."
    old_pid=$(ps -ax -o pid=,comm= | awk -v path="$destination/Contents/MacOS/BoatMenubar" '{pid=$1; sub(/^[[:space:]]*[0-9]+[[:space:]]+/, ""); if ($0==path) print pid}')
    if [[ -n "$old_pid" ]]; then
      kill -TERM "$old_pid"
      for ((i=0; i<50; i++)); do kill -0 "$old_pid" 2>/dev/null || break; sleep 0.1; done
      ! kill -0 "$old_pid" 2>/dev/null || die "Quit Boat Menubar and run the installer again."
    fi
    mv "$destination" "$stage/previous.app"
    backed_up=1
  fi
  mv "$bundle" "$destination"
  if [[ "${BOAT_MENUBAR_NO_LAUNCH:-0}" != 1 ]] && ! open "$destination"; then
    mv "$destination" "$stage/failed.app"
    die "macOS could not open the installed app."
  fi
  echo "Installed Boat Menubar $version in $apps."
)

install_boat_menubar
