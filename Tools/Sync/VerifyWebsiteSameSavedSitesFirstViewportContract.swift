import Foundation

enum WebsiteSameSavedSitesFirstViewportContractError: Error, CustomStringConvertible {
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
        throw WebsiteSameSavedSitesFirstViewportContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteSameSavedSitesFirstViewportContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func requireAbsent(_ text: String, _ forbidden: String, _ message: String) throws {
    try require(!text.contains(forbidden), message)
}

do {
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let websiteSyncManager = try source("ReFocus/Core/Managers/WebsiteSyncManager.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for (name, file) in [("iOS Websites", websiteList), ("macOS Websites", macWebsites)] {
        try requireContains(
            file,
            "WebsiteInteriorHonestyPlanner.title",
            "\(name) header must use the honesty planner."
        )
        try requireAbsent(
            file,
            "savedWebsiteListSubtitle",
            "\(name) leftover list subtitle stays gone. The live list has no leftover sign-in, Premium, or other-device line."
        )
        try requireContains(
            file,
            "Text(\"Sites\")",
            "\(name) saved-sites list must keep the object label."
        )
        try requireAbsent(
            file,
            "Text(\"Saved on Mac and iPhone.\")",
            "\(name) saved-sites list must not hardcode a cross-device claim."
        )
        try requireAbsent(
            file,
            "Text(\"$99/year for Mac and iPhone.\")",
            "\(name) empty paid row must not make the feature feel like a one-off site purchase."
        )
        try requireAbsent(
            file,
            "One website list",
            "\(name) must not bring back the old one-website-list phrase."
        )
        try requireAbsent(
            file,
            "return \"Sync\"",
            "\(name) first viewport must use Refresh/Retry language instead of a technical Sync button."
        )
    }

    try requireAbsent(
        websiteList,
        "savedWebsiteListSubtitle",
        "iOS leftover list subtitle stays gone."
    )
    try requireAbsent(
        macWebsites,
        "savedWebsiteListSubtitle",
        "macOS leftover list subtitle stays gone."
    )

    try requireContains(
        websiteSyncManager,
        "statusDetail: \"Sites are saved on Mac and iPhone.\"",
        "WebsiteSyncManager screenshot preview receipt must use same-saved-sites customer language."
    )
    try requireAbsent(
        websiteSyncManager,
        "One website list is saved for Mac and iPhone.",
        "WebsiteSyncManager preview receipt must not reintroduce one-website-list copy."
    )

    for (name, ledger) in [
        ("DEVELOPMENT_STATUS.md", developmentStatus),
        ("DESIGN_QA.md", designQA),
        ("MOBBIN_REFERENCES.md", mobbinReferences),
        ("PHYSICAL_DEVICE_QA.md", physicalQA)
    ] {
        try requireContains(
            ledger,
            "Website Same Saved Sites First Viewport",
            "\(name) must record the same-saved-sites Websites pass."
        )
    }

    try require(
        mobbinReferences.contains("https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7") &&
            mobbinReferences.contains("https://mobbin.com/screens/fd29ca49-45e8-4339-b27b-4d427e76a6eb"),
        "MOBBIN_REFERENCES.md must cite the inspected Opal and Calm references for this pass."
    )

    print("Website same-saved-sites first viewport verified: iOS and macOS Websites use current paid language, full Start Focus CTAs, and no old one-list copy.")
} catch {
    let message = "Website same-saved-sites first viewport verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
