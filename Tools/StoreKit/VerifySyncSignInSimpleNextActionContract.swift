import Foundation

enum SyncSignInSimpleNextActionContractError: Error, CustomStringConvertible {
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
        throw SyncSignInSimpleNextActionContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInSimpleNextActionContractError.missingContract(message)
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
        "return \"Saved sites\"",
        "Sync sign-in must use one stable saved-sites object as the sheet headline."
    )
    try requireContains(
        syncSignIn,
        "Text(\"$99/year. Sites on Mac and iPhone.\")",
        "Sync sign-in must keep the paid Mac/iPhone promise in one yearly-plan value row."
    )
    try requireContains(
        syncSignIn,
        "return \"Use one account.\"",
        "Paid sync sign-in must explain account setup in one friendly sentence."
    )
    try requireContains(
        syncSignIn,
        "return \"$99/year. Add sites once.\"",
        "Unpaid empty-state copy must connect price and value without extra explanation."
    )
    try requireContains(
        syncSignIn,
        "Text(\"See yearly plan\")",
        "Unpaid empty-state action must route to the yearly plan without generic upgrade wording."
    )
    try requireContains(
        syncSignIn,
        "return savedWebsiteSetupCompleteText",
        "Unpaid saved-site copy must sell the Mac/iPhone outcome without using the user's saved-site count."
    )
    try requireContains(
        syncSignIn,
        "return \"Add sites\"",
        "Post-sign-in empty state must use a short add-site title."
    )
    try requireContains(
        syncSignIn,
        "return \"Open \\(otherDeviceName)\"",
        "Other-device handoff must name the device instead of saying setup."
    )
    try requireContains(
        syncSignIn,
        "return \"Save on \\(currentDeviceName)\"",
        "Current-device setup must use short Mac/iPhone copy instead of readiness language."
    )
    try requireNotContains(
        syncSignIn,
        "Add once. Use on Mac and iPhone.",
        "Sync sign-in must not regress to generic add-once value copy."
    )
    try requireNotContains(
        syncSignIn,
        "Ready",
        "Sync sign-in must not regress to vague ready copy."
    )
    try requireContains(
        syncSignIn,
        "return \"Start Focus\"",
        "Completed setup must route users to the core focus action."
    )
    try requireNotContains(
        syncSignIn,
        "Use websites on this \\(currentDeviceName)",
        "Sync sign-in must not regress to device-internal website wording."
    )
    try requireNotContains(
        syncSignIn,
        "Open Setup",
        "Sync sign-in must not use vague setup action copy."
    )
    try requireNotContains(
        syncSignIn,
        "Add your first website",
        "Sync sign-in must not use long onboarding-style action copy."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Sync Sign-In Simple Next Action",
            "All ledgers must record the simple paid sync next-action pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "Mobbin references must cite Calm settings rows for simple device handoff."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a",
        "Mobbin references must cite Opal paid setup for one clear paid action."
    )

    print("Sync sign-in simple next action verified: the paid setup sheet keeps one promise and one concrete next action.")
} catch {
    let message = "Sync sign-in simple next-action verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
