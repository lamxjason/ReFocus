import Foundation

enum OpalCalmObjectIconOverflowContractError: Error, CustomStringConvertible {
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
        throw OpalCalmObjectIconOverflowContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw OpalCalmObjectIconOverflowContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw OpalCalmObjectIconOverflowContractError.violation("Could not find section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw OpalCalmObjectIconOverflowContractError.violation("Could not find section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let targetSummaryMark = try section(
        brandIcon,
        from: "struct ReFocusTargetSummaryMark: View",
        to: "struct ReFocusPresetPackMark: View"
    )
    let screenTimeIcon = try section(
        brandIcon,
        from: "struct ReFocusScreenTimeTargetIcon: View",
        to: "#endif"
    )

    for objectIconSection in [targetSummaryMark, screenTimeIcon] {
        try requireContains(
            objectIconSection,
            "HStack(spacing: max(3, size * 0.10))",
            "Object icon overflow must sit beside the icon as quiet metadata."
        )
        try requireContains(
            objectIconSection,
            ".foregroundStyle(DesignSystem.Colors.textMuted)",
            "Object icon overflow count must use muted text, not a product-color sticker."
        )
        try requireNotContains(
            objectIconSection,
            "Capsule(style: .continuous)\n                            .fill(tint)",
            "Object icon overflow count must not be pasted onto app/site artwork as a colored capsule."
        )
        try requireNotContains(
            objectIconSection,
            ".offset(x: size * 0.08",
            "Screen Time object overflow must not use a bottom-trailing sticker offset."
        )
        try requireNotContains(
            objectIconSection,
            ".offset(x: size * 0.12",
            "Summary object overflow must not use a bottom-trailing sticker offset."
        )
    }

    let ledgerNeedles = [
        "Opal Calm Object Icon Overflow",
        "only Opal and Calm wording/design language",
        "VerifyOpalCalmObjectIconOverflowContract.swift",
        "https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3",
        "https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58",
        "https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b",
        "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509"
    ]

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try requireContains(ledger, needle, "All ledgers must record the Opal/Calm object icon overflow pass.")
        }
    }

    try requireContains(physicalQA, "does **not** prove", "Physical QA must keep visual source proof separate from real device blocking proof.")

    print("Opal/Calm object icon overflow verified: native object icons stay unframed and overflow counts render as muted inline metadata.")
} catch {
    let message = "Opal/Calm object icon overflow verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
