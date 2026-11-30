import AppKit

final class Meter: NSView {
    init(_ title: String, used: Int, limit: Int?) {
        super.init(frame: NSRect(x: 0, y: 0, width: 304, height: 23))
        let label = NSTextField(labelWithString: title)
        label.font = .menuFont(ofSize: 12)
        label.frame = NSRect(x: 16, y: 3, width: 124, height: 17)
        addSubview(label)
        let maximum = limit.map(String.init) ?? "∞"
        let count = NSTextField(labelWithString: "\(used) / \(maximum)")
        count.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        count.alignment = .right
        count.frame = NSRect(x: 204, y: 3, width: 84, height: 16)
        addSubview(count)
        let track = NSView(frame: NSRect(x: 140, y: 10, width: 62, height: 4))
        track.wantsLayer = true
        track.layer?.cornerRadius = 2
        track.layer?.backgroundColor = NSColor.secondaryLabelColor.withAlphaComponent(0.25).cgColor
        addSubview(track)
        if let limit, limit > 0 {
            let ratio = min(1, max(0, CGFloat(used) / CGFloat(limit)))
            let fill = NSView(frame: NSRect(x: 0, y: 0, width: ratio * 62, height: 4))
            fill.wantsLayer = true
            fill.layer?.cornerRadius = 2
            fill.layer?.backgroundColor = (ratio >= 1 ? NSColor.systemOrange : .systemBlue).cgColor
            track.addSubview(fill)
        }
        setAccessibilityElement(true)
        setAccessibilityLabel("\(title), \(used) of \(maximum)")
    }

    required init?(coder: NSCoder) { nil }
}
