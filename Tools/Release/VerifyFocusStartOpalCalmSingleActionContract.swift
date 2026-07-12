import Foundation

enum FocusStartOpalCalmSingleActionContractError: Error, CustomStringConvertible {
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
        throw FocusStartOpalCalmSingleActionContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartOpalCalmSingleActionContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nForbidden: \(needle)")
}

func swiftSourcesUnderReFocus() throws -> [(path: String, text: String)] {
    let refocusRoot = root.appendingPathComponent("ReFocus")
    guard let enumerator = FileManager.default.enumerator(at: refocusRoot, includingPropertiesForKeys: [.isRegularFileKey]) else {
        throw FocusStartOpalCalmSingleActionContractError.missingFile("ReFocus")
    }

    var sources: [(path: String, text: String)] = []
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
    let contentView = try source("ReFocus/App/ContentView.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let premium = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let scheduleList = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
    let timerSync = try source("ReFocus/Core/Managers/TimerSyncManager.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(contentView, #"return "What blocks""#, "Onboarding should use the same selected-object label as Focus.")
    try requireContains(focus, #"Text("Saved sites on Mac and iPhone. Apps stay on \(localDeviceStatusTitle).")"#, "Focus should explain synced sites/local apps in one line.")
    try requireContains(focus, #"return "Choose what to block.""#, "Focus start should use one plain next action.")
    try requireContains(focus, #"return "Next""#, "iOS setup status badge should avoid setup jargon.")
    try requireContains(focus, #"Text("Nothing will block yet")"#, "Empty protection sheet should lead with the real state.")
    try requireContains(focus, #"Text("Start a timer, or choose sites and apps first.")"#, "Empty protection sheet should offer one calm choice without sync jargon.")
    try requireContains(focus, #"Button("Timer only", action: onStartWithoutBlocking)"#, "Empty protection sheet should make timer-only mode plain.")
    try requireNotContains(focus, #"Saved sites can sync. Apps stay local."#, "Empty protection sheet should not explain architecture in the start moment.")
    try requireNotContains(focus, #"private func protectionScopeRow"#, "Empty protection sheet should not add scope rows before the user picks blockers.")
    try requireContains(focus, #"Text("What blocks")"#, "Focus previews should use one consistent selected-object label.")
    try requireContains(focus, #".accessibilityLabel("What blocks."#, "Focus selected-object accessibility should match the visible label.")
    try requireContains(macFocus, #"return networkManager.isEnabled ? "Mac is on" : "Turn on Mac""#, "Mac Focus should use one action-first Mac state.")
    try requireContains(macFocus, #"return "Turn on Mac to block sites.""#, "Mac Focus should avoid technical blocking phrases.")
    try requireContains(macFocus, #"Text("Help")"#, "Mac Focus preflight disclosure should use calm help language.")
    try requireContains(macFocus, #"title: "Choose what to block""#, "Mac Focus empty preflight row should name the action.")
    try requireContains(macFocus, #"return "One step before Focus.""#, "Mac Focus preflight summary should be calm and short.")
    try requireContains(macFocus, #"Text("What blocks")"#, "Mac Focus previews should use one selected-object label.")
    try requireContains(websites, #"return "Turn on Mac to block sites.""#, "Shared Websites should use the same Mac action language.")
    try requireContains(macWebsites, #"return "Turn on Mac to block sites.""#, "Mac Websites should use the same Mac action language.")
    try requireContains(settings, #"return "Turn on Mac to block sites.""#, "Settings should use the same Mac action language.")
    try requireContains(premium, #"return "Turn on Mac. Start Focus.""#, "Premium should keep the Mac setup summary as two short actions.")
    try requireContains(scheduleList, #"return "Turn on Mac""#, "Schedules should use the same Mac action title.")
    try requireContains(scheduleManager, #"return "Turn on Mac""#, "Schedule refusals should use the same Mac action title.")
    try requireContains(timerSync, #"return "Turn on Mac before Focus. Chrome still opens until it is on.""#, "Start refusal copy should be plain and honest.")

    for (path, text) in try swiftSourcesUnderReFocus() {
        for forbidden in [
            "Mac not blocking",
            "Turn on Mac blocking",
            "before testing a saved site",
            "Start Without Blocking",
            "Setup details",
            "Mac and iPhone status",
            "Mac device sync status",
            "Open protection diagnostics",
            "Fix setup before you start.",
            "Fix blockers before",
            "Choose a site or app",
            "Pick blockers",
            "Things to block",
            "Block List"
        ] {
            try requireNotContains(text, forbidden, "\(path) must stay inside the Opal/Calm single-action language.")
        }
    }

    let ledgerNeedles = [
        "Focus Start Opal Calm Single Action",
        "VerifyFocusStartOpalCalmSingleActionContract.swift",
        "What blocks",
        "Choose what to block",
        "Nothing will block yet",
        "Turn on Mac",
        "Timer only",
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd",
        "https://mobbin.com/screens/6c398958-ef13-4273-be7b-4fc10e95d447",
        "https://mobbin.com/screens/bf8215e2-70a0-4d2e-bf96-7bc4db0cb170"
    ]

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the Opal/Calm Focus start single-action pass.")
        }
    }

    try requireContains(physicalQA, "real blocking and live sync remain unproved", "Physical QA must not overclaim runtime blocking or live sync.")

    print("Focus Start Opal/Calm single-action language verified: Focus, Websites, Settings, Premium, schedules, and start refusals use one plain action vocabulary.")
} catch {
    let message = "Focus Start Opal/Calm single-action verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
