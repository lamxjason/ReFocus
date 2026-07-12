import Foundation

enum ProtectionDiagnosticsMacFixPrimaryContractError: Error, CustomStringConvertible {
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
        throw ProtectionDiagnosticsMacFixPrimaryContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionDiagnosticsMacFixPrimaryContractError.missingContract(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ProtectionDiagnosticsMacFixPrimaryContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw ProtectionDiagnosticsMacFixPrimaryContractError.missingContract("Missing section end: \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard
        let firstRange = text.range(of: first),
        let secondRange = text.range(of: second),
        firstRange.lowerBound < secondRange.lowerBound
    else {
        throw ProtectionDiagnosticsMacFixPrimaryContractError.missingContract(message)
    }
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let primaryTitle = try section(
        settings,
        from: "private var diagnosticsPrimaryActionTitle: String",
        to: "private var diagnosticsPrimaryActionIcon: String"
    )
    let primaryIcon = try section(
        settings,
        from: "private var diagnosticsPrimaryActionIcon: String",
        to: "private func runPrimaryDiagnosticsAction()"
    )
    let primaryAction = try section(
        settings,
        from: "private func runPrimaryDiagnosticsAction()",
        to: "private func refreshProtectionDiagnostics()"
    )
    let recoverySteps = try section(
        settings,
        from: "private var diagnosticsRecoverySteps: [DiagnosticsRecoveryStep]",
        to: "private func runDiagnosticsRecoveryAction"
    )
    let macDiagnosticsCopy = try section(
        settings,
        from: "private var macNetworkFilterDiagnosticsSetupDetail: String",
        to: "private var supportReportPlatformBlockingStatus: String"
    )

    try require(
        settings.contains("private var diagnosticsNeedsMacSignedBuildFix: Bool") &&
            settings.contains("return !websiteSyncManager.blockedWebsites.isEmpty && !networkManager.isEnabled && macBlockingNeedsSignedBuild") &&
            settings.contains("#else\n        return false\n        #endif"),
        "Protection Check needs one cross-platform helper that only routes macOS saved-site unsigned-filter states to Set up Mac."
    )

    try require(
        primaryTitle.contains("if diagnosticsNeedsMacSignedBuildFix { return \"Set up Mac\" }"),
        "Protection Check primary title must become Set up Mac when saved sites exist but the Mac filter cannot run."
    )
    try requireOrder(
        primaryTitle,
        "if diagnosticsNeedsMacSignedBuildFix { return \"Set up Mac\" }",
        "if !premiumManager.isPremium { return \"See plan\" }",
        "Set up Mac must beat the plan action when local Mac blocking cannot work."
    )

    try require(
        primaryIcon.contains("if diagnosticsNeedsMacSignedBuildFix { return ReFocusIconography.Premium.diagnostics }"),
        "Protection Check primary icon must use diagnostics when the Mac signed-build repair owns the next action."
    )
    try requireOrder(
        primaryIcon,
        "if diagnosticsNeedsMacSignedBuildFix { return ReFocusIconography.Premium.diagnostics }",
        "if !premiumManager.isPremium { return \"checkmark.seal.fill\" }",
        "Set up Mac icon state must beat subscription icon state."
    )

    try require(
        primaryAction.contains("if diagnosticsNeedsMacSignedBuildFix {\n            turnOnMacWebsiteFilterFromSettings()\n            return\n        }"),
        "Protection Check Set up Mac primary action must run the Mac filter helper before any account or sync routing."
    )
    try requireOrder(
        primaryAction,
        "if diagnosticsNeedsMacSignedBuildFix {",
        "if !premiumManager.isPremium {",
        "Set up Mac action must run before plan routing."
    )

    try require(
            recoverySteps.contains("title: macBlockingNeedsSignedBuild ? \"Chrome not blocked\" : \"Check website filter\"") &&
            recoverySteps.contains("\"Chrome still opens.\"") &&
            recoverySteps.contains("buttonTitle: macBlockingNeedsSignedBuild ? \"Set up Mac\" : \"Turn on\""),
        "Mac Network Filter recovery row must use plain product language and the same Set up Mac action."
    )
    try require(
        !recoverySteps.contains("App Group and Network Filter entitlements") &&
            !macDiagnosticsCopy.contains("signed content-filter entitlement"),
        "Protection Check visible Mac repair copy must not expose entitlement jargon."
    )

    try require(
        mobbinReferences.contains("Protection Diagnostics Mac Fix Primary") &&
            mobbinReferences.contains("https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc") &&
            mobbinReferences.contains("https://mobbin.com/screens/7d462c63-7051-4f8c-98b0-8035ded1aefb") &&
            mobbinReferences.contains("https://mobbin.com/screens/ab969a7a-94bb-40b4-b41b-b86754ddad1f"),
        "Mobbin reference ledger must record the Opal setup-permission references for this Set up Mac hierarchy."
    )
    try require(
        developmentStatus.contains("Protection Diagnostics Mac Fix Primary") &&
            developmentStatus.contains("VerifyProtectionDiagnosticsMacFixPrimaryContract.swift"),
        "DEVELOPMENT_STATUS.md must record this Protection Check primary-action repair."
    )
    try require(
        designQA.contains("Protection Diagnostics Mac Fix Primary") &&
            designQA.contains("VerifyProtectionDiagnosticsMacFixPrimaryContract.swift"),
        "DESIGN_QA.md must record this Protection Check design QA."
    )
    try require(
        physicalQA.contains("Protection Diagnostics Mac Fix Primary") &&
            physicalQA.contains("real Chrome blocking is still blocked"),
        "PHYSICAL_DEVICE_QA.md must keep the physical proof boundary explicit for this repair."
    )

    print("Protection Diagnostics Mac Fix Primary verified: saved-site unsigned Mac filter states make Set up Mac the top action before plan, sign-in, sync, or refresh copy.")
} catch {
    let message = "Protection Diagnostics Mac Fix Primary verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
