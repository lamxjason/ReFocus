import Foundation

enum SupabaseSyncConfigTruthContractError: Error, CustomStringConvertible {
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
let currentPass = "Supabase Sync Configuration Truth"
let policy = "Current design reference rule: new wording and design-language passes use Opal and Calm only. Older entries are historical audit notes, not active design direction."
let forbiddenCurrentReferences = ["WhatsApp", "Waterllama", "Headspace", "Duolingo", "Todoist", "Brave", "Starlink", "Ahead", "Withings", "Maze", "Origin"]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw SupabaseSyncConfigTruthContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw SupabaseSyncConfigTruthContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message) Missing: \(token)")
}

func requireNotContains(_ text: String, _ token: String, _ message: String) throws {
    try require(!text.contains(token), "\(message) Unexpected: \(token)")
}

func section(_ text: String, from start: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw SupabaseSyncConfigTruthContractError.missingContract("Missing section: \(start)")
    }
    let remainingRange = startRange.upperBound..<text.endIndex
    let endRange = text.range(of: "\n## ", range: remainingRange)
    let endIndex = endRange?.lowerBound ?? text.endIndex
    return String(text[startRange.lowerBound..<endIndex])
}

do {
    let manager = try source("ReFocus/Core/Managers/SupabaseManager.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    try requireContains(manager, "private static let offlineSyncMessage = \"Sync is not available in this build. You can still use ReFocus on this device.\"", "SupabaseManager must use plain offline sync copy.")
    try requireContains(manager, "Self.hasValidConfiguration(", "SupabaseManager must validate runtime configuration before creating an online client.")
    try requireContains(manager, "url.scheme == \"https\"", "SupabaseManager must reject non-HTTPS sync endpoints.")
    try requireContains(manager, "!host.contains(\"placeholder\")", "SupabaseManager must reject placeholder Supabase hosts at runtime.")
    try requireContains(manager, "key.hasPrefix(\"sb_publishable_\") || key.hasPrefix(\"eyJ\")", "SupabaseManager must recognize only public Supabase key formats.")
    try requireContains(manager, "supabaseKey: hasValidConfiguration ? Self.supabaseAnonKey : \"invalid\"", "Offline fallback must not send the configured public key to a placeholder host.")
    try requireContains(manager, "return \"Sync is not available in this build.\"", "SupabaseError.invalidConfiguration must avoid vendor/debug language.")
    try requireNotContains(manager, "authError = \"Supabase is not configured correctly.", "Visible auth errors must not say Supabase.")

    let ledgers = [
        ("DEVELOPMENT_STATUS.md", developmentStatus, "## 2026-06-26 \(currentPass)"),
        ("DESIGN_QA.md", designQA, "## 2026-06-26 \(currentPass)"),
        ("MOBBIN_REFERENCES.md", mobbinReferences, "## 2026-06-26: \(currentPass)"),
        ("PHYSICAL_DEVICE_QA.md", physicalQA, "## 2026-06-26 \(currentPass)")
    ]

    for (path, text, header) in ledgers {
        try requireContains(text, policy, "\(path) must keep the Opal/Calm-only policy visible.")
        let current = try section(text, from: header)
        try requireContains(current, "VerifySupabaseSyncConfigTruthContract.swift", "\(path) must record this guard.")
        try requireContains(current, "VerifySupabaseContract.swift --live", "\(path) must record the live Supabase schema probe.")
        try requireContains(current, "Opal", "\(path) current section must cite Opal.")
        try requireContains(current, "Calm", "\(path) current section must cite Calm.")
        try requireContains(current, "https://mobbin.com/screens/1b48cc21-f8a1-4442-86e2-763ff355bc18", "\(path) must cite the inspected Opal account row.")
        try requireContains(current, "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509", "\(path) must cite the inspected Calm settings row.")
        try requireContains(current, "https://mobbin.com/screens/b32f6927-6566-43dd-b278-22aabc925efe", "\(path) must cite the inspected Calm support rows.")
        for forbidden in forbiddenCurrentReferences {
            try requireNotContains(current, forbidden, "\(path) current section must not cite non-Opal/Calm references.")
        }
    }

    try requireContains(physicalQA, "does **not** prove Apple sign-in, StoreKit sandbox purchase, signed-device blocking, or live Mac/iPhone runtime sync", "Physical QA must keep runtime proof boundaries explicit.")

    print("Supabase sync configuration truth verified: runtime config rejects placeholder/offline builds, live schema proof is ledgered, and visible sync errors avoid vendor language.")
} catch {
    let message = "Supabase sync configuration truth verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
