import Foundation

enum PremiumOpalCalmBillingSummaryLanguageContractError: Error, CustomStringConvertible {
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
let currentPass = "Premium Opal Calm Billing Summary Language"
let policy = "Current design reference rule: new wording and design-language passes use Opal and Calm only. Older entries are historical audit notes, not active design direction."
let forbiddenCurrentReferences = ["WhatsApp", "Waterllama", "Headspace", "Duolingo", "Todoist", "Brave", "Starlink", "Ahead", "Withings", "Maze", "Origin"]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumOpalCalmBillingSummaryLanguageContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumOpalCalmBillingSummaryLanguageContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func section(_ text: String, from start: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw PremiumOpalCalmBillingSummaryLanguageContractError.missingContract("Missing section: \(start)")
    }
    let remainingRange = startRange.upperBound..<text.endIndex
    let endRange = text.range(of: "\n## ", range: remainingRange)
    let endIndex = endRange?.lowerBound ?? text.endIndex
    return String(text[startRange.lowerBound..<endIndex])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let billingPanel = try section(settings, from: "private var premiumSubscriptionControlPanel: some View")

    try requireContains(settings, "ReFocus Billing Summary", "Billing support payload should use summary language.")
    try requireContains(billingPanel, "Billed by Apple. Saved sites stay in ReFocus.", "Billing helper copy should be plain and account-like.")
    try requireContains(billingPanel, "Text(\"Billing summary\")", "Billing disclosure should title the support payload as a summary.")
    try requireContains(billingPanel, "Text(\"Only if support asks\")", "Billing support helper should stay short.")
    try requireContains(billingPanel, "premiumSubscriptionActionLabel(\"Copy summary\"", "Billing copy action should use summary language.")
    try requireContains(billingPanel, ".accessibilityLabel(\"Copy billing summary\")", "Billing copy accessibility should match the visible summary language.")
    try requireContains(billingPanel, "premiumSubscriptionActionLabel(\"Share summary\"", "Billing share action should use summary language.")
    try requireContains(billingPanel, ".accessibilityLabel(\"Share billing summary\")", "Billing share accessibility should match the visible summary language.")
    try requireContains(billingPanel, "Text(premiumManager.isPremium ? \"Active\" : \"Free plan\")", "Collapsed billing row should use account language instead of restore jargon.")

    try requireNotContains(settings, "ReFocus Billing Access Report", "Billing payload should not regress to access-report title.")

    let bannedPanelTokens = [
        "\"ACCESS REPORT\"",
        "Support report",
        "Copy access report",
        "Share access report",
        "Copy billing access report",
        "Share billing access report",
        "Purchase and restore",
        "Account and billing"
    ]
    for token in bannedPanelTokens {
        try requireNotContains(billingPanel, token, "Premium billing UI should not regress to access-report wording.")
    }

    let ledgers = [
        ("DEVELOPMENT_STATUS.md", developmentStatus, "## 2026-06-26 \(currentPass)"),
        ("DESIGN_QA.md", designQA, "## 2026-06-26 \(currentPass)"),
        ("MOBBIN_REFERENCES.md", mobbinReferences, "## 2026-06-26: \(currentPass)"),
        ("PHYSICAL_DEVICE_QA.md", physicalQA, "## 2026-06-26 \(currentPass)")
    ]

    for (path, text, header) in ledgers {
        try requireContains(text, policy, "\(path) must keep the Opal/Calm-only policy visible.")
        let current = try section(text, from: header)
        try requireContains(current, "VerifyPremiumOpalCalmBillingSummaryLanguageContract.swift", "\(path) must record this guard.")
        try requireContains(current, "Opal", "\(path) current section must cite Opal.")
        try requireContains(current, "Calm", "\(path) current section must cite Calm.")
        try requireContains(current, "Billing Summary", "\(path) current section must record the billing summary language.")
        try requireContains(current, "https://mobbin.com/screens/0bdcfae4-a70b-4fc3-9a05-a07858d2232d", "\(path) must cite the Opal account/subscription reference.")
        try requireContains(current, "https://mobbin.com/screens/ec638378-159b-4234-8e0c-e6e1db7fe5f9", "\(path) must cite the inspected Opal subscription status row.")
        try requireContains(current, "https://mobbin.com/screens/5097c3fe-ae25-40af-bd42-c5bba3d92215", "\(path) must cite the inspected Opal free-plan subscription row.")
        try requireContains(current, "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509", "\(path) must cite the inspected Calm settings subscription row.")
        try requireContains(current, "https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79", "\(path) must cite the inspected Calm manage-account row.")
        try requireContains(current, "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff", "\(path) must cite the Calm account/subscription reference.")
        for forbidden in forbiddenCurrentReferences {
            try requireNotContains(current, forbidden, "\(path) current section must not cite non-Opal/Calm references.")
        }
    }

    print("Premium Opal/Calm billing summary language verified: paid account controls use calm plan/account wording and current ledgers cite only Opal and Calm.")
} catch {
    let message = "Premium Opal/Calm billing summary language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
