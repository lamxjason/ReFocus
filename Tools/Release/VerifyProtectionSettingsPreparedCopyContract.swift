import Foundation

enum ProtectionSettingsPreparedCopyError: Error, CustomStringConvertible {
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
        throw ProtectionSettingsPreparedCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionSettingsPreparedCopyError.missingContract(message)
    }
}

do {
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        !blocksOverview.contains("before calling Mac and iPhone protection ready") &&
            !blocksOverview.contains("Ready to upload once realtime and device registration finish.") &&
            !blocksOverview.contains("will be blocked during focus sessions."),
        "Protection overview must not call paired-device protection ready or selected targets blocked before runtime proof."
    )

    try require(
            blocksOverview.contains("Saved on iPhone.") &&
            blocksOverview.contains("Saved sites on Mac and iPhone. Apps stay on each device.") &&
            !blocksOverview.contains("value: \"Mac and iPhone\"") &&
            !blocksOverview.contains("private var appsScopeStrip: some View") &&
            !blocksOverview.contains("private var appsIconPreviewCard: some View") &&
            !blocksOverview.contains("private var sharedWebsiteBoundaryRow: some View") &&
            blocksOverview.contains("Use the same account on Mac and iPhone.") &&
            blocksOverview.contains("Tap Sync.") &&
            blocksOverview.contains("Websites checked") &&
            !blocksOverview.contains("Apps are local. Websites can be shared."),
        "Protection overview must frame configured targets as device-local and solo sync as unfinished until paired proof exists."
    )

    try require(
        !settings.contains("Screen Time permission is ready for local app/category shields.") &&
            !settings.contains("Accessibility permission is ready to close blocked apps.") &&
            !settings.contains("Safari Content Blocker is enabled for synced website domains.") &&
            !settings.contains("iPhone can block the apps you choose.") &&
            !settings.contains("Mac can close the apps you choose.") &&
            !settings.contains("Mac can block saved websites during Focus.") &&
            !settings.contains("status: blockEnforcementManager.isScreenTimeAuthorized ? \"Ready\" : \"Permission\"") &&
            !settings.contains("status: macAppBlocker.hasAccessibilityPermission ? \"Ready\" : \"Permission\"") &&
            !settings.contains("ready for synced enforcement."),
        "Settings readiness rows must not turn permissions or saved domains into proven blocking readiness."
    )

    try require(
            settings.contains("Screen Time is on for the apps you choose.") &&
            settings.contains("Safari is turned on for saved websites.") &&
            settings.contains("Accessibility is on for the apps you choose.") &&
            settings.contains("The signed website filter is on for saved websites.") &&
            settings.contains("status: blockEnforcementManager.isScreenTimeAuthorized ? \"On\" : \"Permission\"") &&
            settings.contains("status: macAppBlocker.hasAccessibilityPermission ? \"On\" : \"Permission\"") &&
            settings.contains("return \"Saved on \\(connectedDevicesCurrentDeviceNoun).\"") &&
            !settings.contains("saved on this device."),
        "Settings readiness rows must use plain on/saved copy without claiming signed-device runtime blocking is already proven."
    )

    try require(
        developmentStatus.contains("Protection Settings Prepared Copy") &&
            developmentStatus.contains("VerifyProtectionSettingsPreparedCopyContract.swift"),
        "DEVELOPMENT_STATUS.md must record the protection/settings prepared-copy verifier."
    )

    try require(
        designQA.contains("Protection Settings Prepared Copy") &&
            designQA.contains("VerifyProtectionSettingsPreparedCopyContract.swift"),
        "DESIGN_QA.md must record the protection/settings prepared-copy pass."
    )

    try require(
        mobbinReferences.contains("Protection Settings Prepared Copy") &&
            mobbinReferences.contains("Permission and policy setup are prepared evidence, not blocking proof."),
        "MOBBIN_REFERENCES.md must record the protection/settings prepared-copy references."
    )

    try require(
        physicalQA.contains("Protection settings prepared copy") &&
            physicalQA.contains("VerifyProtectionSettingsPreparedCopyContract.swift"),
        "PHYSICAL_DEVICE_QA.md must record that this pass is source/copy proof, not real blocking proof."
    )

    print("Protection settings prepared copy verified: overview and Settings use prepared/proof copy until runtime blocking is validated.")
} catch {
    let message = "Protection settings prepared copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
