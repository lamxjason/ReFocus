import Foundation

enum CalmIconFamilyContractError: Error, CustomStringConvertible {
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
        throw CalmIconFamilyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw CalmIconFamilyContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw CalmIconFamilyContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw CalmIconFamilyContractError.missingContract("Missing section end: \(end)")
    }
    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

func sectionFrom(_ source: String, from start: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw CalmIconFamilyContractError.missingContract("Missing section start: \(start)")
    }
    return String(source[startRange.lowerBound...])
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let apps = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let linkMark = try section(brandIcon, from: "struct ReFocusLinkMark: View", to: "struct ReFocusTargetMark: View")
    let targetMark = try section(brandIcon, from: "struct ReFocusTargetMark: View", to: "struct ReFocusTabMark: View")
    let tabMark = try sectionFrom(brandIcon, from: "struct ReFocusTabMark: View")
    let tabVocabulary = try section(iconography, from: "enum Tab", to: "    enum Setup")

    try require(!brandIcon.contains("private struct ReFocusBlockedListGlyph"), "The icon system must not keep the old fussy website-list drawing helper.")
    try require(!brandIcon.contains("private struct ReFocusDevicePairGlyph"), "The icon system must not keep the old miniature device-pair drawing helper.")
    try requireContains(linkMark, "return \"globe\"", "Website-list summary marks must use the familiar website mark.")
    try require(!linkMark.contains("return \"macbook.and.iphone\""), "Leftover unused devices pair glyph stays deleted.")
    try requireContains(linkMark, "return \"iphone\"", "iPhone summary marks must use the native iPhone symbol.")
    try requireContains(linkMark, "return \"laptopcomputer\"", "Mac summary marks must use the native Mac symbol.")
    try require(!linkMark.contains("ReFocusBlockedListGlyph("), "Website-list summary marks must not use the fussy drawn list glyph.")
    try require(!linkMark.contains("ReFocusDevicePairGlyph("), "Device/link marks must not use miniature drawn device art in first-scan UI.")
    try requireContains(targetMark, "return \"globe\"", "Website target marks must use the familiar website mark.")
    try requireContains(targetMark, "return \"shield\"", "Blocklist marks must use the native shield mark.")
    try require(!targetMark.contains("ReFocusBlockedListGlyph("), "Small target marks must not use the fussy custom blocked-list glyph.")

    try requireContains(tabMark, "return \"timer\"", "Focus tab must use the calm timer icon.")
    try requireContains(tabMark, "return \"shield\"", "Blocks tab must use the calm outline shield icon.")
    try requireContains(tabMark, "return \"chart.bar\"", "Activity tab must use the calm activity icon.")
    try requireContains(tabMark, "return \"slider.horizontal.3\"", "Settings tab must use the calm controls icon.")
    try require(!tabMark.contains("lock.fill"), "Blocks tab must not use a heavy filled lock.")
    try require(!tabMark.contains("gearshape.fill"), "Settings tab must not use a heavy filled gear.")
    try require(!tabMark.contains("private var focusMark"), "Focus tab must not keep the old custom drawn tab glyph.")
    try require(!tabMark.contains("private var blocksMark"), "Blocks tab must not keep the old custom drawn tab glyph.")
    try require(!tabMark.contains("private var statsMark"), "Activity tab must not keep the old custom drawn tab glyph.")
    try require(!tabMark.contains("private var settingsMark"), "Settings tab must not keep the old custom drawn tab glyph.")
    try requireContains(tabVocabulary, "static let focus = \"timer\"", "Fallback Focus tab vocabulary must match the calm icon family.")
    try requireContains(tabVocabulary, "static let blocks = \"shield\"", "Fallback Blocks tab vocabulary must match the calm icon family.")
    try requireContains(tabVocabulary, "static let stats = \"chart.bar\"", "Fallback Activity tab vocabulary must match the calm icon family.")
    try requireContains(tabVocabulary, "static let settings = \"slider.horizontal.3\"", "Fallback Settings tab vocabulary must match the calm icon family.")

    try requireContains(settings, "ReFocusTargetMark(kind: .websites, size: 30", "Connected Devices website row must use the blocked-list mark.")
    try require(!settings.contains("Image(systemName: ReFocusIconography.Website.policy)"), "Connected Devices must not show a raw Safari compass for the website row.")
    try requireContains(apps, "private var appsInlineAction: some View", "iOS Apps must keep one text-first primary selection action.")
    try requireContains(apps, "Text(appsInlineActionTitle)", "iOS Apps primary action must stay text-first.")
    try require(!apps.contains("private var appsScopeStrip: some View"), "iOS Apps must not restore the compact local-app/site scope strip.")
    try require(!apps.contains("private func appScopePill"), "iOS Apps must not restore explanatory app/site scope pills.")
    try require(!apps.contains("private var appsIconPreviewCard: some View"), "iOS Apps must not restore a duplicate empty Choose apps row.")
    try requireContains(macApps, "Apps are picked on Mac. Sites can appear on Mac and iPhone.", "macOS Apps must keep the local-app/shared-site distinction in one calm header sentence.")
    try require(!macApps.contains("private var macAppsScopeStrip: some View"), "macOS Apps must not restore the compact local-app/site scope strip.")
    try require(!macApps.contains("private func macAppScopePill"), "macOS Apps must not restore explanatory scope pills above the app list.")

    let screenshotPaths = [
        "scratch/qa/calm-icon-family-20260617/ios-focus.png",
        "scratch/qa/calm-icon-family-20260617/ios-apps.png",
        "scratch/qa/calm-icon-family-20260617/ios-websites-unpaid.png",
        "scratch/qa/calm-icon-family-20260617/ios-connected-devices.png",
        "scratch/qa/calm-icon-family-20260617/mac-apps.png",
        "scratch/qa/calm-icon-family-20260617/mac-connected-devices.png"
    ]

    for path in screenshotPaths {
        try require(
            FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path),
            "Missing calm icon family screenshot evidence: \(path)."
        )
        let absolutePath = root.appendingPathComponent(path).path
        try require(
            developmentStatus.contains(absolutePath) ||
                designQA.contains(absolutePath) ||
                physicalQA.contains(absolutePath),
            "Calm icon family screenshot evidence must be ledgered: \(absolutePath)."
        )
    }

    try requireContains(developmentStatus, "Calm Icon Family Follow-Up", "DEVELOPMENT_STATUS.md must record the calm icon family follow-up.")
    try requireContains(developmentStatus, "VerifyCalmIconFamilyContract.swift", "DEVELOPMENT_STATUS.md must mention this verifier.")
    try requireContains(designQA, "Calm Icon Family Follow-Up", "DESIGN_QA.md must record the calm icon family follow-up.")
    try requireContains(designQA, "VerifyCalmIconFamilyContract.swift", "DESIGN_QA.md must mention this verifier.")
    try requireContains(mobbinReferences, "Calm Icon Family Follow-Up", "MOBBIN_REFERENCES.md must record the calm icon family Mobbin references.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2", "Mobbin references must cite WhatsApp Linked Devices.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce", "Mobbin references must cite WhatsApp linked-device rows.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/e2ed8b97-5b1c-4f67-9503-498745d4ec38", "Mobbin references must cite Opal focus setup.")
    try requireContains(physicalQA, "Calm Icon Family Follow-Up", "PHYSICAL_DEVICE_QA.md must record that the calm icon family pass is not physical runtime proof.")
    try requireContains(physicalQA, "This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields", "PHYSICAL_DEVICE_QA.md must preserve the physical proof boundary.")

    print("Calm icon family verified: small marks use the coherent system-symbol family, primary tabs stay quiet, screenshots/Mobbin evidence are ledgered, and physical proof remains gated.")
} catch {
    let message = "Calm icon family verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
