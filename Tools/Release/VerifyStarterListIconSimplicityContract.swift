import Foundation

enum StarterListIconSimplicityError: Error, CustomStringConvertible {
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
        throw StarterListIconSimplicityError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw StarterListIconSimplicityError.violation(message)
    }
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let websiteList = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")

    try require(
        !brandIcon.contains("struct ReFocusPresetPackMark") &&
            !websiteList.contains("ReFocusPresetPackMark") &&
            !macWebsites.contains("ReFocusPresetPackMark") &&
            !websiteList.contains("Starter lists") &&
            !macWebsites.contains("Starter lists"),
        "Starter-pack marks and starter lists must stay deleted."
    )

    print("Starter list icon simplicity verified: leftover pack marks are gone.")
} catch {
    FileHandle.standardError.write(Data("Starter list icon simplicity verification failed: \(error)\n".utf8))
    exit(1)
}
