import Foundation

enum MacWebsiteBlockingGateError: Error, CustomStringConvertible {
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
        throw MacWebsiteBlockingGateError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacWebsiteBlockingGateError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func requireFileExists(_ path: String, _ message: String) throws {
    let url = root.appendingPathComponent(path)
    try require(FileManager.default.fileExists(atPath: url.path), message)
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = text.range(of: first),
          let secondRange = text.range(of: second) else {
        throw MacWebsiteBlockingGateError.missingContract(message)
    }

    try require(firstRange.lowerBound < secondRange.lowerBound, message)
}

do {
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let networkExtension = try source("ReFocus/Platform/macOS/NetworkExtensionManager.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let screenshotPath = "scratch/qa/mac-website-blocking-gate-20260617/mac-websites-turn-on-blocking.png"

    try requireContains(
        networkExtension,
        "func enableFilterAndWait(domains: Set<String>, blockingIsActive: Bool = false) async -> Bool",
        "NetworkExtensionManager must expose an awaited enable path so UI can know whether macOS accepted the filter."
    )
    try requireContains(
        networkExtension,
        "await enableFilterAndWait(domains: domains, blockingIsActive: blockingIsActive)",
        "The existing fire-and-forget enableFilter path must reuse the awaited enable implementation."
    )
    try requireContains(
        networkExtension,
        "status = \"Failed to save domains: \\(NetworkExtensionError.appGroupNotAvailable.localizedDescription)\"",
        "App Group save failure must be visible before claiming filter setup."
    )

    try requireContains(
        macWebsites,
        "@State private var isTurningOnMacBlocking = false",
        "MacWebsitesView must render a turning-on state instead of leaving the user guessing."
    )
    try requireContains(
        macWebsites,
        "private func turnOnMacWebsiteBlocking(startFocusAfterSetup: Bool = false) async",
        "MacWebsitesView must have one explicit Mac website blocking setup action."
    )
    try requireContains(
        macWebsites,
        "private var macWebsiteBlockingSetupDomains: Set<String>",
        "Mac Websites setup must compute the policy it sends to the Network Filter."
    )
    try requireContains(
        macWebsites,
        "var domains = websiteSyncManager.domains",
        "Mac Websites setup must stage the real saved domains instead of sending an empty policy."
    )
    try requireContains(
        macWebsites,
        "await networkManager.enableFilterAndWait(domains: macWebsiteBlockingSetupDomains)",
        "Mac Websites setup must not clear the active website policy while turning Mac blocking on."
    )
    try requireContains(
        macWebsites,
        "Turn on Mac to block sites.",
        "The disabled-filter state must plainly explain why saved sites are not blocking on Mac yet without old test-centric copy."
    )
    try requireContains(
        macWebsites,
        "Chrome still opens.",
        "The unsigned or entitlement-missing Mac filter state must explain that the site is saved here but Chrome blocking needs the signed app."
    )
    try requireContains(
        macWebsites,
        "return \"Set up Mac\"",
        "Website handoff cards must not show a fake Start Focus action when signing prevents Mac blocking."
    )
    try requireOrder(
        macWebsites,
        "if !networkManager.isEnabled {\n            if macBlockingNeedsSignedBuild",
        "return \"Saved here. Retry for iPhone.\"",
        "Mac-off and signed-build copy must win over sync-failure copy when Mac blocking is not set up."
    )
    try requireContains(
        macWebsites,
        "if !networkManager.isEnabled { return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on Mac\" }",
        "The global website next-action row must name Mac while Mac blocking is off without adding technical wording."
    )
    try require(
        !macWebsites.contains("private var handoffActionRow: some View"),
        "Mac website blocking gate verifier must reject stale receipt-local handoff rows."
    )
    try requireContains(
        macWebsites,
        "await turnOnMacWebsiteBlocking(startFocusAfterSetup: true)",
        "Ready-state website start actions must still turn on Mac blocking and continue into Focus from the guarded global row."
    )

    try requireContains(developmentStatus, "Mac Website Blocking Gate", "DEVELOPMENT_STATUS.md must record this blocking-gate pass.")
    try requireContains(designQA, "Mac Website Blocking Gate", "DESIGN_QA.md must record this blocking-gate pass.")
    try requireContains(mobbinReferences, "Mac Website Blocking Gate", "MOBBIN_REFERENCES.md must record this blocking-gate pass.")
    try requireContains(physicalQA, "Mac Website Blocking Gate", "PHYSICAL_DEVICE_QA.md must record that this is source/build proof, not physical Network Filter proof.")
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/16db13e7-38bd-41f0-a0fc-efd605c9ff90",
        "Mobbin references must cite the Opal one-state setup reference used for this gate."
    )
    try requireFileExists(screenshotPath, "Mac website blocking gate screenshot evidence must exist.")
    try requireContains(developmentStatus, screenshotPath, "DEVELOPMENT_STATUS.md must cite the blocking-gate screenshot evidence.")
    try requireContains(designQA, screenshotPath, "DESIGN_QA.md must cite the blocking-gate screenshot evidence.")
    try requireContains(physicalQA, screenshotPath, "PHYSICAL_DEVICE_QA.md must cite the blocking-gate screenshot evidence.")

    print("Mac website blocking gate verified: saved-site state stages real domains, uses one global Turn on Mac action while the Mac Network Extension is off, and evidence is ledgered.")
} catch {
    let message = "Mac website blocking gate verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
