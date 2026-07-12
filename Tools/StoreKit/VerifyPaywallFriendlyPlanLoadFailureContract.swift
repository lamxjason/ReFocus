import Foundation

enum PaywallFriendlyPlanLoadFailureContractError: Error, CustomStringConvertible {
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
        throw PaywallFriendlyPlanLoadFailureContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PaywallFriendlyPlanLoadFailureContractError.missingContract(message)
    }
}

do {
    let premiumManager = try source("ReFocus/Core/Managers/PremiumManager.swift")
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        premiumManager.contains("purchaseError = \"Yearly plan did not load. Try again.\""),
        "PremiumManager must use buyer-facing plan-loading failure copy."
    )
    try require(
        !premiumManager.contains("Check StoreKit setup"),
        "PremiumManager must not expose StoreKit setup language in visible purchase errors."
    )
    try require(
        paywall.contains("Text(\"Yearly plan did not load\")") &&
            paywall.contains("Text(\"Try again to see the yearly plan.\")") &&
            paywall.contains("Text(productCatalogStatusText)") &&
            paywall.contains("\"Purchase error: \\(premiumManager.purchaseError ?? \"none\")\"") &&
            paywall.contains("\"Purchase detail: \\(premiumManager.purchaseSystemDetail ?? \"none\")\""),
        "Paywall must keep simple visible failure copy while preserving the raw purchase detail in the support report."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try require(
            ledger.contains("Paywall Friendly Plan Load Failure"),
            "All ledgers must record the buyer-facing plan-load failure copy pass."
        )
    }

    try require(
        mobbinReferences.contains("https://mobbin.com/screens/00d351a2-db6a-439e-a15e-c0af455d5041"),
        "Mobbin references must cite the billing/paywall failure reference used for this pass."
    )

    print("Paywall friendly plan-load failure verified: visible plan errors stay buyer-facing while support reports keep diagnostics.")
} catch {
    let message = "Paywall friendly plan-load failure verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
