import Foundation

enum WebsiteFaviconFallbackClarityContractError: Error, CustomStringConvertible {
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
        throw WebsiteFaviconFallbackClarityContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw WebsiteFaviconFallbackClarityContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw WebsiteFaviconFallbackClarityContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteFaviconFallbackClarityContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

do {
    let favicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let fallback = try section(favicon, from: "case .failure, .empty:", to: "@unknown default:")
    let fallbackRenderer = try section(favicon, from: "private struct WebsiteBrandFallbackIcon", to: "private struct WebsiteBrandFallback")
    try requireContains(
        fallback,
        "WebsiteBrandFallbackIcon(domain: domain, size: size, style: style)",
        "Website favicon loading failures must route through the shared fallback renderer."
    )
    try requireContains(
        fallbackRenderer,
        "WebsiteDomainInitialIcon(",
        "Website favicon fallback must use quiet domain initials instead of a repeated policy glyph."
    )
    try requireContains(
        fallbackRenderer,
        "DesignSystem.Colors.backgroundSubtle",
        "Framed website favicon fallback styles must keep the quiet paper surface."
    )
    try requireContains(
        fallbackRenderer,
        "Text(initials.isEmpty ? \"?\" : initials)",
        "Bare website favicon fallback must use the same domain-initial renderer."
    )
    try requireContains(
        fallbackRenderer,
        ".frame(width: size, height: size)",
        "Bare website favicon fallback must reserve the same stable icon slot."
    )
    try requireNotContains(
        fallbackRenderer,
        "} else if style == .bare {",
        "Bare website favicon fallback must not keep a separate policy-glyph branch."
    )
    try requireNotContains(
        fallbackRenderer,
        "Image(systemName: ReFocusIconography.Website.policy)",
        "Website favicon fallback must not restore another repeated globe/policy glyph."
    )
    try requireNotContains(
        favicon,
        "private var fallbackColor",
        "Website favicon fallback must not hash domains into extra colors."
    )

    let macAddField = try section(macWebsites, from: "private var addWebsiteSection: some View", to: "// MARK: - Empty State")
    try requireContains(
        macAddField,
        "Text(\"website.com\")",
        "Mac add-site field must draw its own readable placeholder."
    )
    try requireContains(
        macAddField,
        ".foregroundStyle(DesignSystem.Colors.textSecondary)",
        "Mac add-site placeholder must use the product text-secondary color."
    )
    try requireContains(
        macAddField,
        "TextField(\"website.com\", text: $newWebsite)",
        "Mac add-site field must keep a native placeholder label for accessibility and compatibility."
    )
    try requireContains(
        macAddField,
        ".opacity(newWebsite.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.04 : 1)",
        "Mac add-site field must keep the native field focusable without letting its faint placeholder dominate."
    )

    let sharedActionColor = try section(sharedWebsites, from: "private var websiteBlockingTestColor: Color", to: "private var websiteBlockingTestTitle: String")
    let macActionColor = try section(macWebsites, from: "private var websiteBlockingTestColor: Color", to: "private var websiteBlockingTestTitle: String")
    try requireContains(
        sharedActionColor,
        "if !platformProtectionIsReady {\n            return DesignSystem.Colors.textSecondary\n        }",
        "Shared Websites setup row must be neutral in normal setup states."
    )
    try requireContains(
        macActionColor,
        "if !networkManager.isEnabled {\n            return DesignSystem.Colors.textSecondary\n        }",
        "Mac Websites setup row must be neutral in normal setup states."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Website Favicon Fallback Clarity",
            "Ledgers must record the Mobbin-backed favicon/input clarity pass."
        )
    }
    try requireContains(
        mobbinReferences,
        "Current design reference rule: new wording and design-language passes use Opal and Calm only.",
        "Mobbin references must state the current Opal/Calm-only rule."
    )
    try requireContains(
        mobbinReferences,
        "App Selection Icon Clarity",
        "Mobbin references must record the current selected-target icon clarity pass."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf",
        "Mobbin references must cite the inspected Opal setup row reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/42c77c83-ef4f-4b95-8cbe-176270918860",
        "Mobbin references must cite the inspected Opal blocker category reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/ca465b6b-e0cc-4628-ac87-4dd67aa4b4be",
        "Mobbin references must cite the inspected Calm row reference."
    )

    print("Website favicon fallback clarity verified: saved-site fallback icons are calm, Mac add-site placeholder is readable, and setup rows stay neutral before real blocking is active.")
} catch {
    let message = "Website favicon fallback clarity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
