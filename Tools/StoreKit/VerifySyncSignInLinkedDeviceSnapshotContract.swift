import Foundation

enum SyncSignInLinkedDeviceSnapshotContractError: Error, CustomStringConvertible {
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
        throw SyncSignInLinkedDeviceSnapshotContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInLinkedDeviceSnapshotContractError.missingContract(message)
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
        "linkedDeviceSnapshotSection",
        "Sync sign-in must show a compact linked-device snapshot."
    )
    try requireContains(
        syncSignIn,
        "linkedDeviceSnapshotRow(",
        "Sync sign-in must render simple repeated device rows, not a bespoke proof dashboard."
    )
    try requireContains(
        syncSignIn,
        "title: \"Sites\"",
        "The first snapshot row must name the shared saved-sites object."
    )
    try requireContains(
        syncSignIn,
        "Text(\"$99/year. Sites on Mac and iPhone.\")",
        "The yearly-plan row must carry the paid cross-device value once."
    )
    try requireContains(
        syncSignIn,
        "\"Saved.\"",
        "Saved-sites row must stay sparse after the plan value names the devices."
    )
    try requireContains(
        syncSignIn,
        "Add sites after setup.",
        "Empty saved-sites row must use the same distracting-sites vocabulary as Websites and Premium."
    )
    try requireContains(
        syncSignIn,
        "title: currentDeviceName",
        "Snapshot must name the current Mac/iPhone explicitly."
    )
    try requireContains(
        syncSignIn,
        "title: otherDeviceName",
        "Snapshot must name the other Mac/iPhone explicitly."
    )
    try requireContains(
        syncSignIn,
        "Open ReFocus on \\(otherDeviceName).",
        "The other-device row must give one simple next action."
    )
    try requireContains(
        syncSignIn,
        "Included in yearly plan.",
        "Unpaid current-device row must not imply blocking or sync is already active."
    )
    try requireContains(
        syncSignIn,
        "return \"Yearly\"",
        "Unpaid device rows must use plan language instead of Premium as a device state."
    )
    try requireNotContains(
        syncSignIn,
        "Premium unlocks this.",
        "Sync sign-in must avoid vague premium-unlocks copy."
    )
    try requireNotContains(
        syncSignIn,
        "Use this list on Mac and iPhone.",
        "Sync sign-in must not regress to list-centric saved-site copy."
    )
    try requireContains(
        syncSignIn,
        "return \"On\"",
        "Completed current-device setup should use short plain status copy."
    )
    try requireContains(
        syncSignIn,
        "return hasSavedWebsites ? \"Saved\" : \"Add\"",
        "Saved-sites row must use a calm saved status instead of a numeric one-site badge."
    )
    try requireNotContains(
        syncSignIn,
        "Ready",
        "Sync sign-in snapshot must not regress to vague ready copy."
    )
    try requireNotContains(
        syncSignIn,
        "hasSavedWebsites ? \"\\(savedWebsiteCount)\" : \"Add\"",
        "Saved-sites row must not anchor the paid sheet on a one-site count."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Sync Sign-In Linked Device Snapshot",
            "Ledgers must record the Mobbin-backed linked-device snapshot pass."
        )
    }
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/69d20ec2-2ea7-4f96-a582-ed94adccac99",
        "Mobbin ledger must cite the inspected Calm annual subscription screen."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a",
        "Mobbin ledger must cite the inspected Opal subscription detail screen."
    )

    print("Sync sign-in linked-device snapshot verified: paid setup shows saved sites, this device, and the other device with simple Opal/Calm-style copy.")
} catch {
    let message = "Sync sign-in linked-device snapshot verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
