import Foundation

enum MacSignedAppFirstActionConsistencyContractError: Error, CustomStringConvertible {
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
let setupActionScreenshotPath = "scratch/qa/website-setup-action-first-20260622/mac-websites-setup-action-first.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacSignedAppFirstActionConsistencyContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacSignedAppFirstActionConsistencyContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacSignedAppFirstActionConsistencyContractError.missingFile(path)
    }
}

do {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireFile(setupActionScreenshotPath)

    for appSource in [sharedWebsites, macWebsites, macFocus] {
        try requireContains(
            appSource,
            "Set up Mac",
            "First-action Mac website surfaces must lead with the setup action instead of using failure copy as the headline."
        )
        try requireContains(
            appSource,
            "Chrome still opens.",
            "First-action Mac website surfaces must explain the signed ReFocus requirement without build jargon."
        )
        try requireNotContains(
            appSource,
            "Install signed app",
            "First-action Mac website surfaces must not use install/build copy."
        )
    }

    try requireContains(
        macFocus,
        "title: macBlockingNeedsSignedBuild ? \"Set up Mac\" : \"Turn on Mac\"",
        "Mac Focus setup attention must use the same action-first signed-app title as Websites."
    )
    try requireContains(
        sharedWebsites,
        "if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return \"Set up Mac\" }",
        "Shared Websites primary proof row must put setup before upgrade/sign-in/sync."
    )
    try requireContains(
        macWebsites,
        "if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return \"Set up Mac\" }",
        "Native Mac Websites primary proof row must put setup before upgrade/sign-in/sync."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Mac Signed App First Action Consistency",
            "All ledgers must record the signed-app first-action consistency pass."
        )
        try requireContains(
            ledger,
            "Website Setup Action First",
            "All ledgers must record the setup-first follow-up pass."
        )
        try requireContains(
            ledger,
            setupActionScreenshotPath,
            "All ledgers must cite the setup-first Mac Websites screenshot."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/67d54a31-7d72-4715-9f8c-46fc3907be61",
        "Mobbin ledger must cite the inspected Opal setup-check screen."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin ledger must cite the inspected WhatsApp linked-devices screen."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/7d462c63-7051-4f8c-98b0-8035ded1aefb",
        "Mobbin ledger must cite the inspected Opal setup action screen."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390",
        "Mobbin ledger must cite the inspected Opal permission setup screen."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/2b63d664-eed1-46b4-a87f-1dd662dcc492",
        "Mobbin ledger must cite the inspected WhatsApp device status row."
    )
    try requireContains(
        physicalQA,
        "does **not** prove Chrome blocking",
        "Physical QA must keep real browser blocking unproven."
    )

    print("Mac signed-app first-action consistency verified: Websites and Mac Focus lead with `Set up Mac`, keep Chrome-still-opens detail, and keep install/build wording out of the first viewport.")
} catch {
    let message = "Mac signed-app first-action consistency verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
