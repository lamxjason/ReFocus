import Foundation

enum BlocksOpalCalmPlainRowsContractError: Error, CustomStringConvertible {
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
let beforeScreenshot = "scratch/qa/blocks-opal-calm-audit-20260625/iphone17-blocks-before.png"
let afterScreenshot = "scratch/qa/blocks-opal-calm-audit-20260625/iphone17-blocks-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw BlocksOpalCalmPlainRowsContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw BlocksOpalCalmPlainRowsContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BlocksOpalCalmPlainRowsContractError.violation(message)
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
        throw BlocksOpalCalmPlainRowsContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw BlocksOpalCalmPlainRowsContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let design = try source("DESIGN.md")

    try requireFile(beforeScreenshot)
    try requireFile(afterScreenshot)

    let headerTitle = try section(blocksOverview, from: "private var protectionHeaderTitle: String", to: "private var protectionHeaderSubtitle: String")
    let headerSubtitle = try section(blocksOverview, from: "private var protectionHeaderSubtitle: String", to: "#if os(iOS)")
    let appsLaneStatus = try section(blocksOverview, from: "private var appsLaneStatus: String", to: "private var appsLaneStatusColor: Color")
    let appsLaneDetail = try section(blocksOverview, from: "private var appsLaneDetail: String", to: "#endif")
    let syncTitle = try section(blocksOverview, from: "private var syncTitle: String", to: "private var syncSubtitle: String")
    let syncSubtitle = try section(blocksOverview, from: "private var syncSubtitle: String", to: "private var syncMarkTone")
    let websiteLaneDetail = try section(blocksOverview, from: "private var websiteLaneDetail: String", to: "private var websiteLaneStatus: String")
    let websiteLaneStatus = try section(blocksOverview, from: "private var websiteLaneStatus: String", to: "private var websiteLaneStatusColor: Color")

