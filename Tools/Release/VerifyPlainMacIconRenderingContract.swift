import Foundation

enum PlainMacIconRenderingContractError: Error, CustomStringConvertible {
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
        throw PlainMacIconRenderingContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PlainMacIconRenderingContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw PlainMacIconRenderingContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw PlainMacIconRenderingContractError.violation("Missing section end: \(end)")
    }
    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let brandGlyph = try section(brandIcon, from: "private var brandGlyph: some View", to: "    private var symbolName")
    let symbolName = try section(brandIcon, from: "private var symbolName: String", to: "    private var symbolSize")
    let blockTogetherStrip = try section(macFocus, from: "private var blockTogetherStatusStrip: some View", to: "    private func blockTogetherCompactRow")
    let metricStrip = try section(macFocus, from: "private var macMetricStrip: some View", to: "    private func macStatusRow")
    let metricBlockIcon = try section(macFocus, from: "private var macMetricBlockIcon: some View", to: "    private var macProtectionPreflightPanel")
    let macStatusRow = try section(macFocus, from: "private func macStatusRow", to: "    private var macProtectionPreflightPanel")
    let macPreflightRow = try section(macFocus, from: "private func macPreflightRow", to: "    private var macPreflightRows")
    let modeSelector = try section(macFocus, from: "private var modeSelector: some View", to: "    private func macSetupAttentionStrip")
    let setupAttentionStrip = try section(macFocus, from: "private func macSetupAttentionStrip", to: "    private func macSetupRow")
    let setupRow = try section(macFocus, from: "private func macSetupRow", to: "    private func macModeTile")

    try requireContains(brandGlyph, "Image(systemName: symbolName)", "Brand mark must render the centralized plain icon vocabulary.")
    try requireContains(symbolName, "return \"timer\"", "Brand mark must use the Focus timer cue.")
    try requireContains(symbolName, "return \"macbook.and.iphone\"", "Sync brand mark must use the native Mac+iPhone cue.")
    try requireContains(symbolName, "return \"shield\"", "Protection brand mark must use the native shield cue.")
    try requireContains(symbolName, "return \"checkmark.circle\"", "Proof brand mark must use the native proof cue.")

    try requireContains(blockTogetherStrip, "ReFocusLinkMark(size: 28, tone: .idle, kind: .devices)", "Mac block-together strip must use one linked-device mark.")
    try require(!blockTogetherStrip.contains("HStack(spacing: -5)"), "Mac block-together strip must not stack website/app icons.")

    try requireContains(metricStrip, "macMetricBlockIcon", "Mac metric strip must route through the shared blocker-count icon.")
    try requireContains(metricBlockIcon, "ReFocusTargetSummaryMark(", "Mac metric strip must use one calm blocker count mark instead of a repeated icon stack.")
    try requireContains(metricBlockIcon, "count: activeBlockedAppCount + activeBlockedSiteCount", "Mac metric strip count mark must reflect selected app and website blockers.")
    try require(!metricBlockIcon.contains("macBlockListIconStack"), "Mac metric strip must not repeat selected app/site icons.")
    try requireContains(modeSelector, "icon: ReFocusIconography.Tab.blocks", "Mac setup rows must use the same plain Blocks icon as app chrome.")
    try require(!metricStrip.contains("\"shield.fill\""), "Mac metric strip must not use a filled shield icon.")
    try require(!modeSelector.contains("\"shield.fill\""), "Mac mode selector must not use a filled shield icon.")

    try requireContains(macStatusRow, "tint: Color = DesignSystem.Colors.textSecondary", "Mac status-row icons should default to secondary text, not brand color.")
    try requireContains(macStatusRow, ".font(.system(size: 13, weight: .medium))", "Mac status-row icons should use medium weight.")
    try requireContains(macPreflightRow, "row.status == .attention ? DesignSystem.Colors.warning : DesignSystem.Colors.textSecondary", "Mac preflight icons should reserve color for attention states.")

    for section in [setupAttentionStrip, setupRow] {
        try require(!section.contains(".fill(tint.opacity(0.12))"), "Mac setup rows must not render tinted icon tiles.")
        try require(!section.contains(".fill(DesignSystem.Colors.accent.opacity(0.12))"), "Mac attention rows must not render accent icon tiles.")
    }

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Plain Mac Icon Rendering", "Audit ledgers must record the plain Mac icon rendering pass.")
    }

    try requireContains(mobbinReferences, "https://mobbin.com/screens/0bdd6015-1f56-4c0d-8ad3-0915353494a3", "Mobbin references must cite the fresh Opal plain-row icon reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/4456daf8-8b90-4d01-9ade-d3378c96a2ce", "Mobbin references must cite the fresh WhatsApp monochrome-row icon reference.")
    try requireContains(physicalQA, "does **not** prove StoreKit sandbox purchase", "Physical QA must preserve the runtime-proof boundary.")

    print("Plain Mac icon rendering verified: brand/sync marks use the centralized plain icon family, Mac focus rows avoid stacked icons and colored icon tiles, Mobbin references are ledgered, and physical proof stays gated.")
} catch {
    let message = "Plain Mac icon rendering verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
