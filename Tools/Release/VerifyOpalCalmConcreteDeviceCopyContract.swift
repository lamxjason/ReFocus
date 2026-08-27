import Foundation

enum OpalCalmConcreteDeviceCopyContractError: Error, CustomStringConvertible {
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
        throw OpalCalmConcreteDeviceCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmConcreteDeviceCopyContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nForbidden: \(needle)")
}

func section(named header: String, in text: String, nextHeaderPrefix: String) throws -> String {
    guard let startRange = text.range(of: header) else {
        throw OpalCalmConcreteDeviceCopyContractError.violation("Missing section header: \(header)")
    }

    let sectionStart = startRange.lowerBound
    let afterHeader = startRange.upperBound
    if let nextRange = text[afterHeader...].range(of: "\n" + nextHeaderPrefix) {
        return String(text[sectionStart..<nextRange.lowerBound])
    }
    return String(text[sectionStart...])
}

do {
    let guardedSourcePaths = [
        "ReFocus/Features/Premium/SyncSignInView.swift",
        "ReFocus/Features/Premium/PremiumPaywallView.swift",
        "ReFocus/Features/Settings/SettingsView.swift",
        "ReFocus/Features/Websites/WebsiteListView.swift",
        "ReFocus/Platform/macOS/MacWebsitesView.swift",
        "ReFocus/Platform/macOS/MacFocusView.swift",
        "ReFocus/Features/Timer/FocusSessionView.swift",
        "ReFocus/Features/Apps/BlocksOverviewView.swift"
    ]

    let forbiddenPhrases = [
        "this device",
        "This device",
        "the other device",
        "your other device",
        "Other device",
        "another device",
        "Connect this",
        "Set up this",
        "Ready on this",
        "Connecting this",
        "Use this",
        "use this"
    ]

    for path in guardedSourcePaths {
        let text = try source(path)
        for phrase in forbiddenPhrases {
            try requireNotContains(text, phrase, "\(path) must use concrete Mac/iPhone labels in paid setup and blocking copy.")
        }
    }

    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let syncSignIn = try source("ReFocus/Features/Premium/SyncSignInView.swift")
    let premium = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let blocks = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")

    try requireContains(settings, #"private var connectedDevicesCurrentDeviceLabel: String"#, "Settings should keep a current-device label helper.")
    try requireContains(settings, "connectedDevicesCurrentDeviceNoun\n    }", "Settings should title the current device row as Mac/iPhone, not This device.")
    try requireContains(settings, #"return "Saved on \(connectedDevicesCurrentDeviceNoun).""#, "Settings readiness should be concrete and short.")
    try requireContains(settings, #"return "Save on \(connectedDevicesCurrentDeviceNoun).""#, "Settings setup detail should avoid Add Mac/iPhone language.")
    try requireContains(syncSignIn, #"return "Save on \(currentDeviceName)""#, "Sync Sign-In primary setup should use one calm Mac/iPhone save action.")
    try requireContains(syncSignIn, #"title: currentDeviceName"#, "Sync Sign-In device row should title the row Mac/iPhone.")
    try requireContains(premium, #"return "Saved""#, "Premium setup details should summarize the saved-sites state instead of showing a false action.")
    try requireContains(premium, #"return "Save on \(currentDeviceName)""#, "Premium setup title should name the current Mac/iPhone save action.")
    try requireContains(premium, #"return "Sites saved.""#, "Premium setup should use proof-honest saved-sites result copy.")
    try requireNotContains(websites, "otherDeviceShortTitle", "Leftover unused otherDeviceShortTitle stays deleted. Live currentDeviceShortTitle stays.")
    try requireContains(websites, "private var currentDeviceShortTitle: String", "Live currentDeviceShortTitle stays.")
    try requireContains(websites, "\\(currentDeviceShortTitle) sites:", "Websites should describe local saved state with Mac/iPhone labels.")
    try requireContains(macWebsites, #"return "Open iPhone""#, "Mac Websites should name iPhone directly.")
    try requireContains(focus, "FocusIdleView(", "Focus start must stay the live idle instrument.")
    try require(
        !focus.contains("private var pairedDeviceStatusTitle: String") &&
            !focus.contains("Apps stay on \\(localDeviceStatusTitle).") &&
            !focus.contains("Saved sites on Mac and iPhone."),
        "Focus Start must not remount leftover paired-device preflight copy."
    )
    try requireContains(blocks, #"return "device""#, "Blocks fallback should not restore other-device copy.")

    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let designSection = try section(named: "## 2026-06-26 Opal Calm Concrete Device Copy", in: designQA, nextHeaderPrefix: "## ")
    let developmentSection = try section(named: "### 2026-06-26 Opal Calm Concrete Device Copy", in: developmentStatus, nextHeaderPrefix: "### ")
    let mobbinSection = try section(named: "## 2026-06-26: Opal Calm Concrete Device Copy", in: mobbinReferences, nextHeaderPrefix: "## ")
    let physicalSection = try section(named: "## 2026-06-26 Opal Calm Concrete Device Copy", in: physicalQA, nextHeaderPrefix: "## ")

    let ledgerSections = [designSection, developmentSection, mobbinSection, physicalSection]
    let requiredLedgerTokens = [
        "only Opal and Calm wording/design language",
        "Mac",
        "iPhone",
        "Save on Mac",
        "Save on iPhone",
        "Open iPhone",
        "VerifyOpalCalmConcreteDeviceCopyContract.swift",
        "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
        "https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
        "https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b"
    ]

    for section in ledgerSections {
        for token in requiredLedgerTokens {
            try requireContains(section, token, "Concrete device-copy ledgers must record the Opal/Calm-only pass.")
        }
        for forbidden in ["WhatsApp", "Todoist", "Brave", "Starlink", "Ahead"] {
            try requireNotContains(section, forbidden, "Concrete device-copy ledgers must stay limited to Opal and Calm.")
        }
    }

    print("Opal/Calm concrete device copy verified: core paid/setup/blocking surfaces use Mac/iPhone labels instead of generic device wording.")
} catch {
    let message = "Opal/Calm concrete device-copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
