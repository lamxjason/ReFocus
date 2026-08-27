import Foundation

enum ScheduleAutomaticPlatformReadinessError: Error, CustomStringConvertible {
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
        throw ScheduleAutomaticPlatformReadinessError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ScheduleAutomaticPlatformReadinessError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ScheduleAutomaticPlatformReadinessError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw ScheduleAutomaticPlatformReadinessError.missingContract("Missing section end: \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
    let scheduleList = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let scheduleContract = try source("Tools/Enforcement/VerifyScheduleEnforcementContract.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        scheduleManager,
        "enum ScheduleActivationRefusal",
        "ScheduleManager must expose a typed refusal reason for automatic schedule starts."
    )

    for reason in [
        "case noProtectionTargets",
        "case screenTimeAuthorizationMissing",
        "case safariWebsiteBlockingOff",
        "case macWebsiteBlockingUnavailable",
        "case macWebsiteBlockingOff"
    ] {
        try requireContains(
            scheduleManager,
            reason,
            "Schedule automatic readiness must distinguish \(reason)."
        )
    }

    try requireContains(
        scheduleManager,
        "case .macWebsiteBlockingUnavailable:\n            return \"Set up Mac\"",
        "Automatic schedule refusals must use the same short Mac repair action as Websites, Focus, Settings, and Premium."
    )
    try require(
        !scheduleManager.contains("Fix Mac blocking"),
        "Automatic schedule refusals must not reintroduce heavier `Fix Mac blocking` copy."
    )

    try requireContains(
        scheduleManager,
        "@Published private(set) var lastScheduleActivationRefusal: ScheduleActivationRefusal?",
        "ScheduleManager must publish the last refused automatic start so the UI can explain why a schedule did not protect."
    )

    let configure = try section(
        scheduleManager,
        from: "func configure(with enforcementManager: BlockEnforcementManager)",
        to: "// MARK: - Schedule Management"
    )
    try requireContains(
        configure,
        "checkActiveSchedule()",
        "Launching inside a schedule window must reuse the automatic readiness gate."
    )

    let checkActive = try section(
        scheduleManager,
        from: "func checkActiveSchedule()",
        to: "private func startCountdownTimer()"
    )
    try requireContains(
        checkActive,
        "activateSchedulesIfReady(foundActiveSchedules)",
        "Automatic schedule windows must activate only through the readiness gate."
    )
    try require(
        !checkActive.contains("blockEnforcementManager?.activateSchedule(foundActiveSchedule)"),
        "Leftover unused activateSchedule stays deleted. Automatic schedule windows stay on activateSchedulesIfReady."
    )
    let enforcement = try source("ReFocus/Core/Managers/BlockEnforcementManager.swift")
    try require(
        !enforcement.contains("func activateSchedule(_ schedule: FocusSchedule)"),
        "Leftover unused activateSchedule stays deleted. Live schedule start stays activateSchedules."
    )
    try requireContains(
        enforcement,
        "func activateSchedules(_ schedules: [FocusSchedule])",
        "Live schedule start stays activateSchedules."
    )

    let manualStart = try section(
        scheduleManager,
        from: "private func startManualSchedule",
        to: "private func recordScheduleProofTestReceipt"
    )
    try requireContains(
        manualStart,
        "activateSchedulesIfReady([schedule])",
        "Manual and proof-test schedule starts must also use the manager-level readiness gate."
    )

    let readiness = try section(
        scheduleManager,
        from: "private func scheduleActivationRefusal(for schedule: FocusSchedule)",
        to: "private func scheduleHasProtectionTargets"
    )
    try requireContains(
        readiness,
        "SafariContentBlockerManager.shared.isEnabled",
        "iOS automatic website schedules must refuse when Safari blocking is off."
    )
    try requireContains(
        readiness,
        "blockEnforcementManager?.isScreenTimeAuthorized ?? false",
        "iOS automatic app schedules must refuse when Screen Time authorization is missing."
    )
    try requireContains(
        readiness,
        "NetworkExtensionManager.shared.isEnabled",
        "Mac automatic website schedules must refuse when Mac blocking is off."
    )
    try requireContains(
        readiness,
        "NetworkExtensionManager.shared.activationFailureNeedsSignedBuild",
        "Mac automatic website schedules must identify unsigned/ad-hoc builds as a signed app problem."
    )

    try requireContains(
        scheduleList,
        "scheduleManager.lastScheduleActivationRefusal",
        "Schedule UI must surface manager-level automatic start refusal instead of hiding missed protection."
    )

    try requireContains(
        scheduleContract,
        "activateSchedulesIfReady(foundActiveSchedules)",
        "The existing schedule enforcement contract must protect the manager-level readiness gate."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Schedule Automatic Platform Readiness",
            "Ledgers must record the automatic schedule platform readiness audit."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/9cfe454c-db82-4c48-a982-5559636c4eac",
        "Mobbin references must cite the inspected Opal schedule setup reference."
    )

    print("Schedule automatic platform readiness verified: app-launch, recurring, manual, and proof-test schedule starts refuse unsafe local setup states before claiming protection.")
} catch {
    let message = "Schedule automatic platform readiness verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
