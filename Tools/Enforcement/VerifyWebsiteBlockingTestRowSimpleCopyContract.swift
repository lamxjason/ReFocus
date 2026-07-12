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

    let sharedDetail = try section(
        sharedWebsites,
        from: "private var websiteBlockingTestDetail: String",
        to: "private var websiteBlockingTestActionTitle: String"
    )
    let sharedAction = try section(
        sharedWebsites,
        from: "private var websiteBlockingTestActionTitle: String",
        to: "private var savedWebsiteRowStatus: String"
    )
    let sharedPrimaryAction = try section(
        sharedWebsites,
        from: "private func runWebsiteBlockingTestPrimaryAction()",
        to: "@ViewBuilder"
    )
    let macDetail = try section(
        macWebsites,
        from: "private var websiteBlockingTestDetail: String",
        to: "private var websiteBlockingTestActionTitle: String"
    )
    let macAction = try section(
        macWebsites,
        from: "private var websiteBlockingTestActionTitle: String",
        to: "private var savedWebsiteRowStatus: String"
    )
    let macPrimaryAction = try section(
        macWebsites,
        from: "private func runWebsiteBlockingTestPrimaryAction()",
        to: "@ViewBuilder"
    )

    try requireContains(sharedDetail, "Saved. Turn on Safari to block.", "iOS must name the local setup step before opening a saved site.")
    try requireContains(sharedDetail, "Turn on Mac to block sites.", "Shared macOS path must name the local setup step before opening a saved site.")
    try requireContains(sharedDetail, "Start Focus when ready.", "Shared Websites must separate setup from starting Focus.")
    try requireContains(sharedDetail, "Open a saved site to check.", "Shared Websites must avoid claiming blocking before the browser check.")
    try requireContains(sharedAction, "return \"Try site\"", "Shared Websites should only offer Try site after setup and Focus are active.")
    try requireContains(sharedPrimaryAction, "if !platformProtectionIsReady", "Shared Websites must route through setup before testing a saved site.")
    try requireContains(sharedPrimaryAction, "if !blockEnforcementManager.isEnforcing", "Shared Websites must start Focus before testing a saved site.")
    try requireContains(sharedPrimaryAction, "openProtectionTest(for: domain)", "Shared Websites must only open the saved domain after setup and Focus gates.")

    try requireContains(macDetail, "Turn on Mac to block sites.", "Mac Websites must name the local setup step before opening a saved site.")
    try requireContains(macDetail, "Start when you're ready.", "Mac Websites must separate setup from starting Focus.")
    try requireContains(macDetail, "Open a saved site to check.", "Mac Websites must avoid claiming blocking before the browser check.")
    try requireContains(macAction, "return \"Try site\"", "Mac Websites should only offer Try site after setup and Focus are active.")
    try requireContains(macPrimaryAction, "else if !networkManager.isEnabled", "Mac Websites must route through Network Filter setup before testing.")
    try requireContains(macPrimaryAction, "else if !blockEnforcementManager.isEnforcing", "Mac Websites must start Focus before testing a saved site.")
    try requireContains(macPrimaryAction, "openProtectionTest(for: domain)", "Mac Websites must only open the saved domain after setup and Focus gates.")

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

    print("Website blocking test row simple copy verified: setup, start Focus, and Try site are separated with direct Opal/Calm-style labels.")
} catch {
    let message = "Website blocking test row simple-copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
