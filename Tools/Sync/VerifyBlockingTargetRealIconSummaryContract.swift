import Foundation

enum BlockingTargetRealIconSummaryContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/blocking-target-real-icon-summary-20260620/iphone17-focus-saved-sites-icons.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw BlockingTargetRealIconSummaryContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BlockingTargetRealIconSummaryContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw BlockingTargetRealIconSummaryContractError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw BlockingTargetRealIconSummaryContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw BlockingTargetRealIconSummaryContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let websiteFavicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
    let macAppBlocker = try source("ReFocus/Platform/macOS/MacAppBlocker.swift")
    let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let iconStack = try section(
        focus,
        from: "private var focusProtectionIconStack: some View",
        to: "private var focusProtectionSummaryText: String"
    )

    try requireFile(screenshotPath)

    try require(
        focus.contains("focusProtectionIconStack") &&
            iconStack.contains("ReFocusScreenTimeTargetIcon(") &&
            iconStack.contains("activeFamilyActivitySelection") &&
            iconStack.contains("fallbackSystemName: ReFocusIconography.Setup.localApps") &&
            iconStack.contains("WebsiteFavicon(domain: domain, size: focusSummaryIconSize, style: .compact)") &&
            iconStack.contains("activeLocalWebDomainTokenCount") &&
            iconStack.contains("fallbackSystemName: ReFocusIconography.Website.policy"),
        "iOS Focus summary must preview selected Screen Time apps/categories/web-domain tokens with native token icons and saved websites with favicons."
    )

    try require(
        iconStack.contains("if let app = focusSummaryMacApps.first") &&
            iconStack.contains("focusSummaryMacAppIcon(app)") &&
            focus.contains("MacAppIcon(app: app, size: focusSummaryIconSize, cornerRadius: 6)") &&
            focus.contains("return MacAppBlocker.shared.blockedApps.count") &&
            macAppBlocker.contains("let iconData: Data?") &&
            websiteFavicon.contains("struct MacAppIcon: View") &&
            websiteFavicon.contains("NSImage(data: iconData)") &&
            websiteFavicon.contains("NSWorkspace.shared.urlForApplication(withBundleIdentifier: app.bundleId)") &&
            websiteFavicon.contains("NSWorkspace.shared.runningApplications.first") &&
            websiteFavicon.contains("Image(nsImage: resolvedIcon)") &&
            macApps.contains("MacAppIcon("),
        "macOS Focus summary must route through MacAppIcon so blocked Mac apps prefer stored, installed, or running app icons before fallback."
    )

    try require(
        focus.contains("private var activeProtectionWebsiteDomains: [String]") &&
            focus.contains("activeProtectionWebsiteDomains.count") &&
            focus.contains("return blockEnforcementManager.localAppSelection.hasSelections ? blockEnforcementManager.localAppSelection.selection : nil") &&
            focus.contains("private var hasFocusProtectionTargets: Bool") &&
            focus.contains("return isTimerActive ? \"Timer only\" : \"Add apps or sites\"") &&
            websiteFavicon.contains("https://www.google.com/s2/favicons") &&
            websiteFavicon.contains("enum FaviconStyle") &&
            websiteFavicon.contains("case compact"),
        "Target icon data must come from the actual active schedule/mode/local selection and use the shared favicon component."
    )

    try require(
            iconStack.contains("focusProtectionHiddenTargetCount") &&
            iconStack.contains("Text(\"+\\(focusProtectionHiddenTargetCount)\")") &&
            iconStack.contains(".accessibilityHidden(true)") &&
            focus.contains("private var focusProtectionActionLabel: String") &&
            focus.contains("private var focusProtectionAccessibilityLabel: String") &&
            focus.contains(".accessibilityLabel(focusProtectionAccessibilityLabel)"),
        "The compact icon preview must handle overflow without replacing the accessible blocking summary."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Blocking Target Real Icon Summary") &&
                ledger.contains("VerifyBlockingTargetRealIconSummaryContract.swift") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58"),
            "Design, status, Mobbin, and physical QA ledgers must record the real-icon summary pass with screenshot evidence and Opal reference."
        )
    }

    print("Blocking target real-icon summary verified: Focus summary uses actual app token icons, Mac app icons, and site favicons with overflow and ledger evidence.")
} catch {
    let message = "Blocking target real-icon summary verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
