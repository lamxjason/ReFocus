import Foundation

enum RetiredGameDeepLinkAliasesError: Error, CustomStringConvertible {
    case missingFile(String)
    case contractFailed(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .contractFailed(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw RetiredGameDeepLinkAliasesError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw RetiredGameDeepLinkAliasesError.contractFailed(message)
    }
}

let routerSources = [
    ("ContentView.swift", try source("ReFocus/App/ContentView.swift")),
    ("ReFocusApp.swift", try source("ReFocus/App/ReFocusApp.swift")),
    ("SettingsView.swift", try source("ReFocus/Features/Settings/SettingsView.swift")),
]

let forbiddenRouteTokens = [
    "\"reward\"",
    "\"reward-popup\"",
    "\"bonus-reward\"",
    "\"achievement\"",
    "\"achievement-popup\"",
    "\"milestone\"",
    "\"level-up\"",
    "\"levelup\"",
    "\"level-up-celebration\"",
    "\"hero\"",
    "\"companion\"",
    "\"focus-companion\"",
    "\"hero-creation\"",
    "\"companion-creation\"",
    "\"create-hero\"",
    "\"create-companion\"",
    "\"hero-customization\"",
    "\"hero-customize\"",
    "\"companion-customization\"",
    "\"companion-customize\"",
]

for (name, body) in routerSources {
    let hits = forbiddenRouteTokens.filter { body.contains($0) }
    try require(
        hits.isEmpty,
        "\(name) must not preserve retired game/companion deep-link aliases: \(hits.joined(separator: ", "))"
    )
}

let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")

try require(
    productPrinciples.contains("Retired game deep-link aliases are not compatibility routes") &&
        productPrinciples.contains("old reward, achievement, level-up, hero, and companion links should not open app surfaces"),
    "PRODUCT_PRINCIPLES.md must record that old game deep links should not route anywhere."
)

try require(
    developmentStatus.contains("Retired Game Deep-Link Aliases") &&
        developmentStatus.contains("VerifyRetiredGameDeepLinkAliasesContract.swift"),
    "DEVELOPMENT_STATUS.md must record the retired game deep-link alias pass."
)

try require(
    designQA.contains("Retired Game Deep-Link Aliases") &&
        designQA.contains("old reward/achievement/hero links"),
    "DESIGN_QA.md must record the deep-link cleanup decision."
)

print("Retired game deep-link aliases verified: old reward, achievement, level-up, hero, and companion routes no longer select app surfaces.")
