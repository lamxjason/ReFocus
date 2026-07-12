import Foundation

enum ProtectionSupportScheduleHistoryContractError: Error, CustomStringConvertible {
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
        throw ProtectionSupportScheduleHistoryContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionSupportScheduleHistoryContractError.missingContract(message)
    }
}

func run() throws {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        scheduleManager.contains("struct ScheduleProofTestReceipt: Identifiable, Equatable, Codable") &&
            scheduleManager.contains("@Published private(set) var scheduleProofTestReceipts: [ScheduleProofTestReceipt] = []") &&
            scheduleManager.contains("scheduleProofTestReceipts = Array(([receipt] + scheduleProofTestReceipts).prefix(scheduleProofHistoryLimit))"),
        "ScheduleManager must persist bounded schedule proof-test receipts before Settings can export support history."
    )

    try require(
        settings.contains("@StateObject private var scheduleManager = ScheduleManager.shared") &&
            settings.contains("\"Schedule proof history: \\(supportReportScheduleProofHistory)\"") &&
            settings.contains("private var supportReportScheduleProofHistory: String") &&
            settings.contains("scheduleManager.scheduleProofTestReceipts.prefix(3)") &&
            settings.contains("receipt.scheduleName.isEmpty ? \"Untitled schedule\" : receipt.scheduleName") &&
            settings.contains("receipt.status") &&
            settings.contains("receipt.duration.rounded(.toNearestOrAwayFromZero)") &&
            settings.contains("receipt.localTargetCount") &&
            settings.contains("receipt.websiteTargetCount") &&
            settings.contains("supportReportDate(receipt.startedAt)") &&
            settings.contains("supportReportDate(receipt.endedAt)") &&
            settings.contains(".joined(separator: \" | \")"),
        "Protection support report must include bounded schedule proof history with status, target counts, duration, and proof window."
    )

    try require(
        !settings.contains("supportReportScheduleProofHistory: String {\n        let receipts = scheduleManager.scheduleProofTestReceipts.prefix(3)\n        guard !receipts.isEmpty else {\n            return \"none\"\n        }\n\n        return receipts\n            .map { receipt in\n                \"\\(receipt.scheduleID)") &&
            !settings.contains("supportReportScheduleProofHistory: String {\n        let receipts = scheduleManager.scheduleProofTestReceipts.prefix(3)\n        guard !receipts.isEmpty else {\n            return \"none\"\n        }\n\n        return receipts\n            .map { receipt in\n                \"\\(receipt.id)"),
        "Support schedule history must not leak internal schedule or receipt UUIDs through the default support report."
    )

    try require(
        mobbinReferences.contains("Protection Support Schedule History") &&
            mobbinReferences.contains("schedule proof history") &&
            mobbinReferences.contains("Height") &&
            mobbinReferences.contains("Tines") &&
            mobbinReferences.contains("Craft"),
        "MOBBIN_REFERENCES.md must record the Mobbin-backed support schedule-history rationale."
    )

    try require(
        designQA.contains("Protection Support Schedule History") &&
            designQA.contains("Schedule proof history") &&
            designQA.contains("VerifyProtectionSupportScheduleHistoryContract.swift"),
        "DESIGN_QA.md must record design QA and verifier coverage for support schedule proof history."
    )

    try require(
        developmentStatus.contains("Protection Support Schedule History") &&
            developmentStatus.contains("VerifyProtectionSupportScheduleHistoryContract.swift"),
        "DEVELOPMENT_STATUS.md must record the Protection Support Schedule History implementation and verifier."
    )

    print("Protection Support Schedule History verified: support exports include bounded schedule proof-test evidence without internal receipt identifiers.")
}

do {
    try run()
} catch {
    let message = "Protection Support Schedule History verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
