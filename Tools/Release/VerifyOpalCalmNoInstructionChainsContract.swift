import Foundation

enum OpalCalmNoInstructionChainsContractError: Error, CustomStringConvertible {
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
        throw OpalCalmNoInstructionChainsContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmNoInstructionChainsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

func swiftSourcesUnderReFocus() throws -> [(path: String, text: String)] {
    let refocusRoot = root.appendingPathComponent("ReFocus")
    guard let enumerator = FileManager.default.enumerator(at: refocusRoot, includingPropertiesForKeys: [.isRegularFileKey]) else {
        throw OpalCalmNoInstructionChainsContractError.missingFile("ReFocus")
    }

    var sources: [(String, String)] = []
    for case let url as URL in enumerator {
        guard url.pathExtension == "swift" else { continue }
        let values = try url.resourceValues(forKeys: [.isRegularFileKey])
        guard values.isRegularFile == true else { continue }
        let relativePath = url.path.replacingOccurrences(of: root.path + "/", with: "")
        sources.append((relativePath, try String(contentsOf: url, encoding: .utf8)))
    }
    return sources
}

do {
    let appContent = try source("ReFocus/App/ContentView.swift")
    let stats = try source("ReFocus/Features/Stats/StatsView.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let websiteSyncManager = try source("ReFocus/Core/Managers/WebsiteSyncManager.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(appContent, "Mac and iPhone", "Onboarding should keep the Mac/iPhone promise short.")
    try requireContains(stats, "\\(pairedDeviceProgressLabel) appears in Activity.", "Activity should describe the result without a Then chain.")
    try requireContains(paywall, "Block sites on Mac and iPhone", "Paywall should sell the concrete saved-sites outcome.")
    try requireContains(paywall, "Add sites once. Use them on Mac and iPhone.", "Paywall should explain shared sites in one calm sentence.")
    try requireContains(paywall, "Turn on Mac. Start Focus.", "Mac paywall setup should split actions.")
    try requireContains(paywall, "Open ReFocus on \\(otherPremiumDeviceName). Sign in with Apple. Save \\(otherPremiumDeviceName). Start Focus.", "Copied paywall report should avoid comma-plus-then chains and vague device copy.")
    try requireContains(paywall, "Start Focus. Test a saved site in Chrome and Safari.", "Mac setup report should split start and test actions.")
    try requireContains(focusSession, "Choose what to block.", "Focus start should use one plain next action.")
    try requireContains(focusSession, "Choose what to block.", "Focus empty target copy should avoid internal blocker wording.")
    try requireContains(macFocus, "All set.", "Mac Focus set copy should not narrate a second step.")
    try requireContains(macFocus, "Choose sites or apps", "Mac Focus empty target copy should avoid internal blocker wording.")
    try requireContains(websiteSyncManager, "Sync could not finish. Refresh your account. Try again.", "User-facing sync error should avoid then retry.")

    let oldPhrases = [
        "Add sites. They appear on Mac and iPhone.",
        "Turn on Mac blocking, then start Focus.",
        "Open ReFocus on the other device, sign in with Apple, save that device, then start Focus.",
        "Then start Focus and test a saved site in Chrome and Safari.",
        "Choose one site or app, then start.",
        "Pick blockers, then start.",
        "Start Focus, then try one blocked app or website.",
        "Sync could not finish. Refresh your account, then retry.",
        "Then Mac and iPhone show up in Activity."
    ]

    for (path, text) in try swiftSourcesUnderReFocus() {
        for oldPhrase in oldPhrases {
            try requireNotContains(text, oldPhrase, "\(path) must not keep old instruction-chain UI copy.")
        }
    }

    let ledgerNeedles = [
        "Opal Calm No Instruction Chains",
        "VerifyOpalCalmNoInstructionChainsContract.swift",
        "Mac and iPhone",
        "Mac or iPhone appears in Activity.",
        "Block sites on Mac and iPhone",
        "Choose what to block",
        "Set",
        "Sync could not finish. Refresh your account. Try again.",
        "https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9",
        "https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d",
        "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff",
        "https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the Opal/Calm no-instruction-chain pass.")
        }
    }

    print("Opal/Calm no-instruction-chain copy verified: onboarding, Activity, paywall, Focus, Mac Focus, and sync errors avoid chained UI instructions.")
} catch {
    let message = "Opal/Calm no-instruction-chain verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
