import Foundation

enum ProtectionSupportPrivacyExportContractError: Error, CustomStringConvertible {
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
        throw ProtectionSupportPrivacyExportContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionSupportPrivacyExportContractError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("@State private var supportReportIncludesDeviceIdentifiers = false") &&
        settings.contains("@State private var supportIdentifierCopiedAt: Date?"),
    "Protection support export must default to redacted identifiers and track support-id copy confirmation."
)

try require(
    settings.contains("private var supportReportPrivacyPanel: some View") &&
        settings.contains("\"Privacy\"") &&
        settings.contains("\"Support ID\"") &&
        settings.contains("\"Copy ID\"") &&
        settings.contains("\"Include device IDs\"") &&
        settings.contains("\"The summary hides device IDs by default. Add them only if support asks.\"") &&
        settings.contains("\"Adds device IDs to the summary.\""),
    "Protection support must expose a calm privacy row with support ID and explicit device-ID opt-in."
)

try require(
    settings.contains("private var supportPublicIdentifier: String") &&
        settings.contains("private func stableSupportHash(_ value: String) -> String") &&
        settings.contains("private var supportReportDeviceIdentifierLine: String") &&
        settings.contains("supportReportIncludesDeviceIdentifiers ? supportCurrentDeviceIdentifier : supportRedactedDeviceIdentifier"),
    "Support export must use a stable public support id and redact raw device identifiers unless explicitly included."
)

try require(
    settings.contains("\"Support ID: \\(supportPublicIdentifier)\"") &&
        settings.contains("\"Device identifiers: \\(supportReportIncludesDeviceIdentifiers ? \"included by user\" : \"redacted\")\"") &&
        settings.contains("\"Current device id: \\(supportReportDeviceIdentifierLine)\""),
    "The exported support report must include the support id, redaction state, and conditional device-id line."
)

try require(
    settings.contains("private func copySupportIdentifier()") &&
        settings.contains("copyToPasteboard(supportPublicIdentifier)") &&
        settings.contains("supportIdentifierCopiedAt = Date()"),
    "Protection diagnostics must let users copy a privacy-safe support identifier separately from the full report."
)

try require(
    mobbinReferences.contains("Protection Opal Calm Help Summary Language") &&
        mobbinReferences.contains("https://mobbin.com/screens/7836b32b-ea78-47b8-a249-76b75a6598b8") &&
        mobbinReferences.contains("https://mobbin.com/screens/f30dfd90-45e7-490a-87ae-099f9a256973") &&
        mobbinReferences.contains("https://mobbin.com/screens/25c2a0ce-0847-4cb3-976c-b3c0a3b367b4") &&
        mobbinReferences.contains("https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b"),
    "MOBBIN_REFERENCES.md must record the Opal/Calm support-summary references for the current privacy pass."
)

try require(
    developmentStatus.contains("Protection Opal Calm Help Summary Language") &&
        developmentStatus.contains("VerifyProtectionSupportPrivacyExportContract.swift") &&
        developmentStatus.contains("Copy ID") &&
        developmentStatus.contains("Include device IDs"),
    "DEVELOPMENT_STATUS.md must record the Opal/Calm privacy-summary language and verifier."
)

try require(
    designQA.contains("Protection Opal Calm Help Summary Language") &&
        designQA.contains("VerifyProtectionSupportPrivacyExportContract.swift") &&
        designQA.contains("Copy ID") &&
        designQA.contains("Include device IDs") &&
        designQA.contains("Opal") &&
        designQA.contains("Calm"),
    "DESIGN_QA.md must record the Opal/Calm privacy-summary language rationale."
)

print("Protection Support Privacy Export verified: support summary language follows Opal/Calm, redacts device IDs by default, and keeps support ID copy available.")
