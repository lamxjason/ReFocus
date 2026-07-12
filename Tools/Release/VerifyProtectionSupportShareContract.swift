import Foundation

enum ProtectionSupportShareContractError: Error, CustomStringConvertible {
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
        throw ProtectionSupportShareContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionSupportShareContractError.missingContract(message)
    }
}

let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")

try require(
    settings.contains("ShareLink(item: protectionSupportReport)") &&
        settings.contains("Share summary") &&
        settings.contains("square.and.arrow.up"),
    "Protection support must expose a system Share summary action, not only copy-to-clipboard."
)

try require(
    settings.contains("supportReportActionLabel(") &&
        settings.contains("Copy summary") &&
        settings.contains("Share summary"),
    "Copy and Share summary actions must use a consistent compact action style."
)

try require(
    settings.contains("Share a blocking summary. Local app choices stay private."),
    "The support panel must explain what is shared and preserve the device-local privacy boundary."
)

try require(
    mobbinReferences.contains("Protection Opal Calm Help Summary Language") &&
        mobbinReferences.contains("https://mobbin.com/screens/7836b32b-ea78-47b8-a249-76b75a6598b8") &&
        mobbinReferences.contains("https://mobbin.com/screens/f30dfd90-45e7-490a-87ae-099f9a256973") &&
        mobbinReferences.contains("https://mobbin.com/screens/25c2a0ce-0847-4cb3-976c-b3c0a3b367b4") &&
        mobbinReferences.contains("https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b"),
    "MOBBIN_REFERENCES.md must record the Opal/Calm support summary references."
)

try require(
    developmentStatus.contains("Protection Opal Calm Help Summary Language") &&
        developmentStatus.contains("Share summary") &&
        developmentStatus.contains("VerifyProtectionSupportShareContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Opal/Calm support share language and verifier."
)

try require(
    designQA.contains("Protection Opal Calm Help Summary Language") &&
        designQA.contains("VerifyProtectionSupportShareContract.swift") &&
        designQA.contains("Share summary") &&
        designQA.contains("Opal") &&
        designQA.contains("Calm"),
    "DESIGN_QA.md must record design QA and Opal/Calm rationale for support sharing."
)

print("Protection Support Share verified: support offers consistent copy/share summary actions with Opal/Calm and ledger proof.")
