import Foundation

enum MacWebsiteSignedRuntimePlainFailureError: Error, CustomStringConvertible {
    case missingFile(String)
    case failed(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .failed(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacWebsiteSignedRuntimePlainFailureError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw MacWebsiteSignedRuntimePlainFailureError.failed("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw MacWebsiteSignedRuntimePlainFailureError.failed("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacWebsiteSignedRuntimePlainFailureError.failed(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireNotContains(_ source: String, _ token: String, _ message: String) throws {
    try require(!source.contains(token), message)
}

func requireOrder(_ source: String, _ tokens: [String], _ message: String) throws {
    var cursor = source.startIndex
    for token in tokens {
        guard let range = source.range(of: token, range: cursor..<source.endIndex) else {
            throw MacWebsiteSignedRuntimePlainFailureError.failed(message)
        }
        cursor = range.upperBound
    }
}

do {
    let sharedWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let scheduleManager = try source("ReFocus/Core/Managers/ScheduleManager.swift")
    let diagnostics = try source("Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let sharedScope = try section(
        sharedWebsites,
        from: "private var websiteBlockingScopeDetail: String",
        to: "private var websiteBlockingScopeValue: String"
    )
    try requireOrder(
        sharedScope,
        [
            "if macBlockingNeedsSignedBuild { return macSignedBuildFixDetail }",
            "return networkManager.isEnabled ? \"Chrome blocks during Focus.\" : \"Turn on Mac before testing.\""
        ],
        "Shared Websites must explain the impossible Mac runtime before normal setup."
    )
    try requireContains(
        sharedWebsites,
        "return \"Chrome still opens.\"",
        "Shared Websites signed-runtime helper must preserve the plain Chrome outcome before Fix Mac is copied."
    )
    try requireNotContains(
        sharedScope,
        "Turn on Mac website blocking.",
        "Shared Websites scope detail must not imply a normal toggle exists when signing may be missing."
    )

    let macScope = try section(
        macWebsites,
        from: "private var websiteBlockingScopeDetail: String",
        to: "private var websiteBlockingScopeValue: String"
    )
    try requireOrder(
        macScope,
        [
            "if macBlockingNeedsSignedBuild { return macSignedBuildFixDetail }",
            "return networkManager.isEnabled ? \"Chrome blocks during Focus.\" : \"Turn on Mac before testing.\""
        ],
        "Native Mac Websites must put signed-runtime failure before normal setup."
    )
    try requireContains(
        macWebsites,
        "return \"Chrome still opens.\"",
        "Native Mac Websites signed-runtime helper must preserve the plain Chrome outcome before Fix Mac is copied."
    )
    try requireNotContains(
        macScope,
        "Mac filter here. Safari on iPhone.",
        "Native Mac Websites must not use vague filter/sync wording for local blocking state."
    )

    try requireContains(
        scheduleManager,
        "return \"Chrome still opens.\"",
        "Schedule start refusals must use the same visible Chrome outcome when Mac blocking is unavailable."
    )
    try requireNotContains(
        scheduleManager,
        "Mac build cannot block scheduled websites until a signed app is installed.",
        "Schedule start refusals must keep build/signing wording out of user-facing copy."
    )
    try requireContains(
        diagnostics,
        "NOT READY This build cannot block websites in Chrome/Safari yet.",
        "Runtime diagnostics must still preserve the technical signing explanation."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Mac Website Signed Runtime Plain Failure",
            "Status, design QA, Mobbin, and physical QA ledgers must record the signed-runtime plain failure pass."
        )
        try requireContains(
            ledger,
            "Chrome still opens.",
            "Ledgers must capture the exact plain failure language."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390",
        "Mobbin ledger must cite the fresh Opal setup prerequisite reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2",
        "Mobbin ledger must cite the fresh WhatsApp linked-device reference."
    )

    print("Mac website signed-runtime plain failure verified: saved sites cannot read like a normal Turn On flow when Mac copy cannot block Chrome.")
} catch {
    fputs("Mac website signed-runtime plain failure verification failed: \(error)\n", stderr)
    exit(1)
}
