import Foundation

enum MacPreflightRealTargetIconsContractError: Error, CustomStringConvertible {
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
        throw MacPreflightRealTargetIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacPreflightRealTargetIconsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw MacPreflightRealTargetIconsContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw MacPreflightRealTargetIconsContractError.violation("Missing section end: \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let preflightRow = try section(
        macFocus,
        from: "private func macPreflightRow(_ row: MacProtectionPreflightRow) -> some View",
        to: "@ViewBuilder\n    private func macPreflightRowIcon"
    )
    let preflightIcon = try section(
        macFocus,
        from: "@ViewBuilder\n    private func macPreflightRowIcon",
        to: "private var macPreflightRows"
    )
    let targetRow = try section(
        macFocus,
        from: "private var macTargetPreflightRow: MacProtectionPreflightRow",
        to: "private var macAppPermissionPreflightRow"
    )
    let appRow = try section(
        macFocus,
        from: "private var macAppPermissionPreflightRow: MacProtectionPreflightRow",
        to: "private var macWebsiteFilterPreflightRow"
    )
    let websiteRow = try section(
        macFocus,
        from: "private var macWebsiteFilterPreflightRow: MacProtectionPreflightRow",
        to: "private var macDeviceSyncPreflightRow"
    )
    let syncRow = try section(
        macFocus,
        from: "private var macDeviceSyncPreflightRow: MacProtectionPreflightRow",
        to: "private var macCommitmentPreflightRow"
    )
    let iconModel = try section(
        macFocus,
        from: "private enum MacProtectionPreflightIcon",
        to: "private enum MacProtectionPreflightStatus"
    )

    try require(
        preflightRow.contains("macPreflightRowIcon(row)") &&
            preflightRow.range(of: "macPreflightRowIcon(row)")!.lowerBound < preflightRow.range(of: "Text(row.title)")!.lowerBound,
        "Mac preflight rows must lead with the icon/target identity before title and detail copy."
    )

    try requireContains(preflightIcon, "case .blockList:", "Mac preflight must support a combined real block-list icon.")
    try requireContains(preflightIcon, "case .apps:", "Mac preflight must support selected Mac app icons.")
    try requireContains(preflightIcon, "case .websites:", "Mac preflight must support saved-site favicons.")
    try requireContains(preflightIcon, "MacAppIconStack(", "Mac preflight selected-app rows must render real Mac app icons.")
    try requireContains(preflightIcon, "WebsiteFaviconStack(", "Mac preflight selected-website rows must render saved-site favicons.")
    try requireContains(preflightIcon, "macPreflightBlockListIconStack()", "The combined target row must use the mini block-list stack.")

    try require(
        targetRow.contains("icon: .blockList") &&
            targetRow.contains("title: \"What blocks\""),
        "The Mac target preflight row must be one clear block-list object with real selected target icons."
    )

    try require(
        appRow.contains("icon: .apps") &&
            !appRow.contains("icon: \"hand.raised.fill\""),
        "Selected Mac app rows must keep app icons even when attention is needed for permissions."
    )

    try require(
        websiteRow.contains("icon: .websites") &&
            websiteRow.contains("guard websiteCount > 0 else") &&
            websiteRow.components(separatedBy: "icon: .websites").count >= 5,
        "Selected website setup rows must keep favicons instead of reverting to network symbols; only the empty no-site state may use a generic fallback."
    )

    try require(
        syncRow.contains("macWebsiteIdentityIcon(fallback:") &&
            syncRow.contains("icon: .websites") &&
            syncRow.contains("activeSessionWebsiteDomains.isEmpty ? .system(fallback) : .websites"),
        "Website sync rows must prefer favicons when sites exist and fall back only when the list is empty."
    )

    try require(
        iconModel.contains("case system(String)") &&
            iconModel.contains("case blockList") &&
            iconModel.contains("case apps") &&
            iconModel.contains("case websites") &&
            iconModel.contains("usesTargetIdentity"),
        "Mac preflight icon model must distinguish generic symbols from selected target identity."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Mac Preflight Real Target Icons", "Ledgers must record the Mac preflight real-icon pass.")
        try requireContains(ledger, "VerifyMacPreflightRealTargetIconsContract.swift", "Ledgers must mention this verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd", "Ledgers must cite the inspected Opal setup reference.")
        try requireContains(ledger, "https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58", "Ledgers must cite the inspected Opal selected-app reference.")
        try requireContains(ledger, "source/build", "Ledgers must keep this as source/build proof, not physical runtime proof.")
    }

    print("Mac preflight real target icons verified: selected app/site setup rows now lead with real icons and keep generic symbols as fallback.")
} catch {
    let message = "Mac preflight real target icons verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
