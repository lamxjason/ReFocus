import Foundation

enum ProtectionSupportReportContractError: Error, CustomStringConvertible {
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
        throw ProtectionSupportReportContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionSupportReportContractError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("@State private var diagnosticsReportCopiedAt: Date?") &&
        settings.contains("private var diagnosticsReportCopiedText: String"),
    "Protection diagnostics must track when the support report was copied and show user-visible confirmation."
)

try require(
    settings.contains("private var protectionSupportReportPanel: some View") &&
        settings.contains("\"Support\"") &&
        settings.contains("\"Share a blocking summary. Local app choices stay private.\"") &&
        settings.contains("\"Copy summary\"") &&
        settings.contains("\"Share summary\"") &&
        settings.contains("copyProtectionSupportReport()"),
    "Protection setup help must expose a simple Support panel with copy/share summary actions."
)

try require(
    settings.contains("private var protectionSupportReport: String") &&
        settings.contains("ReFocus Protection Support Report") &&
        settings.contains("Plan:") &&
        settings.contains("Account:") &&
        settings.contains("Account updates:") &&
        settings.contains("Saved sites:") &&
        settings.contains("Mac and iPhone:") &&
        settings.contains("Next steps:"),
    "The support report must generate a structured account, sync, policy, device, and recovery summary."
)

try require(
    settings.contains("#if os(iOS)") &&
        settings.contains("UIPasteboard.general.string = text") &&
        settings.contains("#elseif os(macOS)") &&
        settings.contains("NSPasteboard.general") &&
        settings.contains("setString(text, forType: .string)"),
    "The support report must copy through iOS and macOS pasteboard APIs."
)

try require(
    settings.contains("App choices: chosen on each device") &&
        settings.contains("Saved data: sites, focus timer, routines, schedules, settings, activity") &&
        settings.contains("Blocking: \\(supportReportPlatformBlockingStatus)"),
    "The support summary must preserve the local app-choice boundary and blocking status instead of dumping vague diagnostics."
)

try require(
    mobbinReferences.contains("Protection Opal Calm Help Summary Language") &&
        mobbinReferences.contains("https://mobbin.com/screens/7836b32b-ea78-47b8-a249-76b75a6598b8") &&
        mobbinReferences.contains("https://mobbin.com/screens/f30dfd90-45e7-490a-87ae-099f9a256973") &&
        mobbinReferences.contains("https://mobbin.com/screens/25c2a0ce-0847-4cb3-976c-b3c0a3b367b4") &&
        mobbinReferences.contains("https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b"),
    "MOBBIN_REFERENCES.md must record the Opal/Calm support-summary references used for this slice."
)

try require(
    developmentStatus.contains("Protection Opal Calm Help Summary Language") &&
        developmentStatus.contains("VerifyProtectionSupportReportContract.swift") &&
        developmentStatus.contains("Share a blocking summary. Local app choices stay private."),
    "DEVELOPMENT_STATUS.md must record the Opal/Calm support-summary implementation and verifier."
)

try require(
    designQA.contains("Protection Opal Calm Help Summary Language") &&
        designQA.contains("VerifyProtectionSupportReportContract.swift") &&
        designQA.contains("Share a blocking summary. Local app choices stay private.") &&
        designQA.contains("Opal") &&
        designQA.contains("Calm"),
    "DESIGN_QA.md must record design QA and Opal/Calm rationale for the support summary."
)

print("Protection Support Report verified: support summary copy/share language is simple, Opal/Calm-referenced, and still exports account, sync, device, policy, platform, and recovery state.")
