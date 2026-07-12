import Foundation

enum PlainSetupCopyNoRelianceContractError: Error, CustomStringConvertible {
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
        throw PlainSetupCopyNoRelianceContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PlainSetupCopyNoRelianceContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

let visibleProductFiles = [
    "ReFocus/App/ContentView.swift",
    "ReFocus/Features/Premium/PremiumPaywallView.swift",
    "ReFocus/Features/Settings/SettingsView.swift",
    "ReFocus/Features/Timer/FocusSessionView.swift",
    "ReFocus/Features/Timer/ScheduleListView.swift",
    "ReFocus/Features/Websites/WebsiteListView.swift",
    "ReFocus/Platform/macOS/MacFocusView.swift",
    "ReFocus/Platform/macOS/MacWebsitesView.swift"
]

do {
    let sources = try visibleProductFiles.map { path in
        (path, try source(path))
    }
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    for (path, text) in sources {
        try requireNotContains(
            text,
            "before relying",
            "\(path) must not put reliability/legalistic setup copy in buyer-facing flows."
        )
        try requireNotContains(
            text,
            "relying on",
            "\(path) must use plain setup/action language instead of relying-on copy."
        )
    }

    try requireContains(
        paywall,
        "Saved sites work on Mac and iPhone. Apps stay on each device.",
        "Premium hidden help must explain the paid value and per-device app setup in one plain sentence."
    )
    try requireContains(
        paywall,
        "Text(\"Help & Support\")",
        "Premium setup copy/share affordance must be clearly secondary help, not a support report in the main model."
    )
    try requireContains(
        paywall,
        "return \"Turn on Mac to block sites.\"",
        "Premium Mac setup summary must explain the local outcome without relying-on phrasing."
    )
    try requireContains(
        paywall,
        "return \"Help copied \\(relativeStatusTime(premiumSetupHandoffCopiedAt)).\"",
        "Premium setup copy confirmation must call it help, not a report."
    )
    try requireContains(
        settings,
        "Run a one-minute Focus on each device.",
        "Settings diagnostics entry must keep the runtime proof boundary in plain language."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(
            ledger,
            "Plain Setup Copy No Reliance",
            "All ledgers must record the plain setup copy pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/8215792c-f484-4a89-b5fe-b8d3fdabdd71",
        "Mobbin references must cite the Opal purchase-success setup reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c",
        "Mobbin references must cite the Calm subscription/settings state reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e43bb560-bf44-4567-a495-9861e59c635b",
        "Mobbin references must cite the Opal permission setup reference."
    )

    print("Plain setup copy verified: main Premium, Settings, Focus, Websites, and Mac setup surfaces avoid relying-on/report language and keep one plain next action.")
} catch {
    let message = "Plain setup copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
