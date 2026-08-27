import Foundation

enum MacAndIPhoneLanguageContractError: Error, CustomStringConvertible {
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
        throw MacAndIPhoneLanguageContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacAndIPhoneLanguageContractError.failed(message)
    }
}

func swiftFiles(under relativePath: String) throws -> [URL] {
    let directory = root.appendingPathComponent(relativePath)
    guard FileManager.default.fileExists(atPath: directory.path) else {
        throw MacAndIPhoneLanguageContractError.missingFile(relativePath)
    }

    guard let enumerator = FileManager.default.enumerator(
        at: directory,
        includingPropertiesForKeys: [.isRegularFileKey],
        options: [.skipsHiddenFiles]
    ) else {
        return []
    }

    return enumerator.compactMap { item in
        guard let url = item as? URL, url.pathExtension == "swift" else { return nil }
        return url
    }
}

do {
    let sourceRoots = [
        "ReFocus/App",
        "ReFocus/Core",
        "ReFocus/DesignSystem",
        "ReFocus/Features",
        "ReFocus/Platform",
        "ReFocusDeviceMonitor"
    ]
    let banned = [
        "iPhone + Mac",
        "Mac + iPhone",
        "iPhone+Mac",
        "Mac+iPhone"
    ]

    for relativeRoot in sourceRoots {
        for fileURL in try swiftFiles(under: relativeRoot) {
            let text = try String(contentsOf: fileURL, encoding: .utf8)
            let relativeFile = fileURL.path.replacingOccurrences(of: root.path + "/", with: "")
            for token in banned {
                try require(
                    !text.contains(token),
                    "\(relativeFile) must use `Mac and iPhone`, not `\(token)`, in active app UI/source."
                )
            }
        }
    }

    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let blocks = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let stats = try source("ReFocus/Features/Stats/StatsView.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        settings.contains("\"Mac and iPhone\"") &&
            settings.contains("title: connectedDevicesOtherDeviceLabel") &&
            !settings.contains("title: \"Mac and iPhone pair\"") &&
            settings.contains("title: \"Connect Mac and iPhone\""),
        "Settings must use the plain Mac and iPhone relationship label in connected-device and setup surfaces."
    )

    try require(
            blocks.contains("return \"Saved sites on Mac and iPhone.\"") &&
            blocks.contains("return \"iPhone\"") &&
            blocks.contains("return \"Mac and iPhone\"") &&
            !blocks.contains("value: \"Mac and iPhone\"") &&
            !blocks.contains("private var appsScopeStrip: some View") &&
            !blocks.contains("private var sharedWebsiteBoundaryRow: some View") &&
            stats.contains("Sync Mac and iPhone") &&
            stats.contains("Activity on Mac and iPhone.") &&
            focus.contains("FocusIdleView(") &&
            !focus.contains("Saved for Mac and iPhone.") &&
            !focus.contains("Saved sites on Mac and iPhone.") &&
            !focus.contains("pairedDeviceStatusTitle"),
        "Primary Blocks, Activity, and Focus surfaces must use plain Mac and iPhone copy."
    )

    try require(
        developmentStatus.contains("Mac and iPhone Language Consistency") &&
            developmentStatus.contains("VerifyMacAndIPhoneLanguageContract.swift") &&
            designQA.contains("Mac and iPhone Language Consistency") &&
            mobbinReferences.contains("Mac and iPhone Language Consistency"),
        "Status, design QA, and Mobbin ledgers must record the Mac and iPhone language consistency pass."
    )

    print("Mac and iPhone language verified: active app source uses one plain relationship phrase and bans plus-sign cross-device copy.")
} catch {
    let message = "Mac and iPhone language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
