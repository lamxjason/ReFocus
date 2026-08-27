import Foundation

enum SmallIconClarityContractError: Error, CustomStringConvertible {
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
        throw SmallIconClarityContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SmallIconClarityContractError.violation(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), message)
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw SmallIconClarityContractError.violation("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw SmallIconClarityContractError.violation("Missing section end: \(end)")
    }
    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

let linkMark = try section(brandIcon, from: "struct ReFocusLinkMark: View", to: "struct ReFocusTargetMark: View")
let targetMark = try section(brandIcon, from: "struct ReFocusTargetMark: View", to: "struct ReFocusTabMark: View")

try requireContains(linkMark, "return \"globe\"", "The Mac/iPhone shared-list hero must use the familiar website mark.")
try require(!linkMark.contains("return \"macbook.and.iphone\""), "Leftover unused devices pair glyph stays deleted.")
try requireContains(linkMark, "return \"iphone\"", "iPhone marks must use the native iPhone symbol.")
try requireContains(linkMark, "return \"laptopcomputer\"", "Mac marks must use the native Mac symbol.")
try require(!linkMark.contains("ReFocusBlockedListGlyph("), "Small shared-list marks must not use the fussy drawn website-list glyph.")
try require(!linkMark.contains("ReFocusDevicePairGlyph("), "Small shared-list marks must not use miniature drawn device-pair art.")

try requireContains(targetMark, "return \"globe\"", "Small website target marks must use the familiar website mark.")
try requireContains(targetMark, "return \"square.grid.2x2\"", "App target marks must use the familiar app-grid mark.")
try require(!targetMark.contains("ReFocusBlockedListGlyph("), "Small target marks must not use the fussy drawn website-list glyph.")

let screenshotPaths = [
    "scratch/qa/small-icon-clarity-20260617/ios-connected-devices.png",
    "scratch/qa/small-icon-clarity-20260617/ios-websites-unpaid.png",
    "scratch/qa/small-icon-clarity-20260617/ios-apps.png",
    "scratch/qa/small-icon-clarity-20260617/ios-paywall-unpaid.png"
]

for path in screenshotPaths {
    let absolutePath = root.appendingPathComponent(path).path
    try require(FileManager.default.fileExists(atPath: absolutePath), "Missing small icon clarity screenshot evidence: \(path)")
    try require(
        developmentStatus.contains(absolutePath) &&
            designQA.contains(absolutePath) &&
            physicalQA.contains(absolutePath),
        "Small icon clarity screenshot evidence must be ledgered: \(absolutePath)"
    )
}

try requireContains(developmentStatus, "Small Icon Clarity Reset", "DEVELOPMENT_STATUS.md must record the small icon clarity reset.")
try requireContains(developmentStatus, "VerifySmallIconClarityContract.swift", "DEVELOPMENT_STATUS.md must mention this verifier.")
try requireContains(developmentStatus, "/tmp/refocus-dd-icon-clarity-ios", "DEVELOPMENT_STATUS.md must record the iOS build evidence.")
try requireContains(developmentStatus, "/tmp/refocus-dd-icon-clarity-macos", "DEVELOPMENT_STATUS.md must record the macOS build evidence.")
try requireContains(developmentStatus, "macOS debug app did not present a capturable window", "DEVELOPMENT_STATUS.md must keep the macOS visual proof boundary honest.")

try requireContains(designQA, "Small Icon Clarity Reset", "DESIGN_QA.md must record the small icon clarity reset.")
try requireContains(mobbinReferences, "Small Icon Clarity Reset", "MOBBIN_REFERENCES.md must record the Mobbin references.")
try requireContains(mobbinReferences, "https://mobbin.com/screens/0d8f5285-5ed9-4da5-87b1-02bda0c8f5d7", "Mobbin references must cite WhatsApp settings icon rows.")
try requireContains(mobbinReferences, "https://mobbin.com/screens/4456daf8-8b90-4d01-9ade-d3378c96a2ce", "Mobbin references must cite WhatsApp linked-device row treatment.")
try requireContains(mobbinReferences, "https://mobbin.com/screens/0e07e3ed-753e-4593-8680-2de04517f4e2", "Mobbin references must cite the inspected Opal setup/category icon surface.")
try requireContains(physicalQA, "Small Icon Clarity Reset", "PHYSICAL_DEVICE_QA.md must record that this is not physical runtime proof.")
try requireContains(physicalQA, "This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields", "PHYSICAL_DEVICE_QA.md must preserve the physical proof boundary.")

print("Small icon clarity verified: website/Mac+iPhone/app native symbols replaced fussy mini illustrations, iOS screenshots and builds are ledgered, macOS visual proof boundary is honest, and physical proof remains gated.")
