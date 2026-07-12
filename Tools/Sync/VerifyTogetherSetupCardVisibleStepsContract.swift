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

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw TogetherSetupCardVisibleStepsContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw TogetherSetupCardVisibleStepsContractError.violation("Missing section end after \(start): \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let setupStep = try section(
        designSystem,
        from: "struct ReFocusTogetherSetupStep",
        to: "struct ReFocusTogetherSetupCard: View"
    )
    let setupCard = try section(
        designSystem,
        from: "struct ReFocusTogetherSetupCard: View",
        to: "// MARK: - Responsive Layout Helpers"
    )
    let stepsList = try section(
        setupCard,
        from: "private var stepsList: some View",
        to: "private func statusPill(_ step: ReFocusTogetherSetupStep) -> some View"
    )
    let setupIcon = try section(
        setupCard,
        from: "private func setupStepIcon(_ step: ReFocusTogetherSetupStep, tone: Color) -> some View",
        to: "private func compactStepTitle(_ title: String) -> String"
    )

    try require(
        setupStep.contains("let websiteDomains: [String]") &&
            setupStep.contains("websiteDomains: [String] = []") &&
            setupStep.contains("self.websiteDomains = websiteDomains"),
        "ReFocusTogetherSetupStep must carry optional website domains for real saved-site icons."
    )

    try require(
        setupCard.contains("if !steps.isEmpty {\n                stepsList\n            }"),
        "ReFocusTogetherSetupCard must visibly render the provided setup steps."
    )

    try require(
        stepsList.contains("ForEach(Array(steps.enumerated()), id: \\.offset)") &&
            stepsList.contains("statusPill(step)") &&
            stepsList.contains("if index < steps.count - 1") &&
            stepsList.contains("Divider()"),
        "Setup steps must render as compact visible rows with dividers, not disappear into accessibility-only text."
    )

    try require(
        setupIcon.contains("if !step.websiteDomains.isEmpty") &&
            setupIcon.contains("WebsiteFaviconStack(") &&
            setupIcon.contains("domains: step.websiteDomains") &&
            setupIcon.contains("maxVisible: 2") &&
            setupIcon.contains("Image(systemName: step.icon)"),
        "Saved-site setup rows must show favicon stacks when domains exist and keep SF Symbols as fallback."
    )

    try require(
        macFocus.contains("title: \"Saved sites\"") &&
            macFocus.contains("websiteDomains: websiteSyncManager.domains.sorted()"),
        "macOS same-sites setup card must pass saved website domains into its visible setup row."
    )

    try require(
        focusSession.contains("title: \"Saved sites\"") &&
            focusSession.contains("websiteDomains: activeSessionWebsiteDomains"),
        "iOS Focus same-sites setup data must also carry saved website domains for parity."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Together Setup Visible Steps") &&
                ledger.contains("VerifyTogetherSetupCardVisibleStepsContract.swift") &&
                ledger.contains("https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509") &&
                ledger.contains("https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9") &&
                ledger.contains("source/build"),
            "All ledgers must record the Together Setup Visible Steps pass, verifier, Mobbin references, and source/build proof boundary."
        )
    }

    print("Together setup visible steps verified: Mac/iPhone setup card renders setup rows and saved-site favicon identity instead of hiding the steps.")
} catch {
    let message = "Together setup visible steps verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
