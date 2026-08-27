import Foundation

enum BlocksWebsiteMatchedStatusCopyContractError: Error, CustomStringConvertible {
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
        throw BlocksWebsiteMatchedStatusCopyContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireContains(_ source: String, _ needle: String, _ message: String) throws {
    guard source.contains(needle) else {
        throw BlocksWebsiteMatchedStatusCopyContractError.missingContract(message)
    }
}

func requireNotContains(_ source: String, _ needle: String, _ message: String) throws {
    guard !source.contains(needle) else {
        throw BlocksWebsiteMatchedStatusCopyContractError.missingContract(message)
    }
}

do {
    let blocks = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        blocks,
        "if websitePolicyProofIsReady { return \"Mac and iPhone\" }",
        "Blocks Websites lane must say Mac and iPhone when the same saved sites are seen on both devices."
    )

    try requireContains(
        blocks,
        "return \"Saved sites on Mac and iPhone.\"",
        "Blocks Websites lane detail must describe the matched state without implying active blocking."
    )

    try requireContains(
        blocks,
        "livePairTitle",
        "Live Blocks pair title must go through the honesty planner."
    )
    try requireContains(
        blocks,
        "livePairDetail",
        "Live Blocks pair detail must go through the honesty planner."
    )


    try requireNotContains(
        blocks,
        "return \"Matched\"",
        "Blocks Websites lane must not expose internal matched-state copy."
    )

    try requireNotContains(
        blocks,
        "if websitePolicyProofIsReady { return \"Ready\" }",
        "Blocks Websites lane must not use vague Ready copy for a matched saved-list state."
    )

    try requireContains(
        designQA,
        "Blocks Website Matched Status Copy",
        "DESIGN_QA.md must record the Blocks matched-status copy pass."
    )

    try requireContains(
        developmentStatus,
        "Blocks Website Matched Status Copy",
        "DEVELOPMENT_STATUS.md must record the Blocks matched-status copy pass."
    )

    try requireContains(
        mobbinReferences,
        "Blocks Website Matched Status Copy",
        "MOBBIN_REFERENCES.md must cite the Mobbin references for the Blocks matched-status copy pass."
    )

    try requireContains(
        physicalQA,
        "Blocks Website Matched Status Copy",
        "PHYSICAL_DEVICE_QA.md must keep the real blocking proof boundary explicit for this pass."
    )

    print("Blocks website matched-status copy verified: the Blocks tab says Mac and iPhone for matching saved sites, avoids internal Matched/Ready labels, and keeps physical proof separate.")
} catch {
    let message = "Blocks website matched-status copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
