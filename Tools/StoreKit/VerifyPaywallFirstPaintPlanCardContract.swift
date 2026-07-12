import Foundation

enum PaywallFirstPaintPlanCardContractError: Error, CustomStringConvertible {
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
        throw PaywallFirstPaintPlanCardContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PaywallFirstPaintPlanCardContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PaywallFirstPaintPlanCardContractError.violation(message)
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw PaywallFirstPaintPlanCardContractError.violation("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw PaywallFirstPaintPlanCardContractError.violation("Missing section end after \(startToken): \(endToken)")
    }
    return String(source[start.lowerBound..<end.lowerBound])
}

let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
let screenshotPath = "scratch/qa/paywall-first-paint-plan-card-20260622/iphone17-paywall-unpaid.png"

let body = try section(paywall, from: "var body: some View", to: "// MARK: - Header")
let loadingSection = try section(paywall, from: "private var productsLoadingSection: some View", to: "private var productsUnavailableSection: some View")
let unavailableSection = try section(paywall, from: "private var productsUnavailableSection: some View", to: "private func productsFallbackSection")
let fallbackSection = try section(paywall, from: "private func productsFallbackSection(isLoading: Bool) -> some View", to: "private var premiumPrimaryActionFill")
let planHeader = try section(paywall, from: "private var planHeaderRow: some View", to: "private var annualPlanSummaryText")

try requireFile(screenshotPath)

try require(
    body.contains("} else if premiumManager.isLoading {\n                            productsLoadingSection") &&
        !body.contains("} else if premiumManager.isLoading {\n                            ProgressView()"),
    "The unpaid paywall first paint must route loading through the annual plan card, not a spinner-only body branch."
)

try require(
    loadingSection.contains("productsFallbackSection(isLoading: true)") &&
        unavailableSection.contains("productsFallbackSection(isLoading: false)"),
    "Loading and unavailable StoreKit states must share the same buyer-facing annual plan card shell."
)

try require(
    planHeader.contains("Text(\"Annual\")") &&
        planHeader.contains("Text(\"$99/year\")") &&
        planHeader.contains("Text(annualPlanSummaryText)") &&
        fallbackSection.contains("planHeaderRow") &&
        fallbackSection.contains("Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")") &&
        fallbackSection.contains("if isLoading {") &&
        fallbackSection.contains("ProgressView()") &&
        fallbackSection.contains(".disabled(isLoading)") &&
        fallbackSection.contains(".accessibilityValue(isLoading ? \"Loading Apple subscription\" : \"Available\")") &&
        fallbackSection.contains("PaywallValueStepList") &&
        fallbackSection.contains("premiumPurchaseNextStepPreview"),
    "The StoreKit loading card must show annual value, price, one $99/year plan action, inline loading, and the next step."
)

try require(
    !fallbackSection.contains("Text(\"Load Plan\")") &&
        !fallbackSection.contains("Text(\"Loading\")") &&
        !fallbackSection.contains("Having trouble?"),
    "The first-paywall scan must stay buyer-facing and avoid debug-like loading language."
)

for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
    try require(
        ledger.contains("Paywall First Paint Plan Card") &&
            ledger.contains("https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d") &&
            ledger.contains("https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2") &&
            ledger.contains(screenshotPath) &&
            ledger.contains("VerifyPaywallFirstPaintPlanCardContract.swift"),
        "Ledgers must record the Mobbin-backed paywall first-paint plan card pass, screenshot evidence, and verifier."
    )
}

try require(
    physicalQA.contains("StoreKit sandbox purchase") &&
        physicalQA.contains("signed physical Screen Time shields") &&
        physicalQA.contains("live Mac/iPhone sync"),
    "Physical QA must keep purchase, blocking, and live sync proof boundaries explicit."
)

print("Paywall first paint verified: StoreKit loading now shows the annual value card with one $99/year plan action instead of a spinner-only buyer screen.")
