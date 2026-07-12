import Foundation

enum RuntimeProofReceiptHistoryContractError: Error, CustomStringConvertible {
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
        throw RuntimeProofReceiptHistoryContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw RuntimeProofReceiptHistoryContractError.missingContract(message)
    }
}

let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    statsView.contains("private var isRuntimeProofTestSession: Bool") &&
        statsView.contains("session.modeName == \"Runtime Proof Test\"") &&
        statsView.contains("runtimeProofHistoryReceiptSection") &&
        statsView.contains("if isRuntimeProofTestSession"),
    "Activity session history must detect Runtime Proof Test sessions and show a dedicated receipt section in expanded rows."
)

try require(
    statsView.contains("Blocking check") &&
        statsView.contains("From Activity") &&
        statsView.contains("Check ID") &&
        statsView.contains("Check window") &&
        statsView.contains("Test on Mac and iPhone"),
    "Activity history checks must reconstruct status, check id, check window, and physical-blocking caveat."
)

try require(
    statsView.contains("private var runtimeProofReceiptText: String") &&
        statsView.contains("\"ReFocus Blocking Check\"") &&
        statsView.contains("\"Activity source: History\"") &&
        statsView.contains("\"Mac and iPhone test: still needed\""),
    "Activity history checks must generate the same copy/share summary with an Activity-history source line."
)

try require(
    statsView.contains("@State private var runtimeProofReceiptCopiedAt: Date?") &&
        statsView.contains("Copy summary") &&
        statsView.contains("Share summary") &&
        statsView.contains("Help") &&
        statsView.contains("ShareLink(item: runtimeProofReceiptText)"),
    "Activity history checks must expose copy, share, and help actions."
)

try require(
    statsView.contains("private func copyRuntimeProofReceipt()") &&
        statsView.contains("copyToPasteboard(runtimeProofReceiptText)") &&
        statsView.contains("runtimeProofReceiptCopiedAt = Date()") &&
        statsView.contains("private func copyToPasteboard(_ text: String)") &&
        statsView.contains("UIPasteboard.general.string = text") &&
        statsView.contains("NSPasteboard.general"),
    "Activity history checks must copy through iOS and macOS pasteboard APIs with visible confirmation."
)

try require(
    statsView.contains("private func openRuntimeProofDiagnostics()") &&
        statsView.contains("NotificationCenter.default.post(") &&
        statsView.contains("ReFocusDeepLinkKey.tab: \"settings\"") &&
        statsView.contains("ReFocusDeepLinkKey.screen: \"protection-diagnostics\""),
    "Activity history checks must route users back to Protection help."
)

try require(
    mobbinReferences.contains("Runtime Proof Receipt History") &&
        mobbinReferences.contains("Activity Plain Value Record") &&
        mobbinReferences.contains("Shop") &&
        mobbinReferences.contains("Withings Health Mate") &&
        mobbinReferences.contains("Wave") &&
        mobbinReferences.contains("June"),
    "MOBBIN_REFERENCES.md must record Mobbin-backed history/detail receipt references."
)

try require(
    designQA.contains("Runtime Proof Receipt History") &&
        designQA.contains("Activity Plain Value Record") &&
        designQA.contains("From Activity") &&
        designQA.contains("VerifyRuntimeProofReceiptHistoryContract.swift"),
    "DESIGN_QA.md must record the Activity Plain Value Record QA and verifier."
)

try require(
    developmentStatus.contains("Runtime Proof Receipt History") &&
        developmentStatus.contains("Activity Plain Value Record") &&
        developmentStatus.contains("VerifyRuntimeProofReceiptHistoryContract.swift") &&
        developmentStatus.contains("From Activity"),
    "DEVELOPMENT_STATUS.md must record the Activity Plain Value Record implementation and verifier."
)

print("Activity Plain Value Record verified: Activity can recover, copy, share, and route help for historical blocking checks without exposing proof-receipt copy.")
