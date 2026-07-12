import Foundation

enum ProtectionOverviewSyncReceiptError: Error, CustomStringConvertible {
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
        throw ProtectionOverviewSyncReceiptError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionOverviewSyncReceiptError.violation(message)
    }
}

let protectionOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")

try require(
    protectionOverview.contains("private var latestWebsiteSyncReceipt: WebsiteSyncReceiptRecord?") &&
        protectionOverview.contains("websiteSyncManager.websiteSyncReceiptHistory.first"),
    "Protection overview must read the latest manual website-sync receipt from shared receipt history."
)

try require(
    protectionOverview.contains("Websites checked") &&
        protectionOverview.contains("latestWebsiteSyncReceipt.matchedPairedPolicy"),
    "Protection overview must show a compact plain-language checked line without exposing fingerprint or paired-policy jargon."
)

try require(
    protectionOverview.contains("recordWebsiteSyncReceipt(action: receiptAction)") &&
        protectionOverview.contains("websiteSyncManager.recordWebsiteSyncReceipt(") &&
        protectionOverview.contains("statusTitle: syncTitle") &&
        protectionOverview.contains("statusDetail: syncSubtitle") &&
        protectionOverview.contains("matchedPairedPolicy: deviceRegistry.hasRecentWebsitePolicyMatch"),
    "Protection overview Sync Now must record a manual sync receipt after refreshing policy proof."
)

let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try require(
    developmentStatus.contains("Protection Overview Sync Receipt") &&
        developmentStatus.contains("VerifyProtectionOverviewSyncReceiptContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Protection overview sync receipt pass."
)

try require(
    designQA.contains("Protection overview sync receipt") &&
        designQA.contains("Websites checked"),
    "DESIGN_QA.md must record the Protection overview sync receipt surface."
)

try require(
    mobbinReferences.contains("Protection Overview Sync Receipt") &&
        mobbinReferences.contains("Websites checked"),
    "MOBBIN_REFERENCES.md must record the Protection overview sync receipt rationale."
)

print("Protection overview sync receipt verified: Sync Now records durable website-policy proof and surfaces a plain checked state on the overview card.")
