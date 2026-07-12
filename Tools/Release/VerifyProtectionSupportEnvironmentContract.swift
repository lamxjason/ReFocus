import Foundation

enum ProtectionSupportEnvironmentContractError: Error, CustomStringConvertible {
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
        throw ProtectionSupportEnvironmentContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionSupportEnvironmentContractError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("private var supportEnvironmentSnapshotPanel: some View") &&
        settings.contains("Text(\"Device\")") &&
        settings.contains("supportEnvironmentMetric("),
    "Protection support must show a simple visible Device panel inside the support report panel."
)

try require(
    settings.contains("private var supportAppVersionText: String") &&
        settings.contains("CFBundleShortVersionString") &&
        settings.contains("CFBundleVersion"),
    "Support metadata must include app version and build from the bundle."
)

try require(
    settings.contains("private var supportOSVersionText: String") &&
        settings.contains("ProcessInfo.processInfo.operatingSystemVersionString"),
    "Support metadata must include OS version details."
)

try require(
    settings.contains("private var supportDeviceNameText: String") &&
        settings.contains("private var supportDeviceModelText: String") &&
        settings.contains("#if os(iOS)") &&
        settings.contains("UIDevice.current.name") &&
        settings.contains("UIDevice.current.model") &&
        settings.contains("#elseif os(macOS)") &&
        settings.contains("Host.current().localizedName"),
    "Support metadata must include cross-platform device name/model details."
)

try require(
    settings.contains("private var supportCurrentDeviceIdentifier: String") &&
        settings.contains("deviceRegistry.currentDevice") &&
        settings.contains("device.deviceId"),
    "Support metadata must include the current registered device identifier when available."
)

try require(
    settings.contains("\"App version: \\(supportAppVersionText)\"") &&
        settings.contains("\"OS version: \\(supportOSVersionText)\"") &&
        settings.contains("\"Device name: \\(supportDeviceNameText)\"") &&
        settings.contains("\"Device model: \\(supportDeviceModelText)\"") &&
        settings.contains("\"Current device id: \\(supportReportDeviceIdentifierLine)\""),
    "The support report must include app, OS, device, model, and current device id lines."
)

try require(
    mobbinReferences.contains("Protection Support Environment") &&
        mobbinReferences.contains("Starlink") &&
        mobbinReferences.contains("Sonos") &&
        mobbinReferences.contains("Craft") &&
        mobbinReferences.contains("Things 3") &&
        mobbinReferences.contains("Tailscale"),
    "MOBBIN_REFERENCES.md must record Mobbin-backed environment/device diagnostic references."
)

try require(
    developmentStatus.contains("Protection Support Environment") &&
        developmentStatus.contains("VerifyProtectionSupportEnvironmentContract.swift") &&
        developmentStatus.contains("Device"),
    "DEVELOPMENT_STATUS.md must record the Protection Support Environment implementation and verifier."
)

try require(
    designQA.contains("Protection Support Environment") &&
        designQA.contains("VerifyProtectionSupportEnvironmentContract.swift") &&
        designQA.contains("Starlink") &&
        designQA.contains("Sonos") &&
        designQA.contains("Tailscale"),
    "DESIGN_QA.md must record design QA and Mobbin rationale for support environment metadata."
)

print("Protection Support Environment verified: diagnostics includes visible and reportable app, OS, device, model, and device-id metadata with Mobbin and ledger proof.")
