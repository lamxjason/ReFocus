import Foundation

enum PremiumPaywallPlainValueStripError: Error, CustomStringConvertible {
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
        throw PremiumPaywallPlainValueStripError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPaywallPlainValueStripError.violation(message)
    }
}

func countOccurrences(of needle: String, in haystack: String) -> Int {
    haystack.components(separatedBy: needle).count - 1
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
            !paywall.contains("struct PaywallSyncValueStrip") &&
            !paywall.contains("Text(valueText)") &&
            !paywall.contains("Add sites once. They appear on Mac and iPhone.") &&
            paywall.contains("struct PaywallValueStepList: View") &&
            paywall.contains("Block sites on Mac and iPhone") &&
            paywall.contains("Add sites once. Use them on Mac and iPhone.") &&
            paywall.contains("Text(\"After purchase\")") &&
            paywall.contains("Saved sites work on Mac and iPhone. Apps stay on each device.") &&
            !paywall.contains("return \"Saved sites on Mac and iPhone.\"") &&
            !paywall.contains("private func valueColumn(") &&
            !paywall.contains("valueColumn(title:") &&
            !paywall.contains("Text(\"Saved sites\")") &&
            !paywall.contains("Text(\"Both devices\")") &&
            !paywall.contains("Text(\"Apps\")") &&
            !paywall.contains("Circle()\n                .fill(DesignSystem.Colors.accent)") &&
            !paywall.contains("Same sites on Mac and iPhone. Apps stay on each device") &&
            !paywall.contains("Choose apps separately") &&
            !paywall.contains("Same saved sites on Mac and iPhone") &&
            !paywall.contains("Add sites once for Mac and iPhone.") &&
            !paywall.contains("private var annualPlanValueStrip: some View") &&
            !paywall.contains("private func annualPlanValuePill(_ title: String) -> some View") &&
            !paywall.contains("annualPlanValuePill("),
        "Leftover unused PaywallSyncValueStrip stays deleted. Live Premium mounts PaywallValueStepList with one quiet buyer line and app-boundary copy tucked behind Help."
    )

    try require(
        !paywall.contains("private var annualPlanProofStrip: some View") &&
            !paywall.contains("private func premiumProofLine(icon: String, title: String) -> some View") &&
            !paywall.contains("private func productProofLine(icon: String, title: String) -> some View"),
        "Premium paywall must not keep the repeated proof-line helpers on the unpaid purchase decision."
    )

    try require(
        countOccurrences(of: "Text(\"Same sites on Mac and iPhone.\")", in: paywall) == 0 &&
            countOccurrences(of: "Apps stay private on each device.", in: paywall) == 0,
        "Premium paywall should avoid repeated proof bullets from the older paywall treatment."
    )

    try require(
        paywall.contains("premiumPurchaseNextStepPreviewText") &&
            paywall.contains("return \"Billed monthly.\"") &&
            !paywall.contains("One saved list. Blocking turns on per device.") &&
            !paywall.contains("Same saved sites. Blocking turns on per device."),
        "Premium paywall must keep a plain App Store billing note without turning the buyer decision into setup instructions."
    )

    try require(
        mobbinReferences.contains("Premium Paywall Quiet Annual Decision") &&
            mobbinReferences.contains("https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518") &&
            mobbinReferences.contains("https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9") &&
            mobbinReferences.contains("https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c") &&
            mobbinReferences.contains("https://mobbin.com/screens/a9a819be-799d-43a2-99c0-4c0c1e3c14ac"),
        "Mobbin references must record only Opal and Calm screens used for this quiet annual decision."
    )

    for ledger in [designQA, developmentStatus, physicalQA] {
        try require(
            ledger.contains("Premium Paywall Quiet Annual Decision") &&
                ledger.contains("VerifyPremiumPaywallPlainValueStripContract.swift"),
            "Design, development, and physical QA ledgers must record the quiet annual decision pass."
        )
    }

    try require(
        physicalQA.contains("This is source/design proof only") &&
            physicalQA.contains("real Chrome/Safari blocking"),
        "Physical QA must preserve the runtime proof boundary for this visual/copy pass."
    )

    print("Premium paywall quiet annual decision verified: unpaid buyer decision uses one quiet value line, no repeated proof-line stack, Mobbin references, and honest physical-proof boundary.")
} catch {
    let message = "Premium paywall plain value strip verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
