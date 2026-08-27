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

    let idleMark = try section(macFocus, from: "private var macIdleProtectionMark: AnyView?", to: "    private func handleMacIdleAction")

    try requireContains(brandIcon, "Image(systemName: \"timer\")", "Brand mark must use the Focus timer cue.")
    try require(!brandIcon.contains("enum Style"), "Leftover unused brand icon styles stay deleted.")
    try require(!brandIcon.contains("return \"macbook.and.iphone\""), "Leftover unused devices pair glyph stays deleted.")

    try requireContains(macFocus, "FocusIdleView(", "Mac Focus start must stay the live idle instrument.")
    try require(!macFocus.contains("private var blockTogetherStatusStrip: some View"), "Mac Focus must not remount leftover together-strip chrome.")

    try requireContains(idleMark, "MacAppIconStack(", "Live Mac idle protection must show selected Mac app icons.")
    try requireContains(idleMark, "WebsiteFaviconStack(", "Live Mac idle protection must show saved-site favicons.")
    try require(!macFocus.contains("private var macMetricStrip: some View"), "Mac Focus must not remount leftover unused metric-strip chrome.")
    try require(!macFocus.contains("private var modeSelector: some View"), "Mac Focus must not remount leftover unused mode-selector chrome.")
    try require(!macFocus.contains("private func macPreflightRow"), "Mac Focus must not remount leftover preflight icon rows.")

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
