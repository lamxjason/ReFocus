import Foundation

enum SyncSignInNextStepContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing expected sync sign-in next-step contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SyncSignInNextStepContractError.missingFile(relativePath)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: Bool, _ message: String) throws {
    if !condition {
        throw SyncSignInNextStepContractError.missingPattern(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

func section(_ text: String, from startMarker: String, to endMarker: String) throws -> String {
    guard let start = text.range(of: startMarker) else {
        throw SyncSignInNextStepContractError.missingPattern("Missing section start: \(startMarker)")
    }
    guard let end = text[start.upperBound...].range(of: endMarker) else {
        throw SyncSignInNextStepContractError.missingPattern("Missing section end: \(endMarker)")
    }
    return String(text[start.lowerBound..<end.lowerBound])
}

func run() throws {
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")

    let bodySection = try section(syncSignIn, from: "var body: some View", to: "private var signInButton")
    let bootstrapSection = try section(syncSignIn, from: "private func finishInitialSyncBootstrap() async", to: "private func retrySyncBootstrap() async")
    let routeSection = try section(syncSignIn, from: "private func continueToRoute(tab: String, screen: String)", to: "private func handleAuthorization")

    try requireContains(
        bodySection,
        "syncNextStepPanel",
        "Authenticated paid users must see the dynamic next-step panel instead of a generic setup loop."
    )
    try requireNotContains(
        bodySection,
        "syncConnectedPanel",
        "The old always-setup connected panel must not remain in the visible paid/authenticated path."
    )

    try requireContains(
        syncSignIn,
        "private var syncSetupNeedsFinish: Bool",
        "Sync sign-in must explicitly separate unfinished current-device setup from later paid setup steps."
    )
    try requireContains(
        syncSignIn,
        "Text(isRetryingSync ? \"Saving\" : \"Save on \\(currentDeviceName)\")",
        "Recovery CTA must use the same Save on Mac/iPhone action as the primary setup path."
    )
    try requireContains(
        syncSignIn,
        "return \"Add sites\"",
        "Next step must point paid users with no websites to website setup."
    )
    try requireContains(
        syncSignIn,
        "return \"Open \\(otherDeviceName)\"",
        "Next step must tell paid users when the other device has not been seen yet."
    )
    try requireContains(
        syncSignIn,
        "return \"Start Focus\"",
        "Next step must let ready paid users move into Focus instead of staying in setup."
    )
    try requireContains(
        syncSignIn,
        "continueToRoute(tab: \"blocks\", screen: \"websites\")",
        "Add-website next step must route directly to Websites."
    )
    try requireContains(
        syncSignIn,
        "if !deviceRegistry.hasRecentlySeenOtherDevice {\n            onSignedIn()\n            return\n        }",
        "Missing-other-device next step must keep the sheet simple: close after Open Mac/iPhone instead of routing into Settings."
    )
    try requireNotContains(
        syncSignIn,
        "continueToRoute(tab: \"settings\", screen: \"connected-devices\")",
        "Sync sign-in must not send the Open Mac/iPhone handoff into another Settings screen."
    )
    try requireContains(
        syncSignIn,
        "continueToRoute(tab: \"focus\", screen: \"start-session\")",
        "Ready next step must route to the Focus start path."
    )
    try requireContains(
        syncSignIn,
        "continueToRoute(tab: \"settings\", screen: \"protection-diagnostics\")",
        "Help must keep routing to diagnostics with an explicit settings tab."
    )
    try requireNotContains(
        bootstrapSection,
        "onSignedIn()",
        "Successful initial sync bootstrap must not dismiss the sheet before the paid next-step panel can show."
    )
    try requireContains(
        routeSection,
        "onSignedIn()",
        "The sheet should dismiss only when the user chooses a concrete next route."
    )

    try requireContains(
        developmentStatus,
        "Sync Sign-In Save On Mac iPhone",
        "Development status must record the sync sign-in next-step pass."
    )
    try requireContains(
        physicalQA,
        "Sync Sign-In Save On Mac iPhone",
        "Physical QA must record the source/build proof and physical-runtime boundary."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a",
        "Mobbin references must cite the inspected Opal paid setup reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "Mobbin references must cite the inspected Calm account/settings reference."
    )
    try requireContains(
        designQA,
        "Sync Sign-In Save On Mac iPhone",
        "Design QA must record the paid sync next-step correction."
    )

    print("Sync sign-in next step verified: paid authenticated users see Save on Mac/iPhone, Add sites, Open Mac/iPhone, or Start Focus without a Settings detour.")
}

do {
    try run()
} catch {
    let message = "Sync sign-in next-step verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
