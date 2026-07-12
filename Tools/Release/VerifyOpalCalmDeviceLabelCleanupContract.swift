import Foundation

enum OpalCalmDeviceLabelCleanupContractError: Error, CustomStringConvertible {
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
        throw OpalCalmDeviceLabelCleanupContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmDeviceLabelCleanupContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nForbidden: \(needle)")
}

func swiftSourcesUnderReFocus() throws -> [(path: String, text: String)] {
    let refocusRoot = root.appendingPathComponent("ReFocus")
    guard let enumerator = FileManager.default.enumerator(at: refocusRoot, includingPropertiesForKeys: [.isRegularFileKey]) else {
        throw OpalCalmDeviceLabelCleanupContractError.missingFile("ReFocus")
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

func section(named header: String, in text: String, nextHeaderPrefix: String) throws -> String {
    guard let startRange = text.range(of: header) else {
        throw OpalCalmDeviceLabelCleanupContractError.violation("Missing section header: \(header)")
    }

    let sectionStart = startRange.lowerBound
    let afterHeader = startRange.upperBound
    if let nextRange = text[afterHeader...].range(of: "\n" + nextHeaderPrefix) {
        return String(text[sectionStart..<nextRange.lowerBound])
    }
    return String(text[sectionStart...])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let focusSession = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let schedules = try source("ReFocus/Features/Timer/ScheduleListView.swift")
    let stats = try source("ReFocus/Features/Stats/StatsView.swift")
    let premium = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let networkExtension = try source("ReFocus/Platform/macOS/NetworkExtensionManager.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let stalePhrases = [
        "This Mac",
        "this Mac",
        "Turn on this Mac",
        "Set up this Mac",
        "This iPhone",
        "this iPhone",
        "This Mac only",
        "This iPhone only",
        "Use this list",
        "Use this Mac list",
        "Use this iPhone list",
        "both devices"
    ]

    for (path, text) in try swiftSourcesUnderReFocus() {
        for phrase in stalePhrases {
            try requireNotContains(text, phrase, "\(path) must not use stale device/list wording.")
        }
    }

    try requireContains(settings, #"title: "Mac""#, "Settings readiness rows should use the short Mac label.")
    try requireContains(settings, #"return "Save on \(connectedDevicesCurrentDeviceNoun).""#, "Settings setup detail should avoid local-state device wording.")
    try requireContains(settings, #"Mac cannot stop Chrome until the signed filter setup passes."#, "Settings diagnostic export should avoid the old This Mac phrase.")
    try requireContains(focusSession, #"return "iPhone""#, "Focus local labels should use iPhone, not This iPhone.")
    try requireContains(focusSession, #"return "Mac""#, "Focus local labels should use Mac, not This Mac.")
    try requireContains(focusSession, #"return "Mac only""#, "Empty Focus setup should keep local app scope short.")
    try requireContains(focusSession, #"return "iPhone only""#, "Empty Focus setup should keep local app scope short.")
    try requireContains(schedules, #"title: "Mac""#, "Schedule readiness should use the short Mac label.")
    try requireContains(schedules, #"Mac is prepared for these saved sites."#, "Schedule readiness should avoid This Mac copy and avoid claiming live blocking proof.")
    try requireContains(schedules, #"Save schedules again for Mac and iPhone."#, "Schedule sync failure should name Mac and iPhone plainly.")
    try requireContains(stats, #"return "Mac""#, "Activity local source should use Mac.")
    try requireContains(stats, #"return "iPhone""#, "Activity local source should use iPhone.")
    try requireContains(premium, #"Saved sites block during Focus on Mac."#, "Premium setup detail should describe the outcome plainly.")
    try requireContains(designSystem, #"return "Mac""#, "Compact step titles should collapse Mac labels without adding This.")
    try requireContains(designSystem, #"return "iPhone""#, "Compact step titles should collapse iPhone labels without adding This.")
    try requireContains(networkExtension, #"return "Mac app cannot block websites yet.""#, "Network extension error should avoid This Mac copy.")

    let designSection = try section(named: "## 2026-06-26 Opal Calm Device Label Cleanup", in: designQA, nextHeaderPrefix: "## ")
    let developmentSection = try section(named: "### 2026-06-26 Opal Calm Device Label Cleanup", in: developmentStatus, nextHeaderPrefix: "### ")
    let mobbinSection = try section(named: "## 2026-06-26: Opal Calm Device Label Cleanup", in: mobbinReferences, nextHeaderPrefix: "## ")
    let physicalSection = try section(named: "## 2026-06-26 Opal Calm Device Label Cleanup", in: physicalQA, nextHeaderPrefix: "## ")

    let ledgerSections = [designSection, developmentSection, mobbinSection, physicalSection]
    let requiredLedgerTokens = [
        "only Opal and Calm wording/design language",
        "Mac",
        "iPhone",
        "Turn on Mac blocking",
        "VerifyOpalCalmDeviceLabelCleanupContract.swift",
        "https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d",
        "https://mobbin.com/screens/2eea93c9-f6fa-44ed-aa7e-64179c0dbf56",
        "https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509"
    ]

    for section in ledgerSections {
        for token in requiredLedgerTokens {
            try requireContains(section, token, "Current device-label cleanup ledgers must record the Opal/Calm-only decision.")
        }
        for forbidden in ["WhatsApp", "Todoist", "Brave", "Starlink", "Ahead"] {
            try requireNotContains(section, forbidden, "Current device-label cleanup ledgers must stay limited to Opal and Calm.")
        }
    }

    print("Opal/Calm device-label cleanup verified: active Swift uses Mac/iPhone labels, stale This-device/list copy is gone, and current ledgers cite only Opal and Calm.")
} catch {
    let message = "Opal/Calm device-label cleanup verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
