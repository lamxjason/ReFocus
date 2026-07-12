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

    let preflightRow = try section(
        focus,
        from: "private func preflightRow(_ row: SessionPreflightRow) -> some View",
        to: "private var sessionPreflightRows: [SessionPreflightRow]"
    )
    let preflightIcon = try section(
        focus,
        from: "private func preflightRowIcon(_ row: SessionPreflightRow) -> some View",
        to: "private func preflightFallbackIcon(for row: SessionPreflightRow) -> some View"
    )
    let fallbackIcon = try section(
        focus,
        from: "private func preflightFallbackIcon(for row: SessionPreflightRow) -> some View",
        to: "private var sessionPreflightRows: [SessionPreflightRow]"
    )

    try require(
        preflightRow.contains("preflightRowIcon(row)") &&
            preflightRow.range(of: "preflightRowIcon(row)")!.lowerBound < preflightRow.range(of: "Text(row.title)")!.lowerBound &&
            preflightRow.contains(".frame(width: preflightTargetIconFrameWidth, height: 34, alignment: .leading)"),
        "Focus preflight rows must lead with the protected target icon stack before title/detail copy."
    )

    try require(
        preflightIcon.contains("case \"targets\":") &&
            preflightIcon.contains("if hasTimerProtectionTargets") &&
            preflightIcon.contains("focusTargetIdentityPreview(iconSize: 24, maxVisible: 3)"),
        "The 'What blocks' preflight row must use the real selected app/site target preview when blockers exist."
    )

    try require(
        preflightIcon.contains("case \"websites\", \"sync\":") &&
            preflightIcon.contains("if !activeSessionWebsiteDomains.isEmpty") &&
            preflightIcon.contains("ReFocusTargetSummaryMark(") &&
            preflightIcon.contains("kind: .websites") &&
            preflightIcon.contains("count: activeSessionWebsiteDomains.count") &&
            !preflightIcon.contains("WebsiteFaviconStack("),
        "Website and sync preflight rows must use one saved-site count mark when domains are known."
    )

    try require(
        fallbackIcon.contains("ReFocusFocusGlyph(kind: preflightGlyphKind(for: row), color: row.status.color, size: 28)"),
        "Generic ReFocus preflight glyphs must remain fallback-only for empty or non-target rows."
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

    print("Focus preflight target icons verified: compact preflight rows use target count marks and keep generic glyphs as fallback.")
} catch {
    let message = "Focus preflight target icons verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
