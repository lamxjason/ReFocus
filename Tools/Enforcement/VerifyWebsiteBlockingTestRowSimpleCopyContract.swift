import Foundation

enum WebsiteBlockingTestRowSimpleCopyContractError: Error, CustomStringConvertible {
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
        throw WebsiteBlockingTestRowSimpleCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteBlockingTestRowSimpleCopyContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ source: String, _ token: String, _ message: String) throws {
    try require(!source.contains(token), "\(message) Found: \(token)")
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw WebsiteBlockingTestRowSimpleCopyContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw WebsiteBlockingTestRowSimpleCopyContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

do {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        !sharedWebsites.contains("websiteBlockingTestRow") &&
            !macWebsites.contains("websiteBlockingTestRow") &&
            !sharedWebsites.contains("runWebsiteBlockingTestPrimaryAction") &&
            !macWebsites.contains("runWebsiteBlockingTestPrimaryAction"),
        "Sites must not remount the leftover blocking-test row."
    )

    let sharedRowAction = try section(
        sharedWebsites,
        from: "private var savedWebsiteRowActionTitle:",
        to: "private var savedWebsiteRowActionIcon"
    )
    let macRowAction = try section(
        macWebsites,
        from: "private var savedWebsiteRowActionTitle:",
        to: "private var savedWebsiteRowActionIcon"
    )
    let sharedOpenTest = try section(
        sharedWebsites,
        from: "private func openProtectionTest(for domain: String)",
        to: "private var savedWebsiteRowStatus"
    )
    let macOpenTest = try section(
        macWebsites,
        from: "private func openProtectionTest(for domain: String)",
        to: "private var savedWebsiteRowStatus"
    )

    try requireContains(sharedRowAction, "return \"Try site\"", "Shared Sites should only offer Try site after setup and Focus are active.")
    try requireContains(sharedOpenTest, "guard platformProtectionIsReady else", "Shared Sites must route through setup before opening a saved site.")
    try requireContains(sharedOpenTest, "guard isCurrentWebsiteProtectionVerified else", "Shared Sites must start Focus before opening a saved site.")
    try requireContains(macRowAction, "return \"Try site\"", "Mac Sites should only offer Try site after setup and Focus are active.")
    try requireContains(macOpenTest, "guard networkManager.isEnabled else", "Mac Sites must route through the filter before opening a saved site.")
    try requireContains(macOpenTest, "guard macWebsiteTrySiteMayOpen else", "Mac Sites must start Focus before opening a saved site.")

    for appSource in [sharedWebsites, macWebsites] {
        try requireNotContains(appSource, "Saved sites need Safari.", "Active source must not use soft needs-copy for the setup row.")
        try requireNotContains(appSource, "Saved sites need Mac blocking.", "Active source must not use soft needs-copy for the setup row.")
        try requireNotContains(appSource, "Open during Focus.", "Active source must not offer a vague open state for the protected test.")
        try requireNotContains(appSource, "Turn on Mac blocking before testing a saved site.", "Active source must not use the old Mac blocking jargon.")
        try requireNotContains(appSource, "Blocking is on now.", "Active source must not claim browser blocking before a real browser check.")
        try requireNotContains(appSource, "return \"Focus off\"", "Saved rows should directly say when sites are not blocking.")
        try requireNotContains(appSource, "return \"Blocking during Focus\"", "Saved rows should keep active row status short while subtitles carry the full Focus wording.")
    }

    for ledger in [mobbinReferences, designQA, developmentStatus, physicalQA] {
        try requireContains(ledger, "Blocking Truth Row Labels Opal Calm", "All status/design ledgers must record this blocking-truth pass.")
        try requireContains(ledger, "VerifyWebsiteBlockingTestRowSimpleCopyContract.swift", "All status/design ledgers must mention this verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc", "All ledgers must cite the inspected Opal blocking reference.")
        try requireContains(ledger, "https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33", "All ledgers must cite the inspected Calm settings-row reference.")
    }
    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep the real-browser proof boundary explicit.")

    print("Website blocking test row simple copy verified: leftover test row is gone; Try site stays gated on saved rows.")
} catch {
    let message = "Website blocking test row simple-copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
