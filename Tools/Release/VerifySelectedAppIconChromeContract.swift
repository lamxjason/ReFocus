import Foundation

enum SelectedAppIconChromeContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/starter-list-real-site-icons-20260623/iphone17-websites-starter-single-site-icons-final.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SelectedAppIconChromeContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SelectedAppIconChromeContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SelectedAppIconChromeContractError.missingFile(path)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SelectedAppIconChromeContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw SelectedAppIconChromeContractError.violation("Missing section end: \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

do {
    let removalRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let websiteFavicon = try source("ReFocus/DesignSystem/Components/WebsiteFavicon.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let screenTimeIdentityIcon = try section(
        removalRail,
        from: "private struct ScreenTimeTokenIdentityIcon",
        to: "#endif"
    )
    let tokenIcon = try section(
        brandIcon,
        from: "private func tokenIcon",
        to: "#endif"
    )
    let macAppIcon = try section(
        websiteFavicon,
        from: "struct MacAppIcon: View",
        to: "struct MacAppIconStack: View"
    )

    try requireFile(screenshotPath)

    try require(
        removalRail.contains("ScreenTimeTokenIdentityIcon {") &&
            removalRail.contains("Label(token)") &&
            removalRail.contains(".labelStyle(.iconOnly)") &&
            screenTimeIdentityIcon.contains("FamilyControls labels already draw real app/category/site artwork.") &&
            screenTimeIdentityIcon.contains(".frame(width: size, height: size)") &&
            !screenTimeIdentityIcon.contains(".scaleEffect(") &&
            !screenTimeIdentityIcon.contains(".clipShape(RoundedRectangle(") &&
            !screenTimeIdentityIcon.contains(".background") &&
            !screenTimeIdentityIcon.contains(".overlay") &&
            !screenTimeIdentityIcon.contains(".strokeBorder"),
        "Selected Screen Time rows must render token artwork natively: no forced scale, clipping shell, background, overlay, or border around the app icon."
    )

    try require(
        tokenIcon.contains("Apple's Screen Time token label already supplies the native icon shape.") &&
            tokenIcon.contains(".frame(width: size, height: size)") &&
            !tokenIcon.contains(".scaleEffect(") &&
            !tokenIcon.contains(".clipShape(RoundedRectangle(") &&
            !tokenIcon.contains(".background") &&
            !tokenIcon.contains(".overlay") &&
            !tokenIcon.contains(".strokeBorder"),
        "Compact Screen Time previews must use native token artwork directly and must not add a decorative frame."
    )

    try require(
        macAppIcon.contains("Image(nsImage: resolvedIcon)") &&
            macAppIcon.contains(".aspectRatio(contentMode: .fit)") &&
            !macAppIcon.contains(".strokeBorder") &&
            !macAppIcon.contains("RoundedRectangle"),
        "Mac app icons must use the resolved app artwork directly, without a custom bordered tile."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Selected App Icon Chrome") &&
                ledger.contains("VerifySelectedAppIconChromeContract.swift") &&
                ledger.contains(screenshotPath) &&
                ledger.contains("https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9") &&
                ledger.contains("https://mobbin.com/screens/3e3564cf-5b90-4472-b79f-1744f7185f42"),
            "All ledgers must record the selected-app icon chrome pass with screenshot evidence and Opal references."
        )
    }

    print("Selected app icon chrome verified: app/site identity artwork renders bare, while selected state stays in row controls instead of icon borders.")
} catch {
    let message = "Selected app icon chrome verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
