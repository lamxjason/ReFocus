import Foundation

enum OpalCalmNoGenericUpgradeCopyContractError: Error, CustomStringConvertible {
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
        throw OpalCalmNoGenericUpgradeCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmNoGenericUpgradeCopyContractError.violation(message)
    }
}

func occurrences(of needle: String, in haystack: String) -> Int {
    guard !needle.isEmpty else { return 0 }
    var count = 0
    var searchRange = haystack.startIndex..<haystack.endIndex

    while let range = haystack.range(of: needle, range: searchRange) {
        count += 1
        searchRange = range.upperBound..<haystack.endIndex
    }

    return count
}

func swiftSourcesUnderReFocus() throws -> [(path: String, text: String)] {
    let refocusRoot = root.appendingPathComponent("ReFocus")
    guard let enumerator = FileManager.default.enumerator(at: refocusRoot, includingPropertiesForKeys: [.isRegularFileKey]) else {
        throw OpalCalmNoGenericUpgradeCopyContractError.missingFile("ReFocus")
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
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let focusModes = try source("ReFocus/Features/FocusModes/FocusModesView.swift")
    let scheduleEditor = try source("ReFocus/Features/Timer/ScheduleEditorView.swift")
    let stats = try source("ReFocus/Features/Stats/StatsView.swift")
    let familyPlan = try source("ReFocus/Features/Social/FamilyPlanView.swift")
    let regretWindows = try source("ReFocus/Features/RegretPrevention/RegretWindowsSettingsView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let macSocial = try source("ReFocus/Platform/macOS/MacSocialView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        occurrences(of: #"if !premiumManager.isPremium { return "See plan" }"#, in: websiteList) >= 2 &&
            occurrences(of: #"if !premiumManager.isPremium { return "Plan" }"#, in: websiteList) >= 2,
        "Shared Websites paid states must use plan language instead of Upgrade/Premium."
    )
    try require(
        occurrences(of: #"if !premiumManager.isPremium { return "See plan" }"#, in: macWebsites) >= 2 &&
            occurrences(of: #"if !premiumManager.isPremium { return "Plan" }"#, in: macWebsites) >= 2,
        "Native Mac Websites paid states must use plan language instead of Upgrade/Premium."
    )
    try require(
        settings.contains(#"Text("Yearly plan for saved sites on Mac and iPhone.")"#) &&
            settings.contains(#"return "$99/year. Add sites once.""#) &&
            settings.contains(#"readinessButton("See yearly plan")"#) &&
            settings.contains(#"readinessButton(premiumManager.isPremium ? "Sign in" : "See yearly plan")"#) &&
            settings.contains(#"buttonTitle: "See yearly plan""#) &&
            settings.contains(#"if !premiumManager.isPremium { return "See plan" }"#) &&
            settings.contains(#"Text("See plan")"#) &&
            settings.contains(#".accessibilityLabel("See yearly plan for saved sites on Mac and iPhone")"#) &&
            settings.contains(#"return "Yearly plan for saved sites on Mac and iPhone.""#) &&
            !settings.contains(#"return "Yearly plan keeps sites on Mac and iPhone.""#) &&
            !settings.contains("connectedDeviceRealtimeProofDetail") &&
            settings.contains(#"return "Plan""#),
        "Settings paid setup, diagnostics, and connected-device copy must use Opal/Calm plan language. Leftover unused connectedDeviceRealtimeProofDetail stays deleted."
    )
    try require(
        focus.contains(#"if !premiumManager.isPremium { return "Saved sites" }"#) &&
            focus.contains(#"return "Start without Session Lock.""#) &&
            focus.contains(#"return "See plan""#) &&
            focus.contains(#"Text("Plan")"#),
        "Focus paid states must describe saved sites or the plan, not generic Upgrade/Premium copy."
    )
    try require(
        blocksOverview.contains(#"Text("See plan")"#) &&
            focusModes.contains(#"Text("Plan")"#) &&
            scheduleEditor.contains(#"Text("Plan")"#) &&
            stats.contains("Yearly plan adds Mac and iPhone.") &&
            familyPlan.contains(#"Text(premiumManager.isPremium ? "Create group" : "See plan")"#) &&
            regretWindows.contains(#"Button(premiumManager.isPremium ? "Use" : "See plan")"#) &&
            macFocus.contains(#"if !premiumManager.isPremium { return "See plan" }"#) &&
            macSocial.contains("Yearly plan members can create"),
        "Secondary app surfaces must share the same Plan / See plan / yearly plan wording."
    )

    let bannedNeedles = [
        #"return "Upgrade""#,
        #"return "Premium""#,
        #"Text("Upgrade")"#,
        #"Text("Premium")"#,
        #"readinessButton("Upgrade")"#,
        #"premiumManager.isPremium ? "Sign in" : "Upgrade""#,
        #"buttonTitle: "Upgrade""#,
        #"Upgrade to use saved sites on Mac and iPhone."#,
        #"Upgrade to share sites on Mac and iPhone."#,
        #"Upgrade to block sites on Mac and iPhone."#,
        #"Upgrade to block saved sites on Mac and iPhone"#,
        #"$99/year for Mac and iPhone."#,
        #"Premium is on"#,
        #"ReFocus Premium Help"#,
        #"Saved sites on Mac and iPhone require ReFocus Premium."#,
        #"Upgrade for saved sites on Mac and iPhone."#,
        #"Upgrade for Mac and iPhone."#,
        #"Premium keeps Mac and iPhone"#,
        #"Premium members"#,
        #"ReFocus Premium is required"#,
        #"Upgrade before Mac and iPhone"#,
        #"Next action: Upgrade."#,
        #"Upgrade and sign in"#,
        #"Saved on Mac. Upgrade"#,
        #"Emergency exit requires Premium"#,
        #"An active ReFocus Premium subscription"#,
        #"Session Lock needs Premium"#,
        #"requires Premium"#,
        #"Premium owners"#,
        #"Premium Feature"#
    ]

    for (name, text) in try swiftSourcesUnderReFocus() {
        for bannedNeedle in bannedNeedles {
            try require(!text.contains(bannedNeedle), "\(name) still contains rejected generic paid copy: \(bannedNeedle)")
        }
    }

    let ledgerNeedles = [
        "Opal Calm No Generic Upgrade Copy",
        "VerifyOpalCalmNoGenericUpgradeCopyContract.swift",
        "See yearly plan",
        "See plan",
        "$99/year. Mac and iPhone.",
        "Yearly plan for saved sites on Mac and iPhone.",
        "https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810",
        "https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27",
        "https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try require(ledger.contains(needle), "Ledger missing Opal/Calm no-generic-upgrade evidence: \(needle)")
        }
    }

    print("Opal/Calm no generic upgrade copy verified: active paid setup states use yearly-plan language instead of Upgrade/Premium labels.")
} catch {
    let message = "Opal/Calm no generic upgrade copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
