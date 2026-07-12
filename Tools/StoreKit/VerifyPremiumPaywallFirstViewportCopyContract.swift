import Foundation

enum PremiumPaywallFirstViewportCopyContractError: Error, CustomStringConvertible {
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
        throw PremiumPaywallFirstViewportCopyContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPaywallFirstViewportCopyContractError.violation(message)
    }
}

func countOccurrences(of needle: String, in haystack: String) -> Int {
    haystack.components(separatedBy: needle).count - 1
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
            paywall.contains("return \"Block sites on Mac and iPhone\"") &&
            paywall.contains("return \"Add sites once. Start Focus on Mac or iPhone.\"") &&
            paywall.contains("return \"Add sites once. Use them on Mac and iPhone.\"") &&
            paywall.contains("struct PaywallValueStepList: View") &&
            paywall.contains("PaywallValueStepList()") &&
            paywall.contains("\"Sites\", \"Add the pages you keep reopening.\"") &&
            paywall.contains("\"Devices\", \"Use them on Mac and iPhone.\"") &&
            paywall.contains("\"Focus\", \"Start Focus where you are.\"") &&
            paywall.contains("Add sites once. They appear on Mac and iPhone.") &&
            paywall.contains("Saved sites work on Mac and iPhone. Apps stay on each device.") &&
            !paywall.contains("return \"\\(savedWebsiteCountText) included.\"") &&
            !paywall.contains("will block on Mac and iPhone") &&
            countOccurrences(of: "Same sites on Mac and iPhone. Pick locally", in: paywall) == 0,
        "Premium paywall must use one full blocker promise, a short price line, a capacity-based annual summary, and one compact app-boundary line."
    )

    for staleCopy in [
        "Keep your saved sites on Mac and iPhone",
        "Add sites once for Mac and iPhone.",
        "Use your \\(savedWebsiteCountText) on Mac and iPhone.",
        "Websites sync on Mac and iPhone. Apps stay on each device.",
        "Same sites on Mac and iPhone. Pick locally",
        "Same saved sites on Mac and iPhone",
        "ready for Mac and iPhone",
        "$99/year. Add sites once.",
        "$99/year for your saved sites.",
        "One website list.",
        "return \"Saved sites on Mac and iPhone.\"",
        "(\"Mac and iPhone\", \"Saved sites appear on both.\")"
    ] {
        try require(
            !paywall.contains(staleCopy),
            "Premium paywall must not repeat the old first-viewport copy: \(staleCopy)"
        )
    }

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Premium Paywall First-Viewport Copy") &&
                ledger.contains("VerifyPremiumPaywallFirstViewportCopyContract.swift") &&
                ledger.contains("https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d") &&
                ledger.contains("https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518") &&
                ledger.contains("https://mobbin.com/screens/aa96680a-12b9-4449-9a64-d8f4a162fba0"),
            "Design/status/Mobbin/physical ledgers must record the Mobbin-backed paywall first-viewport copy pass."
        )
    }

    print("Premium paywall first-viewport copy verified: buyers see one blocker promise, one short price line, one capacity-based annual summary, and a compact app-boundary line.")
} catch {
    let message = "Premium paywall first-viewport copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
