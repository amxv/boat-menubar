import AppKit
import ServiceManagement
import Sparkle

@main
@MainActor
final class BoatMenu: NSObject, NSApplicationDelegate, NSMenuDelegate, SPUUpdaterDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = BoatMenu()
        app.setActivationPolicy(.accessory)
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    private let root = NSMenu()
    private var status: NSStatusItem!
    private var account: Account?
    private var fleet: Fleet?
    private var inventory: Inventory?
    private var errors = [String: String]()
    private var uptimes = [String: Uptime]()
    private var readingUptimes = false
    private var loading = false
    private var updated: Date?
    private var timer: Timer?
    private var updater: SPUStandardUpdaterController!
    private let refreshIntervals = [15, 30, 60, 120, 300, 900]
    private var refreshInterval: Int {
        let saved = UserDefaults.standard.integer(forKey: "refreshSeconds")
        return refreshIntervals.contains(saved) ? saved : 60
    }
    private var tracking = false
    private var stopping = Set<String>()
    private var sizeMenus = [ObjectIdentifier: String]()
    private var readingSize = Set<String>()
    private var sizes = UserDefaults.standard.dictionary(forKey: "snapshotBytes") as? [String: Int64] ?? [:]

    func applicationDidFinishLaunching(_ notification: Notification) {
        updater = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: self, userDriverDelegate: nil)
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status.button?.image = Self.boatIcon()
        status.button?.imagePosition = .imageLeading
        status.button?.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
        status.button?.title = " …"
        status.button?.toolTip = "Boat Menubar"
        root.delegate = self
        root.autoenablesItems = false
        status.menu = root
        enableLoginItemOnFirstLaunch()
        drawMenu()
        refresh()
        scheduleRefresh()
    }

    // Open at login by default, once. Later choices, in the menu or in
    // System Settings, are left alone.
    private func enableLoginItemOnFirstLaunch() {
        guard !UserDefaults.standard.bool(forKey: "loginItemConfigured") else { return }
        try? SMAppService.mainApp.register()
        UserDefaults.standard.set(true, forKey: "loginItemConfigured")
    }

    @objc private func toggleOpenAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch { alert(error.localizedDescription) }
        if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        UserDefaults.standard.set(true, forKey: "loginItemConfigured")
    }

    // Nonisolated because AppKit may call the drawing closure on any thread, and one made on the
    // main actor would crash there.
    private nonisolated static func boatIcon() -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 16), flipped: false) { _ in
            NSColor.black.setFill()
            let shape = NSBezierPath()
            shape.move(to: NSPoint(x: 11, y: 15))
            shape.line(to: NSPoint(x: 11, y: 6))
            shape.line(to: NSPoint(x: 3, y: 6))
            shape.close()
            shape.move(to: NSPoint(x: 1, y: 4))
            shape.line(to: NSPoint(x: 17, y: 4))
            shape.line(to: NSPoint(x: 14, y: 1))
            shape.line(to: NSPoint(x: 4, y: 1))
            shape.close()
            shape.fill()
            return true
        }
        image.isTemplate = true
        return image
    }

    private func scheduleRefresh() {
        timer?.invalidate()
        let next = Timer(timeInterval: TimeInterval(refreshInterval), repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        RunLoop.main.add(next, forMode: .common)
        timer = next
    }

    @objc private func setRefreshInterval(_ sender: NSMenuItem) {
        guard refreshIntervals.contains(sender.tag) else { return }
        UserDefaults.standard.set(sender.tag, forKey: "refreshSeconds")
        scheduleRefresh()
    }

    func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem,
                 immediateInstallationBlock install: @escaping () -> Void) -> Bool {
        Task { @MainActor in
            while tracking || !stopping.isEmpty || NSApp.modalWindow != nil {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
            install()
        }
        return true
    }

    func menuWillOpen(_ menu: NSMenu) {
        if menu === root {
            drawMenu()
            tracking = true
            if updated.map({ Date().timeIntervalSince($0) >= Double(refreshInterval) }) ?? true { refresh() }
        } else if let id = sizeMenus[ObjectIdentifier(menu)], sizes[id] == nil {
            loadSize(id, into: menu)
        }
    }

    func menuDidClose(_ menu: NSMenu) {
        if menu === root { tracking = false }
    }

    @objc private func refresh() {
        guard !loading else { return }
        loading = true
        Task {
            async let a: Void = update("Account", assign: { self.account = $0 }) {
                let account: Account = try await Boat.read(["limits", "--all"])
                guard account.sandboxBalanceDollars != nil else { throw BoatError("Boat returned an invalid sandbox balance.") }
                return account
            }
            async let f: Void = update("Sandboxes", assign: { self.fleet = $0 }) { try await Boat.read(["list", "--filter", "r"]) }
            async let i: Void = update("Snapshots", assign: { self.inventory = $0 }) { try await Boat.read(["snapshots", "--limit", "1"]) }
            _ = await (a, f, i)
            drawStatus()
            loading = false
            updated = Date()
            redrawIfIdle()
            await readUptimes()
        }
    }

    private func drawStatus() {
        func stale(_ key: String, _ value: String?) -> String {
            (value ?? "–") + (errors[key] != nil && value != nil ? "*" : "")
        }
        let count = fleet?.sandboxes.count
        let balance = account?.sandboxBalanceDollars?.formatted(.currency(code: "USD"))
        // Leave out a confirmed zero. An unknown or outdated count still shows.
        let running = count == 0 && errors["Sandboxes"] == nil ? "" : stale("Sandboxes", count.map(String.init)) + " · "
        status.button?.title = " " + running + stale("Account", balance)
        status.button?.toolTip = [
            count.map { "\($0) running \($0 == 1 ? "sandbox" : "sandboxes")" } ?? "Running sandboxes unavailable",
            balance.map { "\($0) left to run sandboxes" } ?? "Sandbox balance unavailable",
            errors["Account"] != nil || errors["Sandboxes"] != nil ? "* Refresh failed. Showing the last available value." : nil
        ].compactMap { $0 }.joined(separator: "\n")
    }

    // Keep a submenu under the pointer stable. Refresh its parent on
    // the next open, except when the initial load is still on screen.
    private func redrawIfIdle() {
        if !tracking || root.highlightedItem?.submenu == nil { drawMenu() }
    }

    // Finding where a resumed sandbox's run began can take several readings,
    // so the rest of the menu does not wait for it.
    private func readUptimes() async {
        guard !readingUptimes, errors["Sandboxes"] == nil, let boxes = fleet?.sandboxes else { return }
        readingUptimes = true
        let known = uptimes
        uptimes = await withTaskGroup(of: (String, Uptime?).self) { group in
            for box in boxes {
                guard let earliest = known[box.id]?.start ?? box.createdAt.flatMap(Uptime.date) else { continue }
                group.addTask {
                    let uptime = try? await Uptime.read(earliest: earliest) { since in
                        try await Boat.read(["usage", box.id, "--since", Uptime.text(iso: since)])
                    }
                    return (box.id, uptime)
                }
            }
            var found = [String: Uptime]()
            for await (id, uptime) in group { found[id] = uptime }
            return found
        }
        readingUptimes = false
        redrawIfIdle()
    }

    private func update<T>(_ name: String, assign: @MainActor (T) -> Void,
                           fetch: () async throws -> T) async {
        do {
            assign(try await fetch())
            errors.removeValue(forKey: name)
        } catch {
            errors[name] = error.localizedDescription
        }
    }

    @discardableResult
    private func item(_ title: String, in menu: NSMenu, action: Selector? = nil,
                      value: String? = nil, symbol: String? = nil) -> NSMenuItem {
        let row = NSMenuItem(title: title, action: action, keyEquivalent: "")
        row.target = self
        row.isEnabled = action != nil
        row.representedObject = value
        if let symbol {
            row.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            // macOS 27 hides menu icons unless an app asks for them. Here they would indent only some rows.
            if #available(macOS 27, *) { row.preferredImageVisibility = .hidden }
        }
        menu.addItem(row)
        return row
    }

    private func submenu(_ title: String, in parent: NSMenu, symbol: String? = nil) -> NSMenu {
        let row = item(title, in: parent, symbol: symbol)
        let menu = NSMenu(title: title)
        menu.autoenablesItems = false
        row.submenu = menu
        row.isEnabled = true
        return menu
    }

    private func heading(_ text: String, in menu: NSMenu) {
        let row = item(text, in: menu)
        row.attributedTitle = NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: 11, weight: .semibold),
            .foregroundColor: NSColor.secondaryLabelColor
        ])
    }

    private func meter(_ title: String, _ used: Int, _ maximum: Int?) {
        let row = item(title, in: root)
        row.attributedTitle = Meter.title(title, used: used, limit: maximum)
        row.setAccessibilityTitle("\(title), \(used) of \(maximum.map(String.init) ?? "unlimited")")
    }

    // Name on the first line; machine type, uptime and cost below it.
    private func sandboxTitle(_ name: String, _ box: Sandbox) -> NSAttributedString {
        let title = NSMutableAttributedString(string: name, attributes: [.font: NSFont.menuFont(ofSize: 0)])
        let details = [box.type, uptimes[box.id].map { "up " + $0.text() + " · " + $0.cost() }].compactMap { $0 }
        if !details.isEmpty {
            title.append(NSAttributedString(string: "\n" + details.joined(separator: " · "), attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular),
                .foregroundColor: NSColor.secondaryLabelColor
            ]))
        }
        return title
    }

    private func drawMenu() {
        root.removeAllItems()
        sizeMenus.removeAll()
        if let account {
            let balance = account.sandboxBalanceDollars?.formatted(.currency(code: "USD")) ?? "Unavailable"
            item("Left to run sandboxes     " + balance, in: root)
            if let seconds = account.last24hUsageSeconds {
                item("Compute in 24h     " + (seconds / 3600).formatted(.number.precision(.fractionLength(1))) + " h", in: root)
            }
            root.addItem(.separator())
            heading("Sandbox starts", in: root)
            for (title, window) in [("Last 24 hours", account.starts.day), ("Last hour", account.starts.hour), ("Last minute", account.starts.minute)] {
                meter(title, window.used, account.starts.unlimited == true ? nil : window.limit)
            }
            meter("Concurrent", account.activeSandboxes, account.maxActiveSandboxes)
        } else {
            placeholder("Account")
        }
        if let allowance = inventory?.allowance { meter("Saved snapshots", allowance.used, allowance.included) }
        root.addItem(.separator())
        heading("Running sandboxes", in: root)
        if let fleet {
            if fleet.sandboxes.isEmpty { item("No running sandboxes", in: root) }
            for box in fleet.sandboxes {
                let name = box.name ?? box.id
                // Shorten the plain title too: an open menu widens for it on
                // a refresh and does not shrink back.
                let short = name.count > 36 ? name.prefix(22) + "…" + name.suffix(13) : name
                let menu = submenu(short, in: root, symbol: "shippingbox")
                if let row = root.items.last {
                    row.attributedTitle = sandboxTitle(short, box)
                }
                // Not a tooltip: AppKit keeps one up over the open submenu.
                if short != name {
                    item(name, in: menu, action: #selector(copyValue), value: name, symbol: "doc.on.doc")
                }
                item(box.id, in: menu, action: #selector(copyValue), value: box.id, symbol: "doc.on.doc")
                if let node = box.subdomain {
                    item(node, in: menu, action: #selector(copyValue), value: node, symbol: "doc.on.doc")
                }
                menu.addItem(.separator())
                item("Size   " + (box.size ?? "Unavailable"), in: menu)
                let uptime = uptimes[box.id]
                let missing = readingUptimes ? "Reading…" : "Unavailable"
                item("Uptime   " + (uptime.map { $0.text() + ", since " + $0.start.formatted(date: .abbreviated, time: .shortened) } ?? missing), in: menu)
                item("Cost this run   " + (uptime.map { $0.cost() + " at " + $0.dollarsPerHour.formatted(.currency(code: "USD").precision(.fractionLength(2...4))) + " an hour" } ?? missing), in: menu)
                menu.addItem(.separator())
                item("Open Desktop", in: menu, action: #selector(openDesktop), value: box.id, symbol: "display").isEnabled = box.desktopAvailable != false
                item(stopping.contains(box.id) ? "Stopping…" : "Stop Sandbox…", in: menu,
                     action: #selector(stop), value: box.id, symbol: "stop.circle").isEnabled = !stopping.contains(box.id)
            }
        } else { placeholder("Sandboxes") }
        root.addItem(.separator())
        let snapshots = submenu("Snapshots", in: root, symbol: "square.stack.3d.up")
        if let inventory {
            if inventory.snapshots.isEmpty { item("No saved snapshots", in: snapshots) }
            for snap in inventory.snapshots {
                let details = submenu(snap.name, in: snapshots)
                if let id = snap.snapshotId {
                    item(id, in: details, action: #selector(copyValue), value: id, symbol: "doc.on.doc")
                    sizeMenus[ObjectIdentifier(details)] = snap.sizeBytes == nil ? id : nil
                    details.delegate = self
                }
                let bytes = snap.sizeBytes ?? snap.snapshotId.flatMap { sizes[$0] }
                item(sizeText(bytes), in: details).tag = 20
                item("Machine   " + (snap.type ?? "Unavailable"), in: details)
                item("Status   " + snap.status, in: details)
            }
        } else { item(errors["Snapshots"] == nil ? "Loading…" : "Unable to load snapshots", in: snapshots) }
        for key in errors.keys.sorted() {
            let row = item("\(key) refresh failed", in: root)
            row.toolTip = errors[key]
        }
        root.addItem(.separator())
        item("Refresh", in: root, action: #selector(refresh), symbol: "arrow.clockwise").keyEquivalent = "r"
        let intervals = submenu("Refresh Interval", in: root, symbol: "clock")
        for seconds in refreshIntervals {
            let title = seconds < 60 ? "\(seconds) seconds" : seconds == 60 ? "1 minute" : "\(seconds / 60) minutes"
            let option = item(title, in: intervals, action: #selector(setRefreshInterval))
            option.tag = seconds
            option.state = seconds == refreshInterval ? .on : .off
        }
        item("Open at Login", in: root, action: #selector(toggleOpenAtLogin)).state = SMAppService.mainApp.status == .enabled ? .on : .off
        let check = item("Check for Updates…", in: root, action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)))
        check.target = updater
        check.isEnabled = updater.updater.canCheckForUpdates
        item("Quit Boat Menubar", in: root, action: #selector(quit)).keyEquivalent = "q"
    }

    private func placeholder(_ key: String) {
        item(errors[key] == nil ? "Loading \(key.lowercased())…" : "\(key) unavailable", in: root)
    }

    private func sizeText(_ bytes: Int64?) -> String {
        "Size   " + (bytes.map { ByteCountFormatter.string(fromByteCount: $0, countStyle: .file) } ?? "Unavailable")
    }

    private func loadSize(_ id: String, into menu: NSMenu) {
        guard readingSize.insert(id).inserted else { return }
        menu.item(withTag: 20)?.title = "Reading size…"
        Task {
            defer { readingSize.remove(id) }
            let tree: SnapshotTree? = try? await Boat.read(["snapshot", "tree", id], timeout: 120)
            if tree?.treeAvailable == true, let bytes = tree?.totalSizeBytes {
                sizes[id] = bytes
                UserDefaults.standard.set(sizes, forKey: "snapshotBytes")
            }
            menu.item(withTag: 20)?.title = sizeText(sizes[id])
        }
    }

    @objc private func copyValue(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? String else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
    }

    @objc private func openDesktop(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        Task {
            do {
                let desktop: Desktop = try await Boat.read(["desktop", id])
                guard let url = desktop.desktopUrl, url.scheme == "https", NSWorkspace.shared.open(url) else {
                    throw BoatError("Boat did not provide a usable desktop link.")
                }
            } catch { alert(error.localizedDescription) }
        }
    }

    @objc private func stop(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String, !stopping.contains(id) else { return }
        let prompt = NSAlert()
        prompt.messageText = "Stop \(id)?"
        prompt.informativeText = "Running processes will be interrupted."
        prompt.addButton(withTitle: "Cancel")
        prompt.addButton(withTitle: "Stop Sandbox")
        NSApp.activate(ignoringOtherApps: true)
        guard prompt.runModal() == .alertSecondButtonReturn else { return }
        stopping.insert(id)
        Task {
            defer { stopping.remove(id); refresh() }
            do { _ = try await Boat.run(["stop", id], timeout: 180) }
            catch { alert(error.localizedDescription) }
        }
    }

    private func alert(_ message: String) {
        let prompt = NSAlert()
        prompt.messageText = message
        NSApp.activate(ignoringOtherApps: true)
        prompt.runModal()
    }
    @objc private func quit() { NSApp.terminate(nil) }
}
