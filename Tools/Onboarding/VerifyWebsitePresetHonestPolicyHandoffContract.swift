import Foundation

enum WebsitePresetHonestPolicyHandoffError: Error, CustomStringConvertible {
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
        throw WebsitePresetHonestPolicyHandoffError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsitePresetHonestPolicyHandoffError.missingContract(message)
    }
}

func run() throws {
    let iosWebsites = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        !iosWebsites.contains("PACK READY") &&
            !iosWebsites.contains("\\(recentlyAppliedPresetPack?.title ?? \"Protection\") is ready") &&
            !iosWebsites.contains("Safari policy ready on iPhone") &&
            !iosWebsites.contains("presetHandoffChip(icon: \"safari\", text: \"Safari policy ready\""),
        "iOS preset handoff must not imply a starter pack is protection-ready or Safari-ready immediately after adding domains."
    )

    try require(
            iosWebsites.contains("\\(recentlyAppliedPresetPack?.title ?? \"Pack\") is saved") &&
            iosWebsites.contains("Starter sites saved here. Sign in for Mac and iPhone.") &&
            !iosWebsites.contains("otherDeviceShortTitle") &&
            iosWebsites.contains("currentDeviceShortTitle") &&
            iosWebsites.contains("\\(recentlyAppliedPresetDomainCount) sites saved. Focus is off.") &&
            iosWebsites.contains("return contentBlocker.isEnabled ? \"Safari is on\" : \"Turn on Safari\"") &&
            !iosWebsites.contains("Label(\"Check Blocking\"") &&
            !iosWebsites.contains("private var handoffActionRow: some View"),
        "iOS preset receipt must frame the result as saved sites while the global next-action row owns setup/start/check."
    )

    try require(
        !macWebsites.contains("PACK READY") &&
            !macWebsites.contains("\\(recentlyAppliedPresetPack?.title ?? \"Protection\") is ready") &&
            !macWebsites.contains("Network Filter policy ready on Mac") &&
            !macWebsites.contains("text: \"Network Filter policy ready\""),
        "macOS preset handoff must not imply a starter pack is Network Filter-ready immediately after adding domains."
    )

    try require(
            macWebsites.contains("\\(recentlyAppliedPresetPack?.title ?? \"Pack\") is saved") &&
            macWebsites.contains("\\(recentlyAppliedPresetDomainCount) sites saved. Focus is off.") &&
            !macWebsites.contains("sites saved. Chrome still opens.") &&
            macWebsites.contains("Starter sites saved. Turn on Mac first.") &&
            macWebsites.contains("Starter sites saved here. Open iPhone.") &&
            !macWebsites.contains("Label(\"Check Blocking\"") &&
            !macWebsites.contains("private var handoffActionRow: some View"),
        "macOS preset receipt must frame the result as saved sites while the global next-action row owns setup/start/check."
    )

    try require(
        developmentStatus.contains("Website Preset Honest Policy Handoff") &&
            developmentStatus.contains("VerifyWebsitePresetHonestPolicyHandoffContract.swift") &&
            designQA.contains("Website Preset Honest Policy Handoff") &&
            designQA.contains("Website Post-Save Receipt Simplification") &&
            mobbinReferences.contains("Website Preset Honest Policy Handoff"),
        "Status, design QA, and Mobbin ledgers must record the honest preset policy handoff pass."
    )

    print("Website preset honest policy handoff verified: preset success copy says sites are saved, not protection-ready, and the global next-action row owns setup/start/check.")
}

do {
    try run()
} catch {
    let message = "Website preset honest policy handoff verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
