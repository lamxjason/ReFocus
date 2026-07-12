import Foundation

enum MacBlockingRuntimeTruthError: Error, CustomStringConvertible {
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
let screenshotPath = "scratch/qa/website-blocking-not-active-20260620/mac-websites-saved-not-blocking.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacBlockingRuntimeTruthError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacBlockingRuntimeTruthError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireFileExists(_ path: String, _ message: String) throws {
    let url = root.appendingPathComponent(path)
    try require(FileManager.default.fileExists(atPath: url.path), message)
}

do {
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let diagnostics = try source("Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try requireFileExists(
        screenshotPath,
        "Fresh Mac Websites screenshot must exist for the saved-but-not-blocking state."
    )

    try requireContains(
        macWebsites,
        "return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on Mac\"",
        "Mac Websites must lead with the setup action when the signed Network Filter is unavailable."
    )
    try requireContains(
        macWebsites,
        "return \"\\(domain) is saved. Turn on Mac to block it.\"",
        "Mac Websites header must make the next setup action obvious before Mac blocking is set up."
    )
    try requireContains(
        macWebsites,
        "if !networkManager.isEnabled { return \"Turn on Mac\" }",
        "Mac Websites must use one obvious setup action instead of implying Focus can block now."
    )
    try requireContains(
        macWebsites,
        "return \"Turn on Mac\"",
        "Saved website setup must lead with the local Mac action before the Network Filter is accepted."
    )

    try requireContains(
        diagnostics,
        "let explicitAppPath = arguments.first { !$0.hasPrefix(\"--\") }",
        "Runtime diagnostic must accept an explicit app path so proof can target the exact build under test."
    )
    try requireContains(
        diagnostics,
        "NOT READY This build cannot block websites in Chrome/Safari yet.",
        "Runtime diagnostic must preserve the plain not-ready result for unsigned builds."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(
            ledger,
            "Mac Blocking Runtime Truth Audit",
            "All QA ledgers must record the Mac blocking runtime truth audit."
        )
        try requireContains(
            ledger,
            screenshotPath,
            "All QA ledgers must cite the fresh saved-but-not-blocking screenshot."
        )
        try requireContains(
            ledger,
            "swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift /tmp/refocus-dd-temp-macos/Build/Products/Debug/ReFocus.app",
            "All QA ledgers must cite the exact runtime diagnostic command."
        )
    }

    try requireContains(
        physicalQA,
        "app/filter developer signatures are ad-hoc",
        "Physical QA must name the signing reason real Mac blocking is not yet proven."
    )
    try requireContains(
        physicalQA,
        "macOS accepts/registers the filter",
        "Physical QA must keep real browser blocking behind macOS Network Filter acceptance."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin references must keep the WhatsApp linked-device benchmark for device-state clarity."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f",
        "Mobbin references must keep the Opal focus setup benchmark for one-action setup."
    )

    print("Mac blocking runtime truth verified: saved sites no longer imply Chrome blocking, setup is action-first, exact unsigned-build runtime evidence is ledgered, and physical proof remains gated.")
} catch {
    let message = "Mac blocking runtime truth verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
