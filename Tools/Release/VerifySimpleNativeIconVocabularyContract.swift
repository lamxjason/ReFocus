import Foundation

enum SimpleNativeIconVocabularyError: Error, CustomStringConvertible {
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
        throw SimpleNativeIconVocabularyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SimpleNativeIconVocabularyError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw SimpleNativeIconVocabularyError.violation("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw SimpleNativeIconVocabularyError.violation("Missing section end: \(end)")
    }
    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

func sectionFrom(_ source: String, from start: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw SimpleNativeIconVocabularyError.violation("Missing section start: \(start)")
    }
    return String(source[startRange.lowerBound...])
}

do {
    let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let awkwardIconFiles = [
        "ReFocus/Core/AppIntents/ControlCenterControls.swift",
        "ReFocus/Core/AppIntents/FocusFilterIntents.swift",
        "ReFocus/Core/AppIntents/FocusIntents.swift",
        "ReFocus/Core/LiveActivity/FocusLiveActivityView.swift",
        "ReFocus/Core/Managers/StatsManager.swift",
        "ReFocus/Core/Managers/TimerSyncManager.swift",
        "ReFocus/Core/Managers/WebsiteSyncManager.swift",
        "ReFocus/Core/Models/FocusMode.swift",
        "ReFocus/Core/Models/FocusSchedule.swift",
        "ReFocus/Core/Models/RegretWindow.swift",
        "ReFocus/Core/Models/SessionReview.swift",
        "ReFocus/DesignSystem/RichGradients.swift",
        "ReFocus/Features/RegretPrevention/RegretWindowsSettingsView.swift",
        "ReFocus/Features/Settings/SettingsView.swift",
        "ReFocus/Features/Social/FamilyPlanView.swift",
        "ReFocus/Features/Timer/FocusSessionView.swift",
        "ReFocus/Features/Timer/ScheduleEditorView.swift",
        "ReFocus/Features/Timer/ScheduleListView.swift",
        "ReFocus/Features/Timer/SessionReviewView.swift",
        "ReFocus/Platform/macOS/MacFocusView.swift"
    ]
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let brandGlyph = try section(brandIcon, from: "private var brandGlyph: some View", to: "    private var symbolName")
    let linkMark = try section(brandIcon, from: "struct ReFocusLinkMark: View", to: "struct ReFocusTargetMark: View")
    let targetMark = try section(brandIcon, from: "struct ReFocusTargetMark: View", to: "struct ReFocusTabMark: View")
    let tabMark = try sectionFrom(brandIcon, from: "struct ReFocusTabMark: View")

    try requireContains(iconography, "static let blocks = \"shield\"", "Blocks must use the plain shield symbol.")
    try requireContains(iconography, "static let websitePolicy = \"globe\"", "Website setup must use the familiar website symbol.")
    try requireContains(iconography, "static let localApps = \"square.grid.2x2\"", "Apps must use the plain native app-grid symbol.")
    try requireContains(iconography, "static let devicePair = \"macbook.and.iphone\"", "Mac+iPhone setup must use the native Mac+iPhone symbol.")
    try requireContains(iconography, "static let deviceSync = \"macbook.and.iphone\"", "Premium sync must use the native Mac+iPhone symbol.")
    try require(!iconography.contains("static let platformProtection = \"checkmark.shield\""), "Leftover unused platform-protection setup symbol stays deleted.")

    try requireContains(brandGlyph, "Image(systemName: symbolName)", "Brand glyphs must render the centralized SF Symbol vocabulary.")
    try requireContains(brandGlyph, ".symbolRenderingMode(.monochrome)", "Brand glyphs must stay monochrome.")
    try require(!brandGlyph.contains("ReFocusBlockedListGlyph("), "Brand glyphs must not render the awkward old website-list glyph.")
    try require(!brandGlyph.contains("ReFocusDevicePairGlyph("), "Brand glyphs must not render the awkward old device-pair glyph.")

    try requireContains(linkMark, "return \"globe\"", "Website-list marks must use the familiar website symbol.")
    try require(!linkMark.contains("return \"macbook.and.iphone\""), "Leftover unused devices pair glyph stays deleted.")
    try requireContains(linkMark, "return \"iphone\"", "iPhone marks must use the native iPhone symbol.")
    try requireContains(linkMark, "return \"laptopcomputer\"", "Mac marks must use the native Mac symbol.")
    try require(!linkMark.contains("ReFocusBlockedListGlyph("), "Small link marks must not use the awkward old website-list glyph.")
    try require(!linkMark.contains("ReFocusDevicePairGlyph("), "Small link marks must not use the awkward old device-pair glyph.")

    try requireContains(targetMark, "return \"square.grid.2x2\"", "Apps must use the native app-grid symbol.")
    try requireContains(targetMark, "return \"globe\"", "Website targets must use the familiar website symbol.")
    try requireContains(targetMark, "return \"shield\"", "Blocklist targets must use the native protection symbol.")
    try require(!targetMark.contains("ReFocusBlockedListGlyph("), "Small target marks must not use the awkward old website-list glyph.")

    try requireContains(tabMark, "return \"timer\"", "Focus tab must use the familiar focus mark.")
    try requireContains(tabMark, "return \"shield\"", "Blocks tab must use the familiar protection mark.")
    try requireContains(tabMark, "return \"chart.bar\"", "Activity tab must use the native activity chart symbol.")
    try requireContains(tabMark, "return \"slider.horizontal.3\"", "Settings tab must use the native sliders symbol.")
    try require(!tabMark.contains("private var focusMark"), "Focus tab must not keep the old drawn mini-glyph.")
    try require(!tabMark.contains("private var blocksMark"), "Blocks tab must not keep the old drawn mini-glyph.")
    try require(!tabMark.contains("private var statsMark"), "Activity tab must not keep the old drawn mini-glyph.")
    try require(!tabMark.contains("private var settingsMark"), "Settings tab must not keep the old drawn mini-glyph.")

    for token in ["globe.badge.chevron.backward", "iphone.and.arrow.forward", "rectangle.2.swap", "app.badge", "network.badge", "laptopcomputer.and.iphone"] {
        try require(!iconography.contains(token), "Icon vocabulary must not expose awkward token \(token).")
        try require(!brandIcon.contains(token), "Rendered icon marks must not expose awkward token \(token).")
    }

    let bannedNoveltyTokens = [
        "brain.head.profile",
        "shield.checkered",
        "calendar.badge.clock",
        "clock.badge.checkmark",
        "bolt.shield.fill",
        "stethoscope",
        "ellipsis.rectangle",
        "exclamationmark.arrow.triangle.2.circlepath",
        "Image(systemName: \"scope\")"
    ]

    for path in awkwardIconFiles {
        let text = try source(path)
        for token in bannedNoveltyTokens {
            try require(!text.contains(token), "\(path) must not reintroduce awkward or technical symbol \(token).")
        }
    }

    try requireContains(developmentStatus, "Coherent Brand Icon Vocabulary", "DEVELOPMENT_STATUS.md must record this icon vocabulary pass.")
    try requireContains(designQA, "Coherent Brand Icon Vocabulary", "DESIGN_QA.md must record this icon vocabulary pass.")
    try requireContains(mobbinReferences, "Coherent Brand Icon Vocabulary", "MOBBIN_REFERENCES.md must record the historical icon vocabulary pass.")
    try requireContains(mobbinReferences, "Current design reference rule: new wording and design-language passes use Opal and Calm only.", "Mobbin references must state the current Opal/Calm-only rule.")
    try requireContains(mobbinReferences, "App Selection Icon Clarity", "Mobbin references must record the current Opal/Calm selected-target icon pass.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7", "Mobbin references must cite the current Opal selected-object reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/ca465b6b-e0cc-4628-ac87-4dd67aa4b4be", "Mobbin references must cite the current Calm row reference.")
    try requireContains(physicalQA, "Coherent Brand Icon Vocabulary", "PHYSICAL_DEVICE_QA.md must record that this is source/design proof only.")
    try requireContains(physicalQA, "This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields", "PHYSICAL_DEVICE_QA.md must preserve the physical proof boundary.")

    print("Coherent brand icon vocabulary verified: visible marks use familiar monochrome system symbols, awkward novelty glyphs stay out of first-scan UI, Mobbin references are ledgered, and physical proof remains gated.")
} catch {
    let message = "Coherent brand icon vocabulary verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
