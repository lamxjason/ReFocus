import Foundation

enum SimulatorBlockingHandoffPlainCopyContractError: Error, CustomStringConvertible {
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
        throw SimulatorBlockingHandoffPlainCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SimulatorBlockingHandoffPlainCopyContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SimulatorBlockingHandoffPlainCopyContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

do {
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let screenshotPaths = [
        "scratch/qa/website-focus-first-copy-20260623/iphone17-websites-focus-first.png",
        "scratch/qa/website-simulator-use-iphone-copy-20260623/iphone17-websites-use-iphone.png",
        "scratch/qa/simulator-blocking-handoff-plain-copy-20260621/iphone17-focus-after.png"
    ]

    for path in screenshotPaths {
        try requireFile(path)
    }

    try requireContains(websites, "Start Focus when ready.", "Website simulator header must lead with the focus action instead of repeating saved-state copy.")
    try requireContains(websites, "if isIOSSimulatorBuild { return \"Ready for Focus\" }", "Website simulator primary title must show the ready state instead of repeating the button copy.")
    try requireContains(websites, "if isIOSSimulatorBuild { return \"Start\" }", "Website simulator action must stay short and direct without sounding like setup debt.")
    try requireContains(websites, ".alert(\"Start Focus\"", "Website simulator alert must start from the focus action.")
    try requireContains(websites, "Blocking starts on iPhone or in the signed Mac app.", "Website simulator alert must give the real blocking routes in plain copy.")
    try requireContains(websites, "private var shouldShowWebsiteCountBadge: Bool", "Website first scan must not use a one-site count as the header hero.")
    try requireContains(websites, "displayedWebsiteCount > 1", "Website header count badge should only appear when it helps scan a larger list.")
    try requireContains(websites, "if !savedWebsiteListSubtitle.isEmpty", "Saved-list subtitle should stay hidden when it would only repeat the ready state.")
    try requireContains(websites, "Preview only", "Website simulator setup strip must label the preview state without saying Use iPhone.")
    try requireContains(websites, "Saved sites block on iPhone or the signed Mac app.", "Website simulator setup strip must explain the real blocking destination plainly.")
    try requireContains(websites, "Details", "Website simulator setup action must not say Use iPhone.")
    try requireNotContains(websites, "Test on iPhone", "Website simulator copy must not use QA test language as a visible product label.")
    try requireNotContains(websites, "Set up iPhone", "Website simulator copy must not sound like the user is in the wrong app.")
    try requireNotContains(websites, "Use iPhone", "Website simulator copy must not tell people to use a device as the primary action.")
    try requireNotContains(websites, "A real iPhone blocks Safari during Focus.", "Website simulator copy must not use stiff real-device phrasing in the first scan.")
    try requireNotContains(websites, "Saved here only", "Website simulator copy must not return to the awkward saved-here-only label.")
    try requireNotContains(websites, "Simulator only saves", "Website simulator copy must not return to simulator-internal wording.")
    try requireNotContains(websites, "Use Mac app", "Website simulator actions must not make Mac the primary answer for an iPhone preview.")
    try requireNotContains(websites, "Saved. Use Mac or iPhone to block.", "Website simulator copy must not return to vague Mac/iPhone handoff language.")
    try requireNotContains(websites, "Saved. Use iPhone or Mac to block.", "Website simulator copy must not return to the older handoff-first header.")
    try requireNotContains(websites, "Block on Mac or iPhone", "Website simulator title must not imply the simulator can block.")
    try requireNotContains(websites, "Simulator can't block Chrome", "Website simulator alert should not frame the state as a Chrome-only failure.")

    try requireContains(focus, "Websites saved.", "Focus start simulator proof must keep the saved-list state clear.")
    try requireContains(focus, "Start Focus anytime.", "Focus start simulator proof must stay calm and avoid device-handoff wording.")
    try requireContains(focus, "performSimulatorSavedSitesStart(allowEmptyProtection: allowEmptyProtection)", "Focus start simulator action must use the normal Start Focus path without pretending the simulator blocks.")
    try requireNotContains(focus, "return \"Test on iPhone\"", "Focus start simulator action must not return to QA handoff copy.")
    try requireNotContains(focus, "Use real iPhone", "Focus start simulator copy must not return to the clunky QA phrase.")
    try requireNotContains(focus, "Set up on iPhone", "Focus start simulator copy must not sound like the user is on the wrong device.")
    try requireNotContains(focus, "Simulator saves sites. iPhone blocks them.", "Focus start must not imply any simulator/iPhone can enforce without a real device.")

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Website One Site First Scan Opal Calm", "All ledgers must record the latest one-site first-scan simplification pass.")
        try requireContains(ledger, "iphone17-websites-after.png", "All ledgers must record the latest Websites screenshot.")
        try requireContains(ledger, "https://mobbin.com/screens/1c506fb0-0146-49c2-9cf6-fd8466c9d705", "All ledgers must cite the inspected Opal saved-distraction reference.")
        try requireContains(ledger, "https://mobbin.com/screens/fd29ca49-45e8-4339-b27b-4d427e76a6eb", "All ledgers must cite the inspected Calm simple-list reference.")
    }

    try requireContains(physicalQA, "physical runtime proof still blocked", "Physical QA must keep the real-device proof boundary visible.")
    try requireContains(physicalQA, "does **not** prove real Screen Time shields", "Physical QA must not overclaim actual blocking.")

    print("Simulator blocking handoff plain copy verified: Websites avoids one-site hero anchoring, uses Ready for Focus plus Start, cites Opal/Calm references, and keeps runtime proof gated.")
} catch {
    let message = "Simulator blocking handoff plain-copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
