import Foundation

enum MacXcodeBuildSwift6SourceError: Error, CustomStringConvertible {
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
        throw MacXcodeBuildSwift6SourceError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacXcodeBuildSwift6SourceError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

do {
    let timerSync = try source("ReFocus/Core/Managers/TimerSyncManager.swift")
    let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        timerSync,
        "let startRefusalReason: StartRefusalReason?",
        "FocusTimerStartPolicy.Snapshot must store the refusal reason instead of calling a main-actor static helper from a synchronous computed property."
    )
    try requireNotContains(
        timerSync,
        "var startRefusalReason: StartRefusalReason? {\n            FocusTimerStartPolicy.startReadiness(for: self, allowEmptyProtection: false)\n        }",
        "Snapshot must not keep the old computed refusal property that fails the Xcode Swift 6 app target build."
    )
    try requireContains(
        timerSync,
        "startRefusalReason: startReadiness(for: baseSnapshot, allowEmptyProtection: false)",
        "Snapshot construction must still compute the same setup refusal while on the main actor."
    )

    try requireContains(
        scheduleManager,
        "private func normalizedDomains(from domains: [String]) -> Set<String>",
        "ScheduleManager must own the domain-normalization helper used by automatic platform readiness."
    )
    try requireContains(
        scheduleManager,
        "Set(domains.map(BlockedWebsite.normalizeDomain).filter { !$0.isEmpty })",
        "ScheduleManager schedule readiness must normalize websites the same way blocking does."
    )

    for ledger in [developmentStatus, designQA, physicalQA] {
        try requireContains(
            ledger,
            "Mac Xcode Build Swift 6 Source Fix",
            "Development, design, and physical QA ledgers must record the Xcode app-target build source fix."
        )
    }

    print("Mac Xcode build Swift 6 source contract verified: timer readiness avoids actor-isolated computed access, and schedule readiness owns website normalization.")
} catch {
    let message = "Mac Xcode build Swift 6 source verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
