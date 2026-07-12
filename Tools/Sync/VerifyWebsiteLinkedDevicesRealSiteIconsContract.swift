import Foundation

enum WebsiteLinkedDevicesRealSiteIconsContractError: Error, CustomStringConvertible {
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
        throw WebsiteLinkedDevicesRealSiteIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw WebsiteLinkedDevicesRealSiteIconsContractError.violation("Missing section start: \(start)")
    }

    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw WebsiteLinkedDevicesRealSiteIconsContractError.violation("Missing section end after \(start): \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func section(_ text: String, from start: String, toAny endTokens: [String]) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw WebsiteLinkedDevicesRealSiteIconsContractError.violation("Missing section start: \(start)")
    }

    let candidates = endTokens.compactMap { token -> Range<String.Index>? in
        text.range(of: token, range: startRange.upperBound..<text.endIndex)
    }

    guard let endRange = candidates.min(by: { $0.lowerBound < $1.lowerBound }) else {
        throw WebsiteLinkedDevicesRealSiteIconsContractError.violation("Missing section end after \(start): \(endTokens.joined(separator: " | "))")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteLinkedDevicesRealSiteIconsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func verifySource(_ source: String, name: String) throws {
    let strip = try section(
        source,
        from: "private var websiteLinkedDevicesStrip: some View",
        to: "private var websiteLinkedDevicesCompactLine: some View"
    )
    let compactLine = try section(
        source,
        from: "private var websiteLinkedDevicesCompactLine: some View",
        to: "private var websiteLinkedDevicesCompactText: String"
    )
    let savedIcons = try section(
        source,
        from: "private var websiteSavedSitesStatusIcon: some View",
        to: "private func websiteLinkedDeviceStatus(title: String, value: String, icon: String, color: Color) -> some View"
    )
    let statusRenderer = try section(
        source,
        from: "private func websiteLinkedDeviceStatus(title: String, value: String, icon: String, color: Color) -> some View",
        toAny: [
            "private func focusWebsiteInput",
            "private var websiteTogetherPrimaryActionTitle: String"
        ]
    )

    try require(
        strip.contains("title: \"Sites\"") &&
            strip.contains("websiteSavedSitesStatusIcon") &&
            !strip.contains("title: \"Sites\",\n                    value: websiteSharedListValue,\n                    icon: ReFocusIconography.Website.policy"),
        "\(name) Sites status cell must use the saved-site favicon stack instead of a permanent generic policy symbol."
    )

    try require(
        compactLine.contains("websiteSavedSitesCompactIcon") &&
            !compactLine.contains("Image(systemName: ReFocusIconography.Website.policy)"),
        "\(name) compact linked-device line must use the saved-site favicon stack when sites exist."
    )

    try requireContains(savedIcons, "private var websiteSavedSitesStatusIcon: some View", "\(name) must define a full-size saved-site icon view.")
    try requireContains(savedIcons, "private var websiteSavedSitesCompactIcon: some View", "\(name) must define a compact saved-site icon view.")
    try requireContains(savedIcons, "if displayedWebsiteCount == 0", "\(name) saved-site icons may fall back only when there are no sites.")
    try requireContains(savedIcons, "WebsiteFaviconStack(", "\(name) saved-site status must render real favicons.")
    try requireContains(savedIcons, "domains: displayedWebsites.map(\\.domain)", "\(name) saved-site favicons must use the actual displayed saved domains.")
    try requireContains(savedIcons, "maxVisible: 2", "\(name) saved-site status should stay compact and scannable.")
    try requireContains(savedIcons, "Image(systemName: ReFocusIconography.Website.policy)", "\(name) empty state may keep a generic policy symbol as fallback.")

    try require(
        statusRenderer.contains("private func websiteLinkedDeviceStatus<Icon: View>") &&
            statusRenderer.contains("@ViewBuilder icon: () -> Icon") &&
            statusRenderer.contains("icon()") &&
            statusRenderer.range(of: "icon()")!.lowerBound < statusRenderer.range(of: "Text(title)")!.lowerBound,
        "\(name) linked-device status renderer must accept real object icons before status text."
    )
}

do {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try verifySource(iosWebsites, name: "iOS Websites")
    try verifySource(macWebsites, name: "macOS Websites")

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Website Linked Devices Real Site Icons", "Ledgers must record this linked-device real-site icon pass.")
        try requireContains(ledger, "VerifyWebsiteLinkedDevicesRealSiteIconsContract.swift", "Ledgers must mention this verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509", "Ledgers must cite the inspected Calm settings-row reference.")
        try requireContains(ledger, "https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58", "Ledgers must cite the inspected Opal selected-app/block-list reference.")
        try requireContains(ledger, "source/build", "Ledgers must keep this as source/build proof, not physical runtime proof.")
    }

    print("Website linked-device saved-site icons verified: saved-site sync rows lead with real favicons and keep generic symbols as empty fallback only.")
} catch {
    let message = "Website linked-device saved-site icon verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
