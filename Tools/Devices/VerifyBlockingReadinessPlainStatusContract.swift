import Foundation

enum BlockingReadinessPlainStatusError: Error, CustomStringConvertible {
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
        throw BlockingReadinessPlainStatusError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BlockingReadinessPlainStatusError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var cursor = text.startIndex
    for token in tokens {
        guard let range = text.range(of: token, range: cursor..<text.endIndex) else {
            throw BlockingReadinessPlainStatusError.missingContract(message)
        }
        cursor = range.upperBound
    }
}

let readiness = try source("Tools/Devices/VerifyPhysicalDeviceReadiness.swift")
let handoff = try source("Tools/Devices/RunPhysicalProofHandoff.swift")
let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
let premium = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try requireContains(
    readiness,
    "Blocking setup status",
    "Physical readiness output must start with a plain blocking setup status before the detailed audit."
)
try requireOrder(
    readiness,
    [
        "print(\"Blocking setup status\")",
        "print(\"Saved sites are ready. Blocking is not.\")",
        "print(plainBlockingNextSentence(",
        "for (index, action) in plainActions.enumerated()",
        "print(\"ReFocus physical device readiness\")"
    ],
    "The plain status must give the customer outcome, a state-aware next-action sentence, short numbered actions, and only then the full audit."
)

try requireContains(
    readiness,
    "func plainBlockingSetupActions(",
    "The physical readiness status must build setup actions from current readiness instead of printing stale fixed steps."
)
try requireContains(
    readiness,
    "Checking Apple Developer account access",
    "The physical readiness status must distinguish project team settings from the signed Apple Developer account needed for protected blocking entitlements."
)
try requireContains(
    readiness,
    "name: \"Apple Developer account\"",
    "The physical readiness report must include a first-class Apple Developer account row."
)
try requireContains(
    readiness,
    "Only free/personal team(s) found:",
    "The physical readiness report must explain when Xcode only has a Personal Team cached."
)
try requireContains(
    readiness,
    "Network Filter signing needs a paid Apple Developer account with the Network Extension capability enabled.",
    "The physical readiness report must name the account/capability gap that prevents Chrome/Safari blocking."
)
try requireContains(
    readiness,
    "if !developerAccountIsReady {\n        actions.append(\"Xcode: sign into a paid Apple Developer account with Network Extension enabled.\")",
    "The plain setup actions must put the paid Apple Developer account before certificate and browser testing steps."
)
try requireContains(
    readiness,
    "actions.append(\"iPhone: unlock, trust this Mac, turn on Developer Mode, and reconnect.\")",
    "The iPhone setup action must explain the real offline-device recovery path in plain language."
)
try requireContains(
    readiness,
    "actions.append(\"After these pass: start Focus and test a saved site in Chrome and Safari.\")",
    "The browser proof action must read as a later proof step until signing/device setup is actually ready."
)
try requireContains(
    readiness,
    "if !developmentTeamIsReady {\n        actions.append(\"ReFocus: run swift Tools/Signing/SetDevelopmentTeam.swift --auto\")",
    "The team setup action must only appear when DEVELOPMENT_TEAM is not already configured."
)
try requireContains(
    readiness,
    "if developmentTeamIsReady {\n    print(\"   - ReFocus project team is configured.\")",
    "The detailed validation checklist must acknowledge an already configured ReFocus team instead of asking for the helper again."
)

for sourceText in [handoff] {
    try requireContains(
        sourceText,
        "Saved sites are ready. Blocking is not.",
        "Physical proof handoffs must use the same plain saved-ready/blocking-not-ready outcome as readiness."
    )
    try requireContains(
        sourceText,
        "Start Focus. Test a saved site in Chrome and Safari.",
        "Physical proof handoffs must end with the real browser validation step."
    )
}

for sourceText in [websiteList, macWebsites, premium, settings] {
    try requireContains(
        sourceText,
        "ReFocus can save and sync your sites. Mac cannot stop Chrome until the signed filter setup passes.",
        "Visible Mac setup reports must explain the outcome before the technical signing reason."
    )
}

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    try requireContains(
        ledger,
        "Blocking Readiness Next Action Copy",
        "All QA ledgers must record the next-action blocking-readiness copy pass."
    )
}

try requireContains(
    mobbinReferences,
    "https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918",
    "Mobbin references must cite the inspected Opal setup-prerequisite screen."
)
try requireContains(
    mobbinReferences,
    "https://mobbin.com/screens/93ea9332-6a17-4f88-973d-bdd4fd68cc6c",
    "Mobbin references must cite the inspected Opal notification/permission continuation screen."
)
try requireContains(
    mobbinReferences,
    "https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc",
    "Mobbin references must cite the inspected Opal access-gate screen."
)

print("Blocking readiness next-action copy verified: saved sites, setup blockers, and real browser proof are separated before any detailed audit output.")
