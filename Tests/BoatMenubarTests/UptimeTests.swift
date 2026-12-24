import XCTest
@testable import BoatMenubar

final class UptimeTests: XCTestCase {
    private struct Run { let start, end: TimeInterval; var multiplier = 2.0 }
    private let created = Date(timeIntervalSince1970: 1_000_000)
    private let length: TimeInterval = 100_000

    /// Meters `runs` (seconds after creation) the way `boat usage` does.
    private func start(_ runs: [Run], from: TimeInterval = 0, running: Bool = true) async throws -> (TimeInterval?, readings: Int) {
        var readings = 0
        let found = try await Uptime.read(earliest: created + from) { since in
            readings += 1
            let offset = since.timeIntervalSince(self.created)
            let billed = runs.reduce(0) { $0 + max(0, $1.end - max($1.start, offset)) * $1.multiplier }
            return Usage(seconds: billed.rounded(.down), billingMultiplier: 2, secondsPerDollar: 100_000, since: Uptime.text(iso: since),
                         until: Uptime.text(iso: self.created + self.length), running: running)
        }
        return (found?.start.timeIntervalSince(created), readings)
    }

    func testNeverStopped() async throws {
        let (found, readings) = try await start([Run(start: 0, end: length)])
        XCTAssertEqual(found, 0)
        XCTAssertEqual(readings, 1)
    }

    func testOneLongStop() async throws {
        let (found, _) = try await start([Run(start: 0, end: 500), Run(start: 90_000, end: length)])
        XCTAssertEqual(try XCTUnwrap(found), 90_000, accuracy: 3)
    }

    func testShortStopsAreNotCountedAsUptime() async throws {
        let (found, readings) = try await start([Run(start: 0, end: 60_000), Run(start: 60_020, end: 95_000), Run(start: 95_020, end: length)])
        XCTAssertEqual(try XCTUnwrap(found), 95_020, accuracy: 3)
        XCTAssertLessThan(readings, 25)
    }

    func testResumedOnASmallerMachine() async throws {
        let (found, _) = try await start([Run(start: 0, end: 50_000, multiplier: 4), Run(start: 70_000, end: length)])
        XCTAssertEqual(try XCTUnwrap(found), 70_000, accuracy: 3)
    }

    func testKnownStartIsConfirmedOrReplaced() async throws {
        let same = try await start([Run(start: 0, end: 500), Run(start: 90_000, end: length)], from: 90_000)
        XCTAssertEqual(same.0, 90_000)
        XCTAssertEqual(same.readings, 1)
        let resumed = try await start([Run(start: 90_000, end: 95_000), Run(start: 99_000, end: length)], from: 90_000)
        XCTAssertEqual(try XCTUnwrap(resumed.0), 99_000, accuracy: 3)
    }

    func testPausedMeterHasNoUptime() async throws {
        let (found, _) = try await start([Run(start: 0, end: length)], running: false)
        XCTAssertNil(found)
    }

    func testText() {
        let uptime = Uptime(start: created, dollarsPerHour: 0.072)
        XCTAssertEqual([20, 2_520, 4_860, 190_800].map { uptime.text(now: created + $0) }, ["<1m", "42m", "1h 21m", "2d 5h"])
        XCTAssertEqual([20, 4_280, 190_800].map { uptime.cost(now: created + $0) }.map { $0.filter { "<.0123456789".contains($0) } }, ["<0.01", "0.09", "3.82"])
    }

    func testCostUsesTheMachineRate() async throws {
        let found = try await Uptime.read(earliest: created) { since in
            Usage(seconds: 200_000, billingMultiplier: 2, secondsPerDollar: 100_000, since: Uptime.text(iso: since),
                  until: Uptime.text(iso: self.created + self.length), running: true)
        }
        XCTAssertEqual(try XCTUnwrap(found).dollarsPerHour, 0.072, accuracy: 0.000_001)
    }
}
