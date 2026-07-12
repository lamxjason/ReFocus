import Foundation

enum WebsiteOpalCalmSavedSitesSimplicityContractError: Error, CustomStringConvertible {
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
        throw WebsiteOpalCalmSavedSitesSimplicityContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteOpalCalmSavedSitesSimplicityContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nForbidden: \(needle)")
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = text.range(of: first),
          let secondRange = text.range(of: second) else {
        throw WebsiteOpalCalmSavedSitesSimplicityContractError.violation("\(message)\nMissing ordered tokens.")
    }
    try require(firstRange.lowerBound < secondRange.lowerBound, message)
}

do {
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(websites, #"if displayedWebsiteCount == 0 { return "Add sites to block." }"#, "Websites empty header should stay direct and action-led.")
    try requireContains(websites, #"return "Saved. Focus is off.""#, "Websites populated header should separate saved state from the Start Focus action.")
    try requireContains(websites, #"return "Blocking during Focus.""#, "Websites populated header should state the active blocking state without extra sync language.")
    try requireContains(websites, #"Text("Add sites once. They appear on Mac and iPhone.")"#, "Empty paid prompt should sell the cross-device saved-sites value instead of today's count.")
    try requireContains(websites, #"Text("See plan")"#, "Empty paid prompt should use one plain plan action.")
    try requireContains(websites, #"Text("Add 5 at once")"#, "Starter packs should make the value feel larger than one site.")
    try requireContains(websites, "Text(preset.subtitle)", "Starter pack rows should use concrete pack descriptions.")
    try requireContains(websites, #"displayedWebsiteCount > 0 && displayedWebsiteCount < 5"#, "Starter packs should remain visible for small saved-site lists so the page does not feel like a one-site upgrade.")
    try requireContains(macWebsites, #"Text("Add 5 at once")"#, "Mac starter packs should keep the five-site value in the quiet section header.")
    try requireContains(macWebsites, #"Text(missingDomains.isEmpty ? "Added" : "Add")"#, "Mac starter pack row actions should stay calm and avoid repeating the five-site value on every row.")
    try requireContains(macWebsites, #"displayedWebsiteCount > 0 && displayedWebsiteCount < 5"#, "Mac starter packs should remain visible for small saved-site lists.")
    try requireNotContains(macWebsites, #"Add \(missingDomains.count) at once"#, "Mac starter pack row actions must not repeat a long Add 5 at once label in every row.")
    try requireContains(macWebsites, #"return savedWebsiteMacSetupDetail"#, "Mac small-list header should state the setup state before any premium pitch.")
    try requireContains(macWebsites, #"return "Add more sites or start Focus.""#, "Mac premium-ready small-list copy should focus on the next useful action, not a one-site upsell.")
    try requireContains(websites, #"return "Open""#, "Saved-site actions should say Open, matching Opal object rows.")
    try requireContains(websites, #"return "Saved""#, "Saved-site rows should stay quiet when Focus is off.")
    try requireOrder(websites, "emptyState", "emptyPremiumSyncPrompt", "Starter lists should appear before the upgrade prompt in the empty Websites flow.")
    try requireNotContains(websites, #"$99/year for Mac and iPhone."#, "The Websites first viewport should not make the paid promise feel like a one-site price tag.")

    for phrase in [
        "Not blocking now",
        "Try a saved site",
        "Start Focus here",
        "Add a list or paste any site.",
        "Saved sites are saved.",
        "Saved sites saved",
        "Turn on Mac blocking before testing a saved site.",
        "Blocking is on now.",
        "Preview. Use iPhone or Mac to block."
    ] {
        try requireNotContains(websites, phrase, "Websites should keep the Opal/Calm saved-sites flow simple and quiet.")
    }

    let historicalLedgerNeedles = [
        "Website Opal Calm Saved Blocking Truth",
        "VerifyWebsiteOpalCalmSavedSitesSimplicityContract.swift",
        "Distracting sites",
        "Saved. Focus is off.",
        "Saved. Turn on Safari to block.",
        "Saved. Turn on Mac to block.",
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff"
    ]

    let currentLedgerNeedles = [
        "Website Small List Value First",
        "Add sites once. They appear on Mac and iPhone.",
        "tinder.com is saved. Turn on Mac to block it.",
        "Add 5 at once",
        "scratch/qa/goal-continuation-20260626/websites-small-list-value-first-macos.png",
        "https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7",
        "https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33",
        "This pass does **not** prove"
    ]

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        for needle in historicalLedgerNeedles + currentLedgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the Opal/Calm saved-sites simplicity pass.")
        }
    }

    print("Website Opal/Calm saved-sites simplicity verified: empty state, starter lists, saved rows, and one next action stay simple.")
} catch {
    let message = "Website Opal/Calm saved-sites simplicity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
