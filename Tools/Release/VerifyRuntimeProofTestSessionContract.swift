import Foundation

enum RuntimeProofTestSessionContractError: Error, CustomStringConvertible {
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
        throw RuntimeProofTestSessionContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw RuntimeProofTestSessionContractError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let contentView = try source("ReFocus/App/ContentView.swift")
let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("ReFocusDeepLinkKey.screen: \"runtime-proof-test\"") &&
        settings.contains("60-second blocking check"),
    "Settings Run Test Focus must route to the dedicated 60-second blocking check, not a generic start-session route."
)

try require(
    contentView.contains("runtime-proof-test") &&
        contentView.contains("return 0") &&
        contentView.contains("return .focus"),
    "iOS and macOS shells must treat runtime-proof-test as a Focus destination."
)

try require(
    focus.contains("@State private var pendingRuntimeProofTestStart = false") &&
        focus.contains("@State private var sessionIsRuntimeProofTest = false") &&
        focus.contains("private let runtimeProofTestDuration: TimeInterval = 60") &&
        focus.contains("private let runtimeProofTestModeName = \"Runtime Proof Test\""),
    "FocusSessionView must track pending/active runtime proof tests, set a 60-second duration, and use a stable proof-test label."
)

try require(
    focus.contains("case \"runtime-proof-test\", \"proof-test\", \"test-focus\":") &&
        focus.contains("startRuntimeProofTestSession()") &&
        focus.contains("selectedDuration = runtimeProofTestDuration") &&
        focus.contains("pendingRuntimeProofTestStart = true") &&
        focus.contains("startRoutedFocusSession()"),
    "FocusSessionView must handle runtime-proof-test routes by preparing a 60-second proof run through the guarded routed-start helper."
)

try require(
    focus.contains("let startingRuntimeProofTest = pendingRuntimeProofTestStart") &&
        focus.contains("sessionIsRuntimeProofTest = startingRuntimeProofTest") &&
        focus.contains("pendingRuntimeProofTestStart = false") &&
        focus.contains("modeName: startingRuntimeProofTest ? runtimeProofTestModeName : selectedMode?.name"),
    "Starting a proof run must label synced timer/session metadata as Runtime Proof Test and clear pending state."
)

try require(
    focus.contains("modeName: sessionIsRuntimeProofTest ? runtimeProofTestModeName : modeManager.selectedMode?.name") &&
        !focus.contains("checkForReward(") &&
        !focus.contains("RewardPopupView(") &&
        !focus.contains("AchievementPopupView") &&
        !focus.contains("LevelUpCelebrationView") &&
        !focus.contains("checkForCelebrations"),
    "Local proof runs must be labeled as Runtime Proof Test, and reward/celebration loops must not run after completion."
)

try require(
    !macFocus.contains("RewardManager") &&
        !macFocus.contains("RewardPopupView(") &&
        !macFocus.contains("showingRewardPopup"),
    "macOS focus sessions must not retain desktop-only variable reward popup paths."
)

try require(
    macFocus.contains("@State private var pendingRuntimeProofTestStart = false") &&
        macFocus.contains("@State private var sessionIsRuntimeProofTest = false") &&
        macFocus.contains("private let runtimeProofTestDuration: TimeInterval = 60") &&
        macFocus.contains("private let runtimeProofTestModeName = \"Runtime Proof Test\""),
    "MacFocusView must track pending/active runtime proof tests, set a 60-second duration, and use a stable proof-test label."
)

try require(
    macFocus.contains("case \"runtime-proof-test\", \"proof-test\", \"test-focus\":") &&
        macFocus.contains("startRuntimeProofTestSession()") &&
        macFocus.contains("selectedDuration = runtimeProofTestDuration") &&
        macFocus.contains("pendingRuntimeProofTestStart = true") &&
        macFocus.contains("startRoutedFocusSession()"),
    "MacFocusView must handle runtime-proof-test routes by preparing a 60-second proof run through the guarded routed-start helper."
)

try require(
    macFocus.contains("let startingRuntimeProofTest = pendingRuntimeProofTestStart") &&
        macFocus.contains("sessionIsRuntimeProofTest = startingRuntimeProofTest") &&
        macFocus.contains("pendingRuntimeProofTestStart = false") &&
        macFocus.contains("modeName: startingRuntimeProofTest ? runtimeProofTestModeName : selectedMode?.name") &&
        macFocus.contains("modeName: sessionIsRuntimeProofTest ? runtimeProofTestModeName : modeManager.selectedMode?.name"),
    "Mac proof runs must label synced and local session metadata as Runtime Proof Test and clear pending state."
)

try require(
    mobbinReferences.contains("Runtime Proof 60-Second Test Session") &&
        mobbinReferences.contains("60-second") &&
        mobbinReferences.contains("Starlink") &&
        mobbinReferences.contains("Grab Driver"),
    "MOBBIN_REFERENCES.md must record Mobbin-backed short diagnostic/proof-run references."
)

try require(
    designQA.contains("Runtime Proof 60-Second Test Session") &&
        designQA.contains("runtime-proof-test") &&
        designQA.contains("VerifyRuntimeProofTestSessionContract.swift"),
    "DESIGN_QA.md must record the 60-second runtime proof test-session QA."
)

try require(
    developmentStatus.contains("Runtime Proof 60-Second Test Session") &&
        developmentStatus.contains("runtime-proof-test") &&
        developmentStatus.contains("VerifyRuntimeProofTestSessionContract.swift"),
    "DEVELOPMENT_STATUS.md must record the 60-second runtime proof test-session implementation and verifier."
)

print("Runtime Proof 60-Second Test Session verified: diagnostics launches a short labeled proof run through guarded Focus routing.")
