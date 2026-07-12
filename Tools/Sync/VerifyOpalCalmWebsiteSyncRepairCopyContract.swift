import Foundation

enum OpalCalmWebsiteSyncRepairCopyContractError: Error, CustomStringConvertible {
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
        throw OpalCalmWebsiteSyncRepairCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmWebsiteSyncRepairCopyContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let blocks = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for token in [
        "\"Update Mac and iPhone\"",
        "Check \\(connectedDevicesOtherDeviceLabel)",
        "status: \"Current\"",
        "status: \"Update\"",
        "Saved here. Open ReFocus on \\(connectedDevicesOtherDeviceLabel)."
    ] {
        try requireContains(settings, token, "Connected Devices must use Opal/Calm-style plain match copy.")
    }

    for file in [websites, macWebsites] {
        for token in [
            "\"Update Mac and iPhone\"",
            "\"Saved sites\"",
            "\"Check saved sites\"",
            "\"Get latest sites\"",
            "Add sites once. They appear on Mac and iPhone."
        ] {
            try requireContains(file, token, "Websites must use the Opal/Calm repair and upgrade vocabulary.")
        }
    }

    try requireContains(blocks, "return \"Update Mac and iPhone\"", "Blocks overview must share the same plain repair label.")

    for file in [settings, websites, macWebsites, blocks] {
        for banned in [
            "Use this list",
            "Use Mac list",
            "Use iPhone list",
            "Use saved sites",
            "Choose one list",
            "Pick saved sites",
            "Account copy",
            "Saved account",
            "Check account sites",
            "Use account sites",
            "Keep iPhone Sites",
            "Keep Mac Sites",
            "Keep Account Sites",
            "Check Account",
            "Make devices match",
            "Update Devices",
            "Check Saved Account",
            "Use Saved Account",
            "$99/year. Same saved sites.",
            "One list for both",
            "status: \"Keep\"",
            "status: \"Match\"",
            "status: \"Updates\""
        ] {
            try requireNotContains(file, banned, "Active app copy must not expose old list/account mechanics.")
        }
    }

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Website Sync Repair Opal Calm Plain Match", "Ledgers must record the current Opal/Calm-only sync repair pass.")
        try requireContains(ledger, "https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc", "Ledgers must cite the Opal setup reference.")
        try requireContains(ledger, "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c", "Ledgers must cite the Calm subscription/settings reference.")
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep wording proof separate from real blocking and sync proof.")

    print("Opal/Calm website sync repair copy verified: active UI says Update Mac and iPhone, saved sites, and the plain Mac/iPhone value line while rejecting list/account-copy jargon.")
} catch {
    let message = "Opal/Calm website sync repair copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
