import Foundation

enum MacNetworkFilterDebugEntitlementsContractError: Error, CustomStringConvertible {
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
        throw MacNetworkFilterDebugEntitlementsContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacNetworkFilterDebugEntitlementsContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), message)
}

func block(in text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start),
          let endRange = text[startRange.upperBound...].range(of: end) else {
        throw MacNetworkFilterDebugEntitlementsContractError.missingContract("Could not isolate project block from \(start) to \(end).")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let project = try source("ReFocus.xcodeproj/project.pbxproj")
    let verifier = try source("Tools/Entitlements/VerifyEntitlements.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let filterDebug = try block(
        in: project,
        from: "NF00100D000000000000001A /* Debug */ = {",
        to: "NF00100E000000000000001A /* Release */ = {"
    )

    try requireContains(
        filterDebug,
        "CODE_SIGN_ENTITLEMENTS = ReFocusNetworkFilter/ReFocusNetworkFilter.entitlements;",
        "Network Filter Debug target must use the same entitlement file as Release."
    )
    try requireNotContains(
        filterDebug,
        "CODE_SIGN_IDENTITY = \"-\";",
        "Network Filter Debug target must not force ad-hoc signing when it needs content-filter entitlements."
    )
    try requireContains(
        verifier,
        "ReFocusNetworkFilter Debug and Release must both use",
        "The shared entitlement verifier must guard both Network Filter build configurations."
    )
    try requireContains(
        verifier,
        "CODE_SIGN_IDENTITY = \\\"-\\\";",
        "The shared entitlement verifier must reject generic ad-hoc signing overrides."
    )

    try requireContains(developmentStatus, "Network Filter Debug Entitlements", "DEVELOPMENT_STATUS.md must record this filter-target signing fix.")
    try requireContains(designQA, "Network Filter Debug Entitlements", "DESIGN_QA.md must record this filter-target signing fix.")
    try requireContains(mobbinReferences, "Network Filter Debug Entitlements", "MOBBIN_REFERENCES.md must record the Mobbin setup-state reference for this fix.")
    try requireContains(physicalQA, "Network Filter Debug Entitlements", "PHYSICAL_DEVICE_QA.md must preserve the signed-runtime proof boundary for this fix.")
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/0185b47e-8a22-4611-bef0-6521895b4075",
        "Mobbin references must cite the Opal setup-state reference used for this filter-target fix."
    )

    print("Network Filter Debug entitlements verified: the embedded macOS filter provider Debug target carries its content-filter/App Group entitlements and does not force ad-hoc signing.")
} catch {
    let message = "Network Filter Debug entitlements verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
