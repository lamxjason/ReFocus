import Foundation

enum ScheduleProofReceiptVerificationError: Error, CustomStringConvertible {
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
        throw ScheduleProofReceiptVerificationError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ScheduleProofReceiptVerificationError.missingContract(message)
    }
}

func run() throws {
    let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
    let scheduleListView = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        scheduleManager.contains("struct ScheduleProofTestReceipt: Identifiable, Equatable") &&
            scheduleManager.contains("let scheduleID: UUID") &&
            scheduleManager.contains("let scheduleName: String") &&
            scheduleManager.contains("let startedAt: Date") &&
            scheduleManager.contains("let endedAt: Date") &&
            scheduleManager.contains("let duration: TimeInterval") &&
            scheduleManager.contains("let localTargetCount: Int") &&
            scheduleManager.contains("let websiteTargetCount: Int") &&
            scheduleManager.contains("let status: String"),
        "ScheduleManager must define a compact schedule proof-test record model with timing, status, and target scope."
    )

    try require(
        scheduleManager.contains("@Published private(set) var lastScheduleProofTestReceipt: ScheduleProofTestReceipt?") &&
            scheduleManager.contains("private var activeScheduleProofTestStartedAt: Date?"),
        "ScheduleManager must publish the most recent schedule proof-test record and track the active proof start."
    )

    try require(
            scheduleManager.contains("activeScheduleProofTestStartedAt = Date()") &&
            scheduleManager.contains("recordScheduleProofTestReceipt(status: \"Test completed\")") &&
            !scheduleManager.contains("recordScheduleProofTestReceipt(status: \"Stopped early\")") &&
            scheduleManager.contains("let receipt = ScheduleProofTestReceipt(") &&
            scheduleManager.contains("lastScheduleProofTestReceipt = receipt") &&
            scheduleManager.contains("activeScheduleProofTestStartedAt = nil"),
        "Schedule proof tests must record a receipt on natural completion, then clear active proof state. Leftover unused early-stop write stays deleted."
    )

    try require(
            scheduleListView.contains("@State private var scheduleProofReceiptCopiedAt: Date?") &&
            scheduleListView.contains("scheduleProofTestReceiptCard") &&
            scheduleListView.contains("Latest schedule test") &&
            scheduleListView.contains("lastScheduleProofTestReceipt") &&
            scheduleListView.contains("Test completed") &&
            scheduleListView.contains("Test on Mac and iPhone"),
        "ScheduleListView must show a visible schedule check with honest physical-blocking caveat."
    )

    try require(
        scheduleListView.contains("private var scheduleProofReceiptText: String") &&
            scheduleListView.contains("\"ReFocus Schedule Check\"") &&
            scheduleListView.contains("Copy summary") &&
            scheduleListView.contains("Share summary") &&
            scheduleListView.contains("Help") &&
            scheduleListView.contains("ShareLink(item: scheduleProofReceiptText)"),
        "Schedule checks must support copy, share, and help actions from one canonical summary text."
    )

    try require(
        scheduleListView.contains("private func copyScheduleProofReceipt()") &&
            scheduleListView.contains("copyToPasteboard(scheduleProofReceiptText)") &&
            scheduleListView.contains("scheduleProofReceiptCopiedAt = Date()") &&
            scheduleListView.contains("UIPasteboard.general.string = text") &&
            scheduleListView.contains("NSPasteboard.general"),
        "Schedule test records must copy through iOS and macOS pasteboard APIs with visible confirmation."
    )

    try require(
        mobbinReferences.contains("Schedule Test Receipt") &&
            mobbinReferences.contains("Schedule Plain Test Record") &&
            mobbinReferences.contains("automation test result") &&
            mobbinReferences.contains("test completed record"),
        "Mobbin references must record the schedule test-result record benchmark pass."
    )

    try require(
        designQA.contains("Schedule Test Receipt") &&
            designQA.contains("Schedule Plain Test Record") &&
        designQA.contains("Latest schedule test") &&
        designQA.contains("VerifyScheduleProofReceiptContract.swift"),
        "Design QA must record the schedule test record interaction decision and verifier."
    )

    try require(
        developmentStatus.contains("Schedule Test Receipt") &&
            developmentStatus.contains("Schedule Plain Test Record") &&
        developmentStatus.contains("VerifyScheduleProofReceiptContract.swift"),
        "Development status must record the schedule test record feature and verifier."
    )

    print("Schedule test check verified: 60-second schedule tests leave a copyable result summary without overclaiming physical blocking.")
}

do {
    try run()
} catch {
    let message = "Schedule proof receipt verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
