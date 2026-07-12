import Foundation

enum RuntimeProofTestFocusContractError: Error, CustomStringConvertible {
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
        throw RuntimeProofTestFocusContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw RuntimeProofTestFocusContractError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let contentView = try source("ReFocus/App/ContentView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("@State private var runtimeProofTestStartedAt: Date?"),
    "Settings must track when the user launches a runtime proof test focus."
)

try require(
    settings.contains("supportContactActionLabel(\"Check blocking\"") &&
        settings.contains("runRuntimeProofTestFocus()") &&
        settings.contains("runtimeProofTestFocusStatusText"),
    "Runtime proof diagnostics must expose a Check blocking action with visible launch feedback."
)

try require(
        settings.contains("private func runRuntimeProofTestFocus()") &&
        settings.contains("runPremiumProtectionPrimaryAction()") &&
        settings.contains("ReFocusDeepLinkKey.tab: \"focus\"") &&
        settings.contains("ReFocusDeepLinkKey.screen: \"runtime-proof-test\"") &&
        settings.contains("runtimeProofTestStartedAt = attemptDate"),
    "Run Test Focus must either repair missing readiness or route into the dedicated Focus runtime-proof-test flow."
)

try require(
    (contentView.contains("\"active-session\", \"start-session\"") ||
        contentView.contains("\"start-session\", \"active-session\"")) &&
        contentView.contains("case \"focus\", \"timer\"") &&
        contentView.contains("return 0") &&
        contentView.contains("return .focus"),
    "ContentView must treat start-session as a Focus destination on iOS and macOS."
)

try require(
    settings.contains("\"4. Tap Check blocking, or start a focus session, and verify the selected app is shielded\"") &&
        settings.contains("\"Check blocking opens Focus only after account, saved sites, and device checks pass.\""),
    "Runtime proof report must explain the in-app proof-test handoff without claiming physical blocking is already proven."
)

try require(
    mobbinReferences.contains("Runtime Proof Test Focus") &&
        mobbinReferences.contains("Run Test Focus") &&
        mobbinReferences.contains("Starlink") &&
        mobbinReferences.contains("Brave Browser"),
    "MOBBIN_REFERENCES.md must record Mobbin-backed run-test/action references."
)

try require(
    designQA.contains("Runtime Proof Test Focus") &&
        designQA.contains("Run Test Focus") &&
        designQA.contains("VerifyRuntimeProofTestFocusContract.swift"),
    "DESIGN_QA.md must record the runtime proof test-focus design QA."
)

try require(
    developmentStatus.contains("Runtime Proof Test Focus") &&
        developmentStatus.contains("Run Test Focus") &&
        developmentStatus.contains("VerifyRuntimeProofTestFocusContract.swift"),
    "DEVELOPMENT_STATUS.md must record the runtime proof test-focus implementation and verifier."
)

print("Runtime Proof Test Focus verified: diagnostics can hand users into a protected test session while preserving signed-device proof limits.")
