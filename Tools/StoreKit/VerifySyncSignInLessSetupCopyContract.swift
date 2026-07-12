import Foundation

enum SyncSignInLessSetupCopyContractError: Error, CustomStringConvertible {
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
        throw SyncSignInLessSetupCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInLessSetupCopyContractError.violation(message)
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

    try requireContains(syncSignIn, #"return "Saved here.""#, "Sync Sign-In recovery should keep one state sentence.")
    try requireContains(syncSignIn, #"return "Add sites after setup.""#, "Empty recovery copy should keep one short next state.")
    try requireContains(syncSignIn, #"return "Save on \(currentDeviceName)""#, "Recovery copy should name the current device.")
    try requireContains(syncSignIn, #"Text(isRetryingSync ? "Saving" : "Save on \(currentDeviceName)")"#, "Recovery action should be one concrete Mac/iPhone save button.")
    try requireContains(syncSignIn, #"Text("Help")"#, "Recovery must keep Help as a quiet secondary action.")

    for oldPhrase in [
        "Saved sites are ready. Finish setup here.",
        "Finish setup here. Then add a distracting site.",
        "Finish setup to use saved sites here.",
        "This \\(currentDeviceName) still needs setup.",
        "Setup did not finish.",
        "Then add a distracting site.",
        "Set up to use saved sites here.",
        "Set up before adding sites.",
        "Ready"
    ] {
        try requireNotContains(syncSignIn, oldPhrase, "Sync Sign-In must not reintroduce repeated setup or failure copy.")
    }

    for ledger in ledgers {
        try requireContains(ledger, "Opal Calm Concrete Device Copy", "Ledgers must record the current simplified setup-copy pass.")
        try requireContains(ledger, "only Opal and Calm wording/design language", "Ledgers must keep the current Opal/Calm-only direction.")
    }

    print("Sync Sign-In less setup copy verified: recovery uses one state line, one Save on Mac/iPhone action, Help, and no repeated setup copy.")
} catch {
    let message = "Sync sign-in less setup copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
