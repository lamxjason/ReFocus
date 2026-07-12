import Foundation

enum StarterListIconSimplicityContractError: Error, CustomStringConvertible {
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
let screenshot = "scratch/qa/starter-list-icon-simplicity-20260623/iphone17-websites-starter-list-icon-simplicity.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw StarterListIconSimplicityContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path) else {
        throw StarterListIconSimplicityContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw StarterListIconSimplicityContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw StarterListIconSimplicityContractError.violation("Missing section start: \(start)")
    }
    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw StarterListIconSimplicityContractError.violation("Missing section end after \(start): \(end)")
    }
    return String(rest[..<endRange.lowerBound])
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let presetMark = try section(
        brandIcon,
        from: "struct ReFocusPresetPackMark: View",
        to: "struct ReFocusTabMark: View"
    )

    try requireFile(screenshot)

    try require(
        presetMark.contains(".frame(width: size, height: size)") &&
            presetMark.contains("Image(systemName: symbolName)") &&
            presetMark.contains("return \"timer\"") &&
            presetMark.contains("return \"bubble.left\"") &&
            presetMark.contains("return \"play.rectangle\"") &&
            presetMark.contains("return \"newspaper\""),
        "Starter list icons must be one fixed-width category symbol."
    )
    try require(
        !presetMark.contains("Text(\"+\\(domains.count - 1)\")") &&
            !presetMark.contains("HStack(spacing: 7)") &&
            !presetMark.contains("WebsiteFaviconStack("),
        "Starter list marks must not add a second counter, mini stack, or repeated app/site logos."
    )

    for sourceText in [websiteList, macWebsites] {
        try require(
            sourceText.contains("Text(\"\\(preset.domains.count) sites\")") &&
                sourceText.contains("ReFocusPresetPackMark(packID: preset.id, domains: preset.domains, size: 26)"),
            "Starter rows must keep the site count in row text and the shared simple category mark."
        )
    }

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Starter List Icon Simplicity") &&
                ledger.contains("VerifyStarterListIconSimplicityContract.swift") &&
                ledger.contains(screenshot) &&
                ledger.contains("https://mobbin.com/screens/8b1c5782-7a40-4fb1-93d4-3a34633c6dbe") &&
                ledger.contains("https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2"),
            "All ledgers must record the starter list icon simplicity pass, screenshot, verifier, and Mobbin references."
        )
    }

    try require(
        physicalQA.contains("physical blocking and live sync proof still blocked"),
        "Physical QA must keep simulator icon proof separate from real blocking and sync proof."
    )

    print("Starter list icon simplicity verified: starter rows use one fixed category symbol and keep counts in row text, with Mobbin and screenshot evidence ledgered.")
} catch {
    let message = "Starter list icon simplicity verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
