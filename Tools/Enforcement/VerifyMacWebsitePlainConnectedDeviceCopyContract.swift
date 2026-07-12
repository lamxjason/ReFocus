import Foundation

enum MacWebsitePlainConnectedDeviceCopyContractError: Error, CustomStringConvertible {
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
        throw MacWebsitePlainConnectedDeviceCopyContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireContains(_ source: String, _ needle: String, _ message: String) throws {
    guard source.contains(needle) else {
        throw MacWebsitePlainConnectedDeviceCopyContractError.missingContract(message)
    }
}

func requireNotContains(_ source: String, _ needle: String, _ message: String) throws {
    guard !source.contains(needle) else {
        throw MacWebsitePlainConnectedDeviceCopyContractError.missingContract(message)
    }
}

do {
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        macWebsites,
        "return \"Turn on Mac\"",
        "Mac Websites setup copy must frame local blocking as a plain action."
    )

    try requireContains(
        macWebsites,
        "return \"Set up Mac\"",
        "Mac Websites signed-build failure must be a clear setup state."
    )

    try requireContains(
        macWebsites,
        "return \"Turn on Mac to block sites.\"",
        "Mac Websites must keep the saved-list versus active-blocking distinction in friendly language."
    )

    try requireContains(
        macWebsites,
        "if macBlockingNeedsSignedBuild { return \"Set up Mac\" }",
        "The linked Mac status value must collapse signed-build failure to one short next action."
    )

    try requireContains(
        macWebsites,
        "if deviceRegistry.hasRecentWebsitePolicyMatch { return \"Seen\" }",
        "The linked iPhone status value must avoid overpromising with a generic Ready label."
    )

    try requireNotContains(
        macWebsites,
        "Chrome cannot block until this is on.",
        "Mac website setup must not name a single browser when the Network Filter is the product promise."
    )

    try requireNotContains(
        macWebsites,
        "if deviceRegistry.hasRecentWebsitePolicyMatch { return \"Ready\" }",
        "Mac website linked-device status must not use Ready for iPhone sync state."
    )

    try requireContains(
        designQA,
        "Mac Website Plain Connected Device Copy",
        "DESIGN_QA.md must record the plain connected-device copy pass."
    )

    try requireContains(
        mobbinReferences,
        "Mac Website Plain Connected Device Copy",
        "MOBBIN_REFERENCES.md must cite the Mobbin references for the plain connected-device copy pass."
    )

    try requireContains(
        physicalQA,
        "Mac Website Plain Connected Device Copy",
        "PHYSICAL_DEVICE_QA.md must preserve the physical Network Filter proof boundary for this copy pass."
    )

    print("Mac website plain connected-device copy verified: setup reads like a simple Mac/iPhone linked-device flow while preserving signed-runtime proof boundaries.")
} catch {
    let message = "Mac website plain connected-device copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
