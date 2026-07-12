import Foundation

enum PremiumPurchaseFailurePlainCopyError: Error, CustomStringConvertible {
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
        throw PremiumPurchaseFailurePlainCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPurchaseFailurePlainCopyError.missingContract(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw PremiumPurchaseFailurePlainCopyError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw PremiumPurchaseFailurePlainCopyError.missingContract("Missing section end after \(start): \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

let premiumManager = try source("ReFocus/Core/Managers/PremiumManager.swift")
let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
let failureRecoveryContract = try source("Tools/StoreKit/VerifyPaywallStoreKitFailureRecoveryContract.swift")
let friendlyPlanLoadContract = try source("Tools/StoreKit/VerifyPaywallFriendlyPlanLoadFailureContract.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

try require(
    premiumManager.contains("@Published private(set) var purchaseError: String?") &&
        premiumManager.contains("@Published private(set) var purchaseSystemDetail: String?"),
    "PremiumManager must keep a friendly visible purchase error and a separate support-only system detail."
)

let purchaseFlow = try section(
    premiumManager,
    from: "func purchase(_ product: Product) async -> Bool",
    to: "@discardableResult"
)
try require(
    purchaseFlow.contains("purchaseSystemDetail = nil") &&
        purchaseFlow.contains("purchaseSystemDetail = error.localizedDescription") &&
        purchaseFlow.contains("purchaseError = \"Purchase did not finish. Try again or restore.\"") &&
        !purchaseFlow.contains("purchaseError = error.localizedDescription"),
    "Failed StoreKit purchases must not expose raw localizedDescription copy in the visible paywall."
)

let restoreFlow = try section(
    premiumManager,
    from: "func restorePurchases() async -> Bool",
    to: "/// Activate the cross-device sync"
)
try require(
    restoreFlow.contains("purchaseSystemDetail = nil") &&
        restoreFlow.contains("purchaseSystemDetail = error.localizedDescription") &&
        restoreFlow.contains("purchaseError = \"Could not check your purchase. Try again.\"") &&
        !restoreFlow.contains("Failed to restore purchases:"),
    "Restore failures must stay plain on-screen while keeping the App Store detail for support."
)

try require(
    paywall.contains("purchaseErrorSection(error)") &&
        paywall.contains("private func purchaseErrorSection(_ message: String) -> some View") &&
        paywall.contains("Text(\"Subscription\")") &&
        paywall.contains("Text(message)") &&
        paywall.contains("\"Purchase detail: \\(premiumManager.purchaseSystemDetail ?? \"none\")\""),
    "Premium paywall must show a calm purchase-help row and put system detail only in the support report."
)

for contract in [failureRecoveryContract, friendlyPlanLoadContract] {
    try require(
        contract.contains("purchaseSystemDetail") ||
            !contract.contains("\"Purchase error: \\(premiumManager.purchaseError ?? \"none\")\""),
        "Adjacent StoreKit failure contracts must include system-detail reporting or stop treating the visible error as the only diagnostic."
    )
}

for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
    try require(
        ledger.contains("Premium Purchase Failure Plain Copy"),
        "Ledgers must record the Premium purchase failure plain-copy audit."
    )
}

try require(
        mobbinReferences.contains("https://mobbin.com/screens/ec638378-159b-4234-8e0c-e6e1db7fe5f9") &&
        mobbinReferences.contains("https://mobbin.com/screens/5097c3fe-ae25-40af-bd42-c5bba3d92215") &&
        mobbinReferences.contains("https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509"),
    "Mobbin references must cite the fresh Opal and Calm subscription/settings references for this pass."
)

print("Premium purchase failure plain copy verified: visible errors stay friendly, raw StoreKit details stay support-only, and Mobbin references are ledgered.")
