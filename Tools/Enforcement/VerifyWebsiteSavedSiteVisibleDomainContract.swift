import Foundation

enum WebsiteSavedSiteVisibleDomainContractError: Error, CustomStringConvertible {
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
let screenshotPaths = [
    "scratch/qa/saved-sites-blocking-clarity-20260620/ios-websites-before.png",
    "scratch/qa/saved-sites-blocking-clarity-20260620/ios-websites-after.png",
    "scratch/qa/saved-sites-blocking-clarity-20260620/iphone17-websites-after.png",
    "scratch/qa/saved-sites-blocking-clarity-20260620/mac-websites-before.png",
    "scratch/qa/saved-sites-blocking-clarity-20260620/mac-websites-after.png"
]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw WebsiteSavedSiteVisibleDomainContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteSavedSiteVisibleDomainContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

func requireFileExists(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    try require(FileManager.default.fileExists(atPath: url.path), "Missing screenshot evidence: \(url.path)")
}

do {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for source in [sharedWebsites, macWebsites] {
        try requireContains(
            source,
            "if displayedWebsiteCount == 1, let domain = firstTestDomain",
            "Saved-site browser-open copy must only name one domain when exactly one visible site is saved."
        )
        try requireContains(
            source,
            "displayedWebsites.first?.domain",
            "Saved-site tests must target the first visible saved row, not a stale manager-only domain."
        )
        try requireNotContains(
            source,
            "websiteSyncManager.blockedWebsites.first?.domain",
            "Saved-site first-domain state must not bypass pending/visible websites."
        )
    }

    try requireContains(
        sharedWebsites,
        "return \"Sites are saved. \\(browserName) will still open them.\"",
        "Shared Websites must use plural browser-open copy when more than one site is visible."
    )
    try requireContains(
        macWebsites,
        "return \"Sites are saved. Chrome will still open them.\"",
        "Mac Websites must use plural Chrome-open copy when more than one site is visible."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Website Saved Domain Summary",
            "All QA ledgers must record this Mobbin-backed saved-site domain-summary pass."
        )
    }

    for reference in [
        "https://mobbin.com/screens/2b63d664-eed1-46b4-a87f-1dd662dcc492",
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58",
        "https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d"
    ] {
        try requireContains(
            mobbinReferences,
            reference,
            "Mobbin reference ledger must cite the inspected saved-site status references."
        )
    }

    for screenshotPath in screenshotPaths {
        try requireFileExists(screenshotPath)
        try requireContains(
            designQA,
            root.appendingPathComponent(screenshotPath).path,
            "Design QA must cite before/after screenshot evidence for saved-site domain-summary clarity."
        )
    }

    try requireContains(
        physicalQA,
        "This pass does not prove StoreKit purchase, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone runtime sync.",
        "Physical QA must keep source/design clarity separate from real runtime blocking proof."
    )

    print("Website saved-domain summary verified: saved-site headers use visible rows, plural copy avoids mismatched domains, Mobbin references and screenshot evidence are ledgered, and physical proof remains gated.")
} catch {
    let message = "Website saved-domain summary verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
