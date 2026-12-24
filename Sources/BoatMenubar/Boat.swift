import Foundation

struct BoatError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

struct Limit: Decodable {
    let used: Int
    let limit: Int?
}

struct Account: Decodable {
    struct Starts: Decodable { let day, hour, minute: Limit; let unlimited: Bool? }
    let starts: Starts
    let creditBalanceSeconds: Double
    let creditSecondsPerDollar: Double

    var sandboxBalanceDollars: Double? {
        guard creditSecondsPerDollar > 0 else { return nil }
        let balance = creditBalanceSeconds / creditSecondsPerDollar
        return balance.isFinite ? balance : nil
    }
    let activeSandboxes: Int
    let maxActiveSandboxes: Int?
    let last24hUsageSeconds: Double?
}

struct Sandbox: Decodable {
    let id: String
    let name, subdomain, type, createdAt: String?
    let vcpu, memoryGB: Double?
    let desktopAvailable: Bool?

    /// Machine size, from whichever fields Boat returned.
    var size: String? {
        let parts = [type, vcpu.map { "\($0.formatted()) vCPU" }, memoryGB.map { "\($0.formatted()) GB" }].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
struct Fleet: Decodable { let sandboxes: [Sandbox] }
struct Snapshot: Decodable {
    let name, status: String
    let snapshotId, type: String?
    let sizeBytes: Int64?
}
struct Inventory: Decodable {
    struct Allowance: Decodable { let used, included: Int }
    let snapshots: [Snapshot]
    let allowance: Allowance?
    enum CodingKeys: String, CodingKey {
        case snapshots = "named"
        case allowance = "savedAllowance"
    }
}
struct SnapshotTree: Decodable {
    let totalSizeBytes: Int64?
    let treeAvailable: Bool?
}
struct Desktop: Decodable { let desktopUrl: URL? }

// The CLI owns login, billing scope, and sandbox lifecycle. Never send shell
// commands, terminal input, or captured CLI output to the menu or a log.
enum Boat {
    static func run(_ args: [String], timeout: TimeInterval = 30) async throws -> Data {
        try await Task.detached(priority: .utility) {
            let env = ProcessInfo.processInfo.environment
            let home = FileManager.default.homeDirectoryForCurrentUser.path
            let paths = ["\(home)/.local/bin", "/opt/homebrew/bin", "/usr/local/bin"]
                + (env["PATH"] ?? "").components(separatedBy: ":").filter { $0.hasPrefix("/") }
            guard let file = paths.map({ $0 + "/boat" }).first(where: FileManager.default.isExecutableFile) else {
                throw BoatError("Install the Boat CLI to connect your account.")
            }

            let process = Process()
            let output = Pipe()
            process.executableURL = URL(fileURLWithPath: file)
            process.arguments = ["--no-update", "--json"] + args
            process.standardInput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            process.standardOutput = output
            try process.run()
            let deadline = DispatchWorkItem { if process.isRunning { process.terminate() } }
            DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: deadline)
            defer { deadline.cancel() }
            let data = output.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else {
                throw BoatError("Boat \(args.first ?? "") failed. Check your connection and boat login.")
            }
            return data
        }.value
    }

    static func read<T: Decodable>(_ args: [String], timeout: TimeInterval = 30) async throws -> T {
        try JSONDecoder().decode(T.self, from: await run(args, timeout: timeout))
    }

}
