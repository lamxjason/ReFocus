import Foundation

enum ProtectionOverviewFirstViewportContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingContract(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingContract(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw ProtectionOverviewFirstViewportContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionOverviewFirstViewportContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message) Unexpected: \(needle)")
}

do {
    let blocks = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")

    for token in [
        ".navigationTitle(\"Blocks\")",
        ".navigationBarTitleDisplayMode(.inline)",
        ".toolbar(.hidden, for: .navigationBar)",
        "private var scrollBottomPadding: CGFloat",
        "private var tabBarClearanceInset: CGFloat",
        ".safeAreaInset(edge: .bottom)",
        "return \"Blocking\"",
        "return \"Blocks\"",
        "return \"Focus is on.\"",
        "return \"Saved for Focus.\"",
        "return \"Choose what Focus blocks.\"",
        "return \"Choose apps for Focus.\"",
        "return \"Saved on iPhone.\"",
        "return \"Saved sites on Mac and iPhone.\"",
        "return \"Yearly plan for Mac and iPhone.\"",
        "return \"Saved on Mac and iPhone.\"",
        "title: \"Sites\"",
        "title: \"iPhone apps\"",
        "private var appsLaneStatus: String",
        "private var websiteLaneStatus: String"
    ] {
        try requireContains(blocks, token, "Blocks overview must keep compact, plain protection setup copy.")
    }
    for token in [
        "return \"Your blocks\"",
        "return \"Choose websites and apps.\"",
        "return \"Focus will use these.\"",
        "return \"Choose apps to block.\"",
        "return \"Blocked on iPhone.\"",
        "return \"Unlock Mac and iPhone.\"",
        "return \"On Mac and iPhone.\"",
        "Block distracting sites on Mac and iPhone."
    ] {
        try requireNotContains(blocks, token, "Blocks overview must not restore pre-Opal/Calm setup copy.")
    }
    try requireNotContains(blocks, "value: \"Mac and iPhone\"", "Blocks overview Apps page must not restore the old explanatory Mac and iPhone scope badge.")
    try requireNotContains(blocks, "private var appsScopeStrip: some View", "Blocks overview Apps page must not restore the old scope strip.")
    try requireNotContains(blocks, "private var appsIconPreviewCard: some View", "Blocks overview Apps page must not restore the duplicate empty Choose apps row.")
    try requireNotContains(blocks, "Manage exactly what ReFocus blocks locally on this device and what follows you across Mac and iPhone.", "Blocks header must not return to long instructional copy.")
    try requireNotContains(blocks, "protectionMetric(value: \"\\(localProtectionTargetCount)\", label: \"apps\")", "Blocks first viewport must avoid zero-metric boxes.")
    try requireNotContains(blocks, "Upgrade when you want the same list on Mac and iPhone.", "Blocks copy must not use old same-list phrasing.")

    for token in [
        "Text(websiteTogetherTitle)",
        "Text(websiteTogetherPrimaryActionTitle)",
        "private var websiteLinkedDevicesStrip: some View",
        "websiteLinkedDeviceStatus(",
        "title: \"Sites\"",
        "title: currentDeviceShortTitle",
        "title: otherDeviceShortTitle",
        "Text(savedWebsiteListSubtitle)",
        "Saved on Mac and iPhone.",
        "Sign in with Apple on Mac and iPhone.",
        "Add sites first.",
        #"Open ReFocus on \(otherDeviceShortTitle)."#,
        "private var websiteSharedListValue: String",
        "private var websiteBlockingScopeValue: String",
        "private var safariPreparedCompactNotice: some View",
        "private var websiteList: some View {\n        LazyVStack",
        "Text(\"Starter lists\")",
        "private var shouldShowStarterListsWithSavedSites: Bool",
        "displayedWebsiteCount > 0 && displayedWebsiteCount < 5",
        "missingDomains.isEmpty ? \"Added\" : \"Add\"",
        "return \"See plan\"",
        "return \"Sign in\"",
        "return \"Update\"",
        "return \"Saved\"",
        "return \"Add sites first.\""
    ] {
        try requireContains(websites, token, "Websites first viewport must stay compact around add field, saved sites, and starter lists.")
    }
    try requireNotContains(websites, "private var websiteTogetherSteps: [ReFocusTogetherSetupStep]", "Websites first viewport must not reintroduce the multi-step setup rail.")
    try requireNotContains(websites, "Text(\"Or type one website above.\")", "Websites starter lists must avoid extra helper copy.")
    try requireNotContains(websites, "Text(\"Packs\")", "Websites starter section must use the current plain label.")

    try requireContains(developmentStatus, "Protection Overview First Viewport", "Development status must record the Protection overview first-viewport guard.")
    try requireContains(developmentStatus, "VerifyProtectionOverviewFirstViewportContract.swift", "Development status must mention this verifier.")
    try requireContains(designQA, "Protection overview first viewport", "Design QA must record the compact Protection overview.")
    try requireContains(designQA, "Opal", "Design QA must cite Opal blocking references.")
    try requireContains(designQA, "Calm", "Design QA must cite Calm quiet settings references.")

    print("Protection overview first viewport verified: compact Blocks and Websites first-scan copy is source-guarded.")
} catch {
    let message = "Protection overview first viewport verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
