import Foundation

enum PremiumSetupNextActionFirstContractError: Error, CustomStringConvertible {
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
        throw PremiumSetupNextActionFirstContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumSetupNextActionFirstContractError.missingContract(message)
    }
}

func requireContains(_ source: String, _ token: String, _ message: String) throws {
    try require(source.contains(token), message)
}

func requireOrder(_ source: String, _ earlier: String, _ later: String, _ message: String) throws {
    guard let earlierRange = source.range(of: earlier),
          let laterRange = source.range(of: later),
          earlierRange.lowerBound < laterRange.lowerBound else {
        throw PremiumSetupNextActionFirstContractError.missingContract(message)
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw PremiumSetupNextActionFirstContractError.missingContract("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw PremiumSetupNextActionFirstContractError.missingContract("Missing section end after \(startToken): \(endToken)")
    }

    return String(source[start.lowerBound..<end.lowerBound])
}

func run() throws {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")

    let setupSection = try section(paywall, from: "private var premiumSetupSection: some View", to: "private var premiumSetupDetailsDisclosure")
    let activePremiumBranch = try section(paywall, from: "if premiumManager.isPremium {", to: "} else if !premiumManager.products.isEmpty {")

    try requireContains(setupSection, "premiumSetupAction", "Active Premium setup must put the primary paid setup action in the first setup viewport.")
    try requireContains(setupSection, "premiumSetupDetailsDisclosure", "Technical setup details must be collapsed behind a details disclosure.")
    try requireOrder(setupSection, "premiumSetupAction", "premiumSetupDetailsDisclosure", "The primary action must appear before setup details.")
    try require(!setupSection.contains("premiumSetupHandoffSection"), "Copy/share support reports must not be visible in the first active Premium setup card.")
    try require(!setupSection.contains("premiumProtectionSetupSection"), "Local blocker checklists must not be visible in the first active Premium setup card.")
    try require(!setupSection.contains("premiumSetupDeviceBridgeSection"), "Active Premium setup must not repeat a nested Mac and iPhone relationship row before the action.")
    try require(!activePremiumBranch.contains("featuresSection"), "Active Premium must not show marketing feature cards below the setup action.")

    try requireContains(paywall, "private var premiumSetupDetailsDisclosure: some View", "Premium setup must keep account/device/blocker detail collapsed.")
    try require(!paywall.contains("ReFocusLinkMark(size: 34"), "Plan fallback must avoid decorative 34pt icons so the buyer sees title, price, proof, and action first.")
    try requireContains(paywall, "return \"Block sites on Mac and iPhone\"", "Header promise must explain the paid value as one simple buyer outcome.")
    try requireContains(paywall, "return \"Add sites once. Start Focus on Mac or iPhone.\"", "Header support copy must explain the one action plainly.")
    try requireContains(paywall, "return \"Add sites once. Use them on Mac and iPhone.\"", "Annual row must keep the paid value beside the plan.")
    try require(!paywall.contains("return \"Saved sites on Mac and iPhone.\""), "Paywall must not repeat the old saved-sites device subtitle.")
    try requireContains(paywall, "Text(isLoading ? \"Loading yearly plan\" : \"See yearly plan\")", "Plan fallback must keep a buyer-facing action while StoreKit products reload.")
    try require(!paywall.contains("if !premiumManager.isPremium {\n                syncPromiseSection"), "Active Premium header must not repeat a separate unpaid Mac and iPhone promise above setup.")
    try require(!paywall.contains("private func syncPromiseItem"), "Premium header must not rebuild the old three-icon sync promise strip.")
    try requireContains(paywall, "Text(premiumSetupTitle)", "Active Premium setup header must use dynamic buyer-facing setup language.")
    try requireContains(paywall, "\"Plan is on\"", "Active plan setup must lead with purchase confirmation, not a finish-work title.")
    try require(!paywall.contains("Text(\"PREMIUM IS ON\")"), "Active Premium setup must not repeat all-caps confirmation inside a nested card.")
    try requireContains(paywall, "return \"Add sites once.\"", "Completed active Premium setup must state the paid cross-device value plainly without calling blocking ready.")
    try requireContains(paywall, "return \"Sites saved. Apps stay on \\(currentDeviceName).\"", "Active Premium setup must confirm the paid saved-sites value without implying active blocking.")
    try require(!paywall.contains("return \"Mac and iPhone ready\""), "Completed active Premium setup must not claim Mac and iPhone are ready before runtime proof.")
    try require(!paywall.contains("return \"Connect your devices\""), "Incomplete active Premium setup must not use vague device-connection language.")
    try requireContains(paywall, "return \"Add sites once.\"", "Completed active Premium setup must explain the sync model plainly.")
    try requireContains(paywall, "return \"Save on \\(currentDeviceName).\"", "Incomplete paid setup must use a friendly device-specific setup action label.")
    try requireContains(paywall, "return premiumProtectionReadyCount == premiumProtectionTotal ? \"Done\" : \"Choose apps\"", "Completed setup details must read as done only when local setup is actually done.")
    try requireContains(paywall, "return \"Choose apps for \\(currentDeviceName).\"", "Collapsed setup detail must explain local blockers in plain language.")
    try requireContains(paywall, "return \"Start Focus\"", "Completed paid sync setup must use a friendly focus action label.")
    try requireContains(paywall, "Text(\"What's included\")", "Copy/share help evidence must be collapsed behind a clear included-items row, not the main setup task.")
    try require(!paywall.contains("Text(\"Details\")"), "Active Premium setup must not regress to vague Details copy.")
    try requireContains(paywall, "Private until you copy or share.", "Support details must feel private and secondary.")
    try requireContains(paywall, "premiumSetupHandoffActionLabel(\"Copy\"", "Setup report copy action must be short enough for small screens.")
    try requireContains(paywall, "premiumSetupHandoffActionLabel(\"Share\"", "Setup report share action must be short enough for small screens.")

    try requireContains(mobbinReferences, "Premium Setup Next Action First", "MOBBIN_REFERENCES.md must record this active-buyer setup pass.")
    try requireContains(mobbinReferences, "[Opal subscription ladder](https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978)", "Mobbin references must cite the Opal subscription ladder.")
    try requireContains(mobbinReferences, "[Opal focus setup sheet](https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365)", "Mobbin references must cite the Opal focus setup sheet.")
    try requireContains(mobbinReferences, "[Calm annual plan](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)", "Mobbin references must cite the Calm annual plan.")
    try requireContains(mobbinReferences, "[Calm Premium detail](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)", "Mobbin references must cite the Calm Premium detail screen.")

    try requireContains(designQA, "Premium Setup Next Action First", "DESIGN_QA.md must record active Premium setup next-action QA.")
    try requireContains(designQA, "VerifyPremiumSetupNextActionFirstContract.swift", "DESIGN_QA.md must mention the next-action-first verifier.")
    try requireContains(developmentStatus, "Premium Setup Next Action First", "DEVELOPMENT_STATUS.md must record the active Premium setup next-action pass.")
    try requireContains(developmentStatus, "VerifyPremiumSetupNextActionFirstContract.swift", "DEVELOPMENT_STATUS.md must mention the next-action-first verifier.")

    print("Premium setup next-action-first verified: active buyers see the next paid sync action before reports and deeper protection checklists.")
}

do {
    try run()
} catch {
    let message = "Premium setup next-action-first verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
