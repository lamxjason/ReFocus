import Foundation

enum FocusEmptyBlockListPromptContractError: Error, CustomStringConvertible {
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
        throw FocusEmptyBlockListPromptContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FocusEmptyBlockListPromptContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw FocusEmptyBlockListPromptContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusEmptyBlockListPromptContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let summarySection = try section(
        focus,
        from: "private var focusProtectionSummaryText: String",
        to: "private var focusSetupWebsiteListRow: some View"
    )

    try requireContains(
        summarySection,
        "guard hasFocusProtectionTargets else",
        "Focus protection summary must special-case the empty block list before composing app/site counters."
    )
    try requireContains(
        summarySection,
        "return isTimerActive ? \"Timer only\" : \"Add apps or sites\"",
        "Empty Focus protection summary must be one next-step prompt, not two dead counters."
    )
    try requireContains(
        summarySection,
        "private var hasFocusProtectionTargets: Bool",
        "Focus protection summary must derive empty/non-empty state in one place."
    )
    try requireContains(
        summarySection,
        "private var focusProtectionActionLabel: String",
        "Focus protection pill must show Add/Edit/On/Timer based on the real target state."
    )
    try requireContains(
        summarySection,
        "return hasFocusProtectionTargets ? \"Edit\" : \"Add\"",
        "Empty Focus protection pill must invite adding targets instead of showing Edit."
    )
    try requireContains(
        summarySection,
        "private var focusProtectionAccessibilityLabel: String",
        "Focus protection accessibility label must avoid saying Blocking when nothing is actually selected."
    )
    try requireContains(
        focus,
        ".accessibilityLabel(focusProtectionAccessibilityLabel)",
        "Focus protection row must use the proof-honest accessibility label."
    )
    try require(
        !focus.contains(".accessibilityLabel(\"Blocking \\(focusProtectionSummaryText)\")"),
        "Focus protection row must not always prefix the empty target prompt with Blocking."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Focus Empty Block List Prompt",
            "All QA ledgers must record this first-scan empty block-list simplification."
        )
        try requireContains(
            ledger,
            "VerifyFocusEmptyBlockListPromptContract.swift",
            "All QA ledgers must mention the focused verifier."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/c355b42f-3141-4e99-baf4-4e0c1f04ed75",
            "Mobbin-backed QA must cite the inspected Opal active session sheet."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
            "Mobbin-backed QA must cite the inspected Opal focus setup sheet."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7",
            "Mobbin-backed QA must cite the inspected Opal selected blocker rows."
        )
    }

    try requireContains(
        physicalQA,
        "This source/build pass does **not** prove real Screen Time shields",
        "Physical QA must keep the runtime proof boundary explicit."
    )
    try requireContains(
        physicalQA,
        "live Mac/iPhone sync",
        "Physical QA must not imply live sync proof from this visual/copy pass."
    )

    print("Focus empty block-list prompt verified: the first-scan pill now uses one Add apps or sites prompt, an Add action, and proof-honest accessibility copy.")
} catch {
    let message = "Focus empty block-list prompt verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
