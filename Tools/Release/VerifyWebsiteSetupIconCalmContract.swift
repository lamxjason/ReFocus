import Foundation

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func read(_ path: String) throws -> String {
    try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
}

func requireContains(_ source: String, _ needle: String, _ message: String) throws {
    guard source.contains(needle) else {
        throw NSError(domain: "VerifyWebsiteSetupIconCalmContract", code: 1, userInfo: [
            NSLocalizedDescriptionKey: message + "\nMissing: \(needle)"
        ])
    }
}

func requireNotContains(_ source: String, _ needle: String, _ message: String) throws {
    guard !source.contains(needle) else {
        throw NSError(domain: "VerifyWebsiteSetupIconCalmContract", code: 2, userInfo: [
            NSLocalizedDescriptionKey: message + "\nUnexpected: \(needle)"
        ])
    }
}

let sharedWebsites = try read("ReFocus/Features/Websites/WebsiteListView.swift")
let macWebsites = try read("ReFocus/Platform/macOS/MacWebsitesView.swift")
let iconography = try read("ReFocus/DesignSystem/ReFocusIconography.swift")

try requireContains(iconography, "static let devicePair = \"macbook.and.iphone\"", "Simulator website setup should use the actual Mac and iPhone handoff icon.")
try requireContains(iconography, "static let networkSetup = \"shield\"", "Website setup should use a familiar protection object icon.")
try requireContains(iconography, "static let diagnostics = \"gearshape\"", "Impossible Mac setup should keep a clear diagnostic icon.")

try requireContains(
    sharedWebsites,
    "if isIOSSimulatorBuild { return ReFocusIconography.Website.devicePair }",
    "Simulator website setup should show the Mac and iPhone handoff icon instead of a Safari compass."
)

try requireContains(
    sharedWebsites,
    "return contentBlocker.isEnabled ? ReFocusIconography.Website.platformPrepared : ReFocusIconography.Website.networkSetup",
    "iPhone website setup should use a simple shield/protection icon instead of the awkward Safari compass."
)

try requireNotContains(
    sharedWebsites,
    "Image(systemName: ReFocusIconography.Website.safari)",
    "The Websites surface must not show the awkward Safari compass icon for setup."
)

try requireNotContains(
    sharedWebsites,
    "Image(systemName: ReFocusIconography.Website.safariPrepared)",
    "The Websites surface must use protection status icons instead of Safari compass variants."
)

try requireContains(
    sharedWebsites,
    "if !networkManager.isEnabled && macBlockingNeedsSignedBuild { return ReFocusIconography.Website.diagnostics }",
    "Shared Websites should reserve the diagnostic icon for signed-build Mac failures."
)

try requireContains(
    sharedWebsites,
    "if !platformProtectionIsReady { return currentDeviceSetupIcon }",
    "Shared Websites normal setup actions should use the current device icon."
)

try requireContains(
    macWebsites,
    "if macBlockingNeedsSignedBuild { return ReFocusIconography.Website.diagnostics }",
    "Mac Websites should reserve the diagnostic icon for signed-build failures."
)

try requireContains(
    macWebsites,
    "if !networkManager.isEnabled { return ReFocusIconography.Website.networkSetup }",
    "Mac Websites normal setup should use the open-lock setup icon."
)

try require(
    !sharedWebsites.contains("websiteBlockingTestIcon") &&
        !macWebsites.contains("websiteBlockingTestIcon") &&
        !sharedWebsites.contains("websiteBlockingTestRow") &&
        !macWebsites.contains("websiteBlockingTestRow"),
    "Sites must not remount leftover blocking-test icons."
)
let sharedIconBody = try sharedWebsites.slice(from: "private var savedWebsiteRowActionIcon: String {", to: "private var savedWebsiteRowActionHelp")
try requireNotContains(
    sharedIconBody,
    "setupWarning",
    "Live saved-site action icons should not show a warning triangle for normal setup."
)

let macIconBody = try macWebsites.slice(from: "private var savedWebsiteRowActionIcon: String {", to: "private var savedWebsiteRowActionHelp")
try requireNotContains(
    macIconBody,
    "setupWarning",
    "Mac saved-site action icons should not show a warning triangle for normal setup."
)

print("Website setup icon calm contract verified: normal setup uses shield/device handoff icons; diagnostic icon is reserved for signed-build failures.")

extension String {
    func slice(from start: String, to end: String) throws -> String {
        guard let startRange = range(of: start) else {
            throw NSError(domain: "VerifyWebsiteSetupIconCalmContract", code: 3, userInfo: [
                NSLocalizedDescriptionKey: "Missing start marker: \(start)"
            ])
        }

        guard let endRange = range(of: end, range: startRange.upperBound..<endIndex) else {
            throw NSError(domain: "VerifyWebsiteSetupIconCalmContract", code: 4, userInfo: [
                NSLocalizedDescriptionKey: "Missing end marker: \(end)"
            ])
        }

        return String(self[startRange.lowerBound..<endRange.lowerBound])
    }
}
