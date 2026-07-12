import Foundation

enum SyncSignInDistractingSitesCopyContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/sync-signin-distracting-sites-copy-20260620/ios-sync-signin-unpaid.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SyncSignInDistractingSitesCopyContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInDistractingSitesCopyContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

do {
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        syncSignIn,
        "return \"$99/year. Add sites once.\"",
        "Unpaid sync sign-in must use the same paid value copy as the Premium paywall."
    )
    try requireContains(
        syncSignIn,
        "Text(\"Yearly plan\")",
        "Unpaid sync sign-in must show the yearly plan as a compact plan card."
    )
    try requireContains(
        syncSignIn,
        "return \"Use one account.\"",
        "Paid sync sign-in must use sparse account setup language."
    )
    try requireContains(
        syncSignIn,
        "return \"Add sites once.\"",
        "Empty paid setup must name the distracting-sites action without repeating the device promise."
    )
    try requireContains(
        syncSignIn,
        "Text(\"$99/year. Sites on Mac and iPhone.\")",
        "The yearly plan row must carry the saved-site cross-device value once."
    )
    try requireContains(
        syncSignIn,
        "Add sites after setup.",
        "Linked-device snapshot must keep the empty state action-led."
    )
    try requireContains(
        syncSignIn,
        "Included in yearly plan.",
        "Unpaid current-device row must explain the upgrade without implying blocking is active."
    )
    try requireContains(
        syncSignIn,
        "return \"Add sites\"",
        "Post-sign-in empty title must stay short."
    )
    try requireContains(
        syncSignIn,
        "return \"Save on \\(currentDeviceName)\"",
        "Current-device setup titles must stay compact."
    )
    try requireContains(
        syncSignIn,
        "Saved sites require the yearly plan.",
        "Premium gating failure must explain the paid boundary in plain language."
    )

    for oldCopy in [
        "return \"$99/year. Add once, use on Mac and iPhone.\"",
        "return \"Add once. Use on Mac and iPhone.\"",
        "Same list on Mac and iPhone.",
        "Premium unlocks this.",
        "return \"Add first site\"",
        "return \"Add Website\"",
        "Same saved sites on Mac and iPhone requires ReFocus Premium.",
        "Use this list on Mac and iPhone.",
        "Ready",
        "savedWebsiteCountText",
        "$99/year. Keep"
    ] {
        try requireNotContains(syncSignIn, oldCopy, "Sync sign-in must not regress to older generic copy.")
    }

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Sync Sign-In Distracting Sites Copy",
            "All QA ledgers must record this Mobbin-backed sync sign-in pass."
        )
    }

    for reference in [
        "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
        "https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "https://mobbin.com/screens/174fd6d1-5441-4769-a173-9f73a84b4375"
    ] {
        try requireContains(mobbinReferences, reference, "Mobbin reference ledger must cite the inspected sync/paywall references.")
    }

    let screenshotURL = root.appendingPathComponent(screenshotPath)
    try require(
        FileManager.default.fileExists(atPath: screenshotURL.path),
        "Missing sync sign-in screenshot evidence: \(screenshotURL.path)."
    )
    try requireContains(
        designQA,
        screenshotURL.path,
        "Design QA must ledger the fresh sync sign-in screenshot."
    )
    try requireContains(
        physicalQA,
        "This pass does not prove StoreKit sandbox purchase, restore, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, or live Mac/iPhone runtime sync.",
        "Physical QA must keep runtime proof separate from this source/design pass."
    )

    print("Sync sign-in distracting-sites copy verified: paid setup uses one site-first promise, one compact action, Mobbin references, screenshot evidence, and honest physical-proof boundaries.")
} catch {
    let message = "Sync sign-in distracting-sites copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
