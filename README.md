# Boat Menubar

A native Swift and AppKit menu bar app for Boat on macOS 13+. See the number of running sandboxes and your remaining balance in the menu bar. Open the menu for daily compute time, rolling start limits, saved snapshots, and each running sandbox's machine type, uptime and cost. Copy sandbox or snapshot identifiers, open a desktop or stop a running sandbox from its submenu.


![Boat Menubar menu preview showing the sandbox balance, start limits, and running sandboxes](assets/menu-preview.png)
Install the Boat CLI and run `boat login`. Install Boat Menubar on Intel or Apple silicon with:

```sh
curl -fsSL https://boat-menubar.ashray.xyz/install.sh | bash
```

To build from source:

```sh
./scripts/build-app.sh
open "dist/Boat Menubar.app"
```

Run the tests with `swift test`.

The app uses the local CLI session and requires no additional API key. The website and ZueDocs guides live under `docs/`.

[Installation and menu guide](https://boat-menubar.ashray.xyz/docs) · [Apache 2.0 license](LICENSE)

## Publishing a release

Increase both bundle versions in `Resources/Info.plist`, build the app, and run `scripts/package-release.sh` with `SPARKLE_BIN` pointing to the matching Sparkle release’s bin directory. The packaging script uses the maintainer’s Ed25519 signing key at `~/.config/boat-menubar-release/ed25519` (override with `BOAT_MENUBAR_SIGNING_KEY`). Deploy the resulting `docs/public/releases` files together and attach the versioned tarball and checksum to the matching GitHub release.
