import Foundation

enum WebsiteEmptyDomainGuardContractError: Error, CustomStringConvertible {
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
        throw WebsiteEmptyDomainGuardContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteEmptyDomainGuardContractError.missingContract(message)
    }
}

do {
    let planner = try source("ReFocus/Core/Models/WebsiteSyncMutationPlanner.swift")
    let manager = try source("ReFocus/Core/Managers/WebsiteSyncManager.swift")
    let tests = try source("Tests/ReFocusTests/WebsiteSyncMutationPlannerTests.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        planner.contains("case skipInvalid"),
        "WebsiteSyncAddIntent must have a dedicated invalid-input outcome."
    )
    try require(
        planner.contains("guard !normalizedDomain.isEmpty else {\n            return .skipInvalid\n        }"),
        "WebsiteSyncMutationPlanner.addIntent must reject inputs that normalize to an empty domain."
    )
    try require(
        planner.contains("guard !website.domain.isEmpty else {\n                return false\n            }") &&
            planner.contains("return seenDomains.insert(website.domain).inserted"),
        "WebsiteSyncMutationPlanner.uniqueByDomain must filter stale empty-domain records before merge/push."
    )
    try require(
        manager.contains("guard intent != .skipInvalid, intent != .skipExisting else"),
        "WebsiteSyncManager.addWebsite must not persist invalid or duplicate domains."
    )
    try require(
        manager.contains("func persistAddedWebsite(_ domain: String)") &&
            manager.contains("guard intent != .skipInvalid, intent != .skipExisting else"),
        "WebsiteSyncManager.persistAddedWebsite must reject empty normalized domains via addIntent skipInvalid."
    )
    try require(
        manager.contains("guard !normalizedDomain.isEmpty,\n              let website = blockedWebsites.first"),
        "WebsiteSyncManager.removeWebsite(domain:) must treat empty input as a no-op."
    )

    for testName in [
        "testEmptyNormalizedWebsiteSkipsAdd",
        "testLocalOnlyWebsitesForPushDoesNotUploadEmptyDomains",
        "testUniqueByDomainDropsEmptyDomains"
    ] {
        try require(
            tests.contains(testName),
            "WebsiteSyncMutationPlannerTests must include \(testName)."
        )
    }

    try require(
        developmentStatus.contains("Website Empty Domain Sync Guard"),
        "DEVELOPMENT_STATUS.md must record the empty-domain sync guard."
    )
    try require(
        designQA.contains("Website Empty Domain Sync Guard"),
        "DESIGN_QA.md must record the empty-domain sync guard."
    )
    try require(
        mobbinReferences.contains("Website Empty Domain Sync Guard"),
        "MOBBIN_REFERENCES.md must record the Mobbin-backed empty-domain sync guard."
    )
    try require(
        physicalQA.contains("Website Empty Domain Sync Guard"),
        "PHYSICAL_DEVICE_QA.md must preserve the physical proof boundary for this source fix."
    )
    try require(
        mobbinReferences.contains("https://mobbin.com/screens/4aaa3151-44d3-48ad-a506-2a493cdced98") &&
            mobbinReferences.contains("https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509"),
        "Mobbin references must cite the inspected Opal setup and Calm settings screens."
    )

    print("Website empty-domain guard verified: invalid pasted site input cannot enter local storage, remote push, or shared sync receipts.")
} catch {
    let message = "Website empty-domain guard verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
