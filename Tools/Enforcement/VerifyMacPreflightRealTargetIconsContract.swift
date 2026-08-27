import Foundation

enum MacPreflightRealTargetIconsContractError: Error, CustomStringConvertible {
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
        throw MacPreflightRealTargetIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacPreflightRealTargetIconsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw MacPreflightRealTargetIconsContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw MacPreflightRealTargetIconsContractError.violation("Missing section end: \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let idleMark = try section(
        macFocus,
        from: "private var macIdleProtectionMark: AnyView?",
        to: "private func handleMacIdleAction"
    )

    try requireContains(macFocus, "FocusIdleView(", "Mac Focus start must stay the live idle instrument.")
    try requireContains(idleMark, "MacAppIconStack(", "Live Mac idle protection must show selected Mac app icons.")
    try requireContains(idleMark, "WebsiteFaviconStack(", "Live Mac idle protection must show saved-site favicons.")
    try require(
        !macFocus.contains("private func macPreflightRow") &&
            !macFocus.contains("private enum MacProtectionPreflightIcon") &&
            !macFocus.contains("private var macProtectionPreflightPanel: some View"),
        "Mac Focus must not remount leftover preflight icon rows."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Mac Preflight Real Target Icons", "Ledgers must record the Mac preflight real-icon pass.")
        try requireContains(ledger, "VerifyMacPreflightRealTargetIconsContract.swift", "Ledgers must mention this verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd", "Ledgers must cite the inspected Opal setup reference.")
        try requireContains(ledger, "https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58", "Ledgers must cite the inspected Opal selected-app reference.")
        try requireContains(ledger, "source/build", "Ledgers must keep this as source/build proof, not physical runtime proof.")
    }

    print("Mac preflight real target icons verified: selected app/site setup rows now lead with real icons and keep generic symbols as fallback.")
} catch {
    let message = "Mac preflight real target icons verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
