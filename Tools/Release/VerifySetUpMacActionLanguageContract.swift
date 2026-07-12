import Foundation

enum SetUpMacActionLanguageError: Error, CustomStringConvertible {
    case missingFile(String)
    case failed(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .failed(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SetUpMacActionLanguageError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SetUpMacActionLanguageError.failed(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), message)
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), message)
}

let visibleSources = [
    "ReFocus/Core/Managers/ScheduleManager.swift",
    "ReFocus/Core/Managers/TimerSyncManager.swift",
    "ReFocus/Features/Premium/PremiumPaywallView.swift",
    "ReFocus/Features/Settings/SettingsView.swift",
    "ReFocus/Features/Websites/WebsiteListView.swift",
    "ReFocus/Platform/macOS/MacFocusView.swift",
    "ReFocus/Platform/macOS/MacWebsitesView.swift",
    "ReFocus/Platform/macOS/NetworkExtensionManager.swift"
]

do {
    var sourcesByPath: [String: String] = [:]
    for path in visibleSources {
        let text = try source(path)
        sourcesByPath[path] = text
        try requireNotContains(
            text,
            "\"Fix Mac\"",
            "\(path) must use the friendlier visible action `Set up Mac` instead of `Fix Mac`."
        )
        try requireNotContains(
            text,
            "Use Fix Mac",
            "\(path) must not ask users to use `Fix Mac`; the action is `Set up Mac`."
        )
        try requireNotContains(
            text,
            "Fix Mac before",
            "\(path) must not use `Fix Mac` in visible refusal copy."
        )
    }

    let websites = sourcesByPath["ReFocus/Features/Websites/WebsiteListView.swift"] ?? ""
    let macWebsites = sourcesByPath["ReFocus/Platform/macOS/MacWebsitesView.swift"] ?? ""
    let macFocus = sourcesByPath["ReFocus/Platform/macOS/MacFocusView.swift"] ?? ""
    let settings = sourcesByPath["ReFocus/Features/Settings/SettingsView.swift"] ?? ""
    let premium = sourcesByPath["ReFocus/Features/Premium/PremiumPaywallView.swift"] ?? ""
    let scheduleManager = sourcesByPath["ReFocus/Core/Managers/ScheduleManager.swift"] ?? ""
    let timerSync = sourcesByPath["ReFocus/Core/Managers/TimerSyncManager.swift"] ?? ""
    let networkExtension = sourcesByPath["ReFocus/Platform/macOS/NetworkExtensionManager.swift"] ?? ""
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")

    for appSource in [websites, macWebsites] {
        try requireContains(
            appSource,
            "return \"Set up Mac\"",
            "Website setup surfaces must route unsigned Mac states through `Set up Mac`."
        )
    }

    try requireContains(
        macFocus,
        "return \"Set up Mac\"",
        "Mac Focus must use `Set up Mac` before browser blocking can be trusted."
    )
    try requireContains(
        settings,
        "macBlockingNeedsSignedBuild ? \"Set up Mac\" : \"Turn on\"",
        "Settings rows must use `Set up Mac` for the signed-build repair path."
    )
    try requireContains(
        settings,
        "if diagnosticsNeedsMacSignedBuildFix { return \"Set up Mac\" }",
        "Protection Check must use `Set up Mac` as the primary action."
    )
    try requireContains(
        premium,
        "return \"Set up Mac\"",
        "Premium setup must use `Set up Mac` when the running Mac cannot block Chrome yet."
    )
    try requireContains(
        scheduleManager,
        "return \"Set up Mac\"",
        "Automatic schedule refusals must use `Set up Mac` for Mac website setup."
    )
    try requireContains(
        timerSync,
        "return \"Chrome still opens. Set up Mac before starting Focus.\"",
        "Start refusal copy must keep the Chrome outcome and use the friendlier setup action."
    )
    try requireContains(
        networkExtension,
        "status = \"Chrome not blocked\"",
        "NetworkExtensionManager must keep the low-level unsigned-filter state in plain browser language."
    )
    try requireContains(
        networkExtension,
        "return \"Mac app cannot block websites yet.\"",
        "NetworkExtensionManager must keep technical signing details out of the visible error description."
    )

    for ledger in [developmentStatus, designQA, physicalQA, mobbinReferences] {
        try requireContains(
            ledger,
            "Set Up Mac Action Language",
            "All ledgers must record the Set Up Mac action-language pass."
        )
    }

    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918",
        "Mobbin references must cite the Opal setup prerequisite reference."
    )
    try requireContains(
        mobbinReferences,
        "https://mobbin.com/screens/aa96680a-12b9-4449-9a64-d8f4a162fba0",
        "Mobbin references must cite the WhatsApp linked-device setup reference."
    )

    print("Set Up Mac action language verified: visible Mac repair actions use friendly setup copy while diagnostics keep exact signing details behind the action.")
} catch {
    let message = "Set Up Mac action language verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
