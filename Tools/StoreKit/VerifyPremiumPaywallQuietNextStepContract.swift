import Foundation

enum PremiumPaywallQuietNextStepError: Error, CustomStringConvertible {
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
        throw PremiumPaywallQuietNextStepError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPaywallQuietNextStepError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw PremiumPaywallQuietNextStepError.violation("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw PremiumPaywallQuietNextStepError.violation("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let nextStepPreview = try section(
        paywall,
        from: "private var premiumPurchaseNextStepPreview: some View",
        to: "private var productsUnavailableSection: some View"
    )

    try require(
        nextStepPreview.contains("ViewThatFits(in: .horizontal)") &&
            nextStepPreview.contains("HStack(alignment: .firstTextBaseline") &&
            nextStepPreview.contains("Text(\"App Store\")") &&
            nextStepPreview.contains("Text(premiumPurchaseNextStepPreviewText)") &&
            nextStepPreview.contains(".padding(.horizontal, 2)") &&
            nextStepPreview.contains(".minimumScaleFactor(0.82)"),
        "Premium paywall next-step copy must be a quiet inline note with a stacked fallback, not a separate proof card."
    )

    try require(
        !nextStepPreview.contains("RoundedRectangle(cornerRadius: DesignSystem.Radius.md)") &&
            !nextStepPreview.contains(".fill(DesignSystem.Colors.backgroundSubtle)") &&
            !nextStepPreview.contains(".padding(DesignSystem.Spacing.sm)"),
        "Premium paywall next-step copy must not render as a boxed setup card under the plan action."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Premium Paywall Quiet Next Step") &&
                ledger.contains("VerifyPremiumPaywallQuietNextStepContract.swift") &&
                ledger.contains("https://mobbin.com/screens/4b7d0e28-eee4-4411-9693-3080587b5da5") &&
                ledger.contains("https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d") &&
                ledger.contains("https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518"),
            "All QA ledgers must record the quiet paywall next-step pass with fresh Opal references."
        )
    }

    print("Premium paywall quiet next step verified: the post-purchase note stays inline and does not compete with Subscribe.")
} catch {
    let message = "Premium paywall quiet next-step verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
