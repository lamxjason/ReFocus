import Foundation

enum SmartSchedulingCalmLanguageContractError: Error, CustomStringConvertible {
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
        throw SmartSchedulingCalmLanguageContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SmartSchedulingCalmLanguageContractError.missingContract(message)
    }
}

do {
    let smartScheduling = try source("ReFocus/Features/Timer/SmartSchedulingView.swift")
    let references = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for label in [
        #"Text("Suggested times")"#,
        #"Text("Based on your focus history.")"#,
        #"Text("Notes")"#,
        #"Text("Suggested schedules")"#,
        #"Text("Focus by day")"#
    ] {
        try require(
            smartScheduling.contains(label),
            "Smart Scheduling must use calm helper language. Missing: \(label)"
        )
    }

    for label in [
        #"Text("AI-Powered Scheduling")"#,
        #"Text("Based on your focus history, here are personalized schedule suggestions")"#,
        #"Text("INSIGHTS")"#,
        #"Text("SUGGESTED SCHEDULES")"#,
        #"Text("PRODUCTIVITY BY DAY")"#
    ] {
        try require(
            !smartScheduling.contains(label),
            "Smart Scheduling must not use technical/all-caps helper copy. Unexpected: \(label)"
        )
    }

    try require(
        smartScheduling.contains("smartManager.analyzePatterns()") &&
            smartScheduling.contains("ForEach(smartManager.suggestions)") &&
            smartScheduling.contains("addSchedule(suggestion.schedule)"),
        "Smart Scheduling must keep the same analysis and add-schedule behavior."
    )

    try require(
        references.contains("Smart Scheduling Calm Language") &&
            references.contains("Opal completed-session result") &&
            references.contains("Calm weekly progress") &&
            references.contains("Mobbin MCP auth blocked"),
        "MOBBIN_REFERENCES.md must record the Opal/Calm reference boundary and current Mobbin MCP auth status."
    )

    try require(
        designQA.contains("Smart Scheduling Calm Language") &&
            designQA.contains("VerifySmartSchedulingCalmLanguageContract.swift") &&
            developmentStatus.contains("Smart Scheduling Calm Language") &&
            developmentStatus.contains("VerifySmartSchedulingCalmLanguageContract.swift") &&
            physicalQA.contains("Smart Scheduling Calm Language"),
        "Design, development, and physical QA ledgers must record the smart-scheduling language pass."
    )

    print("Smart Scheduling calm language verified: suggestions use plain helper copy while keeping analysis and add-schedule behavior.")
} catch {
    let message = "Smart Scheduling calm language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
