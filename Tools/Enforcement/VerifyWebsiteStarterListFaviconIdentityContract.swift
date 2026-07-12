import Foundation

enum WebsiteStarterListFaviconIdentityContractError: Error, CustomStringConvertible {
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
        throw WebsiteStarterListFaviconIdentityContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw WebsiteStarterListFaviconIdentityContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw WebsiteStarterListFaviconIdentityContractError.violation("Missing section end after \(start): \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteStarterListFaviconIdentityContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

do {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for (name, file) in [("iOS Websites", iosWebsites), ("macOS Websites", macWebsites)] {
        let presetCard = try section(
            file,
            from: "private func presetPackCard(_ preset: WebsitePresetPack) -> some View",
            to: "private func websiteSetupProofChip"
        )
        let handoff = try section(
            file,
            from: "private var presetAppliedHandoffCard: some View",
            to: "private var manualWebsiteHandoffDetail"
        )

        try requireContains(presetCard, "ReFocusPresetPackMark(packID: preset.id, domains: preset.domains, size: 26)", "\(name) starter rows must preview the real preset domains.")
        try requireContains(presetCard, ".frame(width: 62", "\(name) starter-row category mark must keep a fixed compact width.")
        try require(!presetCard.contains("presetDomainIconStack"), "\(name) starter rows must not keep the old noisy favicon-stack helper.")
        try require(!presetCard.contains("Image(systemName: preset"), "\(name) starter rows must not use generic preset symbols.")

        try requireContains(handoff, "domains: recentlyAppliedPresetPack?.domains ?? []", "\(name) preset handoff must preview the saved preset domains.")
        try requireContains(handoff, ".frame(width: 64", "\(name) preset handoff must keep the real-site preview compact without clipping.")
        try require(!handoff.contains("presetDomainIconStack"), "\(name) preset handoff must not repeat saved-domain favicon clusters.")
    }

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Website Starter List Favicon Identity", "Ledgers must record the favicon identity pass.")
        try requireContains(ledger, "VerifyWebsiteStarterListFaviconIdentityContract.swift", "Ledgers must mention this verifier.")
        try requireContains(ledger, "https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9", "Ledgers must cite the inspected Opal selected blocker reference.")
        try requireContains(ledger, "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2", "Ledgers must cite the inspected WhatsApp row reference.")
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must preserve the runtime proof boundary.")
    try requireContains(physicalQA, "live Mac/iPhone sync", "Physical QA must keep live sync unclaimed.")

    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let presetMark = try section(brandIcon, from: "struct ReFocusPresetPackMark: View", to: "struct ReFocusTabMark: View")
    try requireContains(presetMark, "Image(systemName: symbolName)", "Preset pack mark must use one calm category symbol instead of repeating site logos.")
    try requireContains(presetMark, ".frame(width: size, height: size)", "Preset pack mark must keep a stable fixed-width icon slot.")
    try require(!presetMark.contains("WebsiteFaviconStack("), "Preset pack mark must not repeat app/site logos from the pack domains.")

    print("Website starter-list icon identity verified: starter rows and preset handoffs use capped real-site favicon previews, with physical proof still gated.")
} catch {
    let message = "Website starter-list favicon identity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
