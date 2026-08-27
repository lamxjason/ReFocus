import Foundation

enum TogetherSetupCardMinimalContractError: Error, CustomStringConvertible {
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
        throw TogetherSetupCardMinimalContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw TogetherSetupCardMinimalContractError.missingContract(message)
    }
}

func run() throws {
    let designSystem = try source("ReFocus/DesignSystem/DesignSystem.swift")
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let design = try source("DESIGN.md")

    try require(
        !designSystem.contains("struct ReFocusTogetherSetupCard") &&
            !designSystem.contains("struct ReFocusTogetherSetupStep") &&
            !designSystem.contains("title: String = \"Mac and iPhone\""),
        "Leftover ReFocusTogetherSetupCard must stay gone. It compiled a default Mac and iPhone title."
    )

    try require(
        websites.contains("websitePolicyConflictResolutionCard") &&
            websites.contains("These lists don't match.") &&
            websites.contains("leftoverMismatchUpdateAccessibility") &&
            macWebsites.contains("websitePolicyConflictResolutionCard") &&
            macWebsites.contains("These lists don't match.") &&
            macWebsites.contains("leftoverMismatchShareState"),
        "Live mismatch share must stay. Leftover pair claims go through the honesty planner."
    )

    let blocks = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    try require(
        blocks.contains("livePairTitle") &&
            blocks.contains("livePairDetail") &&
            settings.contains("livePairTitle") &&
            settings.contains("livePairDetail") &&
            design.contains("Live Blocks / Settings pair copy"),
        "Live Blocks / Settings pair copy must go through the honesty planner. Do not restyle live settings."
    )

    try require(
        design.contains("leftover together setup card"),
        "DESIGN.md must lock leftover together setup card gone."
    )

    print("Leftover together setup card stays gone: default Mac and iPhone title is deleted. Live mismatch share remains.")
}

do {
    try run()
} catch {
    let message = "Shared setup card minimal contract verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
