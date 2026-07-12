import Foundation

enum PremiumSetupTextFirstActionContractError: Error, CustomStringConvertible {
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
        throw PremiumSetupTextFirstActionContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumSetupTextFirstActionContractError.violation(message)
    }
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw PremiumSetupTextFirstActionContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw PremiumSetupTextFirstActionContractError.violation("Missing section end: \(end)")
    }
    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let setupAction = try section(
        paywall,
        from: "private var premiumSetupAction: some View",
        to: "private var isPremiumSetupComplete: Bool"
    )
    let setupDetails = try section(
        paywall,
        from: "private var premiumSetupDetailsDisclosure: some View",
        to: "private func premiumSetupStepRow"
    )

    try require(
        setupAction.contains("Text(isRetryingPremiumSetupSync ? \"Saving\" : \"Save on \\(currentDeviceName)\")") &&
            setupAction.contains("Text(premiumSetupNextActionTitle)") &&
            setupAction.contains("ProgressView()"),
        "Premium setup primary actions must stay text-first, with a spinner only while work is happening."
    )

    try require(
        !setupAction.contains("Image(systemName: ReFocusIconography.Premium.syncRetry)") &&
            !setupAction.contains("Image(systemName: premiumSetupNextActionIcon)") &&
            !paywall.contains("private var premiumSetupNextActionIcon: String"),
        "Premium setup primary actions must not bring back awkward decorative icons."
    )

    try require(
        setupDetails.contains("Text(\"What's included\")") &&
            setupDetails.contains("Text(premiumSetupDetailsSummary)") &&
            !setupDetails.contains("Image(systemName: ReFocusIconography.Premium.setupProof)"),
        "Collapsed Premium setup details must be a plain text row, not another icon badge."
    )

    try require(
        paywall.contains("premiumSetupStepRow(") &&
            paywall.contains("premiumProtectionSetupSection") &&
            paywall.contains("premiumSetupHandoffSection"),
        "Detailed setup rows can still use status icons, but only inside the collapsed checklist."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Premium Paid Path Opal Calm Simplification") &&
                ledger.contains("VerifyPremiumSetupTextFirstActionContract.swift"),
            "All ledgers must record the Mobbin-backed text-first Premium setup pass."
        )
    }

    try require(
        mobbinReferences.contains("https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978") &&
            mobbinReferences.contains("https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365") &&
            mobbinReferences.contains("https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c") &&
            mobbinReferences.contains("https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"),
        "Mobbin references must cite only Opal and Calm screens used for the text-first setup action."
    )

    try require(
        physicalQA.contains("This does not prove StoreKit sandbox purchase") &&
            physicalQA.contains("macOS Network Filter blocking") &&
            physicalQA.contains("live Mac/iPhone sync"),
        "Physical QA must keep this visual/copy pass separate from signed-device blocking proof."
    )

    print("Premium setup text-first action verified: active buyers see plain setup actions, no awkward primary-button icons, and deeper checklist icons stay collapsed.")
} catch {
    let message = "Premium setup text-first action verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
