import Foundation

enum ExternalStartPlatformReadinessError: Error, CustomStringConvertible {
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
        throw ExternalStartPlatformReadinessError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ExternalStartPlatformReadinessError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ExternalStartPlatformReadinessError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw ExternalStartPlatformReadinessError.missingContract("Missing section end: \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = text.range(of: first),
          let secondRange = text.range(of: second) else {
        throw ExternalStartPlatformReadinessError.missingContract(message)
    }

    try require(firstRange.lowerBound < secondRange.lowerBound, message)
}

do {
    let timerSyncManager = try source("ReFocus/Core/Managers/TimerSyncManager.swift")
    let focusIntents = try source("ReFocus/Core/AppIntents/FocusIntents.swift")
    let focusFilters = try source("ReFocus/Core/AppIntents/FocusFilterIntents.swift")
    let controlCenter = try source("ReFocus/Core/AppIntents/ControlCenterControls.swift")
    let refocusApp = try source("ReFocus/App/ReFocusApp.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        timerSyncManager,
        "enum StartRefusalReason",
        "FocusTimerStartPolicy must expose a typed refusal reason for external starts."
    )

    for reason in [
        "case noProtectionTargets",
        "case safariWebsiteBlockingOff",
        "case macWebsiteBlockingUnavailable",
        "case macWebsiteBlockingOff"
    ] {
        try requireContains(
            timerSyncManager,
            reason,
            "FocusTimerStartPolicy must distinguish \(reason) so external starts can tell the truth."
        )
    }

    try requireContains(
        timerSyncManager,
        "static func startSyncedOrLocalResult(",
        "External starts need a result-returning helper, not only a Bool."
    )
    try require(
        !timerSyncManager.contains("static func startSyncedOrLocal("),
        "Leftover unused startSyncedOrLocal stays deleted. Live startSyncedOrLocalResult stays."
    )

    let startResult = try section(
        timerSyncManager,
        from: "static func startSyncedOrLocalResult(",
        to: "private static func startReadiness("
    )

    try requireContains(
        startResult,
        "await refreshPlatformWebsiteBlockingStatus()",
        "External starts must refresh local Safari/Network Filter state before trusting readiness."
    )
    try requireContains(
        startResult,
        "let readiness = startReadiness(",
        "External starts must compute shared platform readiness before starting a timer."
    )
    try requireOrder(
        startResult,
        "guard readiness == nil else",
        "BlockEnforcementManager.shared.prepareTimerPolicy",
        "External starts must refuse unsafe local setup states before preparing enforcement policy."
    )

    try requireContains(
        timerSyncManager,
        "if !snapshot.activeSessionWebsiteDomains.isEmpty && !SafariContentBlockerManager.shared.isEnabled",
        "iOS external starts must refuse saved websites when Safari blocking is off."
    )
    try requireContains(
        timerSyncManager,
        "if !snapshot.activeSessionWebsiteDomains.isEmpty && !NetworkExtensionManager.shared.isEnabled",
        "Mac external starts must refuse saved websites when the Network Filter is off."
    )
    try requireContains(
        timerSyncManager,
        "NetworkExtensionManager.shared.activationFailureNeedsSignedBuild",
        "Mac external starts must identify unsigned/ad-hoc builds as a signed app problem."
    )

    try requireContains(
        focusIntents,
        "let result = await FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: validDuration)",
        "StartFocusIntent must use the result helper for setup-aware dialog copy."
    )
    try requireContains(
        focusIntents,
        "private func intentDialog(_ message: String) -> IntentDialog",
        "App Shortcut starts must wrap dynamic refusal text as IntentDialog for Xcode AppIntents builds."
    )
    try requireContains(
        focusIntents,
        "IntentDialog(stringLiteral: message)",
        "Dynamic App Shortcut refusal text must use IntentDialog's stringLiteral initializer."
    )
    try requireContains(
        focusIntents,
        "return .result(dialog: intentDialog(result.refusalDialog))",
        "App Shortcut starts must tell the user why protection did not start."
    )
    try requireContains(
        focusIntents,
        "let result = await FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: preset.minutes)",
        "QuickFocusIntent must use the same setup-aware start result."
    )

    try requireContains(
        refocusApp,
        "let result = await FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: duration)",
        "Deep links must use the setup-aware start result."
    )
    try requireContains(
        refocusApp,
        "openAppSurface(for: result.refusalReason)",
        "Deep links must route failed starts to the right setup surface."
    )

    try requireContains(
        focusFilters,
        "let result = await FocusTimerStartPolicy.startSyncedOrLocalResult(",
        "Focus Filters must use the setup-aware start result."
    )
    try requireContains(
        focusFilters,
        "if snapshot.startRefusalReason == nil",
        "Focus Filters in blocking-only mode must not start enforcement when platform setup is missing."
    )

    try requireContains(
        controlCenter,
        "let result = await FocusTimerStartPolicy.startSyncedOrLocalResult(durationMinutes: 25)",
        "Control Center starts must use the setup-aware helper."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "External Start Platform Readiness",
            "Ledgers must record the external-start platform readiness audit."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e43bb560-bf44-4567-a495-9861e59c635b",
        "Mobbin references must cite the Opal setup/start reference used for this guard."
    )

    print("External start platform readiness verified: Shortcuts, Control Center, Focus Filters, and deep links cannot start website protection while local Safari or Mac blocking is off.")
} catch {
    let message = "External start platform readiness verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
