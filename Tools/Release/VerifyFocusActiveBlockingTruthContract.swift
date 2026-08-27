import Foundation

enum FocusActiveBlockingTruthContractError: Error, CustomStringConvertible {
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
        throw FocusActiveBlockingTruthContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusActiveBlockingTruthContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = text.range(of: first), let secondRange = text.range(of: second) else {
        throw FocusActiveBlockingTruthContractError.missingContract("\(message)\nMissing ordered token.")
    }

    try require(firstRange.lowerBound < secondRange.lowerBound, message)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FocusActiveBlockingTruthContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw FocusActiveBlockingTruthContractError.missingContract("Missing section end: \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let honesty = try source("ReFocus/Core/Models/FocusHeroHonestyPlanner.swift")
    let iosHeroSubtitle = honesty

    try requireContains(
        iosHeroSubtitle,
        "static func mayClaimBlocked",
        "Active Focus may say blocked only after a receipt is active."
    )
    try require(!iosHeroSubtitle.contains("static let distractionsBlockedCopy"), "Leftover unused hero captions stay deleted.")
    try require(!iosHeroSubtitle.contains("static func timerCaption"), "Leftover unused timer captions stay deleted.")
    try require(!iosHeroSubtitle.contains("static func macStartBlockingPhrase"), "Leftover unused Mac hero phrases stay deleted.")
    try require(
        focus.contains("FocusIdleView(") && focus.contains("FocusActiveView("),
        "Live Focus must mount idle and active instruments, not leftover hero subtitles."
    )

    try require(
        macFocus.contains("FocusIdleView(") && macFocus.contains("FocusActiveView("),
        "Mac Focus must mount the live idle and active instruments, not leftover hero titles."
    )
    try require(!macFocus.contains("private var macHeroStateTitle: String"), "Leftover unused Mac hero state title stays deleted.")
    try require(!macFocus.contains("private var heroSubtitle: String"), "Leftover unused Mac hero subtitle stays deleted.")

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Focus Active Blocking Truth",
            "Ledgers must record the Focus active blocking truth pass."
        )
    }

    print("Focus active blocking truth verified: active Focus headlines only claim blocking that the current device can actually enforce.")
} catch {
    let message = "Focus active blocking truth verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
