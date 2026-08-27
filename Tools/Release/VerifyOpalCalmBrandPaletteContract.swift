import Foundation

enum OpalCalmBrandPaletteContractError: Error, CustomStringConvertible {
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
        throw OpalCalmBrandPaletteContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmBrandPaletteContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func swiftSourcesUnderReFocus() throws -> [(path: String, text: String)] {
    let refocusRoot = root.appendingPathComponent("ReFocus")
    guard let enumerator = FileManager.default.enumerator(at: refocusRoot, includingPropertiesForKeys: [.isRegularFileKey]) else {
        throw OpalCalmBrandPaletteContractError.missingFile("ReFocus")
    }

    var sources: [(path: String, text: String)] = []
    for case let url as URL in enumerator {
        guard url.pathExtension == "swift" else { continue }
        let values = try url.resourceValues(forKeys: [.isRegularFileKey])
        guard values.isRegularFile == true else { continue }
        let relativePath = url.path.replacingOccurrences(of: root.path + "/", with: "")
        sources.append((relativePath, try String(contentsOf: url, encoding: .utf8)))
    }
    return sources
}

do {
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let richGradients = try source("ReFocus/DesignSystem/RichGradients.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(designSystem, "static let background = Color(hex: \"0B0C0F\")", "Brand palette must keep the dark calm shell.")
    try requireContains(designSystem, "static let brand = Color(hex: \"F2F3F7\")", "Brand palette must keep light as the action color.")
    try requireContains(designSystem, "static let accent = Color(hex: \"F2F3F7\")", "Brand palette must keep one product action color.")
    try requireContains(designSystem, "static let sunSignal = Color(hex: \"8A909C\")", "Warning/caution must be quiet steel, not amber.")
    try requireContains(designSystem, "static let roseSignal = Color(hex: \"C47884\")", "Destructive color must be restrained rose, not bright UI candy.")
    try requireContains(designSystem, "static let caution = sunSignal", "Caution must use the quiet steel token.")
    try requireContains(designSystem, "static let warning = caution", "Warning alias must stay neutral.")
    try requireContains(designSystem, "static let destructive = negative", "Destructive alias must stay tied to the restrained error token.")

    let rejectedColorTokens = [
        "B7791F",
        "D84C5F",
        "6EA8FF",
        "C97B84",
        "D4A5A5",
        "D8A28A",
        "B98772",
        "8FB7D8"
    ]

    for token in rejectedColorTokens {
        try requireNotContains(designSystem, token, "DesignSystem must not reintroduce the rejected mixed-color brand palette.")
        try requireNotContains(richGradients, token, "RichGradients must not reintroduce legacy colorful compatibility gradients.")
    }

    for (path, text) in try swiftSourcesUnderReFocus() {
        for token in rejectedColorTokens {
            try requireNotContains(text, token, "\(path) must not use rejected palette color \(token).")
        }
    }

    try requireNotContains(richGradients, "enum RichGradients", "Leftover unused RichGradients stays deleted.")
    try requireNotContains(richGradients, "static let coral = LinearGradient", "Leftover unused RichGradients.coral stays deleted.")
    try requireNotContains(richGradients, "static let ocean = LinearGradient", "Leftover unused RichGradients.ocean stays deleted.")
    try requireNotContains(richGradients, "static let aurora = LinearGradient", "Leftover unused RichGradients.aurora stays deleted.")
    try requireNotContains(richGradients, "static let sunset = LinearGradient", "Leftover unused RichGradients.sunset stays deleted.")

    let ledgerNeedles = [
        "Opal Calm Brand Palette Reset",
        "only Opal and Calm wording/design language",
        "VerifyOpalCalmBrandPaletteContract.swift",
        "https://mobbin.com/screens/1d0d89ab-2742-4247-a8ec-f6c04cb20d8d",
        "https://mobbin.com/screens/ce07e249-834d-4da3-89b4-ebf79f31a183",
        "https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509"
    ]

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the Opal/Calm-only brand palette reset.")
        }
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep palette proof separate from real device blocking proof.")

    print("Opal/Calm brand palette verified: ink actions, paper surfaces, steel warning states, restrained destructive color. Leftover unused RichGradients stays deleted.")
} catch {
    let message = "Opal/Calm brand palette verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
