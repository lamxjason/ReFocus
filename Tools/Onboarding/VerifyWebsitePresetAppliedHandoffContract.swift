import Foundation

enum WebsitePresetAppliedHandoffVerificationError: Error, CustomStringConvertible {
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
        throw WebsitePresetAppliedHandoffVerificationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsitePresetAppliedHandoffVerificationError.missingContract(message)
    }
}

func run() throws {
    let ios = try source("ReFocus/Features/Websites/WebsiteListView.swift")
    let mac = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")

    for (name, text) in [("WebsiteListView", ios), ("MacWebsitesView", mac)] {
        try require(
            !text.contains("presetAppliedHandoffCard") &&
                !text.contains("presetHandoffDetail") &&
                !text.contains("recentlyAppliedPresetPack") &&
                !text.contains("Starter sites saved"),
            "\(name) must not remount leftover starter-pack handoff."
        )
    }
}

do {
    try run()
    print("Website preset applied handoff verified: leftover pack receipt is gone.")
} catch {
    let message = "Website preset applied handoff verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
