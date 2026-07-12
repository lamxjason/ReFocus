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

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw WebsiteOpalCalmCurrentGuardError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw WebsiteOpalCalmCurrentGuardError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for (name, text) in [
        ("WebsiteListView", iosWebsites),
        ("MacWebsitesView", macWebsites)
    ] {
        try requireContains(text, #"Text("Distracting sites")"#, "\(name) must lead with the saved object.")
        try requireContains(text, #"Text("Sites")"#, "\(name) must label the saved domains as Sites.")
        try requireContains(text, "Add sites to block.", "\(name) empty state must be one clear action.")
        try requireContains(text, "Saved. Focus is off.", "\(name) must separate saved state from the Start Focus action.")
        try requireContains(text, "Blocking during Focus.", "\(name) must name active blocking plainly.")
        try requireContains(text, "Add sites once. They appear on Mac and iPhone.", "\(name) must make the paid cross-device value concrete.")
        try requireContains(text, "Saved sites on Mac and iPhone.", "\(name) must keep the paid value short.")
        try requireContains(text, "Saved on Mac and iPhone.", "\(name) must reserve Mac/iPhone saved outcome copy.")
        try requireContains(text, "WebsiteFavicon", "\(name) must use real site identity where available.")
    }

    try requireContains(iosWebsites, "Preview. Blocking works on iPhone or Mac.", "iOS simulator copy must point to real device blocking.")
    try requireContains(iosWebsites, #"if isIOSSimulatorBuild { return "Start Focus" }"#, "iOS simulator state must be Start Focus-led.")
    try requireContains(iosWebsites, #"Text("Add 5 at once")"#, "iOS starter packs must feel larger than one site.")
    try requireContains(macWebsites, "Saved. Turn on Mac to block.", "Mac saved state must name local setup truth.")
    try requireContains(macWebsites, "Turn on Mac to block sites.", "Mac setup copy must be one plain action.")
    try requireContains(macWebsites, "Turn on Mac to block this site", "Mac row help must use plain local action copy.")
    try requireContains(macWebsites, "Start Focus to block this site", "Mac row help must separate local setup from Focus start.")
    try requireContains(macWebsites, #"Text(missingDomains.isEmpty ? "Added" : "Add")"#, "Mac starter packs must keep the add action short.")
    try requireContains(macWebsites, #""Add \(missingDomains.count) domains from \(preset.title)""#, "Mac starter packs must keep the multi-site add value in help copy.")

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

    let iosCommandSubtitle = try section(
        iosWebsites,
        from: "private var websiteCommandSubtitle: String {",
        to: "private var displayedWebsiteCount: Int"
    )
    let macCommandSubtitle = try section(
        macWebsites,
        from: "private var websiteCommandSubtitle: String {",
        to: "private var displayedWebsiteCount: Int"
    )

    for commandSubtitle in [iosCommandSubtitle, macCommandSubtitle] {
        try requireContains(commandSubtitle, "Add sites to block.", "Website command subtitle must handle empty state plainly.")
        try requireContains(commandSubtitle, "Saved. Focus is off.", "Website command subtitle must handle saved-but-idle state plainly without merging state and action.")
        try requireContains(commandSubtitle, "Blocking during Focus.", "Website command subtitle must handle active state plainly.")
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

    print("Website Opal/Calm current guard verified: Websites lead with Distracting sites, Sites, honest saved/blocking states, and one local next action.")
} catch {
    let message = "Website Opal/Calm current guard failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
