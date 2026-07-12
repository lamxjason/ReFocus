import Foundation

enum ScheduleStarterIconPolishContractError: Error, CustomStringConvertible {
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
        throw ScheduleStarterIconPolishContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start),
          let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw ScheduleStarterIconPolishContractError.missingContract("Could not find section from \(start) to \(end).")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ScheduleStarterIconPolishContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), message)
}

do {
    let scheduleList = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let targetIconPreview = try section(
        scheduleList,
        from: "private func scheduleTemplateTargetIconPreview(_ template: ScheduleStarterTemplate) -> some View",
        to: "private var automationOverviewTitle: String"
    )

    try requireContains(
        targetIconPreview,
        "WebsiteFavicon(",
        "Schedule starter rows must lead with one real saved-site favicon."
    )
    try requireContains(
        targetIconPreview,
        "domain: template.websiteDomains[0]",
        "Schedule starter rows must use the first saved site as the object icon."
    )
    try requireContains(
        targetIconPreview,
        "style: .bare",
        "Schedule starter favicons must not add extra framed chrome."
    )
    try requireContains(
        targetIconPreview,
        "Text(\"+\\(template.websiteDomains.count - 1)\")",
        "Schedule starter rows must show extra sites as a quiet count chip instead of more logos."
    )
    try requireContains(
        targetIconPreview,
        ".frame(width: 58, height: 42, alignment: .leading)",
        "Schedule starter icon slot must have stable dimensions so rows do not shift."
    )
    try requireNotContains(
        targetIconPreview,
        "WebsiteFaviconStack(",
        "Schedule starter rows must not use overlapping favicon stacks."
    )
    try requireNotContains(
        targetIconPreview,
        "spacing: -",
        "Schedule starter rows must not use negative icon spacing."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Schedule Starter Icon Polish",
            "All ledgers must record the schedule starter icon polish pass."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d",
            "All ledgers must cite the fresh Opal selected-app row reference."
        )
        try requireContains(
            ledger,
            "VerifyScheduleStarterIconPolishContract.swift",
            "All ledgers must record the focused schedule icon verifier."
        )
    }

    print("Schedule starter icon polish verified: starter rows use one bare site icon, a count chip, Mobbin evidence, and no overlapping favicon pile.")
} catch {
    let message = "Schedule starter icon polish verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