    try requireContains(headerTitle, #"return "Blocking""#, "Blocks live state must be direct.")
    try requireContains(headerTitle, #"return "Blocks""#, "Blocks idle/configured state must use one stable title.")
    try requireNotContains(headerTitle, #"return "Your blocks""#, "Blocks must not add possessive header copy.")
    try requireNotContains(headerTitle, #"return "Blocking now""#, "Blocks live title must stay short.")

    try requireContains(headerSubtitle, #"return "Focus is on.""#, "Blocks live subtitle must be calm and short.")
    try requireContains(headerSubtitle, #"return "Saved for Focus.""#, "Configured Blocks subtitle must name the saved state.")
    try requireContains(headerSubtitle, #"return "Choose what Focus blocks.""#, "Empty Blocks subtitle must be task-oriented.")
    try requireNotContains(headerSubtitle, #"Saved sites and apps for Focus."#, "Configured Blocks subtitle must not over-explain the saved object.")
    try requireNotContains(blocksOverview, "selectionSummaryChip(", "Blocks hero must not show one-site or one-app count chips.")
    try requireNotContains(blocksOverview, #"websiteSyncManager.blockedWebsites.count) site"#, "Blocks must not sell the product through a one-site count.")

    try requireNotContains(blocksOverview, "protectionHeaderNeedsAttention", "Leftover unused protectionHeaderNeedsAttention stays deleted.")
    try requireNotContains(blocksOverview, "private var syncIcon", "Leftover unused syncIcon stays deleted.")
    try requireNotContains(blocksOverview, "private var syncColor", "Leftover unused syncColor stays deleted.")
    try requireContains(blocksOverview, "private var syncCard: some View", "Live syncCard stays.")
    try requireContains(blocksOverview, "private var syncMarkTone", "Live syncCard tone stays.")
    try requireContains(blocksOverview, "protectionHeaderCard", "Live Blocks header stays.")

    try requireContains(appsLaneStatus, #"localProtectionTargetCount == 0 ? "Choose" : "Selected""#, "App lane status must be a plain state, not a count.")
    try requireContains(appsLaneDetail, #"return "Choose apps for Focus.""#, "Empty app lane must stay object-led.")
    try requireContains(appsLaneDetail, #"return "Saved on iPhone.""#, "Selected app lane must be honest before Focus starts.")
    try requireNotContains(appsLaneDetail, "Choose apps to block.", "App lane must not repeat blocking mechanics.")
    try requireNotContains(appsLaneDetail, "Blocked on iPhone.", "App lane must not imply active blocking while idle.")

    try requireContains(syncSubtitle, #"return "Saved sites on Mac and iPhone.""#, "Sync card must describe the paid saved-site relationship.")
    try requireContains(syncTitle, #"if !supabaseManager.isAuthenticated { return "Mac and iPhone" }"#, "Signed-out sync card must lead with the device relationship.")
    try requireContains(syncSubtitle, #"return "Sign in once on Mac and iPhone.""#, "Signed-out sync card must own sign-in setup in one place.")
    try requireContains(syncSubtitle, #"return "Refresh saved sites.""#, "Sync repair copy must avoid multi-step technical copy.")
    try requireContains(syncSubtitle, #"return "Saved sites on Mac and iPhone.""#, "Connected-device sync copy must not use here/there phrasing.")
    try requireNotContains(syncSubtitle, "Tap Refresh, then open", "Sync card must not read like a technical checklist.")
    try requireNotContains(syncSubtitle, "Sign in to use saved sites", "Sync card must use shorter account setup wording.")
    try requireNotContains(syncSubtitle, "then open ReFocus", "Signed-out sync card must avoid instruction-chain copy.")
    try requireNotContains(syncSubtitle, "It saves there", "Sync card must avoid vague here/there wording.")

    try requireContains(websiteLaneDetail, #"return "Add sites for Focus.""#, "Empty website lane must be plain.")
    try requireContains(websiteLaneDetail, #"return "Yearly plan for Mac and iPhone.""#, "Unpaid website lane must name the paid device outcome.")
    try requireContains(websiteLaneDetail, #"return "Sign in for Mac and iPhone.""#, "Signed-out website lane must make the cross-device action clear.")
    try requireContains(websiteLaneDetail, #"return "Saved on Mac and iPhone.""#, "Ready website lane must use the cross-device saved-site phrase.")
    try requireContains(websiteLaneDetail, #"return "Refresh saved sites.""#, "Website repair lane must stay short.")
    try requireNotContains(websiteLaneDetail, "Sign in to use saved sites", "Website lane must not duplicate the sync-card sign-in copy.")
    try requireNotContains(websiteLaneDetail, "Tap Refresh, then open", "Website lane must not duplicate repair instructions.")

    try requireContains(websiteLaneStatus, #"return "Mac and iPhone""#, "Matched website status must name the user-visible device outcome.")
    try requireContains(websiteLaneStatus, #"return "Saved""#, "Default saved website status must avoid one-site count language.")
    try requireContains(websiteLaneStatus, #"hasRecentlySeenOtherDevice { return "Mac and iPhone" }"#, "Recently seen paired devices must name the Mac/iPhone saved-site outcome.")
    try requireNotContains(websiteLaneStatus, "websiteSyncManager.blockedWebsites.count", "Website status must not show weak one-site value.")

    let ledgerNeedles = [
        "Blocks Opal Calm Plain Rows",
        "VerifyBlocksOpalCalmPlainRowsContract.swift",
        beforeScreenshot,
        afterScreenshot,
        "https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9",
        "https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d",
        "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509"
    ]

    for needle in ledgerNeedles {
        try requireContains(developmentStatus, needle, "DEVELOPMENT_STATUS.md must record this Blocks Opal/Calm pass.")
        try requireContains(designQA, needle, "DESIGN_QA.md must record this Blocks Opal/Calm pass.")
        try requireContains(mobbinReferences, needle, "MOBBIN_REFERENCES.md must record this Blocks Opal/Calm pass.")
        try requireContains(physicalQA, needle, "PHYSICAL_DEVICE_QA.md must record this Blocks Opal/Calm pass.")
    }

    try requireContains(design, "Leftover unused Blocks helpers `protectionHeaderNeedsAttention` / `syncIcon` / `syncColor` stay deleted", "DESIGN.md must lock leftover unused Blocks helpers stay deleted.")

    print("Blocks Opal/Calm plain rows verified: Blocks is row-led, saved-object language is short, setup copy is not duplicated, and one-site count language is gone.")
} catch {
    let message = "Blocks Opal/Calm plain rows verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
