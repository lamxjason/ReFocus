import Foundation

enum MacDebugBlockingEntitlementsContractError: Error, CustomStringConvertible {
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
        throw MacDebugBlockingEntitlementsContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacDebugBlockingEntitlementsContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), message)
}

do {
    let debugEntitlements = try source("ReFocus/ReFocus-macOS.entitlements")
    let productionEntitlements = try source("ReFocus/ReFocus-macOS-production.entitlements")
    let filterEntitlements = try source("ReFocusNetworkFilter/ReFocusNetworkFilter.entitlements")
    let project = try source("ReFocus.xcodeproj/project.pbxproj")
    let entitlementVerifier = try source("Tools/Entitlements/VerifyEntitlements.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for file in [debugEntitlements, productionEntitlements, filterEntitlements] {
        try requireContains(
            file,
            "com.apple.developer.networking.networkextension",
            "Mac app and Network Filter entitlement files must carry the Network Extension capability."
        )
        try requireContains(
            file,
            "content-filter-provider",
            "Mac app and Network Filter entitlement files must request the content-filter provider capability."
        )
        try requireContains(
            file,
            "group.com.refocus.shared",
            "Mac app and Network Filter entitlement files must share the App Group used for blocked domains."
        )
    }

    try requireContains(
        debugEntitlements,
        "com.apple.developer.applesignin",
        "Mac Debug must keep Sign in with Apple so paid Mac+iPhone sync is testable from local signed builds."
    )
    try requireContains(
        project,
        "\"CODE_SIGN_ENTITLEMENTS[sdk=macosx*]\" = \"ReFocus/ReFocus-macOS.entitlements\";",
        "Mac Debug must keep an explicit entitlement file instead of drifting to an unentitled local app."
    )
    try requireContains(
        project,
        "\"ENABLE_APP_SANDBOX[sdk=macosx*]\" = YES;",
        "Mac Debug must keep the sandbox aligned with Network Extension/App Group runtime requirements."
    )
    try requireNotContains(
        project,
        "\"CODE_SIGN_IDENTITY[sdk=macosx*]\" = \"-\";",
        "Mac Debug must not force ad-hoc signing for a build that is expected to enable a Network Filter."
    )
    try requireNotContains(
        project,
        "\"ENABLE_APP_SANDBOX[sdk=macosx*]\" = NO;",
        "Mac Debug must not disable the sandbox while presenting website blocking as available."
    )
    try requireContains(
        entitlementVerifier,
        "macOS Debug and Release blocking-capable entitlements",
        "The shared entitlement verifier must explain that Debug is now blocking-capable, not debug-safe only."
    )

    try requireContains(developmentStatus, "Mac Debug Blocking Entitlements", "DEVELOPMENT_STATUS.md must record this blocker entitlement fix.")
    try requireContains(designQA, "Mac Debug Blocking Entitlements", "DESIGN_QA.md must record this blocker entitlement fix.")
    try requireContains(mobbinReferences, "Mac Debug Blocking Entitlements", "MOBBIN_REFERENCES.md must record the Mobbin setup-state reference for this fix.")
    try requireContains(physicalQA, "Mac Debug Blocking Entitlements", "PHYSICAL_DEVICE_QA.md must preserve the signed-runtime proof boundary for this fix.")
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/4aaa3151-44d3-48ad-a506-2a493cdced98",
        "Mobbin references must cite the setup-state reference used for this entitlement fix."
    )

    print("Mac Debug blocking entitlements verified: local Mac builds are no longer mapped to unprivileged entitlements while showing website blocking, and QA ledgers preserve signed-runtime proof boundaries.")
} catch {
    let message = "Mac Debug blocking entitlements verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
