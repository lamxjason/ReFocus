import Foundation

enum DevelopmentTeamSetupHelperContractError: Error, CustomStringConvertible {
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
        throw DevelopmentTeamSetupHelperContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw DevelopmentTeamSetupHelperContractError.missingContract(message)
    }
}

do {
    let helper = try source("Tools/Signing/SetDevelopmentTeam.swift")
    let readiness = try source("Tools/Devices/VerifyPhysicalDeviceReadiness.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        helper.contains("Usage: swift Tools/Signing/SetDevelopmentTeam.swift [--dry-run] TEAMID|--auto") &&
            helper.contains(#"^[A-Z0-9]{10}$"#) &&
            helper.contains("let autoDetectTeam = arguments.contains(\"--auto\")") &&
            helper.contains("func detectedDevelopmentTeamIDs(from output: String) -> [String]") &&
            helper.contains("func detectedXcodeProvisioningTeamIDs(from output: String) -> [String]") &&
            helper.contains("IDEProvisioningTeamByIdentifier") &&
            helper.contains("DEVELOPMENT_TEAM = ([^;]*);") &&
            helper.contains("Dry run only. Would update all DEVELOPMENT_TEAM settings") &&
            helper.contains("Updated all DEVELOPMENT_TEAM settings in ReFocus.xcodeproj/project.pbxproj."),
        "Signing helper must validate a 10-character team ID, support dry-run, auto-detect a single installed Apple Development or cached Xcode provisioning team, and update every DEVELOPMENT_TEAM setting."
    )

    try require(
        readiness.contains("swift Tools/Signing/SetDevelopmentTeam.swift --dry-run --auto") &&
            readiness.contains("swift Tools/Signing/SetDevelopmentTeam.swift --auto") &&
            readiness.contains("swift Tools/Signing/SetDevelopmentTeam.swift TEAMID"),
        "Physical readiness output must point to detected-team dry-run/apply helper commands with manual Team ID fallback."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try require(
            ledger.contains("Development Team Setup Helper"),
            "All proof ledgers must record the development-team helper pass."
        )
    }

    print("Development team setup helper verified: all-target signing setup has a dry-run command and the physical readiness checker points to it.")
} catch {
    let message = "Development team setup helper verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
