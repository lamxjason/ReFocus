import Foundation

enum SettingsNextStepFirstViewportError: Error, CustomStringConvertible {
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
        throw SettingsNextStepFirstViewportError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsNextStepFirstViewportError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw SettingsNextStepFirstViewportError.violation("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start.upperBound..<text.endIndex) else {
        throw SettingsNextStepFirstViewportError.violation("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let commandHeader = try section(settings, from: "private var settingsCommandHeader: some View", to: "private var setupAccentColor")
    let setupDetails = try section(settings, from: "private var syncHealthDetailsSection: some View", to: "private func syncHealthMetric(icon:")
    let planAction = try section(settings, from: "private var calmAccountEssentialsStack: some View", to: "private var calmAccountIdentityTitle: String")
    let aboutSection = try section(settings, from: "private var aboutSection: some View", to: "private var aboutSupportNeedsAttention: Bool")

    try requireContains(commandHeader, "\"Saved sites\"", "Settings command header must use the same direct saved-sites promise as the paywall.")
    try requireContains(commandHeader, "Saved sites on Mac and iPhone.", "Settings command header must explain the paid saved-sites value without overclaiming active blocking.")
    try requireContains(commandHeader, "runSyncHealthPrimaryAction()", "Settings command header must keep one next-step action.")
    try requireContains(commandHeader, "syncHealthPrimaryActionTitle", "Settings command header must derive the action from setup state.")
    try requireContains(commandHeader, "Text(syncHealthPrimaryActionTitle)", "Settings command header must keep a stable text action pill instead of an icon label that can collapse to an ellipsis.")
    try requireContains(commandHeader, ".frame(minWidth: 82, maxWidth: 132)", "Settings command header action must reserve enough width for the first-scan action label.")
    for token in ["settingsStatusChip(", "\"Premium\"", "\"$99/year\"", "\"Device setup\"", "advanced protection from one place", "syncHealthMetricGrid", "SYNC REPORT", "Diagnostics", "Copy Details", "ShareLink"] {
        try requireNotContains(commandHeader, token, "Settings command header must not become a premium/status dashboard.")
    }

    for token in [
        ".padding(.bottom, scrollBottomPadding)",
        ".safeAreaInset(edge: .bottom)",
        "private var scrollBottomPadding: CGFloat",
        "#if os(iOS)\n        220",
        "private var tabBarClearanceInset: CGFloat",
        "return 112"
    ] {
        try requireContains(settings, token, "Settings must reserve explicit clearance for the custom floating iOS tab rail.")
    }

    for token in [
        "return \"Saved sites\"",
        "return \"Add sites\"",
        "return \"Check saved sites\"",
        "return connectedDevicesKeepCurrentListTitle",
        "return \"Sign in\"",
        "Saved sites on Mac and iPhone.",
        "Sign in once. Saved sites on Mac and iPhone.",
        "private var setupAccentColor: Color",
        "private var setupNeedsAttention: Bool"
    ] {
        try requireContains(settings, token, "Settings sync state copy must use plain setup language before technical proof language.")
    }
    try requireNotContains(settings, "return \"Local-only blocklist\"", "Settings must not use technical blocklist language for the main setup action.")
    try requireNotContains(settings, "return \"Policy matched on Mac and iPhone\"", "Settings must not use policy-proof wording in the main setup action.")

    for token in ["\"Mac and iPhone\"", "DisclosureGroup(isExpanded: $syncHealthDetailsExpanded)", "Text(\"Devices\")", "syncHealthMetricGrid", "syncHealthStatusRow(", "syncHistoryPanel", "launchReadinessSection", "\"Help\"", "Copy summary", "Share", "Check blocking"] {
        try requireContains(setupDetails, token, "Settings setup details must preserve rows, history, help, and report actions below the next-step card.")
    }

    try requireNotContains(settings, "private var premiumSection", "Leftover unused premiumSection wrapper stays deleted.")
    try requireNotContains(settings, "settingsStatusChip", "Leftover unused settingsStatusChip stays deleted.")
    try requireNotContains(settings, "syncProofStrip", "Leftover unused syncProofStrip stays deleted.")
    try requireNotContains(settings, "syncHealthOverallIcon", "Leftover unused syncHealthOverallIcon stays deleted.")
    try requireNotContains(settings, "syncHealthOverallColor", "Leftover unused syncHealthOverallColor stays deleted.")
    try requireNotContains(settings, "latestSyncProofText", "Leftover unused latestSyncProofText stays deleted.")
    try requireContains(planAction, "Text(\"See plan\")", "Settings first viewport must keep the live See plan action.")
    try requireContains(planAction, "Text(\"Manage subscription\")", "Settings first viewport must keep the live Manage subscription action.")
    try requireNotContains(planAction, "premiumSubscriptionControlPanel", "Settings first viewport must not remount leftover billing panel after the plan action.")
    try requireNotContains(planAction, "premiumProtectionSetupPanel", "Settings first viewport must avoid repeating setup asks after the command card.")
    try requireNotContains(planAction, "premiumUpgradePromptCard", "Settings first viewport must avoid duplicate upgrade prompt cards.")
    try requireContains(aboutSection, "premiumSubscriptionControlPanel", "Settings first viewport must keep the subscription control reachable in About.")

    for token in ["Settings Quiet List First Viewport", "Settings Single Upgrade First Viewport", "Settings Next Step First Viewport", "VerifySettingsNextStepFirstViewportContract.swift"] {
        try requireContains(developmentStatus + designQA, token, "Status and design QA ledgers must record the Settings first-viewport passes.")
    }
    try requireContains(mobbinReferences, "Settings Next Step First Viewport", "Mobbin ledger must record the Settings simplification pass.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d", "Mobbin ledger must cite Opal settings.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509", "Mobbin ledger must cite Calm settings.")
    try requireContains(physicalQA, "Settings next-step first viewport", "Physical QA must record this as source/simulator proof.")
    try requireContains(physicalQA, "VerifySettingsNextStepFirstViewportContract.swift", "Physical QA must mention this verifier.")

    print("Settings next-step first viewport verified: Settings opens with one friendly setup action and keeps reports/details below.")
} catch {
    let message = "Settings next-step first viewport verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
