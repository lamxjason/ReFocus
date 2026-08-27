import Foundation

enum WebsiteOpalCalmCurrentGuardError: Error, CustomStringConvertible {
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
        throw WebsiteOpalCalmCurrentGuardError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteOpalCalmCurrentGuardError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

do {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let planner = try source("ReFocus/Core/Models/WebsiteInteriorHonestyPlanner.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(planner, "static let title = \"Sites\"", "Sites must lead with the saved object.")
    try requireContains(planner, "case .empty: return \"Add sites for Focus.\"", "Empty Sites must be one clear action.")
    try requireContains(planner, "case .blockedNow: return \"Blocking during Focus.\"", "Active Sites must name blocking only with a session receipt.")
    try requireContains(planner, "if sessionReceiptActive { return .blockedNow }", "Blocked-now must require a session receipt.")

    for (name, text) in [
        ("WebsiteListView", iosWebsites),
        ("MacWebsitesView", macWebsites)
    ] {
        try requireContains(text, "WebsiteInteriorHonestyPlanner.title", "\(name) must use the honesty planner.")
        try requireContains(text, "websiteCommandHeader", "\(name) must keep the slim header.")
        try requireContains(text, "addWebsiteSection", "\(name) must keep the add field.")
        try requireContains(text, "websiteSyncManager.addWebsite", "\(name) add must stay on WebsiteSyncManager.")
        try requireContains(text, "WebsiteFavicon", "\(name) must use real site identity where available.")
        try requireNotContains(text, "WebsitePresetPack", "\(name) must not remount leftover starter packs.")
        try requireNotContains(text, "Text(\"Starter lists\")", "\(name) must not remount leftover starter lists.")
        try requireNotContains(text, "Text(\"Add 5 at once\")", "\(name) must not remount leftover pack value copy.")
    }

    for banned in [
        "Saved sites are saved.",
        "Saved sites saved",
        "Use this list",
        "Use this list on both",
        "Choose one list",
        "Choose the saved sites",
        "One website list",
        "Blocking is on now.",
        "Turn on Mac blocking before testing a saved site.",
        "Turn on Mac before testing a saved site.",
        "Turn on Mac before opening the saved site",
        "Start Focus before opening the saved site",
        "Preview. Use iPhone or Mac to block.",
        "Saved. Use iPhone or Mac to block.",
        "Saved here. Upgrade",
        "Saved here. Sign in",
        "Sync is connected"
    ] {
        try requireNotContains(iosWebsites + "\n" + macWebsites, banned, "Websites must not regress to stale sync, choose-list, or instruction-chain copy.")
    }

    let ledgerNeedles = [
        "Website Opal Calm Saved Blocking Truth",
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff",
        "does **not** prove"
    ]

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Website ledgers must keep Opal/Calm references and physical-proof boundary.")
        }
    }

    print("Website Opal/Calm current guard verified: live Sites use the honesty planner; leftover starter packs stay gone.")
} catch {
    let message = "Website Opal/Calm current guard failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
