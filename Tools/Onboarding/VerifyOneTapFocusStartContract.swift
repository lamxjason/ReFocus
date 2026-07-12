import Foundation

enum OneTapFocusStartContractError: Error, CustomStringConvertible {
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
        throw OneTapFocusStartContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OneTapFocusStartContractError.missingContract(message)
    }
}

func run() throws {
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let focusModeManager = try source("ReFocus/Core/Managers/FocusModeManager.swift")
    let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        focusSession.contains("preferredFocusDurationKey") &&
            focusSession.contains("loadPreferredFocusDuration()") &&
            focusSession.contains("@State private var selectedDuration: TimeInterval = Self.loadPreferredFocusDuration()") &&
            focusSession.contains("persistPreferredFocusDuration(selectedDuration)") &&
            focusSession.contains(".onChange(of: selectedDuration)") &&
            focusSession.contains("guard !sessionIsRuntimeProofTest && !pendingRuntimeProofTestStart"),
        "FocusSessionView must restore and persist the user's preferred focus duration without letting runtime proof tests overwrite it."
    )

    try require(
            focusSession.contains("shouldShowAddBlockersPrimary ? \"Next\" : \"Set\"") &&
            focusSession.contains("preferredStartSummary") &&
            focusSession.contains("return \"Choose what to block.\"") &&
            focusSession.contains("return \"\\(compactDuration(selectedDuration)) session.\"") &&
            focusSession.contains("private var focusStartActionTitle") &&
            focusSession.contains("return \"Start Focus\"") &&
            focusSession.contains("modeManager.selectedMode?.displayName ?? \"Focus\""),
        "FocusSessionView must make the remembered mode/duration visible with calm Set/session copy before the user starts focus."
    )

    try require(
        !focusSession.contains("shouldShowAddBlockersPrimary ? \"Next\" : \"Ready\"") &&
            !focusSession.contains("One tap starts"),
        "FocusSessionView must not bring back the old Ready / One tap starts wording."
    )

    try require(
        focusModeManager.contains("selectedModeKey") &&
            focusModeManager.contains("UserDefaults.standard.set(selectedModeId?.uuidString, forKey: selectedModeKey)") &&
            focusModeManager.contains("selectedModeId = id"),
        "FocusModeManager must persist and restore the selected focus mode for one-tap reuse."
    )

    try require(
        productPrinciples.contains("One-Tap Activation ✅ IMPLEMENTED") &&
            productPrinciples.contains("Persist last selected duration in UserDefaults") &&
            productPrinciples.contains("Persist last selected focus mode") &&
            productPrinciples.contains("One tap = start with user's preferred settings"),
        "PRODUCT_PRINCIPLES.md must move one-tap activation from future improvement to implemented behavior."
    )

    try require(
        mobbinReferences.contains("One-Tap Focus Start") &&
            mobbinReferences.contains("Opal") &&
            mobbinReferences.contains("Tiimo") &&
            mobbinReferences.contains("TIDE"),
        "MOBBIN_REFERENCES.md must record direct Mobbin references for one-tap focus start."
    )

    try require(
        designQA.contains("One-Tap Focus Start") &&
            designQA.contains("`Set` / selected-duration copy") &&
            designQA.contains("VerifyOneTapFocusStartContract.swift"),
        "DESIGN_QA.md must record the one-tap start UX decision and verifier."
    )

    try require(
        developmentStatus.contains("One-Tap Focus Start") &&
            developmentStatus.contains("VerifyOneTapFocusStartContract.swift") &&
            developmentStatus.contains("preferred duration and focus mode") &&
            developmentStatus.contains("`Set` / selected-duration copy"),
        "DEVELOPMENT_STATUS.md must record the one-tap focus start implementation and verifier."
    )

    print("One-tap focus start verified: Focus restores preferred duration/mode and shows the remembered setup before start.")
}

do {
    try run()
} catch {
    let message = "One-tap focus start verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
