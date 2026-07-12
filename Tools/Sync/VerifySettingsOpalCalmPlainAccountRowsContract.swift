import Foundation

enum SettingsOpalCalmPlainAccountRowsContractError: Error, CustomStringConvertible {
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
let beforeScreenshot = "scratch/qa/settings-opal-calm-plain-account-20260625/iphone17-settings-before.png"
let afterScreenshot = "scratch/qa/settings-opal-calm-plain-account-20260625/iphone17-settings-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsOpalCalmPlainAccountRowsContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsOpalCalmPlainAccountRowsContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsOpalCalmPlainAccountRowsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SettingsOpalCalmPlainAccountRowsContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw SettingsOpalCalmPlainAccountRowsContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireFile(beforeScreenshot)
    try requireFile(afterScreenshot)

    let commandSubtitle = try section(settings, from: "private var settingsCommandSubtitle: String", to: "private func settingsStatusChip")
    let syncHealthSummary = try section(settings, from: "private var syncHealthSummary: String", to: "private var syncHealthOverallColor")
    let premiumProtectionSetupSummary = try section(settings, from: "private var premiumProtectionSetupSummary: String", to: "private var premiumProtectionPrimaryActionTitle")

    for text in [commandSubtitle, syncHealthSummary, premiumProtectionSetupSummary] {
        try requireContains(text, "Saved sites", "Settings account rows must lead with the saved-site outcome.")
        try requireContains(text, "Sign in once. Saved sites on Mac and iPhone.", "Signed-out settings states must avoid instruction-chain copy.")
        try requireNotContains(text, "Sign in here, then open ReFocus", "Settings must not use old sign-in instruction chains.")
        try requireNotContains(text, "Add once. They appear", "Settings must not use old generic add-once phrasing.")
        try requireNotContains(text, "Add this device to your account", "Settings must not expose account mechanics.")
        try requireNotContains(text, "Mac and iPhone show the same sites", "Settings must use the current calmer saved-sites phrasing.")
    }

    try requireContains(commandSubtitle, #"return "Saved sites on Mac and iPhone.""#, "Unpaid settings row must name the paid device outcome.")
    try requireContains(commandSubtitle, #"return "Save on \(connectedDevicesCurrentDeviceNoun).""#, "Device setup copy must stay short.")
    try requireContains(commandSubtitle, #"return "Add sites once.""#, "Empty website setup must stay outcome-led.")
    try requireContains(commandSubtitle, #"return "Saved sites on Mac and iPhone.""#, "Ready settings row must avoid technical sync copy.")

    let ledgerNeedles = [
        "Settings Opal Calm Plain Account Rows",
        "VerifySettingsOpalCalmPlainAccountRowsContract.swift",
        beforeScreenshot,
        afterScreenshot,
        "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
        "https://mobbin.com/screens/1b48cc21-f8a1-4442-86e2-763ff355bc18",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff"
    ]

    for needle in ledgerNeedles {
        try requireContains(developmentStatus, needle, "DEVELOPMENT_STATUS.md must record the Settings Opal/Calm pass.")
        try requireContains(designQA, needle, "DESIGN_QA.md must record the Settings Opal/Calm pass.")
        try requireContains(mobbinReferences, needle, "MOBBIN_REFERENCES.md must record the Settings Opal/Calm pass.")
        try requireContains(physicalQA, needle, "PHYSICAL_DEVICE_QA.md must record the Settings Opal/Calm pass.")
    }

    let newestDesignSection = try section(designQA, from: "## 2026-06-25 Settings Opal Calm Plain Account Rows", to: "## 2026-06-25")
    let newestMobbinSection = try section(mobbinReferences, from: "## 2026-06-25: Settings Opal Calm Plain Account Rows", to: "## 2026-06-25:")
    try requireNotContains(newestDesignSection, "WhatsApp", "This Settings pass must cite only Opal and Calm.")
    try requireNotContains(newestMobbinSection, "WhatsApp", "This Settings pass must cite only Opal and Calm.")

    print("Settings Opal/Calm plain account rows verified: Settings uses saved-site outcome copy, avoids instruction chains, and ledgers cite only Opal/Calm for this pass.")
} catch {
    let message = "Settings Opal/Calm plain account rows verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
