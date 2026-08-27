import Foundation

enum StartPreflightPreparedCopyError: Error, CustomStringConvertible {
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
        throw StartPreflightPreparedCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw StartPreflightPreparedCopyError.missingContract(message)
    }
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let focusStartContract = try source("Tools/Sync/VerifyFocusStartSyncReadinessContract.swift")
    let macStartContract = try source("Tools/Sync/VerifyMacFocusStartReadinessContract.swift")
    let opalCalmStartContract = try source("Tools/Sync/VerifyFocusStartOpalCalmStartLanguageContract.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        !focus.contains("\"Ready when your blocklist is.\"") &&
            !focus.contains("\"Ready to block\"") &&
            !focus.contains("\"Ready for the next focus block\"") &&
            !focus.contains("Everything needed for this start path is ready.") &&
            !focus.contains("website\\(activeSessionWebsiteDomains.count == 1 ? \"\" : \"s\") ready.") &&
            !focus.contains("Pair the other device before calling Mac and iPhone browser protection ready."),
        "iOS Focus start surface must say prepared/selected/proven instead of broad ready-to-block language before runtime proof."
    )

    try require(
            focus.contains("FocusIdleView(") &&
            focus.contains("Text(remainingTimeString)") &&
            !focus.contains("Text(focusHeroLine)") &&
            !focus.contains("Text(\"Block together\")") &&
            !focus.contains("Text(\"Add a site once. Use it on Mac and iPhone.\")") &&
            !focus.contains("ReFocusSharedListObject(size: 132, tone: .idle)") &&
            !focus.contains("return \"All set to start.\"") &&
            focus.contains("iPhoneFocusStartActionTitle") &&
            focus.contains("FocusStartRoutePlanner.startTitle(for: focusStartRoute)") &&
            focus.contains("EmptyProtectionStartSheet(") &&
            !focus.contains(".confirmationDialog(\n            \"Start without blocking?\"") &&
            !focus.contains("Sites saved here") &&
            !focus.contains("Websites did not save") &&
            !focus.contains("private var pairedDeviceStatusTitle: String") &&
            focus.contains("FocusBlockersRowPlanner.row(") &&
            !focus.contains("private var focusHeroSiteLabel: String") &&
            !focus.contains("return \"Saved for Mac and iPhone.\"") &&
            !focus.contains("Saved sites on Mac and iPhone.") &&
            !focus.contains("Choose iPhone apps or shared websites before starting."),
        "iOS Focus start surface must stay on the live idle instrument and must not remount leftover preflight Mac-and-iPhone copy."
    )

    try require(
        !macFocus.contains("Text(isTimerActive ? \"Enforcing now\" : \"Ready\")") &&
            !macFocus.contains("\"Ready to block\"") &&
            !macFocus.contains("\"Ready for the next focus block\"") &&
            !macFocus.contains("Mac app blocking, website filtering, sync, and lock state are ready.") &&
            !macFocus.contains("ready for this start.") &&
            !macFocus.contains("Pair iPhone before calling cross-device browser protection ready."),
        "Mac Focus start surface must not call preflight or cross-device protection ready before runtime proof."
    )

    try require(
            macFocus.contains("FocusIdleView(") &&
            macFocus.contains("FocusStartRoutePlanner.startTitle(for: macStartRoute)") &&
            macFocus.contains("EmptyProtectionStartSheet(") &&
            !macFocus.contains("return isTimerActive ? \"Blocking now\" : \"Ready\"") &&
            !macFocus.contains("localAppsLabel: \"Mac apps\"") &&
            !macFocus.contains(".confirmationDialog(\n            \"Start without blocking?\"") &&
            !macFocus.contains("private var macProtectionPreflightPanel: some View") &&
            !macFocus.contains("private var blockTogetherCard: some View") &&
            !macFocus.contains("Open ReFocus on iPhone."),
        "Mac Focus start must stay on the live idle instrument and must not remount leftover preflight or together-card chrome."
    )

    try require(
        focusStartContract.contains("repair details stay hidden") &&
            macStartContract.contains("live idle instrument") &&
            opalCalmStartContract.contains("Focus Start Opal Calm Session Language"),
        "Existing start-readiness contracts must guard the simplified prepared-copy start summaries."
    )

    try require(
        developmentStatus.contains("Focus Start Opal Calm Session Language") &&
            developmentStatus.contains("VerifyStartPreflightPreparedCopyContract.swift") &&
            developmentStatus.contains("using only Opal and Calm wording/design language"),
        "DEVELOPMENT_STATUS.md must record the Opal/Calm start verifier."
    )

    try require(
        designQA.contains("Focus Start Opal Calm Session Language") &&
            designQA.contains("VerifyStartPreflightPreparedCopyContract.swift") &&
            designQA.contains("Current direction: only Opal and Calm wording/design language was used for this pass."),
        "DESIGN_QA.md must record the Opal/Calm start verifier."
    )

    try require(
        mobbinReferences.contains("Focus Start Opal Calm Session Language") &&
            mobbinReferences.contains("https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365") &&
            mobbinReferences.contains("https://mobbin.com/screens/642c1c8a-90b9-4ebd-ae3c-f8163dca2aa5"),
        "MOBBIN_REFERENCES.md must record the Opal/Calm start references."
    )

    print("Start repair-only copy verified: iOS and Mac start surfaces stay simple and reserve proof language for runtime evidence.")
} catch {
    let message = "Start preflight prepared copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
