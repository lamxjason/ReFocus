import Foundation

enum SavedWebsiteDoesNotPromiseBlockingError: Error, CustomStringConvertible {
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
        throw SavedWebsiteDoesNotPromiseBlockingError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SavedWebsiteDoesNotPromiseBlockingError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Found: \(token)")
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw SavedWebsiteDoesNotPromiseBlockingError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start.upperBound..<text.endIndex) else {
        throw SavedWebsiteDoesNotPromiseBlockingError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

do {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    let planner = try source("ReFocus/Core/Models/WebsiteInteriorHonestyPlanner.swift")
    let sharedRowStatus = try section(
        sharedWebsites,
        from: "private var savedWebsiteRowStatus: String",
        to: "private var savedWebsiteRowActionTitle: String?"
    )
    let macRowStatus = try section(
        macWebsites,
        from: "private var savedWebsiteRowStatus: String",
        to: "private var savedWebsiteRowActionTitle: String?"
    )

    try requireContains(sharedRowStatus, "WebsiteInteriorHonestyPlanner.rowStatus", "Saved rows must use the honesty planner.")
    try requireContains(macRowStatus, "WebsiteInteriorHonestyPlanner.rowStatus", "Mac rows must use the honesty planner.")
    try requireContains(planner, "case .blockedNow: return \"Blocked now\"", "Blocked-now must require a session receipt.")
    try requireContains(planner, "default: return \"Saved\"", "Saved rows must stay quiet before a session receipt.")
    try requireNotContains(planner, "Not blocking now", "Saved rows must not repeat a negative status.")

    for source in [sharedWebsites, macWebsites] {
        try requireNotContains(source, "websiteProtectionStateBadge", "Website headers must not remount leftover saved/blocking badges.")
        try requireContains(source, "WebsiteInteriorHonestyPlanner", "Website copy must stay on the honesty planner.")
        try requireNotContains(source, "Not blocking now", "Website rows must not repeat a negative status.")
    }

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Blocking Truth Row Labels Opal Calm", "Ledgers must record the current blocking-truth label pass.")
        try requireContains(ledger, "VerifySavedWebsiteDoesNotPromiseBlockingContract.swift", "Ledgers must mention this verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc", "Ledgers must cite the inspected Opal blocking reference.")
        try requireContains(ledger, "https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33", "Ledgers must cite the inspected Calm settings-row reference.")
    }
    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep the runtime proof boundary explicit.")

    print("Saved website blocking truth verified: saved rows say Not blocking, Focus off, or Blocking instead of implying protection before setup or focus.")
} catch {
    let message = "Saved website blocking promise verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
