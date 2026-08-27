import Foundation

enum OpalCalmPaidPathNoCopyLoopError: Error, CustomStringConvertible {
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
let screenshotPaths = [
    "scratch/qa/opal-calm-app-store-billing-20260625/iphone17-paywall-unpaid.png",
    "scratch/qa/opal-calm-app-store-billing-20260625/iphone17-premium-settings.png",
    "scratch/qa/opal-calm-app-store-billing-20260625/iphone17-sync-signin-recovery.png"
]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw OpalCalmPaidPathNoCopyLoopError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmPaidPathNoCopyLoopError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw OpalCalmPaidPathNoCopyLoopError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw OpalCalmPaidPathNoCopyLoopError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func swiftSourcesUnderReFocus() throws -> [(path: String, text: String)] {
    let refocusRoot = root.appendingPathComponent("ReFocus")
    guard let enumerator = FileManager.default.enumerator(at: refocusRoot, includingPropertiesForKeys: [.isRegularFileKey]) else {
        throw OpalCalmPaidPathNoCopyLoopError.missingFile("ReFocus")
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
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let contentView = try source("ReFocus/App/ContentView.swift")
    let storeKit = try source("ReFocus/StoreKit/ReFocus.storekit")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for path in screenshotPaths {
        let url = root.appendingPathComponent(path)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw OpalCalmPaidPathNoCopyLoopError.missingFile(path)
        }
    }

    for (path, text) in try swiftSourcesUnderReFocus() {
        try requireNotContains(text, "Same saved sites", "\(path) must not reintroduce the old repeated paid-path phrase.")
        try requireNotContains(text, "$99/year. Same saved", "\(path) must not anchor the yearly plan to a tiny saved-site count.")
    }
    try requireNotContains(storeKit, "Same saved sites", "StoreKit purchase-sheet descriptions must stay aligned with the app voice.")

    let paywallHeader = try section(paywall, from: "private var premiumHeaderTitle: String", to: "private var savedWebsiteCount: Int")
    let paywallFallbackPlan = try section(paywall, from: "private var planHeaderRow: some View", to: "// MARK: - Restore")
    let paywallValueStrip = try section(paywall, from: "struct PaywallValueStepList: View", to: "// MARK: - Product Row")
    let connectedSummary = try section(settings, from: "private var connectedDevicesEyebrowText: String", to: "private var connectedDevicesLinkTone: ReFocusLinkMark.Tone")
    let onboardingSyncStep = try section(contentView, from: "// MARK: - Sync Step", to: "private func setupRow(")

    try requireContains(paywallHeader, "return \"Block sites on Mac and iPhone\"", "Paywall must keep the paid outcome as the headline.")
    try requireContains(paywallHeader, "return \"Add sites once. Start Focus on Mac or iPhone.\"", "Paywall must state the simple action once near the headline.")
    try requireContains(paywallFallbackPlan, "Text(\"Annual\")", "Fallback plan card must stay plan-first.")
    try requireContains(paywallFallbackPlan, "return \"Add sites once. Use them on Mac and iPhone.\"", "Fallback plan subtitle must read like a calm plan detail.")
    try requireNotContains(paywallHeader, "return \"Block sites on both devices\"", "Paywall must name Mac and iPhone instead of the old generic device pair.")
    try requireNotContains(paywallFallbackPlan, "return \"Add sites once. Both devices can use them.\"", "Fallback plan subtitle must name Mac and iPhone instead of the old generic device pair.")
    try requireContains(paywall, "Text(\"App Store\")", "Paywall purchase trust label must read like an App Store billing note.")
    try requireContains(paywall, "return \"Billed by Apple.\"", "Paywall purchase trust line must stay short and App Store-native.")
    try requireNotContains(paywall, "Purchase is handled in the App Store.", "Paywall purchase trust line must not read like internal billing documentation.")
    try require(!paywall.contains("struct PaywallSyncValueStrip"), "Leftover unused PaywallSyncValueStrip stays deleted.")
    try requireContains(paywallValueStrip, "Use them on Mac and iPhone.", "Live value step list must sell capacity, not today's count.")
    try requireContains(storeKit, "\"description\" : \"Saved sites on Mac and iPhone.\"", "Annual StoreKit description must match the visible value language.")

    try requireContains(connectedSummary, "\"Mac and iPhone\"", "Connected Devices eyebrow must name the device pair.")
    try requireContains(connectedSummary, "connectedDevicesSavedSitesAccountRow", "Connected Devices first row must collapse device details into one saved-sites row.")
    try requireContains(connectedSummary, "Text(\"Saved sites\")", "Connected Devices first row must name the saved object once.")
    try requireContains(connectedSummary, "\"Save sites\"", "Mismatch title must use one clear save action.")
    try requireContains(connectedSummary, "Save again.", "Mismatch subtitle must keep the next step short under the Save sites title.")
    try requireContains(connectedSummary, "return \"Saved sites\"", "Connected Devices ready title must keep the object-led saved-sites label.")

    try requireContains(onboardingSyncStep, "eyebrow: \"Yearly plan\"", "Onboarding sync step should frame the purchase as the yearly plan.")
    try requireContains(onboardingSyncStep, "title: premiumManager.isPremium ? \"Sign in once\" : \"Saved sites\"", "Onboarding sync step should lead with the saved object, not repeat the device pair.")
    try requireContains(onboardingSyncStep, "subtitle: premiumManager.isPremium ? \"Saved sites on Mac and iPhone.\" : \"$99/year. Add sites once.\"", "Onboarding sync step should keep the yearly value to one short subtitle.")
    try requireContains(onboardingSyncStep, "Text(\"Annual\")", "Onboarding paid prompt must use a plan row instead of repeating the saved-sites label.")
    try requireContains(onboardingSyncStep, "\"$99/year. Sites on Mac and iPhone.\"", "Onboarding paid prompt must keep the device value inside one annual plan detail.")
    try requireNotContains(onboardingSyncStep, "\"$99/year. Mac and iPhone.\"", "Onboarding paid prompt must not repeat the device value in the old generic form.")
    try requireNotContains(onboardingSyncStep, "\"$99/year for Mac and iPhone.\"", "Onboarding paid prompt must not repeat the device value inside the plan card.")

    let ledgerNeedles = [
        "Opal Calm Paid Path No Copy Loop",
        "VerifyOpalCalmPaidPathNoCopyLoopContract.swift",
        "https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365",
        "https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978",
        "https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a",
        "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c",
        "Check Mac",
        "Add sites once for Mac and iPhone."
    ] + screenshotPaths

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "Ledgers must record the Opal/Calm no-copy-loop paid path pass.")
        }
    }

    try requireContains(physicalQA, "This pass does **not** prove live Mac/iPhone sync or real blocking.", "Physical QA must preserve the runtime proof boundary.")

    print("Opal/Calm paid path no-copy-loop verified: app Swift, StoreKit, screenshots, ledgers, and physical proof boundary are aligned.")
} catch {
    let message = "Opal/Calm paid path no-copy-loop verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
