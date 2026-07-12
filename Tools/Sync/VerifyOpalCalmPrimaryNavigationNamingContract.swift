import Foundation

enum OpalCalmPrimaryNavigationNamingContractError: Error, CustomStringConvertible {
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
        throw OpalCalmPrimaryNavigationNamingContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmPrimaryNavigationNamingContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw OpalCalmPrimaryNavigationNamingContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw OpalCalmPrimaryNavigationNamingContractError.violation("Missing section end after \(start): \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

do {
    let contentView = try source("ReFocus/App/ContentView.swift")
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let appSelectionRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let macSection = try section(
        contentView,
        from: "enum MacSection: String, CaseIterable, Identifiable",
        to: "private var selectedSection: MacSection"
    )
    let selectedSection = try section(
        contentView,
        from: "private var selectedSection: MacSection",
        to: "/// Mac chrome keeps one ReFocus accent"
    )
    let sidebarButton = try section(
        contentView,
        from: "struct SidebarButton: View",
        to: "#endif"
    )
    let iosOnboarding = try section(
        contentView,
        from: "private let totalSteps = 5",
        to: "init(initialStep: Int = 0, onComplete: @escaping () -> Void)"
    )
    let macOnboarding = try section(
        contentView,
        from: "private let totalSteps = 4",
        to: "init(initialStep: Int = 0, onComplete: @escaping (MacContentView.MacSection) -> Void)"
    )
    let blocksFirstRows = try section(
        blocksOverview,
        from: "NavigationLink {\n                            WebsiteListView()",
        to: "#if os(iOS)"
    )
    let selectedRailGroups = try section(
        appSelectionRail,
        from: "VStack(alignment: .leading, spacing: 0)",
        to: ".background {"
    )
    let macAppsHeader = try section(
        macApps,
        from: "private var macAppsHeader: some View",
        to: "// MARK: - App List Card"
    )
    let macWebsiteBody = try section(
        macWebsites,
        from: "var body: some View",
        to: "private var websiteCommandHeader: some View"
    )
    let macPreflightRows = try section(
        macFocus,
        from: "private var macWebsiteFilterPreflightRow: MacProtectionPreflightRow",
        to: "private func macWebsiteIdentityIcon"
    )
    let macBlockingEditor = try section(
        macFocus,
        from: "enum BlockingEditorTab: String, CaseIterable",
        to: "private struct MacSetupAttention"
    ) + section(
        macFocus,
        from: "private var websitesSection: some View",
        to: "private var websiteSectionIcon: some View"
    )

    try requireContains(iosOnboarding, "private let stepTitles = [\"Sites\", \"Mac and iPhone\", \"Apps\", \"Safari\", \"Start\"]", "iOS onboarding progress must use short `Sites` naming.")
    try requireContains(macOnboarding, "private let stepTitles = [\"Sites\", \"Mac and iPhone\", \"Apps\", \"Start\"]", "macOS onboarding progress must use short `Sites` naming.")

    try requireContains(macSection, "case apps = \"Mac Apps\"", "The old raw value must remain so existing installs keep their selected Mac section.")
    try requireContains(macSection, "case websites = \"Websites\"", "The old raw value must remain so existing installs keep their selected Mac section.")
    try requireContains(macSection, "var displayTitle: String", "Mac sidebar must separate persisted raw values from visible labels.")
    try requireContains(macSection, "return \"Apps\"", "Mac sidebar display title must say Apps.")
    try requireContains(macSection, "return \"Sites\"", "Mac sidebar display title must say Sites.")
    try requireContains(selectedSection, "if selectedSectionRaw == \"Apps\" { return .apps }", "Mac sidebar migration must accept newer Apps value.")
    try requireContains(selectedSection, "if selectedSectionRaw == \"Sites\" || selectedSectionRaw == \"Saved sites\" { return .websites }", "Mac sidebar migration must accept newer Sites values.")
    try requireContains(sidebarButton, "Text(section.displayTitle)", "Mac sidebar button must render the plain display title.")
    try requireContains(sidebarButton, ".help(section.displayTitle)", "Mac sidebar tooltip must use the plain display title.")

    try require(
        blocksFirstRows.contains("title: \"Sites\"") &&
            !blocksFirstRows.contains("title: \"Websites\""),
        "iOS Blocks overview first row must say Sites, not Websites."
    )
    try require(
        selectedRailGroups.contains("tokenGroup(title: \"Sites\"") &&
            !selectedRailGroups.contains("tokenGroup(title: \"Websites\""),
        "Selected target rail must group web-domain tokens under Sites."
    )
    try require(
        macApps.contains(".navigationTitle(\"Apps\")") &&
            macAppsHeader.contains("Text(\"Apps\")") &&
            !macAppsHeader.contains("Text(\"Mac Apps\")"),
        "macOS Apps page must not expose platform-prefixed `Mac Apps` as the primary title."
    )
    try require(
        macWebsiteBody.contains(".navigationTitle(\"Distracting sites\")") &&
            !macWebsiteBody.contains(".navigationTitle(\"Websites\")"),
        "macOS sites page must use a plain destination title, not Websites."
    )
    try require(
        macPreflightRows.contains("title: \"Sites\"") &&
            !macPreflightRows.contains("title: \"Websites\"") &&
            macPreflightRows.contains("site\\(websiteCount == 1 ? \"\" : \"s\")"),
        "Mac Focus preflight rows must use Sites and site-count language."
    )
    try require(
        macBlockingEditor.contains("case websites = \"Sites\"") &&
            macBlockingEditor.contains("Text(\"Saved sites\")") &&
            macBlockingEditor.contains("TextField(\"Add site (e.g., twitter.com)\""),
        "Mac blocking editor must use Sites/Saved sites language."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Opal Calm Primary Navigation Naming", "Ledgers must record this navigation naming pass.")
        try requireContains(ledger, "VerifyOpalCalmPrimaryNavigationNamingContract.swift", "Ledgers must mention this verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365", "Ledgers must cite the inspected Opal focus reference.")
        try requireContains(ledger, "https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b", "Ledgers must cite the inspected Calm settings reference.")
        try requireContains(ledger, "source/build", "Ledgers must keep physical proof boundaries explicit.")
    }

    print("Opal/Calm primary navigation naming verified: main chrome uses Focus, Apps, Sites, Activity, Settings style labels while preserving legacy Mac section raw values.")
} catch {
    let message = "Opal/Calm primary navigation naming verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
