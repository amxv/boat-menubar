---
title: Install on macOS
description: Install from Terminal and connect your Boat CLI account.
order: 1
category: Start
---

## Install

On an Apple silicon Mac with macOS 13 or later, run this command in Terminal.

```sh
curl -fsSL https://boat-menubar.ashray.xyz/install.sh | bash
```

The installer downloads the release, verifies its SHA-256 checksum and Boat Menubar's signing certificate, installs it in `~/Applications`, and opens it. It needs no sudo or GitHub credentials. You can [inspect the installer](/install.sh) first.

## Connect Boat

Install the [Boat CLI](https://boat.dev) and sign in from Terminal.

```sh
boat login
boat limits --all
```

The app discovers Boat in `~/.local/bin`, Homebrew's bin directory, or its process PATH.

## Build from source

Install the Xcode Command Line Tools with Swift 5.9 or newer. They need an Apple silicon Mac.

```sh
gh repo clone amxv/boat-menubar
cd boat-menubar
./scripts/build-app.sh
open "dist/Boat Menubar.app"
```

Click the sailboat in the menu bar. Read the [menu guide](/docs/menu) for controls and refresh behavior.
