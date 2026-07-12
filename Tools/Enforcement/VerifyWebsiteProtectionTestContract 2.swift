import Foundation

enum WebsiteProtectionDuplicateContractError: Error, CustomStringConvertible {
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
        throw WebsiteProtectionDuplicateContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteProtectionDuplicateContractError.missingContract(message)
    }
}

func run() throws {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let canonicalContract = try source("Tools/Enforcement/VerifyWebsiteProtectionTestContract.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        canonicalContract.contains("legacy proof cards are retired") &&
            canonicalContract.contains("private var websiteBlockingTestRow: some View"),
        "Duplicate website protection verifier must follow the canonical retired-card contract."
    )

    for appSource in [iosWebsites, macWebsites] {
        try require(!appSource.contains("private var websiteProtectionTestCard: some View"), "Websites must not keep the old standalone proof card.")
        try require(!appSource.contains("Text(\"Test website protection\")"), "Websites must not expose technical Test website protection copy.")
        try require(appSource.contains("private var websiteBlockingTestRow: some View"), "Websites must use the compact single next-action row.")
        try require(appSource.contains("private func openProtectionTest(for domain: String)"), "Websites must keep the guarded per-domain protection check action.")
        try require(appSource.contains("Label(proofActionTitle, systemImage: proofActionIcon)"), "Saved-site rows must expose state-derived setup/focus/try actions.")
        try require(appSource.contains("return \"Saved\""), "Saved rows must stay quiet before enforcement is active.")
        try require(appSource.contains("return \"Blocking\""), "Saved rows must only claim blocking while Focus enforcement is active.")
        try require(!appSource.contains("Not blocking now"), "Saved rows must not repeat a negative status on every saved site.")
        try require(appSource.contains("return \"Try site\""), "Active per-domain check action must stay plain and customer-readable.")
    }

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try require(ledger.contains("Website Protection Test Card Retirement"), "Status/design/physical/Mobbin ledgers must record the proof-card retirement.")
    }

    print("Website protection duplicate contract verified: stale proof-card expectations now mirror the single next-action Websites path.")
}

do {
    try run()
} catch {
    let message = "Website protection duplicate verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
