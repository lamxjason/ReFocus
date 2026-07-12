import Foundation

enum PackageManifestTestSurfaceError: Error, CustomStringConvertible {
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
        throw PackageManifestTestSurfaceError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PackageManifestTestSurfaceError.missingContract(message)
    }
}

func run() throws {
    let manifest = try source("Package.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    try require(
        !manifest.contains("supabase-swift") &&
            !manifest.contains("dependencies: [\n        // Supabase Swift SDK"),
        "Package.swift must not declare an unused Supabase package dependency for the model-only SwiftPM test target."
    )

    let expectedSources = [
        "BlockedWebsite.swift",
        "FocusSession.swift",
        "SafariContentBlockerRuleBuilder.swift",
        "WebsiteSyncMutationPlanner.swift"
    ]

    for source in expectedSources {
        try require(
            manifest.contains("\"\(source)\""),
            "Package.swift must keep the model/test source in the SwiftPM test surface: \(source)"
        )
    }

    let excludedModelFiles = [
        "AccountabilityPartner.swift",
        "DeviceInfo.swift",
        "FamilyGroup.swift",
        "FocusMode.swift",
        "FocusSchedule.swift",
        "HardModeConfig.swift",
        "LocalAppSelection.swift",
        "MotivationalQuotes.swift",
        "RegretWindow.swift",
        "SessionReview.swift",
        "SharedScheduleData.swift",
        "SharedTimerState.swift",
        "SocialModels.swift",
        "UnlockRequest.swift",
        "WebsitePresetPack.swift"
    ]

    for file in excludedModelFiles {
        try require(
            manifest.contains("\"\(file)\""),
            "Package.swift must explicitly exclude non-test-surface model files to avoid SwiftPM unhandled-file warnings: \(file)"
        )
    }

    try require(
        developmentStatus.contains("SwiftPM Test Surface Hygiene") &&
            developmentStatus.contains("VerifyPackageManifestTestSurfaceContract.swift") &&
            developmentStatus.contains("model-only SwiftPM test target"),
        "DEVELOPMENT_STATUS.md must record the SwiftPM package manifest warning cleanup and verifier."
    )

    print("Package manifest test surface verified: SwiftPM tests use a narrow model surface without unused dependencies or unhandled model-file warnings.")
}

do {
    try run()
} catch {
    let message = "Package manifest test surface verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
