import Foundation

enum SyncSignInMacIPhoneCopyContractError: Error, CustomStringConvertible {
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
        throw SyncSignInMacIPhoneCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInMacIPhoneCopyContractError.missingContract(message)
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
    let references = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(syncSignIn, #"private var currentDeviceName: String"#, "Sync Sign-In must keep current device helper.")
    try requireContains(syncSignIn, #"private var otherDeviceName: String"#, "Sync Sign-In must keep paired device helper.")
    try requireContains(syncSignIn, #"return "Saved sites""#, "Header must state the saved-sites object.")
    try requireContains(syncSignIn, #"Text("$99/year. Sites on Mac and iPhone.")"#, "Yearly-plan row must state the paid Mac/iPhone value once.")
    try requireContains(syncSignIn, #"return "$99/year. Add sites once.""#, "Header subtitle must keep the yearly-plan value short.")
    try requireContains(syncSignIn, #"return "Save on \(currentDeviceName)""#, "Current-device setup must say Save on Mac/iPhone.")
    try requireContains(syncSignIn, #"return "Open \(otherDeviceName)""#, "Paired-device action must say Open Mac/iPhone.")
    try requireContains(syncSignIn, #"Text(currentDeviceName)"#, "Recovery row must title the row Mac/iPhone.")
    try requireContains(syncSignIn, #"Text(isRetryingSync ? "Adding" : syncNextStepActionTitle)"#, "Next-step CTA must use adding state copy.")
    try requireContains(syncSignIn, #"Text(isRetryingSync ? "Saving" : "Save on \(currentDeviceName)")"#, "Recovery CTA must stay calm, action-sized, and concrete.")
    try requireContains(syncSignIn, #""Saved.""#, "Completed state must stay simple after the yearly-plan row names the devices.")

    for oldPhrase in [
        "Text(\"This \\(currentDeviceName)\")",
        "Text(isRetryingSync ? \"Connecting\" : \"Connect\")",
        "Text(\"Same sites on both\")",
        "Text(\"Link Mac and iPhone\")",
        "Text(\"Both\")",
        "Ready",
        "Sign in to sync",
        "Same saved sites on Mac and iPhone",
        "Try again, or open Help."
    ] {
        try requireNotContains(syncSignIn, oldPhrase, "Sync Sign-In must not regress to old setup language.")
    }

    for ledger in [references, designQA, physicalQA] {
        try requireContains(ledger, "Opal Calm Concrete Device Copy", "Ledgers must record the current Mac/iPhone device-copy pass.")
        try requireContains(ledger, "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d", "Ledgers must cite Opal settings subscription.")
        try requireContains(ledger, "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509", "Ledgers must cite Calm settings row.")
    }

    print("Sync Sign-In Mac/iPhone copy verified: one saved-sites model, Add/Open Mac/iPhone actions, and Opal/Calm evidence are aligned.")
} catch {
    let message = "Sync sign-in Mac/iPhone copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
