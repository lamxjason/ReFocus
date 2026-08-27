import Foundation

enum FocusOneScreenStartContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/focus-one-screen-start-20260622/iphone17-focus-one-screen.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusOneScreenStartContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FocusOneScreenStartContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw FocusOneScreenStartContractError.missingContract("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusOneScreenStartContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(focus, "FocusIdleView(", "Idle Focus must stay one instrument.")
    try requireContains(focus, "FocusActiveView(", "Active Focus must stay one instrument.")
    try requireContains(focus, "focusProtectionIconStack", "Selected blockers must show real app/site icons before the session starts.")
    try requireNotContains(focus, "private var focusSessionHeroCard: some View", "Leftover dashboard hero cards stay deleted.")
    try requireNotContains(focus, "private var focusSetupHeroCard: some View", "Leftover setup hero cards stay deleted.")
    try requireNotContains(focus, "private var timerBelowRingContent: some View", "Inactive Focus must not remount leftover lower dashboards.")
    try requireNotContains(focus, "private var modeSelector: some View", "Inactive prepared Focus must not show the old mode grid.")
    try requireNotContains(focus, "Text(mode.displayTitle)", "Leftover Now/Schedule toggle labels stay deleted.")
    try requireNotContains(focus, "Image(systemName: mode.iconName)", "Leftover Now/Schedule toggle icons stay deleted.")

    let ledgers = [designQA, developmentStatus, mobbinReferences, physicalQA]
    for ledger in ledgers {
        try requireContains(ledger, "Focus One-Screen Start", "All QA ledgers must record the one-screen Focus simplification.")
        try requireContains(ledger, "VerifyFocusOneScreenStartContract.swift", "All QA ledgers must mention the guard for this product decision.")
        try requireContains(ledger, screenshotPath, "All QA ledgers must cite the fresh iPhone Focus screenshot.")
        try requireContains(ledger, "https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b", "Mobbin-backed QA must cite the Opal app-selection flow.")
        try requireContains(ledger, "https://mobbin.com/screens/491d3329-d6ac-4b62-852e-cf7b5f292e0c", "Mobbin-backed QA must cite the Opal start-focus screen.")
        try requireContains(ledger, "https://mobbin.com/screens/e683f96d-e3e9-4165-8668-28a35d947d3c", "Mobbin-backed QA must cite the WhatsApp calm list reference.")
    }

    let screenshot = root.appendingPathComponent(screenshotPath)
    try require(FileManager.default.fileExists(atPath: screenshot.path), "Fresh iPhone one-screen Focus screenshot must exist.")

    print("Focus one-screen start verified: selected blockers render as one icon-led row, the inactive mode grid is gone, and Mobbin evidence is recorded.")
} catch {
    let message = "Focus one-screen start verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
