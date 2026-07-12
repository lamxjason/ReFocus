import Foundation

enum BareAppIconTreatmentContractError: Error, CustomStringConvertible {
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
let appsScreenshot = "scratch/qa/bare-app-icons-20260622/iphone17-apps-bare-icons.png"
let blocksScreenshot = "scratch/qa/bare-app-icons-20260622/iphone17-blocks-bare-icons.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw BareAppIconTreatmentContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path) else {
        throw BareAppIconTreatmentContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BareAppIconTreatmentContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let startRange = text.range(of: startToken) else {
        throw BareAppIconTreatmentContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: startRange.upperBound..<text.endIndex)?.lowerBound else {
        throw BareAppIconTreatmentContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[startRange.lowerBound..<end])
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let favicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
    let appsView = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let summaryMark = try section(
        brandIcon,
        from: "struct ReFocusTargetSummaryMark: View",
        to: "struct ReFocusPresetPackMark: View"
    )
    let targetMark = try section(
        brandIcon,
        from: "struct ReFocusTargetMark: View",
        to: "struct ReFocusTargetSummaryMark: View"
    )
    try requireContains(
        targetMark,
        "Image(systemName: symbolName)",
        "Shared app/site fallback marks must render the symbol directly."
    )
    try requireContains(
        targetMark,
        ".frame(width: size, height: size)",
        "Shared app/site fallback marks must keep a stable slot without needing a tile."
    )
    try requireNotContains(
        targetMark,
        "RoundedRectangle(",
        "Shared app/site fallback marks must not restore the fake app-icon shell."
    )
    try requireNotContains(
        targetMark,
        "backgroundSubtle",
        "Shared app/site fallback marks must not restore a gray icon background."
    )
    try requireNotContains(
        targetMark,
        "shouldUseShell",
        "Shared app/site fallback marks must not keep dormant shell logic."
    )
    try requireContains(
        summaryMark,
        "Image(systemName: symbolName)",
        "Summary marks must render the native-looking symbol directly."
    )
    try requireContains(
        summaryMark,
        ".frame(width: size, height: size)",
        "Summary marks must keep a stable slot without needing a tile."
    )
    try requireNotContains(
        summaryMark,
        "RoundedRectangle(",
        "Summary marks must not restore the gray rounded app-icon tile."
    )
    try requireNotContains(
        summaryMark,
        "DesignSystem.Colors.backgroundSubtle",
        "Summary marks must not restore the subtle gray icon background."
    )

    let fallbackRenderer = try section(
        favicon,
        from: "private struct WebsiteBrandFallbackIcon",
        to: "private struct WebsiteBrandFallback"
    )
    try requireContains(
        fallbackRenderer,
        "WebsiteDomainInitialIcon(",
        "Website fallback must use quiet domain initials when a known brand mark is unavailable."
    )
    try requireNotContains(
        fallbackRenderer,
        "Image(systemName: ReFocusIconography.Website.policy)",
        "Bare website fallback must not restore another repeated globe/policy glyph."
    )
    try requireNotContains(
        fallbackRenderer,
        "} else if style == .bare {",
        "Website fallback must not keep a separate bare-style branch that diverges from the shared initial tile."
    )

    try require(
        appsView.contains("private var appsSetupLeadingIcon: some View") &&
            appsView.contains("ReFocusScreenTimeTargetIcon(") &&
            appsView.contains("selection: blockEnforcementManager.localAppSelection.selection") &&
            !appsView.contains("ReFocusTargetMark(kind: .apps, size: 44") &&
            !appsView.contains("private var appsPlaceholderMark: some View") &&
            !appsView.contains("private var appsIconPreviewCard: some View") &&
            !appsView.contains("Text(\"Apps stay on iPhone.\")"),
        "Apps setup must use one native selected Screen Time icon when available and avoid showing a generic app-icon tile before selection."
    )

    try requireFile(appsScreenshot)
    try requireFile(blocksScreenshot)

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Bare App Icon Treatment",
            "Ledgers must record the app-icon border cleanup."
        )
        try requireContains(
            ledger,
            "Native Screen Time App Icon Treatment",
            "Ledgers must record the native selected-app icon cleanup."
        )
        try requireContains(
            ledger,
            "ReFocusScreenTimeTargetIcon",
            "Ledgers must identify the shared native Screen Time token helper."
        )
        try requireContains(
            ledger,
            "VerifyBareAppIconTreatmentContract.swift",
            "Ledgers must record the focused app-icon treatment verifier."
        )
        try requireContains(
            ledger,
            appsScreenshot,
            "Ledgers must include the fresh Apps screenshot."
        )
        try requireContains(
            ledger,
            blocksScreenshot,
            "Ledgers must include the fresh Blocks screenshot."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9",
            "Ledgers must cite the Opal selected app list reference."
        )
    }

    print("Bare app-icon treatment verified: summary marks and bare website fallbacks no longer draw gray icon tiles, and fresh screenshot/Mobbin evidence is ledgered.")
} catch {
    let message = "Bare app-icon treatment verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
