import Foundation

enum SyncSignInYearlyPlanHandoffContractError: Error, CustomStringConvertible {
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
        throw SyncSignInYearlyPlanHandoffContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SyncSignInYearlyPlanHandoffContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SyncSignInYearlyPlanHandoffContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw SyncSignInYearlyPlanHandoffContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func ledgerSection(named header: String, in text: String) throws -> String {
    guard let startRange = text.range(of: header) else {
        throw SyncSignInYearlyPlanHandoffContractError.violation("Missing ledger header: \(header)")
    }
    let remaining = startRange.upperBound..<text.endIndex
    let endRange = text.range(of: "\n## ", range: remaining)
    let endIndex = endRange?.lowerBound ?? text.endIndex
    return String(text[startRange.lowerBound..<endIndex])
}

do {
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let app = try source("ReFocus/App/ReFocusApp.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let screenshotPath = "scratch/qa/goal-continuation-20260626/sync-signin-yearly-plan-handoff/sync-signin-yearly-plan-macos.png"

    let headerTitle = try section(syncSignIn, from: "private var headerTitle: String", to: "private var headerSubtitle: String")
    let headerSubtitle = try section(syncSignIn, from: "private var headerSubtitle: String", to: "private var primarySyncActionSection: some View")
    let premiumPanel = try section(syncSignIn, from: "private var premiumRequiredPanel: some View", to: "private var linkedDeviceSnapshotSection: some View")
    let thisDeviceDetail = try section(syncSignIn, from: "private var linkedThisDeviceDetail: String", to: "private var linkedThisDeviceStatus: String")
    let thisDeviceStatus = try section(syncSignIn, from: "private var linkedThisDeviceStatus: String", to: "private var linkedThisDeviceTone: ReFocusLinkMark.Tone")
    let otherDeviceDetail = try section(syncSignIn, from: "private var linkedOtherDeviceDetail: String", to: "private var linkedOtherDeviceStatus: String")
    let otherDeviceStatus = try section(syncSignIn, from: "private var linkedOtherDeviceStatus: String", to: "private var premiumSetupHasProblem: Bool")
    try requireContains(headerTitle, #"return "Saved sites""#, "Unpaid Sync Sign-In must lead with the saved-sites object, not repeated setup language.")
    try requireContains(premiumPanel, #"Text("$99/year. Sites on Mac and iPhone.")"#, "The yearly-plan row must carry the plain annual-plan device value once.")
    try requireContains(headerSubtitle, #"return "$99/year. Add sites once.""#, "Unpaid Sync Sign-In must use Calm-style short annual value copy.")
    try requireNotContains(headerSubtitle, #"$99/year for Mac and iPhone."#, "Unpaid Sync Sign-In must not repeat the old plan sentence.")

    for token in [
        #"Text("Yearly plan")"#,
        #"Text("$99/year. Sites on Mac and iPhone.")"#,
        #"Text("Apps stay on each device.")"#,
        #"Text("See yearly plan")"#
    ] {
        try requireContains(premiumPanel, token, "The unpaid handoff panel must read like a sparse Opal/Calm annual plan card.")
    }
    for token in [
        #"Text("Add sites once")"#,
        #"Text("Mac and iPhone")"#,
        #"Text("Start Focus")"#
    ] {
        try requireNotContains(premiumPanel, token, "The unpaid handoff panel must not grow back into a repeated mini-benefits checklist.")
    }

    for forbidden in [
        #"Text("Upgrade")"#,
        #"return "Upgrade""#,
        #"Upgrade to turn this on."#,
        #"Upgrade for Mac and iPhone."#,
        #"return "Premium""#
    ] {
        try requireNotContains(premiumPanel + thisDeviceDetail + thisDeviceStatus + otherDeviceDetail + otherDeviceStatus, forbidden, "Unpaid sync handoff must not use generic upgrade/premium setup wording.")
    }

    try requireNotContains(syncSignIn, "primarySyncActionTitle", "Leftover unused primarySyncActionTitle stays deleted. Live unpaid action stays See yearly plan on premiumRequiredPanel.")
    try requireContains(premiumPanel, #"Text("See yearly plan")"#, "The unpaid primary action must match the paywall-opening action.")
    try requireContains(thisDeviceDetail, #"return "Included in yearly plan.""#, "Current-device row should explain plan inclusion without technical setup wording.")
    try requireContains(otherDeviceDetail, #"return "Included in yearly plan.""#, "Other-device row should explain plan inclusion without technical setup wording.")
    try requireContains(thisDeviceStatus, #"return "Yearly""#, "Unpaid current-device status should use plan language instead of Premium.")
    try requireContains(otherDeviceStatus, #"return "Yearly""#, "Unpaid other-device status should use plan language instead of Premium.")

    try requireContains(app, "let requestsSyncSignIn = snapshotTargets.contains", "macOS QA snapshots must support rendering Sync Sign-In directly.")
    try requireContains(app, "PremiumManager.shared.seedForcedUnpaidAccessForQA()", "Sync Sign-In QA snapshot must force the unpaid yearly-plan state.")
    try requireContains(app, "SyncSignInSheet(startsInSyncRecoveryForQA: requestsSyncSignInRecovery)", "Sync Sign-In QA snapshot must render the sheet directly instead of falling through to Settings.")
    try require(
        FileManager.default.fileExists(atPath: root.appendingPathComponent(screenshotPath).path),
        "Missing Sync Sign-In yearly plan screenshot evidence: \(screenshotPath)"
    )

    let ledgerHeaders = [
        ("DEVELOPMENT_STATUS.md", developmentStatus, "## 2026-07-09 Sync Sign-In Sparse Yearly Plan"),
        ("DESIGN_QA.md", designQA, "## 2026-07-09 Sync Sign-In Sparse Yearly Plan"),
        ("MOBBIN_REFERENCES.md", mobbinReferences, "## 2026-07-09: Sync Sign-In Sparse Yearly Plan"),
        ("PHYSICAL_DEVICE_QA.md", physicalQA, "## 2026-07-09 Sync Sign-In Sparse Yearly Plan")
    ]

    let requiredLedgerTokens = [
        "Saved sites on Mac and iPhone",
        "$99/year. Add sites once.",
        "$99/year. Sites on Mac and iPhone.",
        "See yearly plan",
        "VerifySyncSignInYearlyPlanHandoffContract.swift",
        "VerifySyncSignInSparseYearlyPlanContract.swift",
        "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
        "https://mobbin.com/screens/44cfe7e2-bdde-45c6-84e6-f9b2360d17e0"
    ]

    for (path, text, header) in ledgerHeaders {
        let current = try ledgerSection(named: header, in: text)
        for token in requiredLedgerTokens {
            try requireContains(current, token, "\(path) must record the current Opal/Calm yearly-plan sync handoff.")
        }
        for forbidden in ["WhatsApp", "Waterllama", "wterllama", "waterllama"] {
            try requireNotContains(current, forbidden, "\(path) current yearly-plan handoff section must stay limited to Opal and Calm.")
        }
    }

    let design = try source("DESIGN.md")
    try requireContains(design, "Leftover unused `primarySyncActionTitle` stays deleted", "DESIGN.md must lock leftover unused primarySyncActionTitle stays deleted.")

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep real blocking, purchase, and live sync proof separate.")

    print("Sync Sign-In yearly plan handoff verified: unpaid sync uses Opal/Calm annual-plan language, opens the yearly plan, and keeps physical proof gated.")
} catch {
    let message = "Sync Sign-In yearly plan handoff verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
