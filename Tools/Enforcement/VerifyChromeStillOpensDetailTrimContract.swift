import Foundation

enum ChromeStillOpensDetailTrimContractError: Error, CustomStringConvertible {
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
        throw ChromeStillOpensDetailTrimContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ChromeStillOpensDetailTrimContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

do {
    let appFiles = [
        "ReFocus/Features/Websites/WebsiteListView.swift",
        "ReFocus/Platform/macOS/MacWebsitesView.swift",
        "ReFocus/Features/Settings/SettingsView.swift",
        "ReFocus/Features/Premium/PremiumPaywallView.swift",
        "ReFocus/Platform/macOS/MacFocusView.swift",
        "ReFocus/Core/Managers/ScheduleManager.swift",
        "ReFocus/Core/Managers/TimerSyncManager.swift"
    ]

    let appSources = try appFiles.map { try source($0) }.joined(separator: "\n")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        appSources,
        "Chrome will still open it.",
        "Saved-site browser copy must name the observed customer outcome."
    )
    try requireContains(
        appSources,
        "Chrome still opens.",
        "Signed-build setup details must use the short visible customer outcome."
    )
    try requireContains(
        appSources,
        "Status: Chrome still opens.",
        "Copied Mac setup reports must lead with the same plain browser outcome."
    )
    try requireNotContains(
        appSources,
        "Chrome is not blocked yet.",
        "Buyer-facing source must not drift back to softer not-blocked-yet copy."
    )
    try requireNotContains(
        appSources,
        "Chrome not blocked yet",
        "Buyer-facing source must not mix title-style copy into detail text."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Chrome Still Opens Detail Trim",
            "QA ledgers must record the Mobbin-backed wording trim."
        )
        try requireContains(
            ledger,
            "Chrome still opens.",
            "QA ledgers must record the actual visible wording."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a",
        "Mobbin ledger must cite the inspected WhatsApp linked-devices row reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390",
        "Mobbin ledger must cite the inspected Opal permission setup reference."
    )

    print("Chrome still-opens detail trim verified: saved-site setup states use the concrete browser outcome and keep technical signing detail behind setup/report actions.")
} catch {
    let message = "Chrome still-opens detail trim verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
