import Foundation

enum VerificationError: Error, CustomStringConvertible {
    case missingFile(String)
    case invalidJSON(String)
    case missingProduct(String)
    case invalidField(product: String, field: String, expected: String, actual: String?)
    case missingSchemeStoreKitReference(String)
    case managerMismatch(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .invalidJSON(let path):
            return "Invalid JSON: \(path)"
        case .missingProduct(let productID):
            return "Missing StoreKit product: \(productID)"
        case .invalidField(let product, let field, let expected, let actual):
            return "\(product) has invalid \(field). Expected \(expected), got \(actual ?? "nil")"
        case .missingSchemeStoreKitReference(let path):
            return "ReFocus.xcscheme does not reference \(path)"
        case .managerMismatch(let message):
            return "PremiumManager product contract mismatch: \(message)"
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let storeKitPath = "ReFocus/StoreKit/ReFocus.storekit"
let storeKitURL = root.appendingPathComponent(storeKitPath)
let schemeURL = root.appendingPathComponent("ReFocus.xcodeproj/xcshareddata/xcschemes/ReFocus.xcscheme")
let premiumManagerURL = root.appendingPathComponent("ReFocus/Core/Managers/PremiumManager.swift")

guard FileManager.default.fileExists(atPath: storeKitURL.path) else {
    throw VerificationError.missingFile(storeKitPath)
}

guard FileManager.default.fileExists(atPath: schemeURL.path) else {
    throw VerificationError.missingFile("ReFocus.xcodeproj/xcshareddata/xcschemes/ReFocus.xcscheme")
}

guard FileManager.default.fileExists(atPath: premiumManagerURL.path) else {
    throw VerificationError.missingFile("ReFocus/Core/Managers/PremiumManager.swift")
}

let data = try Data(contentsOf: storeKitURL)
guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
    throw VerificationError.invalidJSON(storeKitPath)
}

let standaloneProducts = json["products"] as? [[String: Any]] ?? []
let groups = json["subscriptionGroups"] as? [[String: Any]] ?? []
let subscriptions = groups.flatMap { $0["subscriptions"] as? [[String: Any]] ?? [] }
let allProducts = standaloneProducts + subscriptions

func product(_ id: String) throws -> [String: Any] {
    guard let product = allProducts.first(where: { $0["productID"] as? String == id }) else {
        throw VerificationError.missingProduct(id)
    }
    return product
}

func require(_ product: [String: Any], id: String, field: String, equals expected: String) throws {
    let actual = product[field] as? String
    guard actual == expected else {
        throw VerificationError.invalidField(product: id, field: field, expected: expected, actual: actual)
    }
}

func localizedValue(_ field: String, for product: [String: Any]) -> String? {
    guard let localizations = product["localizations"] as? [[String: Any]],
          let english = localizations.first(where: { $0["locale"] as? String == "en_US" }) ?? localizations.first else {
        return nil
    }

    return english[field] as? String
}

func requireLocalization(_ product: [String: Any], id: String, field: String, equals expected: String) throws {
    let actual = localizedValue(field, for: product)
    guard actual == expected else {
        throw VerificationError.invalidField(product: id, field: "localizations.\(field)", expected: expected, actual: actual)
    }
}

func arrayBody(named name: String, in text: String) throws -> String {
    let pattern = #"static\s+let\s+\#(name)\s*=\s*\[(.*?)\]"#
    let regex = try NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators])
    let range = NSRange(text.startIndex..<text.endIndex, in: text)
    guard let match = regex.firstMatch(in: text, range: range),
          let bodyRange = Range(match.range(at: 1), in: text) else {
        throw VerificationError.managerMismatch("Missing static array \(name).")
    }
    return String(text[bodyRange])
}

func requireConstant(_ name: String, equals expected: String, in text: String) throws {
    let expectedSnippet = #"static let \#(name) = "\#(expected)""#
    guard text.contains(expectedSnippet) else {
        throw VerificationError.managerMismatch("\(name) must equal \(expected).")
    }
}

func requireArray(_ name: String, contains required: [String], excludes forbidden: [String], in text: String) throws {
    let body = try arrayBody(named: name, in: text)
    for symbol in required where !body.contains(symbol) {
        throw VerificationError.managerMismatch("\(name) must include \(symbol).")
    }
    for symbol in forbidden where body.contains(symbol) {
        throw VerificationError.managerMismatch("\(name) must not include \(symbol).")
    }
}

let yearlyID = "com.refocus.premium.yearly"
let monthlyID = "com.refocus.premium.monthly"
let emergencyExitID = "com.refocus.emergency.exit"

let yearly = try product(yearlyID)
try require(yearly, id: yearlyID, field: "displayPrice", equals: "99.00")
try require(yearly, id: yearlyID, field: "recurringSubscriptionPeriod", equals: "P1Y")
try require(yearly, id: yearlyID, field: "type", equals: "RecurringSubscription")
try requireLocalization(yearly, id: yearlyID, field: "description", equals: "Saved sites on Mac and iPhone.")

let monthly = try product(monthlyID)
try require(monthly, id: monthlyID, field: "displayPrice", equals: "12.99")
try require(monthly, id: monthlyID, field: "recurringSubscriptionPeriod", equals: "P1M")
try require(monthly, id: monthlyID, field: "type", equals: "RecurringSubscription")
try requireLocalization(monthly, id: monthlyID, field: "description", equals: "Saved sites on Mac and iPhone, billed monthly.")

let emergencyExit = try product(emergencyExitID)
try require(emergencyExit, id: emergencyExitID, field: "displayPrice", equals: "1.99")
try require(emergencyExit, id: emergencyExitID, field: "type", equals: "Consumable")

let premiumManager = try String(contentsOf: premiumManagerURL, encoding: .utf8)
try requireConstant("yearlyProductId", equals: yearlyID, in: premiumManager)
try requireConstant("monthlyProductId", equals: monthlyID, in: premiumManager)
try requireConstant("emergencyExitProductId", equals: emergencyExitID, in: premiumManager)
try requireArray(
    "subscriptionProductIds",
    contains: ["yearlyProductId", "monthlyProductId"],
    excludes: ["strictModeProductId", "legacyStrictModeProductId", "emergencyExitProductId"],
    in: premiumManager
)
try requireArray(
    "consumableProductIds",
    contains: ["emergencyExitProductId"],
    excludes: ["overridePack5ProductId", "monthlyProductId", "yearlyProductId"],
    in: premiumManager
)
try requireArray(
    "legacyPremiumProductIds",
    contains: ["legacyStrictModeProductId"],
    excludes: ["monthlyProductId", "yearlyProductId", "emergencyExitProductId"],
    in: premiumManager
)

let scheme = try String(contentsOf: schemeURL, encoding: .utf8)
guard scheme.contains("../\(storeKitPath)") else {
    throw VerificationError.missingSchemeStoreKitReference(storeKitPath)
}

print("StoreKit config verified: annual $99/year, monthly $12.99/month, saved-sites metadata, emergency exit $1.99, PremiumManager active product IDs, grandfathered entitlement IDs, and scheme linkage.")
