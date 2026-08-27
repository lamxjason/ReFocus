import Foundation

enum FriendlyIconVocabularyError: Error, CustomStringConvertible {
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
        throw FriendlyIconVocabularyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FriendlyIconVocabularyError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func requireFileExists(_ path: String, _ message: String) throws {
    let url = root.appendingPathComponent(path)
    try require(FileManager.default.fileExists(atPath: url.path), message)
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw FriendlyIconVocabularyError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw FriendlyIconVocabularyError.missingContract("Missing section end: \(end)")
    }
    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let targetMark = try section(
        brandIcon,
        from: "struct ReFocusTargetMark: View",
        to: "struct ReFocusTargetSummaryMark: View"
    )
    let auditedFiles = [
        "ReFocus/App/ContentView.swift",
        "ReFocus/Features/Apps/BlocksOverviewView.swift",
        "ReFocus/Features/Stats/StatsView.swift",
        "ReFocus/Features/Timer/FocusSessionView.swift",
        "ReFocus/Features/Websites/WebsiteListView.swift",
        "ReFocus/Features/Settings/SettingsView.swift",
        "ReFocus/Platform/macOS/MacFocusView.swift",
        "ReFocus/Platform/macOS/MacWebsitesView.swift"
    ]
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(iconography, "static let focus = \"timer\"", "Focus should use the familiar timer cue instead of a media/play icon.")
    try requireContains(iconography, "static let blocks = \"shield\"", "Blocks should use a plain shield, not a heavy filled lock or debug symbol.")
    try requireContains(iconography, "static let stats = \"chart.bar\"", "Activity should use a quiet activity cue instead of a noisy trend chart.")
    try requireContains(iconography, "static let settings = \"slider.horizontal.3\"", "Settings should use a simple controls cue instead of a generic gear.")
    try requireContains(iconography, "static let localApps = \"square.grid.2x2\"", "Apps should use a literal app-grid cue.")
    try requireContains(iconography, "static let websitePolicy = \"globe\"", "Website setup should use a familiar website cue.")
    try requireContains(iconography, "static let devicePair = \"macbook.and.iphone\"", "Mac/iPhone setup should use the plain native Mac+iPhone cue.")
    try requireContains(iconography, "static let diagnostics = \"gearshape\"", "Website diagnostics should use a plain settings metaphor.")
    try requireContains(iconography, "static let networkSetup = \"shield\"", "Website setup should use a protection cue, not a dense network glyph.")
    try requireContains(iconography, "static let networkFilter = \"shield.fill\"", "Website filtering should use a shield, not a dense network badge.")
    try require(
        targetMark.contains("Image(systemName: symbolName)") &&
            targetMark.contains(".frame(width: size, height: size)") &&
            !targetMark.contains("RoundedRectangle(") &&
            !targetMark.contains("private var isCompact") &&
            !targetMark.contains("shouldUseShell"),
        "Target marks must render compact and large instances without boxed icon tiles."
    )
    try requireContains(brandIcon, "return \"globe\"", "Website-list and website target marks should use the familiar website symbol.")
    try requireContains(brandIcon, "return \"square.grid.2x2\"", "App target marks should use the familiar app-grid symbol.")
    try requireContains(brandIcon, "return \"timer\"", "Focus tab mark should be a simple timer cue.")
    try requireContains(brandIcon, "return \"shield\"", "Blocks tab mark should be a plain shield.")
    try requireContains(brandIcon, "return \"slider.horizontal.3\"", "Settings tab mark should be a familiar controls cue.")
    try requireContains(brandIcon, ".symbolRenderingMode(.monochrome)", "Shared product marks should render as one-color icons.")

    let bannedCoreTokens = [
        "app.badge",
        "network.badge",
        "person.crop.circle.badge",
        "checkmark.icloud",
        "exclamationmark.icloud",
        "waveform.path.ecg",
        "stethoscope",
        "shield.lefthalf",
        "calendar.badge",
        "link.badge",
        "rectangle.stack.badge",
        "rectangle.2.swap",
        "barcode.viewfinder",
        "laptopcomputer.and.iphone",
        "questionmark.diamond"
    ]

    for path in auditedFiles {
        let text = try source(path)
        for token in bannedCoreTokens {
            try require(!text.contains(token), "\(path) must not use awkward or technical icon token \(token) in audited core surfaces.")
        }
    }

    for token in bannedCoreTokens {
        try require(!iconography.contains(token), "ReFocusIconography.swift must not expose awkward or technical icon token \(token).")
    }

    let screenshotPaths = [
        "scratch/qa/friendly-icon-vocabulary-20260617/ios-focus.png",
        "scratch/qa/friendly-icon-vocabulary-20260617/ios-websites-unpaid.png",
        "scratch/qa/friendly-icon-vocabulary-20260617/ios-apps.png",
        "scratch/qa/friendly-icon-vocabulary-20260617/ios-settings.png",
        "scratch/qa/friendly-icon-vocabulary-20260617/ios-connected-devices.png",
        "scratch/qa/friendly-icon-vocabulary-20260617/mac-focus.png",
        "scratch/qa/friendly-icon-vocabulary-20260617/mac-websites.png",
        "scratch/qa/friendly-icon-vocabulary-20260617/mac-settings-connected-devices.png"
    ]

    for path in screenshotPaths {
        try requireFileExists(path, "Friendly icon screenshot evidence must exist at \(path).")
        try require(
            designQA.contains(path) || developmentStatus.contains(path) || physicalQA.contains(path),
            "Friendly icon screenshot evidence must be ledgered: \(path)."
        )
    }

    try requireContains(developmentStatus, "Friendly Icon Vocabulary Reset", "DEVELOPMENT_STATUS.md must record this friendly icon pass.")
    try requireContains(designQA, "Friendly Icon Vocabulary Reset", "DESIGN_QA.md must record this friendly icon pass.")
    try requireContains(mobbinReferences, "Friendly Icon Vocabulary Reset", "MOBBIN_REFERENCES.md must record this friendly icon pass.")
    try requireContains(physicalQA, "Friendly Icon Vocabulary Reset", "PHYSICAL_DEVICE_QA.md must record that this is source/design proof, not physical blocking proof.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/db6da897-5e60-4ca6-b4a3-f870b1a071ef", "Mobbin references must cite the Opal Blocks icon hierarchy reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/0d8f5285-5ed9-4da5-87b1-02bda0c8f5d7", "Mobbin references must cite the WhatsApp settings row icon reference.")

    print("Friendly icon vocabulary verified: core ReFocus surfaces use a coherent system-symbol family plus plain utility icons, compact sidebars avoid boxed target marks, Mobbin references are ledgered, and iOS/macOS screenshot evidence exists.")
} catch {
    let message = "Friendly icon vocabulary verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
