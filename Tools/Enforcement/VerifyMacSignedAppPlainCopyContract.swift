import Foundation

enum MacSignedAppPlainCopyContractError: Error, CustomStringConvertible {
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
        throw MacSignedAppPlainCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacSignedAppPlainCopyContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireNotContains(_ source: String, _ token: String, _ message: String) throws {
    try require(!source.contains(token), message)
}

do {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let premium = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let networkExtension = try source("ReFocus/Platform/macOS/NetworkExtensionManager.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for appSource in [sharedWebsites, macWebsites] {
        try requireContains(appSource, "Set up Mac", "Website surfaces must route the unsigned Mac state to one plain setup action.")
        try requireContains(appSource, "Chrome still opens.", "Website surfaces must name the signed ReFocus requirement behind the saved-but-not-blocking Chrome outcome.")
        try requireContains(appSource, "Set up Mac to block it.", "Website headers must point saved-but-unsigned Macs at the setup action instead of sounding like a normal off toggle.")
        try requireNotContains(appSource, "return \"Saved. Chrome still opens.\"", "Website headers must not fall back to the vague saved-but-not-blocking state.")
        try requireNotContains(appSource, "Install signed app", "Website surfaces must not use install/build wording in the first viewport.")
        try requireNotContains(appSource, "Install signed Mac app", "Website surfaces must not use technical install-state copy in the first viewport.")
        try requireNotContains(appSource, "Install a signed Mac app before sites can block here.", "Website surfaces must avoid build-style signed-app wording in the first viewport.")
        try requireNotContains(appSource, "Saved only. Install a signed Mac app before sites can block here.", "Website surfaces must not bury the repair action in technical saved-only copy.")
        try requireNotContains(appSource, "Saved. Mac blocking is off.", "Website headers must not make unsigned Mac blocking sound like a normal off toggle.")
        try requireNotContains(appSource, "Saved, Set up Mac blocking.", "Website headers must not use vague setup-only cannot-block language.")
    }

    try requireContains(macWebsites, "Chrome still opens.", "Mac Websites setup detail must explain the signed ReFocus requirement.")
    try requireContains(macFocus, "Chrome still opens.", "Mac Focus preflight must explain the signed ReFocus requirement.")
    try requireContains(macFocus, "return \"Set up Mac\"", "Mac Focus primary action must stay short when signing prevents website blocking.")
    try requireNotContains(macFocus, "return \"Fix Mac Blocking\"", "Mac Focus primary action must not reintroduce heavy blocking copy.")
    try requireNotContains(macFocus, "Mac build cannot block websites yet.", "Mac Focus must keep build/runtime details out of the first viewport.")
    try requireNotContains(macFocus, "Install a signed Mac app before websites can block here.", "Mac Focus must avoid build-style signed-app wording in the first viewport.")

    for appSource in [settings, premium] {
        try requireContains(appSource, "Chrome still opens.", "Paid/setup surfaces must explain the cannot-block state in plain browser language.")
        try requireNotContains(appSource, "Install a signed Mac app before websites can block here.", "Paid/setup surfaces must not use build-style signed-app wording.")
        try requireNotContains(appSource, "Use the signed Mac app before relying on Chrome blocking.", "Paid/setup surfaces must not expose signing language in normal setup copy.")
    }

    try requireContains(settings, "return \"Chrome not blocked\"", "Settings setup title may keep the plain cannot-block state outside the Websites first viewport.")
    try requireContains(settings, "title: \"Website blocking\"", "Settings must label the Mac browser blocker in product language, not Network Extension terminology.")
    try requireContains(premium, "Chrome still opens.", "Premium setup must preserve the cannot-block boundary without signing jargon.")
    try requireContains(networkExtension, "status = \"Chrome not blocked\"", "NetworkExtensionManager's visible missing-entitlement status must use product setup language.")
    try requireNotContains(networkExtension, "Needs Signed App", "The visible runtime status must not expose signed-app jargon.")

    try requireContains(designQA, "Mac Signed App Plain Copy", "DESIGN_QA.md must record this signed-app copy pass.")
    try requireContains(developmentStatus, "Mac Signed App Plain Copy", "DEVELOPMENT_STATUS.md must record this signed-app copy pass.")
    try requireContains(physicalQA, "Mac Signed App Plain Copy", "PHYSICAL_DEVICE_QA.md must preserve the physical-proof boundary for this pass.")
    try requireContains(mobbinReferences, "Mac Signed App Plain Copy", "MOBBIN_REFERENCES.md must record this Mobbin-backed copy pass.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/e2c948f1-cd18-4012-ae50-e0e39a2382d9", "Mobbin references must cite the Opal permission setup screen.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f", "Mobbin references must cite the Opal app-list status screen.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/d9e77656-3674-4a7b-8733-214baae75932", "Mobbin references must cite the Opal list setup screen.")
    try requireContains(physicalQA, "does **not** prove Chrome blocking", "Physical QA must explicitly keep real browser blocking unproven.")

    print("Mac signed-app plain copy verified: the unsigned Mac website-blocking state leads Websites with setup-first copy and keeps real Chrome blocking proof separate.")
} catch {
    let message = "Mac signed-app plain-copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
