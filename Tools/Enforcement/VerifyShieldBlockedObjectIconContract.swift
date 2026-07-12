import Foundation

enum ShieldBlockedObjectIconContractError: Error, CustomStringConvertible {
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
        throw ShieldBlockedObjectIconContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw ShieldBlockedObjectIconContractError.violation(message)
    }
}

do {
    let shield = try source("ReFocusShield/ShieldConfigurationExtension.swift")
    let project = try source("ReFocus.xcodeproj/project.pbxproj")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try require(
        shield.contains("import FamilyControls") &&
            shield.contains("import SwiftUI") &&
            shield.contains("applicationShieldIcon(application)") &&
            shield.contains("categoryShieldIcon(category)") &&
            shield.contains("webDomainShieldIcon(webDomain)") &&
            shield.contains("application.token") &&
            shield.contains("category.token") &&
            shield.contains("webDomain.token"),
        "The iOS shield must route blocked apps, categories, and web domains through their Screen Time tokens when available."
    )

    try require(
        shield.contains("Label(token)") &&
            shield.contains(".labelStyle(.iconOnly)") &&
            shield.contains("ImageRenderer(content:") &&
            shield.contains("MainActor.assumeIsolated") &&
            shield.contains("renderShieldIconOnMain") &&
            shield.contains("DispatchQueue.main.sync") &&
            shield.contains("Thread.isMainThread") &&
            !shield.contains("guard Thread.isMainThread else { return nil }"),
        "The shield icon slot must render Apple's native token label icon instead of inventing fake app artwork or falling back just because the callback is off-main."
    )

    try require(
        shield.contains("fallbackShieldIcon(systemName: \"app.fill\")") &&
            shield.contains("fallbackShieldIcon(systemName: \"square.grid.2x2.fill\")") &&
            shield.contains("fallbackShieldIcon(systemName: \"globe\")") &&
            shield.contains("fallbackShieldIcon(systemName: \"shield\")") &&
            !shield.contains("UIImage(systemName: \"sparkles\")"),
        "Fallbacks must be plain app/category/site marks, and the old sparkle shield icon must not return."
    )

    try require(
        shield.contains("shieldSubtitleText = \"Available after this session.\"") &&
            shield.contains("primaryActionText = \"Back to Focus\"") &&
            shield.contains("primaryShieldButtonLabel()") &&
            shield.contains("primaryButtonBackgroundColor = UIColor(white: 0.96") &&
            !shield.contains("getRandomQuote") &&
            !shield.contains("private static let quotes") &&
            !shield.contains("dreamMessages") &&
            !shield.contains("Keep Focusing") &&
            !shield.contains("Your dreams") &&
            !shield.contains("Champions are made"),
        "The iOS shield must stay object-led and plain: no randomized motivational quote bank, no generic hype copy, and a single calm Back to Focus action."
    )

    try require(
        project.contains("ReFocusShield.appex in Embed App Extensions") &&
            project.contains("ReFocusShield/ReFocusShield.entitlements") &&
            project.contains("PRODUCT_BUNDLE_IDENTIFIER = \"Zero.Re-Focus.Shield\"") &&
            project.contains("SH001002000000000000001A /* ReFocusShield */") &&
            project.contains("SH001013000000000000001A /* PBXTargetDependency */"),
        "The shield extension must be an iOS Xcode target, embedded in ReFocus, and built as a dependency."
    )

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try require(
            ledger.contains("Shield Blocked Object Icon Priority") &&
                ledger.contains("Shield Plain Blocked Copy") &&
                ledger.contains("Shield Token Icon Main Thread Rendering") &&
                ledger.contains("VerifyShieldBlockedObjectIconContract.swift") &&
                ledger.contains("Screen Time token label") &&
                ledger.contains("DispatchQueue.main.sync") &&
                ledger.contains("Back to Focus") &&
                ledger.contains("Available after this session.") &&
                ledger.contains("sparkle") &&
                ledger.contains("https://mobbin.com/screens/3ad2ad02-3dd4-4a0a-8ad3-ca81a76256f0") &&
                ledger.contains("https://mobbin.com/screens/22aafe8d-933d-4dd8-b50d-f47a80d7514a") &&
                ledger.contains("https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3") &&
                ledger.contains("https://mobbin.com/screens/0d8f5285-5ed9-4da5-87b1-02bda0c8f5d7") &&
                ledger.contains("https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58") &&
                ledger.contains("https://mobbin.com/screens/62f0ad06-529a-445f-a927-a29d69baaa75"),
            "All ledgers must record the shield icon-priority decision with fresh Mobbin references and the main-thread token rendering fix."
        )
    }

    print("Shield blocked-object icon contract verified: iOS shields prefer native Screen Time token icons and reserve generic marks for fallback only.")
} catch {
    let message = "Shield blocked-object icon verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
