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

    let timerPreviewCall = try section(
        focus,
        from: "private var blockingPreview: some View",
        to: "// MARK: - Computed Properties"
    )
    let schedulePreviewCall = try section(
        focus,
        from: "private var scheduleBlockingPreview: some View",
        to: "private var emptySchedulePrompt: some View"
    )
    let previewStateLabels = try section(
        focus,
        from: "private var blockingPreviewStateLabel: String",
        to: "private var isIOSSimulatorBuild: Bool"
    )
    let iOSPreview = try section(
        focus,
        from: "#if os(iOS)\nstruct BlockingPreviewView: View",
        to: "#else\nstruct BlockingPreviewView: View"
    )
    let macPreview = try section(
        focus,
        from: "#else\nstruct BlockingPreviewView: View",
        to: "#endif\n\n// MARK: - Mode Chip"
    )
    let protectionActionLabel = try section(
        focus,
        from: "private var focusProtectionActionLabel: String",
        to: "private var focusProtectionAccessibilityLabel: String"
    )

    try requireContains(timerPreviewCall, "stateLabel: blockingPreviewStateLabel", "Timer preview must use the shared active/saved/setup state label.")
    try requireContains(schedulePreviewCall, "stateLabel: scheduleBlockingPreviewStateLabel", "Schedule preview must use the shared active/saved/setup state label.")
    try requireContains(previewStateLabels, "return isIOSSimulatorBuild ? \"Saved\" : \"Setup\"", "Saved-only website previews must not imply active blocking when Safari setup is missing.")
    try requireContains(previewStateLabels, "return \"Setup\"", "Non-iOS fallback should also use setup language instead of a platform noun.")
    try requireNotContains(previewStateLabels, "\"Safari\"", "Active preview badges should not use Safari as a cryptic status label.")
    try requireContains(protectionActionLabel, "return isIOSSimulatorBuild ? \"Edit\" : \"Setup\"", "Protection action labels must use setup language on real devices.")
    try requireNotContains(protectionActionLabel, "\"Safari\"", "Protection action labels should not expose Safari as a status.")
    try requireContains(iOSPreview, "Text(\"What blocks\")", "Blocking preview must keep one recognizable object row.")
    try requireContains(macPreview, "Text(\"What blocks\")", "Mac blocking preview must keep the same object-row language.")
    try requireContains(iOSPreview, "WebsiteFavicon(domain: domain, size: iconSize, style: .bare)", "Selected websites should render as clean object icons.")
    try requireContains(macPreview, "WebsiteFavicon(domain: domain, size: iconSize, style: .bare)", "Selected Mac websites should render as clean object icons.")
    try requireContains(iOSPreview, "targetTokenIcon", "Selected iOS app/category targets should render with native Screen Time icons.")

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
