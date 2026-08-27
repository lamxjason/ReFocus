import Foundation

enum PremiumVisualBrandConsistencyError: Error, CustomStringConvertible {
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
        throw PremiumVisualBrandConsistencyError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func optionalSource(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        return ""
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumVisualBrandConsistencyError.missingContract(message)
    }
}

func requireMissing(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

func appSwiftSources() throws -> String {
    let appRoot = root.appendingPathComponent("ReFocus")
    var combined = ""
    guard let enumerator = FileManager.default.enumerator(at: appRoot, includingPropertiesForKeys: nil) else {
        return combined
    }
    for case let fileURL as URL in enumerator {
        guard fileURL.pathExtension == "swift" else { continue }
        if fileURL.lastPathComponent.hasPrefix("._") { continue }
        combined += (try String(contentsOf: fileURL, encoding: .utf8)) + "\n"
    }
    return combined
}

do {
    let premiumVisuals = try optionalSource("ReFocus/DesignSystem/PremiumVisuals.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let design = try optionalSource("DESIGN.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let appSwift = try appSwiftSources()

    try require(
        !FileManager.default.fileExists(
            atPath: root.appendingPathComponent("ReFocus/DesignSystem/PremiumVisuals.swift").path
        ),
        "Leftover unused PremiumVisuals.swift stays deleted."
    )
    try requireMissing(premiumVisuals, "enum PremiumPalette", "Leftover unused PremiumPalette stays deleted.")
    try requireMissing(premiumVisuals, "struct PremiumButtonStyle", "Leftover unused PremiumButtonStyle stays deleted.")
    try requireMissing(premiumVisuals, "struct FocusOrb", "Leftover unused FocusOrb hero theater stays deleted.")
    try requireMissing(appSwift, "enum PremiumPalette", "App Swift must not keep leftover PremiumPalette.")
    try requireMissing(appSwift, "struct PremiumButtonStyle", "App Swift must not keep leftover PremiumButtonStyle.")
    try requireMissing(appSwift, "PremiumPalette.", "App Swift must not call leftover PremiumPalette.")
    try requireMissing(appSwift, "buttonStyle(PremiumButtonStyle", "App Swift must not call leftover PremiumButtonStyle.")
    try requireMissing(appSwift, "struct AccentCard", "Leftover unused AccentCard stays deleted.")
    try requireMissing(appSwift, "struct AccentButton", "Leftover unused AccentButton stays deleted.")
    try requireMissing(appSwift, "struct PressableScaleButtonStyle", "Leftover unused PressableScaleButtonStyle stays deleted.")
    try requireMissing(appSwift, "enum ModeAccent", "Leftover unused ModeAccent stays deleted.")
    try requireMissing(appSwift, "struct FeatureRow", "Leftover unused FeatureRow stays deleted.")
    try requireMissing(appSwift, "struct PaywallSyncValueStrip", "Leftover unused PaywallSyncValueStrip stays deleted.")
    try requireMissing(appSwift, "enum RichGradients", "Leftover unused RichGradients stays deleted.")
    try requireMissing(appSwift, "struct ReFocusSharedListGlyph", "Leftover unused ReFocusSharedListGlyph stays deleted.")
    try requireMissing(appSwift, "struct ActiveBlockingReasonsView", "Leftover unused ActiveBlockingReasonsView stays deleted.")
    try requireMissing(appSwift, "struct CircularProgress", "Leftover unused CircularProgress stays deleted.")
    try requireMissing(appSwift, "struct FocusDurationChip", "Leftover unused FocusDurationChip stays deleted.")
    try requireMissing(appSwift, "struct LiquidGlassCard", "Leftover unused LiquidGlassCard stays deleted.")
    try requireMissing(appSwift, "struct PillButtonStyle", "Leftover unused PillButtonStyle stays deleted.")
    try requireMissing(appSwift, "struct StreakFreezeIndicator", "Leftover unused StreakFreezeIndicator stays deleted.")
    try requireMissing(appSwift, "struct StreakWarningBanner", "Leftover unused StreakWarningBanner stays deleted.")
    try requireMissing(appSwift, "func settingsCard()", "Leftover unused settingsCard stays deleted.")
    try requireMissing(appSwift, "enum Effects", "Leftover unused DesignSystem.Effects stays deleted.")

    try require(
        !paywall.contains("buttonStyle(PremiumButtonStyle") &&
            !paywall.contains("PremiumPalette") &&
            paywall.contains("struct PremiumPaywallView"),
        "Live Premium must not call leftover PremiumButtonStyle / PremiumPalette."
    )
    if paywall.contains("struct PremiumPrimaryCTAButtonStyle") {
        try require(
            paywall.contains("PremiumPrimaryCTAButtonStyle(fill: premiumPrimaryActionFill)"),
            "When the live Premium CTA exists, keep it. Do not restyle live Premium."
        )
    }

    if !design.isEmpty {
        try require(
            design.contains("Leftover unused `PremiumButtonStyle`") &&
                design.contains("`PremiumPalette` stay deleted") &&
                design.contains("Leftover unused `AccentCard`") &&
                design.contains("Leftover unused `ActiveBlockingReasonsView`") &&
                design.contains("Leftover unused `liquidGlassCard`") &&
                design.contains("Leftover unused `FeatureRow`") &&
                design.contains("Leftover unused `PaywallSyncValueStrip`") &&
                design.contains("Leftover unused `RichGradients`") &&
                design.contains("Leftover unused `ReFocusSharedListGlyph`") &&
                design.contains("Leftover unused `settingsCard`"),
            "DESIGN.md must lock leftover unused Premium visual, Focus, glass, FeatureRow, PaywallSyncValueStrip, RichGradients, ReFocusSharedListGlyph, and settings leftovers stay deleted."
        )
    }

    for token in ["FF7058", "FFB4A6", "7CA7FF", "6EA8FF", "3B3C46", "1a1a2e", "0f0f1a", "D7DAE0", "action coral"] {
        try requireMissing(
            premiumVisuals,
            token,
            "Premium leftovers must not reintroduce old coral/aurora/dark-blue palette token \(token)."
        )
        try requireMissing(
            paywall,
            token,
            "Live Premium must not be restyled with old coral/aurora/dark-blue palette token \(token)."
        )
    }

    try require(
        developmentStatus.contains("Premium Visual Brand Consistency") &&
            developmentStatus.contains("Black-White Simplicity Reset") &&
            developmentStatus.contains("VerifyPremiumVisualBrandConsistencyContract.swift") &&
            designQA.contains("Premium Visual Brand Consistency") &&
            designQA.contains("Black-White Simplicity Reset") &&
            designQA.contains("VerifyPremiumVisualBrandConsistencyContract.swift") &&
            mobbinReferences.contains("Premium Visual Brand Consistency") &&
            mobbinReferences.contains("Black-White Simplicity Reset") &&
            mobbinReferences.contains("https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518") &&
            mobbinReferences.contains("https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a") &&
            mobbinReferences.contains("https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d"),
        "Ledgers must record the fresh Opal Mobbin references and premium visual consistency guard."
    )

    print("Premium visual brand consistency verified: leftover unused PremiumButtonStyle / PremiumPalette stay deleted. Live Premium is not restyled.")
} catch {
    let message = "Premium visual brand consistency verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
