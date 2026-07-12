import Foundation

enum WebsitePlatformPreparedStatusError: Error, CustomStringConvertible {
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
        throw WebsitePlatformPreparedStatusError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsitePlatformPreparedStatusError.missingContract(message)
    }
}

do {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let macEmptyStateContract = try source("Tools/Onboarding/VerifyMacProtectionEmptyStateContract.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        !iosWebsites.contains("\"Safari ready\"") &&
            !iosWebsites.contains("\"Safari enabled\"") &&
            !iosWebsites.contains("\"Safari blocking enabled\"") &&
            !iosWebsites.contains("\"Websites blocked in Safari\"") &&
            !iosWebsites.contains("\"Filter ready\"") &&
            !macWebsites.contains("\"Filter ready\""),
        "Website surfaces must not call enabled Safari or Network Filter state ready, enabled, or blocked before active proof."
    )

    try require(
            iosWebsites.contains("if isIOSSimulatorBuild { return ReFocusIconography.Website.devicePair }") &&
            iosWebsites.contains("contentBlocker.isEnabled ? ReFocusIconography.Website.platformPrepared : ReFocusIconography.Website.networkSetup") &&
            iosWebsites.contains("private var safariPreparedCompactNotice: some View") &&
            iosWebsites.contains("private var safariSetupNotice: some View") &&
            iosWebsites.contains("Text(\"Safari is on\")") &&
            iosWebsites.contains("Text(\"Safari can block during Focus.\")") &&
            iosWebsites.contains(".accessibilityLabel(\"Safari is on. Safari can block during Focus.\")") &&
            iosWebsites.contains("Text(isIOSSimulatorBuild ? \"Details\" : \"Open settings\")") &&
            iosWebsites.contains("return contentBlocker.isEnabled ? \"On\" : \"Set up\"") &&
            iosWebsites.contains("return networkManager.isEnabled ? \"On\" : \"Set up\"") &&
            macWebsites.contains("return networkManager.isEnabled ? \"On\" : \"Set up\""),
        "Website surfaces must label enabled platform setup with plain On/Set up copy without claiming proven ready/blocking."
    )

    try require(
        macEmptyStateContract.contains("Mac blocking setup stays after a site exists") &&
            !macEmptyStateContract.contains("macWebsites.contains(\"Filter ready\")"),
        "Mac empty-state verifier must expect friendly setup copy instead of ready copy."
    )

    try require(
        developmentStatus.contains("Website Platform Prepared Status Copy") &&
            developmentStatus.contains("VerifyWebsitePlatformPreparedStatusContract.swift"),
        "DEVELOPMENT_STATUS.md must record the website platform prepared-status verifier."
    )

    try require(
        designQA.contains("Website Platform Prepared Status Copy") &&
            designQA.contains("VerifyWebsitePlatformPreparedStatusContract.swift"),
        "DESIGN_QA.md must record the website platform prepared-status verifier."
    )

    try require(
        mobbinReferences.contains("Website Platform Prepared Status Copy") &&
            mobbinReferences.contains("Platform enabled means prepared, not proven ready"),
        "MOBBIN_REFERENCES.md must record the website platform prepared-status references."
    )

    print("Website platform prepared status verified: Safari and Network Filter setup labels say prepared until active proof validates blocking.")
} catch {
    let message = "Website platform prepared status verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
