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
    let contentView = try source("ReFocus/App/ContentView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        contentView.contains("ReFocusTabRail(selectedTab: $selectedTab) { tab in") &&
            contentView.contains("if tab == 0 {\n                    focusViewMode = FocusViewMode.timer.rawValue\n                }") &&
            contentView.contains("resetFocusEntryToTimerIfNeeded()") &&
            contentView.contains("private func updateFocusModeForRoute(tab: String?, screen: String?, modal: String?)") &&
            contentView.contains("private func isTimerFirstFocusRoute(_ route: String?) -> Bool") &&
            contentView.contains("private func isExplicitScheduleRoute(_ route: String?) -> Bool"),
        "iOS root chrome must reset ordinary Focus entry to Timer while preserving explicit Schedule routes."
    )

    try require(
        contentView.contains("case \"focus\", \"timer\", \"duration\", \"duration-picker\", \"durationpicker\"") &&
            contentView.contains("case \"schedule\", \"schedules\", \"schedule-list\", \"schedule-manager\",") &&
            contentView.contains("focusViewMode = FocusViewMode.schedule.rawValue") &&
            contentView.contains("focusViewMode = FocusViewMode.timer.rawValue"),
        "ContentView must classify Focus/timer/start routes separately from Schedule routes."
    )

    try require(
        focusSession.contains("let tab = (notification.userInfo?[ReFocusDeepLinkKey.tab] as? String)?.lowercased()") &&
            focusSession.contains("switch modal ?? screen ?? tab") &&
            focusSession.contains("case \"focus\", \"timer\":\n            viewModeString = FocusViewMode.timer.rawValue") &&
            focusSession.contains("case \"runtime-proof-test\", \"proof-test\", \"test-focus\":\n            viewModeString = FocusViewMode.timer.rawValue") &&
            focusSession.contains("case \"active-session\", \"start-session\":\n            viewModeString = FocusViewMode.timer.rawValue") &&
            focusSession.contains("case \"schedule\", \"schedules\", \"schedule-list\", \"schedule-manager\":\n            viewModeString = FocusViewMode.schedule.rawValue"),
        "FocusSessionView must not let a persisted Schedule mode leak into Focus/timer/start deep links."
    )

    try require(
            contentView.contains("if section == .focus {\n                                focusViewMode = FocusViewMode.timer.rawValue\n                            }") &&
            contentView.contains("private func resetFocusEntryToTimerIfNeeded() {\n        if selectedSection == .focus {\n            focusViewMode = FocusViewMode.timer.rawValue\n        }\n    }") &&
            contentView.contains("\"blocking-editor\", \"block-editor\", \"mac-blocking-editor\",") &&
            macFocus.contains("let tab = (notification.userInfo?[ReFocusDeepLinkKey.tab] as? String)?.lowercased()") &&
            macFocus.contains("switch modal ?? screen ?? tab") &&
            macFocus.contains("case \"focus\", \"timer\":\n            viewModeString = ViewMode.timer.rawValue") &&
            macFocus.contains("case \"schedule\", \"schedules\", \"schedule-list\", \"schedule-manager\":\n            viewModeString = ViewMode.schedule.rawValue"),
        "macOS Focus sidebar and nested routes must mirror the iOS Timer-default behavior."
    )

    try require(
        mobbinReferences.contains("Focus Timer Default Entry") &&
            mobbinReferences.contains("https://mobbin.com/screens/c533bc4b-e477-453b-bf9d-f2ac69c000e3") &&
            mobbinReferences.contains("https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2"),
        "MOBBIN_REFERENCES.md must record the Opal/WhatsApp references for the Timer-default Focus entry."
    )

    try require(
        designQA.contains("Focus Timer Default Entry") &&
            designQA.contains("VerifyFocusTimerDefaultEntryContract.swift") &&
            developmentStatus.contains("Focus Timer Default Entry") &&
            developmentStatus.contains("VerifyFocusTimerDefaultEntryContract.swift"),
        "DESIGN_QA.md and DEVELOPMENT_STATUS.md must record the Focus Timer Default Entry slice and verifier."
    )
}

do {
    try run()
    print("Focus Timer Default Entry verified: ordinary Focus opens Timer on iOS and macOS, while explicit Schedule routes still open Schedule.")
} catch {
    let message = "Focus Timer Default Entry verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
