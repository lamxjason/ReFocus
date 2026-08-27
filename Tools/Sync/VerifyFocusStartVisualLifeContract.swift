import Foundation

enum FocusStartVisualLifeContractError: Error, CustomStringConvertible {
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
        throw FocusStartVisualLifeContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusStartVisualLifeContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartVisualLifeContractError.violation(message)
    }
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let screenshotPaths = [
        "scratch/qa/focus-start-core-audit-20260620/iphone17-focus-after-life-v2.png",
        "scratch/qa/focus-start-core-audit-20260620/iphone17-focus-saved-sites-after-life-v2.png"
    ]

    for path in screenshotPaths {
        try requireFile(path)
    }

    try require(
        focus.contains("FocusIdleView(") &&
        !focus.contains("private var focusTopBarSubtitle: String") &&
            !focus.contains("if !premiumManager.isPremium { return \"Saved sites and apps.\" }") &&
            !focus.contains("Text(\"Same saved sites.\")") &&
            !focus.contains("Saved sites on Mac and iPhone."),
        "Focus first viewport must not regress to leftover same-saved-sites or Mac-and-iPhone preflight copy."
    )

    try require(
            !focus.contains("ReFocusSharedListObject(size: 132, tone: .idle)") &&
            !focus.contains("private func focusTargetIdentityPreview(iconSize: CGFloat, maxVisible: Int) -> some View") &&
            !focus.contains("focusPreviewOverflowBadge(") &&
            focus.contains("private var focusProtectionIconStack: some View") &&
            focus.contains("WebsiteFavicon(domain: domain") &&
            focus.contains("ReFocusScreenTimeTargetIcon(") &&
            focus.contains("Text(remainingTimeString)") &&
            focus.contains("FocusIdleView(") &&
            !focus.contains("Text(focusHeroLine)") &&
            !focus.contains("Text(\"Block together\")") &&
            !focus.contains("Text(\"Add a site once. Use it on Mac and iPhone.\")") &&
            !focus.contains("Text(\"Saved sites on Mac and iPhone\")") &&
            focus.contains("FocusStartRoutePlanner.startTitle(for: focusStartRoute)") &&
            !focus.contains("private var focusReadyVisual: some View") &&
            !focus.contains("private var focusSetupHeaderRow: some View") &&
            brandIcon.contains("struct ReFocusSharedListObject"),
        "Focus start must show real selected-blocker identity on the live idle instrument."
    )

    try require(
        focus.contains("FocusStartRoutePlanner.startTitle(for: focusStartRoute)") &&
            focus.contains("FocusIdleView(") &&
            !focus.contains("return \"Saved for Mac and iPhone.\"") &&
            !focus.contains("Websites saved") &&
            !focus.contains("return \"Start Focus anytime.\"") &&
            focus.contains("performSimulatorSavedSitesStart(allowEmptyProtection: allowEmptyProtection)") &&
            !focus.contains("Use real iPhone") &&
            !focus.contains("Text(\"Nothing selected\")"),
        "Focus start must keep the primary action on the live route and must not remount leftover notice copy."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try require(
                ledger.contains("Focus Start Visual Life") &&
                ledger.contains("Focus Timer-Led Empty Start") &&
                ledger.contains("VerifyFocusStartVisualLifeContract.swift") &&
                ledger.contains("iphone17-focus-after-life-v2.png") &&
                ledger.contains("iphone17-focus-saved-sites-after-life-v2.png") &&
                ledger.contains("https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f"),
            "Development, design, Mobbin, and physical ledgers must record the Focus Start visual-life pass with screenshots and Opal reference."
        )
    }

    try require(
        physicalQA.contains("does **not** prove real Screen Time shields") &&
            physicalQA.contains("live Mac/iPhone sync"),
        "Physical QA must keep the runtime proof boundary explicit for this simulator visual pass."
    )

    print("Focus Start visual-life contract verified: stale header copy is gone, selected blockers show clean real identity, simulator honesty remains intact, and evidence is ledgered.")
} catch {
    let message = "Focus Start visual-life verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
