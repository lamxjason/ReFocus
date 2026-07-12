import Foundation

enum SettingsOpalCalmSentenceCaseSectionsError: Error, CustomStringConvertible {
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
let passTitle = "Settings Opal Calm Sentence Case Sections"
let ledgerHeader = "## 2026-06-26 Settings Opal Calm Sentence Case Sections"
let mobbinHeader = "## 2026-06-26: Settings Opal Calm Sentence Case Sections"
let opalCalmReferences = [
    "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509",
    "https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b",
    "https://mobbin.com/screens/2b27afad-7efd-4e3f-9aee-d5122e18d6a0",
    "https://mobbin.com/screens/658bc582-2421-4474-9dda-3dd05b6cadb1"
]
let forbiddenDesignReferences = ["WhatsApp", "Waterllama", "Headspace", "Duolingo", "Todoist", "Brave", "Starlink", "Tailscale", "Phantom", "Proton", "Zoom", "SmartThings"]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SettingsOpalCalmSentenceCaseSectionsError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SettingsOpalCalmSentenceCaseSectionsError.violation(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func section(_ text: String, from heading: String) throws -> String {
    guard let start = text.range(of: heading) else {
        throw SettingsOpalCalmSentenceCaseSectionsError.violation("Missing section: \(heading)")
    }
    let remaining = start.upperBound..<text.endIndex
    let next = text.range(of: "\n## ", range: remaining)?.lowerBound ?? text.endIndex
    return String(text[start.lowerBound..<next])
}

do {
    let settings = try source("ReFocus/Features/Settings/SettingsView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    for token in [
        #"Text("Privacy")"#,
        #"Text("Billing summary")"#,
        #"Text("More focus tools")"#,
        #"Text("Mac and iPhone")"#,
        #"Text("Data & privacy")"#,
        #"Text("Local apps")"#,
        #"Text("Experience")"#,
        #"Text("Accountability")"#,
        #"Text("Notifications")"#,
        #"Text("System Focus")"#,
        #"Text("Blocking")"#,
        #"Text("About")"#
    ] {
        try requireContains(settings, token, "Settings visible section labels must be sentence case.")
    }

    for forbidden in [
        #"Text("PRIVACY")"#,
        #"Text("BILLING SUMMARY")"#,
        #"Text("MORE FOCUS TOOLS")"#,
        #"Text("DEVICE SYNC")"#,
        #"Text("DATA & PRIVACY")"#,
        #"Text("LOCAL APPS")"#,
        #"Text("EXPERIENCE")"#,
        #"Text("ACCOUNTABILITY")"#,
        #"Text("NOTIFICATIONS")"#,
        #"Text("SYSTEM FOCUS")"#,
        #"Text("BLOCKING")"#,
        #"Text("ABOUT")"#
    ] {
        try requireNotContains(settings, forbidden, "Settings should not use loud all-caps section labels.")
    }

    let ledgers = [
        ("DEVELOPMENT_STATUS.md", developmentStatus, ledgerHeader),
        ("DESIGN_QA.md", designQA, ledgerHeader),
        ("PHYSICAL_DEVICE_QA.md", physicalQA, ledgerHeader),
        ("MOBBIN_REFERENCES.md", mobbinReferences, mobbinHeader)
    ]

    for (path, text, heading) in ledgers {
        let current = try section(text, from: heading)
        try requireContains(current, passTitle, "\(path) must record this sentence-case Settings pass.")
        try requireContains(current, "VerifySettingsOpalCalmSentenceCaseSectionsContract.swift", "\(path) must record this guard.")
        try requireContains(current, "Opal", "\(path) current section must cite Opal.")
        try requireContains(current, "Calm", "\(path) current section must cite Calm.")
        try requireContains(current, "sentence case", "\(path) current section must describe the label treatment.")
        try requireContains(current, "Billing summary", "\(path) current section must include an updated Settings label.")
        try requireContains(current, "Data & privacy", "\(path) current section must include an updated Settings label.")
        for reference in opalCalmReferences {
            try requireContains(current, reference, "\(path) current section must cite fresh Opal/Calm settings references.")
        }
        for forbidden in forbiddenDesignReferences {
            try requireNotContains(current, forbidden, "\(path) current section must stay limited to Opal/Calm design references.")
        }
    }

    try requireContains(physicalQA, "does **not** prove StoreKit sandbox purchase", "Physical QA must keep wording proof separate from real purchase/blocking/sync proof.")

    print("Settings Opal/Calm sentence-case sections verified: Settings labels are calm, sentence-case, current ledgers cite only Opal and Calm, and old all-caps labels are banned from Settings source.")
} catch {
    let message = "Settings Opal/Calm sentence-case sections verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
