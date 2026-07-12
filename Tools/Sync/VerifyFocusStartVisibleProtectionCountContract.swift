import Foundation

enum FocusStartVisibleProtectionCountError: Error, CustomStringConvertible {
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
        throw FocusStartVisibleProtectionCountError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusStartVisibleProtectionCountError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message) Missing: \(needle)")
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    for token in [
        "private var activeBlockedSiteCount: Int {\n        activeSyncedWebsiteCount + activeLocalWebDomainTokenCount\n    }",
        "private var activeSyncedWebsiteCount: Int",
        "private var activeLocalWebDomainTokenCount: Int",
        "return activeFamilyActivitySelection?.webDomainTokens.count ?? 0",
        "private var activeFamilyActivitySelection: FamilyActivitySelection?",
        "!selection.webDomainTokens.isEmpty"
    ] {
        try requireContains(focus, token, "Focus start visible site count must include synced websites plus local Screen Time web-domain tokens.")
    }

    for token in [
        "return \"\\(activeBlockedSiteCount) site\\(activeBlockedSiteCount == 1 ? \"\" : \"s\") on iPhone\"",
        "return \"\\(activeBlockedSiteCount) site\\(activeBlockedSiteCount == 1 ? \"\" : \"s\") on Mac and iPhone\"",
        "return \"\\(activeBlockedSiteCount) site\\(activeBlockedSiteCount == 1 ? \"\" : \"s\")\"",
        "return \"\\(siteText) on iPhone\"",
        "return \"\\(siteText) on Mac and iPhone\""
    ] {
        try requireContains(focus, token, "Focus start summary must distinguish shared websites, local iPhone web-domain tokens, and mixed website sources.")
    }

    for token in [
        "private var focusStartActionTitle: String",
        "return \"Choose what to block\"",
        "return \"Start Focus\""
    ] {
        try requireContains(focus, token, "Focus start guard and primary action must treat local web-domain tokens as real protection targets.")
    }

    for token in [
        "Focus Start Visible Protection Count",
        "https://mobbin.com/screens/7dc95465-556d-40e0-95e3-4bb3fa98ce0d",
        "https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff"
    ] {
        try requireContains(mobbinReferences, token, "Mobbin ledger must record the Opal focus and Calm settings references used for this first-scan fix.")
    }

    for token in [
        "Focus Start Visible Protection Count",
        "VerifyFocusStartVisibleProtectionCountContract.swift",
        "/tmp/refocus-dd-focus-visible-count-ios",
        "/tmp/refocus-dd-focus-visible-count-macos",
        "scratch/qa/focus-visible-protection-count-20260618/ios-focus.png",
        "scratch/qa/focus-visible-protection-count-20260618/mac-focus.png",
        "1 site on Mac and iPhone"
    ] {
        try requireContains(designQA, token, "DESIGN_QA.md must record this first-scan protection-count fix.")
    }

    for token in [
        "Focus Start Visible Protection Count",
        "VerifyFocusStartVisibleProtectionCountContract.swift",
        "/tmp/refocus-dd-focus-visible-count-ios",
        "/tmp/refocus-dd-focus-visible-count-macos",
        "scratch/qa/focus-visible-protection-count-20260618/ios-focus.png",
        "scratch/qa/focus-visible-protection-count-20260618/mac-focus.png"
    ] {
        try requireContains(developmentStatus, token, "DEVELOPMENT_STATUS.md must record this first-scan protection-count fix.")
    }

    try requireContains(physicalQA, "Focus Start Visible Protection Count", "PHYSICAL_DEVICE_QA.md must record the first-scan protection-count fix.")
    try requireContains(physicalQA, "passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer screenshot/iOS build/macOS build verification", "PHYSICAL_DEVICE_QA.md must keep the source/UI proof boundary.")
    try requireContains(physicalQA, "This pass does **not** prove StoreKit sandbox purchase", "PHYSICAL_DEVICE_QA.md must keep physical proof separate.")

    print("Focus start visible protection count verified: first-scan site counts now include local Screen Time web-domain tokens and stay proof-honest.")
} catch {
    let message = "Focus start visible protection count verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
