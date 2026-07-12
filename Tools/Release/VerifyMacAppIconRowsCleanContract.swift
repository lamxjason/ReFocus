import Foundation

enum MacAppIconRowsCleanContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/mac-app-icon-rows-clean-20260623/mac-apps-clean-row-after.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacAppIconRowsCleanContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacAppIconRowsCleanContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacAppIconRowsCleanContractError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw MacAppIconRowsCleanContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw MacAppIconRowsCleanContractError.violation("Missing section end after \(start): \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
    let favicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
    let iconFactory = try source("Tools/IconFactory/GenerateReFocusAppIcon.swift")
    let contents = try source("ReFocus/Assets.xcassets/AppIcon.appiconset/Contents.json")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    try requireFile(screenshotPath)

    let macAppRow = try section(
        macApps,
        from: "struct MacAppRowView: View",
        to: "// MARK: - App Picker Sheet"
    )
    let pickerRow = try section(
        macApps,
        from: "struct AppPickerRowView: View",
        to: "#Preview"
    )
    let appIcon = try section(
        favicon,
        from: "struct MacAppIcon: View",
        to: "struct MacAppIconStack: View"
    )
    let resolvedMacIconBranch = try section(
        appIcon,
        from: "if let resolvedIcon {",
        to: "} else {"
    )
    let pickerIconBranch = try section(
        pickerRow,
        from: "if let icon = app.icon {",
        to: "} else {"
    )
    let selectedIconRender = try section(
        iconFactory,
        from: "private func drawFocusWindow(_ context: CGContext)",
        to: "private func drawDarkFocusWindow"
    )
    let macDockIconRender = try section(
        iconFactory,
        from: "private func drawFloatingMacDockIcon(_ context: CGContext)",
        to: "private func drawFocusWindow"
    )

    try require(
        macAppRow.contains("MacAppIcon(") &&
            macAppRow.contains("Selected on Mac") &&
            macAppRow.contains("Added to Focus") &&
            !macAppRow.contains("Text(app.bundleId)"),
        "Saved Mac app rows must lead with real app artwork and human copy, not visible bundle IDs."
    )

    try require(
        pickerRow.contains("private var pickerRowDetail: String") &&
            pickerRow.contains("isBlocked ? \"Selected on Mac\" : \"Choose for Focus\"") &&
            pickerRow.contains("Text(pickerRowDetail)") &&
            !pickerRow.contains("Text(app.bundleId)") &&
            macApps.contains("app.bundleId.localizedCaseInsensitiveContains(searchText)") &&
            macApps.contains("TextField(\"Search apps\""),
        "Mac app picker rows must stay simple while bundle IDs remain searchable behind the scenes."
    )

    try require(
        resolvedMacIconBranch.contains("Image(nsImage: resolvedIcon)") &&
            pickerIconBranch.contains("Image(nsImage: icon)") &&
            [resolvedMacIconBranch, pickerIconBranch].allSatisfy { branch in
                !branch.contains("strokeBorder") &&
                    !branch.contains("clipShape") &&
                    !branch.contains("background(Color.white")
            },
        "Real Mac app icons must render as the native app artwork without an extra border, white tile, or clipping shell."
    )

    try require(
        selectedIconRender.contains("drawFocusCutMark(context, accent: Palette.proofStone)") &&
            !selectedIconRender.contains("strokePath") &&
            !selectedIconRender.contains("drawRing(") &&
            !selectedIconRender.contains("drawWebsiteList(") &&
            macDockIconRender.contains("drawFocusCutMark(context, accent: Palette.proofStone)") &&
            !macDockIconRender.contains("strokePath") &&
            !macDockIconRender.contains("drawRing("),
        "The generated ReFocus app icon must stay borderless; no selected icon renderer may draw an outer stroked frame."
    )

    try require(
        contents.contains("refocus-app-icon-focus-window.png") &&
            contents.contains("refocus-app-icon-mac-1024.png") &&
            !contents.contains("pngtree-hourglass-logo-icon-vector-png-image_7224513.png"),
        "The AppIcon catalog must point at the current clean ReFocus icon assets, not the old bordered stock icon."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
                ledger.contains("Mac App Icon Rows Clean") &&
                ledger.contains("VerifyMacAppIconRowsCleanContract.swift") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf") &&
                ledger.contains("https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce"),
            "Design/status/Mobbin/physical ledgers must record the clean app-icon row pass with Mobbin references."
        )
    }

    print("Mac app icon rows clean verified: real app icons stay borderless, bundle IDs stay out of visible rows, and the ReFocus app icon generator avoids framed artwork.")
} catch {
    let message = "Mac app icon rows clean verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
