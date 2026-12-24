import AppKit

/// A meter row (label, bar and count) drawn as a menu item title. AppKit
/// decides where titles start, and shifts them when any item has a checkmark,
/// so a title lines up with the other items where a custom view cannot. It is
/// one image because AppKit dims the text, but not the images, of an item
/// that cannot be clicked.
enum Meter {
    private static let size = NSSize(width: 300, height: 17)
    private static let bar = NSRect(x: 128, y: 6.5, width: 62, height: 4)

    static func title(_ title: String, used: Int, limit: Int?) -> NSAttributedString {
        let row = NSTextAttachment()
        row.image = NSImage(size: size, flipped: false) { _ in
            let label = NSAttributedString(string: title, attributes: [
                .font: NSFont.menuFont(ofSize: 12), .foregroundColor: NSColor.labelColor
            ])
            label.draw(at: NSPoint(x: 0, y: (size.height - label.size().height) / 2))
            let count = NSAttributedString(string: "\(used) / \(limit.map(String.init) ?? "∞")", attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular), .foregroundColor: NSColor.labelColor
            ])
            count.draw(at: NSPoint(x: size.width - count.size().width, y: (size.height - count.size().height) / 2))
            drawBar(used: used, limit: limit)
            return true
        }
        row.bounds = NSRect(origin: NSPoint(x: 0, y: -4), size: size)
        return NSAttributedString(attachment: row)
    }

    private static func drawBar(used: Int, limit: Int?) {
        NSColor.secondaryLabelColor.withAlphaComponent(0.25).setFill()
        NSBezierPath(roundedRect: bar, xRadius: 2, yRadius: 2).fill()
        guard let limit, limit > 0 else { return }
        let ratio = min(1, max(0, CGFloat(used) / CGFloat(limit)))
        var fill = bar
        fill.size.width *= ratio
        (ratio >= 1 ? NSColor.systemOrange : .systemBlue).setFill()
        NSBezierPath(roundedRect: fill, xRadius: min(2, fill.width / 2), yRadius: 2).fill()
    }
}
