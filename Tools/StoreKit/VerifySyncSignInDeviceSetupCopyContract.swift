import Foundation

enum SyncSignInDeviceSetupCopyContractError: Error, CustomStringConvertible {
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
        throw SyncSignInDeviceSetupCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInDeviceSetupCopyContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nForbidden: \(needle)")
}

do {
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let ledgers = try [
        source("DEVELOPMENT_STATUS.md"),
        source("DESIGN_QA.md"),
        source("MOBBIN_REFERENCES.md"),
        source("PHYSICAL_DEVICE_QA.md")
    ]

    try requireContains(syncSignIn, "Text(headerTitle)", "Sync Sign-In must route the title through one state helper.")
    try requireContains(syncSignIn, "Text(headerSubtitle)", "Sync Sign-In must route the subtitle through one state helper.")
    try requireContains(syncSignIn, #"return "Saved sites""#, "Unpaid Sync Sign-In must lead with the saved-sites object.")
    try requireContains(syncSignIn, #"Text("$99/year. Sites on Mac and iPhone.")"#, "Unpaid Sync Sign-In must keep the paid Mac/iPhone value in the yearly-plan row.")
    try requireContains(syncSignIn, #"return "$99/year. Add sites once.""#, "Unpaid Sync Sign-In must keep price/value copy short.")
    try requireContains(syncSignIn, #"Text("See yearly plan")"#, "Unpaid Sync Sign-In must route to the yearly plan without generic upgrade copy.")
    try requireContains(syncSignIn, #"return "Sign in once""#, "Signed-out Sync Sign-In must lead with the single account action.")
    try requireContains(syncSignIn, #"return "Save on \(currentDeviceName)""#, "Setup title must name Mac/iPhone directly.")
    try requireContains(syncSignIn, #"Text(isRetryingSync ? "Saving" : "Save on \(currentDeviceName)")"#, "Recovery CTA must name the Mac/iPhone save action, not connect jargon.")
    try requireContains(syncSignIn, #"return "Saved here.""#, "Recovery detail must use compact saved-sites copy.")
    try requireContains(syncSignIn, #"Text(currentDeviceName)"#, "Recovery row title must be Mac/iPhone, not This device.")
    try requireContains(syncSignIn, #"return "Open ReFocus on \(otherDeviceName).""#, "Other-device action must name Mac/iPhone.")
    try requireContains(syncSignIn, #"private var currentDeviceMarkKind: ReFocusLinkMark.Kind"#, "Device mark must remain platform-specific.")
    try requireContains(syncSignIn, #"private var otherDeviceMarkKind: ReFocusLinkMark.Kind"#, "Paired device mark must remain platform-specific.")

    for oldPhrase in [
        "Unlock Mac and iPhone",
        "Block sites on Mac and iPhone",
        "Sign in to sync",
        "Ready",
        "Websites are ready",
        "Add sites once. They appear on Mac and iPhone.",
        "This \\(currentDeviceName)",
        "Connect this",
        "Set Up \\(currentDeviceName)",
        "Link this \\(currentDeviceName)",
        "Both",
        "If it fails again, open Help."
    ] {
        try requireNotContains(syncSignIn, oldPhrase, "Sync Sign-In must not regress to old setup/tutorial copy.")
    }

    for ledger in ledgers {
        try requireContains(ledger, "Opal Calm Concrete Device Copy", "Ledgers must record the current Opal/Calm concrete-device copy pass.")
        try requireContains(ledger, "VerifyOpalCalmConcreteDeviceCopyContract.swift", "Ledgers must cite the current concrete-device guard.")
        try requireContains(ledger, "only Opal and Calm wording/design language", "Ledgers must preserve the current Opal/Calm-only direction.")
    }

    print("Sync Sign-In device setup copy verified: setup uses Save on Mac/iPhone, concrete row labels, Opal/Calm-only evidence, and no old connect/tutorial wording.")
} catch {
    let message = "Sync sign-in device setup copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
