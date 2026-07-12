import Foundation

enum WebsiteReadyStartFocusCTAContractError: Error, CustomStringConvertible {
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
        throw WebsiteReadyStartFocusCTAContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteReadyStartFocusCTAContractError.missingContract(message)
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw WebsiteReadyStartFocusCTAContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw WebsiteReadyStartFocusCTAContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(source[start.lowerBound..<end.lowerBound])
}

func requireReadyCTA(file: String, name: String) throws {
    let notice = try section(file, from: "private var syncStatusNotice: some View", to: "private var syncNoticeIcon: String")
    let hasSharedCardCTA =
        notice.contains("ReFocusTogetherSetupCard(") &&
            notice.contains("primaryTitle: websiteTogetherPrimaryActionTitle") &&
            notice.contains("primaryAction: openWebsiteTogetherPrimaryAction")
    let hasCompactRowCTA =
        (notice.contains("Text(websiteTogetherTitle)") || notice.contains("Text(\"Same saved sites\")") || notice.contains("Text(\"Mac and iPhone\")")) &&
            notice.contains("Text(websiteTogetherPrimaryActionTitle)") &&
            notice.contains("openWebsiteTogetherPrimaryAction()")

    try require(
        (hasSharedCardCTA || hasCompactRowCTA) &&
            notice.contains("if websitePolicyProofIsReady { return \"Start Focus\" }") &&
            notice.contains("startFocusFromWebsiteSyncStatus()"),
        "\(name) must make matched Mac and iPhone website sync resolve to a guarded Start Focus action."
    )

    try require(
        file.contains("private func startFocusFromWebsiteSyncStatus()") &&
            file.contains("name: .refocusNavigationRequest") &&
            file.contains("ReFocusDeepLinkKey.tab: \"focus\"") &&
            file.contains("ReFocusDeepLinkKey.screen: \"start-session\""),
        "\(name) Start Focus CTA must route through the existing guarded Focus start path."
    )
}

func run() throws {
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try requireReadyCTA(file: websiteList, name: "iOS Websites")
    try requireReadyCTA(file: macWebsites, name: "macOS Websites")

    try require(
        mobbinReferences.contains("Website Ready Start Focus CTA") &&
            mobbinReferences.contains("[Opal focus session setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)") &&
            mobbinReferences.contains("[Brave sync setup](https://mobbin.com/screens/f0a56495-eb02-476d-a864-5e08a29ea1cd)"),
        "MOBBIN_REFERENCES.md must record the ready-state Start Focus CTA references."
    )

    try require(
        designQA.contains("Website ready Start Focus CTA") &&
            designQA.contains("VerifyWebsiteReadyStartFocusCTAContract.swift") &&
            designQA.contains("/tmp/refocus-websites-start-focus-ready.png"),
        "DESIGN_QA.md must record ready-state Start Focus QA and screenshot evidence."
    )

    try require(
        developmentStatus.contains("Website Ready Start Focus CTA") &&
            developmentStatus.contains("VerifyWebsiteReadyStartFocusCTAContract.swift"),
        "DEVELOPMENT_STATUS.md must record the ready-state Start Focus CTA implementation and verifier."
    )

    print("Website ready Start Focus CTA verified: matched Mac and iPhone website sync offers a guarded Start Focus action before repair/sync CTAs.")
}

do {
    try run()
} catch {
    let message = "Website ready Start Focus CTA verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
