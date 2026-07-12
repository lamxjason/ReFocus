import Foundation

enum PremiumNoOneSiteSetupCopyContractError: Error, CustomStringConvertible {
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
let paywallScreenshot = "scratch/qa/premium-no-one-site-20260626/iphone17-paywall-after.png"
let syncScreenshot = "scratch/qa/premium-no-one-site-20260626/iphone17-sync-signin-recovery-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumNoOneSiteSetupCopyContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

@discardableResult
func requireFile(_ path: String) throws -> UInt64 {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumNoOneSiteSetupCopyContractError.missingFile(path)
    }

    let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
    return (attributes[.size] as? NSNumber)?.uint64Value ?? 0
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumNoOneSiteSetupCopyContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nForbidden: \(token)")
}

let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
let stats = try source("ReFocus/Features/Stats/StatsView.swift")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(paywall, "\"Add sites once.\"", "Premium setup must use plural saved-site value copy.")
try requireContains(paywall, "\"Sites saved.\"", "Premium setup must keep paid setup rows count-free after sites exist.")
try requireContains(syncSignIn, "return \"Add sites after setup.\"", "Sync setup recovery must avoid a one-site next step.")
try requireContains(stats, "title: \"Add sites\"", "Activity next action must not make the cross-device website value sound tiny.")
try requireContains(stats, "detail: \"Saved sites can work on Mac and iPhone.\"", "Activity website setup detail must describe capability, not one domain.")
try requireContains(stats, "detail: \"Choose what to block.\"", "Activity empty setup detail must avoid one-site framing.")
try requireContains(stats, "detail: \"Add sites or apps to the next Focus.\"", "Activity hollow-session setup detail must avoid one-target framing.")

for forbidden in [
    "Add one site for Mac and iPhone.",
    "Add one website",
    "Add a site next.",
    "Choose one site or app.",
    "Add one app or website to the next Focus.",
    "Saved websites are the part Mac and iPhone can share.",
    #"site\(websiteSyncManager.blockedWebsites.count == 1 ? "" : "s") saved for Mac and iPhone."#,
    "who would pay to block 1 site"
] {
    try requireNotContains(paywall, forbidden, "Premium paywall source must not use one-site value copy.")
    try requireNotContains(syncSignIn, forbidden, "Sync sign-in source must not use one-site value copy.")
    try requireNotContains(stats, forbidden, "Activity source must not use one-site value copy.")
}

for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
    try requireContains(ledger, "Premium No One Site Setup Copy", "Ledgers must record this Opal/Calm paid setup copy pass.")
    try requireContains(ledger, "VerifyPremiumNoOneSiteSetupCopyContract.swift", "Ledgers must name the focused verifier.")
    try requireContains(ledger, "Add sites once.", "Ledgers must record the paid setup replacement copy.")
    try requireContains(ledger, "Add sites after setup.", "Ledgers must record the sync setup replacement copy.")
    try requireContains(ledger, "Saved sites can work on Mac and iPhone.", "Ledgers must record the Activity replacement copy.")
    try requireContains(ledger, "https://mobbin.com/screens/e31b694f-e53b-4a35-b0e0-0a12cecaa8ac", "Ledgers must cite Opal setup reference.")
    try requireContains(ledger, "https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf", "Ledgers must cite Opal setup reference.")
    try requireContains(ledger, "https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a", "Ledgers must cite Calm Premium reference.")
    try requireContains(ledger, "https://mobbin.com/screens/1ee16947-c00a-4a9f-864d-43432ecd2350", "Ledgers must cite Calm history reference.")
    try requireContains(ledger, paywallScreenshot, "Ledgers must cite the paywall screenshot proof.")
    try requireContains(ledger, syncScreenshot, "Ledgers must cite the sync setup screenshot proof.")
}

let paywallScreenshotSize = try requireFile(paywallScreenshot)
let syncScreenshotSize = try requireFile(syncScreenshot)
try require(
    paywallScreenshotSize > 700_000,
    "Paywall screenshot proof must be the modal paywall, not the compact Blocks tab fallback. Size: \(paywallScreenshotSize)"
)
try require(syncScreenshotSize > 100_000, "Sync setup screenshot proof must not be empty. Size: \(syncScreenshotSize)")

print("Premium no-one-site setup copy verified: paid setup, sync recovery, and Activity website setup use plural saved-site value language with Opal/Calm references and screenshot proof.")
