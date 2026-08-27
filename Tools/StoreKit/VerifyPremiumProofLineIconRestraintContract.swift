import Foundation

enum PremiumProofLineIconRestraintError: Error, CustomStringConvertible {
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
        throw PremiumProofLineIconRestraintError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumProofLineIconRestraintError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw PremiumProofLineIconRestraintError.violation("Missing section start: \(start)")
    }

    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw PremiumProofLineIconRestraintError.violation("Missing section end after \(start): \(end)")
    }

    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let screenshotPath = "scratch/qa/premium-proof-line-icon-restraint-20260619/ios-paywall-unpaid.png"

    try require(!paywall.contains("struct PaywallSyncValueStrip"), "Leftover unused PaywallSyncValueStrip stays deleted.")
    try requireContains(paywall, "struct PaywallValueStepList: View", "Premium paywall must use the live value step list instead of a leftover value strip.")
    try requireContains(paywall, "Apps stay on each device", "Premium value line must keep the local app-choice boundary.")
    try require(!paywall.contains("Same sites on Mac and iPhone. Apps stay on each device"), "Premium value line must not repeat the headline's Mac/iPhone promise.")
    try require(!paywall.contains("private var annualPlanValueStrip: some View"), "Premium paywall must not restore the old value strip container.")
    try require(!paywall.contains("private func annualPlanValuePill(_ title: String) -> some View"), "Premium paywall must not restore the old pill helper.")
    try require(!paywall.contains("annualPlanValuePill("), "Premium paywall must not restore value pills.")
    try require(!paywall.contains("private func premiumProofLine(icon: String, title: String) -> some View"), "Fallback paywall must not keep the old proof-line helper.")
    try require(!paywall.contains("private func productProofLine(icon: String, title: String) -> some View"), "Loaded product row must not keep the old proof-line helper.")

    let sharedValueStrip = try section(
        paywall,
        from: "struct PaywallValueStepList: View",
        to: "// MARK: - Product Row"
    )
    let productValueStrip = try section(
        paywall,
        from: "struct ProductRow: View",
        to: "    private var planTitle: String"
    )

    for (name, text) in [
        ("Live value step list", sharedValueStrip),
        ("Product value strip", productValueStrip)
    ] {
        try require(!text.contains("Image(systemName: icon)"), "\(name) must not render decorative per-line icons.")
        try require(!text.contains(".frame(width: 4.5, height: 4.5)"), "\(name) must not keep the old dot-marker proof list.")
    }

    try requireContains(developmentStatus, "Premium Proof-Line Icon Restraint", "DEVELOPMENT_STATUS.md must record this Premium icon-restraint pass.")
    try requireContains(developmentStatus, screenshotPath, "DEVELOPMENT_STATUS.md must record the Premium proof-line screenshot evidence.")
    try requireContains(designQA, "Premium Proof-Line Icon Restraint", "DESIGN_QA.md must record this Premium icon-restraint pass.")
    try requireContains(designQA, screenshotPath, "DESIGN_QA.md must record the Premium proof-line screenshot evidence.")
    try requireContains(mobbinReferences, "Premium Proof-Line Icon Restraint", "MOBBIN_REFERENCES.md must record the Mobbin references used for this icon-restraint pass.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d", "Mobbin references must cite the inspected Opal paywall reference.")
    try requireContains(mobbinReferences, "https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2", "Mobbin references must cite the inspected WhatsApp linked-devices reference.")
    try requireContains(physicalQA, "Premium Proof-Line Icon Restraint", "PHYSICAL_DEVICE_QA.md must keep this source/design proof separate from StoreKit and real blocking proof.")
    try requireContains(physicalQA, screenshotPath, "PHYSICAL_DEVICE_QA.md must record the Premium proof-line screenshot evidence.")
    try requireContains(physicalQA, "This pass does **not** prove StoreKit sandbox purchase", "PHYSICAL_DEVICE_QA.md must preserve the physical proof boundary.")
    try require(FileManager.default.fileExists(atPath: root.appendingPathComponent(screenshotPath).path), "Missing Premium proof-line screenshot evidence: \(screenshotPath)")

    print("Premium proof-line icon restraint verified: paid proof lines have been replaced by one quiet value line with Mobbin references and physical-proof boundary.")
} catch {
    let message = "Premium proof-line icon restraint verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
