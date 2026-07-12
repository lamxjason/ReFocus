import Foundation

enum FocusStartSoftSetupContractError: Error, CustomStringConvertible {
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
        throw FocusStartSoftSetupContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartSoftSetupContractError.missingContract(message)
    }
}

func markdownSection(_ source: String, header: String) throws -> String {
    guard let start = source.range(of: header) else {
        throw FocusStartSoftSetupContractError.missingContract("Missing markdown section: \(header)")
    }

    let remaining = source[start.upperBound..<source.endIndex]
    if let next = remaining.range(of: "\n## ") {
        return String(source[start.lowerBound..<next.lowerBound])
    }

    return String(source[start.lowerBound..<source.endIndex])
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw FocusStartSoftSetupContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw FocusStartSoftSetupContractError.missingContract("Missing section end: \(end)")
    }

    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

func run() throws {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let setupHero = try section(focus, from: "private var focusSetupHeroCard: some View", to: "private var focusHeroSurface")
    let rejectedReferenceTerms = ["water" + "llama", "wter" + "llama"]

    func containsRejectedReference(_ source: String) -> Bool {
        let lowercasedSource = source.lowercased()
        return rejectedReferenceTerms.contains { lowercasedSource.contains($0) }
    }

    try require(
        focus.contains("private var focusSurfaceAccent: Color") &&
            focus.contains("isSoftSetupState ? DesignSystem.Colors.brand : modeColor") &&
            focus.contains("private var isSoftSetupState: Bool") &&
            focus.contains("viewMode == .timer && !isTimerActive && !hasTimerProtectionTargets"),
        "FocusSessionView must separate soft first-run setup color from the selected mode color."
    )

    try require(
        !focus.contains("ReFocusHeroObject(size: isTimerActive ? 112 : 104, isActive: isTimerActive)") &&
            !focus.contains("ReFocusHeroObject(size: 108, isActive: false)") &&
            focus.contains("private var focusHeroLine: String") &&
            focus.contains("return \"Choose what to block.\"") &&
            !focus.contains("return \"No blocks yet.\"") &&
            !focus.contains("return \"All set to start.\"") &&
            focus.contains("private var focusActiveProtectionLine: String") &&
            focus.contains("private var focusSelectedProtectionLine: String") &&
            focus.contains("\"Timer running. Nothing is blocked.\"") &&
            focus.contains("return \"Choose what to block.\"") &&
            focus.contains("return \"\\(focusHeroProtectionTargetText) selected.\"") &&
            focus.contains("private var focusProtectionSummaryRow: some View") &&
            brandIcon.contains("struct ReFocusHeroObject: View") &&
            focus.contains("ReFocusFocusGlyph(kind: glyph, color: color, size: 28)") &&
            focus.contains("glyph: .sync") &&
            focus.contains("color: syncStatusColor") &&
            focus.contains(".fill(focusHeroSurface)") &&
            focus.contains("DesignSystem.Colors.focusSurfaceGradient") &&
            focus.contains(".strokeBorder(DesignSystem.Colors.borderSubtle, lineWidth: 1)") &&
            focus.contains(".fill(focusSurfaceAccent)") &&
            !focus.contains(".fill(isTimerActive ? modeColor : focusSurfaceAccent)"),
        "The empty Focus first viewport must read as a single timer-led hero with no decorative center icon, no mode-color inheritance, and no setup-row clutter."
    )

    try require(
            focus.contains("if shouldShowEmptyScheduleSetup {\n            scheduleSetupHeroCard\n        } else if isSoftSetupState {\n            focusSetupHeroCard\n        } else {\n            focusSessionHeroCard") &&
            setupHero.contains("Text(\"Nothing selected\")") &&
            !setupHero.contains("ReFocusHeroObject(size: 108, isActive: false)") &&
            setupHero.contains("Text(remainingTimeString)") &&
            setupHero.contains("Text(focusHeroLine)") &&
            setupHero.contains("actionButton") &&
            !setupHero.contains("focusSetupWebsiteListRow") &&
            !setupHero.contains("Text(\"Websites\")") &&
            !setupHero.contains("ReFocusTogetherSetupCard(") &&
            !setupHero.contains("title: \"Same sites on both\"") &&
            !setupHero.contains("focusMetricStrip") &&
            !setupHero.contains("compactPreflightStrip"),
        "The empty Focus first viewport must be a timer-style setup hero with one action and no decorative center object, tutorial card, setup row, or full metric dashboard."
    )

    try require(
        focus.contains("case setup") &&
            focus.contains("return DesignSystem.Colors.brand") &&
            focus.contains("status: .setup") &&
            focus.contains("Saved sites on Mac and iPhone.") &&
            focus.contains("Sign in for saved sites on Mac.") &&
            focus.contains("Add sites for Focus.") &&
            !focus.contains("Add sites once. They stay available on Mac and iPhone.") &&
            focus.contains("Choose iPhone apps or shared websites before starting.") &&
            focus.contains("detail: \"\\(websiteCount) site\\(websiteCount == 1 ? \"\" : \"s\") saved.\"") &&
            focus.contains("private var localDeviceStatusTitle: String") &&
            focus.contains("if !premiumManager.isPremium { return \"Saved sites\" }") &&
            !focus.contains("if !premiumManager.isPremium { return \"Local\" }") &&
            !focus.contains("Text(\"One blocklist. Every device.\")"),
        "First-run setup rows must use setup status and plain user copy, not warning-row copy."
    )

    try require(
        focus.contains("private var preflightNeedsRepair: Bool") &&
            focus.contains("private var preflightStripGlyphKind: ReFocusFocusGlyph.Kind") &&
            focus.contains("return preflightNeedsRepair ? .repair : .setup") &&
            focus.contains("&& preflightNeedsRepair") &&
            focus.contains("Sites saved here") &&
            focus.contains("Retry so \\(pairedDeviceStatusTitle) gets the same sites.") &&
            !focus.contains("Websites did not save") &&
            focus.contains("Saved sites differ") &&
            focus.contains("Session Lock needs yearly plan"),
        "Warning color and repair glyph must be reserved for repair states, while ordinary setup stays branded and soft."
    )

    try require(
        focus.contains("if !supabaseManager.isAuthenticated { return DesignSystem.Colors.brand }") &&
            focus.contains("if websiteSyncManager.hasPendingWebsiteSync || syncCoordinator.syncStatus == .connecting { return DesignSystem.Colors.info }") &&
            focus.contains("if syncCoordinator.syncStatus == .synced { return DesignSystem.Colors.textSecondary }") &&
            focus.contains("return DesignSystem.Colors.textSecondary"),
        "Focus sync status must use brand color for setup, proof color only while saving, warning for repair, and neutral color for normal synced states."
    )

    try require(
            contentView.contains("private var chromeAccentColor: Color") &&
            contentView.contains("case 0, 1, 2, 3:") &&
            contentView.contains("return DesignSystem.Colors.accent") &&
            contentView.contains(".tint(chromeAccentColor)"),
        "The iOS tab chrome must stay coherent across Focus, Blocks, Activity, and Settings."
    )

    let referenceSection = try markdownSection(mobbinReferences, header: "## 2026-06-16: Simple Brand Reset")
    try require(
        referenceSection.contains("[Opal Home](https://mobbin.com/screens/c5330977-4329-451c-aee8-6c5e2debfa6d)") &&
            referenceSection.contains("[Opal Home timer](https://mobbin.com/screens/5bb20709-adbf-48c2-a846-e166ef7a7976)") &&
            referenceSection.contains("[Opal loading focus score](https://mobbin.com/screens/a9f4bef9-3725-45ba-90a2-3a4092a0e2b3)") &&
            !containsRejectedReference(referenceSection),
        "MOBBIN_REFERENCES.md must record the inspected Opal references for the simple brand reset."
    )

    let focusEmptyReferenceSection = try markdownSection(mobbinReferences, header: "## 2026-06-17: Focus Empty-State Clarity")
    try require(
        focusEmptyReferenceSection.contains("[Opal focus session](https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4)") &&
            focusEmptyReferenceSection.contains("[Opal focus home](https://mobbin.com/screens/f31ea0c6-cd57-404a-95d9-0361b3e1a036)") &&
            focusEmptyReferenceSection.contains("[Opal focus setup](https://mobbin.com/screens/9cdb494e-b7f6-4465-a9c6-19860599d6c9)") &&
            focusEmptyReferenceSection.contains("[Opal focus timer](https://mobbin.com/screens/e2ee830f-6dab-4c65-a1cb-9a56b38fa2a0)") &&
            !containsRejectedReference(focusEmptyReferenceSection),
        "MOBBIN_REFERENCES.md must record the fresh Opal focus empty-state references."
    )

    let timerLedReferenceSection = try markdownSection(mobbinReferences, header: "## 2026-06-21: Focus Timer-Led Empty Start")
    try require(
        timerLedReferenceSection.contains("[Opal focus setup rows](https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365)") &&
            timerLedReferenceSection.contains("[Opal focus session](https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4)") &&
            timerLedReferenceSection.contains("[Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)") &&
            !containsRejectedReference(timerLedReferenceSection),
        "MOBBIN_REFERENCES.md must record the fresh Opal references for the timer-led empty Focus start."
    )

    try require(
        designQA.contains("Focus Start Soft Setup") &&
            designQA.contains("Simple Brand Reset") &&
            designQA.contains("/Users/jasonlam/Documents/Re:Focus/scratch/qa/simple-brand-reset-20260616/ios-focus-simple-brand-reset-final.png") &&
            designQA.contains("/Users/jasonlam/Documents/Re:Focus/scratch/qa/simple-brand-reset-20260616/ios-blocks-simple-brand-reset-final.png") &&
            designQA.contains("Focus Empty-State Clarity") &&
            designQA.contains("/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-empty-state-clarity-20260617/ios-focus-final.png") &&
            designQA.contains("VerifyFocusStartSoftSetupContract.swift"),
        "DESIGN_QA.md must record the simple Focus setup screenshots, the empty-state clarity screenshot, and the verifier without rejected references."
    )

    try require(
            developmentStatus.contains("Simple Brand Reset") &&
            developmentStatus.contains("Focus Empty-State Clarity") &&
            developmentStatus.contains("/tmp/refocus-dd-focus-empty-clarity-ios") &&
            developmentStatus.contains("/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-empty-state-clarity-20260617/ios-focus-final.png") &&
            developmentStatus.contains("VerifyFocusStartSoftSetupContract.swift") &&
            developmentStatus.contains("Focus Timer-Led Empty Start") &&
            developmentStatus.contains("timer-led setup hero") &&
            developmentStatus.contains("one timer and one action") &&
            developmentStatus.contains("Current design reference rule: new wording and design-language passes use Opal and Calm only."),
        "DEVELOPMENT_STATUS.md must record the Focus simple brand reset and empty-state clarity pass without rejected references."
    )

    print("Focus start soft setup verified: first-run Focus uses one timer, one action, plain icon treatment, coherent tab chrome, and reserves warning color for repair states.")
}

do {
    try run()
} catch {
    let message = "Focus start soft setup verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
