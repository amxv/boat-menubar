import Foundation

/// One reading of `boat usage`. `seconds` already includes the size
/// multiplier: a `large` machine that ran ten minutes reads 1200.
struct Usage: Decodable {
    let seconds, billingMultiplier, secondsPerDollar: Double
    let since, until: String
    let running: Bool
}

/// Boat has no "running since" field. `createdAt` ignores stops, and `stop`
/// only records requested stops, not auto-stops. The usage meter does pause
/// for every stop, so the current run is the longest window ending now with
/// no pause in it.
struct Uptime {
    let start: Date
    /// List price of this machine size.
    let dollarsPerHour: Double

    /// List price of the run so far, the same figure `boat usage --since`
    /// gives for it. Plan credits may cover it.
    func cost(now: Date = Date()) -> String {
        let dollars = max(0, now.timeIntervalSince(start)) / 3600 * dollarsPerHour
        return dollars < 0.01 ? "<" + 0.01.formatted(.currency(code: "USD")) : dollars.formatted(.currency(code: "USD"))
    }

    /// Readings round to whole seconds, and a real stop and resume takes longer.
    private static let tolerance: TimeInterval = 3

    /// The current run, or nil when the meter is paused or the
    /// search does not settle. `earliest` is the creation time or the last
    /// known start, so a sandbox that kept running costs one reading.
    static func read(earliest: Date, usage: (Date) async throws -> Usage) async throws -> Uptime? {
        var low = earliest
        var high: Date?
        var probe = earliest
        for _ in 0..<32 {
            let reading = try await usage(probe)
            guard reading.running, reading.billingMultiplier > 0, reading.secondsPerDollar > 0,
                  let since = date(reading.since), let until = date(reading.until) else { return nil }
            let ran = reading.seconds / reading.billingMultiplier
            func run(from start: Date) -> Uptime {
                Uptime(start: start, dollarsPerHour: 3600 * reading.billingMultiplier / reading.secondsPerDollar)
            }
            if abs(until.timeIntervalSince(since) - ran) <= tolerance {
                high = probe
                if probe == low { return run(from: probe) }
            } else {
                // The run cannot be longer than all time metered in the window.
                low = max(probe, until.addingTimeInterval(-ran))
                // One long pause: the metered time alone gives the start.
                if high == nil, low.timeIntervalSince(probe) > until.timeIntervalSince(low) {
                    probe = low
                    continue
                }
            }
            let end = high ?? until
            if end.timeIntervalSince(low) <= tolerance { return run(from: end) }
            probe = low.addingTimeInterval(end.timeIntervalSince(low) / 2)
        }
        return nil
    }

    private static let iso = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    static func date(_ text: String) -> Date? { try? Date(text, strategy: iso) }
    static func text(iso date: Date) -> String { date.formatted(iso) }

    func text(now: Date = Date()) -> String {
        let minutes = max(0, Int(now.timeIntervalSince(start) / 60))
        let (days, hours) = (minutes / 1440, minutes / 60 % 24)
        if days > 0 { return "\(days)d \(hours)h" }
        if hours > 0 { return "\(hours)h \(minutes % 60)m" }
        return minutes > 0 ? "\(minutes)m" : "<1m"
    }
}
