import Foundation

enum SmartSchedulingCalmLanguageContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingContract(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SmartSchedulingCalmLanguageContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SmartSchedulingCalmLanguageContractError.missingContract(message)
    }
}

do {
    let viewURL = root.appendingPathComponent("ReFocus/Features/Timer/SmartSchedulingView.swift")
    let managerURL = root.appendingPathComponent("ReFocus/Core/Managers/SmartSchedulingManager.swift")
    let scheduleList = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let content = try source("ReFocus/App/ContentView.swift")

    try require(
        !FileManager.default.fileExists(atPath: viewURL.path) &&
            !FileManager.default.fileExists(atPath: managerURL.path),
        "Suggested times source must stay deleted."
    )

    try require(
        !scheduleList.contains("SmartSchedulingView") &&
            !scheduleList.contains("SmartSchedulingManager") &&
            !scheduleList.contains("Suggested times"),
        "Schedule list must not remount Suggested times."
    )

    try require(
        content.contains("\"smart-scheduling\"") &&
            content.contains("\"schedules\""),
        "A leftover smart-scheduling route must still land on the schedule pick list, not a deleted sheet."
    )

    print("Smart Scheduling verified: Suggested times is gone; leftover routes open Schedule.")
} catch {
    let message = "Smart Scheduling calm language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
