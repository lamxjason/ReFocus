import Foundation

enum StartActionTimerIconContractError: Error, CustomStringConvertible {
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
        throw StartActionTimerIconContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw StartActionTimerIconContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), message)
}

do {
    let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
    let focusModes = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
    let schedules = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let iPadFocus = try source("ReFocus/Features/Timer/IPadFocusSessionContext.swift")
    let design = try source("DESIGN.md")
    let websiteActionContract = try source("Tools/Sync/VerifyWebsiteActionIconographyParityContract.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(iconography, "static let focus = \"timer\"", "Focus tab must use the native timer cue.")
    try requireContains(iconography, "static let focusStart = \"timer\"", "Website start-focus actions must use the native timer cue.")
    try requireContains(focusModes, "Label(\"Start Focus\", systemImage: ReFocusIconography.Tab.focus)", "Routine handoff must use the named timer cue for Start Focus.")
    try requireContains(schedules, "return ReFocusIconography.Tab.focus", "Schedule handoff must use the named timer cue once Start Now is actually available.")
    try requireContains(schedules, "Label(schedulePrimaryActionTitle(for: recentlyAppliedSchedule), systemImage: schedulePrimaryActionIcon(for: recentlyAppliedSchedule))", "Schedule handoff must use the state-derived primary action label and icon.")
    try requireContains(
        websiteList,
        "return ReFocusIconography.Website.focusStart",
        "iOS Websites saved-row action must use the named start-focus icon once local website blocking setup is ready."
    )
    try requireContains(macWebsites, "return ReFocusIconography.Website.focusStart", "macOS Websites saved-row action must use the named timer cue once Mac blocking is ready.")
    try requireContains(websiteActionContract, "static let focusStart = \\\"timer\\\"", "Website action parity contract must lock the timer start-focus cue.")

    for auditedSource in [focusModes, schedules, websiteList, macWebsites, iconography, iPadFocus] {
        try requireNotContains(auditedSource, "\"play.fill\"", "Visible start-focus surfaces must not regress to a media play icon.")
    }

    try requireContains(
        iPadFocus,
        "title: FocusStartRoutePlanner.startTitle(for: iPadStartRoute)",
        "iPad Start must use the live start verb, not a play icon."
    )
    try requireContains(
        design,
        "No play icon on Start.",
        "DESIGN.md must keep Start as a verb."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Start Action Timer Icon Reset", "All ledgers must record the start-action timer icon reset.")
    }

    try requireContains(mobbinReferences, "https://mobbin.com/screens/8001d3fd-d197-473b-a062-648fbf47aed8", "Mobbin references must cite the fresh Opal focus setup reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2", "Mobbin references must cite the fresh WhatsApp linked-device reference.")
    try requireContains(physicalQA, "does **not** prove StoreKit sandbox purchase", "Physical QA must preserve the runtime-proof boundary.")

    print("Start action timer icon verified: visible Start Focus/Start Now actions use the same timer cue as Focus, media-play icons stay out of audited start paths, and Mobbin/QA ledgers are current.")
} catch {
    let message = "Start action timer icon verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
