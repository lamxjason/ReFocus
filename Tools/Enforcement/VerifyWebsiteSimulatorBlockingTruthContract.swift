import Foundation

enum WebsiteSimulatorBlockingTruthContractError: Error, CustomStringConvertible {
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
        throw WebsiteSimulatorBlockingTruthContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteSimulatorBlockingTruthContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireOrder(_ source: String, _ tokens: [String], _ message: String) throws {
    var searchStart = source.startIndex
    for token in tokens {
        guard let range = source.range(of: token, range: searchStart..<source.endIndex) else {
            throw WebsiteSimulatorBlockingTruthContractError.missingContract(message)
        }
        searchStart = range.upperBound
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw WebsiteSimulatorBlockingTruthContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw WebsiteSimulatorBlockingTruthContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

do {
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(websites, "@State private var showingSimulatorBlockingAlert = false", "Websites must keep an explicit simulator-blocking explanation state.")
    try requireContains(websites, "private var isIOSSimulatorBuild: Bool", "Websites must detect iOS simulator builds before promising local browser blocking.")
    try requireContains(websites, "#if os(iOS) && targetEnvironment(simulator)", "Simulator detection must be compile-time gated.")
    try requireContains(websites, "Preview. Blocking works on iPhone or Mac.", "Header and setup strip must explain simulator preview without making it a handoff chore.")
    try requireContains(websites, "Start Focus when ready.", "Primary Websites row must keep the focus action plain without exposing simulator internals.")
    try requireContains(websites, ".alert(\"Start Focus\"", "The simulator alert must start from the focus action.")
    try requireContains(websites, "Blocking starts on iPhone or in the signed Mac app.", "The simulator alert must give the correct runtime route without technical jargon.")
    try requireContains(websites, "private var shouldShowWebsiteCountBadge: Bool", "Websites must avoid anchoring the first scan on a one-site badge.")
    try requireContains(websites, "displayedWebsiteCount > 1", "Websites should show the count badge only for larger lists.")
    try requireContains(websites, "Preview only", "The simulator setup strip must describe the preview state without vague handoff copy.")
    try requireContains(websites, "Details", "The simulator setup strip action must avoid Use iPhone copy.")
    try requireContains(websites, "return \"This app\"", "Device status must label the current simulator preview in customer language instead of calling it an iPhone.")
    try requireContains(websites, "if isIOSSimulatorBuild { return \"Start Focus\" }", "The simulator row title must point to the only safe preview action.")
    try requireContains(websites, "if isIOSSimulatorBuild { return \"Start\" }", "The simulator next action must use a short Start action instead of a handoff detour.")
    try require(!websites.contains("Saved here only"), "Simulator copy must not restore the awkward saved-here-only label.")
    try require(!websites.contains("Simulator only saves"), "Simulator copy must not expose simulator-internal saved-only wording.")
    try require(!websites.contains("Use Mac app"), "Simulator copy must not make the Mac app the primary iPhone-preview action.")
    try require(!websites.contains("Saved. Use iPhone or Mac to block."), "Simulator copy must not restore the older handoff-first header.")
    try require(!websites.contains("Preview. Use iPhone or Mac to block."), "Simulator copy must not make the preview state feel like a handoff chore.")
    try require(!websites.contains("Use iPhone"), "Simulator copy must not return to Use iPhone as a visible instruction.")
    try require(!websites.contains("Test on iPhone"), "Simulator copy must not use QA test language in the first scan.")
    try require(!websites.contains("Set up iPhone"), "Simulator copy must not make saved state feel like setup debt.")

    let platformReady = try section(websites, from: "private var platformProtectionIsReady: Bool", to: "#if os(macOS)")
    try requireOrder(
        platformReady,
        [
            "if isIOSSimulatorBuild {",
            "return false",
            "contentBlocker.isEnabled"
        ],
        "Simulator builds must be treated as not locally protection-ready before checking Safari content blocker state."
    )

    let openSettings = try section(websites, from: "private func openPlatformWebsiteProtectionSettings()", to: "#if os(macOS)")
    try requireOrder(
        openSettings,
        [
            "if isIOSSimulatorBuild {",
            "showingSimulatorBlockingAlert = true",
            "return",
            "UIApplication.openSettingsURLString"
        ],
        "The simulator action must show the truth alert before falling through to iOS Settings."
    )

    for ledger in [mobbinReferences, designQA, developmentStatus, physicalQA] {
        try requireContains(ledger, "Website One Site First Scan Opal Calm", "All ledgers must record the one-site first-scan pass.")
        try requireContains(ledger, "https://mobbin.com/screens/1c506fb0-0146-49c2-9cf6-fd8466c9d705", "All ledgers must cite the fresh Opal Mobbin reference.")
        try requireContains(ledger, "https://mobbin.com/screens/fd29ca49-45e8-4339-b27b-4d427e76a6eb", "All ledgers must cite the fresh Calm Mobbin reference.")
    }

    try requireContains(physicalQA, "iOS Simulator ReFocus cannot block Mac Chrome", "Physical QA must explicitly record the simulator-vs-Mac-browser boundary.")

    print("Website simulator blocking truth verified: iOS Simulator copy avoids one-site anchoring and points to the real iPhone/Mac blocking path.")
} catch {
    let message = "Website simulator blocking-truth verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
