import Foundation

enum PremiumOnboardingOpalCalmAnnualValueContractError: Error, CustomStringConvertible {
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
        throw PremiumOnboardingOpalCalmAnnualValueContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumOnboardingOpalCalmAnnualValueContractError.violation(message)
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
        throw PremiumOnboardingOpalCalmAnnualValueContractError.missingFile("ReFocus")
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
    let contentView = try source("ReFocus/App/ContentView.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(paywall, #"return "Block sites on Mac and iPhone""#, "Premium paywall must lead with the buyer problem, not a settings label.")
    try requireContains(paywall, #"return "Add sites once. Start Focus on Mac or iPhone.""#, "Premium paywall subtitle must keep the cross-device promise short.")
    try requireContains(paywall, #"Text("Saved sites work on Mac and iPhone. Apps stay on each device.")"#, "Premium fallback help must keep the website/app boundary plain.")
    try requireContains(paywall, #"return "Add sites once.""#, "Premium setup empty-site state must use plural saved-site value.")
    try requireContains(paywall, #"return "Start Focus with saved sites.""#, "Premium setup final action must be short and object-led.")
    try requireContains(paywall, #"return "Add sites once. Use them on Mac and iPhone.""#, "Premium annual row must stay calm and non-technical.")
    try requireNotContains(paywall, #"return "Saved sites on Mac and iPhone.""#, "Premium paywall must not repeat the old saved-sites device slogan.")
    try requireContains(paywall, #"Add sites once. They appear on Mac and iPhone."#, "Premium value line must avoid anchoring the price to today's saved-site count.")
    try requireContains(paywall, #"Text("App Store")"#, "Premium billing label must stay App Store-native.")
    try requireContains(paywall, #"return "Billed by Apple.""#, "Premium billing copy must stay short and non-technical.")

    try requireContains(contentView, #"Text(premiumManager.isPremium ? "Continue" : "See yearly plan")"#, "iOS onboarding sync step must open the paid plan with plan language.")
    try requireContains(contentView, #"Text("Annual")"#, "iOS and Mac onboarding sync steps must show the paid plan as an annual row.")
    try requireContains(contentView, #""$99/year. Add sites once.""#, "iOS and Mac onboarding page subtitle must sell the yearly plan without repeating the device pair.")
    try requireContains(contentView, #""$99/year. Sites on Mac and iPhone.""#, "iOS and Mac onboarding plan detail must carry the device value once.")
    try requireNotContains(contentView, #"Text(premiumManager.isPremium ? "Sign in once." : "$99/year. Mac and iPhone.")"#, "Onboarding plan rows must not repeat the device-pair phrase inside the paid detail.")
    try requireNotContains(contentView, #"Sign in once on Mac and iPhone."#, "Onboarding plan rows must not repeat the device-pair phrase inside the paid detail.")
    try requireContains(contentView, #"detail: "Saved on Mac and iPhone.""#, "iOS onboarding setup row must use the same saved-site wording.")
    try requireContains(contentView, #"return "Start Focus""#, "iOS ready action must start Focus after the paid step has already been offered.")
    try requireContains(contentView, #"Text(onboardingReadySupportDetail)"#, "iOS ready step must keep paid/sync context as one quiet support line, not a checklist gate.")
    try requireContains(contentView, #"secondaryAction("Skip for now")"#, "macOS onboarding welcome step must let users continue without unlock language.")
    try requireContains(contentView, #"primaryAction(premiumManager.isPremium ? "Continue" : "See yearly plan")"#, "macOS onboarding sync step must use plan language.")
    try requireContains(contentView, #"return premiumManager.isPremium ? "Update saved sites" : "See yearly plan""#, "macOS ready action must not drift back to unlock language.")

    try requireContains(websiteList, #"return "Update Mac and iPhone""#, "iOS website mismatch copy must use a short saved-site update action.")
    try requireContains(macWebsites, #"return "Update Mac and iPhone""#, "macOS website mismatch copy must use a short saved-site update action.")
    try requireContains(settings, #"Saved sites on Mac and iPhone."#, "Connected-device conflict copy must use the same saved-site vocabulary.")
    try requireContains(macApps, #"Apps are picked on Mac. Sites can appear on Mac and iPhone."#, "Mac Apps header must keep local apps separate from saved-site sync.")

    let oldPhrases = [
        "Unlock Mac and iPhone",
        "It appears on Mac and iPhone",
        "These sites will appear on Mac and iPhone",
        "Save once. Focus on either device.",
        "ReFocus unlocks saved sites",
        "Use Mac list",
        "Use iPhone list",
        "Use this list"
    ]

    for (path, text) in try swiftSourcesUnderReFocus() {
        for oldPhrase in oldPhrases {
            try requireNotContains(text, oldPhrase, "\(path) must not keep old premium/onboarding device wording.")
        }
    }

    let ledgerNeedles = [
        "Premium Onboarding Opal Calm Annual Value",
        "VerifyPremiumOnboardingOpalCalmAnnualValueContract.swift",
        "Block the sites you keep opening",
        "Saved sites on Mac and iPhone.",
        "See yearly plan",
        "Update saved sites",
        "https://mobbin.com/screens/41c2f3cf-66f9-4daa-b185-6f78e61c9974",
        "https://mobbin.com/screens/04e70a53-b1e1-4882-9f06-69d160ca49b8",
        "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c",
        "https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the Opal/Calm premium onboarding annual-value pass.")
        }
    }

    print("Premium onboarding Opal/Calm annual value verified: paywall, onboarding, mismatch states, and Mac Apps copy use one saved-site vocabulary.")
} catch {
    let message = "Premium onboarding Opal/Calm annual-value verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
