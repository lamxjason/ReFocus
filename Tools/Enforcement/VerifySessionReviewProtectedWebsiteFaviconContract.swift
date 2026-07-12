import Foundation

enum SessionReviewProtectedWebsiteFaviconContractError: Error, CustomStringConvertible {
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
        throw SessionReviewProtectedWebsiteFaviconContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SessionReviewProtectedWebsiteFaviconContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SessionReviewProtectedWebsiteFaviconContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw SessionReviewProtectedWebsiteFaviconContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let review = try source("ReFocus/Features/Timer/SessionReviewView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let completionCard = try section(
        review,
        from: "private var completionCard: some View",
        to: "// MARK: - Value Proof"
    )
    let valueProof = try section(
        review,
        from: "private var valueProofSection: some View",
        to: "private var completionMetricText"
    )
    let domainChip = try section(
        review,
        from: "private func protectedDomainChip",
        to: "// MARK: - Work Description"
    )

    try requireContains(
        review,
        "private var protectedWebsiteDomains: [String]",
        "Session review must normalize recorded website domains before drawing protected-object icons."
    )

    try require(
        completionCard.contains("protectedTargetsMetric") &&
            completionCard.contains("RoundedRectangle(cornerRadius: DesignSystem.Radius.xl)") &&
            !completionCard.contains("Image(systemName: \"target\")"),
        "The session receipt header must use the protected-object metric and must not bring back the decorative target overlay."
    )

    try require(
        review.contains("private var protectedTargetMetricIcon: some View") &&
            review.contains("WebsiteFaviconStack(\n                domains: protectedWebsiteDomains,\n                maxVisible: 2") &&
            review.contains("private var protectedWebsiteMetricIcon: some View") &&
            review.contains("WebsiteFaviconStack(\n                domains: protectedWebsiteDomains,\n                maxVisible: 3") &&
            review.contains("private var protectedWebsiteReceiptIcon: some View"),
        "Session review protected summaries must use saved-site favicon stacks whenever recorded domains exist."
    )

    try require(
        valueProof.contains("valueProofMetric(\n                    value: \"\\(session?.blockedWebsiteCount ?? 0)\",\n                    label: \"sites\"") &&
            valueProof.contains("protectedWebsiteMetricIcon") &&
            review.contains("title: \"Protected targets\"") &&
            review.contains("protectedWebsiteReceiptIcon"),
        "Protection value and runtime proof rows must pass favicon identity into the site/target proof UI."
    )

    try require(
        domainChip.contains("WebsiteFavicon(domain: domain, size: 16, style: .compact)") &&
            !domainChip.contains("Image(systemName: ReFocusIconography.Website.policy)"),
        "Protected website chips must lead with the real favicon renderer, not the generic website symbol."
    )

    try require(
        !review.contains("ScreenTimeTargetIconStack(") &&
            review.contains("session?.blockedAppCount"),
        "Session review must stay honest: app identity is not stored in FocusSession, so it should not fake app icons from a count."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Session Review Protected Website Favicons") &&
                ledger.contains("VerifySessionReviewProtectedWebsiteFaviconContract.swift") &&
                ledger.contains("https://mobbin.com/screens/cbc44964-debe-45f2-8ec5-5a3f7e38fdaf") &&
                ledger.contains("https://mobbin.com/screens/ecea96fb-1e50-46ef-abee-c6fbf2d8d601") &&
                ledger.contains("source/build"),
            "All ledgers must record the session review favicon pass, Mobbin references, verifier, and physical-proof boundary."
        )
    }

    print("Session review protected website favicons verified: post-session proof uses recorded site favicons, removes decorative target art, and stays honest about unavailable app identity.")
} catch {
    let message = "Session review protected website favicon verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
