import Foundation

enum SameSavedSitesVocabularyContractError: Error, CustomStringConvertible {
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
        throw SameSavedSitesVocabularyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SameSavedSitesVocabularyContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

do {
    let appFiles = [
        "ReFocus/Features/Apps/BlocksOverviewView.swift",
        "ReFocus/Features/Premium/SyncSignInView.swift",
        "ReFocus/Features/Websites/WebsiteListView.swift",
        "ReFocus/Platform/macOS/MacWebsitesView.swift",
        "ReFocus/App/ContentView.swift",
        "ReFocus/Features/Stats/StatsView.swift",
        "ReFocus/Features/Settings/SettingsView.swift",
        "ReFocus/Platform/macOS/MacFocusView.swift",
        "ReFocus/Features/Timer/FocusSessionView.swift",
        "ReFocus/Features/Timer/ScheduleListView.swift"
    ]

    let oldProductPhrases = [
        "Same website list",
        "same website list",
        "Same websites",
        "same websites",
        "Use the same websites",
        "use the same websites",
        "Use your website list",
        "Your website list",
        "shared website list",
        "different website list",
        "Same saved sites",
        "same saved sites",
        "Keep saved sites",
        "keep saved sites",
        "keeps saved sites"
    ]

    for path in appFiles {
        let text = try source(path)
        for phrase in oldProductPhrases {
            try requireNotContains(text, phrase, "\(path) must not expose old website-list product copy.")
        }
    }

    let blocks = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let schedules = try source("ReFocus/Features/Timer/ScheduleListView.swift")

    try requireContains(blocks, "Saved sites on Mac and iPhone.", "Blocks must use the calm paid saved-sites outcome.")
    try requireContains(syncSignIn, "return \"Saved sites\"", "Sync Sign-In must talk about saved sites, not website-list plumbing.")
    try requireNotContains(syncSignIn, "savedWebsiteCountText", "Sync Sign-In must not sell the paid path with a one-site count.")
    try requireContains(websites, "Update saved sites", "iOS Websites conflict copy must say what to do.")
    try requireContains(macWebsites, "Update saved sites", "Mac Websites conflict copy must say what to do.")
    try requireContains(websites, "These lists don't match.", "iOS Websites conflict copy must name the mismatch, not claim both devices already have the list.")
    try requireContains(macWebsites, "These lists don't match.", "Mac Websites conflict copy must name the mismatch, not claim both devices already have the list.")
    try requireNotContains(websites, "Text(\"Saved sites on Mac and iPhone.\")", "iOS Websites conflict must not claim Mac and iPhone while the lists differ.")
    try requireNotContains(macWebsites, "Text(\"Saved sites on Mac and iPhone.\")", "Mac Websites conflict must not claim Mac and iPhone while the lists differ.")
    try requireNotContains(websites, "Choose one website list.", "iOS Websites must not expose list jargon in conflict copy.")
    try requireNotContains(macWebsites, "Choose the saved sites to use on Mac and iPhone.", "Mac Websites must not use awkward use-these-sites conflict copy.")
    try requireNotContains(websites, "Use these sites on Mac and iPhone.", "iOS Websites must not regress to use/list conflict copy.")
    try requireNotContains(macWebsites, "Use these sites on Mac and iPhone.", "Mac Websites must not regress to use/list conflict copy.")
    try requireContains(contentView, "$99/year. Sites on Mac and iPhone.", "Onboarding must sell the paid Mac/iPhone outcome plainly.")
    try requireContains(settings, "\"Saved sites on Mac and iPhone\"", "Settings must lead with the current paid saved-sites promise.")
    try requireNotContains(settings, "\"Same saved sites\"", "Settings must not drift back to the older same-saved-sites status label.")
    try requireContains(macFocus, "FocusIdleView(", "Mac Focus start must stay the live idle instrument.")
    try requireNotContains(macFocus, "Saved sites on Mac and iPhone.", "Mac Focus start must not claim Mac and iPhone from leftover preflight.")
    try requireContains(focus, "FocusIdleView(", "iOS Focus start must use the live idle surface.")
    try requireNotContains(focus, "return \"Saved for Mac and iPhone.\"", "iOS Focus must not claim Mac and iPhone from saved sites alone.")
    try requireContains(schedules, "Open ReFocus on \\(schedulePairedDeviceTitle) to update saved sites.", "Schedule mismatch copy must avoid website-list abstraction.")

    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Sync Sign-In Opal Calm No Count Paid Path", "All ledgers must record the Opal/Calm no-count paid path pass.")
    }
    try requireContains(mobbinReferences, "https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a", "Mobbin references must cite the Opal subscription screen used for this pass.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d", "Mobbin references must cite the Opal trial explainer used for this pass.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/69d20ec2-2ea7-4f96-a582-ed94adccac99", "Mobbin references must cite the Calm annual subscription screen used for this pass.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a", "Mobbin references must cite the Calm Premium benefits screen used for this pass.")
    try requireNotContains(mobbinReferences, "Sync Sign-In Opal Calm No Count Paid Path\n\n| WhatsApp", "This pass must not use WhatsApp as a fresh reference.")

    print("Opal/Calm paid-path vocabulary verified: app copy avoids one-site counts, keep-copy, and old website-list language.")
} catch {
    let message = "Opal/Calm paid-path vocabulary verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
