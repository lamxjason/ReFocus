import Foundation

enum FocusStartOpalCalmSavedSitesLanguageContractError: Error, CustomStringConvertible {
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
        throw FocusStartOpalCalmSavedSitesLanguageContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartOpalCalmSavedSitesLanguageContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

func swiftSourcesUnderReFocus() throws -> [(path: String, text: String)] {
    let refocusRoot = root.appendingPathComponent("ReFocus")
    guard let enumerator = FileManager.default.enumerator(at: refocusRoot, includingPropertiesForKeys: [.isRegularFileKey]) else {
        throw FocusStartOpalCalmSavedSitesLanguageContractError.missingFile("ReFocus")
    }

    var sources: [(String, String)] = []
    for case let url as URL in enumerator {
        guard url.pathExtension == "swift" else { continue }
        let values = try url.resourceValues(forKeys: [.isRegularFileKey])
        guard values.isRegularFile == true else { continue }
        let relativePath = url.path.replacingOccurrences(of: root.path + "/", with: "")
        sources.append((relativePath, try String(contentsOf: url, encoding: .utf8)))
    }
    return sources
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(focus, #"if !premiumManager.isPremium { return "Saved sites and apps." }"#, "Focus top bar must describe the object, not pitch the engine.")
    try requireContains(focus, #"detail: "Add sites for Focus.""#, "iPhone Focus empty-site row must use a plain action.")
    try requireContains(focus, #"detail: "Saved sites on Mac and iPhone.""#, "iPhone Focus premium row must use the paid promise.")
    try requireContains(focus, #"actionTitle: "See plan""#, "iPhone Focus premium row must use plan language.")

    try requireContains(macFocus, #"subtitle: "Saved sites on Mac and iPhone.""#, "Mac Focus together card must use the paid promise.")
    try requireContains(macFocus, #"if websiteSyncManager.blockedWebsites.isEmpty { return "Add sites for Focus." }"#, "Mac Focus empty-site row must use a plain action.")
    try requireContains(macFocus, #"Add saved sites for Mac and iPhone."#, "Mac Focus no-site preflight must use saved-site language.")
    try requireContains(macFocus, #"detail: "Saved sites on Mac and iPhone.""#, "Mac Focus unpaid iPhone row must avoid block-engine language.")
    try requireContains(macFocus, #"title: "Mac and iPhone""#, "Mac Focus attention row must name the device value.")
    try requireContains(macFocus, #"detail: "Saved sites on Mac and iPhone.""#, "Mac Focus attention row must use the paid promise.")
    try requireContains(macFocus, #"actionTitle: "See plan""#, "Mac Focus premium rows must use plan language.")
    try requireContains(macFocus, #"iPhone is set up. Add saved sites for Mac and iPhone."#, "Mac Focus empty shared-site state must avoid distracting-sites copy and vague there-copy.")

    try requireContains(syncSignIn, #"Saved sites require the yearly plan."#, "Sync sign-in error must match the paid promise.")

    let oldPhrases = [
        "distracting sites",
        "Block distracting",
        "Blocking sites on Mac and iPhone",
        "Use sites on iPhone too",
        "See Premium"
    ]

    for (path, text) in try swiftSourcesUnderReFocus() {
        for oldPhrase in oldPhrases {
            try requireNotContains(text, oldPhrase, "\(path) must not keep old Focus/start premium language.")
        }
    }

    let ledgerNeedles = [
        "Focus Start Opal Calm Saved Sites Language",
        "VerifyFocusStartOpalCalmSavedSitesLanguageContract.swift",
        "Saved sites and apps.",
        "Add sites for Focus.",
        "Saved sites on Mac and iPhone.",
        "See plan",
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "https://mobbin.com/screens/20d447c5-a8df-493b-b472-de1f0466c7f1",
        "https://mobbin.com/screens/4f5043f0-55ac-4f4b-8bbe-8806351d5120",
        "https://mobbin.com/screens/3ce61cf7-f62e-4433-b115-30ecef236f02"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the Opal/Calm Focus start saved-sites language pass.")
        }
    }

    print("Focus start Opal/Calm saved-sites language verified: iPhone Focus, Mac Focus, and sync sign-in avoid blocker-engine premium copy.")
} catch {
    let message = "Focus start Opal/Calm saved-sites language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
