import Foundation

enum SyncSignInOpalCalmSavedReceiptContractError: Error, CustomStringConvertible {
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
        throw SyncSignInOpalCalmSavedReceiptContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInOpalCalmSavedReceiptContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nUnexpected: \(needle)")
}

func section(named header: String, in text: String, nextHeaderPrefix: String) throws -> String {
    guard let startRange = text.range(of: header) else {
        throw SyncSignInOpalCalmSavedReceiptContractError.violation("Missing section header: \(header)")
    }

    let afterHeader = startRange.upperBound
    if let nextRange = text[afterHeader...].range(of: "\n" + nextHeaderPrefix) {
        return String(text[startRange.lowerBound..<nextRange.lowerBound])
    }
    return String(text[startRange.lowerBound...])
}

do {
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(syncSignIn, #"return "Saved sites""#, "Sync Sign-In must lead with the saved-sites object.")
    try requireContains(syncSignIn, #"Text("$99/year. Sites on Mac and iPhone.")"#, "Sync Sign-In must keep the unpaid paid value as one yearly-plan row.")
    try requireContains(syncSignIn, #"return "$99/year. Add sites once.""#, "Sync Sign-In must keep the unpaid yearly-plan value short.")
    try requireContains(syncSignIn, #"Text("See yearly plan")"#, "Sync Sign-In must route unpaid users to the yearly plan without generic upgrade wording.")
    try requireContains(syncSignIn, #"return "Sign in once""#, "Signed-out paid users must see one account action.")
    try requireContains(syncSignIn, #"return "Save on \(currentDeviceName)""#, "Current-device setup must be Save on Mac/iPhone, not generic setup language.")
    try requireContains(syncSignIn, #"return "Open \(otherDeviceName)""#, "Paired-device handoff must name Mac/iPhone directly.")
    try requireContains(syncSignIn, #"return "Saved here.""#, "Local saved-site state must stay short and friendly.")
    try requireContains(syncSignIn, #""Saved.""#, "Completed saved-site state must read as a sparse saved receipt.")
    try requireContains(syncSignIn, #"return hasSavedWebsites ? "Saved" : "Add""#, "Saved-sites row must use Saved/Add status labels.")
    try requireContains(syncSignIn, #"if deviceRegistry.hasRecentlySeenOtherDevice { return "On" }"#, "Seen paired-device rows must use a quiet On status.")

    for forbidden in [
        "Ready",
        "Use this",
        "Same saved sites",
        "one saved site",
        "This \\(currentDeviceName)",
        "Add \\(currentDeviceName)",
        "Finish sync setup",
        "Sign in to sync",
        "load the same sites",
        "WhatsApp",
        "Waterllama",
        "wterllama",
        "waterllama"
    ] {
        try requireNotContains(syncSignIn, forbidden, "Sync Sign-In must stay inside the current Opal/Calm saved-receipt language.")
    }

    let designSection = try section(named: "## 2026-06-26 Sync Sign-In Opal Calm Saved Receipt", in: designQA, nextHeaderPrefix: "## ")
    let developmentSection = try section(named: "## 2026-06-26 Sync Sign-In Opal Calm Saved Receipt", in: developmentStatus, nextHeaderPrefix: "## ")
    let mobbinSection = try section(named: "## 2026-06-26: Sync Sign-In Opal Calm Saved Receipt", in: mobbinReferences, nextHeaderPrefix: "## ")
    let physicalSection = try section(named: "## 2026-06-26 Sync Sign-In Opal Calm Saved Receipt", in: physicalQA, nextHeaderPrefix: "## ")

    let requiredLedgerTokens = [
        "Saved sites on Mac and iPhone.",
        "Save on Mac",
        "Save on iPhone",
        "VerifySyncSignInOpalCalmSavedReceiptContract.swift",
        "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
        "https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "https://mobbin.com/screens/174fd6d1-5441-4769-a173-9f73a84b4375"
    ]

    for ledgerSection in [designSection, developmentSection, mobbinSection, physicalSection] {
        for token in requiredLedgerTokens {
            try requireContains(ledgerSection, token, "All ledgers must record the Opal/Calm saved-receipt sync sign-in pass.")
        }
        for forbidden in ["WhatsApp", "Waterllama", "wterllama", "waterllama"] {
            try requireNotContains(ledgerSection, forbidden, "Current saved-receipt ledgers must stay limited to Opal and Calm.")
        }
    }

    try requireContains(physicalSection, "does **not** prove", "Physical QA must keep real blocking and live sync as separate proof gates.")

    print("Sync Sign-In Opal/Calm saved receipt verified: the sheet uses Saved/Save/Open language, current ledgers cite only Opal and Calm, and physical proof remains gated.")
} catch {
    let message = "Sync Sign-In Opal/Calm saved-receipt verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
