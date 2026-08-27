import Foundation

enum PaidSyncIconVocabularyContractError: Error, CustomStringConvertible {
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
        throw PaidSyncIconVocabularyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PaidSyncIconVocabularyContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw PaidSyncIconVocabularyContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw PaidSyncIconVocabularyContractError.violation("Missing section end: \(end)")
    }
    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let linkMark = try section(brandIcon, from: "struct ReFocusLinkMark: View", to: "struct ReFocusTargetMark: View")
    let targetMark = try section(brandIcon, from: "struct ReFocusTargetMark: View", to: "struct ReFocusTabMark: View")
    let premiumIcons = try section(iconography, from: "enum Premium {", to: "}")

    try requireContains(iconography, "static let websitePolicy = \"globe\"", "Setup website-list icons must use the familiar website symbol.")
    try requireContains(iconography, "static let policy = \"globe\"", "Website policy rows must use the familiar website symbol.")
    try requireContains(iconography, "static let websitePolicyEmpty = \"globe\"", "Premium empty website-list state must use the same website symbol.")
    try requireContains(iconography, "static let platformPrepared = \"checkmark.shield\"", "Prepared website blocking must use a protection-state mark, not a generic check circle.")
    try requireContains(iconography, "static let diagnostics = \"gearshape\"", "Diagnostics/fix states must use one clear fix icon.")
    try requireContains(premiumIcons, "static let diagnostics = \"gearshape\"", "Premium diagnostics/fix rows must not use a success-looking checkmark icon.")
    try requireContains(iconography, "static let proofRun = \"play.circle\"", "Starting a blocking proof should look like an action, not a completed check.")
    try requireContains(iconography, "static let focusStart = \"timer\"", "Start Focus actions must use the Focus timer cue, not a completed-check icon.")
    try requireContains(premiumIcons, "static let setupHandoff = \"doc.on.clipboard\"", "Premium setup handoff rows must use a copyable-handoff icon, not a completed-check icon.")
    try require(!iconography.contains("static let policyPending"), "Leftover unused Website.policyPending stays deleted.")
    try require(!premiumIcons.contains("static let startSetup"), "Leftover unused Premium.startSetup stays deleted.")
    try require(!premiumIcons.contains("static let setupHandoff = \"checkmark.circle\""), "Premium setup handoff must not look like a completed state.")

    try requireContains(linkMark, "case .websiteList:\n            return \"globe\"", "Shared website-list marks must use the familiar website symbol.")
    try requireContains(targetMark, "case .websites:\n            return \"globe\"", "Website target marks must use the familiar website symbol.")
    try require(!linkMark.contains("return \"list.bullet.rectangle\""), "Website-list marks must not regress to the fussy list symbol.")
    try require(!targetMark.contains("return \"list.bullet.rectangle\""), "Website target marks must not regress to the fussy list symbol.")

    try requireContains(settings, "ReFocusIconography.Website.policy", "Settings must route website-list rows through the shared policy icon.")
    try requireContains(websiteList, "ReFocusIconography.Website.openDomain", "iOS Websites must use the shared open-domain icon.")
    try requireContains(macWebsites, "ReFocusIconography.Website.openDomain", "macOS Websites must use the shared open-domain icon.")
    try requireContains(macFocus, "FocusIdleView", "Mac Focus must mount the live idle instrument.")

    try require(
        paywall.contains("if premiumManager.isPremium {\n            ReFocusSharedListObject(size: 84, tone: .synced)") &&
            paywall.contains("private var premiumSavedWebsiteSetupIcon: some View") &&
            paywall.contains("domains: savedWebsiteDomains") &&
            !paywall.contains("ReFocusSharedListObject(size: premiumManager.isPremium ? 84 : 98") &&
            !paywall.contains("domains: paywallWebsitePreviewDomains") &&
            !paywall.contains("domains: websitePreviewDomains") &&
            !paywall.contains("previewWebsiteDomains:"),
        "Premium Paywall must reserve the shared website-list mark for active paid chrome, reserve favicons for saved-site setup rows, and keep plan rows text-first."
    )
    try requireContains(settings, "if !websitePolicyProofIsReady { return ReFocusIconography.Website.proofRun }", "Settings pending Check sites actions must look like an action, not a matched/completed state.")
    try require(!settings.contains("if !websitePolicyProofIsReady { return ReFocusIconography.Website.syncMatched }"), "Settings pending Check sites actions must not use a completed sync-match checkmark.")

    for token in [
        "static let websitePolicy = \"list.bullet.rectangle\"",
        "static let policy = \"list.bullet.rectangle\"",
        "static let websitePolicyEmpty = \"list.bullet.rectangle\""
    ] {
        try require(!iconography.contains(token), "Paid sync icon vocabulary must not regress to fussy list token: \(token).")
    }

    try requireContains(developmentStatus, "Paid Sync Icon Vocabulary", "DEVELOPMENT_STATUS.md must record this paid-sync icon pass.")
    try requireContains(designQA, "Paid Sync Icon Vocabulary", "DESIGN_QA.md must record this paid-sync icon pass.")
    try requireContains(mobbinReferences, "Paid Sync Icon Vocabulary", "MOBBIN_REFERENCES.md must record this paid-sync icon pass.")
    try requireContains(physicalQA, "Paid Sync Icon Vocabulary", "PHYSICAL_DEVICE_QA.md must record the proof boundary for this icon pass.")
    try requireContains(developmentStatus, "Premium Diagnostic Icon And Fix Label", "DEVELOPMENT_STATUS.md must record the premium diagnostic icon fix.")
    try requireContains(designQA, "Premium Diagnostic Icon And Fix Label", "DESIGN_QA.md must record the premium diagnostic icon fix.")
    try requireContains(mobbinReferences, "Premium Diagnostic Icon And Fix Label", "MOBBIN_REFERENCES.md must record this Mobbin-backed diagnostic icon fix.")
    try requireContains(physicalQA, "Premium Diagnostic Icon And Fix Label", "PHYSICAL_DEVICE_QA.md must keep the physical-proof boundary for this icon fix.")
    try requireContains(developmentStatus, "Premium Setup Action Icon Truth", "DEVELOPMENT_STATUS.md must record the Premium setup action icon truth pass.")
    try requireContains(designQA, "Premium Setup Action Icon Truth", "DESIGN_QA.md must record the Premium setup action icon truth pass.")
    try requireContains(mobbinReferences, "Premium Setup Action Icon Truth", "MOBBIN_REFERENCES.md must record this Mobbin-backed Premium setup action icon pass.")
    try requireContains(physicalQA, "Premium Setup Action Icon Truth", "PHYSICAL_DEVICE_QA.md must keep the physical-proof boundary for the Premium setup action icon pass.")

    try requireContains(mobbinReferences, "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f", "Mobbin references must cite the inspected Opal focus setup action reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/d29cda7f-2539-42e7-b7da-a35636e42e19", "Mobbin references must cite the inspected Calm paid-conversion reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390", "Mobbin references must cite the inspected Opal setup permission reference for diagnostic icon semantics.")

    print("Paid sync icon vocabulary verified: website-list marks read as saved policy, linked-device states stay literal, protection states use protection symbols, and Mobbin/proof ledgers are current.")
} catch {
    let message = "Paid sync icon vocabulary verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
