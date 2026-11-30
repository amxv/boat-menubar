#!/bin/bash
set -euo pipefail

install_boat_menubar() (
  set -euo pipefail
  die() { echo "Boat Menubar: $*" >&2; exit 1; }
  [[ "$(uname -s)" == Darwin ]] || die "macOS is required."
  [[ "$(sw_vers -productVersion | cut -d. -f1)" -ge 13 ]] || die "macOS 13 or later is required."

  local base=https://boat-menubar.ashray.xyz/releases version asset stage apps destination lock identifier old_pid
  local locked=0 backed_up=0
  apps="$HOME/Applications"
  destination="$apps/Boat Menubar.app"
  identifier=xyz.ashray.boat-menubar
  lock="$apps/.boat-menubar-install.lock"
  mkdir -p "$apps"
  stage=$(mktemp -d "$apps/.boat-menubar.XXXXXX")
  cleanup() {
    if (( backed_up )) && [[ ! -e "$destination" ]]; then
      mv "$stage/previous.app" "$destination" || return
    fi
    rm -rf "$stage"
    if (( locked )); then rmdir "$lock"; fi
  }
  trap cleanup EXIT
  trap 'exit 1' INT TERM HUP
  download() { curl --proto '=https' --tlsv1.2 --fail --silent --show-error --location --retry 2 "$@"; }
  version=$(download "$base/current")
  [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "Invalid release version."
  asset="Boat-Menubar-$version.tgz"
  cd "$stage"
  download "$base/$asset" -o "$asset"
  download "$base/$asset.sha256" -o checksum
  local expected actual
  expected=$(awk 'NR == 1 { print $1 }' checksum)
  actual=$(shasum -a 256 "$asset" | awk '{ print $1 }')
  [[ "$expected" == "$actual" ]] || die "Release checksum mismatch."
  tar -xzf "$asset"
  local bundle="$stage/Boat Menubar.app"
  codesign --verify --deep --strict "$bundle"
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
      open "$destination"
      echo "Boat Menubar is already up to date."
      return
    fi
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
  if ! open "$destination"; then
    mv "$destination" "$stage/failed.app"
    die "macOS could not open the installed app."
  fi
  echo "Installed Boat Menubar $version in $apps."
)

install_boat_menubar
