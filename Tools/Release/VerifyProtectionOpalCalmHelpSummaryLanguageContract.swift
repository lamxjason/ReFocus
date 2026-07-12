import Foundation

enum ProtectionOpalCalmHelpSummaryLanguageError: Error, CustomStringConvertible {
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
let sectionTitle = "Protection Opal Calm Help Summary Language"
let mobbinHeader = "## 2026-06-26: Protection Opal Calm Help Summary Language"
let ledgerHeader = "## 2026-06-26 Protection Opal Calm Help Summary Language"
let opalCalmReferences = [
    "https://mobbin.com/screens/7836b32b-ea78-47b8-a249-76b75a6598b8",
    "https://mobbin.com/screens/f30dfd90-45e7-490a-87ae-099f9a256973",
    "https://mobbin.com/screens/25c2a0ce-0847-4cb3-976c-b3c0a3b367b4",
    "https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b"
]
let forbiddenDesignReferences = ["WhatsApp", "Waterllama", "Headspace", "Duolingo", "Todoist", "Brave", "Starlink", "Tailscale", "Phantom", "Proton", "Zoom", "SmartThings"]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ProtectionOpalCalmHelpSummaryLanguageError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionOpalCalmHelpSummaryLanguageError.violation(message)
    }
}

func section(_ text: String, from heading: String) throws -> String {
    guard let start = text.range(of: heading) else {
        throw ProtectionOpalCalmHelpSummaryLanguageError.violation("Missing section: \(heading)")
    }

    let remaining = start.upperBound..<text.endIndex
    let next = text.range(of: "\n## ", range: remaining)?.lowerBound ?? text.endIndex
    return String(text[start.lowerBound..<next])
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    let requiredSettingsTokens = [
        "Copy steps",
        "Share steps",
        "Copy summary",
        "Share summary",
        "Support",
        "Share a blocking summary. Local app choices stay private.",
        "Privacy",
        "Copy ID",
        "Include device IDs",
        "Based on what needs attention",
        "ReFocus Blocking Steps",
        "Mac and iPhone check: still needed",
        "Tap Check blocking, or start a focus session"
    ]

    for token in requiredSettingsTokens {
        try requireContains(settings, token, "Settings Protection support must use Opal/Calm help-summary language.")
    }

    let bannedSettingsTokens = [
        "Copy Test Checklist",
        "Share Test Checklist",
        "Copy Check",
        "Attempt can be copied",
        "Attempt copied",
        "Help summary",
        "Copy Report",
        "Share Report",
        "PRIVACY BOUNDARY",
        "Copy Support ID",
        "Include device identifiers",
        "Full device identifiers",
        "The report is redacted by default",
        "Contact Support",
        "ReFocus Blocking Test Checklist",
        "Physical blocking check: still needed on signed devices",
        "Auto-selected from diagnostics"
    ]

    for token in bannedSettingsTokens {
        try requireNotContains(settings, token, "Settings Protection support must not regress to report/checklist/diagnostics language.")
    }

    let ledgers = [
        ("DEVELOPMENT_STATUS.md", developmentStatus, ledgerHeader),
        ("DESIGN_QA.md", designQA, ledgerHeader),
        ("PHYSICAL_DEVICE_QA.md", physicalQA, ledgerHeader),
        ("MOBBIN_REFERENCES.md", mobbinReferences, mobbinHeader)
    ]

    for (path, text, header) in ledgers {
        let current = try section(text, from: header)
        try requireContains(current, sectionTitle, "\(path) must record the current help-summary pass.")
        try requireContains(current, "VerifyProtectionOpalCalmHelpSummaryLanguageContract.swift", "\(path) must record this guard.")
        try requireContains(current, "Opal", "\(path) current section must cite Opal.")
        try requireContains(current, "Calm", "\(path) current section must cite Calm.")
        for reference in opalCalmReferences {
            try requireContains(current, reference, "\(path) current section must cite the fresh Opal/Calm Mobbin reference.")
        }
        for forbidden in forbiddenDesignReferences {
            try requireNotContains(current, forbidden, "\(path) current section must stay limited to Opal/Calm design references.")
        }
    }

    print("Protection Opal/Calm help-summary language verified: Settings uses steps/summary/support/check wording, current ledgers cite only Opal and Calm, and stale report/checklist labels are banned from active source.")
} catch {
    let message = "Protection Opal/Calm help-summary language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
