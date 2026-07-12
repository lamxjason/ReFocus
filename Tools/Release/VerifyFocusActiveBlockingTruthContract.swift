import Foundation

enum FocusActiveBlockingTruthContractError: Error, CustomStringConvertible {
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
        throw FocusActiveBlockingTruthContractError.missingFile(path)
    }

    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw FocusActiveBlockingTruthContractError.missingContract(message)
    }
}

func requireContains(_ text: String, _ token: String, _ message: String) throws {
    try require(text.contains(token), "\(message)\nMissing: \(token)")
}

func requireOrder(_ text: String, _ first: String, _ second: String, _ message: String) throws {
    guard let firstRange = text.range(of: first), let secondRange = text.range(of: second) else {
        throw FocusActiveBlockingTruthContractError.missingContract("\(message)\nMissing ordered token.")
    }

    try require(firstRange.lowerBound < secondRange.lowerBound, message)
}

func section(_ text: String, from start: String, to end: String) throws -> String {
    guard let startRange = text.range(of: start) else {
        throw FocusActiveBlockingTruthContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = text[startRange.upperBound...].range(of: end) else {
        throw FocusActiveBlockingTruthContractError.missingContract("Missing section end: \(end)")
    }

    return String(text[startRange.lowerBound..<endRange.lowerBound])
}

do {
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let macFocus = try source("ReFocus/Platform/macOS/MacFocusView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let iosHeroSubtitle = try section(
        focus,
        from: "private var heroSubtitle: String",
        to: "private var scheduleMetricValue: String"
    )
    let macHeroSubtitle = try section(
        macFocus,
        from: "private var heroSubtitle: String",
        to: "private var macSharedListTone: ReFocusLinkMark.Tone"
    )
    let macHeroStateTitle = try section(
        macFocus,
        from: "private var macHeroStateTitle: String",
        to: "private var macHeroStateDetail: String"
    )

    try requireContains(
        iosHeroSubtitle,
        "if needsSafariWebsiteBlockingSetup",
        "iOS active Focus subtitle must check Safari/site blocking readiness before claiming all distractions are blocked."
    )
    try requireContains(
        iosHeroSubtitle,
        "return sessionIsStrict ? \"Apps locked\" : \"Apps are blocked\"",
        "iOS active Focus subtitle must narrow the claim to apps when sites are only saved."
    )
    try requireContains(
        iosHeroSubtitle,
        "return sessionIsStrict ? \"Locked timer\" : \"Timer running\"",
        "iOS active Focus subtitle must say timer running when saved sites are not blocking here."
    )
    try requireOrder(
        iosHeroSubtitle,
        "if needsSafariWebsiteBlockingSetup",
        "return sessionIsStrict ? \"Session locked\" : \"Distractions are blocked\"",
        "iOS must not reach the all-distractions blocked headline before the site-blocking setup guard."
    )

    try requireContains(
        macHeroStateTitle,
        "if activeBlockedSiteCount > 0 && !networkManager.isEnabled",
        "Mac active Focus title must check Network Filter readiness before saying Blocking now."
    )
    try requireContains(
        macHeroStateTitle,
        "return activeBlockedAppCount > 0 ? \"Apps blocking\" : \"Timer running\"",
        "Mac active Focus title must narrow the active claim when sites cannot block."
    )
    try requireOrder(
        macHeroStateTitle,
        "if activeBlockedSiteCount > 0 && !networkManager.isEnabled",
        "return activeBlockedAppCount + activeBlockedSiteCount > 0 ? \"Blocking now\" : \"Timer only\"",
        "Mac must not say Blocking now before the Network Filter setup guard."
    )
    try requireContains(
        macHeroSubtitle,
        "return sessionIsStrict ? \"Apps locked\" : \"Apps are blocked\"",
        "Mac active Focus subtitle must narrow the claim to apps when website filtering is off."
    )
    try requireContains(
        macHeroSubtitle,
        "return sessionIsStrict ? \"Locked timer\" : \"Timer running\"",
        "Mac active Focus subtitle must say timer running when only saved sites are selected and filtering is off."
    )
    try requireOrder(
        macHeroSubtitle,
        "if activeBlockedSiteCount > 0 && !networkManager.isEnabled",
        "return sessionIsStrict ? \"Session locked\" : \"Distractions are blocked\"",
        "Mac must not reach the all-distractions blocked headline before the Network Filter setup guard."
    )

    for ledger in [developmentStatus, designQA, mobbinReferences, physicalQA] {
        try requireContains(
            ledger,
            "Focus Active Blocking Truth",
            "Ledgers must record the Focus active blocking truth pass."
        )
    }

    print("Focus active blocking truth verified: active Focus headlines only claim blocking that the current device can actually enforce.")
} catch {
    let message = "Focus active blocking truth verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
