import Foundation

enum WebsiteStarterListFaviconIdentityContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path): return "Missing file: \(path)"
        case .violation(let message): return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw WebsiteStarterListFaviconIdentityContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteStarterListFaviconIdentityContractError.violation(message)
    }
}

do {
    let ios = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let mac = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")

    for (name, text) in [("iOS Websites", ios), ("macOS Websites", mac)] {
        try require(
            !text.contains("presetPackCard") &&
                !text.contains("presetAppliedHandoffCard") &&
                !text.contains("ReFocusPresetPackMark") &&
                !text.contains("WebsitePresetPack"),
            "\(name) must not remount leftover starter packs."
        )
    }

    try require(
        !brandIcon.contains("struct ReFocusPresetPackMark"),
        "Starter-pack marks must stay deleted."
    )

    print("Website starter-list icon identity verified: leftover starter packs are gone.")
} catch {
    FileHandle.standardError.write(Data("Website starter-list favicon identity verification failed: \(error)\n".utf8))
    exit(1)
}
