import Foundation

enum RoutineScheduleCalmLabelContractError: Error, CustomStringConvertible {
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
        throw RoutineScheduleCalmLabelContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw RoutineScheduleCalmLabelContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

do {
    let focusModes = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
    let scheduleEditor = try source("ReFocus/Features/Timer/ScheduleEditorView.swift")
    let scheduleList = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let combined = [focusModes, scheduleEditor, scheduleList].joined(separator: "\n")
    let references = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for label in [
        #"Text("Name")"#,
        #"Text("Duration")"#,
        #"Text("Apps")"#,
        #"Text("Time")"#,
        #"Text("Websites")"#,
    ] {
        try requireContains(combined, label, "Routine and schedule setup must use calm sentence-case labels.")
    }

    try requireNotContains(
        focusModes,
        #"Text("Starter routines")"#,
        "Routines must not keep a starter-pack gallery."
    )
    try requireNotContains(
        focusModes,
        #"Text("Routine ready")"#,
        "Routines must not keep a starter-kit handoff card."
    )

    for label in [
        #"Text("SAVED")"#,
        #"Text("STARTER ROUTINES")"#,
        #"Text("ROUTINE READY")"#,
        #"Text("NAME")"#,
        #"Text("DURATION")"#,
        #"Text("APPS")"#,
        #"Text("WEBSITES")"#,
        #"Text("PREVIEW")"#,
        #"Text("SCHEDULE NAME")"#,
        #"Text("TIME")"#,
        #"Text("ACTIVE DAYS")"#,
        #"Text("RULE")"#,
        #"Text("ACTIVATION CHECKLIST")"#
    ] {
        try requireNotContains(combined, label, "Routine and schedule setup must not use loud dashboard labels.")
    }

    try requireNotContains(
        focusModes,
        ".tracking(1)",
        "Routine starter headers must not use wide dashboard letter spacing."
    )

    try require(
        references.contains("Routine Schedule Calm Labels") &&
            references.contains("Opal completed-session result") &&
            references.contains("Calm weekly progress") &&
            references.contains("Mobbin MCP auth blocked"),
        "MOBBIN_REFERENCES.md must record the Opal/Calm reference boundary and current Mobbin MCP auth status."
    )

    try require(
        designQA.contains("Routine Schedule Calm Labels") &&
            designQA.contains("VerifyRoutineScheduleCalmLabelContract.swift") &&
            developmentStatus.contains("Routine Schedule Calm Labels") &&
            developmentStatus.contains("VerifyRoutineScheduleCalmLabelContract.swift") &&
            physicalQA.contains("Routine Schedule Calm Labels"),
        "Design, development, and physical QA ledgers must record the routine/schedule label pass."
    )

    print("Routine and schedule calm labels verified: setup screens use sentence-case labels and friendly ready-check language.")
} catch {
    let message = "Routine/schedule calm label verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
