import Foundation

enum WebsiteHandoffSetupGateError: Error, CustomStringConvertible {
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
        throw WebsiteHandoffSetupGateError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteHandoffSetupGateError.missingContract(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw WebsiteHandoffSetupGateError.missingContract("Missing section start: \(start)")
    }

    let tail = text[startRange.lowerBound...]
    guard let endRange = tail.range(of: end) else {
        throw WebsiteHandoffSetupGateError.missingContract("Missing section end: \(end)")
    }

    return String(tail[..<endRange.lowerBound])
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = text.range(of: first),
          let secondRange = text.range(of: second) else {
        throw WebsiteHandoffSetupGateError.missingContract(message)
    }

    try require(firstRange.lowerBound < secondRange.lowerBound, message)
}

do {
    let websites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        websites,
        "return \"Turn on Safari first.\"",
        "iPhone manual website handoff must keep one plain setup action while Safari blocking is off."
    )
    try requireContains(
        websites,
        "sites saved. Turn on Safari first.",
        "iPhone preset handoff must stay passive while Safari blocking is off."
    )
    try require(
        !websites.contains("private var websiteHandoffPrimaryTitle: String") &&
            !websites.contains("private var manualHandoffActionRow: some View") &&
            !websites.contains("private var handoffActionRow: some View") &&
            !websites.contains("private func runWebsiteHandoffPrimaryAction()"),
        "Post-save website receipts must not keep local CTA helpers; the global next-action row owns setup/start/test."
    )

    try requireOrder(
        websites,
        "websiteBlockingTestRow",
        "manualWebsiteAddedHandoffCard",
        "The global next-action row must appear before the manual saved-site receipt."
    )
    try requireOrder(
        websites,
        "websiteBlockingTestRow",
        "presetAppliedHandoffCard",
        "The global next-action row must appear before the preset saved-sites receipt."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "iPhone Website Handoff Setup Gate",
            "Status, design, Mobbin, and physical QA ledgers must record the iPhone website handoff setup gate."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "Mobbin references must cite the Opal setup-to-start benchmark."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/5cda3297-6681-4b30-a6dc-10935008f1f6",
        "Mobbin references must cite the Brave content-filter setup benchmark."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/461cc9b9-d675-43f3-b614-1715bd4eea80",
        "Mobbin references must cite the Arc per-site setting benchmark."
    )

    print("Website handoff setup gate verified: post-save iPhone receipts stay passive while the global next-action row handles Safari setup, Focus start, and active blocking checks.")
} catch {
    let message = "Website handoff setup gate verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
