import Foundation

enum WebsiteOpalCalmNoSyncJargonContractError: Error, CustomStringConvertible {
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
        throw WebsiteOpalCalmNoSyncJargonContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteOpalCalmNoSyncJargonContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw WebsiteOpalCalmNoSyncJargonContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw WebsiteOpalCalmNoSyncJargonContractError.violation("Missing section end after \(start): \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nForbidden: \(needle)")
}

do {
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let visibleWebsiteSections = try [
        section(websites, from: "private var websiteBlockingTestDetail: String", to: "private var websiteBlockingTestActionTitle"),
        section(websites, from: "private var websiteTogetherSubtitle: String", to: "private var currentDeviceSetupIcon"),
        section(websites, from: "private var otherDeviceStatusDetail: String", to: "private var otherDeviceStatusValue"),
        section(websites, from: "private var syncNoticeChipTitle: String", to: "private var syncNoticeSubtitle"),
        section(websites, from: "private var syncNoticeSubtitle: String", to: "private var syncNoticeColor"),
        section(websites, from: "private var devicePairingLabel: String", to: "private var devicePairingColor"),
        section(websites, from: "private var currentWebsiteSyncReceiptStatusTitle: String", to: "private var currentWebsiteSyncReceiptStatusDetail"),
        section(websites, from: "private var currentWebsiteSyncReceiptStatusDetail: String", to: "private func absoluteDeviceDate"),
        section(websites, from: "private var websiteSyncReceiptCard: some View", to: "private var websitePolicyProofStatusTitle"),
        section(websites, from: "private var websitePolicyProofStatusTitle: String", to: "private var websitePolicyProofStatusDetail"),
        section(websites, from: "private var websitePolicyProofStatusDetail: String", to: "private var websitePolicyProofColor"),
        section(websites, from: "private var websitePolicyProofReportCard: some View", to: "private func websitePolicyProofActionLabel"),
        section(websites, from: "private var websitePolicyConflictResolutionCard: some View", to: "private func policyConflictActionLabel"),
        section(websites, from: "private var manualWebsiteHandoffDetail: String", to: "private var presetHandoffDetail"),
        section(websites, from: "private var presetHandoffDetail: String", to: "private var savedWebsiteListSubtitle"),
        section(websites, from: "private var savedWebsiteListSubtitle: String", to: "private var websiteList")
    ].joined(separator: "\n")

    let visibleMacWebsiteSections = try [
        section(macWebsites, from: "private var websiteTogetherSubtitle: String", to: "private var otherDeviceStatusDetail"),
        section(macWebsites, from: "private var otherDeviceStatusDetail: String", to: "private var otherDeviceStatusValue"),
        section(macWebsites, from: "private var syncNoticeChipTitle: String", to: "private var syncNoticeSubtitle"),
        section(macWebsites, from: "private var syncNoticeSubtitle: String", to: "private var syncNoticeColor"),
        section(macWebsites, from: "private var devicePairingLabel: String", to: "private var devicePairingColor"),
        section(macWebsites, from: "private var currentWebsiteSyncReceiptStatusTitle: String", to: "private var currentWebsiteSyncReceiptStatusDetail"),
        section(macWebsites, from: "private var currentWebsiteSyncReceiptStatusDetail: String", to: "private func absoluteDeviceDate"),
        section(macWebsites, from: "private var websiteSyncReceiptCard: some View", to: "private var websitePolicyProofStatusTitle"),
        section(macWebsites, from: "private var websitePolicyProofStatusTitle: String", to: "private var websitePolicyProofStatusDetail"),
        section(macWebsites, from: "private var websitePolicyProofStatusDetail: String", to: "private var websitePolicyProofColor"),
        section(macWebsites, from: "private var websitePolicyProofReportCard: some View", to: "private var mostRecentWebsitePolicyMismatchedDevice"),
        section(macWebsites, from: "private var websitePolicyConflictResolutionCard: some View", to: "private var websitePolicySnapshotHistoryCard"),
        section(macWebsites, from: "private var manualWebsiteHandoffDetail: String", to: "private var presetHandoffDetail"),
        section(macWebsites, from: "private var presetHandoffDetail: String", to: "private var savedWebsiteListSubtitle"),
        section(macWebsites, from: "private var savedWebsiteListSubtitle: String", to: "private var websiteList")
    ].joined(separator: "\n")

    let visibleSections = visibleWebsiteSections + "\n" + visibleMacWebsiteSections
    let visibleStatusSource = [websites, macWebsites, settings, macFocus].joined(separator: "\n")

    for forbidden in [
        "Pick which saved sites to keep",
        "Open ReFocus on \\(otherDeviceShortTitle) once",
        "Open ReFocus on iPhone once",
        "Open ReFocus on Mac once",
        "\"Matched\"",
        "\"Pending\"",
        "\"Stale\"",
        "\"Preparing\"",
        "\"Registering\"",
        "\"Opened\"",
        "\"Open app\"",
        "It has these sites.",
        "Open it after changing sites.",
        "Upgrade to use these sites on Mac too.",
        "Use one account on Mac and iPhone.",
        "Save again for",
        "Saving for \\(otherDeviceShortTitle)",
        "Some sites were not saved",
        "Try again to save these sites",
        "Devices have different sites",
        "One device registered",
        "Sync setup needed",
        "Sync is offline",
        "Sync needs a retry",
        "Sign in required",
        "Waiting for \\(otherDeviceShortTitle)",
        "A paired device has different sites",
        "Finish sync setup"
    ] {
        try requireNotContains(visibleSections, forbidden, "Visible Websites copy must stay Opal/Calm-simple and avoid sync/list-choice jargon.")
    }

    try requireNotContains(websites, "private func policyConflictFingerprintRow", "The Websites conflict card should not render a comparison table.")
    try requireNotContains(websites, "private var mismatchedDevicePolicySummary", "The Websites conflict card should not explain device-list mismatch internals.")
    try requireNotContains(macWebsites, "private func policyConflictFingerprintRow", "The macOS Websites conflict card should not render a comparison table.")
    try requireNotContains(macWebsites, "private var mismatchedDevicePolicySummary", "The macOS Websites conflict card should not explain device-list mismatch internals.")

    for forbiddenStatus in [
        "\"Matched\"",
        "\"Pending\"",
        "\"Stale\"",
        "\"Registering\"",
        "\"Opened\"",
        "\"Open app\"",
        "\"Finish sync\"",
        "\"Wait for saving\"",
        "\"Saved sites checked\""
    ] {
        try requireNotContains(visibleStatusSource, forbiddenStatus, "Visible status labels in Websites, Settings, and Mac Focus must use plain Opal/Calm-style language.")
    }

    try requireContains(visibleSections, "return \"Retry\"", "Retry copy should be short and user-facing.")
    try requireContains(visibleSections, "return \"Saving sites.\"", "Saving copy should be object-led.")
    try requireContains(visibleWebsiteSections, "Saved here. Open ReFocus on \\(otherDeviceShortTitle).", "iOS paired-device handoff should be one calm instruction.")
    try requireContains(visibleMacWebsiteSections, "Saved here. Open ReFocus on iPhone.", "macOS paired-device handoff should be one calm instruction.")
    try requireContains(visibleSections, "Text(\"Update saved sites\")", "Conflict card should use one plain object action.")
    try requireContains(visibleSections, "Text(\"Saved sites on Mac and iPhone.\")", "Conflict card should describe the outcome, not the mismatch.")
    try requireContains(visibleSections, "websitePolicyProofMenuLabel()", "Secondary recovery actions should stay behind More.")

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Website Opal Calm No Sync Jargon", "Ledgers must record the Websites no-sync-jargon pass.")
        try requireContains(ledger, "VerifyWebsiteOpalCalmNoSyncJargonContract.swift", "Ledgers must name the Websites no-sync-jargon verifier.")
        try requireContains(ledger, "Update saved sites", "Ledgers must record the simplified conflict action.")
        try requireContains(ledger, "Saved sites on Mac and iPhone.", "Ledgers must record the simplified conflict outcome copy.")
        try requireContains(ledger, "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d", "Ledgers must cite the Opal account/settings reference.")
        try requireContains(ledger, "https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b", "Ledgers must cite the Opal selecting-apps flow reference.")
        try requireContains(ledger, "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff", "Ledgers must cite the Calm account/settings reference.")
        try requireContains(ledger, "https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245", "Ledgers must cite the Calm onboarding/subscription flow reference.")
    }

    try requireContains(physicalQA, "source/contract/build proof only; real blocking and live sync remain unproved", "Physical QA must keep the proof boundary.")

    print("Website Opal/Calm no-sync-jargon verified: visible Websites copy keeps one clear action, hides recovery tools behind More, and avoids list-choice/internal sync language.")
} catch {
    let message = "Website Opal/Calm no-sync-jargon verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
