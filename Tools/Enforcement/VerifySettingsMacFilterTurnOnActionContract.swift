import Foundation

enum SettingsMacFilterTurnOnActionContractError: Error, CustomStringConvertible {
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
        throw SettingsMacFilterTurnOnActionContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsMacFilterTurnOnActionContractError.missingContract(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SettingsMacFilterTurnOnActionContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw SettingsMacFilterTurnOnActionContractError.missingContract("Missing section end: \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let settingsMacGateContract = try source("Tools/Enforcement/VerifySettingsMacSignedBuildGateContract.swift")
    let diagnosticsContract = try source("Tools/Enforcement/VerifyProtectionDiagnosticsMacFixPrimaryContract.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let diagnosticsRow = try section(
        settings,
        from: "readinessRow(\n            icon: networkManager.isEnabled ? ReFocusIconography.Website.networkFilter : \"network\"",
        to: "#endif\n    }\n\n    private var diagnosticsActionBar"
    )
    let recoverySteps = try section(
        settings,
        from: "private var diagnosticsRecoverySteps: [DiagnosticsRecoveryStep]",
        to: "private func runDiagnosticsRecoveryAction"
    )
    let recoveryAction = try section(
        settings,
        from: "case .refreshNetworkFilter:",
        to: "private var diagnosticsReadyCount"
    )
    let primaryDiagnosticsAction = try section(
        settings,
        from: "private func runPrimaryDiagnosticsAction()",
        to: "private func refreshProtectionDiagnostics()"
    )
    let premiumPrimaryAction = try section(
        settings,
        from: "private func runPremiumProtectionPrimaryAction()",
        to: "private func openFirstProtectedSetupFromSettings()"
    )
    let turnOnHelper = try section(
        settings,
        from: "private func turnOnMacWebsiteFilterFromSettings()",
        to: "private func openFirstProtectedSetupFromSettings()"
    )

    try require(
        settings.contains("private func openMacWebsiteProtectionSettingsFromSettings()") &&
            settings.contains("x-apple.systempreferences:com.apple.preference.security?Privacy_NetworkExtension"),
        "Settings must provide a direct macOS Network Filter settings fallback."
    )

    try require(
        turnOnHelper.contains("networkManager.updateBlockedDomains(websiteSyncManager.domains)") &&
            turnOnHelper.contains("let didEnable = await networkManager.enableFilterAndWait(domains: websiteSyncManager.domains)") &&
            turnOnHelper.contains("await networkManager.loadFilterConfiguration()") &&
            turnOnHelper.contains("if !didEnable || !networkManager.isEnabled {") &&
            turnOnHelper.contains("if macBlockingNeedsSignedBuild {") &&
            turnOnHelper.contains("showingProtectionDiagnostics = true") &&
            turnOnHelper.contains("openMacWebsiteProtectionSettingsFromSettings()") &&
            turnOnHelper.contains("refreshProtectionDiagnostics()"),
        "Settings must use one helper that attempts to enable the Mac filter, then routes signed-build failures to diagnostics and signed-but-off failures to System Settings."
    )

    try require(
        diagnosticsRow.contains("turnOnMacWebsiteFilterFromSettings()") &&
            !diagnosticsRow.contains("await networkManager.loadFilterConfiguration()"),
        "Protection Check Mac filter row must run the turn-on helper instead of only refreshing state."
    )
    try require(
        recoveryAction.contains("turnOnMacWebsiteFilterFromSettings()") &&
            !recoveryAction.contains("await networkManager.loadFilterConfiguration()"),
        "Protection Check recovery action must run the turn-on helper instead of only refreshing state."
    )
    try require(
        primaryDiagnosticsAction.contains("turnOnMacWebsiteFilterFromSettings()"),
        "Protection Check primary Set up Mac action must run the same Mac filter helper."
    )
    try require(
        premiumPrimaryAction.contains("turnOnMacWebsiteFilterFromSettings()") &&
            !premiumPrimaryAction.contains("networkManager.updateBlockedDomains(websiteSyncManager.domains)\n            Task {\n                await networkManager.loadFilterConfiguration()"),
        "Premium setup primary action must turn on the Mac filter instead of falling into a refresh-only loop."
    )

    try require(
        settings.contains("macNetworkFilterDiagnosticsActionTitle: String") &&
            settings.contains("macBlockingNeedsSignedBuild ? \"Set up Mac\" : \"Turn on\"") &&
            recoverySteps.contains("buttonTitle: macBlockingNeedsSignedBuild ? \"Set up Mac\" : \"Turn on\"") &&
            recoverySteps.contains("\"Turn on Mac before saved websites can block in Chrome.\""),
        "Signed-but-off Mac filter copy must use Turn on, not Refresh."
    )

    try require(
        settingsMacGateContract.contains("macBlockingNeedsSignedBuild ? \\\"Set up Mac\\\" : \\\"Turn on\\\"") &&
            diagnosticsContract.contains("buttonTitle: macBlockingNeedsSignedBuild ? \\\"Set up Mac\\\" : \\\"Turn on\\\""),
        "Adjacent signed-build diagnostics contracts must be updated for the Set up Mac or Turn on action."
    )

    try require(
        mobbinReferences.contains("Settings Mac Filter Turn On Action") &&
            mobbinReferences.contains("https://mobbin.com/screens/491d3329-d6ac-4b62-852e-cf7b5f292e0c") &&
            mobbinReferences.contains("https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f") &&
            mobbinReferences.contains("https://mobbin.com/screens/0e07e3ed-753e-4593-8680-2de04517f4e2"),
        "Mobbin reference ledger must record Opal turn-on/setup references for Settings Mac filter repair."
    )
    try require(
        developmentStatus.contains("Settings Mac Filter Turn On Action") &&
            developmentStatus.contains("VerifySettingsMacFilterTurnOnActionContract.swift"),
        "DEVELOPMENT_STATUS.md must record Mac filter turn-on repair."
    )
    try require(
        designQA.contains("Settings Mac Filter Turn On Action") &&
            designQA.contains("VerifySettingsMacFilterTurnOnActionContract.swift"),
        "DESIGN_QA.md must record Mac filter turn-on design QA."
    )
    try require(
        physicalQA.contains("Settings Mac Filter Turn On Action") &&
            physicalQA.contains("still requires signed Mac runtime validation"),
        "PHYSICAL_DEVICE_QA.md must keep the physical proof boundary explicit for this turn-on action."
    )

    print("Settings Mac filter turn-on action verified: Settings uses one real Turn on helper with diagnostics/System Settings fallback instead of refresh-only copy.")
} catch {
    let message = "Settings Mac filter turn-on action verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
