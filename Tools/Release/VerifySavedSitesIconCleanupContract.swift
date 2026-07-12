import Foundation

enum SavedSitesIconCleanupContractError: Error, CustomStringConvertible {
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
        throw SavedSitesIconCleanupContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SavedSitesIconCleanupContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw SavedSitesIconCleanupContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw SavedSitesIconCleanupContractError.violation("Missing section end: \(end)")
    }
    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let linkMark = try section(
        brandIcon,
        from: "struct ReFocusLinkMark: View",
        to: "struct ReFocusTargetMark: View"
    )
    let targetMark = try section(
        brandIcon,
        from: "struct ReFocusTargetMark: View",
        to: "struct ReFocusPresetPackMark: View"
    )
    let presetMark = try section(
        brandIcon,
        from: "struct ReFocusPresetPackMark: View",
        to: "struct ReFocusTabMark: View"
    )

    try require(!brandIcon.contains("private struct ReFocusBlockedListGlyph"), "The icon system must not keep the fussy drawn saved-sites glyph helper.")
    try require(!brandIcon.contains("private struct ReFocusDevicePairGlyph"), "The icon system must not keep the miniature drawn device-pair helper.")

    try requireContains(linkMark, "return \"globe\"", "Website-list summary marks must use the calmer website mark.")
    try require(!linkMark.contains("ReFocusBlockedListGlyph("), "Website-list summary marks must not re-enable the fussy drawn saved-sites glyph.")
    try requireContains(targetMark, "return \"globe\"", "Website target marks must use the calmer website mark.")
    try require(!targetMark.contains("case .websites:\n            ReFocusBlockedListGlyph"), "Website target marks must not use the fussy drawn saved-sites glyph.")

    try require(!presetMark.contains("WebsiteFaviconStack("), "Starter preset marks must not repeat app/site logos from the pack domains.")
    try require(!presetMark.contains("Text(\"+\\(domains.count - 1)\")"), "Starter preset marks must not put a second count beside the category mark.")
    try requireContains(presetMark, ".frame(width: size, height: size)", "Starter preset marks should stay one fixed-width symbol; the row subtitle owns the count.")
    try requireContains(presetMark, "DesignSystem.Colors.textPrimary", "Starter preset symbols should stay neutral instead of becoming another colored brand mark.")
    try requireContains(presetMark, "return \"timer\"", "Deep Work preset fallback should use the same plain focus-timer language as the rest of the app.")
    try requireContains(presetMark, "return \"bubble.left\"", "Social preset fallback should use one simple conversational outline symbol instead of a busy message pair.")
    try requireContains(presetMark, "return \"play.rectangle\"", "Entertainment preset fallback should use an outline media symbol instead of a heavy filled tile.")
    try require(!presetMark.contains("return \"message.fill\""), "Preset icons must not regress to the old filled message symbol.")
    try require(!presetMark.contains("return \"play.rectangle.fill\""), "Preset icons must not regress to the old filled media symbol.")

    for (name, source) in [("iOS Websites", websiteList), ("macOS Websites", macWebsites)] {
        try requireContains(source, "ReFocusPresetPackMark(packID: preset.id, domains: preset.domains, size: 26)", "\(name) starter rows must keep the shared neutral category mark.")
        try requireContains(source, "domains: recentlyAppliedPresetPack?.domains ?? []", "\(name) preset-applied receipt must summarize the saved preset domains with the same neutral pack mark.")
        try require(!source.contains("presetDomainIconStack"), "\(name) must not keep the repeated preset favicon-stack helper.")
    }

    let screenshotPaths = [
        "scratch/qa/saved-sites-icon-cleanup-20260617/ios-websites-unpaid.png",
        "scratch/qa/saved-sites-icon-cleanup-20260617/ios-sync-signin-recovery.png",
        "scratch/qa/saved-sites-icon-cleanup-20260617/ios-connected-devices.png"
    ]

    for path in screenshotPaths {
        let absolutePath = root.appendingPathComponent(path).path
        try require(FileManager.default.fileExists(atPath: absolutePath), "Missing saved-sites icon cleanup screenshot evidence: \(path).")
        try require(
            developmentStatus.contains(absolutePath) &&
                designQA.contains(absolutePath) &&
                physicalQA.contains(absolutePath),
            "Saved-sites icon cleanup screenshot evidence must be ledgered: \(absolutePath)."
        )
    }

    try requireContains(developmentStatus, "Saved-Sites Icon Cleanup", "DEVELOPMENT_STATUS.md must record the saved-sites icon cleanup.")
    try requireContains(developmentStatus, "VerifySavedSitesIconCleanupContract.swift", "DEVELOPMENT_STATUS.md must mention this verifier.")
    try requireContains(designQA, "Saved-Sites Icon Cleanup", "DESIGN_QA.md must record the saved-sites icon cleanup.")
    try requireContains(designQA, "VerifySavedSitesIconCleanupContract.swift", "DESIGN_QA.md must mention this verifier.")
    try requireContains(mobbinReferences, "Saved-Sites Icon Cleanup", "MOBBIN_REFERENCES.md must record the saved-sites icon cleanup Mobbin references.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/c355b42f-3141-4e99-baf4-4e0c1f04ed75", "Mobbin references must cite the inspected Opal focus-session reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f", "Mobbin references must cite the inspected Opal setup-row reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a", "Mobbin references must cite the inspected WhatsApp linked-devices reference.")
    try requireContains(physicalQA, "Saved-Sites Icon Cleanup", "PHYSICAL_DEVICE_QA.md must record that this is not signed-device proof.")
    try requireContains(physicalQA, "This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields", "PHYSICAL_DEVICE_QA.md must preserve the physical proof boundary.")

    print("Saved-sites icon cleanup verified: website marks use the saved-list treatment, preset icons are calmer, Mobbin references and screenshots are ledgered, and physical proof remains gated.")
} catch {
    let message = "Saved-sites icon cleanup verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
