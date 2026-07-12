import Foundation

enum WebsiteListPlainSyncCopyError: Error, CustomStringConvertible {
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
        throw WebsiteListPlainSyncCopyError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteListPlainSyncCopyError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw WebsiteListPlainSyncCopyError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw WebsiteListPlainSyncCopyError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    for (name, text) in [
        ("WebsiteListView", websiteList),
        ("MacWebsitesView", macWebsites)
    ] {
        try require(
            text.contains("Text(\"Distracting sites\")"),
            "\(name) must lead with the saved object, not the sync mechanism."
        )
        try require(
            text.contains("Add sites to block."),
            "\(name) must explain the empty website state as one direct action."
        )
        try require(
            text.contains("Sign in once. These sites appear on Mac and iPhone.") ||
                text.contains("Sign in for Mac and iPhone.") ||
                text.contains("Start Focus to block here. Sign in for Mac too.") ||
                text.contains("Sign in with Apple on Mac and iPhone.") ||
                text.contains("Sign in to use saved sites on iPhone."),
            "\(name) must make account setup feel like one plain saved-site step."
        )
        try require(
            text.contains("See yearly plan for saved sites on Mac and iPhone.") ||
                text.contains("Start Focus here. See plan for Mac and iPhone.") ||
                text.contains("Start Focus to block here. See plan for Mac too.") ||
                text.contains("$99/year. Mac and iPhone.") ||
                text.contains("Add sites once. They appear on Mac and iPhone."),
            "\(name) must describe premium website sync as one upgrade tied to saved sites."
        )
        try require(
            text.contains("Saved sites on Mac and iPhone.") &&
                !text.contains("App selections sync between Mac and iPhone."),
            "\(name) must state the paid cross-device value without implying app selections sync."
        )
        try require(
            text.contains("Text(\"Sites\")"),
            "\(name) must label saved domains in user language instead of website-list architecture."
        )
        try require(
            text.contains("Saved on Mac and iPhone."),
            "\(name) must reserve the Mac and iPhone saved claim for proof-ready state."
        )

        let commandSubtitle = try section(
            text,
            from: "private var websiteCommandSubtitle: String {",
            to: "private var displayedWebsiteCount: Int"
        )
        try require(
                commandSubtitle.contains("Add sites to block.") &&
                commandSubtitle.contains("Saved. Focus is off.") &&
                commandSubtitle.contains("Blocking during Focus.") &&
                !commandSubtitle.contains("Saved here. Sign in to share.") &&
                !commandSubtitle.contains("Saved here. Upgrade for Mac and iPhone.") &&
                !commandSubtitle.contains("Saved here. Upgrade") &&
                !commandSubtitle.contains("Saved here. Could not update") &&
                !commandSubtitle.contains("Saved here. iPhone did not update") &&
                !commandSubtitle.contains("Sign in once so Mac and iPhone use these sites.") &&
                !commandSubtitle.contains("Choose the saved sites to use on Mac and iPhone.") &&
                !commandSubtitle.contains("One website list"),
            "\(name) command subtitle must not fall back to architecture or vague failed-save copy."
        )

        let savedListSubtitle = try section(
            text,
            from: "private var savedWebsiteListSubtitle: String {",
            to: "// MARK: - Website List"
        )
        try require(
            savedListSubtitle.contains("return \"\""),
            "\(name) saved-list subtitle must stay quiet when the ready state is already clear."
        )
    }

    try require(
            websiteList.contains("Preview. Blocking works on iPhone or Mac.") &&
            websiteList.contains("Start Focus when ready.") &&
            websiteList.contains("if isIOSSimulatorBuild { return \"Start Focus\" }") &&
            websiteList.contains("if isIOSSimulatorBuild { return \"Start\" }") &&
            websiteList.contains("private var shouldShowWebsiteCountBadge: Bool") &&
            websiteList.contains("displayedWebsiteCount > 1") &&
            websiteList.contains("Preview only") &&
            !websiteList.contains("Test on iPhone") &&
            !websiteList.contains("Set up iPhone") &&
            !websiteList.contains("Use iPhone") &&
            !websiteList.contains("Saved here only") &&
            !websiteList.contains("Simulator only saves") &&
            !websiteList.contains("Use Mac app") &&
            !websiteList.contains("Preview. Use iPhone or Mac to block.") &&
            !websiteList.contains("Saved. Use iPhone or Mac to block."),
        "WebsiteListView must keep simulator-only website copy honest, simple, and Start Focus-led without QA test labels."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences] {
        try require(
            ledger.contains("Website Opal Calm Saved Blocking Truth") &&
                ledger.contains("VerifyWebsiteListPlainSyncCopyContract.swift") &&
                ledger.contains("https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f") &&
                ledger.contains("https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7") &&
                ledger.contains("https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509") &&
                ledger.contains("https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff"),
            "Design/status/Mobbin ledgers must record the one-site Websites first-scan pass."
        )
    }

    print("Website list plain sync copy verified: Mac and iPhone website screens lead with one shared list, one account step, and local app-selection limits.")
} catch {
    let message = "Website list plain sync copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
