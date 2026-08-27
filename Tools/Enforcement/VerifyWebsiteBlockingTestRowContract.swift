import Foundation

enum WebsiteBlockingTestRowContractError: Error, CustomStringConvertible {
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
        throw WebsiteBlockingTestRowContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteBlockingTestRowContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireOrder(_ source: String, _ tokens: [String], _ message: String) throws {
    var searchStart = source.startIndex
    for token in tokens {
        guard let range = source.range(of: token, range: searchStart..<source.endIndex) else {
            throw WebsiteBlockingTestRowContractError.missingContract(message)
        }
        searchStart = range.upperBound
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw WebsiteBlockingTestRowContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw WebsiteBlockingTestRowContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

do {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let iosBody = try section(iosWebsites, from: "var body: some View", to: "private var commandHeaderTopPadding")
    try requireOrder(
        iosBody,
        [
            "websiteCommandHeader",
            "addWebsiteSection",
            "websiteList",
            "websitePolicyConflictResolutionCard"
        ],
        "iOS Sites must stay header, add, list, and mismatch. The leftover blocking-test row stays gone."
    )

    let macBody = try section(macWebsites, from: "var body: some View", to: "private var websiteCommandHeader")
    try requireOrder(
        macBody,
        [
            "websiteCommandHeader",
            "addWebsiteSection",
            "websiteList",
            "websitePolicyConflictResolutionCard"
        ],
        "macOS Sites must stay header, add, list, and mismatch. The leftover blocking-test row stays gone."
    )

    try require(
        !iosWebsites.contains("websiteBlockingTestRow") &&
            !macWebsites.contains("websiteBlockingTestRow") &&
            !iosWebsites.contains("runWebsiteBlockingTestPrimaryAction") &&
            !macWebsites.contains("runWebsiteBlockingTestPrimaryAction"),
        "Sites must not remount the leftover blocking-test row."
    )

    try requireContains(iosWebsites, "return \"Try site\"", "iOS saved-site Try site stays on the row, not a leftover test row.")
    try requireContains(macWebsites, "return \"Try site\"", "macOS saved-site Try site stays on the row, not a leftover test row.")
    try requireContains(iosWebsites, "private func openProtectionTest(for domain: String)", "iOS must keep the guarded per-domain check.")
    try requireContains(macWebsites, "private func openProtectionTest(for domain: String)", "macOS must keep the guarded per-domain check.")

    let iosOpenTest = try section(iosWebsites, from: "private func openProtectionTest(for domain: String)", to: "private var savedWebsiteRowStatus")
    try requireOrder(
        iosOpenTest,
        [
            "guard platformProtectionIsReady else",
            "openPlatformWebsiteProtectionSettings()",
            "guard isCurrentWebsiteProtectionVerified else",
            "startFocusFromWebsiteSyncStatus()",
            "UIApplication.shared.open(url)"
        ],
        "iOS Try site must setup and start Focus before opening the domain."
    )

    let macOpenTest = try section(macWebsites, from: "private func openProtectionTest(for domain: String)", to: "private var savedWebsiteRowStatus")
    try requireOrder(
        macOpenTest,
        [
            "guard networkManager.isEnabled else",
            "await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)",
            "guard macWebsiteTrySiteMayOpen else",
            "startFocusFromWebsiteSyncStatus()",
            "NSWorkspace.shared.open(url)"
        ],
        "macOS Try site must setup and start Focus before opening the domain."
    )

    try require(
        !iosBody.contains("websiteProtectionTestCard") &&
            !macBody.contains("websiteProtectionTestCard"),
        "The first Sites path must not remount the old proof card."
    )

    try requireContains(mobbinReferences, "Website Blocking Test Row", "MOBBIN_REFERENCES.md must record this blocking-test row pass.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f", "Mobbin references must cite the fresh Opal blocking setup reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/f2dbc8b8-cd62-4853-b6bc-b2c34e1ae7ae", "Mobbin references must cite the fresh Calm simple-list reference.")
    try requireContains(designQA, "Website Blocking Test Row", "DESIGN_QA.md must record this blocking-test row pass.")
    try requireContains(developmentStatus, "Website Blocking Test Row", "DEVELOPMENT_STATUS.md must record this blocking-test row pass.")
    try requireContains(physicalQA, "Website Blocking Test Row", "PHYSICAL_DEVICE_QA.md must keep the physical proof boundary for this pass.")

    print("Website blocking test row verified: leftover test row is gone; Try site stays on saved rows and only opens after a device receipt.")
} catch {
    let message = "Website blocking test row verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
