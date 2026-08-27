import Foundation

enum WebsiteStartFocusRequiresLocalBlockerContractError: Error, CustomStringConvertible {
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
        throw WebsiteStartFocusRequiresLocalBlockerContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteStartFocusRequiresLocalBlockerContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), message)
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw WebsiteStartFocusRequiresLocalBlockerContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start.upperBound..<text.endIndex) else {
        throw WebsiteStartFocusRequiresLocalBlockerContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

func verifyLiveSites(_ text: String, name: String, headerEnd: String) throws {
    let header = try section(text, from: "private var websiteCommandHeader: some View", to: headerEnd)
    try requireContains(header, "WebsiteInteriorHonestyPlanner.title", "\(name) header must use the honesty planner.")
    try requireNotContains(header, "websiteProtectionStateBadge", "\(name) header must not remount leftover status badges.")
    try requireNotContains(header, "shouldShowWebsiteLinkedDevicesCompactLine", "\(name) header must not show linked-device chips before the add field.")
    try requireNotContains(text, "websiteProtectionStateBadge", "\(name) must not remount leftover saved/blocking badges.")
    try requireContains(text, "WebsiteInteriorHonestyPlanner", "\(name) must keep saved-is-not-blocked on the honesty planner.")
}

func run() throws {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let planner = try source("ReFocus/Core/Models/WebsiteInteriorHonestyPlanner.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try verifyLiveSites(
        sharedWebsites,
        name: "iOS Sites",
        headerEnd: "private var shouldShowWebsitePolicyConflictResolutionCard: Bool"
    )
    try verifyLiveSites(
        macWebsites,
        name: "Mac Sites",
        headerEnd: "private var macWebsiteTrySiteMayOpen: Bool"
    )

    try requireContains(planner, "if sessionReceiptActive { return .blockedNow }", "Blocked-now must require a session receipt.")
    try requireContains(focus, "FocusIdleView(", "Start Focus must stay on the live idle instrument.")

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Website Start Focus Requires Local Blocker",
            "Ledgers must record the saved-site Start Focus readiness guard."
        )
        try requireContains(
            ledger,
            "Website Focus-Off Status Separation",
            "Ledgers must record the saved-site Focus-off status separation."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918",
        "Mobbin references must cite the Opal setup blocker reference used for this guard."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin references must cite the WhatsApp linked-device reference used for this guard."
    )

    print("Website Start Focus local blocker guard verified: leftover status badges stay gone; Start lives on Focus.")
}

do {
    try run()
} catch {
    let message = "Website Start Focus local blocker guard verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
