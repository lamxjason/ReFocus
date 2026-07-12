import Foundation

enum CurrentDesignReferencePolicyError: Error, CustomStringConvertible {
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
let policy = "Current design reference rule: new wording and design-language passes use Opal and Calm only. Older entries are historical audit notes, not active design direction."
let productPolicy = "Design wording and design language should use **Opal and Calm only** as current"
let currentHeaders = [
    "DEVELOPMENT_STATUS.md": "## 2026-06-26 Opal Calm Reference Lock",
    "DESIGN_QA.md": "## 2026-06-26 Opal Calm Reference Lock",
    "MOBBIN_REFERENCES.md": "## 2026-06-26: Opal Calm Reference Lock",
    "PHYSICAL_DEVICE_QA.md": "## 2026-06-26 Opal Calm Reference Lock"
]
let forbiddenReferences = ["WhatsApp", "Waterllama", "Headspace", "Duolingo", "Todoist", "Brave", "Starlink", "Ahead"]

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw CurrentDesignReferencePolicyError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw CurrentDesignReferencePolicyError.violation(message)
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
        throw CurrentDesignReferencePolicyError.violation("Missing current design section: \(start)")
    }
    let remainingRange = startRange.upperBound..<text.endIndex
    let endRange = text.range(of: "\n## ", range: remainingRange)
    let endIndex = endRange?.lowerBound ?? text.endIndex
    return String(text[startRange.lowerBound..<endIndex])
}

func swiftSourcesUnderReFocus() throws -> [(path: String, text: String)] {
    let refocusRoot = root.appendingPathComponent("ReFocus")
    guard let enumerator = FileManager.default.enumerator(at: refocusRoot, includingPropertiesForKeys: [.isRegularFileKey]) else {
        throw CurrentDesignReferencePolicyError.missingFile("ReFocus")
    }

    var sources: [(path: String, text: String)] = []
    for case let url as URL in enumerator where url.pathExtension == "swift" {
        let values = try url.resourceValues(forKeys: [.isRegularFileKey])
        guard values.isRegularFile == true else { continue }
        let relativePath = url.path.replacingOccurrences(of: root.path + "/", with: "")
        sources.append((relativePath, try String(contentsOf: url, encoding: .utf8)))
    }
    return sources
}

do {
    let productPrinciples = try source("PRODUCT_PRINCIPLES.md")
    try requireContains(productPrinciples, productPolicy, "PRODUCT_PRINCIPLES.md must lock current design wording/design language to Opal and Calm.")
    try requireContains(productPrinciples, "Opal is the reference for focus/blocking object language", "PRODUCT_PRINCIPLES.md must define Opal's role.")
    try requireContains(productPrinciples, "Calm is the\nreference for account, plan, settings, and quiet support rows", "PRODUCT_PRINCIPLES.md must define Calm's role.")

    let ledgers = [
        ("DESIGN_QA.md", try source("DESIGN_QA.md"), currentHeaders["DESIGN_QA.md"]!),
        ("DEVELOPMENT_STATUS.md", try source("DEVELOPMENT_STATUS.md"), currentHeaders["DEVELOPMENT_STATUS.md"]!),
        ("MOBBIN_REFERENCES.md", try source("MOBBIN_REFERENCES.md"), currentHeaders["MOBBIN_REFERENCES.md"]!),
        ("PHYSICAL_DEVICE_QA.md", try source("PHYSICAL_DEVICE_QA.md"), currentHeaders["PHYSICAL_DEVICE_QA.md"]!)
    ]

    for (path, text, currentHeader) in ledgers {
        try requireContains(text, policy, "\(path) must state the current Opal/Calm-only design reference rule.")
        try requireContains(text, "VerifyCurrentDesignReferencePolicyContract.swift", "\(path) must record the current design-source guard.")

        let current = try section(text, from: currentHeader)
        try requireContains(current, "Opal", "\(path) current section must cite Opal.")
        try requireContains(current, "Calm", "\(path) current section must cite Calm.")
        try requireContains(current, "https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d", "\(path) current policy lock must cite the inspected Opal settings reference.")
        try requireContains(current, "https://mobbin.com/screens/658bc582-2421-4474-9dda-3dd05b6cadb1", "\(path) current policy lock must cite the inspected Opal subscription/settings reference.")
        try requireContains(current, "https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509", "\(path) current policy lock must cite the inspected Calm settings reference.")
        try requireContains(current, "https://mobbin.com/screens/c1a1d6b0-50c1-42d6-be66-64c98eb58565", "\(path) current policy lock must cite the inspected Calm notification/settings reference.")
        for forbidden in forbiddenReferences {
            try requireNotContains(current, forbidden, "\(path) current design section must not cite non-Opal/Calm design-language references.")
        }
    }

    for (path, text) in try swiftSourcesUnderReFocus() {
        for forbidden in forbiddenReferences {
            try requireNotContains(text, forbidden, "\(path) active product source must not embed non-Opal/Calm design-reference language.")
        }
    }

    print("Current design reference policy verified: new/current design language is locked to Opal and Calm, with non-Opal/Calm references kept out of active source.")
} catch {
    let message = "Current design reference policy verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
