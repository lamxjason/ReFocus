import Foundation
import ImageIO

enum BorderlessAppIconContractError: Error, CustomStringConvertible {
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
        throw BorderlessAppIconContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path) else {
        throw BorderlessAppIconContractError.missingFile(path)
    }
}

func imageHasAlpha(_ path: String) throws -> Bool {
    let url = root.appendingPathComponent(path)
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
        throw BorderlessAppIconContractError.missingContract("Could not inspect image alpha: \(path)")
    }

    switch image.alphaInfo {
    case .premultipliedLast, .premultipliedFirst, .last, .first, .alphaOnly:
        return true
    case .none, .noneSkipLast, .noneSkipFirst:
        return false
    @unknown default:
        return false
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BorderlessAppIconContractError.missingContract(message)
    }
}

func section(_ text: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = text.range(of: startToken)?.lowerBound else {
        throw BorderlessAppIconContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = text.range(of: endToken, range: start..<text.endIndex)?.lowerBound else {
        throw BorderlessAppIconContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }
    return String(text[start..<end])
}

do {
    let factory = try source("Tools/IconFactory/GenerateReFocusAppIcon.swift")
    let appIconContents = try source("ReFocus/Assets.xcassets/AppIcon.appiconset/Contents.json")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let springboardScreenshot = "scratch/qa/borderless-app-icon-20260622/iphone17-springboard.png"
    let currentSpringboardScreenshot = "scratch/qa/app-icon-clean-current-20260623/iphone17-springboard-current-icon.png"
    let macIconExtraction = "scratch/qa/borderless-app-icon-20260622/macos-app-icon.png"
    let macIcon1024 = "ReFocus/Assets.xcassets/AppIcon.appiconset/refocus-app-icon-mac-1024.png"
    let macIcon512 = "ReFocus/Assets.xcassets/AppIcon.appiconset/refocus-app-icon-mac-512.png"
    let iosIcon1024 = "ReFocus/Assets.xcassets/AppIcon.appiconset/refocus-app-icon-focus-window.png"

    let selectedIcon = try section(factory, from: "private func drawFocusWindow", to: "private func drawDarkFocusWindow")
    let darkIcon = try section(factory, from: "private func drawDarkFocusWindow", to: "private func drawTintedFocusWindow")
    let tintedIcon = try section(factory, from: "private func drawTintedFocusWindow", to: "private func drawSyncChannel")
    let macDockIcon = try section(factory, from: "private func drawFloatingMacDockIcon", to: "private func drawFocusWindow")
    let oldOuterFrame = "let outer = CGRect(x: 264, y: 198, width: 496, height: 628)"

    try require(
        factory.contains("private func drawFocusCutMark(") &&
            factory.contains("private func drawFocusDot(") &&
            !factory.contains("private func drawFocusDisc(") &&
            factory.contains("let slashRect = CGRect(x: 388, y: 430, width: 486, height: 150)") &&
            factory.contains("context.fillEllipse(in: rect)") &&
            factory.contains("context.setFillColor(alpha(accent, muted ? 0.82 : 0.98))") &&
            selectedIcon.contains("drawFocusCutMark(context, accent: Palette.proofStone)") &&
            darkIcon.contains("drawFocusCutMark(context, accent: color(\"#D6CFC2\"), muted: true)") &&
            tintedIcon.contains("drawFocusCutMark(context, accent: color(\"#FFFFFF\"), muted: true)"),
        "App icon generator must use one flat focus-cut mark directly on the icon field for default, dark, and tinted icons."
    )

    try require(
        !selectedIcon.contains(oldOuterFrame) &&
            !darkIcon.contains(oldOuterFrame) &&
            !tintedIcon.contains(oldOuterFrame) &&
            !factory.contains("radialGradient(\n        context,\n        colors: [color(\"#F2F2F0\"") &&
            !selectedIcon.contains("drawCenteredWebsiteListIcon") &&
            !darkIcon.contains("drawCenteredWebsiteListIcon") &&
            !tintedIcon.contains("drawCenteredWebsiteListIcon") &&
            !selectedIcon.contains("drawDistractionFragments") &&
            !darkIcon.contains("drawDistractionFragments") &&
            !tintedIcon.contains("drawDistractionFragments") &&
            !tintedIcon.contains("for index in 0..<6") &&
            !selectedIcon.contains("colors: [Palette.ivory, Palette.mist, Palette.ivory]") &&
            !darkIcon.contains("colors: [color(\"#FFFFFF\", alpha: 0.86), color(\"#D6CFC2\", alpha: 0.88), color(\"#FFFFFF\", alpha: 0.82)]") &&
            !tintedIcon.contains("colors: [color(\"#FFFFFF\"), color(\"#E8E8E8\"), color(\"#FFFFFF\")]"),
        "Selected app icon variants must not restore the old heavy ivory border/window or decorative distraction fragments around the mark."
    )

    try require(
            factory.contains("private func renderTransparent(") &&
            factory.contains("private func resizeTransparent(") &&
            factory.contains("let selectedMac = renderTransparent(drawFloatingMacDockIcon)") &&
            factory.contains("for size in [16, 32, 64, 128, 256, 512, 1024]") &&
            macDockIcon.contains("drawFocusCutMark(context, accent: Palette.proofStone)") &&
            !macDockIcon.contains("drawBaseField(context)") &&
            !macDockIcon.contains("context.addPath(roundedRectPath(CGRect(x: 0") &&
            !macDockIcon.contains("drawDistractionFragments(context"),
        "macOS launcher icons must use the transparent floating object icon path, not the opaque iOS square field."
    )

    try require(
        appIconContents.contains("\"filename\" : \"refocus-app-icon-mac-1024.png\"") &&
            !appIconContents.contains("\"filename\" : \"refocus-app-icon-focus-window.png\",\n      \"idiom\" : \"mac\",\n      \"scale\" : \"2x\",\n      \"size\" : \"512x512\""),
        "macOS 512@2x app-icon slot must point at the transparent Mac-specific 1024 asset, not the opaque iOS asset."
    )

    for path in [
        iosIcon1024,
        "ReFocus/Assets.xcassets/AppIcon.appiconset/refocus-app-icon-focus-window-dark.png",
        "ReFocus/Assets.xcassets/AppIcon.appiconset/refocus-app-icon-focus-window-tinted.png",
        macIcon1024,
        macIcon512,
        springboardScreenshot,
        currentSpringboardScreenshot,
        macIconExtraction
    ] {
        try requireFile(path)
    }

    let mac1024HasAlpha = try imageHasAlpha(macIcon1024)
    let mac512HasAlpha = try imageHasAlpha(macIcon512)
    let ios1024HasAlpha = try imageHasAlpha(iosIcon1024)

    try require(
        mac1024HasAlpha && mac512HasAlpha,
        "macOS app icon assets must preserve alpha so the Dock icon is not trapped in a square border."
    )

    try require(
        !ios1024HasAlpha,
        "iOS app icon must stay opaque while macOS uses separate transparent assets."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Borderless App Icon Cleanup") &&
                ledger.contains("Transparent Mac Launcher Icon") &&
                ledger.contains("VerifyBorderlessAppIconContract.swift") &&
                ledger.contains("refocus-app-icon-mac-1024.png") &&
                ledger.contains(springboardScreenshot) &&
                ledger.contains(currentSpringboardScreenshot) &&
                ledger.contains(macIconExtraction) &&
                ledger.contains("App Icon Clean Current Build") &&
                ledger.contains("https://mobbin.com/screens/cf02d110-81af-407b-8b73-8e121e5e3cdd") &&
                ledger.contains("https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf") &&
                ledger.contains("https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf"),
            "Design, development, Mobbin, and physical QA ledgers must record the borderless app icon cleanup with fresh Opal references."
        )
    }

    try require(
        physicalQA.contains("does **not** prove App Store icon rendering") &&
            physicalQA.contains("physical iPhone SpringBoard") &&
            physicalQA.contains("macOS Dock"),
        "Physical QA must keep icon asset proof separate from real SpringBoard/Dock proof."
    )

    print("Borderless app icon verified: generated app icons no longer draw the heavy outer frame, ledgers cite Mobbin, and physical proof remains gated.")
} catch {
    let message = "Borderless app icon verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
