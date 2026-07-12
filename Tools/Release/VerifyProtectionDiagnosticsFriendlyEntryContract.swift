import Foundation

enum ProtectionDiagnosticsFriendlyEntryContractError: Error, CustomStringConvertible {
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
        throw ProtectionDiagnosticsFriendlyEntryContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionDiagnosticsFriendlyEntryContractError.missingContract(message)
    }
}

func run() throws {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")

    try require(
        settings.contains(".navigationTitle(\"Protection\")") &&
            settings.contains("Text(\"Protection\")") &&
            settings.contains("Text(\"Turn on\")") &&
            settings.contains("Text(\"Test once\")"),
        "Protection diagnostics entry must use a short protection title, calm action label, and plain device-testing copy before deeper proof details."
    )

    try require(
        !settings.contains(".navigationTitle(\"Blocking Setup\")") &&
            !settings.contains(".navigationTitle(\"Finish Setup\")") &&
            !settings.contains("Text(\"Blocking setup\")") &&
            !settings.contains("Text(\"Finish setup\")") &&
            !settings.contains("Text(\"NEXT STEPS\")") &&
            !settings.contains("Text(\"Next steps\")") &&
            !settings.contains("Text(\"TEST ON DEVICES\")") &&
            !settings.contains("Text(\"Protection diagnostics\")") &&
            !settings.contains("Text(\"RECOVERY\")") &&
            !settings.contains("Text(\"RUNTIME PROOF\")"),
        "Protection diagnostics first viewport must not regress to setup, technical, or shouty section labels."
    )

    try require(
        settings.contains("diagnosticsShouldShowSavedSitesStep") &&
            settings.contains("private var diagnosticsRequiresScreenTime: Bool") &&
            settings.contains("blockEnforcementManager.localAppSelection.hasSelections") &&
            settings.contains("title: connectedDevicesUpdateOtherDeviceTitle") &&
            settings.contains("buttonTitle: \"Update\"") &&
            settings.contains("title: \"Update saved sites\"") &&
            settings.contains("title: \"Connect Mac and iPhone\"") &&
            settings.contains("title: \"Add your first website\"") &&
            settings.contains("title: \"Allow Screen Time\"") &&
            settings.contains("if diagnosticsRequiresScreenTime && !blockEnforcementManager.isScreenTimeAuthorized") &&
            settings.contains("title: \"Turn on Safari\"") &&
            settings.contains("buttonTitle: \"Allow\"") &&
            settings.contains("icon: ReFocusIconography.Website.addDomain") &&
            !settings.contains("title: \"Retry website sync\"") &&
            !settings.contains("title: \"Turn on app blocking\"") &&
            !settings.contains("title: \"Turn on Safari blocker\"") &&
            !settings.contains("Turn on Screen Time and Safari before you start Focus.") &&
            !settings.contains("\"globe.badge.plus\"") &&
            !settings.contains("buttonTitle: \"Send\"") &&
            settings.contains("Sign in with Apple so the saved sites and timer state can follow Mac and iPhone."),
        "Recovery steps must collapse duplicate sync repairs and use plain Opal/Calm-style account, website, optional Screen Time, and Safari actions."
    )

    try require(
        settings.contains("Run a one-minute Focus on each device.") &&
            settings.contains("Share a blocking summary."),
        "Runtime proof and support copy must stay honest without sounding like an engineering console."
    )

    try require(
            references.contains("Protection Opal Calm Quiet Setup") &&
            references.contains("https://mobbin.com/screens/7918f2a4-7cce-4b05-8fd5-398c5bdd851f") &&
            references.contains("https://mobbin.com/screens/f3559037-9b2f-450a-994b-9dc14b99f944") &&
            references.contains("https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509") &&
            references.contains("https://mobbin.com/screens/eadd6a45-8b89-492b-a584-be44f2cdcfb3") &&
            references.contains("https://mobbin.com/screens/491d3329-d6ac-4b62-852e-cf7b5f292e0c") &&
            references.contains("https://mobbin.com/screens/1836b79c-caf9-4d93-8303-52960f2e9f28") &&
            references.contains("Update` button"),
        "Mobbin reference ledger must record the Opal and Calm quiet setup references plus the Update action correction for this pass."
    )

    try require(
        developmentStatus.contains("Protection Opal Calm Quiet Setup") &&
            developmentStatus.contains("VerifyProtectionDiagnosticsFriendlyEntryContract.swift"),
        "DEVELOPMENT_STATUS.md must record the Opal/Calm protection quiet setup work and verifier."
    )

    try require(
        designQA.contains("Protection Opal Calm Quiet Setup") &&
            designQA.contains("VerifyProtectionDiagnosticsFriendlyEntryContract.swift"),
        "DESIGN_QA.md must record the Opal/Calm protection quiet setup QA and verifier."
    )

    print("Protection diagnostics friendly entry verified: the repair surface leads with quiet protection language, optional app permission, simple actions, Mobbin references, and honest proof boundaries.")
}

do {
    try run()
} catch {
    let message = "Protection diagnostics friendly entry verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
