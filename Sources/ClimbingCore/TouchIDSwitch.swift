import Foundation

/// Switches unlocking with Touch ID, for the whole Mac, with Apple's `bioutil`.
///
/// Apps can still ask for Touch ID, and no setting changes that: the timeouts only affect unlocking too, and
/// `-f 0`, which switches off all of Touch ID, makes macOS delete everyone's fingerprints. Never use it.
///
/// Reading needs no special rights. Writing needs root, so it goes through `sudo -n`, and install.sh adds a
/// rule that allows exactly the two commands `set(on:)` runs.
public struct TouchIDSwitch: TouchIDControlling {
    public init() {}

    public func isOn() throws -> Bool {
        let output = try run("/usr/bin/bioutil", "-r", "-s")
        guard let isOn = Self.isOn(in: output) else {
            throw TouchIDSwitchError("Unexpected answer from bioutil: \(output)")
        }
        return isOn
    }

    public func set(on: Bool) throws {
        try run("/usr/bin/sudo", "-n", "/usr/bin/bioutil", "-w", "-s", "-u", on ? "1" : "0")
        guard try isOn() == on else {
            throw TouchIDSwitchError("macOS kept Touch ID \(on ? "off" : "on")")
        }
    }

    /// How many fingerprints the current user has enrolled.
    public func fingerprintCount() throws -> Int {
        let output = try run("/usr/bin/bioutil", "-c")
        guard let count = Self.fingerprintCount(in: output) else {
            throw TouchIDSwitchError("Unexpected answer from bioutil: \(output)")
        }
        return count
    }

    // Apple's names for these differ between versions of macOS ("Touch ID", "Biometrics"), so only the rest has to match.
    static func isOn(in output: String) -> Bool? {
        output.firstMatch(of: /for unlock:\s*([01])/).map { $0.1 == "1" }
    }

    static func fingerprintCount(in output: String) -> Int? {
        output.firstMatch(of: /User \d+:\s*(\d+)/).flatMap { Int($0.1) }
    }

    @discardableResult
    private func run(_ path: String, _ arguments: String...) throws -> String {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(filePath: path)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw TouchIDSwitchError(output) }
        return output
    }
}

public struct TouchIDSwitchError: LocalizedError {
    public let errorDescription: String?

    public init(_ description: String) {
        errorDescription = description
    }
}
