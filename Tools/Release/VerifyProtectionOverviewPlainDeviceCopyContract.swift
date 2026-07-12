import Foundation

enum ProtectionOverviewPlainDeviceCopyError: Error, CustomStringConvertible {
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
        throw ProtectionOverviewPlainDeviceCopyError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ProtectionOverviewPlainDeviceCopyError.violation(message)
    }
}

do {
    let blocks = try source("ReFocus/Features/Apps/BlocksOverviewView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        blocks.contains(".foregroundStyle(statusColor)") &&
            !blocks.contains("Capsule().fill(statusColor.opacity(0.10))") &&
            !blocks.contains("Capsule().strokeBorder(statusColor.opacity(0.18), lineWidth: 1)"),
        "Blocks overview status labels must keep state color without restoring the old filled or outlined chip chrome."
    )

    try require(
        blocks.contains("private var openPairedDeviceTitle: String") &&
            blocks.contains("\"Open \\(pairedDeviceName)\"") &&
            blocks.contains("private var pairedDeviceName: String") &&
            blocks.contains("return \"Mac\"") &&
            blocks.contains("return \"iPhone\"") &&
            blocks.contains("return \"device\""),
        "Blocks overview must name the paired platform where Swift can know it, with a simple generic fallback only for unknown platforms."
    )

    try require(
        !blocks.contains("return \"Open other device\"") &&
            !blocks.contains("return \"Open the other device.\"") &&
            !blocks.contains("then open the other device") &&
            !blocks.contains("Open ReFocus on the other device"),
        "Blocks overview must not regress to generic other-device commands in user-facing copy."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences] {
        try require(
            ledger.contains("Protection Overview Plain Device Copy") &&
                ledger.contains("VerifyProtectionOverviewPlainDeviceCopyContract.swift") &&
                ledger.contains("https://mobbin.com/screens/38aa8ad4-5249-41ef-9aa4-b79c0782c2ed") &&
                ledger.contains("https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2"),
            "Design, development, and Mobbin ledgers must record the plain device-copy/status-chip pass with fresh references."
        )
    }

    print("Protection overview plain device copy verified: status chips carry state color without extra outline chrome, and paired-device actions name Mac or iPhone.")
} catch {
    let message = "Protection overview plain device-copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
