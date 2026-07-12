import Foundation

enum OpalCalmProductVoiceContractError: Error, CustomStringConvertible {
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
        throw OpalCalmProductVoiceContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmProductVoiceContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func swiftSourcesUnderReFocus() throws -> [(path: String, text: String)] {
    let refocusRoot = root.appendingPathComponent("ReFocus")
    guard let enumerator = FileManager.default.enumerator(at: refocusRoot, includingPropertiesForKeys: [.isRegularFileKey]) else {
        throw OpalCalmProductVoiceContractError.missingFile("ReFocus")
    }

    var sources: [(String, String)] = []
    for case let url as URL in enumerator {
        guard url.pathExtension == "swift" else { continue }
        let values = try url.resourceValues(forKeys: [.isRegularFileKey])
        guard values.isRegularFile == true else { continue }
        let relativePath = url.path.replacingOccurrences(of: root.path + "/", with: "")
        sources.append((relativePath, try String(contentsOf: url, encoding: .utf8)))
    }
    return sources
}

do {
    let appContent = try source("ReFocus/App/ContentView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let stats = try source("ReFocus/Features/Stats/StatsView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(appContent, "return \"What blocks\"", "Onboarding and Mac Focus previews should keep the direct selected-object label.")
    try requireContains(focusSession, "Text(\"What blocks\")", "iOS Focus previews should use the direct selected-object label.")
    try requireContains(focusSession, ".accessibilityLabel(\"What blocks.", "iOS Focus selected-object accessibility should match the visible label.")
    try requireContains(macFocus, "title: \"What blocks\"", "Mac preflight should keep one selected-object row.")
    try requireContains(macFocus, "Text(\"What blocks\")", "Mac Focus previews should use the selected-object label.")
    try requireContains(settings, "supportContactActionLabel(\"Check blocking\"", "Diagnostics should expose an outcome, not an internal test name.")
    try requireContains(settings, "\"Check blocking opens Focus only after account, saved sites, and device checks pass.\"", "Copied diagnostics should use the same outcome language.")
    try requireContains(stats, "weeklyProtectionReportActionLabel(\"Copy summary\"", "Support actions should use calm sentence-case utility labels.")
    try requireContains(stats, "weeklyProtectionReportActionLabel(\"Share summary\"", "Support actions should use calm sentence-case utility labels.")
    try requireContains(stats, ".accessibilityLabel(\"Copy weekly summary\")", "Support accessibility labels should avoid loud title-case utility copy.")
    try requireContains(stats, ".accessibilityLabel(\"Share weekly summary\")", "Support accessibility labels should avoid loud title-case utility copy.")
    try requireContains(appContent, "Text(websiteSyncManager.blockedWebsites.isEmpty ? \"Add websites\" : \"Continue\")", "iOS onboarding should use sentence-case primary setup actions.")
    try requireContains(appContent, "Text(\"Skip for now\")", "iOS onboarding should keep the local-only path plain and optional.")
    try requireContains(appContent, "secondaryAction(\"Skip for now\")", "macOS onboarding should keep the local-only path plain and optional.")
    try requireContains(appContent, "Text(blockEnforcementManager.isScreenTimeAuthorized ? \"Continue\" : \"Skip apps\")", "Optional app setup should use sentence-case action copy.")
    try requireContains(appContent, "secondaryAction(\"Skip apps\")", "Optional Mac app setup should use sentence-case action copy.")
    try requireContains(settings, "premiumSubscriptionActionLabel(\"Share summary\"", "Billing support actions should use calm sentence-case utility labels.")
    try requireContains(settings, ".accessibilityLabel(\"Share billing summary\")", "Billing support accessibility should use calm sentence-case summary labels.")
    try requireContains(settings, "connectedDevicePairingProofActionLabel(\"Share summary\"", "Connected-device support actions should use calm sentence-case utility labels.")

    let bannedTokens = [
        "Use this list",
        "Use Mac list",
        "Use iPhone list",
        "Choose one list",
        "Use Saved Account",
        "Check Saved Account",
        "Update Devices",
        "Make devices match",
        "Website sync status",
        "Website blocker",
        "Run Test Focus",
        "Run test focus",
        "Copy Summary",
        "Block list",
        "Block List",
        "Open Settings App",
        "Only on iPhone",
        "Only on Mac",
        "Add Websites",
        "Skip Apps",
        "Start Session",
        "Share Access Report",
        "Share Summary",
        "Try Again",
        "Save Now",
        "Open Settings and turn on",
        "Text(isIOSSimulatorBuild ? \"Details\" : \"Open Settings\")",
        "Turn On Screen Time",
        "Turning On",
        "Turn On Mac",
        "Same saved sites",
        "Text(\"Saved sites match",
        "Will match",
        "The sites match",
        "before Mac and iPhone match",
        "$99/year. Same saved",
        "Set up before adding sites.",
        "Add a site after setup.",
        "Your saved sites are set up.",
        "Premium access",
        "Unlocks Mac and iPhone saved sites.",
        "Add your first site",
        "Add one site so ReFocus has something to block",
        "Schedule sync",
        "$99/year sync needs",
        "Realtime schedule sync",
        "The other device recently showed the same sites.",
        "The other device has different saved sites.",
        "Update to use the same saved sites",
        "Sync fix ran",
        "Sync check found a difference",
        "Sites synced across devices",
        "These websites match on iPhone.",
        "Retry so the other device gets the same sites."
    ]

    for (path, text) in try swiftSourcesUnderReFocus() {
        for token in bannedTokens {
            try requireNotContains(text, token, "\(path) must stay inside the current Opal/Calm product voice.")
        }
    }

    let ledgerNeedles = [
        "Opal Calm Setup Surface Language",
        "Opal Calm Product Voice Cleanup",
        "VerifyOpalCalmProductVoiceContract.swift",
        "https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8",
        "https://mobbin.com/screens/ce07e249-834d-4da3-89b4-ebf79f31a183",
        "https://mobbin.com/screens/ff6f576c-2e5d-4fbd-ad98-599b618879ce",
        "https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc",
        "https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33",
        "https://mobbin.com/screens/fe887a6f-5806-400d-b560-e874893b8f73",
        "Skip for now",
        "Billing Summary",
        "Share summary"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the Opal/Calm product voice cleanup.")
        }
    }

    try requireContains(physicalQA, "source/contract/build proof only", "Physical QA must keep copy proof separate from real blocking proof.")
    try requireContains(physicalQA, "does **not** prove", "Physical QA must not overclaim runtime blocking or sync.")

    print("Opal/Calm product voice verified: What blocks stays as the selected-object label, diagnostics say Check blocking, and confusing list/account/test wording is banned from app Swift sources.")
} catch {
    let message = "Opal/Calm product voice verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
