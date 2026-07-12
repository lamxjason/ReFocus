import Foundation

enum OpalCalmObjectIconIdentityContractError: Error, CustomStringConvertible {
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
        throw OpalCalmObjectIconIdentityContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmObjectIconIdentityContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw OpalCalmObjectIconIdentityContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw OpalCalmObjectIconIdentityContractError.violation("Missing section end after \(start): \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

do {
    let favicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let removalRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    let overview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let websiteFallback = try section(
        favicon,
        from: "private struct WebsiteBrandFallbackIcon: View",
        to: "private struct WebsiteDomainInitialIcon: View"
    )
    let initialIcon = try section(
        favicon,
        from: "private struct WebsiteDomainInitialIcon: View",
        to: "private struct WebsiteBrandFallback"
    )
    let screenTimeIcon = try section(
        brandIcon,
        from: "struct ReFocusScreenTimeTargetIcon: View",
        to: "#endif"
    )
    let screenTimeTokenWrapper = try section(
        brandIcon,
        from: "private func tokenIcon",
        to: "#endif"
    )
    let railIdentityIcon = try section(
        removalRail,
        from: "private struct ScreenTimeTokenIdentityIcon",
        to: "#endif"
    )
    let websiteLaneIcon = try section(
        overview,
        from: "private var websiteLaneIcon: some View",
        to: "#if os(iOS)"
    )

    try requireContains(favicon, "https://www.google.com/s2/favicons", "Website icons must still prefer real favicons.")
    try requireContains(websiteFallback, "if let brand", "Known website brands must keep brand-colored fallbacks.")
    try requireContains(websiteFallback, "WebsiteDomainInitialIcon(", "Unknown or loading websites must fall back to a quiet initial tile.")
    try require(
        !websiteFallback.contains("Image(systemName: ReFocusIconography.Website.policy)") &&
            !websiteFallback.contains("else if style == .bare"),
        "Unknown website fallback must not become another repeated globe/policy glyph."
    )
    try requireContains(initialIcon, "Text(initials.isEmpty ? \"?\" : initials)", "Unknown website fallback must show domain initials.")
    try requireContains(initialIcon, ".fill(DesignSystem.Colors.backgroundSubtle)", "Unknown website fallback must stay neutral instead of adding a new color system.")
    try requireContains(initialIcon, "WebsiteDomainNormalizer.host(from: domain)", "Initials must use the same cleaned host as brand matching.")
    try requireContains(favicon, "private enum WebsiteDomainNormalizer", "Website fallback and brand matching must share one domain normalizer.")

    try require(
        screenTimeIcon.contains("Label(token)") &&
            screenTimeIcon.contains(".labelStyle(.iconOnly)") &&
            screenTimeIcon.contains("private func tokenIcon") &&
            !screenTimeTokenWrapper.contains(".strokeBorder(") &&
            !screenTimeTokenWrapper.contains(".background {"),
        "Selected iOS Screen Time tokens must use Apple's native token artwork without a custom badge frame."
    )
    try require(
        railIdentityIcon.contains("FamilyControls labels already draw real app/category/site artwork") &&
            railIdentityIcon.contains("content()") &&
            !railIdentityIcon.contains(".strokeBorder(") &&
            !railIdentityIcon.contains(".background {"),
        "The removable app/site selection rail must keep native token icons unframed."
    )

    try require(
        websiteLaneIcon.contains("ReFocusTargetMark(kind: .websites, size: 34") &&
            !websiteLaneIcon.contains("WebsiteFaviconObjectPreview(") &&
            !websiteLaneIcon.contains("websiteLaneDomains"),
        "The Blocks overview Sites lane is a category row and must not borrow a saved-site favicon. Real favicons stay on concrete saved-site rows."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Opal Calm Object Icon Identity", "Ledgers must record this object-icon pass.")
        try requireContains(ledger, "VerifyOpalCalmObjectIconIdentityContract.swift", "Ledgers must mention the object-icon verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/c0b051d5-2500-4705-9da8-786d6eab1c80", "Ledgers must cite the inspected Opal app-limit reference.")
        try requireContains(ledger, "https://mobbin.com/screens/5dae6b78-7ae1-4a1a-8304-67f568f32047", "Ledgers must cite the inspected Opal focus-session reference.")
        try requireContains(ledger, "https://mobbin.com/screens/c8e849ba-7d00-41b8-992e-2b0682397dec", "Ledgers must cite the inspected Calm settings reference.")
        try requireContains(ledger, "source/build", "Ledgers must keep physical blocking and sync proof boundaries explicit.")
    }

    print("Opal/Calm object icon identity verified: real app/site icons stay first, selected token icons are unframed, and unknown websites fall back to quiet initials.")
} catch {
    let message = "Opal/Calm object icon identity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
