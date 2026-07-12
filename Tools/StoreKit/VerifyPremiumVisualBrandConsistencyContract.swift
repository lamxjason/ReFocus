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

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumVisualBrandConsistencyError.missingContract(message)
    }
}

func requireMissing(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

do {
    let premiumVisuals = try source("ReFocus/DesignSystem/PremiumVisuals.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        premiumVisuals.contains("static let auroraStart = DesignSystem.Colors.accent") &&
            premiumVisuals.contains("static let auroraMid = DesignSystem.Colors.backgroundCardHover") &&
            premiumVisuals.contains("static let auroraEnd = DesignSystem.Colors.info") &&
            premiumVisuals.contains("static let glowPrimary = DesignSystem.Colors.accent.opacity(0.18)") &&
            premiumVisuals.contains("static let glowSecondary = DesignSystem.Colors.info.opacity(0.10)"),
        "PremiumPalette must inherit the global ink/white/signal proof tokens instead of defining a separate premium color system."
    )

    try require(
        premiumVisuals.contains("colors: [Color(hex: \"FFFFFF\"), Color(hex: \"82AFFF\")]") &&
            premiumVisuals.contains("PremiumPalette.auroraStart.opacity(0.12)") &&
            premiumVisuals.contains("PremiumPalette.auroraMid.opacity(0.08)") &&
            premiumVisuals.contains("PremiumPalette.auroraEnd.opacity(0.05)") &&
            premiumVisuals.contains("DesignSystem.Colors.backgroundCard") &&
            premiumVisuals.contains("DesignSystem.Colors.backgroundSubtle") &&
            premiumVisuals.contains(".foregroundStyle(Color.black.opacity(0.88))") &&
            premiumVisuals.contains(".shadow(color: PremiumPalette.auroraStart.opacity(0.16)"),
        "Premium visuals must use white decisions, quiet ink surfaces, restrained blue proof glow, and readable dark text on white buttons."
    )

    for token in ["FF7058", "FFB4A6", "7CA7FF", "6EA8FF", "3B3C46", "1a1a2e", "0f0f1a", "D7DAE0", "action coral"] {
        try requireMissing(
            premiumVisuals,
            token,
            "PremiumVisuals.swift must not reintroduce old coral/aurora/dark-blue palette token \(token)."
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

    print("Premium visual brand consistency verified: Premium visuals now inherit ink/white/signal ReFocus tokens and cannot drift back to coral/aurora defaults.")
} catch {
    let message = "Premium visual brand consistency verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
