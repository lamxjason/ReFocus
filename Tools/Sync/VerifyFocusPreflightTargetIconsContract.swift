import Foundation

enum FocusPreflightTargetIconsContractError: Error, CustomStringConvertible {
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
        throw FocusPreflightTargetIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusPreflightTargetIconsContractError.missingContract(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FocusPreflightTargetIconsContractError.missingContract("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw FocusPreflightTargetIconsContractError.missingContract("Missing section end after \(start): \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let iconStack = try section(
        focus,
        from: "private var focusProtectionIconStack: some View",
        to: "private var focusSummaryIconSize: CGFloat"
    )

    try require(
        !focus.contains("private func preflightRow(_ row: SessionPreflightRow)") &&
            !focus.contains("private struct ReFocusFocusGlyph") &&
            !focus.contains("private var sessionPreflightRows: [SessionPreflightRow]"),
        "Leftover preflight rows and glyphs must stay off live Start."
    )

    try require(
        iconStack.contains("ReFocusScreenTimeTargetIcon(") &&
            iconStack.contains("WebsiteFavicon(domain: domain") &&
            !iconStack.contains("focusProtectionHiddenTargetCount"),
        "Live blockers identity must use real Screen Time marks and site favicons. Leftover overflow badge stays deleted."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Focus Preflight Target Icons") &&
                ledger.contains("VerifyFocusPreflightTargetIconsContract.swift") &&
                ledger.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
                ledger.contains("https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7") &&
                ledger.contains("source/build"),
            "All ledgers must record the Focus preflight target-icon pass, verifier, Mobbin references, and source/build proof boundary."
        )
    }

    print("Focus preflight target icons verified: live blockers use real marks. Leftover overflow badge stays deleted.")
} catch {
    let message = "Focus preflight target icons verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
