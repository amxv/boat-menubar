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

Increase both bundle versions in `Resources/Info.plist`, add a section to `CHANGELOG.md`, then push the commit and its `vX.Y.Z` tag. GitHub Actions runs `scripts/release-mac.sh`, which builds, signs, tests and publishes the archive, its checksum and the Sparkle feed as one GitHub release. If no Mac runner starts, run `scripts/release-mac.sh X.Y.Z` on a Mac that has both keys. Installed apps read `https://boat-menubar.ashray.xyz/releases/appcast.xml`, which redirects to the feed of the latest release. Run `vercel deploy --prod` here when the website or the installer changes.

A release is signed twice, and neither key may ever be replaced:

- The certificate in `signing/` is the app's identity for macOS. Its key is the `MACOS_SIGNING_KEY_BASE64` Actions secret and the Keychain item `amxv/boat-menubar release signing key`.
- Sparkle's Ed25519 key signs the feed and the archive; installed apps accept nothing else. It is `~/.config/boat-menubar-release/ed25519` on the maintainer's Mac and the `SPARKLE_ED25519_KEY` secret of the `release` environment, which only `v*` tags can use.
