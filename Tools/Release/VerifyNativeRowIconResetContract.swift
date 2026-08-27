import Foundation

enum NativeRowIconResetError: Error, CustomStringConvertible {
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
        throw NativeRowIconResetError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw NativeRowIconResetError.violation(message)
    }
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let apps = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        brandIcon.contains(".symbolRenderingMode(.monochrome)") &&
            !brandIcon.contains("private var iconLineWidth") &&
            !brandIcon.contains("private struct ReFocusBlockedListGlyph") &&
            !brandIcon.contains("private struct ReFocusDevicePairGlyph") &&
            brandIcon.contains("Image(systemName: \"globe\")") &&
            brandIcon.contains("return \"globe\"") &&
            !brandIcon.contains("return \"macbook.and.iphone\"") &&
            brandIcon.contains("return \"square.grid.2x2\"") &&
            brandIcon.contains("return \"shield\""),
        "Brand/link/target/preset marks should render as one quiet familiar system-symbol family in first-scan UI without custom mini-list art."
    )

    try require(
        settings.contains("private var connectedDevicesCurrentDeviceIcon: String") &&
            settings.contains("private var connectedDevicesOtherDeviceIcon: String") &&
            settings.contains("private func connectedDeviceRowMark(icon: String, color: Color) -> some View") &&
            settings.contains("connectedDeviceRowMark(\n                icon: connectedDevicesCurrentDeviceIcon") &&
            settings.contains("connectedDeviceRowMark(\n                icon: connectedDevicesOtherDeviceIcon") &&
            settings.contains("ReFocusTargetMark(kind: .websites, size: 30") &&
            !settings.contains("ReFocusLinkMark(size: 30, tone: .idle, kind: .devices)") &&
            !settings.contains("ReFocusLinkMark(size: 30, tone: connectedDevicesHasRecentExpectedOtherDevice ? .idle : .warning, kind: .devices)"),
        "Connected-device status rows must use normalized phone/Mac/blocked-list marks instead of repeating the combined Mac+iPhone glyph."
    )

    try require(
        apps.contains("private var appsInlineAction: some View") &&
            apps.contains("Text(appsInlineActionTitle)") &&
            !apps.contains("private var appsScopeStrip: some View") &&
            !apps.contains("private func appScopePill") &&
            !apps.contains("private var appsIconPreviewCard: some View") &&
            !apps.contains("value: \"iPhone\"") &&
            !apps.contains("value: \"Mac and iPhone\"") &&
            !apps.contains("Image(systemName: appsInlineActionIcon)") &&
            !apps.contains("private var appsInlineActionIcon: String"),
        "The Apps primary action should be text-first and the empty page should avoid the old explanatory scope strip or one-off action art."
    )

    let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
    try require(
        macApps.contains("Apps are picked on Mac. Sites can appear on Mac and iPhone.") &&
            !macApps.contains("private var macAppsScopeStrip: some View") &&
            !macApps.contains("private func macAppScopePill") &&
            !macApps.contains("value: \"Mac and iPhone\""),
        "The macOS Apps first viewport should explain local apps and shared sites once in the header, not with duplicate scope pills."
    )

    let requiredScreenshots = [
        "scratch/qa/soft-icon-treatment-20260617/ios-apps.png",
        "scratch/qa/soft-icon-treatment-20260617/ios-websites.png",
        "scratch/qa/soft-icon-treatment-20260617/ios-paywall-unpaid.png",
        "scratch/qa/soft-icon-treatment-20260617/ios-connected-devices.png",
        "scratch/qa/soft-icon-treatment-20260617/mac-websites.png",
        "scratch/qa/soft-icon-treatment-20260617/mac-settings-connected-devices.png"
    ]

    for path in requiredScreenshots {
        try require(FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path), "Missing screenshot evidence: \(path)")
        try require(
            designQA.contains(path) || developmentStatus.contains(path) || physicalQA.contains(path),
            "Screenshot evidence must be ledgered: \(path)"
        )
    }

    try require(
        mobbinReferences.contains("Native Row Icon Reset") &&
            mobbinReferences.contains("Soft Icon Treatment") &&
            mobbinReferences.contains("Current design reference rule: new wording and design-language passes use Opal and Calm only.") &&
            mobbinReferences.contains("https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7") &&
            mobbinReferences.contains("https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3") &&
            mobbinReferences.contains("https://mobbin.com/screens/ca465b6b-e0cc-4628-ac87-4dd67aa4b4be"),
        "Mobbin references must record the Opal/Calm row-icon pass."
    )

    try require(
        designQA.contains("Native Row Icon Reset") &&
            designQA.contains("Soft Icon Treatment") &&
            developmentStatus.contains("Native Row Icon Reset") &&
            developmentStatus.contains("Soft Icon Treatment") &&
            physicalQA.contains("Native Row Icon Reset") &&
            physicalQA.contains("Soft Icon Treatment") &&
            developmentStatus.contains("VerifyNativeRowIconResetContract.swift"),
        "Ledgers must record the native row icon reset and verification boundary."
    )

    print("Native row icon reset verified: rows use the coherent app/website/device/protection mark family, device rows stay literal, Apps actions are text-first, and Mobbin/screenshot evidence is ledgered.")
} catch {
    let message = "Native row icon reset verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
