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
        focus.contains("private var focusTopBarSubtitle: String") &&
            focus.contains("if !premiumManager.isPremium { return \"Saved sites and apps.\" }") &&
            focus.contains("return \"Choose what to block.\"") &&
            !focus.contains("Text(\"Same saved sites.\")"),
        "Focus first viewport must not regress to stale same-saved-sites copy."
    )

    try require(
            !focus.contains("ReFocusSharedListObject(size: 132, tone: .idle)") &&
            focus.contains("private var focusTitleIdentityMark: some View") &&
            focus.contains("private var focusReadyIdentityMark: some View") &&
            focus.contains("private func focusTargetIdentityPreview(iconSize: CGFloat, maxVisible: Int) -> some View") &&
            focus.contains("focusTargetIdentityPreview(iconSize: 42, maxVisible: 3)") &&
            focus.contains("WebsiteFavicon(domain: domain, size: iconSize, style: .bare)") &&
            focus.contains("ReFocusScreenTimeTargetIcon(") &&
            focus.contains("focusPreviewOverflowBadge(") &&
            !focus.contains("ScreenTimeTargetIconStack(") &&
            !focus.contains("MacAppIconStack(") &&
            !focus.contains("WebsiteFaviconStack(") &&
            focus.contains("if activeBlockedAppCount > 0 || activeBlockedSiteCount > 0") &&
            focus.contains("private var focusReadyVisual: some View") &&
            focus.contains("private var focusSetupHeaderRow: some View") &&
            focus.contains("Text(remainingTimeString)") &&
            focus.contains("Text(focusHeroLine)") &&
            focus.contains("Text(\"Nothing selected\")") &&
            !focus.contains("Text(\"Block together\")") &&
            !focus.contains("Text(\"Add a site once. Use it on Mac and iPhone.\")") &&
            !focus.contains("Text(\"Saved sites on Mac and iPhone\")") &&
            focus.contains("return \"Blocks selected.\"") &&
            focus.contains("return \"Choose what to block.\"") &&
            focus.contains("if isTimerActive {\n                focusProgressBar") &&
            focus.contains("ReFocusSharedListGlyph(size: 18") &&
            focus.contains(".frame(width: 20, height: 20)") &&
            brandIcon.contains("struct ReFocusSharedListObject") &&
            brandIcon.contains("private var deviceRow: some View") &&
            brandIcon.contains("private var listRows: some View") &&
            brandIcon.contains("private var statusDot: some View") &&
            brandIcon.contains("private var surfaceFill: LinearGradient") &&
            brandIcon.contains("func deviceSymbol(_ symbol: String) -> some View"),
        "Focus start must show clean real selected-blocker identity in the ready state, while the empty first viewport stays timer-led."
    )

    try require(
        focus.contains("return \"Start Focus\"") &&
            focus.contains("Websites saved.") &&
            focus.contains("return \"Start Focus anytime.\"") &&
            focus.contains("return \"Saved for Mac and iPhone.\"") &&
            focus.contains("Timer running. Nothing is blocked.") &&
            focus.contains("return isIOSSimulatorBuild ? \"Saved\" : \"Setup\"") &&
            focus.contains("performSimulatorSavedSitesStart(allowEmptyProtection: allowEmptyProtection)") &&
            !focus.contains("Use real iPhone") &&
            focus.contains("Text(\"Nothing selected\")"),
        "Focus start must preserve honest simulator and empty-protection copy while keeping the primary action plain."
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
