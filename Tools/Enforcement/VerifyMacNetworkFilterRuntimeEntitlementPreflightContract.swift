import Foundation

enum MacNetworkFilterRuntimeEntitlementPreflightError: Error, CustomStringConvertible {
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
        throw MacNetworkFilterRuntimeEntitlementPreflightError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacNetworkFilterRuntimeEntitlementPreflightError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = text.range(of: first),
          let secondRange = text.range(of: second) else {
        throw MacNetworkFilterRuntimeEntitlementPreflightError.missingContract(message)
    }

    try require(firstRange.lowerBound < secondRange.lowerBound, message)
}

do {
    let manager = try source("ReFocus/Platform/macOS/NetworkExtensionManager.swift")
    let macWebsites = try source("ReFocus/Platform/macOS/MacWebsitesView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(manager, "import Security", "NetworkExtensionManager must inspect the running app's signed entitlements before offering Mac website blocking.")
    try requireContains(manager, "@Published private(set) var hasRequiredBlockingEntitlements: Bool = false", "NetworkExtensionManager must publish whether this build can actually activate Mac website blocking.")
    try requireContains(manager, "SecTaskCopyValueForEntitlement", "Runtime entitlement checks must use the signed process entitlements, not project-file assumptions.")
    try requireContains(manager, "com.apple.developer.networking.networkextension", "Runtime preflight must check the Network Extension entitlement.")
    try requireContains(manager, "com.apple.security.application-groups", "Runtime preflight must check the App Group entitlement.")
    try requireContains(manager, "NetworkExtensionError.missingRuntimeEntitlements", "Missing signed entitlements must produce a first-class activation failure.")
    try requireOrder(
        manager,
        "refreshRuntimeEntitlementStatus()",
        "guard hasRequiredBlockingEntitlements else",
        "The enable path must refresh runtime entitlement state before attempting to save policy or enable the filter."
    )
    try requireOrder(
        manager,
        "guard hasRequiredBlockingEntitlements else",
        "guard saveDomainsToAppGroup(domains, blockingIsActive: blockingIsActive)",
        "The enable path must fail fast on unsigned builds before writing a fake website policy."
    )
    try requireContains(
        manager,
        "if !hasRequiredBlockingEntitlements {\n            return true\n        }",
        "Unsigned or ad-hoc builds must show the signed-app-needed state before the user taps Turn on."
    )

    try requireContains(
        macWebsites,
        "if macBlockingNeedsSignedBuild { return \"Set up Mac\" }",
        "Mac Websites setup title must lead with the setup action before a failed activation attempt."
    )
    try requireContains(
        macWebsites,
        "if !networkManager.hasRequiredBlockingEntitlements { return macSignedBuildFixDetail }",
        "Mac Websites setup detail must avoid entitlement jargon and explain the signed ReFocus requirement before a failed activation attempt."
    )
    try requireContains(
        macWebsites,
        "return \"Chrome still opens.\"",
        "Mac Websites signed-build helper must preserve the plain browser outcome before Set up Mac is copied."
    )
    try requireContains(
        macWebsites,
        "if !networkManager.hasRequiredBlockingEntitlements { return \"Set up Mac\" }",
        "Mac Websites primary proof action must not offer a fake Turn on action from an unsigned build."
    )
    try requireContains(
        macWebsites,
        "Task { @MainActor in\n            await networkManager.loadFilterConfiguration()",
        "Mac Websites saved-site test action must refresh live filter state before trusting the in-app enabled flag."
    )
    try requireOrder(
        macWebsites,
        "await networkManager.loadFilterConfiguration()",
        "guard !macBlockingNeedsSignedBuild else",
        "Mac Websites saved-site test action must refresh live filter state before routing unsigned builds."
    )
    try requireContains(
        macWebsites,
        "openProtectionDiagnosticsFromPreset()",
        "Mac Websites saved-site test action must route unsigned builds to setup diagnostics instead of opening a browser."
    )
    try requireContains(
        macFocus,
        "networkManager.activationFailureNeedsSignedBuild",
        "Mac Focus must keep using the shared runtime signed-build gate."
    )
    try requireContains(
        macFocus,
        "if needsMacWebsiteBlockingSetup && macBlockingNeedsSignedBuild {\n            return \"Set up Mac\"\n        }",
        "Mac Focus primary action must show one short Mac fix instead of a fake Start Focus action when signing prevents blocking."
    )

    try requireContains(developmentStatus, "Mac Runtime Entitlement Preflight", "DEVELOPMENT_STATUS.md must record the runtime entitlement preflight fix.")
    try requireContains(designQA, "Mac Runtime Entitlement Preflight", "DESIGN_QA.md must record the runtime entitlement preflight UX check.")
    try requireContains(physicalQA, "Mac Runtime Entitlement Preflight", "PHYSICAL_DEVICE_QA.md must preserve the source/build vs physical-proof boundary.")
    try requireContains(mobbinReferences, "Mac Runtime Entitlement Preflight", "MOBBIN_REFERENCES.md must record the Mobbin references used for this state.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/c38899b1-41fd-44b9-a668-133a77a76368", "Mobbin references must cite the Opal setup-state reference used for this preflight.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2", "Mobbin references must cite the WhatsApp linked-devices reference used for this preflight.")

    print("Mac runtime entitlement preflight verified: ad-hoc Mac builds show signed-app-needed before offering website blocking, while signed builds keep the guarded Network Filter path.")
} catch {
    let message = "Mac runtime entitlement preflight verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
