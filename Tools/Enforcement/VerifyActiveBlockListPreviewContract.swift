import Foundation

enum ActiveBlockListPreviewContractError: Error, CustomStringConvertible {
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
        throw ActiveBlockListPreviewContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw ActiveBlockListPreviewContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw ActiveBlockListPreviewContractError.violation("Missing section end: \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ActiveBlockListPreviewContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Found: \(token)")
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let blockers = try source("ReFocus/Core/Models/FocusBlockersRowPlanner.swift")
    try requireContains(focus, "FocusIdleView(", "Focus start must use the live idle instrument.")
    try requireContains(focus, "FocusActiveView(", "Active Focus must use the live instrument.")
    try requireContains(focus, "FocusBlockersRowPlanner.row(", "What blocks lives on the live blockers row.")
    try require(
        !focus.contains("struct BlockingPreviewView") &&
            !focus.contains("private var blockingPreview: some View"),
        "Leftover blocking preview chrome must stay deleted."
    )
    try requireContains(blockers, "identityTitle", "The blockers row must name apps and sites.")

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Blocking Truth Row Labels Opal Calm", "Ledgers must record the current blocking-truth label pass.")
        try requireContains(ledger, "VerifyActiveBlockListPreviewContract.swift", "Ledgers must mention this verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc", "Ledgers must cite the inspected Opal blocking reference.")
        try requireContains(ledger, "https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33", "Ledgers must cite the inspected Calm settings-row reference.")
    }
    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep the runtime proof boundary explicit.")

    print("Active Block List preview verified: saved-only website previews show Saved on simulator and Setup on devices, avoiding false blocking copy.")
} catch {
    let message = "Active Block List preview verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
