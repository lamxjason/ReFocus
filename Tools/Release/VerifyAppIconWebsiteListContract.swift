import Foundation

enum AppIconWebsiteListContractError: Error, CustomStringConvertible {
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
        throw AppIconWebsiteListContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw AppIconWebsiteListContractError.missingContract(message)
    }
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken)?.lowerBound else {
        throw AppIconWebsiteListContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start..<text.endIndex)?.lowerBound else {
        throw AppIconWebsiteListContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[start..<end])
}

do {
    let factory = try source("Tools/IconFactory/GenerateReFocusAppIcon.swift")
    let manifest = try source("ReFocus/Assets.xcassets/AppIcon.appiconset/Contents.json")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let selectedIcon = try section(factory, from: "private func drawFocusWindow", to: "private func drawDarkFocusWindow")
    let darkIcon = try section(factory, from: "private func drawDarkFocusWindow", to: "private func drawTintedFocusWindow")
    let tintedIcon = try section(factory, from: "private func drawTintedFocusWindow", to: "private func drawSyncChannel")

    try require(
        factory.contains("private func drawFocusCutMark(") &&
            factory.contains("private func drawFocusDot(") &&
            !factory.contains("private func drawFocusDisc(") &&
            selectedIcon.contains("drawFocusCutMark(context, accent: Palette.proofStone)") &&
            darkIcon.contains("drawFocusCutMark(context, accent: color(\"#D6CFC2\"), muted: true)") &&
            tintedIcon.contains("drawFocusCutMark(context, accent: color(\"#FFFFFF\"), muted: true)"),
        "App icon generator must render the selected default/dark/tinted icons from the flat focus-cut mark."
    )

    try require(
        !selectedIcon.contains("drawCenteredWebsiteListIcon") &&
            !darkIcon.contains("drawCenteredWebsiteListIcon") &&
            !tintedIcon.contains("drawCenteredWebsiteListIcon") &&
            factory.contains("let upper = CGPoint(x: 318, y: 628)") &&
            factory.contains("let slashRect = CGRect(x: 388, y: 430, width: 486, height: 150)") &&
            factory.contains("context.fillEllipse(in: rect)") &&
            factory.contains("context.setFillColor(alpha(accent, muted ? 0.82 : 0.98))") &&
            !selectedIcon.contains("drawDistractionFragments") &&
            !darkIcon.contains("drawDistractionFragments") &&
            !tintedIcon.contains("drawDistractionFragments") &&
            !tintedIcon.contains("for index in 0..<6") &&
            !selectedIcon.contains("let outer = CGRect(x: 264, y: 198, width: 496, height: 628)") &&
            !darkIcon.contains("let outer = CGRect(x: 264, y: 198, width: 496, height: 628)") &&
            !tintedIcon.contains("let outer = CGRect(x: 264, y: 198, width: 496, height: 628)"),
        "Selected app icon must stay as one flat colon-plus-cut mark, without the old framed list mark, internal disc badge, heavy frame, small-icon rim, or decorative distraction fragments."
    )

    try require(
        manifest.contains("refocus-app-icon-focus-window.png") &&
            manifest.contains("refocus-app-icon-focus-window-dark.png") &&
            manifest.contains("refocus-app-icon-focus-window-tinted.png") &&
            manifest.contains("refocus-app-icon-mac-16.png") &&
            manifest.contains("refocus-app-icon-mac-512.png"),
        "App icon manifest must keep the regenerated iOS and exact macOS assets wired."
    )

    try require(
        designQA.contains("Focus Cut Launcher Icon") &&
            designQA.contains("refocus-icon-contact-sheet.png") &&
            designQA.contains("VerifyAppIconWebsiteListContract.swift"),
        "DESIGN_QA.md must record the focus-cut launcher icon audit and contact-sheet proof."
    )

    try require(
        developmentStatus.contains("Focus Cut Launcher Icon") &&
            developmentStatus.contains("swift Tools/IconFactory/GenerateReFocusAppIcon.swift") &&
            developmentStatus.contains("swift Tools/Release/VerifyAppIconWebsiteListContract.swift"),
        "DEVELOPMENT_STATUS.md must record the regenerated focus-cut app icon and verifier."
    )

    try require(
        mobbinReferences.contains("Focus Cut Launcher Icon") &&
            mobbinReferences.contains("https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8") &&
            mobbinReferences.contains("https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f") &&
            mobbinReferences.contains("https://apps.apple.com/au/app/opal-screen-time-control/id1497465230"),
        "MOBBIN_REFERENCES.md must cite the Mobbin and Opal app-icon references used for the focus-cut launcher reset."
    )

    try require(
        physicalQA.contains("Focus Cut Launcher Icon") &&
            physicalQA.contains("This pass does not prove physical blocking, StoreKit purchase, or live Mac/iPhone sync."),
        "PHYSICAL_DEVICE_QA.md must keep icon proof separate from physical runtime proof."
    )

    print("App icon focus-cut mark verified: selected icon uses one bold borderless blocker mark, generated assets stay wired, and physical proof remains separate.")
} catch {
    let message = "App icon website-list verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
