import Foundation

enum ResidualProofLanguageCleanupError: Error, CustomStringConvertible {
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
        throw ResidualProofLanguageCleanupError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ResidualProofLanguageCleanupError.missingContract(message)
    }
}

do {
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let stats = try source("ReFocus/Features/Stats/StatsView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let schedules = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let family = try source("ReFocus/Features/Social/FamilyPlanView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        !websites.contains("ReFocus will update this list across devices when realtime is ready") &&
            websites.contains("Saved here. Retry for \\(otherDeviceShortTitle).") &&
            websites.contains("Saving sites.") &&
            websites.contains("Open ReFocus on \\(otherDeviceShortTitle)."),
        "Websites signed-in recovery copy must use direct save/open/retry states, not passive realtime-ready copy."
    )

    try require(
        !stats.contains("All-device progress is ready") &&
            !stats.contains("All-device progress is synced") &&
            stats.contains("Mac and iPhone are synced"),
        "Activity progress sync title must name Mac and iPhone without using generic ready language."
    )

    try require(
        !settings.contains("Pair another device before treating website sync as cross-device ready.") &&
            !settings.contains("ready to sync.") &&
            !settings.contains("Sync is ready. Add a website to block next.") &&
            !settings.contains("sites will sync when the account is ready.") &&
            !settings.contains("setup checks ready") &&
            !settings.contains("Screen Time \\(blockEnforcementManager.isScreenTimeAuthorized ? \"ready\"") &&
            !settings.contains("Accessibility \\(macAppBlocker.hasAccessibilityPermission ? \"ready\"") &&
            !settings.contains("is ready. Open") &&
            settings.contains("Saved sites are on Mac and iPhone.") &&
            settings.contains("Saved here. Open ReFocus on \\(connectedDevicesOtherDeviceLabel).") &&
            settings.contains("Add sites once.") &&
            settings.contains("setup checks set") &&
            settings.contains("Screen Time \\(blockEnforcementManager.isScreenTimeAuthorized ? \"authorized\"") &&
            settings.contains("Accessibility \\(macAppBlocker.hasAccessibilityPermission ? \"allowed\""),
        "Settings pairing detail must use saved/open language instead of cross-device ready."
    )

    try require(
        !settings.contains("Ready to copy") &&
            !settings.contains("Attempt ready to copy") &&
            !settings.contains("\"Ready steps: \\(syncHealthReadyCount)/\\(syncHealthTotalCount)\"") &&
            !settings.contains("\"Ready steps: \\(runtimeProofAttemptReadinessText)\"") &&
            !settings.contains("readiness checks on \\(supportReportPlatform)") &&
            !settings.contains("title: \"Sites ready\"") &&
            !settings.contains("ready on Mac and iPhone.") &&
            !settings.contains("ready on iPhone.") &&
            !settings.contains("ready on Mac.") &&
            !settings.contains("diagnosticsReadyCount == diagnosticsTotalCount ? \"Ready\" : \"Not ready\"") &&
            !settings.contains("if websitePolicyProofIsReady { return \"Ready\" }") &&
            !settings.contains("return \"Device setup\"") &&
            !settings.contains("return \"Setup summary\"") &&
            settings.contains("Copy when needed") &&
            settings.contains("Copy summary") &&
            settings.contains("\"Setup checks: \\(syncHealthReadyCount)/\\(syncHealthTotalCount)\"") &&
            settings.contains("\"Setup checks: \\(runtimeProofAttemptReadinessText)\"") &&
            settings.contains("setup checks on \\(supportReportPlatform)") &&
            settings.contains("title: \"Sites saved\"") &&
            settings.contains("saved on Mac and iPhone.") &&
            settings.contains("saved on iPhone.") &&
            settings.contains("saved on Mac.") &&
            settings.contains("diagnosticsReadyCount == diagnosticsTotalCount ? \"All set\" : \"Needs check\"") &&
            settings.contains("if websitePolicyProofIsReady { return \"Saved\" }") &&
            settings.contains("return \"Device check\"") &&
            settings.contains("return \"Blocking summary\""),
        "Settings support/report copy must avoid generic ready labels and use saved/setup-check language."
    )

    let guardTimes = try source("ReFocus/Features/RegretPrevention/RegretWindowsSettingsView.swift")
    try require(
        !guardTimes.contains("Extra blocks are ready.") &&
            !guardTimes.contains("Text(regretManager.isProtectionActive ? \"Blocking now\" : \"Ready\")") &&
            guardTimes.contains("Extra blocks are set.") &&
            guardTimes.contains("Text(regretManager.isProtectionActive ? \"Blocking now\" : \"Set\")"),
        "Guard times must say set, not ready, before a guard window is actively blocking."
    )

    try require(
            !schedules.contains("Screen Time and Safari Content Blocker are ready for signed-device schedule proof.") &&
            !schedules.contains("Mac app control and Network Filter are ready for signed-device schedule proof.") &&
            !schedules.contains("Schedules are ready on this account.") &&
            !schedules.contains("Saved sites are ready on \\(schedulePairedDeviceTitle).") &&
            schedules.contains("status: isReady ? \"Ready\" : \"Set up\"") &&
            schedules.contains("Screen Time and Safari are prepared for this schedule.") &&
            schedules.contains("Mac is prepared for these saved sites."),
        "Schedule activation platform details must say prepared for proof, without claiming signed-device schedule proof is done."
    )

    try require(
            !macFocus.contains("Saved sites are ready.") &&
            !macFocus.contains("Mac apps are ready.") &&
            !macFocus.contains("Saved sites selected.") &&
            !macFocus.contains("Mac apps selected.") &&
            macFocus.contains("macStartBlockingPhrase(activeText: \"Blocking on Mac. Saved for iPhone.\", inactiveText: \"Start Focus to block here. Saved for iPhone.\")") &&
            macFocus.contains("macStartBlockingPhrase(activeText: \"Sites blocking. Apps stay on Mac.\", inactiveText: \"Start Focus to block here. Apps stay on Mac.\")") &&
            macFocus.contains("Apps stay on Mac."),
        "Mac Focus hero selected-blocker copy must avoid ready language, reserve blocking language for active Focus, and use Start Focus copy before live blocking proof."
    )

    try require(
        !family.contains("will be blocked for the selected duration.") &&
            family.contains("ReFocus prepares the trusted lock for the selected duration; their device still has to prove blocking."),
        "Family lock request copy must not promise another member's device will block before acceptance and device proof."
    )

    try require(
        developmentStatus.contains("Residual Proof Language Cleanup") &&
            developmentStatus.contains("VerifyResidualProofLanguageCleanupContract.swift"),
        "DEVELOPMENT_STATUS.md must record the residual proof-language cleanup verifier."
    )

    try require(
        designQA.contains("Residual Proof Language Cleanup") &&
            designQA.contains("VerifyResidualProofLanguageCleanupContract.swift"),
        "DESIGN_QA.md must record the residual proof-language cleanup pass."
    )

    try require(
        mobbinReferences.contains("Residual Proof Language Cleanup") &&
            mobbinReferences.contains("Last-mile trust copy should choose synced, prepared, or proven instead of generic ready/blocked promises."),
        "MOBBIN_REFERENCES.md must record the residual proof-language cleanup references."
    )

    try require(
        physicalQA.contains("Residual proof language cleanup") &&
            physicalQA.contains("VerifyResidualProofLanguageCleanupContract.swift"),
        "PHYSICAL_DEVICE_QA.md must record that this pass is source/copy proof only."
    )

    print("Residual proof language cleanup verified: remaining high-risk ready/blocked copy uses direct saved/open/prepared states without overclaiming runtime proof.")
} catch {
    let message = "Residual proof language cleanup verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
