import Foundation

enum BlockingRowsUseTargetIconsContractError: Error, CustomStringConvertible {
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
        throw BlockingRowsUseTargetIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BlockingRowsUseTargetIconsContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw BlockingRowsUseTargetIconsContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw BlockingRowsUseTargetIconsContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let websiteRow = try section(
        websiteList,
        from: "private var websiteBlockingTestRow: some View",
        to: "@ViewBuilder\n    private var websiteBlockingTestLeadingIcon"
    )
    let websiteLeadingIcon = try section(
        websiteList,
        from: "@ViewBuilder\n    private var websiteBlockingTestLeadingIcon",
        to: "private var websiteBlockingTestIcon: String"
    )
    let macWebsiteRow = try section(
        macWebsites,
        from: "private var websiteBlockingTestRow: some View",
        to: "@ViewBuilder\n    private var websiteBlockingTestLeadingIcon"
    )
    let macWebsiteLeadingIcon = try section(
        macWebsites,
        from: "@ViewBuilder\n    private var websiteBlockingTestLeadingIcon",
        to: "private var websiteBlockingTestIcon: String"
    )
    let focusProtectionStack = try section(
        focusSession,
        from: "private var focusProtectionIconStack: some View",
        to: "private var focusSummaryIconSize: CGFloat"
    )
    try require(
        websiteRow.contains("websiteBlockingTestLeadingIcon") &&
            !websiteRow.contains("Image(systemName: websiteBlockingTestIcon)"),
        "The shared Websites blocking action row must delegate icon treatment to the compact leading-icon helper."
    )

    try require(
        !websiteLeadingIcon.contains("if let domain = firstTestDomain") &&
            !websiteLeadingIcon.contains("WebsiteFavicon(domain: domain, size: 24, style: .compact)") &&
            websiteLeadingIcon.contains("Image(systemName: websiteBlockingTestIcon)") &&
            websiteLeadingIcon.contains("Circle().fill(websiteBlockingTestColor.opacity(0.12))") &&
            websiteLeadingIcon.contains(".accessibilityHidden(true)"),
        "The shared Websites prompt icon must show setup/test state instead of repeating the saved-site favicon above the saved row."
    )

    try require(
        macWebsiteRow.contains("websiteBlockingTestLeadingIcon") &&
            !macWebsiteRow.contains("Image(systemName: websiteBlockingTestIcon)"),
        "The macOS Websites blocking action row must delegate icon treatment to the compact leading-icon helper."
    )

    try require(
        !macWebsiteLeadingIcon.contains("if let domain = firstTestDomain") &&
            !macWebsiteLeadingIcon.contains("WebsiteFavicon(domain: domain, size: 24, style: .compact)") &&
            macWebsiteLeadingIcon.contains("Image(systemName: websiteBlockingTestIcon)") &&
            macWebsiteLeadingIcon.contains("Circle().fill(websiteBlockingTestColor.opacity(0.12))") &&
            macWebsiteLeadingIcon.contains(".accessibilityHidden(true)"),
        "The macOS Websites prompt icon must show setup/test state instead of repeating the saved-site favicon above the saved row."
    )

    try require(
        focusProtectionStack.contains("ReFocusScreenTimeTargetIcon(") &&
            focusProtectionStack.contains("HStack(spacing: 6)") &&
            focusProtectionStack.contains("WebsiteFavicon(domain: domain") &&
            focusProtectionStack.contains("focusSummaryMacAppIcon(app)") &&
            !focusProtectionStack.contains("ScreenTimeTargetIconStack(") &&
            !focusProtectionStack.contains("HStack(spacing: -") &&
            !focusProtectionStack.contains("strokeBorder"),
        "Active Focus summary must show one native app/category token icon, one Mac app icon, and saved-site favicons without restoring repeated bordered icon stacks."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Blocking Rows Target Icon Priority") &&
                ledger.contains("Blocking Rows Target Icon Restraint") &&
                ledger.contains("VerifyBlockingRowsUseTargetIconsContract.swift") &&
                ledger.contains("https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3") &&
                ledger.contains("https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7") &&
                ledger.contains("https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9"),
            "All ledgers must record the Mobbin-backed target-icon priority and restraint pass."
        )
    }

    print("Blocking rows target icon priority verified: saved target rows and active Focus summaries keep real app/site identity, while setup/test prompt rows avoid repeating the same favicon.")
} catch {
    let message = "Blocking rows target icon priority verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
