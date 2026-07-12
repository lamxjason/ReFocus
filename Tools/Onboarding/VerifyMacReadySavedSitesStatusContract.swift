import Foundation

enum MacReadySavedSitesStatusContractError: Error, CustomStringConvertible {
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
        throw MacReadySavedSitesStatusContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacReadySavedSitesStatusContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw MacReadySavedSitesStatusContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw MacReadySavedSitesStatusContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

let contentView = try source("ReFocus/App/ContentView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

let readyStep = try section(
    contentView,
    from: "private var readyStep: some View",
    to: "private var hasMacAppPermission: Bool"
)

try require(
    readyStep.contains(#"title: "Saved sites""#) &&
        readyStep.contains("badge: macSyncReadinessBadge") &&
        !readyStep.contains(#"title: "Mac and iPhone""#) &&
        !readyStep.contains(#"badge: hasPaidDeviceSync ? "Seen" : (premiumManager.isPremium ? "Set up" : "$99/yr")"#),
    "Mac onboarding ready details must use a saved-sites row instead of a Mac and iPhone row with internal setup badges."
)

try require(
    contentView.contains("private var macSyncReadinessBadge: String") &&
        contentView.contains(#"if hasPaidDeviceSync { return "Saved" }"#) &&
        contentView.contains(#"if !premiumManager.isPremium { return "Plan" }"#) &&
        contentView.contains(#"return "Sign in""#) &&
        contentView.contains(#"return "Update""#) &&
        contentView.contains(#"return "Open""#),
    "Mac onboarding must expose simple saved-site status words: Saved, Plan, Sign in, Update, and Open."
)

for forbidden in [
    #"badge: hasPaidDeviceSync ? "Seen""#,
    #""$99/yr""#,
    #"premiumManager.isPremium ? "Set up""#
] {
    try require(!readyStep.contains(forbidden), "Mac onboarding saved-sites details must not use old internal badges: \(forbidden)")
}

let ledgerNeedles = [
    "Mac Ready Saved Sites Status",
    "VerifyMacReadySavedSitesStatusContract.swift",
    "Saved sites",
    "Saved",
    "Plan",
    "Sign in",
    "Update",
    "Open",
    "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
    "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff",
    "This pass does **not** prove"
]

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    for needle in ledgerNeedles {
        try require(ledger.contains(needle), "Ledgers must record Mac ready saved-sites status pass. Missing: \(needle)")
    }
}

print("Mac ready saved-sites status verified: final setup details use plain Saved sites statuses instead of Seen, Set up, or $99/yr badges.")
