import Foundation

enum MacFocusFriendlyDashboardContractError: Error, CustomStringConvertible {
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
        throw MacFocusFriendlyDashboardContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw MacFocusFriendlyDashboardContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw MacFocusFriendlyDashboardContractError.missingContract("Missing section end: \(end)")
    }

    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

func markdownSection(_ source: String, header: String) throws -> String {
    guard let start = source.range(of: header) else {
        throw MacFocusFriendlyDashboardContractError.missingContract("Missing markdown section: \(header)")
    }

    let remaining = source[start.upperBound..<source.endIndex]
    if let next = remaining.range(of: "\n## ") {
        return String(source[start.lowerBound..<next.lowerBound])
    }

    return String(source[start.lowerBound..<source.endIndex])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacFocusFriendlyDashboardContractError.missingContract(message)
    }
}

func occurrenceCount(_ haystack: String, _ needle: String) -> Int {
    haystack.components(separatedBy: needle).count - 1
}

func run() throws {
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let macFocusBody = try section(macFocus, from: "var body: some View", to: ".sheet(isPresented: $showingPaywall)")
    let macWebsitesBody = try section(macWebsites, from: "var body: some View", to: ".navigationTitle(\"Saved sites\")")
    let referenceSection = try markdownSection(mobbinReferences, header: "## 2026-06-26: Blocking Readiness Opal Calm Setup Truth")

    try require(
        designSystem.contains("static let background = Color(hex: \"0B0C0F\")") &&
            designSystem.contains("static let brand = Color(hex: \"F2F3F7\")") &&
            designSystem.contains("static let backgroundCard = Color(hex: \"1C1D22\")") &&
            designSystem.contains("static let backgroundCardHover = Color(hex: \"262830\")") &&
            designSystem.contains("static let backgroundSubtle = Color(hex: \"121318\")") &&
            designSystem.contains("static let accent = Color(hex: \"F2F3F7\")") &&
            designSystem.contains("static let info = Color(hex: \"8B919E\")") &&
            brandIcon.contains("case .idle:\n            return DesignSystem.Colors.textSecondary") &&
            brandIcon.contains("Image(systemName: symbolName)") &&
            !brandIcon.contains("return \"macbook.and.iphone\"") &&
            !brandIcon.contains("Image(systemName: \"laptopcomputer\")") &&
            !brandIcon.contains("Image(systemName: \"safari\")"),
        "Brand tokens and idle marks must use the dark calm shell and light actions, with one plain native Mac+iPhone symbol reserved for sync/proof marks."
    )

    try require(
        !designSystem.contains("static let subtleGradient") &&
            !designSystem.contains("static let focusSurfaceGradient") &&
            !designSystem.contains("static let linkedDeviceGradient"),
        "Leftover unused subtleGradient / focusSurfaceGradient / linkedDeviceGradient stay deleted."
    )

    try require(
        macFocus.contains("FocusIdleView(") &&
            macFocus.contains("FocusActiveView(") &&
            macFocusBody.contains("macInstrumentIdleCanvas") &&
            !macFocusBody.contains("macDashboardColumns") &&
            !macFocus.contains("private var blockTogetherCard: some View") &&
            !macFocus.contains("private var blockTogetherStatusStrip: some View") &&
            !macFocus.contains("private var macProtectionPreflightPanel: some View"),
        "Mac Focus start must stay on the live idle instrument and must not remount leftover together-card or preflight chrome.")
    )

    try require(
        macFocus.contains("FocusIdleView(") &&
            macFocus.contains("FocusStartRoutePlanner.startTitle(for: macStartRoute)") &&
            !macFocus.contains("private var macHeroPanel: some View") &&
            !macFocus.contains("private var viewModeToggle: some View") &&
            !macFocus.contains("private var modeSelector: some View") &&
            !macFocus.contains("private var macMetricStrip: some View") &&
            !macFocus.contains("return isTimerActive ? \"Blocking now\" : \"Ready\""),
        "Mac Focus start must stay on the live idle instrument and must not remount leftover unused hero, Now/Schedule, or metric chrome."
    )

    try require(
        macFocus.contains("showingScheduleList = true") &&
            !macFocus.contains("private var schedulePlanPanel: some View") &&
            !macFocus.contains("private var scheduleSelector: some View") &&
            !macFocus.contains("private var timerRingArea: some View"),
        "Mac Schedule must stay a sheet from Start, not leftover unused dashboard chrome."
    )

    try require(
        !macFocus.contains("private var macProtectionPreflightPanel: some View") &&
            !macFocus.contains("Text(firstAction?.title ?? \"All set\")") &&
            !macFocus.contains("Text(\"Help\")") &&
            !macFocus.contains("readyMacPreflightCount"),
        "Mac Focus start must not remount leftover preflight Help or readiness-score chrome.")
    )

    try require(
            macFocus.contains("FocusIdleView(") &&
            macFocus.contains("EmptyProtectionStartSheet(") &&
            !macFocus.contains("private var syncStatusHelperText: String") &&
            !macFocus.contains("Saved on Mac and iPhone.") &&
            !macFocus.contains("$99/year for one website list on Mac and iPhone.") &&
            !macFocus.contains("RadialGradient(") &&
            !macFocus.contains("title: \"Target policy\"") &&
            !macFocus.contains("title: \"Website filter\"") &&
            !macFocus.contains("title: \"Device sync\""),
        "Mac Focus must simplify header/status/check copy, use custom empty-state marks, avoid muddy radial backdrops, and avoid old technical setup labels."
    )

    try require(
        macWebsitesBody.contains("websiteCommandHeader") &&
            macWebsitesBody.contains("addWebsiteSection") &&
            macWebsitesBody.contains(".frame(maxWidth: 760, alignment: .topLeading)") &&
            !macWebsites.contains("websiteTogetherNotice") &&
            !macWebsites.contains("syncStatusNotice") &&
            !macWebsitesBody.contains("websiteSyncReceiptCard") &&
            !macWebsitesBody.contains("websitePolicyProofReportCard") &&
            !macWebsitesBody.contains("websitePolicySnapshotHistoryCard") &&
            !macWebsitesBody.contains("websiteProtectionTestCard"),
        "Mac Sites must lead with header and add field. Leftover together chrome and proof cards must not sit in the main path."
    )

    try require(
            referenceSection.contains("[Blocking setup](https://mobbin.com/screens/6901a9f3-92a4-45bf-9388-baa9d403e373)") &&
            referenceSection.contains("[Setup state](https://mobbin.com/screens/8001d3fd-d197-473b-a062-648fbf47aed8)") &&
            referenceSection.contains("[Focus setup](https://mobbin.com/screens/5dae6b78-7ae1-4a1a-8304-67f568f32047)") &&
            referenceSection.contains("[Settings row](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)") &&
            referenceSection.localizedCaseInsensitiveContains("one visible next action") &&
            referenceSection.localizedCaseInsensitiveContains("quiet, short, and non-technical") &&
            referenceSection.localizedCaseInsensitiveContains("single `Ready for Focus` action row"),
        "Mobbin references must record the current Opal/Calm-only setup-readiness references and design language."
    )

    try require(
        designQA.contains("Blocking Readiness Opal Calm Setup Truth") &&
            designQA.contains("Current direction: only Opal and Calm wording/design language was used for this pass.") &&
            designQA.contains("VerifyMacFocusFriendlyDashboardContract.swift"),
        "Design QA must record the current Mac setup simplification, Opal/Calm-only direction, and verifier."
    )

    try require(
        developmentStatus.contains("Blocking Readiness Opal Calm Setup Truth") &&
            developmentStatus.contains("VerifyMacFocusFriendlyDashboardContract.swift") &&
            developmentStatus.contains("This pass does **not** prove live Mac/iPhone sync or real blocking."),
        "Development status must record the current Mac Focus setup simplification and physical-proof boundary."
    )

    print("Mac Focus friendly dashboard verified: graphite/paper action system, timer-led Focus remote, one selected schedule row, simple Websites path, and Mobbin references are guarded.")
}

do {
    try run()
} catch {
    let message = "Mac Focus friendly dashboard verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
