import Foundation

enum FocusTimerDefaultEntryContractError: Error, CustomStringConvertible {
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
        throw FocusTimerDefaultEntryContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusTimerDefaultEntryContractError.missingContract(message)
    }
}

func run() throws {
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let design = try source("DESIGN.md")

    try require(
        focusSession.contains("isTimerIdle: !isTimerActive") &&
            !focusSession.contains("isTimerIdle: viewMode == .timer && !isTimerActive") &&
            !focusSession.contains("viewMode == .schedule"),
        "Idle Start must not read a leftover Schedule view mode."
    )

    try require(
        focusSession.contains("showingScheduleList = true") &&
            !focusSession.contains("viewModeString = FocusViewMode.schedule.rawValue"),
        "Focus Schedule routes must open the list, not remount leftover Now/Schedule mode."
    )

    try require(
        macFocus.contains("isTimerIdle: !isTimerActive") &&
            macFocus.contains("showingScheduleList = true") &&
            !macFocus.contains("viewModeString = ViewMode.schedule.rawValue"),
        "Mac Schedule routes must open the list, not leftover Now/Schedule mode."
    )

    try require(
        contentView.contains("focusViewMode = FocusViewMode.timer.rawValue") &&
            !contentView.contains("focusViewMode = FocusViewMode.schedule.rawValue"),
        "Root chrome must not persist leftover Schedule as the Focus view mode."
    )

    try require(
        design.contains("No Now/Schedule toggle.") &&
            design.contains("Schedule is its own surface."),
        "DESIGN.md must keep Schedule off the Start instrument."
    )
}

do {
    try run()
    print("Focus Timer Default Entry verified: idle Start ignores leftover Schedule mode; Schedule opens its own list.")
} catch {
    let message = "Focus Timer Default Entry verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
