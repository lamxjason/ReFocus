import Foundation

enum MacWebsiteEnforcementTruthContractError: Error, CustomStringConvertible {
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
        throw MacWebsiteEnforcementTruthContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacWebsiteEnforcementTruthContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken) else {
        throw MacWebsiteEnforcementTruthContractError.missingContract("Missing section start: \(startToken)")
    }

    guard let end = text[start.upperBound...].range(of: endToken) else {
        throw MacWebsiteEnforcementTruthContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(text[start.lowerBound..<end.lowerBound])
}

do {
    let enforcement = try source("ReFocus/Core/Managers/BlockEnforcementManager.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    let startBody = try section(
        enforcement,
        from: "func startEnforcement()",
        to: "func stopEnforcement()"
    )
    let accountabilityBody = try section(
        enforcement,
        from: "func activateAccountability()",
        to: "func deactivateAccountability()"
    )
    let scheduleBody = try section(
        enforcement,
        from: "func activateSchedule(_ schedule: FocusSchedule)",
        to: "func deactivateSchedule()"
    )

    try require(
        !startBody.contains("isEnforcing = true\n        enforcementError = nil\n\n        #if os(iOS)"),
        "startEnforcement must not mark the whole session enforcing before macOS website blocking has actually been accepted."
    )
    try requireContains(
        startBody,
        "let requestedWebsiteDomains = websiteSyncManager.domains.union(activeTimerWebsiteDomains).union(activeScheduleWebsiteDomains)",
        "macOS start must compute requested website domains before the session-gated activeWebsiteDomains guard can hide them."
    )
    try requireContains(
        startBody,
        "let didEnableWebsites = await networkExtensionManager.enableFilterAndWait(domains: requestedWebsiteDomains, blockingIsActive: true)",
        "macOS start must wait for the Network Filter result before treating website blocking as active."
    )
    try requireContains(
        startBody,
        "let shouldKeepEnforcing = didEnableWebsites || hasMacAppTargets",
        "macOS start must only remain enforcing when websites were accepted or local app blocking has real targets."
    )
    try requireContains(
        startBody,
        "isEnforcing = shouldKeepEnforcing",
        "macOS start must derive the visible enforcing state from accepted blockers, not intent."
    )
    try requireContains(
        startBody,
        "enforcementError = networkExtensionManager.error",
        "macOS start must surface the filter error when website activation fails."
    )
    try requireContains(
        startBody,
        "networkExtensionManager.disableFilter()",
        "macOS start must clear active website policy when filter activation fails and no local app blocking remains."
    )

    try requireContains(
        accountabilityBody,
        "let requestedWebsiteDomains = websiteSyncManager.domains",
        "macOS accountability must compute requested websites before the session-gated activeWebsiteDomains guard can hide them."
    )
    try requireContains(
        accountabilityBody,
        "let didEnableWebsites = await networkExtensionManager.enableFilterAndWait(domains: requestedWebsiteDomains, blockingIsActive: true)",
        "macOS accountability must wait for the Network Filter result before claiming website protection."
    )
    try requireContains(
        accountabilityBody,
        "let shouldKeepEnforcing = didEnableWebsites || hasMacAppTargets",
        "macOS accountability must only remain enforcing when websites were accepted or local app blocking has real targets."
    )
    try requireContains(
        accountabilityBody,
        "networkExtensionManager.disableFilter()",
        "macOS accountability must clear active website policy when filter activation fails and no local app blocking remains."
    )

    try requireContains(
        scheduleBody,
        "let requestedWebsiteDomains = websiteSyncManager.domains.union(activeTimerWebsiteDomains).union(activeScheduleWebsiteDomains)",
        "macOS schedules must compute requested websites before the session-gated activeWebsiteDomains guard can hide them."
    )
    try requireContains(
        scheduleBody,
        "let didEnableWebsites = await networkExtensionManager.enableFilterAndWait(domains: requestedWebsiteDomains, blockingIsActive: true)",
        "macOS schedules must wait for the Network Filter result before claiming website protection."
    )
    try requireContains(
        scheduleBody,
        "let shouldKeepEnforcing = didEnableWebsites || hasMacAppTargets",
        "macOS schedules must only remain enforcing when websites were accepted or local app blocking has real targets."
    )
    try requireContains(
        scheduleBody,
        "networkExtensionManager.disableFilter()",
        "macOS schedules must clear active website policy when filter activation fails and no local app blocking remains."
    )

    for ledger in [developmentStatus, designQA, physicalQA] {
        try requireContains(
            ledger,
            "Mac Website Enforcement Truth",
            "Development, design, and physical QA ledgers must record the enforcement truth guard."
        )
        try requireContains(
            ledger,
            "Mac Schedule Accountability Enforcement Truth",
            "Development, design, and physical QA ledgers must record the schedule/accountability enforcement truth guard."
        )
    }

    try requireContains(
        mobbinReferences,
        "Mac Website Enforcement Truth",
        "Mobbin references must record the enforcement truth guard."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/76948985-3cad-4966-9c1c-5575abc656e0",
        "Mobbin references must cite the inspected Opal setup prerequisite screen."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin references must cite the inspected WhatsApp linked-devices screen."
    )
    try requireContains(
        mobbinReferences,
        "Mac Schedule Accountability Enforcement Truth",
        "Mobbin references must record the schedule/accountability extension of the enforcement truth guard."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7",
        "Mobbin references must cite the inspected Opal setup prerequisite screen for schedule/accountability truth."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f",
        "Mobbin references must cite the inspected WhatsApp device-status screen for schedule/accountability truth."
    )

    print("Mac website enforcement truth verified: macOS only shows enforcing after accepted website filtering or real local app blocking across Focus, schedules, and accountability, and failed filters clear active website policy.")
} catch {
    let message = "Mac website enforcement truth verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
