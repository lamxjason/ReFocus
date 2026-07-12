import Foundation

enum OnboardingPaidStepSparsePlanContractError: Error, CustomStringConvertible {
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
        throw OnboardingPaidStepSparsePlanContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingPaidStepSparsePlanContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw OnboardingPaidStepSparsePlanContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw OnboardingPaidStepSparsePlanContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

let contentView = try source("ReFocus/App/ContentView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

let iosOnboarding = try section(
    contentView,
    from: "struct OnboardingFlowView: View",
    to: "struct MacContentView: View"
)
let macOnboarding = try section(
    contentView,
    from: "struct MacOnboardingView: View",
    to: "private extension View"
)
let iosSyncStep = try section(
    iosOnboarding,
    from: "// MARK: - Sync Step",
    to: "private func setupRow("
)
let macSyncStep = try section(
    macOnboarding,
    from: "private var syncStep: some View",
    to: "private var macOnboardingWebsitePresetPacksSection: some View"
)

for (name, syncStep, localAppBoundary) in [
    ("iOS", iosSyncStep, "Text(\"Apps stay on each device.\")"),
    ("macOS", macSyncStep, "Text(\"Apps stay on Mac.\")")
] {
    try requireContains(syncStep, "eyebrow: \"Yearly plan\"", "\(name) onboarding paid step must still frame the purchase as a yearly plan.")
    try requireContains(syncStep, "title: premiumManager.isPremium ? \"Sign in once\" : \"Saved sites\"", "\(name) onboarding paid step must lead with the saved object, not repeat the device pair.")
    try requireContains(syncStep, "subtitle: premiumManager.isPremium ? \"Saved sites on Mac and iPhone.\" : \"$99/year. Add sites once.\"", "\(name) onboarding paid step must keep the price/value line short.")
    try requireContains(syncStep, "Text(\"Annual\")", "\(name) onboarding paid card must preserve the plan row.")
    try requireContains(syncStep, "Text(premiumManager.isPremium ? \"Use one account.\" : \"$99/year. Sites on Mac and iPhone.\")", "\(name) onboarding paid card must carry the Mac/iPhone promise once.")
    try requireContains(syncStep, localAppBoundary, "\(name) onboarding paid step must keep app selections local.")
    try requireContains(syncStep, "See yearly plan", "\(name) onboarding paid step must use the yearly-plan action.")

    let rejected = [
        "title: \"Mac and iPhone\"",
        "subtitle: \"Saved sites on Mac and iPhone.\"",
        "Text(premiumManager.isPremium ? \"Sign in once.\" : \"$99/year. Mac and iPhone.\")",
        "$99/year for Mac and iPhone.",
        "Sign in once on Mac and iPhone."
    ]

    for token in rejected {
        try requireNotContains(syncStep, token, "\(name) onboarding paid step must not return to repeated device/setup copy.")
    }
}

let opalURL = "https://mobbin.com/screens/ed54bc76-1c39-44cb-8e42-76c2ae9c64fe"
let calmURL = "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c"

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    try requireContains(ledger, "Onboarding Paid Step Sparse Plan", "Ledgers must record this sparse onboarding paid-step pass.")
    try requireContains(ledger, opalURL, "Ledgers must cite the Opal Mobbin reference used for this pass.")
    try requireContains(ledger, calmURL, "Ledgers must cite the Calm Mobbin reference used for this pass.")
    try requireContains(ledger, "VerifyOnboardingPaidStepSparsePlanContract.swift", "Ledgers must record the verifier for this pass.")
}

try requireContains(physicalQA, "does **not** prove StoreKit sandbox purchase", "Physical QA must keep this design/copy pass separate from purchase proof.")
try requireContains(physicalQA, "signed physical iPhone Screen Time/Safari blocking", "Physical QA must keep this design/copy pass separate from iPhone blocking proof.")
try requireContains(physicalQA, "live Mac/iPhone runtime sync", "Physical QA must keep this design/copy pass separate from live sync proof.")

print("Onboarding paid step sparse plan verified: iOS and macOS paid onboarding now use one saved-sites page, one yearly price line, one Mac/iPhone plan detail, and no repeated device row.")
