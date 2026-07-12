import Foundation

enum MacFocusExactWebsiteStatusCopyContractError: Error, CustomStringConvertible {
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
        throw MacFocusExactWebsiteStatusCopyContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireContains(_ source: String, _ needle: String, _ message: String) throws {
    guard source.contains(needle) else {
        throw MacFocusExactWebsiteStatusCopyContractError.missingContract(message)
    }
}

func requireNotContains(_ source: String, _ needle: String, _ message: String) throws {
    guard !source.contains(needle) else {
        throw MacFocusExactWebsiteStatusCopyContractError.missingContract(message)
    }
}

do {
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(
        macFocus,
        "return networkManager.isEnabled ? \"Mac is on\" : \"Turn on Mac\"",
        "Mac Focus local website setup must use plain Mac on/off status."
    )

    try requireContains(
        macFocus,
        "return \"Saved sites block during Focus.\"",
        "Mac Focus local website detail must explain when saved sites block."
    )

    try requireContains(
        macFocus,
        "if deviceRegistry.hasRecentWebsitePolicyMatch { return \"Saved\" }",
        "Mac Focus iPhone status must use a short paired-device saved-list state."
    )

    try requireContains(
        macFocus,
        "if deviceRegistry.hasRecentWebsitePolicyMatch { return \"Saved sites on Mac and iPhone.\" }",
        "Mac Focus matched website detail must state status separately from the Start Focus action."
    )

    try requireNotContains(
        macFocus,
        "Mac is ready to block saved sites during Focus.",
        "Mac Focus must not use vague ready copy for local website blocking setup."
    )

    try requireNotContains(
        macFocus,
        "if deviceRegistry.hasRecentWebsitePolicyMatch { return \"Ready\" }",
        "Mac Focus must not use Ready for the paired iPhone saved-list status."
    )

    try requireNotContains(
        macFocus,
        "if deviceRegistry.hasRecentWebsitePolicyMatch { return \"Seen\" }",
        "Mac Focus must not use Seen for the paired iPhone saved-list status."
    )

    try requireContains(
        designQA,
        "Mac Focus Exact Website Status Copy",
        "DESIGN_QA.md must record the Mac Focus exact website status pass."
    )

    try requireContains(
        developmentStatus,
        "Mac Focus Exact Website Status Copy",
        "DEVELOPMENT_STATUS.md must record the Mac Focus exact website status pass."
    )

    try requireContains(
        mobbinReferences,
        "Mac Focus Exact Website Status Copy",
        "MOBBIN_REFERENCES.md must cite the Mobbin references for the Mac Focus exact website status pass."
    )

    try requireContains(
        physicalQA,
        "Mac Focus Exact Website Status Copy",
        "PHYSICAL_DEVICE_QA.md must keep the real blocking proof boundary explicit for this pass."
    )

    print("Mac Focus exact website status copy verified: local Mac setup and paired iPhone state use exact labels instead of vague ready copy.")
} catch {
    let message = "Mac Focus exact website status copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
