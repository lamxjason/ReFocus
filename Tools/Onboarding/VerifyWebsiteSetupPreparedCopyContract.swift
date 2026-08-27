import Foundation

enum WebsiteSetupPreparedCopyError: Error, CustomStringConvertible {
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
        throw WebsiteSetupPreparedCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteSetupPreparedCopyError.missingContract(message)
    }
}

func run() throws {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let planner = try source("ReFocus/Core/Models/WebsiteInteriorHonestyPlanner.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        planner.contains("static let title = \"Sites\"") &&
            planner.contains("case .empty: return \"Add sites for Focus.\"") &&
            planner.contains("case .blockedNow: return \"Blocking during Focus.\"") &&
            planner.contains("if sessionReceiptActive { return .blockedNow }"),
        "Sites header must stay honest: saved is not blocked without a session receipt."
    )

    for (name, text) in [("iOS Sites", iosWebsites), ("Mac Sites", macWebsites)] {
        try require(
            text.contains("websiteCommandHeader") &&
                text.contains("addWebsiteSection") &&
                text.contains("websiteSyncManager.addWebsite") &&
                text.contains("WebsiteInteriorHonestyPlanner.title") &&
                !text.contains("WebsitePresetPack") &&
                !text.contains("Text(\"Starter lists\")") &&
                !text.contains("Choose a starter list"),
            "\(name) must add through sync, use the honesty planner, and keep leftover starter packs gone."
        )
    }

    try require(
        developmentStatus.contains("Website Setup Prepared Copy") &&
            developmentStatus.contains("VerifyWebsiteSetupPreparedCopyContract.swift") &&
            designQA.contains("Website Setup Prepared Copy") &&
            mobbinReferences.contains("Website Setup Prepared Copy"),
        "Status, design QA, and Mobbin ledgers must record the prepared-copy website setup pass."
    )

    print("Website setup copy verified: live Sites add one domain; leftover starter packs stay gone.")
}

do {
    try run()
} catch {
    let message = "Website setup prepared copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
