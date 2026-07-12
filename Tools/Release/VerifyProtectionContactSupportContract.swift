import Foundation

enum ProtectionContactSupportContractError: Error, CustomStringConvertible {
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
        throw ProtectionContactSupportContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionContactSupportContractError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("private let supportEmailAddress = \"support@refocus.app\"") &&
        settings.contains("private var supportContactMailURL: URL") &&
        settings.contains("URLComponents()") &&
        settings.contains("components.scheme = \"mailto\"") &&
        settings.contains("URLQueryItem(name: \"subject\", value: supportReportEmailSubject)") &&
        settings.contains("URLQueryItem(name: \"body\", value: protectionSupportReport)"),
    "Protection diagnostics must generate an encoded mailto support handoff with the current support report attached."
)

try require(
    settings.contains("private var supportReportEmailSubject: String") &&
        settings.contains("ReFocus \\(supportIssueCategory.lowercased())") &&
        settings.contains("diagnosticsOverallTitle") &&
        settings.contains("supportReportPlatform"),
    "Support contact email must use a contextual subject with platform and diagnostics state."
)

    try require(
        settings.contains("Link(destination: supportContactMailURL)") &&
        settings.contains("Contact support") &&
        settings.contains("envelope.badge.shield.half.filled") &&
        settings.contains("Send this if blocking still needs help."),
    "Protection support must expose a visible Contact support action from the setup summary panel."
    )

try require(
    settings.contains("supportContactActionLabel(") &&
        settings.contains("supportReportActionLabel(\"Copy summary\"") &&
        settings.contains("supportReportActionLabel(\"Share summary\""),
    "Support report actions must keep copy/share compact while making contact support a distinct escalation action."
)

try require(
    mobbinReferences.contains("Protection Opal Calm Help Summary Language") &&
        mobbinReferences.contains("https://mobbin.com/screens/7836b32b-ea78-47b8-a249-76b75a6598b8") &&
        mobbinReferences.contains("https://mobbin.com/screens/f30dfd90-45e7-490a-87ae-099f9a256973") &&
        mobbinReferences.contains("https://mobbin.com/screens/25c2a0ce-0847-4cb3-976c-b3c0a3b367b4") &&
        mobbinReferences.contains("https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b"),
    "MOBBIN_REFERENCES.md must record the current Opal/Calm support-summary references."
)

try require(
    developmentStatus.contains("Protection Opal Calm Help Summary Language") &&
        developmentStatus.contains("Contact support") &&
        developmentStatus.contains("Copy summary") &&
        developmentStatus.contains("Share summary") &&
        developmentStatus.contains("VerifyProtectionContactSupportContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Opal/Calm contact-support language and verifier."
)

try require(
    designQA.contains("Protection Opal Calm Help Summary Language") &&
        designQA.contains("VerifyProtectionContactSupportContract.swift") &&
        designQA.contains("Contact support") &&
        designQA.contains("Opal") &&
        designQA.contains("Calm"),
    "DESIGN_QA.md must record the Opal/Calm contact-support language rationale."
)

print("Protection Contact Support verified: setup summary can open contextual support email with Opal/Calm language and ledger proof.")
