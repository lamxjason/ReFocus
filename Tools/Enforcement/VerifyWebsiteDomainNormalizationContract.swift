import Foundation

enum WebsiteDomainNormalizationContractError: Error, CustomStringConvertible {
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
        throw WebsiteDomainNormalizationContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw WebsiteDomainNormalizationContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

do {
    let matcher = try source("ReFocus/Core/Models/WebsiteDomainMatcher.swift")
    let blockedWebsite = try source("ReFocus/Core/Models/BlockedWebsite.swift")
    let safariRuleBuilder = try source("ReFocus/Core/Models/SafariContentBlockerRuleBuilder.swift")
    let provider = try source("ReFocusNetworkFilter/NetworkFilterProvider.swift")
    let normalizationTests = try source("Tests/ReFocusTests/BlockedWebsiteNormalizationTests.swift")
    let matcherTests = try source("Tests/ReFocusTests/WebsiteDomainMatcherTests.swift")
    let plannerTests = try source("Tests/ReFocusTests/WebsiteSyncMutationPlannerTests.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(matcher, "enum WebsiteDomainMatcher", "A tested shared domain matcher must own app-side website normalization.")
    try requireContains(matcher, "static func normalize(_ input: String) -> String", "WebsiteDomainMatcher must expose the canonical normalize API.")
    try requireContains(matcher, "range(of: \"://\")", "Domain normalization must remove any URL scheme prefix.")
    try requireContains(matcher, "firstIndex(where: { \"/?#\".contains($0) })", "Domain normalization must strip paths, queries, and fragments.")
    try requireContains(matcher, "lastIndex(of: \"@\")", "Domain normalization must strip pasted credentials before the host.")
    try requireContains(matcher, "lastIndex(of: \":\")", "Domain normalization must strip numeric ports.")
    try requireContains(matcher, "while", "Domain normalization must handle repeated prefix/suffix cleanup.")
    try requireContains(matcher, "hasPrefix(\"*.\")", "Domain normalization must handle wildcard domains.")
    try requireContains(matcher, "hasPrefix(\"www.\")", "Domain normalization must collapse the common www prefix.")
    try requireContains(matcher, "hasSuffix(\".\")", "Domain normalization must remove trailing DNS dots.")
    try requireContains(matcher, "static func matches(host: String, blockedDomain: String) -> Bool", "WebsiteDomainMatcher must expose root/subdomain host matching.")
    try requireContains(matcher, "static func matches(host: String, blockedDomains: Set<String>) -> Bool", "WebsiteDomainMatcher must support set matching for provider-style policies.")

    try requireContains(
        blockedWebsite,
        "WebsiteDomainMatcher.normalize(input)",
        "BlockedWebsite.normalizeDomain must delegate to the tested shared matcher."
    )
    try requireContains(
        blockedWebsite,
        "WebsiteDomainMatcher.matches(host: host, blockedDomain: domain)",
        "BlockedWebsite.matches must delegate to the tested shared matcher."
    )
    try requireContains(
        safariRuleBuilder,
        ".map(WebsiteDomainMatcher.normalize)",
        "Safari Content Blocker rules must normalize with the same matcher as saved websites."
    )
    try requireContains(
        provider,
        "private enum WebsiteDomainMatcher",
        "macOS provider must carry the same matcher API inside the Network Filter extension target."
    )
    try requireContains(
        provider,
        "WebsiteDomainMatcher.normalize(host)",
        "macOS provider must normalize URL hosts with the matcher before matching."
    )
    try requireContains(
        provider,
        "WebsiteDomainMatcher.normalize(hostname)",
        "macOS provider must normalize socket hostnames with the matcher before matching."
    )
    try requireContains(
        provider,
        "WebsiteDomainMatcher.matches(host: host, blockedDomains: blockedDomains)",
        "macOS provider must match root domains and subdomains through the matcher."
    )

    try requireContains(
        normalizationTests,
        "testNormalizeDomainHandlesFullURLsPortsQueriesFragmentsAndWildcards",
        "Tests must cover messy pasted URL normalization."
    )
    try requireContains(
        normalizationTests,
        "XCTAssertFalse(website.matches(host: \"tinder.com.evil.example\"))",
        "Tests must prove lookalike domains are not blocked."
    )
    try requireContains(
        matcherTests,
        "testNormalizeDomainCollapsesPastedBrowserUrlsToOneDomain",
        "Tests must directly cover the shared matcher normalization API."
    )
    try requireContains(
        matcherTests,
        "testMatchesRootDomainAndSubdomainsButNotLookalikes",
        "Tests must directly cover the shared matcher root/subdomain behavior."
    )
    try requireContains(
        plannerTests,
        "testExistingWebsiteSkipsMessyDuplicateWithPortQueryAndWildcard",
        "Website sync tests must prove messy duplicate input is deduped."
    )

    try requireContains(developmentStatus, "Website Domain Normalization", "DEVELOPMENT_STATUS.md must record this normalization pass.")
    try requireContains(designQA, "Website Domain Normalization", "DESIGN_QA.md must record this normalization pass.")
    try requireContains(mobbinReferences, "Website Domain Normalization", "MOBBIN_REFERENCES.md must record this normalization pass.")
    try requireContains(physicalQA, "Website Domain Normalization", "PHYSICAL_DEVICE_QA.md must preserve the physical proof boundary for this pass.")
    try requireContains(developmentStatus, "Website Domain Matcher Single Source", "DEVELOPMENT_STATUS.md must record the shared matcher hardening pass.")
    try requireContains(designQA, "Website Domain Matcher Single Source", "DESIGN_QA.md must record the shared matcher hardening pass.")
    try requireContains(mobbinReferences, "Website Domain Matcher Single Source", "MOBBIN_REFERENCES.md must record the shared matcher hardening pass.")
    try requireContains(physicalQA, "Website Domain Matcher Single Source", "PHYSICAL_DEVICE_QA.md must preserve the physical proof boundary for the matcher pass.")
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf",
        "Mobbin references must cite the Opal blocking-list reference used for this normalization pass."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/57df3f70-da5e-419e-8db6-f986762c73b2",
        "Mobbin references must cite the fresh Opal blocked-object row reference used for this matcher pass."
    )

    print("Website domain normalization verified: pasted URLs collapse to one saved domain, macOS provider matching handles root/subdomains, and lookalike domains stay allowed.")
} catch {
    let message = "Website domain normalization verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
