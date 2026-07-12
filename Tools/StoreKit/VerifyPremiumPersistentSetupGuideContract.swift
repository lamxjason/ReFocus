import Foundation

enum PremiumPersistentSetupGuideContractError: Error, CustomStringConvertible {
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
        throw PremiumPersistentSetupGuideContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PremiumPersistentSetupGuideContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(text.contains(needle), "\(message)\nMissing: \(needle)")
}

func requireNotContains(_ text: String, _ needle: String, _ message: String) throws {
    try require(!text.contains(needle), "\(message)\nForbidden: \(needle)")
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let premium = try source("ReFocus/Features/Premium/PremiumPaywallView.swift")
    let ledgers = try [
        source("DEVELOPMENT_STATUS.md"),
        source("DESIGN_QA.md"),
        source("MOBBIN_REFERENCES.md"),
        source("PHYSICAL_DEVICE_QA.md")
    ]

    try requireContains(settings, "premiumProtectionSetupPanel", "Settings paid state must keep the persistent setup card.")
    try requireContains(settings, "Text(premiumProtectionSetupTitle)", "Settings setup card must route title through one helper.")
    try requireContains(settings, "Text(premiumProtectionSetupSummary)", "Settings setup card must route summary through one helper.")
    try requireContains(settings, "DisclosureGroup(isExpanded: $premiumProtectionDetailsExpanded)", "Settings setup details must remain tucked behind Details.")
    try requireContains(settings, #"title: connectedDevicesCurrentDeviceNoun"#, "Settings setup details must title the current device as Mac/iPhone.")
    try requireContains(settings, #"title: connectedDevicesOtherDeviceLabel"#, "Settings setup details must title the paired device as Mac/iPhone.")
    try requireContains(settings, #"if !deviceRegistry.currentDeviceIsRegistered { return "Save on \(connectedDevicesCurrentDeviceNoun)" }"#, "Settings primary action must name the current-device setup action directly.")
    try requireContains(settings, #"return "Open \(connectedDevicesOtherDeviceLabel)""#, "Settings must keep one concrete Mac/iPhone route action.")
    try requireContains(settings, #"return "Open ReFocus on \(connectedDevicesOtherDeviceLabel).""#, "Settings must keep plain Mac/iPhone handoff copy.")
    try requireContains(settings, "Turn on Safari", "Settings must keep iPhone website setup action.")
    try requireContains(settings, "Turn on Mac", "Settings must keep Mac website setup action.")
    try requireContains(settings, "Start Focus", "Settings must keep Focus as the ready action.")

    try requireContains(premium, #"Text(isRetryingPremiumSetupSync ? "Saving" : "Save on \(currentDeviceName)")"#, "Premium setup CTA must use one concrete Mac/iPhone save action.")
    try requireContains(premium, #"return "Add sites once.""#, "Premium setup summary must route empty paid accounts toward adding sites.")
    try requireContains(premium, #"return "Sites saved. Apps stay on \(currentDeviceName).""#, "Premium setup summary must stay count-free and result-led.")
    try requireContains(premium, #"return "\(currentDeviceName) is set up for saved sites.""#, "Premium device detail must use concrete saved-sites copy.")

    for oldPhrase in [
        "Set up this",
        "Connect this",
        "Link this device",
        "Use this list",
        "Same saved sites"
    ] {
        try requireNotContains(settings, oldPhrase, "Settings premium setup must not regress to generic proof/setup wording.")
        try requireNotContains(premium, oldPhrase, "Premium setup must not regress to generic proof/setup wording.")
    }

    for ledger in ledgers {
        try requireContains(ledger, "Premium Paid Path Opal Calm Simplification", "Ledgers must record the current Opal/Calm premium setup pass.")
        try requireContains(ledger, "VerifyPremiumPersistentSetupGuideContract.swift", "Ledgers must cite the persistent setup guide guard.")
    }

    print("Premium persistent setup guide verified: paid Settings and Premium setup keep one simple action, concrete details, and tucked setup rows.")
} catch {
    let message = "Premium persistent setup guide verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
