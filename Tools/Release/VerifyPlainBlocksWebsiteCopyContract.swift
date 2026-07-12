import Foundation

enum PlainBlocksWebsiteCopyContractError: Error, CustomStringConvertible {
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
let blocksScreenshot = "scratch/qa/plain-blocks-website-copy-20260623/iphone17-blocks-plain-copy.png"
let websitesScreenshot = "scratch/qa/plain-blocks-website-copy-20260623/iphone17-websites-plain-copy.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PlainBlocksWebsiteCopyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path) else {
        throw PlainBlocksWebsiteCopyContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PlainBlocksWebsiteCopyContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw PlainBlocksWebsiteCopyContractError.violation("Missing section start: \(start)")
    }
    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw PlainBlocksWebsiteCopyContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(rest[..<endRange.lowerBound])
}

do {
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let blocksHeaderSubtitle = try section(
        blocksOverview,
        from: "private var protectionHeaderSubtitle: String",
        to: "#if os(iOS)"
    )
    let appsLaneDetail = try section(
        blocksOverview,
        from: "private var appsLaneDetail: String",
        to: "#endif"
    )
    let blocksSyncAction = try section(
        blocksOverview,
        from: "@ViewBuilder\n    private var syncAction: some View",
        to: "private func protectionLane"
    )
    let websiteLaneDetail = try section(
        blocksOverview,
        from: "private var websiteLaneDetail: String",
        to: "private var websiteLaneStatus: String"
    )
    let websiteSubtitle = try section(
        websiteList,
        from: "private var websiteCommandSubtitle: String",
        to: "private var displayedWebsiteCount"
    )
    let websiteTogetherSubtitle = try section(
        websiteList,
        from: "private var websiteTogetherSubtitle: String",
        to: "private var currentDeviceSetupIcon"
    )
    let syncNoticeSubtitle = try section(
        websiteList,
        from: "private var syncNoticeSubtitle: String",
        to: "private var syncNoticeColor"
    )
    let savedWebsiteListSubtitle = try section(
        websiteList,
        from: "private var savedWebsiteListSubtitle: String",
        to: "// MARK: - Website List"
    )
    let emptyPremiumPrompt = try section(
        websiteList,
        from: "private var emptyPremiumSyncPrompt: some View",
        to: "private var emptyState: some View"
    )
    let macEmptyPremiumPrompt = try section(
        macWebsites,
        from: "private var emptyPremiumSyncPrompt: some View",
        to: "private var emptyState: some View"
    )
    let presetMark = try section(
        brandIcon,
        from: "struct ReFocusPresetPackMark: View",
        to: "struct ReFocusTabMark: View"
    )

    try requireFile(blocksScreenshot)
    try requireFile(websitesScreenshot)

    try require(
        blocksHeaderSubtitle.contains("Choose what Focus blocks.") &&
            blocksHeaderSubtitle.contains("Saved for Focus.") &&
            blocksHeaderSubtitle.contains("Focus is on.") &&
            !blocksHeaderSubtitle.contains("Sites can sync. Apps stay here.") &&
            !blocksHeaderSubtitle.contains("Focus will use these."),
        "Blocks first viewport must describe the user task and state with short Opal/Calm-style copy, not sync implementation."
    )
    try require(
        appsLaneDetail.contains("Choose apps for Focus.") &&
            appsLaneDetail.contains("Saved on iPhone.") &&
            !appsLaneDetail.contains("Only iPhone."),
        "iPhone app row must explain the action once and avoid local-storage language."
    )
    try require(
        blocksSyncAction.contains("Text(deviceRegistry.hasRecentWebsitePolicyMismatch ? \"Update\" : \"Retry\")") &&
            !blocksSyncAction.contains("Sync Now"),
        "Buyer-facing Blocks action must say Update or Retry, not Sync Now."
    )
    try require(
        websiteLaneDetail.contains("Add sites for Focus.") &&
            websiteLaneDetail.contains("Yearly plan for Mac and iPhone.") &&
            websiteLaneDetail.contains("Sign in for Mac and iPhone.") &&
            websiteLaneDetail.contains("Saved on Mac and iPhone.") &&
            !websiteLaneDetail.contains("Sign in to share these sites."),
        "Website lane copy must stay plain and device-oriented."
    )

    for visibleCopySection in [websiteSubtitle, websiteTogetherSubtitle, syncNoticeSubtitle, savedWebsiteListSubtitle] {
        try require(
            !visibleCopySection.contains("Apps stay local") &&
                !visibleCopySection.contains("Upgrade once") &&
                !visibleCopySection.contains("Tap Sync Now") &&
                !visibleCopySection.contains("Choose the saved sites to use on Mac and iPhone") &&
                !visibleCopySection.contains("Upgrade for Mac too") &&
                !visibleCopySection.contains("Sign in for Mac too"),
            "Visible Websites copy must not regress to technical or awkward sync phrasing."
        )
    }

    try require(
        emptyPremiumPrompt.contains("Image(systemName: ReFocusIconography.Website.devicePair)") &&
            macEmptyPremiumPrompt.contains("Image(systemName: ReFocusIconography.Website.devicePair)") &&
            emptyPremiumPrompt.contains("Text(\"Mac and iPhone\")") &&
            macEmptyPremiumPrompt.contains("Text(\"Mac and iPhone\")") &&
            emptyPremiumPrompt.contains("Text(\"Add sites once. They appear on Mac and iPhone.\")") &&
            macEmptyPremiumPrompt.contains("Text(\"Add sites once. They appear on Mac and iPhone.\")") &&
            emptyPremiumPrompt.contains("Text(\"See plan\")") &&
            macEmptyPremiumPrompt.contains("Text(\"See plan\")") &&
            !emptyPremiumPrompt.contains("ReFocusSharedListObject") &&
            !macEmptyPremiumPrompt.contains("ReFocusSharedListObject") &&
            !emptyPremiumPrompt.contains("ReFocusLinkMark(size: 36, tone: .idle, kind: .devices)") &&
            !macEmptyPremiumPrompt.contains("ReFocusLinkMark(size: 36, tone: .idle, kind: .devices)"),
        "Empty Websites paid row must use one quiet device-pair mark with plain Opal/Calm-style copy, not a decorative object or repeated paired-device glyph."
    )
    try require(
        !presetMark.contains("Text(\"+\\(domains.count - 1)\")") &&
            presetMark.contains(".frame(width: size, height: size)") &&
            presetMark.contains("return \"timer\"") &&
            presetMark.contains("return \"bubble.left\"") &&
            presetMark.contains("return \"play.rectangle\"") &&
            presetMark.contains("return \"newspaper\"") &&
            !presetMark.contains("WebsiteFaviconStack("),
        "Starter pack marks must use one fixed-width category symbol; the row subtitle owns the count."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Plain Blocks and Website Copy") &&
                ledger.contains("VerifyPlainBlocksWebsiteCopyContract.swift") &&
                ledger.contains(blocksScreenshot) &&
                ledger.contains(websitesScreenshot) &&
                ledger.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
                ledger.contains("https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b"),
            "All ledgers must record the plain Blocks/Websites copy pass, screenshots, verifier, and Opal/Calm Mobbin references."
        )
    }

    try require(
        physicalQA.contains("Physical runtime remains blocked") &&
            physicalQA.contains("Developer Mode is disabled"),
        "Physical QA must keep simulator UI proof separate from real blocking/sync proof."
    )

    print("Plain Blocks/Websites copy verified: first viewport is plain, empty upsell uses a clean device mark, starter packs avoid repeated logos, and ledgers cite Mobbin proof.")
} catch {
    let message = "Plain Blocks/Websites copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
