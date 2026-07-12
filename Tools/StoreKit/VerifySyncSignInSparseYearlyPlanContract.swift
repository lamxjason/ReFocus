import Foundation

enum SyncSignInSparseYearlyPlanContractError: Error, CustomStringConvertible {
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
        throw SyncSignInSparseYearlyPlanContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInSparseYearlyPlanContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SyncSignInSparseYearlyPlanContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw SyncSignInSparseYearlyPlanContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
let premiumPanel = try section(
    syncSignIn,
    from: "private var premiumRequiredPanel: some View",
    to: "private var linkedDeviceSnapshotSection: some View"
)

try requireContains(
    premiumPanel,
    #"Text("Yearly plan")"#,
    "Sync Sign-In unpaid plan card must keep one clear plan label."
)
try requireContains(
    premiumPanel,
    #"Text("$99/year. Sites on Mac and iPhone.")"#,
    "Sync Sign-In unpaid plan card must express the paid value in one line."
)
try requireContains(
    premiumPanel,
    #"Text("Apps stay on each device.")"#,
    "Sync Sign-In unpaid plan card must keep the app-selection boundary."
)
try requireContains(
    premiumPanel,
    #"Text("See yearly plan")"#,
    "Sync Sign-In unpaid plan card must keep one clear paywall action."
)

for repeatedLine in [
    #"Text("Add sites once")"#,
    #"Text("Mac and iPhone")"#,
    #"Text("Start Focus")"#,
    #"VStack(alignment: .leading, spacing: 7)"#
] {
    try requireNotContains(
        premiumPanel,
        repeatedLine,
        "Sync Sign-In unpaid plan card must not reintroduce the old repeated mini-benefits stack."
    )
}

for stalePhrase in [
    "Use this list",
    "One website list",
    "Same saved sites",
    "Upgrade",
    "Premium unlocks",
    "Ready"
] {
    try requireNotContains(
        premiumPanel,
        stalePhrase,
        "Sync Sign-In sparse yearly plan must avoid rejected setup and list language."
    )
}

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    try requireContains(
        ledger,
        "Sync Sign-In Sparse Yearly Plan",
        "All QA ledgers must record the sparse yearly-plan pass."
    )
    try requireContains(
        ledger,
        "only Opal and Calm wording/design language",
        "All QA ledgers must keep the current Opal/Calm-only reference policy."
    )
    try requireContains(
        ledger,
        "$99/year. Sites on Mac and iPhone.",
        "All QA ledgers must record the new single-line yearly-plan value."
    )
}

for reference in [
    "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
    "https://mobbin.com/screens/44cfe7e2-bdde-45c6-84e6-f9b2360d17e0"
] {
    try requireContains(
        mobbinReferences,
        reference,
        "Mobbin reference ledger must cite the inspected Opal/Calm account setup references."
    )
}

try requireContains(
    physicalQA,
    "does **not** prove StoreKit sandbox purchase",
    "Physical QA must keep purchase/blocking/live-sync proof separate from copy polish."
)

print("Sync Sign-In sparse yearly plan verified: unpaid plan card is one value line, one boundary line, one action, with Opal/Calm references and physical proof still gated.")
