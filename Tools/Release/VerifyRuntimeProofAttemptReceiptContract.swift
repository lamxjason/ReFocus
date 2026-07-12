import Foundation

enum RuntimeProofAttemptReceiptContractError: Error, CustomStringConvertible {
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
        throw RuntimeProofAttemptReceiptContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw RuntimeProofAttemptReceiptContractError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("@State private var runtimeProofAttemptedAt: Date?") &&
        settings.contains("@State private var runtimeProofAttemptStatus") &&
        settings.contains("@State private var runtimeProofAttemptDetail") &&
        settings.contains("@State private var runtimeProofAttemptRoutedToFocus") &&
        settings.contains("@State private var runtimeProofAttemptCopiedAt: Date?") &&
        settings.contains("private static let runtimeProofAttemptedAtKey"),
    "Settings must keep a dated blocking-check record separate from the launched test session timestamp."
)

try require(
    settings.contains("private var runtimeProofAttemptReceipt: some View") &&
        settings.contains("\"Blocking check\"") &&
        settings.contains("runtimeProofAttemptTimestampText") &&
        settings.contains("runtimeProofAttemptDetail") &&
        settings.contains("runtimeProofAttemptRoutedToFocus ? \"checkmark.seal.fill\"") &&
        settings.contains("\"Check again\"") &&
        settings.contains("\"Copy summary\"") &&
        settings.contains("runtimeProofAttemptActionLabel"),
    "Protection diagnostics must render a visible last blocking-check record with status, timestamp, platform, detail, rerun, and summary copy actions."
)

try require(
    settings.contains("private func recordRuntimeProofAttempt(") &&
        settings.contains("UserDefaults.standard.set(date, forKey: Self.runtimeProofAttemptedAtKey)") &&
        settings.contains("UserDefaults.standard.set(status, forKey: Self.runtimeProofAttemptStatusKey)") &&
        settings.contains("UserDefaults.standard.set(detail, forKey: Self.runtimeProofAttemptDetailKey)") &&
        settings.contains("status: \"Needs setup\"") &&
        settings.contains("status: \"Routed\"") &&
        settings.contains("Next action: \\(diagnosticsPrimaryActionTitle)") &&
        settings.contains("Opened a 60-second blocking check."),
    "Run Test Focus must record both failed readiness attempts and successful guarded routes."
)

try require(
    settings.contains("private func loadRuntimeProofAttemptReceipt()") &&
        settings.contains("UserDefaults.standard.object(forKey: Self.runtimeProofAttemptedAtKey) as? Date") &&
        settings.contains("runtimeProofAttemptStatus = UserDefaults.standard.string(forKey: Self.runtimeProofAttemptStatusKey)") &&
        settings.contains("runtimeProofAttemptRoutedToFocus = UserDefaults.standard.bool(forKey: Self.runtimeProofAttemptRoutedKey)") &&
        settings.contains(".onAppear {") &&
        settings.contains("loadRuntimeProofAttemptReceipt()"),
    "Settings must restore the latest blocking check after the view or app reloads."
)

try require(
    settings.contains("\"Latest blocking check: \\(supportReportDate(runtimeProofAttemptedAt))\"") &&
        settings.contains("\"Latest blocking check result: \\(runtimeProofAttemptStatus)\"") &&
        settings.contains("\"Latest blocking check detail: \\(runtimeProofAttemptDetail)\""),
    "The copy/share blocking test report must include the latest check record."
)

try require(
    settings.contains("private var runtimeProofAttemptReport: String") &&
        settings.contains("\"ReFocus Blocking Check\"") &&
        settings.contains("\"Signed-device check: still needed\"") &&
        settings.contains("private func copyRuntimeProofAttemptReceipt()") &&
        settings.contains("copyToPasteboard(runtimeProofAttemptReport)") &&
        settings.contains("runtimeProofAttemptCopiedAt = Date()") &&
        settings.contains("runtimeProofAttemptCopiedText"),
    "The latest blocking check must be copyable as a focused support record without implying signed-device proof."
)

try require(
    mobbinReferences.contains("Runtime Proof Attempt Receipt") &&
        mobbinReferences.contains("Settings Plain Blocking Check") &&
        mobbinReferences.contains("Starlink") &&
        mobbinReferences.contains("Better Stack") &&
        mobbinReferences.contains("n8n") &&
        mobbinReferences.contains("Check again") &&
        mobbinReferences.contains("Copy summary"),
    "MOBBIN_REFERENCES.md must record timestamped run/result references and the rerun/summary-copy affordances for the blocking check."
)

try require(
    designQA.contains("Runtime Proof Attempt Receipt") &&
        designQA.contains("Settings Plain Blocking Check") &&
        designQA.contains("Blocking check") &&
        designQA.contains("Check again") &&
        designQA.contains("Copy summary") &&
        designQA.contains("VerifyRuntimeProofAttemptReceiptContract.swift"),
    "DESIGN_QA.md must record blocking-check QA and verifier."
)

try require(
    developmentStatus.contains("Runtime Proof Attempt Receipt") &&
        developmentStatus.contains("Settings Plain Blocking Check") &&
        developmentStatus.contains("Blocking check") &&
        developmentStatus.contains("Check again") &&
        developmentStatus.contains("Copy summary") &&
        developmentStatus.contains("restores after Settings reload") &&
        developmentStatus.contains("VerifyRuntimeProofAttemptReceiptContract.swift"),
    "DEVELOPMENT_STATUS.md must record the blocking-check implementation and verifier."
)

print("Settings Plain Blocking Check verified: Protection diagnostics records dated routed-or-repair blocking checks, makes them rerunnable/copyable as summaries, and exports the latest check in the blocking steps.")
