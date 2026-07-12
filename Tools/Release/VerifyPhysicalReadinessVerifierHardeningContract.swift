import Foundation

enum PhysicalReadinessVerifierHardeningError: Error, CustomStringConvertible {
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
        throw PhysicalReadinessVerifierHardeningError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PhysicalReadinessVerifierHardeningError.missingContract(message)
    }
}

do {
    let readiness = try source("Tools/Devices/VerifyPhysicalDeviceReadiness.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        readiness.contains(#""-showBuildSettings""#) &&
            readiness.contains("func makeTemporaryXcodeSourceCopy()") &&
            readiness.contains("refocus-physical-readiness.XXXXXX") &&
            readiness.contains(#"let preferredCopyTool = "/usr/bin/ditto""#) &&
            readiness.contains(#"let fallbackCopyTool = "/usr/bin/rsync""#) &&
            readiness.contains(#"["--norsrc", sourceURL.path, destinationURL.path]"#) &&
            readiness.contains("currentDirectory: buildSettingsWorkingDirectory") &&
            readiness.contains("temp-copy 120s timeout/window") &&
            readiness.contains("using temp source copy"),
        "Physical readiness verifier must inspect generic signing settings from a temp source copy before failing, preferring ditto over rsync to avoid copy hangs."
    )

    try require(
        readiness.contains("func localProvisioningProfileURLs()") &&
            readiness.contains("Checking local provisioning profiles") &&
            readiness.contains("Apple provisioning profiles") &&
            readiness.contains("Automatic Signing should create profiles for ReFocus, ReFocusContentBlocker, ReFocusDeviceMonitor, and ReFocusNetworkFilter.") &&
            readiness.contains("0. Finish local signing setup:") &&
            readiness.contains("Create or download an Apple Development certificate.") &&
            readiness.contains("Let Automatic Signing create development provisioning profiles for the app and extensions."),
        "Physical readiness verifier must name the provisioning-profile cache and print concrete Apple signing setup steps before physical proof."
    )

    try require(
        settings.contains(#"return "\(device.deviceName) checked in.""#) &&
            !settings.contains(#"""
        if let device = connectedDevicesRecentExpectedOtherDevice {
            return "\(connectedDevicesOtherDeviceLabel) is connected."
        }
"""#),
        "Connected-device copy must use the actual recent device name and must not bind an unused device."
    )

    try require(
        developmentStatus.contains("Physical Readiness Verifier Hardening") &&
            developmentStatus.contains("VerifyPhysicalReadinessVerifierHardeningContract.swift"),
        "DEVELOPMENT_STATUS.md must record the physical readiness verifier hardening pass."
    )

    try require(
        designQA.contains("Physical Readiness Verifier Hardening") &&
            designQA.contains("VerifyPhysicalReadinessVerifierHardeningContract.swift"),
        "DESIGN_QA.md must record the physical readiness verifier hardening pass."
    )

    try require(
        mobbinReferences.contains("Physical Readiness Verifier Hardening") &&
            mobbinReferences.contains("https://mobbin.com/screens/c6865a3b-78bb-4123-86ee-64ec3fe264c3"),
        "MOBBIN_REFERENCES.md must record the setup-status reference used for this pass."
    )

    try require(
        physicalQA.contains("Physical Readiness Verifier Hardening") &&
            physicalQA.contains("Generic iOS signing build settings now uses the temp-copy Xcode source path"),
        "PHYSICAL_DEVICE_QA.md must record the narrowed physical-readiness gate."
    )

    print("Physical readiness verifier hardening verified: generic signing inspection is less brittle, connected-device copy uses the device name, and the physical proof boundary remains explicit.")
} catch {
    let message = "Physical readiness verifier hardening failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
