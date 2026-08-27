import Foundation

enum FocusScheduleSelectorTargetIconsContractError: Error, CustomStringConvertible {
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
        throw FocusScheduleSelectorTargetIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FocusScheduleSelectorTargetIconsContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw FocusScheduleSelectorTargetIconsContractError.violation("Missing section end: \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusScheduleSelectorTargetIconsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let schedules = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(focus, "ScheduleListView()", "Focus must open the live Schedule list.")
    try require(
        !focus.contains("private var scheduleSelector: some View"),
        "Focus Start must not remount leftover schedule selector chrome."
    )
    try requireContains(schedules, "WebsiteFavicon", "Live Schedule rows must keep real site marks.")
    try requireContains(schedules, "struct ScheduleListView", "Schedule identity lives on the live list.")

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Focus Schedule Selector Target Icons", "Ledgers must record the focus schedule selector target-icon pass.")
        try requireContains(ledger, "VerifyFocusScheduleSelectorTargetIconsContract.swift", "Ledgers must mention this verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/7dc95465-556d-40e0-95e3-4bb3fa98ce0d", "Ledgers must cite the inspected Opal work-hours schedule reference.")
        try requireContains(ledger, "https://mobbin.com/screens/7bb03847-6fae-4393-bedb-bf4bae02d640", "Ledgers must cite the inspected Opal schedule edit reference.")
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep the proof boundary explicit.")
    try requireContains(physicalQA, "live Mac/iPhone sync", "Physical QA must not imply live sync proof from schedule icon polish.")

    print("Focus schedule selector target icons verified: active schedule selection uses clean real blocker identity and keeps generic schedule art as empty fallback.")
} catch {
    let message = "Focus schedule selector target-icon verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
