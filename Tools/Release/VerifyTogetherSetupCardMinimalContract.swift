import Foundation

enum TogetherSetupCardMinimalContractError: Error, CustomStringConvertible {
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
        throw TogetherSetupCardMinimalContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw TogetherSetupCardMinimalContractError.missingContract(message)
    }
}

func run() throws {
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        designSystem.contains("struct ReFocusTogetherSetupCard: View") &&
            designSystem.contains("Text(title)") &&
            designSystem.contains("Button(action: primaryAction)") &&
            designSystem.contains(".frame(height: 38)") &&
            designSystem.contains("private func compactStepTitle(_ title: String) -> String") &&
            designSystem.contains(".accessibilityLabel(accessibilitySummary)") &&
            designSystem.contains("ReFocusLinkMark(size: 30, tone: .idle)") &&
            designSystem.contains(".fill(DesignSystem.Colors.backgroundSubtle)") &&
            !designSystem.contains("ForEach(Array(steps.prefix(3).enumerated()), id: \\.offset)") &&
            !designSystem.contains("Text(eyebrow)\n                        .font") &&
            !designSystem.contains("stepRowContent") &&
            !designSystem.contains("Text(\"\\\\(number)\")"),
        "ReFocusTogetherSetupCard must stay compact: title, one CTA, a quiet footnote, no visible eyebrow, and no numbered/tutorial/status rows."
    )

    try require(
        designQA.contains("Shared Setup Card Minimal Pass") &&
            designQA.contains("VerifyTogetherSetupCardMinimalContract.swift") &&
            designQA.contains("less is more") &&
            designQA.contains("WhatsApp Web") &&
            designQA.contains("Opal focus session"),
        "Design QA must record the compact shared setup-card pass and its Mobbin references."
    )

    try require(
        developmentStatus.contains("Shared Setup Card Minimal Pass") &&
            developmentStatus.contains("VerifyTogetherSetupCardMinimalContract.swift"),
        "Development status must record the compact shared setup-card verifier."
    )

    try require(
        mobbinReferences.contains("Shared Setup Card Minimal Pass") &&
            mobbinReferences.contains("https://mobbin.com/screens/d8ce8bea-839e-44e1-925b-807ecbd16c96") &&
            mobbinReferences.contains("https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f"),
        "Mobbin reference ledger must record the WhatsApp Web and Opal references for the compact shared setup card."
    )

    print("Shared setup card minimal contract verified: cross-device setup stays title + one CTA + quiet linked-device rows, not a tutorial stack.")
}

do {
    try run()
} catch {
    let message = "Shared setup card minimal contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
