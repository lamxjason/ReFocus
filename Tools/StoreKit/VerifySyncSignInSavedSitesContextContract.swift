import Foundation

enum SyncSignInSavedSitesContextContractError: Error, CustomStringConvertible {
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
        throw SyncSignInSavedSitesContextContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInSavedSitesContextContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

func requireOccurrences(_ text: String, _ token: String, minimum: Int, _ message: String) throws {
    let count = text.components(separatedBy: token).count - 1
    try require(count >= minimum, message)
}

do {
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        syncSignIn,
        "private var savedWebsiteCount: Int",
        "Sync sign-in may track saved-site presence, but buyer-facing copy must stay count-free."
    )
    try requireContains(
        syncSignIn,
        "private var savedWebsiteSetupCompleteText: String",
        "Sync sign-in must centralize completed saved-site copy without anchoring the paid path on a count."
    )
    try requireContains(
        syncSignIn,
        "private var savedWebsiteSetupCompleteText: String",
        "Sync sign-in must avoid bad singular/plural grammar in the completed saved-sites state."
    )
    try requireOccurrences(
        syncSignIn,
        "private var savedWebsiteCount: Int",
        minimum: 2,
        "Both the sign-in sheet and Apple sign-in component must share saved-site presence state for iOS and macOS builds."
    )
    try requireOccurrences(
        syncSignIn,
        "private var savedWebsiteSetupCompleteText: String",
        minimum: 2,
        "Both the sign-in sheet and Apple sign-in component must centralize count-free saved-site completion copy."
    )
    try requireOccurrences(
        syncSignIn,
        "private var savedWebsiteSetupCompleteText: String",
        minimum: 2,
        "Both the sign-in sheet and Apple sign-in component must keep completed-state grammar available in shared scope."
    )
    try requireContains(
        syncSignIn,
        #"return "$99/year. Add sites once.""#,
        "Unpaid sync sign-in must sell the Mac/iPhone outcome instead of the user's current saved-site count."
    )
    try requireContains(
        syncSignIn,
        #"return "Saved sites""#,
        "Upgrade copy may acknowledge saved sites without pricing the plan around a one-site count."
    )
    try requireContains(
        syncSignIn,
        #"Text("$99/year. Sites on Mac and iPhone.")"#,
        "The yearly-plan row must carry the paid Mac/iPhone value once."
    )
    try requireContains(
        syncSignIn,
        #"Text("See yearly plan")"#,
        "Upgrade copy must route to the yearly plan without generic premium wording."
    )
    try requireContains(
        syncSignIn,
        "return \"Use one account.\"",
        "Sign-in copy must use sparse account setup language."
    )
    try requireContains(
        syncSignIn,
        "return \"Saved here.\"",
        "Device setup and recovery copy must lead with the saved-sites outcome instead of backend-first setup."
    )
    try requireContains(
        syncSignIn,
        "return \"Open ReFocus on \\(otherDeviceName).\"",
        "Other-device handoff must use one plain instruction."
    )
    try requireContains(
        syncSignIn,
        "return savedWebsiteSetupCompleteText",
        "Completed sync state must name the saved sites instead of generic readiness."
    )
    try requireContains(
        syncSignIn,
        "\"Saved.\"",
        "Completed sync state must use a calm count-free status."
    )
    try requireNotContains(
        syncSignIn,
        "Ready",
        "Sync sign-in must not expose vague ready copy."
    )
    try requireNotContains(
        syncSignIn,
        "savedWebsiteCountText",
        "Sync sign-in must not expose count-anchored paid copy."
    )
    try requireNotContains(
        syncSignIn,
        "return \"You are using one website list.\"",
        "Completed sync sign-in state must not fall back to generic one-list copy when saved sites exist."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Sync Sign-In Opal Calm No Count Paid Path",
            "All status/design/Mobbin/physical ledgers must record the Opal/Calm no-count sync sign-in pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a",
        "Mobbin references must cite the Opal subscription detail screen."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d",
        "Mobbin references must cite the Opal trial explainer screen."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a",
        "Mobbin references must cite the Calm Premium benefits screen."
    )
    try requireContains(
        physicalQA,
        "does **not** prove StoreKit sandbox purchase",
        "Physical QA must keep subscription and signed-device proof boundaries explicit."
    )

    print("Sync sign-in saved-sites context verified: paid setup stays count-free through upgrade, sign-in, device setup, other-device handoff, and completed states.")
} catch {
    let message = "Sync sign-in saved-sites context verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
