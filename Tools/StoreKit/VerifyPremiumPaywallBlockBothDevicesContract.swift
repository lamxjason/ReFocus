import Foundation

enum PremiumPaywallBlockBothDevicesContractError: Error, CustomStringConvertible {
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
        throw PremiumPaywallBlockBothDevicesContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPaywallBlockBothDevicesContractError.violation(message)
    }
}

func requireOrder(_ source: String, _ tokens: [String], _ message: String) throws {
    var cursor = source.startIndex
    for token in tokens {
        guard let range = source.range(of: token, range: cursor..<source.endIndex) else {
            throw PremiumPaywallBlockBothDevicesContractError.violation(message)
        }
        cursor = range.upperBound
    }
}

func guardFileContains(_ guardFile: String, _ escapedNeedle: String) -> Bool {
    guardFile.contains(escapedNeedle) || guardFile.contains(escapedNeedle.replacingOccurrences(of: #"\""#, with: #"""#))
}

func guardFileRequiresOldSubtitle(_ guardFile: String) -> Bool {
    guardFile
        .split(separator: "\n")
        .contains { line in
            let text = String(line)
            guard text.contains("Saved sites on Mac and iPhone.") else { return false }

            if text.contains("requireContains(paywall") { return true }
            if text.contains("paywall.contains") && !text.contains("!paywall.contains") { return true }

            return false
        }
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let firstViewportContract = try source("Tools/StoreKit/VerifyPremiumPaywallFirstViewportCopyContract.swift")
    let annualCardContract = try source("Tools/StoreKit/VerifyPremiumAnnualCardScanCleanupContract.swift")
    let valueContract = try source("Tools/Release/VerifyPremiumPaywallValueContract.swift")
    let blockTogetherContract = try source("Tools/Release/VerifyBlockTogetherPaidPathPlainLanguageContract.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        paywall.contains(#"return "Block sites on Mac and iPhone""#) &&
            paywall.contains(#"return "Add sites once. Start Focus on Mac or iPhone.""#) &&
            paywall.contains(#"return "Add sites once. Use them on Mac and iPhone.""#) &&
            paywall.contains(#""Sites", "Add the pages you keep reopening.""#) &&
            paywall.contains(#""Devices", "Use them on Mac and iPhone.""#) &&
            paywall.contains(#""Focus", "Start Focus where you are.""#) &&
            paywall.contains(#".accessibilityLabel("Add sites once. Use them on Mac and iPhone. Start Focus.")"#),
        "Premium paywall must lead with a concrete block-both-devices outcome and a simple three-step value strip."
    )

    try requireOrder(
        paywall,
        [
            "private var premiumHeaderTitle: String",
            #"return "Block sites on Mac and iPhone""#,
            "private var premiumHeaderSubtitle: String",
            #"return "Add sites once. Start Focus on Mac or iPhone.""#,
            "private var annualPlanSummaryText: String",
            #"return "Add sites once. Use them on Mac and iPhone.""#,
            "struct PaywallValueStepList: View"
        ],
        "The first viewport must read as outcome, plan, then compact steps."
    )

    for staleCopy in [
        #"return "Saved sites on Mac and iPhone.""#,
        #"("Mac and iPhone", "Saved sites appear on both.")"#,
        #"return "Sign in once. Saved sites on Mac and iPhone.""#,
        #"return "Next: sign in on Mac and iPhone.""#,
        #"return "Saved sites on Mac and iPhone. Apps stay on \(currentDeviceName).""#,
        #"return "Mac and iPhone""#
    ] {
        try require(!paywall.contains(staleCopy), "Premium paywall must not keep abstract repeated device copy: \(staleCopy)")
    }

    let updatedGuardNeedles = [
        #"return \"Block sites on Mac and iPhone\""#,
        #"return \"Add sites once. Start Focus on Mac or iPhone.\""#,
        #"return \"Add sites once. Use them on Mac and iPhone.\""#,
        #"\"Sites\", \"Add the pages you keep reopening.\""#,
        #"\"Devices\", \"Use them on Mac and iPhone.\""#,
        #"\"Focus\", \"Start Focus where you are.\""#
    ]

    for guardFile in [firstViewportContract, annualCardContract, valueContract, blockTogetherContract] {
        for needle in updatedGuardNeedles {
            try require(guardFileContains(guardFile, needle), "Existing paywall guardrails must align to the tighter block-both-devices paywall. Missing: \(needle)")
        }
        try require(!guardFileRequiresOldSubtitle(guardFile), "Existing paywall guardrails must not keep the old repeated subtitle expectation.")
    }

    let ledgerNeedles = [
        "Premium Paywall Block Both Devices",
        "VerifyPremiumPaywallBlockBothDevicesContract.swift",
        "Block sites on Mac and iPhone",
        "Add sites once. Start Focus on Mac or iPhone.",
        "https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d",
        "https://mobbin.com/screens/10f69108-890c-47b1-8b41-26feee42d44b",
        "This pass does **not** prove"
    ]

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        for needle in ledgerNeedles {
            try require(ledger.contains(needle), "Ledgers must record the Mobbin-backed paywall block-both-devices pass. Missing: \(needle)")
        }
    }

    print("Premium paywall block-both-devices verified: first viewport leads with a concrete paid outcome, one sparse annual row, compact steps, Opal/Calm references, and physical-proof boundaries.")
} catch {
    let message = "Premium paywall block-both-devices verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
