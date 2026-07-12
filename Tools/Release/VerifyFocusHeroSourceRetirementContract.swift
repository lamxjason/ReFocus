import Foundation

enum FocusHeroSourceRetirementError: Error, CustomStringConvertible {
    case missingFile(String)
    case unexpectedFile(String)
    case contractFailed(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .unexpectedFile(let path):
            return "Deprecated FocusHero source still exists: \(path)"
        case .contractFailed(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw FocusHeroSourceRetirementError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireMissing(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard !FileManager.default.fileExists(atPath: url.path) else {
        throw FocusHeroSourceRetirementError.unexpectedFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusHeroSourceRetirementError.contractFailed(message)
    }
}

let retiredFiles = [
    "ReFocus/Core/Managers/FocusHeroManager.swift",
    "ReFocus/Core/Models/FocusHero.swift",
    "ReFocus/Core/Models/Equipment.swift",
    "ReFocus/Core/Models/EquipmentCatalog.swift",
    "ReFocus/Features/Hero/EvolutionCelebrationView.swift",
    "ReFocus/Features/Hero/HeroCardView.swift",
    "ReFocus/Features/Hero/HeroCreationView.swift",
    "ReFocus/Features/Hero/HeroCustomizationView.swift",
    "ReFocus/Features/Hero/HeroDisplayView.swift",
    "ReFocus/Features/Hero/HeroSpriteAssets.swift",
    "ReFocus/Features/Hero/PixelArtRenderer.swift",
    "ReFocus/Features/Hero/StylizedHeroView.swift",
    "ReFocus/Core/Managers/DeepWorkCompanionManager.swift",
]

for path in retiredFiles {
    try requireMissing(path)
}

let package = try source("Package.swift")
let contentView = try source("ReFocus/App/ContentView.swift")
let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
let stats = try source("ReFocus/Core/Managers/StatsManager.swift")
let localPreferences = try source("ReFocus/Core/Managers/LocalPreferencesManager.swift")
let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

for token in ["Equipment.swift", "EquipmentCatalog.swift", "FocusHero.swift"] {
    try require(!package.contains(token), "Package.swift must not exclude deleted FocusHero test-surface files: \(token)")
}

for (name, body) in [
    ("ContentView.swift", contentView),
    ("SettingsView.swift", settings),
    ("StatsManager.swift", stats),
    ("LocalPreferencesManager.swift", localPreferences),
] {
    let hits = [
        "FocusHeroManager",
        "DeepWorkCompanionManager",
        "FocusHero(",
        "HeroCreationView",
        "HeroCustomizationView",
        "HeroDisplayView",
        "HeroCardView",
        "StylizedHeroView",
        "EvolutionCelebrationView",
        "EquipmentCatalog",
    ].filter { body.contains($0) }

    try require(
        hits.isEmpty,
        "\(name) must not reference retired FocusHero/RPG symbols: \(hits.joined(separator: ", "))"
    )
}

try require(
    productPrinciples.contains("FocusHero source retired") &&
        productPrinciples.contains("avatar, equipment, class, evolution, and RPG source files are removed") &&
        productPrinciples.contains("Companion lifecycle source is removed"),
    "PRODUCT_PRINCIPLES.md must record FocusHero source retirement."
)

try require(
    developmentStatus.contains("FocusHero Source Retirement") &&
        developmentStatus.contains("VerifyFocusHeroSourceRetirementContract.swift"),
    "DEVELOPMENT_STATUS.md must record the FocusHero source retirement pass."
)

try require(
    designQA.contains("FocusHero Source Retirement") &&
        designQA.contains("Opal") &&
        designQA.contains("TIDE"),
    "DESIGN_QA.md must record the Mobbin-backed FocusHero source-retirement decision."
)

try require(
    mobbinReferences.contains("FocusHero Source Retirement") &&
        mobbinReferences.contains("https://mobbin.com/screens/f8d327d0-dba6-4a81-ac52-f9443ae1015b") &&
        mobbinReferences.contains("https://mobbin.com/screens/dfe864b5-f474-4b87-8e34-8ad576677191"),
    "MOBBIN_REFERENCES.md must cite fresh calm utility references for FocusHero source retirement."
)

print("FocusHero source retirement verified: avatar/equipment/evolution source is removed while calm focus/proof surfaces remain.")
