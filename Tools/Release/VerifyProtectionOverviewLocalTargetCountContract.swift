import Foundation

enum ProtectionOverviewLocalTargetCountError: Error, CustomStringConvertible {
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
        throw ProtectionOverviewLocalTargetCountError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionOverviewLocalTargetCountError.violation(message)
    }
}

let protectionOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")

try require(
    protectionOverview.contains("private var localProtectionTargetCount: Int") &&
        protectionOverview.contains("blockEnforcementManager.localAppSelection.totalCount"),
    "Protection overview must count all local Screen Time targets, not only app tokens."
)

try require(
        protectionOverview.contains("title: \"iPhone apps\"") &&
        protectionOverview.contains("private var appsLaneStatus: String") &&
        protectionOverview.contains("localProtectionTargetCount == 0 ? \"Choose\" : \"Selected\"") &&
        protectionOverview.contains("return \"Choose apps for Focus.\"") &&
        protectionOverview.contains("return \"Saved on iPhone.\"") &&
        !protectionOverview.contains("return \"Choose apps to block.\"") &&
        !protectionOverview.contains("return \"Blocked on iPhone.\"") &&
        !protectionOverview.contains("Pick apps and categories for iPhone."),
    "Protection overview local-target row must keep the app-selection lane friendly while preserving device-local scope."
)

try require(
    !protectionOverview.contains("selectionSummaryChip(") &&
        !protectionOverview.contains("text: \"\\(localProtectionTargetCount) app\\(localProtectionTargetCount == 1 ? \"\" : \"s\")\"") &&
        !protectionOverview.contains("protectionMetric(value: \"\\(localProtectionTargetCount)\", label: \"apps\")"),
    "Protection overview header summary must avoid weak app/site count chips in the first scan."
)

let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try require(
    developmentStatus.contains("Protection Overview Local Target Count") &&
        developmentStatus.contains("VerifyProtectionOverviewLocalTargetCountContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Protection overview local-target count pass."
)

try require(
    designQA.contains("Protection overview local target count") &&
        designQA.contains("plain `Apps`") &&
        designQA.contains("device-local scope"),
    "DESIGN_QA.md must record the local target-count correction."
)

try require(
    mobbinReferences.contains("Protection Overview Local Target Count") &&
        mobbinReferences.contains("plain `Apps`"),
    "MOBBIN_REFERENCES.md must record the local target-count rationale."
)

print("Protection overview local target count verified: app, category, and web-domain tokens all count as local protection targets.")
