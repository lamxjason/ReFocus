import Foundation

enum ProtectionSupportCategoryContractError: Error, CustomStringConvertible {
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
        throw ProtectionSupportCategoryContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionSupportCategoryContractError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("private var supportIssueCategory: String") &&
        settings.contains("\"Sync issue\"") &&
        settings.contains("\"Device check\"") &&
        settings.contains("\"Blocking not working\"") &&
        settings.contains("\"Website/VPN/security conflict\"") &&
        settings.contains("\"Subscription/billing\"") &&
        settings.contains("\"Account/login\"") &&
        settings.contains("\"Blocking summary\""),
    "Protection support must derive a concrete issue category from diagnostics before escalation."
)

try require(
    settings.contains("private var supportIssueCategoryDetail: String") &&
        settings.contains("supportIssueCategory") &&
        settings.contains("diagnosticsRecoverySteps") &&
        settings.contains("supportAttachmentGuidance"),
    "Protection support must explain why the issue category was selected and guide screenshots/log attachments."
)

try require(
        settings.contains("Help topic") &&
        settings.contains("Based on what needs attention") &&
        settings.contains("supportIssueCategoryDetail"),
    "Protection support must show the suggested support category before the user contacts support."
)

try require(
    settings.contains("\"Issue category: \\(supportIssueCategory)\"") &&
        settings.contains("\"Category detail: \\(supportIssueCategoryDetail)\"") &&
        settings.contains("\"Attachments: \\(supportAttachmentGuidance)\""),
    "The support report must include category, detail, and attachment guidance."
)

try require(
    settings.contains("ReFocus \\(supportIssueCategory.lowercased())") &&
        settings.contains("supportReportPlatform") &&
        settings.contains("diagnosticsOverallTitle"),
    "Support email subject must include the auto-selected issue category, platform, and diagnostics state."
)

try require(
    mobbinReferences.contains("Protection Support Categories") &&
        mobbinReferences.contains("Starlink") &&
        mobbinReferences.contains("Saily") &&
        mobbinReferences.contains("Opal") &&
        mobbinReferences.contains("Things 3") &&
        mobbinReferences.contains("Base44") &&
        mobbinReferences.contains("Resend") &&
        mobbinReferences.contains("WorkOS"),
    "MOBBIN_REFERENCES.md must record Mobbin-backed categorized support references."
)

try require(
    developmentStatus.contains("Protection Support Categories") &&
        developmentStatus.contains("VerifyProtectionSupportCategoryContract.swift") &&
        developmentStatus.contains("Issue category"),
    "DEVELOPMENT_STATUS.md must record the Protection Support Categories implementation and verifier."
)

try require(
    designQA.contains("Protection Support Categories") &&
        designQA.contains("VerifyProtectionSupportCategoryContract.swift") &&
        designQA.contains("Starlink") &&
        designQA.contains("Saily") &&
        designQA.contains("Base44") &&
        designQA.contains("Resend"),
    "DESIGN_QA.md must record design QA and Mobbin rationale for categorized support."
)

print("Protection Support Categories verified: diagnostics auto-selects support category, report detail, attachment guidance, Mobbin references, and ledger proof.")
