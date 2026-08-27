import Foundation

enum OnboardingWebsitePresetPacksVerificationError: Error, CustomStringConvertible {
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
        throw OnboardingWebsitePresetPacksVerificationError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OnboardingWebsitePresetPacksVerificationError.missingContract(message)
    }
}

func run() throws {
    let ios = try source("ReFocus/Features/Onboarding/OnboardingFlowView.swift")
    let mac = try source("ReFocus/Features/Onboarding/MacOnboardingView.swift")

    for (name, text) in [("iOS", ios), ("Mac", mac)] {
        try require(
            text.contains("OnboardingBlockerIdentityCatalog") &&
                text.contains("websiteSyncManager.addWebsite") &&
                !text.contains("WebsitePresetPack") &&
                !text.contains("starterPacks") &&
                !text.contains("onboardingWebsitePresetPacksSection") &&
                !text.contains("macOnboardingWebsitePresetPacksSection"),
            "\(name) first-run must add sites through identity chips or typed add, not leftover packs."
        )
    }
}

do {
    try run()
    print("Onboarding website preset packs verified: live first-run has no starter packs.")
} catch {
    let message = "Onboarding website preset packs verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
