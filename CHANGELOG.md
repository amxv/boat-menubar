# Changelog

`scripts/release-mac.sh` publishes each section as the notes of its GitHub release.

## 0.4.3

- Nothing looks or works differently. Boat Menubar is now built with a newer compiler (Swift 6.4.4), with stricter checks that background work can only change the menu safely.
- Apple silicon only. Boat Menubar on an Intel Mac stays on 0.4.2, keeps working and is not offered newer versions.

Installed copies update themselves. Not notarized (no Apple Developer ID). Install with:

```sh
curl -fsSL https://boat-menubar.ashray.xyz/install.sh | bash
```

## 0.4.2

- Boat Menubar is now signed with its own certificate, which stays the same in every release, so macOS sees each update as the same app. This one update changes the signature, so macOS may ask you to approve something, such as Open at Login, one more time.
- The installer checks that certificate before it installs anything.
- Boat Menubar stays in `~/Applications`, and its settings stay as they are. Installed copies update themselves as before.

Not notarized (no Apple Developer ID). Install with:

```sh
curl -fsSL https://boat-menubar.ashray.xyz/install.sh | bash
```

## 0.4.1

- Fix the sandbox name tooltip covering the first button in its submenu. The submenu of a shortened name now starts with the full name, which you can click to copy. When no sandboxes are running, the menu bar shows only your balance.
