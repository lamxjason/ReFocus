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
            "return \"Add sites to block.\"",
            "\(name) empty header subtitle must name the user's object before paid sync details."
        )
        try requireContains(
            file,
            "Text(\"Mac and iPhone\")",
            "\(name) empty paid row must name the cross-device value."
        )
        try requireContains(
            file,
            "Text(\"Add sites once. They appear on Mac and iPhone.\")",
            "\(name) empty paid row must describe the cross-device outcome in user language."
        )
        try requireContains(
            file,
            "Text(\"See plan\")",
            "\(name) empty paid row must use a calm plan action instead of upgrade jargon."
        )
        try requireContains(
            file,
            "private var savedWebsiteListSubtitle: String",
            "\(name) saved-sites list must use state-derived copy instead of a hardcoded cross-device claim."
        )
        try requireContains(
            file,
            "Text(savedWebsiteListSubtitle)",
            "\(name) saved-sites list must render the state-derived subtitle."
        )
        try requireContains(
            file,
            "return \"Saved on Mac and iPhone.\"",
            "\(name) may only use the cross-device saved claim from the proof-aware subtitle branch."
        )
        try requireContains(
            file,
            "if websitePolicyProofIsReady { return \"Start Focus\" }",
            "\(name) ready shared-sites CTA must use the full Start Focus action."
        )
        try requireContains(
            file,
            "return \"Start Focus\"",
            "\(name) must not collapse the start action to a vague one-word button."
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

    try requireContains(
        websiteList,
        "return \"\"",
        "iOS Websites must hide the local saved-site subtitle when the ready state is already clear."
    )
    try requireContains(
        macWebsites,
        "return \"\"",
        "macOS Websites must hide the local saved-site subtitle when the ready state is already clear."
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
