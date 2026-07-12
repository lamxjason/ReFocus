import Foundation

enum ProtectionOverviewHonestReadinessError: Error, CustomStringConvertible {
    case missingFile(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .violation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ProtectionOverviewHonestReadinessError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionOverviewHonestReadinessError.violation(message)
    }
}

let protectionOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")

try require(
    !protectionOverview.contains("Text(blockEnforcementManager.isEnforcing ? \"Protection is live\" : \"Protection is ready\")"),
    "Protection overview must not claim readiness whenever enforcement is idle."
)

try require(
        protectionOverview.contains("private var protectionHeaderTitle: String") &&
        protectionOverview.contains("return \"Blocking\"") &&
        protectionOverview.contains("return \"Blocks\""),
    "Protection overview must expose explicit live and setup header states without possessive copy."
)

try require(
    protectionOverview.contains("private var hasProtectionTargets: Bool") &&
        protectionOverview.contains("blockEnforcementManager.localAppSelection.hasSelections || !websiteSyncManager.blockedWebsites.isEmpty"),
    "Protection overview configured state must require actual local app/category picks or website domains."
)

try require(
    protectionOverview.contains("return \"Focus is on.\"") &&
        protectionOverview.contains("return \"Saved for Focus.\"") &&
        protectionOverview.contains("return \"Choose what Focus blocks.\"") &&
        !protectionOverview.contains("Apps are local. Websites can be shared.") &&
        !protectionOverview.contains("Same saved sites.") &&
        !protectionOverview.contains("Sites can sync. Apps stay here."),
    "Protection overview header subtitle must explain setup, configured, and live states with short Opal/Calm-style copy."
)

let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try require(
    developmentStatus.contains("Protection Overview Honest Readiness") &&
        developmentStatus.contains("VerifyProtectionOverviewHonestReadinessContract.swift"),
    "DEVELOPMENT_STATUS.md must record the honest Protection overview readiness pass."
)

try require(
    designQA.contains("Protection overview honest readiness") &&
        designQA.contains("Blocks") &&
        designQA.contains("Opal") &&
        designQA.contains("Calm"),
    "DESIGN_QA.md must record the honest Protection overview readiness states."
)

try require(
    mobbinReferences.contains("Protection Overview Honest Readiness") &&
        mobbinReferences.contains("Opal") &&
        mobbinReferences.contains("Calm"),
    "MOBBIN_REFERENCES.md must record the honest Protection overview readiness rationale."
)

print("Protection overview honest readiness verified: the header distinguishes setup, configured, and live states without overclaiming.")
