import Foundation

enum MacAppsPlainListContractError: Error, CustomStringConvertible {
    case missingFile(String)
    case violation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .violation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw MacAppsPlainListContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacAppsPlainListContractError.violation(message)
    }
}

func requireFile(_ path: String) throws {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path) else {
        throw MacAppsPlainListContractError.missingFile(path)
    }
}

do {
    let macApps = try source("ReFocus/Platform/macOS/MacAppsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let screenshot = "scratch/qa/mac-apps-plain-list-20260623/mac-apps-plain-list.png"
    try requireFile(screenshot)

    try require(
        macApps.contains("Text(\"Apps on Mac\")") &&
            macApps.contains("Apps are picked on Mac. Sites can appear on Mac and iPhone.") &&
            macApps.contains("let selectionLine = hasApps ?") &&
            macApps.contains("Text(selectionLine)") &&
            macApps.contains("Choose apps on Mac.") &&
            !macApps.contains("Click x") &&
            macApps.contains("MacAppIcon(") &&
            !macApps.contains("private var macAppsScopeStrip: some View") &&
            !macApps.contains("private func macAppScopePill") &&
            !macApps.contains("value: \"Mac\"") &&
            !macApps.contains("value: \"Mac and iPhone\""),
        "Mac Apps must stay a plain local app list: one header sentence, app rows, and no duplicate scope-strip chrome."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Mac Apps Plain List") &&
                ledger.contains("VerifyMacAppsPlainListContract.swift") &&
                ledger.contains("https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3") &&
                ledger.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
                ledger.contains(screenshot),
            "Design, status, Mobbin, and physical QA ledgers must record the Mac Apps plain-list pass with Mobbin references and screenshot evidence."
        )
    }

    try require(
        physicalQA.contains("signed macOS app-blocking proof") &&
            physicalQA.contains("does not prove"),
        "Physical QA must keep the signed macOS app-blocking proof boundary explicit."
    )

    print("Mac Apps plain list verified: duplicate scope-strip chrome is gone, app identity stays in rows, Mobbin evidence is ledgered, and physical blocking proof remains gated.")
} catch {
    let message = "Mac Apps plain list verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
