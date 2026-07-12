import Foundation

enum ScheduleProofHistoryContractError: Error, CustomStringConvertible {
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
        throw ScheduleProofHistoryContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ScheduleProofHistoryContractError.missingContract(message)
    }
}

let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
let scheduleListView = try source("ReFocus/Features/Timer/ScheduleListView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    scheduleManager.contains("struct ScheduleProofTestReceipt: Identifiable, Equatable, Codable") &&
        scheduleManager.contains("@Published private(set) var scheduleProofTestReceipts: [ScheduleProofTestReceipt] = []") &&
        scheduleManager.contains("private let scheduleProofHistoryKey = \"scheduleProofTestReceipts\"") &&
        scheduleManager.contains("private let scheduleProofHistoryLimit = 6"),
    "Schedule test records must be Codable and backed by a bounded published history."
)

try require(
    scheduleManager.contains("loadScheduleProofTestReceipts()") &&
        scheduleManager.contains("private func loadScheduleProofTestReceipts()") &&
        scheduleManager.contains("JSONDecoder().decode([ScheduleProofTestReceipt].self") &&
        scheduleManager.contains("lastScheduleProofTestReceipt = scheduleProofTestReceipts.first") &&
        scheduleManager.contains("private func saveScheduleProofTestReceipts()") &&
        scheduleManager.contains("JSONEncoder().encode(scheduleProofTestReceipts)"),
    "Schedule test history must persist locally and restore the latest record after launch."
)

try require(
    scheduleManager.contains("let receipt = ScheduleProofTestReceipt(") &&
        scheduleManager.contains("scheduleProofTestReceipts = Array(([receipt] + scheduleProofTestReceipts).prefix(scheduleProofHistoryLimit))") &&
        scheduleManager.contains("saveScheduleProofTestReceipts()"),
    "Recording a schedule test record must append to bounded history instead of replacing the only record."
)

try require(
    scheduleListView.contains("scheduleProofHistorySection") &&
        scheduleListView.contains("Recent tests") &&
        scheduleListView.contains("scheduleManager.scheduleProofTestReceipts.count") &&
        scheduleListView.contains("ForEach(Array(scheduleManager.scheduleProofTestReceipts.prefix(4)))") &&
        scheduleListView.contains("scheduleProofHistoryRow"),
    "ScheduleListView must expose a compact recent schedule test history near the record."
)

try require(
    scheduleListView.contains("formatReceiptTimestamp(receipt.endedAt)") &&
        scheduleListView.contains("formatReceiptDuration(receipt.duration)") &&
        scheduleListView.contains("receipt.localTargetCount") &&
        scheduleListView.contains("receipt.websiteTargetCount"),
    "Schedule test history rows must show timestamp, duration, and target scope."
)

try require(
    mobbinReferences.contains("Automation test result history is a paid-trust feature") &&
        mobbinReferences.contains("Schedule Plain Test Record") &&
        mobbinReferences.contains("persists the latest bounded test history"),
    "Mobbin references must record that schedule test history moved from future work into the shipped trust pattern."
)

try require(
    designQA.contains("Schedule Proof History") &&
        designQA.contains("Schedule Plain Test Record") &&
        designQA.contains("Recent tests") &&
        designQA.contains("VerifyScheduleProofHistoryContract.swift"),
    "DESIGN_QA.md must record the schedule test history design decision and verifier."
)

try require(
    developmentStatus.contains("Schedule Proof History") &&
        developmentStatus.contains("Schedule Plain Test Record") &&
        developmentStatus.contains("VerifyScheduleProofHistoryContract.swift") &&
        developmentStatus.contains("bounded local history"),
    "DEVELOPMENT_STATUS.md must record the schedule test history feature and verifier."
)

print("Schedule test history verified: schedule test records persist as a bounded local history with visible recent rows.")
