import Foundation

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func read(_ path: String) throws -> String {
    try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    guard text.contains(needle) else {
        throw NSError(domain: "VerifyMacCannotBlockPlainSetupContract", code: 1, userInfo: [
            NSLocalizedDescriptionKey: "\(message)\nMissing: \(needle)"
        ])
    }
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    guard !text.contains(needle) else {
        throw NSError(domain: "VerifyMacCannotBlockPlainSetupContract", code: 2, userInfo: [
            NSLocalizedDescriptionKey: "\(message)\nUnexpected: \(needle)"
        ])
    }
}

let settings = try read("ReFocus/Features/Settings/SettingsView.swift")
let premium = try read("ReFocus/Features/Premium/PremiumPaywallView.swift")
let timerSync = try read("ReFocus/Core/Managers/TimerSyncManager.swift")
let networkManager = try read("ReFocus/Platform/macOS/NetworkExtensionManager.swift")
let developmentStatus = try read("DEVELOPMENT_STATUS.md")
let designQA = try read("DESIGN_QA.md")
let mobbinReferences = try read("MOBBIN_REFERENCES.md")
let physicalQA = try read("PHYSICAL_DEVICE_QA.md")

for source in [settings, premium] {
    try requireContains(
        source,
        "Chrome still opens.",
        "Visible Mac setup copy must describe the browser outcome without signing jargon."
    )
    try requireContains(
        source,
        "if macBlockingNeedsSignedBuild { return \"Set up\" }",
        "Visible Mac setup status must use a plain setup-needed state."
    )
    try requireNotContains(
        source,
        "Use the signed Mac app before relying on Chrome blocking.",
        "Visible Mac setup copy must not expose signing language as the normal explanation."
    )
}

try requireContains(
    settings,
    "return \"Chrome not blocked\"",
    "Settings and paid setup should share the Websites cannot-block state title."
)
try requireContains(
    timerSync,
    "Chrome still opens. Set up Mac before starting Focus.",
    "Start refusal copy should name the Chrome outcome and route to Set up Mac."
)
try requireContains(
    networkManager,
    "Mac app cannot block websites yet.",
    "Network Extension user-facing error copy should avoid entitlement jargon."
)

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    try requireContains(
        ledger,
        "Mac Cannot Block Plain Setup",
        "All QA ledgers must record the plain Mac cannot-block setup pass."
    )
}

try requireContains(
    mobbinReferences,
    "https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862",
    "Mobbin references must cite the Opal prerequisite setup screen for this pass."
)
try requireContains(
    physicalQA,
    "Developer Mode is disabled",
    "Physical QA must capture the fresh iPhone blocker while keeping Mac runtime proof blocked."
)

print("Mac cannot-block plain setup verified: Settings, Premium, start refusals, and Network Extension errors use plain browser-outcome copy while physical proof remains gated.")
