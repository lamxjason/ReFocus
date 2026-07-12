import Foundation

enum CalmSystemIconographyContractError: Error, CustomStringConvertible {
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
        throw CalmSystemIconographyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    guard text.contains(token) else {
        throw CalmSystemIconographyContractError.missingContract(message)
    }
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    guard !text.contains(token) else {
        throw CalmSystemIconographyContractError.missingContract(message)
    }
}

do {
    let iconography = try source("ReFocus/DesignSystem/ReFocusIconography.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    for customGlyph in [
        "ReFocusFocusGlyph(",
        "ReFocusDeviceBridgeGlyph(",
        "ReFocusWebsiteGlyph(",
        "ReFocusShieldGlyph(",
        "ReFocusProofGlyph(",
        "ReFocusAppWindowGlyph(",
        "private struct ReFocusFocusGlyph",
        "private struct ReFocusDeviceBridgeGlyph",
        "private struct ReFocusWebsiteGlyph",
        "private struct ReFocusShieldGlyph",
        "private struct ReFocusProofGlyph",
        "private struct ReFocusAppWindowGlyph"
    ] {
        try requireNotContains(
            brandIcon,
            customGlyph,
            "Brand icon surfaces must use familiar SF Symbols instead of awkward hand-drawn glyphs: \(customGlyph)"
        )
    }

    try requireContains(
        brandIcon,
        "Image(systemName: symbolName)",
        "Brand icon surfaces must render the centralized SF Symbol name."
    )
    try requireContains(
        brandIcon,
        ".symbolRenderingMode(.monochrome)",
        "Brand icon surfaces must stay monochrome so the ReFocus palette, not random icon color, carries the brand."
    )

    for token in [
        "static let stats = \"chart.bar\"",
        "static let websitePolicy = \"globe\"",
        "static let policy = \"globe\"",
        "static let diagnostics = \"gearshape\"",
        "static let networkSetup = \"shield\"",
        "static let networkFilter = \"shield.fill\"",
        "static let localApps = \"square.grid.2x2\""
    ] {
        try requireContains(
            iconography,
            token,
            "Iconography must use simple, familiar system symbols for core ReFocus states: \(token)"
        )
    }

    for staleMetaphor in [
        "static let stats = \"clock\"",
        "static let diagnostics = \"wrench\"",
        "static let networkSetup = \"lock.open\"",
        "static let networkFilter = \"lock\"",
        "static let policy = \"list.bullet.rectangle\"",
        "static let websitePolicy = \"list.bullet.rectangle\"",
        "static let localApps = \"app\""
    ] {
        try requireNotContains(
            iconography,
            staleMetaphor,
            "Iconography must not keep awkward or overly technical metaphors: \(staleMetaphor)"
        )
    }

    for ledger in [designQA, developmentStatus, mobbinReferences] {
        try requireContains(
            ledger,
            "Calm System Iconography",
            "Design, development, and Mobbin ledgers must record the Calm System Iconography pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918",
        "Mobbin references must cite the Opal setup icon/reference pass."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin references must cite the WhatsApp linked-device icon/reference pass."
    )

    print("Calm system iconography verified: ReFocus uses familiar monochrome SF Symbols for core states and records the Mobbin-backed design decision.")
} catch {
    let message = "Calm system iconography verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
