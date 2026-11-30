# Boat Menubar

A native Swift and AppKit menu bar app for Boat on macOS 13+. See wallet balance, daily compute time, rolling start limits, active machines and saved snapshots. Copy sandbox or snapshot identifiers, open a desktop or stop a running sandbox from its submenu.

Install the Boat CLI and run `boat login`. With Swift 5.9 or newer, build the app on your Mac:

```sh
./scripts/build-app.sh
open "dist/Boat Menubar.app"
```

The app uses the local CLI session and requires no additional API key. The website and ZueDocs guides live under `docs/`.

[Installation and menu guide](https://boat-menubar.ashray.xyz/docs) · [Apache 2.0 license](LICENSE)
