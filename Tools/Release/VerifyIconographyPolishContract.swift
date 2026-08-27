import Foundation

enum IconographyPolishError: Error, CustomStringConvertible {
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
        throw IconographyPolishError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw IconographyPolishError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

do {
    let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let appIconManifest = try source("ReFocus/Assets.xcassets/AppIcon.appiconset/Contents.json")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(iconography, "enum ReFocusIconography", "Design system must expose a semantic ReFocusIconography namespace.")
    try requireContains(iconography, "enum Tab", "Iconography must keep a named fallback tab vocabulary.")
    try requireContains(iconography, "enum Setup", "Iconography must include setup/proof symbols, not only tab symbols.")
    try requireContains(iconography, "static let websitePolicy = \"globe\"", "Website policy symbol must use a familiar website cue.")
    try requireContains(iconography, "static let localApps = \"square.grid.2x2\"", "Local app target symbol must use a plain native app tile.")
    try requireContains(iconography, "static let devicePair = \"macbook.and.iphone\"", "Paid sync setup should use the plain native Mac+iPhone cue.")
    try require(!iconography.contains("static let runtimeProof = \"checkmark.circle\""), "Leftover unused runtime-proof setup symbol stays deleted.")
    try require(!iconography.contains("static let platformProtection = \"checkmark.shield\""), "Leftover unused platform-protection setup symbol stays deleted.")

    try require(!brandIcon.contains("case protection"), "Leftover unused protection brand style stays deleted.")
    try require(!brandIcon.contains("case proof"), "Leftover unused proof brand style stays deleted.")
    try require(!brandIcon.contains("enum Style"), "Leftover unused brand icon styles stay deleted.")
    try require(!brandIcon.contains("private var syncRing"), "Shared brand marks must not regress to decorative split-ring sync badges.")
    try require(!brandIcon.contains("Circle()\n                .trim"), "Shared brand marks must not use trimmed circle ornaments around simple symbols.")
    try requireContains(brandIcon, "\"timer\"", "Brand icon is the live timer mark.")
    try requireContains(brandIcon, "struct ReFocusLinkMark", "Design system should include a custom linked-device mark for paid sync surfaces.")
    try requireContains(brandIcon, "case websiteList", "Shared sync mark must distinguish website-list surfaces from device-linking surfaces.")
    try require(!brandIcon.contains("case devices"), "Leftover unused devices pair glyph stays deleted.")
    try requireContains(brandIcon, "case iphone", "Shared sync mark must distinguish this iPhone from website-list surfaces.")
    try requireContains(brandIcon, "case mac", "Shared sync mark must distinguish this Mac from website-list surfaces.")
    try requireContains(brandIcon, "return \"globe\"", "Website-list summary marks should use the familiar website mark.")
    try requireContains(brandIcon, "struct ReFocusTargetMark", "Design system should include custom target marks for blocklist surfaces.")
    try requireContains(brandIcon, "struct ReFocusTabMark", "Design system should include custom tab marks for the primary app chrome.")
    try requireContains(brandIcon, "case focus", "Custom tab mark should include the Focus treatment.")
    try requireContains(brandIcon, "case blocks", "Custom tab mark should include the Blocks treatment.")
    try requireContains(brandIcon, "case stats", "Custom tab mark should include the Activity treatment.")
    try requireContains(brandIcon, "case settings", "Custom tab mark should include the Settings treatment.")
    try requireContains(brandIcon, "return \"globe\"", "Target mark should use the readable website mark.")
    try requireContains(brandIcon, "return \"square.grid.2x2\"", "Target mark should use the readable app-grid mark for local apps.")
    try require(!brandIcon.contains("return \"app.badge\""), "Target marks must not regress to the awkward badged app symbol.")
    try require(!iconography.contains(".badge"), "Primary iconography vocabulary must not use badged SF Symbols.")
    try require(!iconography.contains("waveform.path.ecg"), "Primary iconography vocabulary must not use technical waveform/proof symbols.")
    try require(!iconography.contains("stethoscope"), "Primary iconography vocabulary must not use medical diagnostics symbols.")
    try require(!iconography.contains("checkmark.icloud"), "Primary iconography vocabulary must not use iCloud status badges.")
    try require(!iconography.contains("exclamationmark.icloud"), "Primary iconography vocabulary must not use iCloud warning badges.")
    try requireContains(designSystem, "static let background = Color(hex: \"0B0C0F\")", "Design system must keep the dark calm ReFocus surface color.")
    try requireContains(designSystem, "static let brand = Color(hex: \"F2F3F7\")", "Design system must keep the light ReFocus brand anchor.")
    try requireContains(designSystem, "static let accent = Color(hex: \"F2F3F7\")", "Design system must keep the light ReFocus action color.")
    try requireContains(designSystem, "static let info = Color(hex: \"8B919E\")", "Design system must keep the restrained steel sync/proof color.")
    try require(!designSystem.contains("static let pearSignal"), "Leftover unused pearSignal stays deleted.")
    try require(!designSystem.contains("static let tideSignal"), "Leftover unused tideSignal stays deleted.")
    try require(!designSystem.contains("static let inkLine"), "Leftover unused inkLine stays deleted.")
    try requireContains(designSystem, "static let caution = sunSignal", "Design system must keep the warmer repair color.")
    try require(!brandIcon.contains("private func corner"), "Focus tab mark must not regress to abstract corner/plus shapes.")
    try require(!brandIcon.contains("ReFocusBlockedListGlyph(size: size * 0.70"), "Shared sync marks must not regress to fussy mini drawn list glyphs.")
    try require(!brandIcon.contains("globe.badge.chevron.backward"), "Icon system must not regress to the awkward chevron-saved-list symbol.")
    try require(!brandIcon.contains("iphone.and.arrow.forward"), "Icon system must not regress to the awkward iPhone-arrow symbol.")
    try require(!brandIcon.contains("laptopcomputer.and.iphone"), "Icon system must not regress to the older busy laptop/iPhone symbol.")
    try require(!iconography.contains("desktopcomputer"), "Primary iconography vocabulary must not use monitor art for Mac or sync.")

    try requireContains(contentView, "private struct ReFocusTabRail", "Main iOS shell must use the custom ReFocus tab rail.")
    try requireContains(contentView, "ReFocusTabMark(kind: item.mark", "Main tab rail must render the custom ReFocus tab marks.")
    try requireContains(contentView, "private var sidebarMark: some View", "macOS sidebar must render custom ReFocus sidebar marks.")
    try requireContains(contentView, "ReFocusTargetMark(kind: .websites", "macOS Websites sidebar item must use the custom saved-site mark.")
    try require(!contentView.contains("Image(systemName: section.icon)"), "macOS sidebar must not render generic section SF Symbols.")
    try require(!contentView.contains("var icon: String {\n            switch self {\n            case .focus: return \"scope\""), "macOS section model must not keep the old generic sidebar icon map.")
    try requireContains(contentView, "Item(id: 0, title: \"Focus\", mark: .focus)", "Main Focus tab must use the custom aperture mark.")
    try requireContains(contentView, "Item(id: 1, title: \"Blocks\", mark: .blocks)", "Main Blocks tab must use the custom protection mark.")
    try requireContains(contentView, "Item(id: 2, title: \"Activity\", mark: .stats)", "Main Activity tab must use the custom progress mark.")
    try requireContains(contentView, "Item(id: 3, title: \"Settings\", mark: .settings)", "Main Settings tab must use the custom controls mark.")
    try requireContains(contentView, "private var tabContent: some View", "The iOS shell must own tab content without relying on stock tab chrome.")
    try require(!contentView.contains("TabView(selection: $selectedTab)"), "Main iOS shell must not use the stock TabView tab bar.")
    try require(!contentView.contains("Label(\"Focus\", systemImage:"), "Main Focus tab must not render a generic system tab icon.")
    try require(!contentView.contains("Label(\"Blocks\", systemImage:"), "Main Blocks tab must not render a generic system tab icon.")
    try require(!contentView.contains("Label(\"Activity\", systemImage:"), "Main Activity tab must not render a generic system tab icon.")
    try require(!contentView.contains("Item(id: 2, title: \"Stats\""), "Main tab label must not regress from Activity to Stats.")
    try require(!contentView.contains("Label(\"Settings\", systemImage:"), "Main Settings tab must not render a generic system tab icon.")
    try require(!contentView.contains("Label(\"Focus\", systemImage: \"scope\")"), "Main Focus tab must not use the old generic scope symbol.")
    try require(!iconography.contains("static let focus = \"timer.circle.fill\""), "Main Focus tab must not regress to the generic timer-circle symbol.")
    try require(!contentView.contains("Label(\"Blocks\", systemImage: \"firewall\")"), "Main Blocks tab must not use the old generic firewall symbol.")
    try require(!iconography.contains("static let blocks = \"shield.checkered\""), "Main Blocks tab must not regress to the generic checkered shield symbol.")
    try require(!contentView.contains("Label(\"Activity\", systemImage: \"chart.xyaxis.line\")"), "Main Activity tab must not use the old generic chart symbol.")
    try require(!iconography.contains("static let stats = \"chart.line.uptrend.xyaxis\""), "Main Activity tab must not regress to the generic trend chart symbol.")
    try require(!iconography.contains("static let blocks = \"lock.fill\""), "Main Blocks tab must not regress to the heavy filled lock symbol.")
    try require(!iconography.contains("static let settings = \"gearshape.fill\""), "Main Settings tab must not regress to the heavy filled gear symbol.")
    try require(!contentView.contains("Label(\"Settings\", systemImage: \"gearshape.2\")"), "Main Settings tab must not regress to the old double-gear symbol.")
    try require(!iconography.contains("static let settings = \"gearshape.2\""), "Main Settings tab must not regress to the double-gear symbol.")

    try require(!contentView.contains("ReFocusIconography.Setup.policyPlan"), "Leftover unused first-run setup symbols stay deleted.")
    try require(!contentView.contains("ReFocusIconography.Setup.paidSync"), "Leftover unused first-run paid-sync symbol stays deleted.")
    try require(!contentView.contains("ReFocusIconography.Setup.screenTime"), "Leftover unused first-run Screen Time symbol stays deleted.")
    try require(!contentView.contains("ReFocusIconography.Setup.runtimeProof"), "Leftover unused first-run runtime-proof symbol stays deleted.")
    try require(!contentView.contains("ReFocusBrandIcon(size: 52, style: .proof)"), "Leftover unused proof brand treatment stays off first-run.")

    try requireContains(appIconManifest, "refocus-app-icon-focus-window.png", "iOS default app icon must remain the custom ReFocus focus-window asset.")
    try requireContains(appIconManifest, "refocus-app-icon-focus-window-dark.png", "iOS dark app icon must remain wired.")
    try requireContains(appIconManifest, "refocus-app-icon-focus-window-tinted.png", "iOS tinted app icon must remain wired.")
    try require(!appIconManifest.contains("pngtree-hourglass-logo-icon-vector-png-image_7224513.png"), "Old generic hourglass asset must not be wired in the AppIcon manifest.")

    try requireContains(developmentStatus, "Iconography Polish", "DEVELOPMENT_STATUS.md must record the iconography polish pass.")
    try requireContains(developmentStatus, "VerifyIconographyPolishContract.swift", "DEVELOPMENT_STATUS.md must mention the iconography contract.")
    try requireContains(designQA, "Iconography Polish", "DESIGN_QA.md must record the iconography polish pass.")
    try requireContains(designQA, "VerifyIconographyPolishContract.swift", "DESIGN_QA.md must mention the iconography contract.")
    try requireContains(designQA, "Ink-Action No-Green Brand Lock", "DESIGN_QA.md must record the ink-action no-green brand lock.")
    try requireContains(mobbinReferences, "Iconography Polish", "MOBBIN_REFERENCES.md must record Mobbin iconography references.")
    try requireContains(mobbinReferences, "Ink-Action No-Green Brand Lock", "MOBBIN_REFERENCES.md must record the ink-action no-green Mobbin reference pass.")
    try requireContains(mobbinReferences, "Signature Color And Icon Reset", "MOBBIN_REFERENCES.md must record the current custom color/icon reset references.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/658bc582-2421-4474-9dda-3dd05b6cadb1", "Mobbin references must cite the Opal settings/protection screen used for icon row patterns.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc", "Mobbin references must cite the Opal focus/blocker tab reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/caad9f7b-a360-4eaa-9c30-12136d6e0f89", "Mobbin references must cite the onboarding permission/setup reference.")
    try requireContains(physicalQA, "Iconography polish", "PHYSICAL_DEVICE_QA.md must record that icon polish is source/design proof only.")
    try requireContains(physicalQA, "VerifyIconographyPolishContract.swift", "PHYSICAL_DEVICE_QA.md must mention the iconography contract.")

    print("Iconography polish verified: custom app icon assets remain wired, semantic icon vocabulary is in use, Mobbin references are recorded, and physical blocking remains separately gated.")
} catch {
    let message = "Iconography polish verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
