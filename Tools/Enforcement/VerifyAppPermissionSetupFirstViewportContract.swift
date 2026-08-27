import Foundation

enum AppPermissionSetupFirstViewportContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case missingPattern(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .missingPattern(let message):
            return "Missing app-permission setup first-viewport contract: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let screenshotPath = "scratch/qa/opal-calm-apps-simplification-20260625/iphone17-apps-after.png"

func source(_ relativePath: String) throws -> String {
    let url = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw AppPermissionSetupFirstViewportContractError.missingFile(relativePath)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw AppPermissionSetupFirstViewportContractError.missingPattern(message)
    }
}

func requireFileExists(_ relativePath: String, _ message: String) throws {
    let url = root.appendingPathComponent(relativePath)
    try require(FileManager.default.fileExists(atPath: url.path), message)
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let startRange = text.range(of: startToken) else {
        throw AppPermissionSetupFirstViewportContractError.missingPattern("Missing section start: \(startToken)")
    }

    guard let end = text.range(of: endToken, range: startRange.upperBound..<text.endIndex)?.lowerBound else {
        throw AppPermissionSetupFirstViewportContractError.missingPattern("Missing section end after \(startToken): \(endToken)")
    }

    return String(text[startRange.lowerBound..<end])
}

func run() throws {
    let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
    let blocksOverview = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireFileExists(
        screenshotPath,
        "Fresh iPhone Apps screenshot must exist for the one-action Choose apps first viewport."
    )

    try require(
        iconography.contains("enum AppSelection") &&
            iconography.contains("static let removeTarget = \"minus.circle.fill\"") &&
            !iconography.contains("static let permission = \"lock\"") &&
            !iconography.contains("static let editTargets = \"slider.horizontal.3\""),
        "App-selection iconography keeps the live remove mark and leftover unused tokens stay deleted."
    )

    try require(
            blocksOverview.contains("private var appsListEditor: some View") &&
            blocksOverview.contains("private var appsSetupCard: some View") &&
            blocksOverview.contains("Text(\"iPhone apps\")") &&
            blocksOverview.contains("return \"Blocked during Focus.\"") &&
            blocksOverview.contains("return \"\\(blockEnforcementManager.localAppSelection.totalCount) selected\"") &&
            !blocksOverview.contains("Pick apps or categories.") &&
            !blocksOverview.contains("Pick distracting apps.") &&
            !blocksOverview.contains("Remove below.") &&
            !blocksOverview.contains("return \"Choose apps on iPhone.\"") &&
            !blocksOverview.contains("Allow once to choose apps.") &&
            !blocksOverview.contains("Allow Screen Time once."),
        "Apps must open as one compact local app setup row with outcome copy, not as a duplicate title, scope explainer, or technical permission dashboard."
    )

    let appsSetupCard = try section(
        blocksOverview,
        from: "private var appsSetupCard: some View",
        to: "@ViewBuilder\n    private var appsSetupLeadingIcon"
    )
    try require(
        appsSetupCard.contains(".fill(DesignSystem.Colors.backgroundCard)") &&
            !appsSetupCard.contains("strokeBorder("),
        "The Apps setup card must use fill and spacing only; do not bring back the outline around the app-picking surface."
    )

    try require(
        !blocksOverview.contains("private var appsScopeStrip: some View") &&
            !blocksOverview.contains("private func appScopePill") &&
            !blocksOverview.contains("value: \"iPhone\"") &&
            !blocksOverview.contains("value: \"Mac and iPhone\"") &&
            !blocksOverview.contains("Text(\"Apps stay on iPhone.\")") &&
            !blocksOverview.contains("private var appsIconPreviewCard: some View") &&
            !blocksOverview.contains("private var appsPlaceholderMark: some View") &&
            !blocksOverview.contains("private var sharedWebsiteBoundaryRow: some View"),
        "Apps setup must remove the old local-app/Mac-iPhone scope strip and duplicate Choose apps row so the page has one obvious action."
    )

    try require(
            blocksOverview.contains("private var appsInlineActionTitle: String") &&
            blocksOverview.contains("return \"Choose\"") &&
            blocksOverview.contains("return blockEnforcementManager.localAppSelection.hasSelections ? \"Change\" : \"Choose\"") &&
            blocksOverview.contains("private var appsInlineActionAccessibilityLabel: String") &&
            blocksOverview.contains("\"Choose iPhone apps to block during Focus.\"") &&
            blocksOverview.contains("\"Change blockers. Deselect below.\"") &&
            blocksOverview.contains("\"Choose apps to block during Focus.\"") &&
            !blocksOverview.contains("Screen Time permission opens first."),
        "Apps setup must expose one compact action for permission, adding, and editing local targets without narrating permission mechanics."
    )

    try require(
        blocksOverview.contains("Task { @MainActor in") &&
            blocksOverview.contains("try await blockEnforcementManager.requestScreenTimeAuthorization()") &&
            blocksOverview.contains("if blockEnforcementManager.isScreenTimeAuthorized") &&
            blocksOverview.contains("pickerSelection = blockEnforcementManager.localAppSelection.selection") &&
            blocksOverview.contains("showingPicker = true"),
        "After Screen Time permission succeeds, Apps must continue directly into the native picker instead of making the user tap again."
    )

    try require(
        !blocksOverview.contains("Text(\"Screen Time Required\")") &&
            !blocksOverview.contains("private var appsPageHeader: some View") &&
            !blocksOverview.contains("Only iPhone. Websites are shared separately.") &&
            !blocksOverview.contains("private var screenTimeRequirementRow: some View") &&
            !blocksOverview.contains("Text(\"Allow app blocking\")") &&
            !blocksOverview.contains("Choose once, then pick the apps you want quiet.") &&
            !blocksOverview.contains("Choose apps to quiet.") &&
            !blocksOverview.contains("Pick apps, categories, or web groups.") &&
            !blocksOverview.contains("Text(\"Apps on iPhone\")") &&
            !blocksOverview.contains("private var emptyAppsRow: some View") &&
            !blocksOverview.contains("Text(\"No apps selected\")") &&
            !blocksOverview.contains("Block apps on iPhone") &&
            !blocksOverview.contains("title: \"Screen Time\"") &&
            !blocksOverview.contains("title: \"App picks\"") &&
            !blocksOverview.contains("private var authorizationPrompt: some View") &&
            blocksOverview.contains("ScrollView(showsIndicators: false)") &&
            blocksOverview.contains(".padding(.bottom, 180)"),
        "The old permission dashboard must stay removed and the surface must keep bottom-tab clearance."
    )

    for ledger in [designQA, mobbinReferences, developmentStatus, physicalQA] {
        try require(
            ledger.contains("Apps Opal Calm Quiet Block List") &&
                ledger.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
                ledger.contains("https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf") &&
                ledger.contains("https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33") &&
                ledger.contains("https://mobbin.com/screens/ef11dd5e-45c2-450f-9ec6-ec87aaf66057") &&
                ledger.contains(screenshotPath),
            "All QA ledgers must record the Opal/Calm Apps simplification and fresh screenshot evidence."
        )
    }

    print("App permission setup first viewport verified: Apps opens as one action-led setup card with Choose, Change, selected count, and visible selected-row deselect paths.")
}

do {
    try run()
} catch {
    let message = "App permission setup first viewport verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
