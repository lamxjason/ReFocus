import Foundation

enum MacFocusSetupFirstHeroContractError: Error, CustomStringConvertible {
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
        throw MacFocusSetupFirstHeroContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw MacFocusSetupFirstHeroContractError.violation(message)
    }
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw MacFocusSetupFirstHeroContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = text.range(of: end, range: startRange.upperBound..<text.endIndex) else {
        throw MacFocusSetupFirstHeroContractError.violation("Missing section end: \(end)")
    }
    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
let designQA = try source("DESIGN_QA.md")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

let heroStateTitle = try section(
    macFocus,
    from: "private var macHeroStateTitle: String",
    to: "private var macHeroStateDetail: String"
)
let heroSubtitle = try section(
    macFocus,
    from: "private var heroSubtitle: String",
    to: "private var macSharedListTone: ReFocusLinkMark.Tone"
)
let heroStateDetail = try section(
    macFocus,
    from: "private var macHeroStateDetail: String",
    to: "private var macHeroProtectionTargetText: String"
)
let primaryActionTitle = try section(
    macFocus,
    from: "private var focusPrimaryActionTitle: String",
    to: "private func handleFocusPrimaryAction()"
)

try require(
        heroStateTitle.contains("if macWebsiteBlockingNeedsSetupForActiveSites { return \"Sites selected\" }") &&
        heroStateTitle.range(of: "if macWebsiteBlockingNeedsSetupForActiveSites")!.lowerBound <
            heroStateTitle.range(of: "return hasTimerProtectionTargets ? \"Start Focus\" : \"Choose what to block\"")!.lowerBound,
    "Mac Focus inactive hero must show selected sites before any generic Start Focus fallback when saved sites cannot block on Mac."
)

try require(
    heroSubtitle.contains("if macWebsiteBlockingNeedsSetupForActiveSites {\n            return macHeroProtectionTargetText\n        }") &&
        heroSubtitle.range(of: "if macWebsiteBlockingNeedsSetupForActiveSites")!.lowerBound <
            heroSubtitle.range(of: "return \"Saved sites on Mac and iPhone\"")!.lowerBound,
    "Mac Focus subtitle must keep setup before shared-site readiness."
)

try require(
    heroStateDetail.contains("return \"Chrome still opens.\"") &&
        heroStateDetail.contains("return \"Turn on Mac before Focus can block sites.\""),
    "Mac Focus setup-first detail must stay honest about Chrome and Mac before focus starts."
)

try require(
    primaryActionTitle.contains("if needsMacWebsiteBlockingSetup && macBlockingNeedsSignedBuild {\n            return \"Set up Mac\"\n        }") &&
        primaryActionTitle.contains("return isTurningOnMacBlocking ? \"Turning on\" : \"Turn on Mac\"") &&
        primaryActionTitle.contains("return \"Start Focus\""),
    "Mac Focus primary action must use setup labels before falling through to Start Focus."
)

let screenshotPaths = [
    "scratch/qa/blocking-readiness-opal-calm-20260626/macos-focus-safari-off.png",
    "scratch/qa/blocking-readiness-opal-calm-20260626/iphone17-focus-safari-off.png"
]

for screenshotPath in screenshotPaths {
    let url = root.appendingPathComponent(screenshotPath)
    try require(FileManager.default.fileExists(atPath: url.path), "Missing setup-first screenshot evidence: \(screenshotPath)")
}

let ledgerNeedles = [
    "Blocking Readiness Opal Calm Setup Truth",
    "https://mobbin.com/screens/6901a9f3-92a4-45bf-9388-baa9d403e373",
    "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
    "Set up Mac",
    "Chrome still opens.",
    "This pass does **not** prove live Mac/iPhone sync or real blocking."
]

for needle in ledgerNeedles {
    try require(designQA.contains(needle), "DESIGN_QA.md missing setup-first evidence: \(needle)")
    try require(developmentStatus.contains(needle), "DEVELOPMENT_STATUS.md missing setup-first evidence: \(needle)")
    try require(mobbinReferences.contains(needle), "MOBBIN_REFERENCES.md missing setup-first evidence: \(needle)")
    try require(physicalQA.contains(needle), "PHYSICAL_DEVICE_QA.md missing setup-first evidence: \(needle)")
}

print("Mac Focus setup-first hero verified: saved sites without local Mac blocking now lead with setup copy before any Start Focus fallback.")
