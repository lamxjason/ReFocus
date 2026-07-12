import Foundation

enum ProtectionSupportPolicyHistoryContractError: Error, CustomStringConvertible {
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
        throw ProtectionSupportPolicyHistoryContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionSupportPolicyHistoryContractError.missingContract(message)
    }
}

func run() throws {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        settings.contains("\"Policy snapshot history: \\(supportReportPolicySnapshotHistory)\"") &&
            settings.contains("private var supportReportPolicySnapshotHistory: String") &&
            settings.contains("websiteSyncManager.websitePolicySnapshotHistory.prefix(3)") &&
            settings.contains("snapshot.reason.title") &&
            settings.contains("snapshot.domainCount") &&
            settings.contains("snapshot.fingerprintPrefix") &&
            settings.contains("supportReportDate(snapshot.recordedAt)") &&
            settings.contains(".joined(separator: \" | \")"),
        "Protection support report must include a bounded, timestamped website policy snapshot history."
    )

    try require(
        !settings.contains("supportReportPolicySnapshotHistory: String {\n        let snapshots = websiteSyncManager.websitePolicySnapshotHistory.prefix(3)\n        guard !snapshots.isEmpty else {\n            return \"none\"\n        }\n\n        return snapshots\n            .map { snapshot in\n                \"\\(snapshot.domains"),
        "Support policy history must not leak raw policy domains through the support report helper."
    )

    try require(
        mobbinReferences.contains("Protection Support Policy History") &&
            mobbinReferences.contains("policy snapshot history") &&
            mobbinReferences.contains("Craft") &&
            mobbinReferences.contains("Figma"),
        "MOBBIN_REFERENCES.md must record the Mobbin-backed policy-history support export rationale."
    )

    try require(
        designQA.contains("Protection Support Policy History") &&
            designQA.contains("Policy snapshot history") &&
            designQA.contains("VerifyProtectionSupportPolicyHistoryContract.swift"),
        "DESIGN_QA.md must record design QA and verifier coverage for support policy history."
    )

    try require(
        developmentStatus.contains("Protection Support Policy History") &&
            developmentStatus.contains("VerifyProtectionSupportPolicyHistoryContract.swift"),
        "DEVELOPMENT_STATUS.md must record the Protection Support Policy History implementation and verifier."
    )

    print("Protection Support Policy History verified: support exports include bounded policy snapshot evidence without raw domain leakage.")
}

do {
    try run()
} catch {
    let message = "Protection Support Policy History verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
