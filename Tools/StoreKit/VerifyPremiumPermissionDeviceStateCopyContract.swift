import Foundation

enum PremiumPermissionDeviceStateCopyError: Error, CustomStringConvertible {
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
        throw PremiumPermissionDeviceStateCopyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPermissionDeviceStateCopyError.violation(message)
    }
}

func section(_ source: String, from startToken: String, to endToken: String) throws -> String {
    guard let start = source.range(of: startToken) else {
        throw PremiumPermissionDeviceStateCopyError.violation("Missing section start: \(startToken)")
    }
    guard let end = source.range(of: endToken, range: start.upperBound..<source.endIndex) else {
        throw PremiumPermissionDeviceStateCopyError.violation("Missing section end after \(startToken): \(endToken)")
    }

    return String(source[start.lowerBound..<end.lowerBound])
}

do {
    let paywall = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let deviceReadiness = try section(settings, from: "private var connectedDevicesReadinessStatus: String", to: "// MARK: - Protection Diagnostics")

    try require(
        paywall.contains("iPhone app blocking is allowed.") &&
            paywall.contains("status: blockEnforcementManager.isScreenTimeAuthorized ? \"Allowed\" : \"Needed\"") &&
            paywall.contains("Mac app blocking is allowed.") &&
            paywall.contains("status: macAppBlocker.hasAccessibilityPermission ? \"Allowed\" : \"Needed\""),
        "Premium setup permission rows must say Allowed, not Ready, when local app-blocking permission is granted."
    )

    try require(
        !paywall.contains("iPhone can block selected apps during Focus.") &&
            !paywall.contains("status: blockEnforcementManager.isScreenTimeAuthorized ? \"Ready\" : \"Needed\"") &&
            !paywall.contains("Mac can block selected apps during Focus.") &&
            !paywall.contains("status: macAppBlocker.hasAccessibilityPermission ? \"Ready\" : \"Needed\""),
        "Premium setup must not imply permission alone proves real blocking."
    )

    try require(
        settings.contains("if deviceRegistry.hasRecentlySeenOtherDevice { return \"On\" }") &&
            settings.contains("if deviceRegistry.currentDeviceIsRegistered { return \"On\" }") &&
            settings.contains("return \"Sign in with Apple.\"") &&
            settings.contains("return \"Saved here. Open \\(connectedDevicesOtherDeviceLabel).\"") &&
            settings.contains("return \"Save on \\(connectedDevicesCurrentDeviceNoun).\"") &&
            settings.contains("title: \"Connected devices\""),
        "Settings device setup must use plain saved-sites language in the paid protection check."
    )

    try require(
            !deviceReadiness.contains("return \"Linked\"") &&
            !deviceReadiness.contains("if deviceRegistry.currentDeviceIsRegistered { return \"Ready\" }") &&
            !deviceReadiness.contains("Sign in to link this device.") &&
            !deviceReadiness.contains("linked recently.") &&
            !deviceReadiness.contains("Add this device before linking your other one.") &&
            !deviceReadiness.contains("Set up this device before opening the other one.") &&
            !deviceReadiness.contains("title: \"Linked devices\""),
        "Settings paid protection check must not use linked/ready copy for setup states."
    )

    try require(
        mobbinReferences.contains("Premium Paid Path Opal Calm Simplification") &&
            mobbinReferences.contains("https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978") &&
            mobbinReferences.contains("https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365") &&
            mobbinReferences.contains("https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c") &&
            mobbinReferences.contains("https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a"),
        "Mobbin reference ledger must record only Opal and Calm references for this paid setup copy pass."
    )

    try require(
        designQA.contains("Premium Paid Path Opal Calm Simplification") &&
            designQA.contains("VerifyPremiumPermissionDeviceStateCopyContract.swift") &&
            developmentStatus.contains("Premium Paid Path Opal Calm Simplification") &&
            developmentStatus.contains("Allowed") &&
            physicalQA.contains("Premium Paid Path Opal Calm Simplification") &&
            physicalQA.contains("does **not** prove StoreKit sandbox purchase"),
        "Design, development, and physical QA ledgers must record this source/copy pass and its proof boundary."
    )

    print("Premium permission/device-state copy verified: paid setup says Allowed, On/Open/Save, and saved sites instead of Ready or Linked, with Opal/Calm references and physical-proof boundaries recorded.")
} catch {
    let message = "Premium permission/device-state copy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
