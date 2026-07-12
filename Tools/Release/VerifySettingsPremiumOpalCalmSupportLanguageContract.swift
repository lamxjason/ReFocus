import Foundation

enum SettingsPremiumOpalCalmSupportLanguageError: Error, CustomStringConvertible {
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
let passTitle = "Settings Premium Opal Calm Support Language"
let ledgerHeader = "## 2026-06-26 Settings Premium Opal Calm Support Language"
let mobbinHeader = "## 2026-06-26: Settings Premium Opal Calm Support Language"
let opalCalmReferences = [
    "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
    "https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd",
    "https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79",
    "https://mobbin.com/screens/9d68f114-6a7d-4747-9ca4-5661a03fca2a"
]
let forbiddenDesignReferences = ["WhatsApp", "Waterllama", "Headspace", "Duolingo", "Todoist", "Brave", "Starlink", "Tailscale", "Phantom", "Proton", "Zoom", "SmartThings"]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsPremiumOpalCalmSupportLanguageError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsPremiumOpalCalmSupportLanguageError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func section(_ text: String, from heading: String) throws -> String {
    guard let start = text.range(of: heading) else {
        throw SettingsPremiumOpalCalmSupportLanguageError.violation("Missing section: \(heading)")
    }

    let remaining = start.upperBound..<text.endIndex
    let next = text.range(of: "\n## ", range: remaining)?.lowerBound ?? text.endIndex
    return String(text[start.lowerBound..<next])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for token in [
        #"Text("Blocking check")"#,
        #"runtimeProofAttemptActionLabel("Check again""#,
        #"Text("Help topic")"#,
        #"Text("Based on what needs attention: \(supportIssueCategoryDetail)")"#,
        #"Text("Device")"#,
        #""Current status:""#,
        #""- Devices: \(connectedDevicesReadinessStatus) - \(connectedDevicesReadinessDetail)""#,
        #""- Account updates: \(readinessSyncStatus) - \(readinessSyncDetail)""#,
        #""- Blocking: \(supportReportPlatformBlockingStatus)""#,
        #""Before we say it works everywhere:""#,
        #""Check blocking opens Focus only after account, saved sites, and device checks pass.""#,
        #""Setup checks: \(runtimeProofAttemptReadinessText)""#,
        #""Signed-device check: still needed""#,
        #""Next steps: \(supportReportRecoveryActions)""#,
        #""Account updates: \(syncCoordinator.syncStatus.rawValue)""#
    ] {
        try requireContains(settings, token, "Settings support/check language must be short and Opal/Calm-aligned.")
    }

    for token in [
        #"Text("Help & Support")"#,
        #"return "Sign in first. Help is here if you need it.""#,
        #"return "Keep this help here if blocking does not finish.""#,
        #"return "Private until you copy or share.""#,
        #"return "Help copied \(relativeStatusTime(premiumSetupHandoffCopiedAt)).""#,
        #""ReFocus Plan Help""#,
        #""Protection: \(premiumProtectionReadyCount)/\(premiumProtectionTotal)""#,
        #""Needs attention: \(premiumSetupProblemText ?? "none")""#,
        #""Signed-device check still needed for Screen Time, Safari, and Network Filter blocking.""#
    ] {
        try requireContains(paywall, token, "Premium support language must read like a calm help/account row.")
    }

    for (path, text) in [
        ("SettingsView.swift", settings),
        ("PremiumPaywallView.swift", paywall)
    ] {
        for forbidden in [
            "Setup help",
            "Details stay private",
            "Setup Handoff",
            "Protection setup",
            "Signed-device proof",
            "Source/build status",
            "Current app evidence",
            "Device registry:",
            "Realtime sync:",
            "Recovery actions:",
            "ENVIRONMENT SNAPSHOT",
            "SUPPORT CATEGORY",
            "LAST BLOCKING CHECK",
            "Run Again",
            "Live blocking check: still needed",
            "Readiness:"
        ] {
            try requireNotContains(text, forbidden, "\(path) must not regress to technical support/report wording.")
        }
    }

    let ledgers = [
        ("DEVELOPMENT_STATUS.md", developmentStatus, ledgerHeader),
        ("DESIGN_QA.md", designQA, ledgerHeader),
        ("PHYSICAL_DEVICE_QA.md", physicalQA, ledgerHeader),
        ("MOBBIN_REFERENCES.md", mobbinReferences, mobbinHeader)
    ]

    for (path, text, heading) in ledgers {
        let current = try section(text, from: heading)
        try requireContains(current, passTitle, "\(path) must record this Opal/Calm support-language pass.")
        try requireContains(current, "VerifySettingsPremiumOpalCalmSupportLanguageContract.swift", "\(path) must record this guard.")
        try requireContains(current, "Opal", "\(path) current section must cite Opal.")
        try requireContains(current, "Calm", "\(path) current section must cite Calm.")
        try requireContains(current, "Help & Support", "\(path) current section must include the Premium visible wording.")
        try requireContains(current, "Blocking check", "\(path) current section must include the Settings visible wording.")
        try requireContains(current, "Check again", "\(path) current section must include the Settings action wording.")
        for reference in opalCalmReferences {
            try requireContains(current, reference, "\(path) current section must cite the fresh Opal/Calm Mobbin references.")
        }
        for forbidden in forbiddenDesignReferences {
            try requireNotContains(current, forbidden, "\(path) current section must stay limited to Opal/Calm design references.")
        }
    }

    try requireContains(physicalQA, "does **not** prove StoreKit sandbox purchase", "Physical QA must keep source copy proof separate from real purchase/blocking/sync proof.")

    print("Settings/Premium Opal/Calm support language verified: active Settings and Premium surfaces use short help/account wording, ban stale diagnostic labels, and current ledgers cite only Opal and Calm.")
} catch {
    let message = "Settings/Premium Opal/Calm support language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
