import Foundation

enum HardModeCommitmentTrustError: Error, CustomStringConvertible {
    case missingFile(String)
    case contractViolation(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .contractViolation(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw HardModeCommitmentTrustError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw HardModeCommitmentTrustError.contractViolation(message)
    }
}

func requireAbsent(_ source: String, _ forbidden: [String], _ message: String) throws {
    let hits = forbidden.filter { source.localizedCaseInsensitiveContains($0) }
    try require(hits.isEmpty, "\(message) Found: \(hits.joined(separator: ", "))")
}

let config = try source("ReFocus/Core/Models/HardModeConfig.swift")
let manager = try source("ReFocus/Core/Managers/HardModeManager.swift")
let settings = try source("ReFocus/Features/HardMode/HardModeSettingsView.swift")
let exitView = try source("ReFocus/Features/HardMode/EmergencyExitView.swift")
let storeKit = try source("ReFocus/StoreKit/ReFocus.storekit")
let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

try require(
    config.contains("static let emergencyExitPriceAmount: Decimal = 1.99") &&
        config.contains("return Self.emergencyExitPriceAmount") &&
        config.contains("purchaseAmount: Decimal = 1.99"),
    "StrictModeConfig must align emergency-exit display math with the StoreKit $1.99 consumable."
)

try requireAbsent(
    config,
    ["maxPriceAmount", "priceMultiplier", "nextExitPrice", "doubles", "$50", "escalating"],
    "Hard Mode config must not keep punitive price-escalation mechanics."
)

try require(
    storeKit.contains("com.refocus.emergency.exit") &&
        storeKit.contains(#""displayPrice" : "1.99""#),
    "StoreKit must keep the emergency-exit product as the fixed $1.99 consumable."
)

try require(
    manager.contains("fixed emergency exit") &&
        manager.contains("currentPrice: config.currentExitPriceFormatted"),
    "HardModeManager should describe emergency exit as a fixed safety valve and keep using the shared formatted price."
)

try require(
    settings.contains("Lock summary") &&
        settings.contains("Fixed $1.99 exit") &&
        settings.contains("No price escalation") &&
        settings.contains("Same purchase every time"),
    "HardMode settings must present a calm commitment receipt with fixed-price trust copy."
)

try requireAbsent(
    settings,
    ["EXIT PRICING", "Price doubles", "max $50", "Resets to $2", "PRO users can pay"],
    "HardMode settings must remove punitive or mismatched pricing copy."
)

try require(
    exitView.contains(#"fixed \(exitPrice) emergency exit"#) &&
        exitView.contains(#"Pay \(exitPrice) to Exit"#) &&
        exitView.contains("Fixed price. No escalation.") &&
        exitView.contains("Keep Focusing"),
    "EmergencyExitView must keep focusing primary and make the fixed-price exit explicit."
)

try requireAbsent(
    exitView,
    ["escalationBadge", "monthlyResetBadge", "Price increases", "Price resets", "after this exit"],
    "EmergencyExitView must not show escalating-price or monthly-reset warnings."
)

try require(
    productPrinciples.contains("Hard Mode Commitment Trust") &&
        productPrinciples.contains("fixed $1.99 emergency exit") &&
        productPrinciples.contains("no price escalation"),
    "PRODUCT_PRINCIPLES.md must record the fixed-price Hard Mode trust boundary."
)

try require(
    developmentStatus.contains("Hard Mode Commitment Trust") &&
        developmentStatus.contains("fixed $1.99 emergency exit") &&
        developmentStatus.contains("VerifyHardModeCommitmentTrustContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Hard Mode commitment trust pass."
)

try require(
    designQA.contains("Hard Mode Commitment Trust") &&
        designQA.contains("fixed-price emergency exit") &&
        designQA.contains("VerifyHardModeCommitmentTrustContract.swift"),
    "DESIGN_QA.md must record the Hard Mode trust QA decision."
)

try require(
    mobbinReferences.contains("Hard Mode Commitment Trust") &&
        mobbinReferences.contains("Opal") &&
        mobbinReferences.contains("Forest") &&
        mobbinReferences.contains("fixed emergency exit"),
    "MOBBIN_REFERENCES.md must tie the Hard Mode trust pass to the existing stop/strict-session references."
)

print("Hard Mode commitment trust verified: fixed $1.99 emergency exit, no punitive escalation copy, and ledgers updated.")
