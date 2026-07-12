import Foundation

enum MacNetworkFilterRuntimeDiagnosticContractError: Error, CustomStringConvertible {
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
        throw MacNetworkFilterRuntimeDiagnosticContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacNetworkFilterRuntimeDiagnosticContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

do {
    let diagnostic = try source("Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try requireContains(
        diagnostic,
        "let requireReady = arguments.contains(\"--require-ready\")",
        "The runtime diagnostic must support a CI-style --require-ready failure mode."
    )
    try requireContains(
        diagnostic,
        "codesignDetails(for: appURL)",
        "The runtime diagnostic must inspect the actual built app signature."
    )
    try requireContains(
        diagnostic,
        "embeddedNetworkFilterURL(in: appURL)",
        "The runtime diagnostic must inspect the embedded ReFocus Network Filter."
    )
    try requireContains(
        diagnostic,
        "Signature=adhoc",
        "The runtime diagnostic must reject ad-hoc signed Mac blocker builds."
    )
    try requireContains(
        diagnostic,
        "com.apple.developer.networking.networkextension",
        "The runtime diagnostic must require the signed Network Extension entitlement."
    )
    try requireContains(
        diagnostic,
        "group.com.refocus.shared",
        "The runtime diagnostic must require the signed App Group entitlement."
    )
    try requireContains(
        diagnostic,
        "pluginkit",
        "The runtime diagnostic must show whether macOS has registered the filter."
    )
    try requireContains(
        diagnostic,
        "NOT READY This build cannot block websites in Chrome/Safari yet.",
        "The runtime diagnostic must print a plain not-ready reason for the Tinder-style failure."
    )
    try requireContains(
        diagnostic,
        "if requireReady && !isReady",
        "The runtime diagnostic must fail when a caller requires blocking readiness."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(
            ledger,
            "Mac Network Filter Runtime Diagnostic",
            "All QA ledgers must record the Mac Network Filter runtime diagnostic."
        )
        try requireContains(
            ledger,
            "InspectMacNetworkFilterRuntime.swift",
            "All QA ledgers must cite the built-app runtime diagnostic script."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390",
        "Mobbin references must cite the Opal permission setup state used for this runtime-readiness guard."
    )

    print("Mac Network Filter runtime diagnostic verified: the built app and embedded filter are inspected before claiming Chrome/Safari website blocking.")
} catch {
    let message = "Mac Network Filter runtime diagnostic verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
