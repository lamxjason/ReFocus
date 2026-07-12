import Foundation

enum MacOpalCalmPlainSetupContractError: Error, CustomStringConvertible {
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
let focusScreenshot = "scratch/qa/blocking-readiness-opal-calm-20260626/macos-focus-safari-off.png"
let websitesScreenshot = "scratch/qa/blocking-readiness-opal-calm-20260626/macos-websites.png"
let iphoneScreenshot = "scratch/qa/blocking-readiness-opal-calm-20260626/iphone17-websites-sync-recovery.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacOpalCalmPlainSetupContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

@discardableResult
func requireFile(_ path: String) throws -> UInt64 {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacOpalCalmPlainSetupContractError.missingFile(path)
    }

    let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
    return (attributes[.size] as? NSNumber)?.uint64Value ?? 0
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacOpalCalmPlainSetupContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nForbidden: \(token)")
}

let contentView = try source("ReFocus/App/ContentView.swift")
let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(contentView, #"private let stepTitles = ["Sites", "Mac and iPhone", "Apps", "Start"]"#, "Mac setup sidebar must use short Opal/Calm-style step labels.")
try requireContains(contentView, #"title: "Sites""#, "Mac setup sidebar must use a short Sites row label.")
try requireContains(contentView, #"setupSidebarItem("#, "Mac setup sidebar must keep navigation rows plain.")
try requireContains(contentView, #"subtitle: premiumManager.isPremium ? "Saved sites on Mac and iPhone." : "$99/year. Add sites once.""#, "Mac sync setup must name the customer outcome.")
try requireContains(contentView, #"Text("Apps stay on Mac.")"#, "Mac sync setup must keep app-scoping copy short.")
try requireNotContains(contentView, #"This Mac"#, "Mac onboarding must not use confusing device-label copy.")
try requireContains(macFocus, #"return macBlockingNeedsSignedBuild ? "Set up Mac" : "Turn on Mac""#, "Mac Focus hero must lead signed-build setup with the user action.")
try requireContains(macFocus, #"title: macBlockingNeedsSignedBuild ? "Set up Mac" : "Turn on Mac""#, "Mac Focus attention row must match the hero setup action.")
try requireContains(macFocus, #"if macWebsiteBlockingNeedsSetupForActiveSites { return "Sites selected." }"#, "Mac Focus status must say sites are selected.")
try requireContains(macFocus, #"Chrome still opens."#, "Mac Focus status must say what still happens in the browser.")
try requireContains(macFocus, #"actionTitle: macBlockingNeedsSignedBuild ? "Set up Mac""#, "Mac Focus primary action must be one short setup action.")
try requireContains(macFocus, #".frame(width: 76, height: 44, alignment: .leading)"#, "Mac Focus icon stack must reserve enough width for target icons.")
try requireContains(macFocus, #"showsExtraCount: false"#, "Mac Focus block-list preview must keep count text out of the icon stack.")
try requireContains(macWebsites, #"return "Set up Mac""#, "Mac Sites setup state must use the same action-first language.")
try requireContains(macWebsites, #"return "Chrome still opens.""#, "Mac Sites setup detail must say what still happens in the browser.")
try requireContains(macWebsites, #"return "Set up Mac""#, "Mac Sites setup action must be short and direct.")
try requireContains(macWebsites, #"return "Turn on Mac""#, "Mac Sites saved-row state must lead with the local setup action.")
try requireContains(macWebsites, #"return "Sign in to use saved sites on iPhone.""#, "Mac Sites sign-in copy must avoid abstract list language.")

for forbidden in [
    "return \"Open setup\"",
    "Mac not blocking",
    "Turn on Mac blocking before testing a saved site.",
    "return \"Chrome can still open saved sites.\"",
    "Sign in to use this list on iPhone.",
    "Use this list",
    "Sign in for Mac and iPhone",
    "Apps on each device",
    "Choose per device"
] {
    try requireNotContains(macFocus, forbidden, "Mac Focus must not regress to older setup language.")
    try requireNotContains(macWebsites, forbidden, "Mac Sites must not regress to older setup language.")
}

for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
    try requireContains(ledger, "Mac Opal Calm Plain Setup", "Ledgers must record Mac plain-setup pass.")
    try requireContains(ledger, "Blocking Readiness Opal Calm Setup Truth", "Ledgers must record the corrected setup-truth pass.")
    try requireContains(ledger, "VerifyMacOpalCalmPlainSetupContract.swift", "Ledgers must name the focused verifier.")
    try requireContains(ledger, "Turn on Mac", "Ledgers must record the corrected Mac setup wording.")
    try requireContains(ledger, "Chrome still opens.", "Ledgers must record the browser-state copy.")
    try requireContains(ledger, "Apps stay", "Ledgers must record the simplified setup page copy.")
    try requireContains(ledger, "https://mobbin.com/screens/6901a9f3-92a4-45bf-9388-baa9d403e373", "Ledgers must cite Opal blocking setup reference.")
    try requireContains(ledger, "https://mobbin.com/screens/8001d3fd-d197-473b-a062-648fbf47aed8", "Ledgers must cite Opal setup-state reference.")
    try requireContains(ledger, "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509", "Ledgers must cite Calm Settings reference.")
    try requireContains(ledger, "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff", "Ledgers must cite Calm Account reference.")
    try requireContains(ledger, focusScreenshot, "Ledgers must cite the Mac Focus screenshot proof.")
    try requireContains(ledger, websitesScreenshot, "Ledgers must cite the Mac Sites screenshot proof.")
    try requireContains(ledger, iphoneScreenshot, "Ledgers must cite the iPhone saved-sites screenshot proof.")
}

let focusScreenshotSize = try requireFile(focusScreenshot)
let websitesScreenshotSize = try requireFile(websitesScreenshot)
let iphoneScreenshotSize = try requireFile(iphoneScreenshot)
try require(focusScreenshotSize > 250_000, "Mac Focus screenshot proof must be a full desktop capture. Size: \(focusScreenshotSize)")
try require(websitesScreenshotSize > 50_000, "Mac Sites screenshot proof must not be empty. Size: \(websitesScreenshotSize)")
try require(iphoneScreenshotSize > 250_000, "iPhone saved-sites screenshot proof must be a full simulator capture. Size: \(iphoneScreenshotSize)")

print("Mac Opal/Calm plain setup verified: Focus and Sites use action-first setup truth with current screenshot and Mobbin evidence.")
