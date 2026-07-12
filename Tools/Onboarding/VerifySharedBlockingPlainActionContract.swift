import Foundation

enum SharedBlockingPlainActionContractError: Error, CustomStringConvertible {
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
        throw SharedBlockingPlainActionContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SharedBlockingPlainActionContractError.missingContract(message)
    }
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = text.range(of: first),
          let secondRange = text.range(of: second) else {
        throw SharedBlockingPlainActionContractError.missingContract(message)
    }

    try require(firstRange.lowerBound < secondRange.lowerBound, message)
}

func slice(_ text: String, from startMarker: String, to endMarker: String) throws -> String {
    guard let start = text.range(of: startMarker) else {
        throw SharedBlockingPlainActionContractError.missingContract("Missing start marker: \(startMarker)")
    }
    guard let end = text[start.upperBound...].range(of: endMarker) else {
        throw SharedBlockingPlainActionContractError.missingContract("Missing end marker after \(startMarker): \(endMarker)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

do {
    let iOSWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let iOSVisibleSavedStack = try slice(
        iOSWebsites,
        from: "var body: some View",
        to: "private var commandHeaderTopPadding"
    )
    let macVisibleSavedStack = try slice(
        macWebsites,
        from: "var body: some View",
        to: "private var websiteCommandHeader"
    )

    try require(
        iOSVisibleSavedStack.contains("websiteBlockingTestRow") &&
            !iOSVisibleSavedStack.contains("websiteTogetherNotice"),
        "iOS Websites must show one plain next-action row for saved sites, not a separate sync notice plus test row."
    )
    try requireOrder(
        iOSVisibleSavedStack,
        "addWebsiteSection",
        "if displayedWebsiteCount > 0",
        "iOS Websites must let people add a site before showing the saved-site blocking state."
    )

    try require(
        macVisibleSavedStack.contains("websiteBlockingTestRow") &&
            !macVisibleSavedStack.contains("websiteTogetherNotice"),
        "macOS Websites must show one plain next-action row for saved sites, not a separate sync notice plus test row."
    )
    try requireOrder(
        macVisibleSavedStack,
        "addWebsiteSection",
        "if displayedWebsiteCount > 0",
        "macOS Websites must let people add a site before showing the saved-site blocking state."
    )

    let iOSPlainAction = try slice(
        iOSWebsites,
        from: "private var websiteBlockingTestRow: some View",
        to: "@ViewBuilder\n    private var websiteTogetherNotice"
    )
    let macPlainAction = try slice(
        macWebsites,
        from: "private var websiteBlockingTestRow: some View",
        to: "@ViewBuilder\n    private var websiteTogetherNotice"
    )

    try require(
            iOSPlainAction.contains("Text(websiteBlockingTestTitle)") &&
            !iOSPlainAction.contains("Text(\"Test blocking\")") &&
            iOSPlainAction.contains("\"Turn on Safari\"") &&
            iOSPlainAction.contains("\"Saved sites on Mac and iPhone.\"") &&
            iOSPlainAction.contains("\"Open ReFocus on Mac.\"") &&
            iOSPlainAction.contains("\"Start Focus when ready.\""),
        "iOS Websites next-action row must use plain action language for local blocking, paid Mac+iPhone use, pairing, and starting focus."
    )

    try require(
            macPlainAction.contains("Text(websiteBlockingTestTitle)") &&
            !macPlainAction.contains("Text(\"Test blocking\")") &&
            macPlainAction.contains("\"Turn on Mac\"") &&
            macPlainAction.contains("\"$99/year. Saved sites on Mac and iPhone.\"") &&
            macPlainAction.contains("\"Open ReFocus on iPhone.\"") &&
            macPlainAction.contains("\"Start when you're ready.\""),
        "macOS Websites next-action row must use plain action language for local blocking, paid Mac+iPhone use, pairing, and starting focus."
    )

    for (name, plainAction) in [("iOS", iOSPlainAction), ("macOS", macPlainAction)] {
        try require(
                !plainAction.contains("domains") &&
                !plainAction.contains("Filter prepared") &&
                !plainAction.contains("Filter setup") &&
                !plainAction.contains("Start test") &&
                !plainAction.contains("Start a 60-second test"),
            "\(name) plain action row must not expose domain/filter/proof-test jargon in the main customer path."
        )
    }

    try require(
        !iOSVisibleSavedStack.contains("safariBlockingNotice") &&
            !macVisibleSavedStack.contains("networkExtensionNotice"),
        "Saved website screens must not stack a second platform setup notice under the single next-action row."
    )

    try require(
        contentView.contains("title: contentBlocker.isEnabled ? \"Safari is on\" : \"Turn on Safari\"") &&
            contentView.contains("title: \"Saved sites\"") &&
            contentView.contains("badge: macSyncReadinessBadge") &&
            contentView.contains("Text(onboardingReadySupportDetail)") &&
            !contentView.contains("Text(\"Setup\")") &&
            contentView.contains("Text(\"Apps stay on each device.\")"),
        "Onboarding must teach the same simple model: same saved sites, turn on this device, then start."
    )

    try require(
        developmentStatus.contains("Shared Blocking Plain Action") &&
            developmentStatus.contains("VerifySharedBlockingPlainActionContract.swift"),
        "DEVELOPMENT_STATUS.md must record the shared-blocking plain action pass."
    )

    try require(
        designQA.contains("Shared Blocking Plain Action") &&
            designQA.contains("Opal") &&
            designQA.contains("Calm"),
        "DESIGN_QA.md must record the Opal/Calm design references for this simplification."
    )

    try require(
        mobbinReferences.contains("Shared Blocking Plain Action") &&
            mobbinReferences.contains("https://mobbin.com/flows/210e154f-3fc0-42db-8c2e-ba584f2a0254") &&
            mobbinReferences.contains("https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245"),
        "MOBBIN_REFERENCES.md must record the Opal/Calm Mobbin references used for this plain action model."
    )

    try require(
        physicalQA.contains("Shared Blocking Plain Action") &&
            physicalQA.contains("does not prove physical Safari, Network Filter, or Screen Time enforcement"),
        "PHYSICAL_DEVICE_QA.md must keep this UI simplification separate from signed-device blocking proof."
    )

    print("Shared blocking plain action verified: onboarding and Websites now teach one simple saved-sites action path, add-site stays first, and proof details stay out of the main customer row.")
} catch {
    let message = "Shared blocking plain action verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
