import Foundation

enum OpalCalmNoOneSiteValueLanguageContractError: Error, CustomStringConvertible {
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
        throw OpalCalmNoOneSiteValueLanguageContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmNoOneSiteValueLanguageContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nForbidden: \(needle)")
}

do {
    let appContent = try source("ReFocus/App/ContentView.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let stats = try source("ReFocus/Features/Stats/StatsView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(appContent, #"return "Choose what to block.""#, "Onboarding empty blocker states must use a broad action instead of one-site framing.")
    try requireContains(paywall, #"return "Block sites on Mac and iPhone""#, "Premium setup rows must use a broad Mac/iPhone result without count anchoring.")
    try requireNotContains(websites, "savedWebsiteListSubtitle", "Leftover iOS Sites list subtitle stays gone.")
    try requireNotContains(macWebsites, "savedWebsiteListSubtitle", "Leftover Mac Sites list subtitle stays gone.")
    try requireNotContains(macWebsites, "createdAt.formatted", "Leftover unused Mac Sites row added-date stays gone.")
    try requireContains(macWebsites, "Text(website.domain)", "Mac Sites rows keep the live site host.")
    try requireContains(macWebsites, "Text(statusText)", "Mac Sites rows keep the live block state.")
    try requireNotContains(websites, "return \"Saved sites on Mac and iPhone.\"", "Leftover iOS Sites syncNotice stays gone.")
    try requireNotContains(macWebsites, "return \"Saved sites on Mac and iPhone.\"", "Leftover Mac Sites syncNotice stays gone.")
    try requireContains(macFocus, #"websiteSyncManager.blockedWebsites.isEmpty ? "Add" : "Saved""#, "Mac Focus shared-sites status must say Saved instead of showing a tiny site count.")
    try requireContains(stats, #"detail: "Choose what to block.""#, "Activity empty setup action must avoid one-site framing.")
    try requireContains(stats, #"detail: "Add sites or apps to the next Focus.""#, "Activity no-target action must avoid one-target framing.")
    try requireContains(stats, #"Add sites or apps so the next session shows what was protected."#, "Activity weekly narrative must avoid one-target framing.")

    let noOneSiteFiles = [
        ("Onboarding", appContent),
        ("Premium paywall", paywall),
        ("iOS Websites", websites),
        ("macOS Websites", macWebsites),
        ("Mac Focus", macFocus),
        ("Activity", stats)
    ]

    for (name, text) in noOneSiteFiles {
        for forbidden in [
            #"site\(websiteSyncManager.blockedWebsites.count == 1 ? "" : "s") saved for Mac and iPhone."#,
            #"site is" : "sites are"#,
            "available when you start Focus on either device.",
            "Add a site here. It appears",
            "Add a site here and it appears",
            "Choose one site or app.",
            "Add one app or website to the next Focus.",
            "Add one app or website so the next session shows what was protected."
        ] {
            try requireNotContains(text, forbidden, "\(name) must not make paid/setup value feel like one tiny site or one target.")
        }
    }

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Opal Calm No One Site Value Language", "Ledgers must record this Opal/Calm value-language pass.")
        try requireContains(ledger, "VerifyOpalCalmNoOneSiteValueLanguageContract.swift", "Ledgers must name the focused no-one-site verifier.")
        try requireContains(ledger, "Block sites on Mac and iPhone", "Ledgers must record the count-free replacement copy.")
        try requireContains(ledger, "Saved here. Open ReFocus", "Ledgers must record the plural saved-sites handoff.")
        try requireContains(ledger, "Choose what to block.", "Ledgers must record the Activity empty-state replacement copy.")
        try requireContains(ledger, "https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518", "Ledgers must cite the Opal premium paywall reference.")
        try requireContains(ledger, "https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d", "Ledgers must cite the Opal annual/trial reference.")
        try requireContains(ledger, "https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a", "Ledgers must cite the Calm Premium reference.")
        try requireContains(ledger, "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c", "Ledgers must cite the Calm annual subscription reference.")
    }

    print("Opal/Calm no-one-site value language verified: paid and setup copy stays plural, calm, and count-free while internal diagnostics can still track counts.")
} catch {
    let message = "Opal/Calm no-one-site value language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
