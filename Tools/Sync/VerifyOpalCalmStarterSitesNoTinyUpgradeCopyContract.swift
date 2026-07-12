import Foundation

enum StarterSitesNoTinyUpgradeCopyError: Error, CustomStringConvertible {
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
        throw StarterSitesNoTinyUpgradeCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw StarterSitesNoTinyUpgradeCopyError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

do {
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for token in [
        "\"Added here. See plan for Mac and iPhone.\"",
        "\"Added here. Sign in for Mac and iPhone.\"",
        "\"Starter sites saved. Turn on Safari first.\"",
        "\"Starter sites saved here. See plan for Mac and iPhone.\"",
        "\"Starter sites saved here. Sign in for Mac and iPhone.\"",
        "\"\\(recentlyAppliedPresetDomainCount) sites saved. Focus is off.\""
    ] {
        try requireContains(websites, token, "iOS/shared Websites must use Opal/Calm outcome-first starter-sites copy.")
    }

    for token in [
        "\"Added here. See plan for iPhone.\"",
        "\"Added here. Sign in for iPhone.\"",
        "\"Starter sites saved. Turn on Mac.\"",
        "\"Starter sites saved here. See plan for iPhone.\"",
        "\"Starter sites saved here. Sign in for iPhone.\"",
        "\"\\(recentlyAppliedPresetDomainCount) sites saved. Focus is off.\""
    ] {
        try requireContains(macWebsites, token, "Mac Websites must use Opal/Calm outcome-first starter-sites copy.")
    }

    for file in [websites, macWebsites] {
        for banned in [
            "Upgrade to use it",
            "Upgrade to use them",
            "Sign in to use it",
            "Sign in to use them",
            "sites saved here. Upgrade",
            "site saved here. Upgrade",
            "sites saved. Upgrade",
            "sites saved here. Sign in to use",
            "sites saved. Sign in to use",
            "recentlyAppliedPresetDomainCount) sites blocking"
        ] {
            try requireNotContains(file, banned, "Starter preset receipts must not sell Mac/iPhone value around a tiny saved-site count.")
        }
    }

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Opal Calm Starter Sites No Tiny Upgrade Copy", "Ledgers must record the current starter-sites copy pass.")
        try requireContains(ledger, "VerifyOpalCalmStarterSitesNoTinyUpgradeCopyContract.swift", "Ledgers must name the focused verifier.")
        try requireContains(ledger, "Starter sites saved here. See plan for Mac and iPhone.", "Ledgers must record the iOS/macOS value-copy replacement.")
        try requireContains(ledger, "Starter sites saved here. See plan for iPhone.", "Ledgers must record the Mac value-copy replacement.")
        try requireContains(ledger, "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f", "Ledgers must cite the Opal blocking setup reference.")
        try requireContains(ledger, "https://mobbin.com/screens/1c506fb0-0146-49c2-9cf6-fd8466c9d705", "Ledgers must cite the Opal selected-blockers reference.")
        try requireContains(ledger, "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c", "Ledgers must cite the Calm subscription/settings reference.")
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep copy/build proof separate from real blocking and live sync proof.")

    print("Opal/Calm starter-sites copy verified: preset and paid receipts no longer sell Mac/iPhone value around one saved-site count.")
} catch {
    let message = "Opal/Calm starter-sites no-tiny-upgrade copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
