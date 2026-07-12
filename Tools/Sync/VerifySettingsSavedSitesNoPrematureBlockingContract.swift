import Foundation

enum SettingsSavedSitesNoPrematureBlockingContractError: Error, CustomStringConvertible {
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
        throw SettingsSavedSitesNoPrematureBlockingContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsSavedSitesNoPrematureBlockingContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let connectedContract = try source("Tools/Sync/ConnectedDeviceOpalCalmCurrentGuard.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        settings,
        "return \"Saved sites on Mac and iPhone.\"",
        "Settings empty saved-site states must describe sync/use, not active blocking."
    )
    try requireNotContains(
        settings,
        "They block during Focus on Mac and iPhone.",
        "Connected Devices must not claim empty saved sites already block across Mac and iPhone."
    )
    try requireNotContains(
        settings,
        "Add distracting sites. They block on Mac and iPhone.",
        "Premium setup must not claim empty saved sites block across Mac and iPhone."
    )
    try requireContains(
        connectedContract,
        "They block during Focus on Mac and iPhone.",
        "Connected-device contract must guard against premature blocking claims."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Settings Saved Sites No Premature Blocking",
            "All ledgers must record the Settings saved-sites no-premature-blocking pass."
        )
        try requireContains(
            ledger,
            "Saved sites on Mac and iPhone.",
            "Ledgers must record the exact replacement copy."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a",
        "Mobbin ledger must cite the Opal paid setup reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/7d462c63-7051-4f8c-98b0-8035ded1aefb",
        "Mobbin ledger must cite the Opal permission setup reference."
    )

    print("Settings saved-sites no-premature-blocking verified: empty/setup states use Mac+iPhone sync language without claiming active blocking.")
} catch {
    let message = "Settings saved-sites no-premature-blocking verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
