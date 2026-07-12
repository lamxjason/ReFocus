import Foundation

enum MacSetupPlainLanguageContractError: Error, CustomStringConvertible {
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
        throw MacSetupPlainLanguageContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacSetupPlainLanguageContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), message)
}

let liveFiles = [
    "ReFocus/App/ContentView.swift",
    "ReFocus/Features/Websites/WebsiteListView.swift",
    "ReFocus/Platform/macOS/MacWebsitesView.swift",
    "ReFocus/Core/Managers/ScheduleManager.swift",
    "ReFocus/Features/Timer/ScheduleListView.swift",
    "ReFocus/Features/Settings/SettingsView.swift",
    "ReFocus/Features/Premium/PremiumPaywallView.swift"
]

let bannedVisiblePhrases = [
    "Turn on Mac website blocking",
    "Turn on the Mac website blocker",
    "Turn on the Mac website filter",
    "Turn on filter",
    "Mac website blocking",
    "Mac website blocker",
    "This Mac",
    "Turn on this Mac",
    "Set up this Mac"
]

for path in liveFiles {
    let text = try source(path)
    for phrase in bannedVisiblePhrases {
        try requireNotContains(
            text,
            phrase,
            "\(path) must keep visible Mac setup language plain and device-specific, not technical: \(phrase)"
        )
    }
}

let contentView = try source("ReFocus/App/ContentView.swift")
let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
let scheduleList = try source("ReFocus/Features/Timer/ScheduleListView.swift")
let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let premium = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(contentView, "title: \"Mac\"", "Onboarding Mac website setup row must be named Mac.")
try requireContains(contentView, "Turn on Mac for saved sites.", "Onboarding must use plain Mac setup copy.")
try requireContains(websites, "Saved. Turn on Mac to block.", "Shared Websites saved-row help must name Mac.")
try requireContains(macWebsites, "Saved. Turn on Mac to block.", "Native Mac Websites saved-row help must name Mac.")
try requireContains(scheduleManager, "return \"Turn on Mac\"", "Automatic schedule refusal title must name Mac.")
try requireContains(scheduleManager, "Turn on Mac to block saved sites here.", "Automatic schedule refusal detail must use the current Mac action copy.")
try requireContains(scheduleList, "title: \"Mac\"", "Schedule readiness item must be named Mac.")
try requireContains(scheduleList, "Turn on Mac to block saved sites.", "Schedule readiness detail must name Mac.")
try requireContains(settings, "title: \"Mac\"", "Settings Mac setup rows must be named Mac.")
try requireContains(settings, "return \"Turn on Mac to block sites.\"", "Settings setup detail must avoid filter jargon.")
try requireContains(settings, "return \"Turn on Mac.\"", "Settings first setup recommendation must be plain.")
try requireContains(settings, "return \"Turn on Mac\"", "Settings premium primary action must name Mac.")
try requireContains(premium, "return \"Turn on Mac to block sites.\"", "Premium setup detail must name Mac.")
try requireContains(premium, "return \"Turn on Mac. Start Focus.\"", "Premium setup summary must name Mac.")
try requireContains(premium, "return \"Turn on Mac to block sites.\"", "Premium Mac setup detail must stay plain.")

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    try requireContains(
        ledger,
        "Mac Setup Plain Language",
        "All ledgers must record the Mac setup plain-language pass."
    )
}

try requireContains(
    mobbinReferences,
    "https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d",
    "Mobbin references must cite the Opal settings/setup screen used for this pass."
)
try requireContains(
    mobbinReferences,
    "https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b",
    "Mobbin references must cite the Calm settings-row screen used for this pass."
)

print("Mac setup plain language verified: visible Mac setup copy uses Mac and Turn on Mac instead of filter/blocking jargon.")
