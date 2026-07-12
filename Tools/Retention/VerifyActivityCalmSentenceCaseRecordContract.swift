import Foundation

enum ActivityCalmSentenceCaseRecordContractError: Error, CustomStringConvertible {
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
        throw ActivityCalmSentenceCaseRecordContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ActivityCalmSentenceCaseRecordContractError.missingContract(message)
    }
}

do {
    let statsView = try source("ReFocus/Features/Stats/StatsView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let calmLabels = [
        #"Text("All devices")"#,
        #"Text("Metrics")"#,
        #"Text("This week")"#,
        #"Text("Most defended sites")"#,
        #"Text("Showing")"#,
        #"Text("Device usage")"#,
        #"Text("Session log")"#,
        #"Text("History")"#,
        #"Text("Streaks")"#,
        #"Text("Blocking check")"#
    ]

    for label in calmLabels {
        try require(
            statsView.contains(label),
            "StatsView must use quiet sentence-case Activity label \(label)."
        )
    }

    let loudLabels = [
        #"Text("ALL DEVICES")"#,
        #"Text("METRICS")"#,
        #"Text("THIS WEEK")"#,
        #"Text("MOST DEFENDED SITES")"#,
        #"Text("SHOWING")"#,
        #"Text("DEVICE USAGE")"#,
        #"Text("SESSION LOG")"#,
        #"Text("HISTORY")"#,
        #"Text("STREAKS")"#,
        #"Text("BLOCKING CHECK")"#
    ]

    for label in loudLabels {
        try require(
            !statsView.contains(label),
            "StatsView must not render loud dashboard label \(label)."
        )
    }

    try require(
        !statsView.contains(".tracking(1.2)") &&
            !statsView.contains(".tracking(1)"),
        "Activity labels must not use wide dashboard letter spacing."
    )

    try require(
        references.contains("Activity Calm Sentence Case Record") &&
            references.contains("Opal completed-session result") &&
            references.contains("Calm weekly progress") &&
            references.contains("Mobbin MCP auth blocked"),
        "MOBBIN_REFERENCES.md must record the Opal/Calm reference and the current Mobbin MCP auth status for this pass."
    )

    try require(
        designQA.contains("Activity Calm Sentence Case Record") &&
            designQA.contains("VerifyActivityCalmSentenceCaseRecordContract.swift") &&
            developmentStatus.contains("Activity Calm Sentence Case Record") &&
            developmentStatus.contains("VerifyActivityCalmSentenceCaseRecordContract.swift") &&
            physicalQA.contains("Activity Calm Sentence Case Record"),
        "Design, development, and physical QA ledgers must record this Activity label simplification pass."
    )

    print("Activity calm sentence-case record verified: Activity uses Opal/Calm-style sentence-case labels without dashboard all-caps or letter spacing.")
} catch {
    let message = "Activity calm sentence-case record verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
