---
title: Install on macOS
description: Build and open the app with your existing Boat CLI login.
order: 1
category: Start
---

## Requirements

Boat Menubar runs on macOS 13 Ventura or later. Install the [Boat CLI](https://boat.dev) and sign in from Terminal.

```sh
boat login
boat limits --all
```

The app discovers Boat in `~/.local/bin`, Homebrew's bin directory, or its process PATH.

## Install the private release

With access to the private repository and GitHub CLI authentication, download the Apple silicon build.

```sh
gh release download v0.1.0 --repo amxv/boat-menubar --pattern Boat-Menubar-arm64.zip
mkdir -p ~/Applications
ditto -x -k Boat-Menubar-arm64.zip ~/Applications
open "$HOME/Applications/Boat Menubar.app"
```

The release is locally signed. For a build made on your Mac, use the source instructions below.

## Build from source

Install the Xcode Command Line Tools with Swift 5.9 or newer. These commands work on Intel and Apple silicon Macs with access to the repository.

```sh
gh repo clone amxv/boat-menubar
cd boat-menubar
./scripts/build-app.sh
open "dist/Boat Menubar.app"
```

Click the sailboat in the menu bar. Read the [menu guide](/docs/menu) for controls and refresh behavior.
