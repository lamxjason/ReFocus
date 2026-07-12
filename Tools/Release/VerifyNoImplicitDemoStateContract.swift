import Foundation

enum NoImplicitDemoStateError: Error, CustomStringConvertible {
    case missingFile(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .violation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw NoImplicitDemoStateError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw NoImplicitDemoStateError.violation(message)
    }
}

let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")

try require(
    !scheduleManager.contains("addTestSchedules("),
    "ScheduleManager must not implicitly seed test schedules into the shared app state."
)

try require(
    !scheduleManager.contains("Add test schedules if none exist") &&
        !scheduleManager.contains("demonstrating the circular clock"),
    "ScheduleManager should not carry demo/test schedule fixture comments in production app source."
)

try require(
    scheduleManager.contains("static var preview: ScheduleManager"),
    "SwiftUI preview fixtures should remain explicit and isolated from runtime initialization."
)

print("No implicit demo state verified: clean installs no longer receive hidden test schedules, and preview fixtures stay explicit.")
