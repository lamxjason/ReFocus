import Foundation

enum BlocksOverviewRealTargetIconsContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/blocks-overview-category-icon-opal-calm-20260625/iphone17-blocks-category-icon.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw BlocksOverviewRealTargetIconsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw BlocksOverviewRealTargetIconsContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BlocksOverviewRealTargetIconsContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw BlocksOverviewRealTargetIconsContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw BlocksOverviewRealTargetIconsContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let laneSection = try section(
        blocksOverview,
        from: "private func protectionLane<Icon: View>",
        to: "private var websiteLaneIcon: some View"
    )
    let websiteIconSection = try section(
        blocksOverview,
        from: "private var websiteLaneIcon: some View",
        to: "#if os(iOS)"
    )
    let appsIconSection = try section(
        blocksOverview,
        from: "private var appsLaneIcon: some View",
        to: "#endif"
    )

    try requireFile(screenshotPath)

    try require(
        blocksOverview.contains("protectionLane(\n                                title: \"Sites\"") &&
            blocksOverview.contains("websiteLaneIcon") &&
            blocksOverview.contains("protectionLane(\n                                title: \"iPhone apps\"") &&
            blocksOverview.contains("appsLaneIcon") &&
            !blocksOverview.contains("mark: ReFocusTargetMark.Kind"),
        "Blocks overview lanes must inject stable app/site row icons without accepting a loose generic mark parameter."
    )

    try require(
        laneSection.contains("@ViewBuilder icon: () -> Icon") &&
            laneSection.contains("icon()\n                .frame(width: 50, height: 36, alignment: .leading)"),
        "The lane must reserve a stable fixed icon slot so favicon/app-token stacks do not resize the row."
    )

    try require(
        websiteIconSection.contains("ReFocusTargetMark(kind: .websites, size: 34") &&
            !websiteIconSection.contains("WebsiteFaviconObjectPreview(") &&
            !websiteIconSection.contains("domains: websiteLaneDomains") &&
            !websiteIconSection.contains("private var websiteLaneDomains: [String]") &&
            !websiteIconSection.contains("ReFocusTargetSummaryMark("),
        "The Sites overview lane is a category row, so it must use the calm Sites mark. Real favicons belong on concrete saved-site rows."
    )

    try require(
        appsIconSection.contains("ReFocusScreenTimeTargetIcon(") &&
            appsIconSection.contains("selection: blockEnforcementManager.localAppSelection.selection") &&
            appsIconSection.contains("ReFocusTargetMark(kind: .apps") &&
            !appsIconSection.contains("ScreenTimeTargetIconStack("),
        "The iPhone apps lane must use one native selected Screen Time icon when available, with a plain app mark as the empty fallback and no repeated token stack."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Blocks Overview Category Icon") &&
                ledger.contains("VerifyBlocksOverviewRealTargetIconsContract.swift") &&
                ledger.contains("ReFocusTargetMark(kind: .websites") &&
                ledger.contains("ReFocusScreenTimeTargetIcon") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
                ledger.contains("https://mobbin.com/screens/e31b694f-e53b-4a35-b0e0-0a12cecaa8ac") &&
                ledger.contains("https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b"),
            "All ledgers must record the Blocks overview category-icon pass with screenshot evidence and Opal/Calm references."
        )
    }

    print("Blocks overview category icons verified: the Sites lane stays a category mark, while concrete app/site target rows keep real identity icons.")
} catch {
    let message = "Blocks overview real target icons verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
