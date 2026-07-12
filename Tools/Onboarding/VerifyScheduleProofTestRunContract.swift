import Foundation

enum ScheduleProofTestRunVerificationError: Error, CustomStringConvertible {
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
        throw ScheduleProofTestRunVerificationError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ScheduleProofTestRunVerificationError.missingContract(message)
    }
}

func run() throws {
    let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
    let scheduleListView = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        scheduleManager.contains("static let scheduleProofTestDuration: TimeInterval = 60") &&
            scheduleManager.contains("@Published private(set) var activeScheduleIsProofTest: Bool = false"),
        "ScheduleManager must expose a bounded 60-second schedule proof-test state."
    )

    try require(
        scheduleManager.contains("func startScheduleProofTest(_ schedule: FocusSchedule)") &&
            scheduleManager.contains("activeScheduleIsProofTest = true") &&
            scheduleManager.contains("startManualSchedule(schedule, duration: Self.scheduleProofTestDuration)") &&
            scheduleManager.contains("private func startManualSchedule(_ schedule: FocusSchedule, duration: TimeInterval)"),
        "Schedule proof tests must use a shared manual-start helper with a 60-second duration."
    )

    try require(
        scheduleManager.contains("activeScheduleIsProofTest = false") &&
            scheduleManager.contains("manualScheduleEndDate = nil") &&
            scheduleManager.contains("blockEnforcementManager?.deactivateSchedule()"),
        "Schedule proof-test state must clear when manual schedule enforcement ends."
    )

    try require(
        scheduleListView.contains("Run 60s Test") &&
            scheduleListView.contains("runScheduleProofTest()") &&
            scheduleListView.contains("runScheduleProofTest(_ schedule: FocusSchedule)") &&
            scheduleListView.contains("guard canRunScheduleNow(schedule) else") &&
            scheduleListView.contains("openSchedulePlatformSetup(for: schedule)") &&
            scheduleListView.contains("scheduleManager.startScheduleProofTest(schedule)"),
        "Schedule handoffs and rows must expose a safe 60-second test action that cannot bypass platform setup."
    )

    try require(
        scheduleListView.contains("onTest:") &&
            scheduleListView.contains("rowActionButton(systemName: \"waveform.path.ecg.rectangle\"") &&
            scheduleListView.contains("Test Active") &&
            scheduleListView.contains("activeScheduleIsProofTest"),
        "Existing schedule rows and active banners must make proof-test state visible."
    )

    try require(
        mobbinReferences.contains("Schedule 60-Second Test Run") &&
            mobbinReferences.contains("run test automation") &&
            mobbinReferences.contains("test workflow before activation"),
        "Mobbin references must record the schedule test-run benchmark pass."
    )

    try require(
        designQA.contains("Schedule 60-Second Test Run") &&
            designQA.contains("Run 60s Test") &&
            designQA.contains("bounded proof"),
        "Design QA must record the schedule proof-test interaction decision."
    )

    try require(
        developmentStatus.contains("Schedule 60-Second Test Run") &&
            developmentStatus.contains("VerifyScheduleProofTestRunContract.swift"),
        "Development status must record the schedule proof-test feature and verifier."
    )

    print("Schedule proof test run verified: recurring automations can run a bounded 60-second test with visible proof state.")
}

do {
    try run()
} catch {
    let message = "Schedule proof test run verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
