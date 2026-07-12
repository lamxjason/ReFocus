import Foundation

enum BlocksOverviewQuietRowsContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingSection(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingSection(let token):
            return "Missing section: \(token)"
        case .violation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let screenshotPath = "scratch/qa/blocks-overview-quiet-rows-20260623/iphone17-blocks-quiet-rows.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw BlocksOverviewQuietRowsContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path) else {
        throw BlocksOverviewQuietRowsContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BlocksOverviewQuietRowsContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let startRange = text.range(of: startToken) else {
        throw BlocksOverviewQuietRowsContractError.missingSection(startToken)
    }

    guard let end = text.range(of: endToken, range: startRange.upperBound..<text.endIndex)?.lowerBound else {
        throw BlocksOverviewQuietRowsContractError.missingSection(endToken)
    }

    return String(text[startRange.lowerBound..<end])
}

do {
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let lanesContainer = try section(
        blocksOverview,
        from: "VStack(alignment: .leading, spacing: 0)",
        to: "if shouldShowBlocksSyncCard"
    )
    let laneRenderer = try section(
        blocksOverview,
        from: "private func protectionLane<Icon: View>",
        to: "private var websiteLaneIcon: some View"
    )

    try requireFile(screenshotPath)

    try requireContains(
        lanesContainer,
        "RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous)\n                            .fill(DesignSystem.Colors.backgroundCard)",
        "Blocks overview primary lanes must use a calm card fill so the target icons are not boxed by a stronger elevated panel."
    )
    try requireNotContains(
        lanesContainer,
        ".fill(DesignSystem.Colors.backgroundElevated)",
        "Blocks overview lanes should not use the stronger elevated panel fill that makes the icon rows feel boxed."
    )
    try requireContains(
        lanesContainer,
        ".clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.lg, style: .continuous))",
        "The grouped lane surface should clip as one list, not draw separate outlined rows."
    )
    try requireContains(
        lanesContainer,
        "Rectangle()\n                            .fill(DesignSystem.Colors.borderSubtle)\n                            .frame(height: 0.5)\n                            .padding(.leading, 74)",
        "The Sites/App lanes must use one quiet Calm-style hairline separator between rows."
    )
    try requireNotContains(
        laneRenderer,
        ".strokeBorder(DesignSystem.Colors.border",
        "Protection lanes must not draw a bordered card around each tappable row."
    )
    try requireNotContains(
        laneRenderer,
        ".fill(DesignSystem.Colors.backgroundElevated.opacity(0.64))",
        "Protection lanes must not restore the old individual card fill."
    )
    try requireNotContains(
        laneRenderer,
        "Capsule().strokeBorder(statusColor.opacity",
        "Status pills should stay soft and text-led, without another outline."
    )
    try requireNotContains(
        laneRenderer,
        "Capsule().fill(statusColor.opacity",
        "Status labels should not sit in extra filled pills next to the real app/site icons."
    )
    try requireNotContains(
        laneRenderer,
        "Image(systemName: \"chevron.right\")",
        "Protection lanes must not repeat the row action with a chevron when the status pill already names the action."
    )
    try requireContains(
        blocksOverview,
        "ReFocusTargetMark(kind: .websites, size: 34",
        "The quieter row treatment must keep the Sites overview row as a category mark, not a random saved-site favicon."
    )
    try requireNotContains(
        blocksOverview,
        "domains: websiteLaneDomains",
        "The grouped Blocks overview must not turn the category row into a saved-site favicon preview."
    )
    try requireContains(
        blocksOverview,
        "ReFocusScreenTimeTargetIcon(",
        "The quieter row treatment must preserve native Screen Time selected app icons."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Blocks Overview Quiet Rows",
            "Ledgers must record the quiet Blocks overview row pass."
        )
        try requireContains(
            ledger,
            "Blocks Overview Category Icon",
            "Ledgers must record the follow-up that keeps category rows distinct from object rows."
        )
        try requireContains(
            ledger,
            "VerifyBlocksOverviewQuietRowsContract.swift",
            "Ledgers must mention the quiet Blocks row verifier."
        )
        try requireContains(
            ledger,
            "scratch/qa/blocks-overview-category-icon-opal-calm-20260625/iphone17-blocks-category-icon.png",
            "Ledgers must include fresh screenshot evidence for the category icon pass."
        )
        try requireContains(
            ledger,
            screenshotPath,
            "Ledgers must include fresh screenshot evidence for the quiet Blocks row pass."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58",
            "Ledgers must cite the Opal selected-app list reference."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b",
            "Ledgers must cite the Calm quiet settings-row reference."
        )
    }

    try requireContains(
        physicalQA,
        "does **not** prove physical Screen Time app shielding",
        "Physical QA must keep this visual pass separate from real blocking proof."
    )

    print("Blocks overview quiet rows verified: Sites and iPhone apps render as one clean grouped list with category/app identity, a single separator, and no per-row border chrome.")
} catch {
    let message = "Blocks overview quiet rows verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
