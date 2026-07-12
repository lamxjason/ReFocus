import Foundation

enum NativeScreenTimeIconNoChromeContractError: Error, CustomStringConvertible {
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
let iconProofPath = "scratch/qa/native-screen-time-icon-no-chrome-20260623/refocus-app-icon-no-inner-border.png"
let appsSurfacePath = "scratch/qa/native-screen-time-icon-no-chrome-20260623/iphone17-apps-native-icon-slot.png"

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw NativeScreenTimeIconNoChromeContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func requireFile(_ path: String) throws {
    guard FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path) else {
        throw NativeScreenTimeIconNoChromeContractError.missingFile(path)
    }
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw NativeScreenTimeIconNoChromeContractError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message)\nUnexpected: \(token)")
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw NativeScreenTimeIconNoChromeContractError.violation("Missing section start: \(start)")
    }

    let rest = text[startRange.lowerBound..<text.endIndex]
    guard let endRange = rest.range(of: end) else {
        throw NativeScreenTimeIconNoChromeContractError.violation("Missing section end after \(start): \(end)")
    }

    return String(rest[..<endRange.lowerBound])
}

func requireOrder(_ text: String, _ tokens: [String], _ message: String) throws {
    var lastIndex: String.Index?

    for token in tokens {
        guard let range = text.range(of: token) else {
            throw NativeScreenTimeIconNoChromeContractError.violation("Missing ordered token: \(token)")
        }

        if let lastIndex {
            try require(lastIndex < range.lowerBound, message)
        }

        lastIndex = range.lowerBound
    }
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let selectedRail = try source("ReFocus/Features/Apps/AppSelectionRemovalRail.swift")
    let selectedChromeVerifier = try source("Tools/Release/VerifySelectedAppIconChromeContract.swift")
    let summaryVerifier = try source("Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift")
    let designQA = try source("DESIGN_QA.md")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let selectedSummaryTokenIcon = try section(
        brandIcon,
        from: "private func tokenIcon",
        to: "}\n}\n#endif"
    )
    let selectedRailIcon = try section(
        selectedRail,
        from: "private struct ScreenTimeTokenIdentityIcon",
        to: "#endif"
    )

    try requireOrder(
        brandIcon,
        [
            "struct ReFocusPresetPackMark: View",
            "struct ReFocusTabMark: View",
            "#if os(iOS)\nstruct ReFocusScreenTimeTargetIcon: View"
        ],
        "Preset and tab fallback marks must stay outside the iOS selected-token helper so object-icon contracts cannot accidentally read token clipping as fallback chrome."
    )

    for selectedIconSection in [selectedSummaryTokenIcon, selectedRailIcon] {
        try requireContains(
            selectedIconSection,
            ".frame(width: size, height: size)",
            "Selected Screen Time artwork must stay in a stable slot."
        )
        try requireNotContains(
            selectedIconSection,
            ".scaleEffect(",
            "Selected Screen Time artwork must not be artificially enlarged."
        )
        try requireNotContains(
            selectedIconSection,
            ".clipShape(RoundedRectangle(",
            "Selected Screen Time artwork must not be clipped into a ReFocus-made rounded shell."
        )
        try requireNotContains(
            selectedIconSection,
            ".background",
            "Selected Screen Time artwork must not receive a ReFocus background tile."
        )
        try requireNotContains(
            selectedIconSection,
            ".overlay",
            "Selected Screen Time artwork must not receive an icon overlay."
        )
        try requireNotContains(
            selectedIconSection,
            ".strokeBorder",
            "Selected Screen Time artwork must not receive a ReFocus border."
        )
    }

    try requireContains(
        selectedSummaryTokenIcon,
        "Apple's Screen Time token label already supplies the native icon shape.",
        "The shared compact token helper must explain why it does not add a shell."
    )
    try requireContains(
        selectedRailIcon,
        "FamilyControls labels already draw real app/category/site artwork.",
        "The selected-row token helper must explain why it does not add a shell."
    )

    for verifier in [selectedChromeVerifier, summaryVerifier] {
        try requireContains(
            verifier,
            "forced scale",
            "Icon contracts must reject the old forced-scale treatment."
        )
        try requireContains(
            verifier,
            "clip",
            "Icon contracts must reject the old rounded clipping shell."
        )
    }

    try requireFile(iconProofPath)
    try requireFile(appsSurfacePath)

    for ledger in [designQA, developmentStatus, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Native Screen Time Icon No-Chrome Follow-Up",
            "Ledgers must record the native selected-app no-chrome follow-up."
        )
        try requireContains(
            ledger,
            "VerifyNativeScreenTimeIconNoChromeContract.swift",
            "Ledgers must name the no-chrome selected-app icon verifier."
        )
        try requireContains(
            ledger,
            iconProofPath,
            "Ledgers must cite the fresh app-icon no-inner-border proof."
        )
        try requireContains(
            ledger,
            appsSurfacePath,
            "Ledgers must cite the Apps surface screenshot used for this source/simulator pass."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9",
            "Ledgers must cite the Opal selected-app row reference."
        )
        try requireContains(
            ledger,
            "https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf",
            "Ledgers must cite the Opal app picker row reference."
        )
    }

    try requireContains(
        physicalQA,
        "does **not** prove real selected Screen Time app icons",
        "Physical QA must keep real selected iPhone app icon proof separate from source/simulator proof."
    )

    print("Native Screen Time icon no-chrome verified: selected token artwork uses native labels in stable slots, with no forced scale, clip shell, background, overlay, or border.")
} catch {
    let message = "Native Screen Time icon no-chrome verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
