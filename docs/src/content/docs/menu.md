---
title: Using the menu
description: Read your rolling limits, open sandbox desktops, and inspect saved snapshots.
order: 2
category: Guides
---

## Account usage

Next to the sailboat, the menu bar shows how many sandboxes are running, then your remaining sandbox compute balance in USD (plan credits plus wallet funds). When none are running, it shows only the balance. An asterisk marks a cached value when the last refresh failed. A dash means Boat has not returned a value yet. Compute hours sum machine time in the last 24 hours. The three start meters show starts used and the plan limit in each rolling window. Concurrent counts active machines. Saved snapshots compares the number billed to your wallet with the number included.

The app fetches data at launch and every minute by default. Choose **Refresh Interval** to change the interval from 15 seconds to 15 minutes. Your choice persists across launches. Opening the menu also refreshes an overdue reading. Choose **Refresh** for another reading. Open the menu again to see the latest reading while a submenu was in use. A failed refresh leaves the previous values visible alongside an error.

## Running sandboxes

Each sandbox shows its machine type, uptime and cost under its name. Long names are shortened in the middle. The submenu then starts with the full name, which you can click to copy.

Uptime counts from the last time the sandbox started or resumed, not from when it was created. Boat does not report that moment, so the app finds it from Boat's usage meter, which pauses whenever a sandbox stops. It is accurate to a few seconds. The first reading of a sandbox that has been resumed can take a few seconds to appear.

Cost covers the same run, at Boat's list price for the machine type. Your plan credits may cover it. Earlier runs of the sandbox are not included. If Boat has paused the meter or a reading fails, uptime and cost are left out of the row and the submenu shows **Unavailable**.

Hover over a sandbox name for its vCPU count, memory, start time and hourly price. Click the `bx_` ID or node subdomain to copy it. **Open Desktop** opens a fresh Boat desktop link in your default browser. **Stop Sandbox** asks for confirmation before sending the regular Boat stop command.

## Saved snapshots

Hover over **Snapshots**, then a snapshot name, to see its machine type, size, status, and artifact ID. Click the ID to copy it. Boat Menubar uses the size in the CLI’s saved-snapshot list. If the field is missing, opening the submenu reads the snapshot tree and caches its reported byte total for that immutable ID. Large trees can take a moment. If Boat cannot provide a size, the menu shows **Unavailable**.

## Authentication

Every account operation uses the installed Boat CLI and its active billing scope. The app reads JSON command output. Boat keeps ownership of its login credentials. No separate API key or scopes are required.

## App updates

Sparkle checks for releases every six hours while Boat Menubar is running. It verifies the feed and update against the app’s embedded signing key, then relaunches with the update once the menu is closed and any sandbox stop finishes. Choose **Check for Updates…** to check immediately.

Every release is signed with the same certificate, so macOS treats an update as the same app. Updating from 0.4.1 or earlier changes the signature once, and macOS may ask you to approve something one more time.

## Open at login

Boat Menubar adds itself to your login items on first launch, so it starts when you log in. Choose **Open at Login** to turn this off or back on. You can also manage it in System Settings > General > Login Items.
