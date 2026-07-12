import Foundation

enum ActivitySessionHistoryTargetIdentityContractError: Error, CustomStringConvertible {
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
        throw ActivitySessionHistoryTargetIdentityContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ActivitySessionHistoryTargetIdentityContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ActivitySessionHistoryTargetIdentityContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw ActivitySessionHistoryTargetIdentityContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let sessionLogRow = try section(
        statsView,
        from: "struct SessionLogRow: View",
        to: "private var runtimeProofHistoryReceiptSection: some View"
    )
    let targetIcon = try section(
        statsView,
        from: "private var sessionHistoryTargetIcon: some View",
        to: "private var runtimeProofHistoryReceiptSection: some View"
    )
    let proofIcon = try section(
        statsView,
        from: "private var runtimeProofProtectedTargetIcon: some View",
        to: "private var proofReceiptID: String"
    )

    try require(
        sessionLogRow.contains("sessionHistoryTargetIcon") &&
            sessionLogRow.contains("Text(sessionHistoryTitle)") &&
            sessionLogRow.contains("Text(sessionHistoryDetail)") &&
            sessionLogRow.range(of: "sessionHistoryTargetIcon")!.lowerBound < sessionLogRow.range(of: "Text(sessionHistoryTitle)")!.lowerBound,
        "Activity session history rows must lead with protected-object identity before title/detail text."
    )

    try require(
        sessionLogRow.contains("private var sessionHistoryTitle: String") &&
            sessionLogRow.contains("private var sessionHistoryDetail: String") &&
            sessionLogRow.contains("private var sessionProtectionSummary: String") &&
            sessionLogRow.contains("pieces.append(\"\\(session.blockedAppCount) app") &&
            sessionLogRow.contains("pieces.append(\"\\(session.blockedWebsiteCount) site") &&
            sessionLogRow.contains("No blockers recorded"),
        "Collapsed Activity history rows must show a plain protected-app/site summary before expansion."
    )

    try require(
        targetIcon.contains("ReFocusTargetSummaryMark(") &&
            targetIcon.contains("count: session.blockedWebsiteCount + session.blockedAppCount") &&
            !targetIcon.contains("WebsiteFaviconStack(") &&
            !targetIcon.contains("Image(systemName: ReFocusIconography.Setup.localApps)") &&
            targetIcon.contains("Circle()\n                .fill(session.wasCompleted ? DesignSystem.Colors.positive : DesignSystem.Colors.negative)"),
        "Collapsed history target icons must use one blocker count mark and a minimal status dot only when no blockers were recorded."
    )

    try require(
        statsView.contains("private var protectedWebsiteDomains: [String]") &&
            statsView.contains(".filter { !$0.isEmpty }"),
        "Activity history must normalize recorded website domains before drawing favicons."
    )

    try require(
        proofIcon.contains("ReFocusTargetSummaryMark(") &&
            proofIcon.contains("count: session.blockedWebsiteCount + session.blockedAppCount") &&
            !proofIcon.contains("WebsiteFaviconStack(") &&
            statsView.contains("runtimeProofHistoryRow(\n                    title: \"Protected targets\"") &&
            statsView.contains("runtimeProofProtectedTargetIcon"),
        "Runtime proof history rows must use the same blocker count mark in the protected-target detail."
    )

    try require(
        !sessionLogRow.contains("ScreenTimeTargetIconStack("),
        "Activity history must not fake iPhone app icons because FocusSession stores only historical app counts."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Activity Session History Target Identity") &&
                ledger.contains("VerifyActivitySessionHistoryTargetIdentityContract.swift") &&
                ledger.contains("https://mobbin.com/screens/ecea96fb-1e50-46ef-abee-c6fbf2d8d601") &&
                ledger.contains("https://mobbin.com/screens/fdaffb7b-4301-497a-beac-17e71e02be2c") &&
                ledger.contains("source/build"),
            "All ledgers must record the Activity history target-identity pass, verifier, Mobbin references, and source/build proof boundary."
        )
    }

    print("Activity session history target identity verified: collapsed history rows use blocker count marks, expanded site chips keep favicons, and unavailable app icons are not faked.")
} catch {
    let message = "Activity session history target identity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
