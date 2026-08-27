import Foundation

enum ContractError: Error, CustomStringConvertible {
    case failed(String)

    var description: String {
        switch self {
        case .failed(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func read(_ path: String) throws -> String {
    try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    if !condition() {
        throw ContractError.failed(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nForbidden: \(token)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ContractError.failed("Could not find section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw ContractError.failed("Could not find section end: \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

let settings = try read("ReFocus/Features/Settings/SettingsView.swift")
let contentView = try read("ReFocus/App/ContentView.swift")
let syncSignIn = try read("ReFocus/Features/Premium/SyncSignInView.swift")
let designQA = try read("DESIGN_QA.md")
let developmentStatus = try read("DEVELOPMENT_STATUS.md")
let mobbinReferences = try read("MOBBIN_REFERENCES.md")
let physicalQA = try read("PHYSICAL_DEVICE_QA.md")

let mismatchPreview = try section(
    settings,
    from: "private var connectedDevicesFirstViewportAccessibilityLabel: String",
    to: "private var connectedDevicesLinkedRows: some View"
)
let mismatchLabels = try section(
    settings,
    from: "private var connectedDevicesSavedSiteCountText: String",
    to: "private func connectedDeviceRowMark"
)
let connectedDevicesCopy = try section(
    settings,
    from: "private var connectedDevicesEyebrowText: String",
    to: "private var shouldShowConnectedDevicesRoutePanel"
)

try requireContains(connectedDevicesCopy, #""Mac and iPhone""#, "Connected Devices eyebrow should name the device pair plainly.")
try requireContains(connectedDevicesCopy, #"private var connectedDevicesKeepCurrentListTitle: String"#, "Connected Devices must keep a dedicated mismatch title.")
try requireContains(connectedDevicesCopy, #"Save sites"#, "Mismatch title should name the save action.")
try requireContains(connectedDevicesCopy, #"Save again."#, "Mismatch detail should explain the outcome without count-led value copy.")

try requireNotContains(settings, "connectedDevicesListChoicePreview", "Leftover unused connectedDevicesListChoicePreview stays deleted.")
try requireNotContains(settings, "connectedDevicesListChoiceRow", "Leftover unused connectedDevicesListChoiceRow stays deleted.")
try requireContains(mismatchPreview, #"Saved sites. \(connectedDevicesSavedSitesAccountDetail) \(connectedDevicesSavedSitesAccountStatus)."#, "Live first-viewport a11y stays on the saved-sites pairing row.")
try requireNotContains(settings, "connectedDevicesCurrentPolicySiteCountText", "Leftover unused connectedDevicesCurrentPolicySiteCountText stays deleted.")
try requireNotContains(settings, "connectedDevicesMismatchedPolicySiteCountText", "Leftover unused connectedDevicesMismatchedPolicySiteCountText stays deleted.")
try requireContains(mismatchLabels, #"return "Saved""#, "Current saved-site status stays Saved, not a leftover count-led list-choice row.")
try requireNotContains(mismatchLabels, #"\(count) saved \(count == 1 ? "site" : "sites")"#, "Connected Devices mismatch rows must not anchor paid sync on one saved-site count.")

try requireNotContains(contentView, #"return "Same saved sites on Mac and iPhone.""#, "Onboarding readiness should not reintroduce same/match paid wording.")
try requireNotContains(contentView, #"Mac has the same \(websiteSyncManager.blockedWebsites.count) saved sites."#, "iPhone onboarding must not make the $99 value feel like one website.")
try requireNotContains(contentView, #"iPhone has the same \(websiteSyncManager.blockedWebsites.count) saved sites."#, "macOS onboarding must not make the $99 value feel like one website.")

try requireContains(syncSignIn, #"return "Add sites once.""#, "Sync recovery copy should stay calm and non-judgmental.")
try requireContains(syncSignIn, #"title: "Sites""#, "Sync recovery snapshot should say Sites instead of repeating Saved sites.")
try requireContains(syncSignIn, #"return "Saved sites""#, "Sync recovery title should avoid device-management copy.")
try requireContains(syncSignIn, #""Saved.""#, "Sync recovery subtitle should be short and calm.")
try requireContains(syncSignIn, #""Saved.""#, "Sync recovery card should avoid technical connection copy.")
try requireNotContains(syncSignIn, #"Add a distracting site after setup."#, "Sync recovery copy must not use lecture-like distracting-site language.")
try requireNotContains(syncSignIn, #"return "Your saved sites are ready.""#, "Sync recovery should not use possessive saved-sites status copy in the first viewport.")
try requireNotContains(syncSignIn, #"return "Use saved sites here.""#, "Sync recovery should not use vague local-use wording.")

for forbidden in [
    "Two saved lists",
    "Use Mac list",
    "Use iPhone list",
    "Use this list",
    "This list becomes the saved sites on Mac and iPhone."
] {
    try requireNotContains(settings, forbidden, "Connected Devices must not restore the confusing list-choice wording.")
    try requireNotContains(syncSignIn, forbidden, "Sync sign-in must not restore the confusing list-choice wording.")
}

for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
    try requireContains(ledger, "Opal Calm No Tiny Saved Site Value Copy", "Ledgers must record this Opal/Calm no-count-value pass.")
    try requireContains(ledger, "VerifyOpalCalmNoTinySavedSiteValueCopyContract.swift", "Ledgers must name the focused verifier.")
    try requireContains(ledger, "Save sites", "Ledgers must record the plain save title.")
    try requireContains(ledger, "Save again.", "Ledgers must record the result-focused detail.")
    try requireContains(ledger, "Saved here", "Ledgers must record the replacement for one-site count rows.")
    try requireContains(ledger, "Will update", "Ledgers must record the other-device replacement state.")
    try requireContains(ledger, "https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8", "Ledgers must cite Opal reference.")
    try requireContains(ledger, "https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc", "Ledgers must cite Opal reference.")
    try requireContains(ledger, "https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33", "Ledgers must cite Calm reference.")
    try requireContains(ledger, "https://mobbin.com/screens/f75163d0-1025-4cf4-ab70-92a6bcf9f399", "Ledgers must cite Calm reference.")
}

print("Opal/Calm no tiny saved-site value copy verified: connected-device mismatch and onboarding readiness no longer sell the plan around one saved-site count.")
