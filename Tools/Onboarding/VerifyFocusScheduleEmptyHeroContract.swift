import Foundation

enum FocusScheduleEmptyHeroContractError: Error, CustomStringConvertible {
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
        throw FocusScheduleEmptyHeroContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusScheduleEmptyHeroContractError.missingContract(message)
    }
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw FocusScheduleEmptyHeroContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw FocusScheduleEmptyHeroContractError.missingContract("Missing section end: \(end)")
    }

    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

func run() throws {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let scheduleHero = try section(focus, from: "private var scheduleSetupHeroCard: some View", to: "private var focusHeroSurface")
    let scheduleBelowRing = try section(focus, from: "private var scheduleBelowRingContent: some View", to: "    // MARK: - Schedule Blocking Preview")
    let screenshotPath = "scratch/qa/schedule-empty-hero-20260617/ios-focus-schedule-empty.png"

    try require(
        focus.contains("if shouldShowEmptyScheduleSetup {\n            scheduleSetupHeroCard\n        } else if isSoftSetupState") &&
            focus.contains("private var shouldShowEmptyScheduleSetup: Bool") &&
            focus.contains("viewMode == .schedule && !isTimerActive && !scheduleManager.isScheduleActive && scheduleManager.schedules.isEmpty"),
        "Focus must route empty Schedule mode into a dedicated setup hero before falling back to timer setup or session heroes."
    )

    try require(
        scheduleHero.contains("Text(\"Run blocks automatically\")") &&
            scheduleHero.contains("Text(\"No schedule yet.\")") &&
            scheduleHero.contains("Text(\"Pick days, time, and blocks.\")") &&
            scheduleHero.contains("Text(\"ReFocus starts it for you.\")") &&
            scheduleHero.contains("Text(\"Create Schedule\")") &&
            scheduleHero.contains("showingScheduleList = true") &&
            scheduleHero.contains("ReFocusHeroObject(size: 82, isActive: false)") &&
            !scheduleHero.contains("Text(remainingTimeString)") &&
            !scheduleHero.contains("actionButton") &&
            !scheduleHero.contains("Text(focusHeroLine)"),
        "The empty Schedule hero must explain schedule setup and open Create Schedule directly instead of showing timer duration, Ready copy, or the generic Start Focus action."
    )

    try require(
        scheduleBelowRing.contains("if scheduleManager.schedules.isEmpty {\n                EmptyView()") &&
            scheduleBelowRing.contains("scheduleSelector") &&
            scheduleBelowRing.contains("scheduleBlockingPreview") &&
            scheduleBelowRing.contains("scheduleActionButtons"),
        "Empty Schedule mode must not duplicate a second Create Schedule row below the hero; existing schedules still need selector, blocks, and actions."
    )

    try require(
        mobbinReferences.contains("Focus Schedule Empty Hero") &&
            mobbinReferences.contains("https://mobbin.com/screens/7bb03847-6fae-4393-bedb-bf4bae02d640") &&
            mobbinReferences.contains("https://mobbin.com/screens/c079f90f-06a5-496d-a5ee-83d2d2679b81") &&
            mobbinReferences.contains("https://mobbin.com/screens/bfae038b-9ea6-4d0e-8c2a-c68c2b5c3d71") &&
            mobbinReferences.contains("schedule state first"),
        "Mobbin references must record the Opal schedule/setup references used for the empty Schedule hero."
    )

    try require(
        designQA.contains("Focus Schedule Empty Hero") &&
            designQA.contains(screenshotPath) &&
            designQA.contains("VerifyFocusScheduleEmptyHeroContract.swift") &&
            designQA.contains("no 25-minute timer"),
        "Design QA must record the schedule-empty hero screenshot, verifier, and timer-mismatch decision."
    )

    try require(
        developmentStatus.contains("Focus Schedule Empty Hero") &&
            developmentStatus.contains("Run blocks automatically") &&
            developmentStatus.contains(screenshotPath) &&
            developmentStatus.contains("VerifyFocusScheduleEmptyHeroContract.swift"),
        "Development status must record the Focus Schedule Empty Hero slice and its verifier."
    )

    try require(
        FileManager.default.fileExists(atPath: root.appendingPathComponent(screenshotPath).path),
        "Final iOS Focus schedule-empty screenshot must exist at \(screenshotPath)."
    )

    print("Focus schedule empty hero verified: Schedule mode opens as schedule setup, not a timer-shaped ready state.")
}

do {
    try run()
} catch {
    let message = "Focus schedule empty hero verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
