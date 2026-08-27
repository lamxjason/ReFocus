import Foundation

enum NoVagueBothDeviceCopyError: Error, CustomStringConvertible {
    case missingFile(String)
    case failed(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .failed(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

let screenshotPaths = [
    "scratch/qa/opal-calm-app-store-billing-20260625/iphone17-paywall-unpaid.png",
    "scratch/qa/opal-calm-app-store-billing-20260625/iphone17-premium-settings.png",
    "scratch/qa/opal-calm-app-store-billing-20260625/iphone17-sync-signin-recovery.png"
]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw NoVagueBothDeviceCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw NoVagueBothDeviceCopyError.failed(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

let auditedFiles = [
    "ReFocus/App/ContentView.swift",
    "ReFocus/Features/Apps/BlocksOverviewView.swift",
    "ReFocus/Features/Premium/PremiumPaywallView.swift",
    "ReFocus/Features/Premium/SyncSignInView.swift",
    "ReFocus/Features/Settings/SettingsView.swift",
    "ReFocus/Features/Stats/StatsView.swift",
    "ReFocus/Features/Timer/FocusSessionView.swift",
    "ReFocus/Platform/macOS/MacFocusView.swift"
]

let bannedVisiblePhrases = [
    "Saved on both",
    "same saved sites on both",
    "shows up on both",
    "Use history on both",
    "saved sites on both",
    "Upgrade to use both",
    "same account on both",
    "Open ReFocus there",
    "Sign in there",
    "saved sites are ready there",
    "use them there"
]

do {
    var sourcesByPath: [String: String] = [:]
    for path in screenshotPaths {
        let screenshot = root.appendingPathComponent(path)
        try require(FileManager.default.fileExists(atPath: screenshot.path), "Missing screenshot evidence: \(path)")
    }

    for path in auditedFiles {
        let text = try source(path)
        sourcesByPath[path] = text
        for phrase in bannedVisiblePhrases {
            try requireNotContains(
                text,
                phrase,
                "\(path) must say Mac and iPhone instead of vague visible copy: \(phrase)"
            )
        }
    }

    let contentView = sourcesByPath["ReFocus/App/ContentView.swift"] ?? ""
    let blocksOverview = sourcesByPath["ReFocus/Features/Apps/BlocksOverviewView.swift"] ?? ""
    let syncSignIn = sourcesByPath["ReFocus/Features/Premium/SyncSignInView.swift"] ?? ""
    let settings = sourcesByPath["ReFocus/Features/Settings/SettingsView.swift"] ?? ""
    let stats = sourcesByPath["ReFocus/Features/Stats/StatsView.swift"] ?? ""
    let focus = sourcesByPath["ReFocus/Features/Timer/FocusSessionView.swift"] ?? ""
    let macFocus = sourcesByPath["ReFocus/Platform/macOS/MacFocusView.swift"] ?? ""
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        contentView,
        "detail: \"Saved on Mac and iPhone.\"",
        "Onboarding Safari setup must use explicit Mac and iPhone language."
    )
    try requireContains(
        blocksOverview,
        "return \"Sign in once on Mac and iPhone.\"",
        "Blocks overview sync setup must name Mac and iPhone instead of both."
    )
    try requireContains(
        stats,
        "title: \"Sync Mac and iPhone\"",
        "Activity setup must name Mac and iPhone instead of both."
    )
    try requireContains(
        settings,
        "return \"Saved sites on Mac and iPhone.\"",
        "Settings connected-devices detail must name Mac and iPhone."
    )
    try requireContains(
        settings,
        "if !premiumManager.isPremium { return \"Saved sites on Mac and iPhone\" }",
        "Settings pairing handoff must use explicit paid-sync copy."
    )
    try requireContains(
        syncSignIn,
        "return \"Sign in once on \\(otherDeviceName).\"",
        "Sync Sign-In other-device copy must name the actual device."
    )
    try requireContains(
        syncSignIn,
        "return \"Open ReFocus on \\(otherDeviceName).\"",
        "Sync Sign-In open action must name the actual device."
    )
    try requireContains(
        syncSignIn,
        "title: \"Sites\"",
        "Sync Sign-In first status row must avoid repeating the page title."
    )
    try requireContains(
        syncSignIn,
        "private var currentDeviceSnapshotIsRedundant: Bool",
        "Sync Sign-In recovery must hide the duplicate current-device snapshot row while the primary card already targets this device."
    )
    try requireContains(
        syncSignIn,
        "return \"Done\"",
        "Sync Sign-In recovery action must use the current calm continuation model."
    )
    try requireContains(
        syncSignIn,
        "\"Saved.\"",
        "Sync Sign-In recovery copy must stay short and plain."
    )
    try requireContains(
        focus,
        "return \"\\(activeBlockedSiteCount) saved site\\(activeBlockedSiteCount == 1 ? \"\" : \"s\")\"",
        "Focus summary must avoid vague both-device copy while still distinguishing saved sites from iPhone-only web domains."
    )
    try requireContains(
        macFocus,
        "FocusIdleView(",
        "Mac Focus start must stay the live idle instrument."
    )
    try requireNotContains(
        macFocus,
        "return \"Saved on Mac and iPhone.\"",
        "Mac Focus start must not claim Mac and iPhone from leftover unused helper copy."
    )
    try requireNotContains(
        macFocus,
        "detail: \"Saved sites on Mac and iPhone.\"",
        "Mac Focus start must not claim Mac and iPhone from leftover unused premium handoff."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "No Vague Both Device Copy",
            "All ledgers must record the no-vague-both-device copy pass."
        )
        try requireContains(
            ledger,
            "Opal Calm Paid Setup No There Copy",
            "All ledgers must record the paid setup no-there copy pass."
        )
        for screenshotPath in screenshotPaths {
            try requireContains(
                ledger,
                screenshotPath,
                "All ledgers must record the fresh paid/setup screenshot evidence: \(screenshotPath)"
            )
        }
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b",
        "Mobbin references must cite the Calm settings-row reference for explicit, quiet device copy."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "Mobbin references must cite the Opal focus setup reference for the setup-before-start model."
    )

    print("No vague both-device copy verified: core setup, Focus, Activity, Settings, and Mac sync surfaces name Mac and iPhone explicitly.")
} catch {
    let message = "No vague both-device copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
