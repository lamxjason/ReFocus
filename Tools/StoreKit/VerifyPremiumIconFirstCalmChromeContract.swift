import Foundation

enum PremiumIconFirstCalmChromeContractError: Error, CustomStringConvertible {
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
        throw PremiumIconFirstCalmChromeContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw PremiumIconFirstCalmChromeContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumIconFirstCalmChromeContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func slice(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw PremiumIconFirstCalmChromeContractError.violation("Missing section start: \(start)")
    }

    let remainder = text[startRange.lowerBound...]
    guard let endRange = remainder.range(of: end) else {
        throw PremiumIconFirstCalmChromeContractError.violation("Missing section end: \(end)")
    }

    return String(remainder[..<endRange.lowerBound])
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let screenshotPath = "scratch/qa/premium-borderless-paid-path-20260622/iphone17-paywall-borderless-icons-final.png"

    try requireFile(screenshotPath)

    let backgroundWash = try slice(
        paywall,
        from: "private var paywallSurface: some View {",
        to: "ScrollView {"
    )
    let fallbackPlanCard = try slice(
        paywall,
        from: "private var productsUnavailableSection: some View",
        to: "private var premiumPrimaryActionFill"
    )
    let fallbackPlanHeader = try slice(
        paywall,
        from: "private var planHeaderRow: some View",
        to: "private var annualPlanSummaryText"
    )
    let headerIdentity = try slice(
        paywall,
        from: "private var premiumHeaderIdentityMark: some View",
        to: "private var premiumHeaderTitle"
    )
    let productRow = try slice(
        paywall,
        from: "struct ProductRow: View",
        to: "struct SecondaryProductRow: View"
    )
    let secondaryProductRow = try slice(
        paywall,
        from: "struct SecondaryProductRow: View",
        to: "#Preview"
    )

    try requireContains(paywall, "private var premiumHeaderIdentityMark: some View", "Premium must keep a calm hero identity area.")
    try requireContains(paywall, "if premiumManager.isPremium {\n            ReFocusSharedListObject(size: 84, tone: .synced)", "Only active Premium should use the shared-list product mark instead of repeating target favicons.")
    try require(!paywall.contains("ReFocusSharedListObject(size: premiumManager.isPremium ? 84 : 98"), "Unpaid Premium must not show the abstract shared-list hero.")
    try requireContains(paywall, "private var premiumSavedWebsiteSetupIcon: some View", "Premium setup details must still render saved website identity in the target row.")

    for section in [backgroundWash, fallbackPlanCard] {
        try require(!section.contains("signalLilac"), "Premium visible chrome must not use the lilac wash the user rejected.")
        try require(!section.contains("signalBlue"), "Premium visible chrome must not use generic blue wash/strokes.")
    }

    try requireContains(
        backgroundWash,
        "DesignSystem.Colors.background",
        "Premium sits on the background token."
    )
    try require(
        !backgroundWash.contains("premiumBackgroundWash") &&
            !backgroundWash.contains("MeshGradientView") &&
            !backgroundWash.contains("RadialGradient") &&
            !backgroundWash.contains("LinearGradient"),
        "Premium must not keep a leftover mesh or color wash."
    )
    try requireContains(
        fallbackPlanCard,
        "DesignSystem.Colors.backgroundCardHover.opacity(0.54)",
        "Fallback purchase card should use neutral depth instead of colored decoration."
    )
    try requireContains(
        fallbackPlanCard,
        ".strokeBorder(DesignSystem.Colors.border, lineWidth: 1)",
        "Fallback purchase card stroke should be brand-neutral."
    )

    try requireContains(headerIdentity, "if premiumManager.isPremium {\n            ReFocusSharedListObject(size: 84, tone: .synced)", "The active paid value state should use one product mark, not a repeated site-icon stack.")
    try require(!headerIdentity.contains("WebsiteFaviconStack("), "Premium hero must not repeat saved or starter favicons above the plan card.")
    try require(!headerIdentity.contains("paywallWebsitePreviewDomains"), "Premium hero must not carry starter-domain preview props.")

    for section in [fallbackPlanHeader, productRow, secondaryProductRow] {
        try require(!section.contains("WebsiteFaviconStack("), "Premium plan rows must not repeat the same site icon stack after the hero.")
        try require(!section.contains("previewWebsiteDomains"), "Premium plan row APIs must not carry dead preview-icon props.")
    }

    try require(!paywall.contains("style: .standard"), "Premium paywall must not wrap site icons in the old bordered favicon treatment.")

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(ledger, "Premium Paywall Opal Calm Hero Simplification", "Ledgers must record the Premium paywall Opal/Calm simplification pass.")
        try requireContains(ledger, "https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810", "Ledgers must cite the Opal annual paywall reference.")
        try requireContains(ledger, "https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d", "Ledgers must cite the Opal trial explainer reference.")
        try requireContains(ledger, "https://mobbin.com/screens/d29cda7f-2539-42e7-b7da-a35636e42e19", "Ledgers must cite the Calm subscription reference.")
        try requireContains(ledger, "https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a", "Ledgers must cite the Calm benefits reference.")
        try requireContains(ledger, screenshotPath, "Ledgers must cite the fresh iPhone 17 paywall screenshot.")
        try requireContains(ledger, "VerifyPremiumIconFirstCalmChromeContract.swift", "Ledgers must name the focused verifier.")
    }

    try requireContains(physicalQA, "StoreKit sandbox purchase", "Physical QA must not overclaim purchase proof.")
    try requireContains(physicalQA, "signed physical Screen Time shields", "Physical QA must not overclaim iPhone blocking proof.")
    try requireContains(physicalQA, "live Mac/iPhone sync", "Physical QA must not overclaim live sync proof.")

    print("Premium icon restraint verified: paywall uses one shared-list hero mark, reserves real favicons for saved-site target rows, keeps neutral purchase chrome, cites Mobbin, and records honest physical proof boundaries.")
} catch {
    let message = "Premium icon-first calm chrome verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
