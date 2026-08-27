import Foundation

enum FamilyAccountabilityTrustContractError: Error, CustomStringConvertible {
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
        throw FamilyAccountabilityTrustContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FamilyAccountabilityTrustContractError.missingContract(message)
    }
}

do {
    let familyManager = try source("ReFocus/Core/Managers/FamilyManager.swift")
    let familyPlan = try source("ReFocus/Features/Social/FamilyPlanView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let macSocial = try source("ReFocus/Platform/macOS/MacSocialView.swift")
    let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    try require(
        familyManager.contains("private var premium: PremiumManager { .shared }") &&
            familyManager.contains("guard premium.isPremium else") &&
            familyManager.contains("throw FamilyError.premiumRequired") &&
            familyManager.contains("The yearly plan is required to create a family protection group."),
        "FamilyManager must fail-close family group creation behind verified Premium."
    )

    let familyGroup = try source("ReFocus/Core/Models/FamilyGroup.swift")
    let design = try source("DESIGN.md")

    try require(
        !familyManager.contains("func removeMember") &&
            familyManager.contains("func joinFamilyByCode") &&
            familyManager.contains("func leaveFamily") &&
            familyManager.contains("func fetchFamilyGroup") &&
            familyManager.contains("func requestLock"),
        "Leftover unused FamilyManager.removeMember stays deleted. Live Family join / leave / fetchFamilyGroup / requestLock stay."
    )

    try require(
        familyGroup.contains("var memberCount: Int") &&
            familyGroup.contains("var availableSlots: Int") &&
            familyGroup.contains("static let maxMembers"),
        "Live Family memberCount / maxMembers / availableSlots stay."
    )

    try require(
        design.contains("Leftover unused `FamilyManager.removeMember` stays deleted") &&
            design.contains("Live Family `memberCount` / `join` stay"),
        "DESIGN.md must lock leftover unused FamilyManager.removeMember stays deleted. Live Family memberCount / join stay."
    )

    try require(
        familyPlan.contains("@StateObject private var premiumManager = PremiumManager.shared") &&
            familyPlan.contains("@State private var showingPaywall = false") &&
            familyPlan.contains("PremiumPaywallView()") &&
            familyPlan.contains("Family locks") &&
            familyPlan.contains("Lock with consent") &&
            familyPlan.contains("Private group") &&
            familyPlan.contains("Protection updates") &&
            familyPlan.contains("See plan"),
        "iOS FamilyPlanView must sell trusted protection and route non-premium creators to the paywall."
    )

    let forbiddenFamilyPlanTokens = [
        "Save Money",
        "Shared Progress",
        "Celebrate wins",
        "See everyone's streaks and achievements",
        "dollarsign.circle",
        "share your subscription",
        "shared subscription"
    ]

    let familyPlanHits = forbiddenFamilyPlanTokens.filter { familyPlan.localizedCaseInsensitiveContains($0) }
    try require(
        familyPlanHits.isEmpty,
        "FamilyPlanView must not use savings, achievement, or unimplemented subscription-sharing language; found: \(familyPlanHits.joined(separator: ", "))"
    )

    try require(
        settings.contains("title: \"Trusted people\"") &&
            settings.contains("subtitle: \"Private shared progress\"") &&
            settings.contains("title: \"Family locks\"") &&
            settings.contains("subtitle: \"Consent-based help\""),
        "Settings must position family as trusted protection, not generic subscription sharing."
    )

    try require(
        macSocial.contains("@StateObject private var premiumManager = PremiumManager.shared") &&
            macSocial.contains("@State private var showingPaywall = false") &&
            macSocial.contains("PremiumPaywallView()") &&
            macSocial.contains("No family locks yet") &&
            macSocial.contains("Yearly plan members can create a private group for trusted focus locks. Members join by invite code.") &&
            macSocial.contains("actionTitle: premiumManager.isPremium ? \"Create group\" : \"See plan\"") &&
            macSocial.contains("guard premiumManager.isPremium else"),
        "macOS Social must use the same Premium-owner family creation boundary and calm protection copy."
    )

    try require(
        !macSocial.localizedCaseInsensitiveContains("shared subscription"),
        "macOS Social must not promise shared subscription behavior that is not implemented."
    )

    try require(
        productPrinciples.contains("Family group creation requires the yearly plan") &&
            productPrinciples.contains("invitees can join by code without turning family into a competition loop"),
        "PRODUCT_PRINCIPLES.md must record the paid family-accountability boundary."
    )

    try require(
        developmentStatus.contains("Family Accountability Trust") &&
            developmentStatus.contains("VerifyFamilyAccountabilityTrustContract.swift"),
        "DEVELOPMENT_STATUS.md must record the family accountability trust pass."
    )

    try require(
        designQA.contains("Family Accountability Trust") &&
            designQA.contains("Family locks") &&
            designQA.contains("VerifyFamilyAccountabilityTrustContract.swift"),
        "DESIGN_QA.md must record the family accountability trust design decision and verifier."
    )

    try require(
        mobbinReferences.contains("Family Accountability Trust") &&
            mobbinReferences.contains("65f1c24d-d431-4589-921a-b1d19dfad99f") &&
            mobbinReferences.contains("b66bab31-2230-4cd3-ad7f-594406ea90a2"),
        "MOBBIN_REFERENCES.md must cite trusted-accountability/member references for the family trust pass."
    )

    print("Family accountability trust verified: family group creation is Premium-gated and the visible flow sells private protection, not games or unimplemented subscription sharing.")
} catch {
    let message = "Family accountability trust verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
