import Foundation

enum BorderlessReFocusMarksContractError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/borderless-app-identity-20260623/mac-blocks-borderless-identity.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw BorderlessReFocusMarksContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path) else {
        throw BorderlessReFocusMarksContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw BorderlessReFocusMarksContractError.violation(message)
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
        throw BorderlessReFocusMarksContractError.missingSection(startToken)
    }

    guard let end = text.range(of: endToken, range: startRange.upperBound..<text.endIndex)?.lowerBound else {
        throw BorderlessReFocusMarksContractError.missingSection(endToken)
    }

    return String(text[startRange.lowerBound..<end])
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let selectedRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let brandMark = try section(
        brandIcon,
        from: "struct ReFocusBrandIcon: View",
        to: "struct ReFocusHeroObject: View"
    )
    let heroMark = try section(
        brandIcon,
        from: "struct ReFocusHeroObject: View",
        to: "struct ReFocusLinkMark: View"
    )
    let linkMark = try section(
        brandIcon,
        from: "struct ReFocusLinkMark: View",
        to: "struct ReFocusSharedListObject: View"
    )
    let presetMark = try section(
        brandIcon,
        from: "struct ReFocusPresetPackMark: View",
        to: "struct ReFocusTabMark: View"
    )
    let tokenRow = try section(
        selectedRail,
        from: "private func tokenRow<IconContent: View, TitleContent: View>",
        to: "}\n}\n#endif"
    )

    try requireContains(
        brandMark,
        "Image(systemName: symbolName)",
        "ReFocus brand marks must render the identity symbol directly."
    )
    try requireNotContains(
        brandMark,
        "shouldUseShell",
        "ReFocus brand marks must not keep size-based shell exceptions."
    )
    try requireNotContains(
        brandMark,
        "RoundedRectangle(",
        "ReFocus brand marks must not draw a rounded app-icon shell around the identity symbol."
    )
    try requireNotContains(
        brandMark,
        "shadow(",
        "ReFocus brand marks must not add fake depth that reads like an app-icon tile."
    )
    try requireNotContains(
        brandMark,
        "strokeBorder(DesignSystem.Colors.borderSubtle",
        "Large ReFocus brand marks must not draw a visible border around their icon shell."
    )
    try requireContains(
        heroMark,
        "Image(systemName: \"timer\")",
        "Focus hero identity must still use the simple timer mark."
    )
    try requireNotContains(
        heroMark,
        "RoundedRectangle(",
        "Focus hero identity must not draw a rounded shell around the timer mark."
    )
    try requireNotContains(
        heroMark,
        "strokeBorder",
        "Focus hero identity must not draw a border around the timer mark."
    )
    try requireNotContains(
        heroMark,
        "stageFill",
        "Focus hero identity must not keep a decorative filled stage behind the icon."
    )
    try requireNotContains(
        linkMark,
        "shouldUseShell",
        "Linked website/device marks must not keep size-based shell exceptions."
    )
    try requireNotContains(
        linkMark,
        "RoundedRectangle(",
        "Linked website/device marks must not draw a rounded shell around the identity mark."
    )
    try requireNotContains(
        linkMark,
        "strokeBorder(DesignSystem.Colors.borderSubtle",
        "Linked website/device marks must not draw a visible border around the mark shell."
    )
    try requireContains(
        linkMark,
        "case .websiteList:\n            Image(systemName: symbolName)",
        "Website-list marks must use the clean native website symbol instead of the old outlined mini-list mark."
    )
    try requireNotContains(
        linkMark,
        "case .websiteList:\n            ReFocusSharedListGlyph",
        "First-scan website-list marks must not restore the outlined custom mini-list glyph."
    )
    try requireNotContains(
        presetMark,
        "shouldUseShell",
        "Preset pack marks must not keep size-based shell exceptions."
    )
    try requireNotContains(
        presetMark,
        "RoundedRectangle(",
        "Preset pack marks must not draw a rounded shell around the fallback icon."
    )
    try requireNotContains(
        presetMark,
        "stroke(DesignSystem.Colors.borderSubtle",
        "Preset pack marks must not draw a visible border around the fallback icon shell."
    )
    try requireContains(
        tokenRow,
        ".frame(width: 36, height: 36)",
        "Selected Screen Time token icons must stay in a stable bare slot."
    )
    try requireNotContains(
        tokenRow,
        "strokeBorder",
        "Selected Screen Time token icons must not gain a custom border wrapper."
    )

    try requireFile(screenshotPath)

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Borderless App Identity Follow-Up",
            "Ledgers must record the stricter app-identity border cleanup."
        )
        try requireContains(
            ledger,
            "Borderless ReFocus Marks Follow-Up",
            "Ledgers must retain the original borderless ReFocus mark audit."
        )
        try requireContains(
            ledger,
            "VerifyBorderlessReFocusMarksContract.swift",
            "Ledgers must mention the borderless ReFocus mark verifier."
        )
        try requireContains(
            ledger,
            screenshotPath,
            "Ledgers must include fresh screenshot evidence for the borderless mark pass."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9",
            "Ledgers must cite the Opal selected app list reference."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7",
            "Ledgers must cite the Opal clean selected rows reference."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
            "Ledgers must cite the WhatsApp linked-device/list-row reference."
        )
    }

    try requireContains(
        physicalQA,
        "does **not** prove real selected Screen Time app icons",
        "Physical QA must keep selected-app icon rendering separate from source/simulator proof."
    )

    print("Borderless ReFocus marks verified: brand, hero, link, and selected target icons render without rounded shells or visible icon borders, and Mobbin/screenshot evidence is ledgered.")
} catch {
    let message = "Borderless ReFocus marks verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
