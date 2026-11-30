---
title: Using the menu
description: Read your rolling limits, open sandbox desktops, and inspect saved snapshots.
order: 2
category: Guides
---

## Account usage

The wallet shows your Boat balance in USD. Compute hours sum machine time in the last 24 hours. The three start meters show starts used and the plan limit in each rolling window. Concurrent counts active machines. Saved snapshots compares the number billed to your wallet with the number included.

The app fetches data at launch, approximately once a minute, and when you open the menu after eight seconds. Choose **Refresh** for another reading. Open the menu again to see the latest reading while a submenu was in use. A failed refresh leaves the previous values visible alongside an error.

## Running sandboxes

Hover over a sandbox name. Click the `bx_` ID or node subdomain to copy it. **Open Desktop** opens a fresh Boat desktop link in your default browser. **Stop Sandbox** asks for confirmation before sending the regular Boat stop command.

## Saved snapshots

Hover over **Snapshots**, then a snapshot name, to see its machine type, size, status, and artifact ID. Click the ID to copy it. Boat Menubar uses the size in the CLI’s saved-snapshot list. If the field is missing, opening the submenu reads the snapshot tree and caches its reported byte total for that immutable ID. Large trees can take a moment. If Boat cannot provide a size, the menu shows **Unavailable**.

## Authentication

Every account operation uses the installed Boat CLI and its active billing scope. The app reads JSON command output. Boat keeps ownership of its login credentials. No separate API key or scopes are required.
