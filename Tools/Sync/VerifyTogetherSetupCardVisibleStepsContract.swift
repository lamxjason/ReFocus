import Foundation

enum TogetherSetupCardVisibleStepsContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .violation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw TogetherSetupCardVisibleStepsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw TogetherSetupCardVisibleStepsContractError.violation(message)
    }
}

do {
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let design = try source("DESIGN.md")

    try require(
        !designSystem.contains("struct ReFocusTogetherSetupCard") &&
            !designSystem.contains("struct ReFocusTogetherSetupStep") &&
            !designSystem.contains("private var stepsList: some View") &&
            !macFocus.contains("ReFocusTogetherSetupCard(") &&
            !macFocus.contains("ReFocusTogetherSetupStep(") &&
            !focusSession.contains("ReFocusTogetherSetupCard(") &&
            !focusSession.contains("ReFocusTogetherSetupStep("),
        "Leftover ReFocusTogetherSetupCard and setup steps must stay unmounted and unpublished."
    )

    try require(
        websites.contains("websitePolicyConflictResolutionCard") &&
            websites.contains("These lists don't match.") &&
            macWebsites.contains("websitePolicyConflictResolutionCard") &&
            macWebsites.contains("These lists don't match."),
        "Live mismatch share must stay on Sites."
    )

    try require(
        design.contains("leftover together setup card"),
        "DESIGN.md must lock leftover together setup card gone."
    )

    print("Together setup leftover stays gone: unused Mac and iPhone card is deleted. Live mismatch share remains.")
} catch {
    let message = "Together setup visible steps verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
