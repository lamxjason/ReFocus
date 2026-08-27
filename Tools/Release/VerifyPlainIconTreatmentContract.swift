import Foundation

enum PlainIconTreatmentContractError: Error, CustomStringConvertible {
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
        throw PlainIconTreatmentContractError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw PlainIconTreatmentContractError.missingContract(message)
    }
}

func section(_ source: String, from start: String, to end: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw PlainIconTreatmentContractError.missingContract("Missing section start: \(start)")
    }
    guard let endRange = source[startRange.upperBound...].range(of: end) else {
        throw PlainIconTreatmentContractError.missingContract("Missing section end: \(end)")
    }
    return String(source[startRange.lowerBound..<endRange.lowerBound])
}

func sectionFrom(_ source: String, from start: String) throws -> String {
    guard let startRange = source.range(of: start) else {
        throw PlainIconTreatmentContractError.missingContract("Missing section start: \(start)")
    }
    return String(source[startRange.lowerBound...])
}

do {
    let brandIcon = try source("ReFocus/DesignSystem/ReFocusBrandIcon.swift")
    let focus = try source("ReFocus/Features/Timer/FocusSessionView.swift")
    let developmentStatus = try source("DEVELOPMENT_STATUS.md")
    let designQA = try source("DESIGN_QA.md")
    let mobbinReferences = try source("MOBBIN_REFERENCES.md")
    let physicalQA = try source("PHYSICAL_DEVICE_QA.md")

    let linkMark = try section(brandIcon, from: "struct ReFocusLinkMark: View", to: "struct ReFocusSharedListObject: View")
    let targetMark = try section(brandIcon, from: "struct ReFocusTargetMark: View", to: "struct ReFocusTabMark: View")
    let tabMark = try section(brandIcon, from: "struct ReFocusTabMark: View", to: "    private var symbolScale")
    let idle = try source("ReFocus/Features/Timer/FocusIdleView.swift")

    try require(
        !brandIcon.contains("struct ReFocusHeroObject") &&
            focus.contains("FocusIdleView(") &&
            idle.contains("Text(state.durationText)") &&
            idle.contains("Text(state.startActionTitle)") &&
            !focus.contains("private var focusSessionHeroCard: some View") &&
            !focus.contains("private struct ReFocusFocusGlyph") &&
            !idle.contains("ReFocusHeroObject("),
        "Live Start must lead with time and the start verb, not leftover hero cards or custom glyphs."
    )

    try require(
            linkMark.contains("Image(systemName: symbolName)") &&
            !linkMark.contains("shouldUseShell") &&
            !linkMark.contains("RoundedRectangle(") &&
            targetMark.contains("Image(systemName: symbolName)") &&
            targetMark.contains(".frame(width: size, height: size)") &&
            !targetMark.contains("shouldUseShell") &&
            !targetMark.contains("RoundedRectangle(") &&
            linkMark.contains("return \"globe\"") &&
            !linkMark.contains("return \"macbook.and.iphone\"") &&
            linkMark.contains("return \"iphone\"") &&
            linkMark.contains("return \"laptopcomputer\"") &&
            targetMark.contains("return \"square.grid.2x2\"") &&
            targetMark.contains("return \"globe\"") &&
            targetMark.contains("return \"shield\"") &&
            brandIcon.contains(".symbolRenderingMode(.monochrome)") &&
            !brandIcon.contains("struct ReFocusPresetPackMark"),
        "Ordinary link, target, and focus-status marks must render as one quiet branded family. Starter-pack marks stay deleted."
    )

    try require(
        tabMark.contains("return \"timer\"") &&
            tabMark.contains("return \"shield\"") &&
            tabMark.contains("return \"chart.bar\"") &&
            tabMark.contains("return \"slider.horizontal.3\"") &&
            !tabMark.contains("lock.fill") &&
            !tabMark.contains("gearshape.fill") &&
            !tabMark.contains("private var tabMark") &&
            !tabMark.contains("private var focusMark") &&
            !tabMark.contains("private var blocksMark") &&
            !tabMark.contains("private var statsMark") &&
            !tabMark.contains("private var settingsMark") &&
            !tabMark.contains("Capsule("),
        "Primary tab icons must use the branded focus/protection marks plus quiet native utility symbols without old underline ornaments."
    )

    try require(
        developmentStatus.contains("Plain Icon Treatment Follow-Up") &&
            designQA.contains("Plain Icon Treatment Follow-Up") &&
            mobbinReferences.contains("Plain Icon Treatment Follow-Up") &&
            physicalQA.contains("Plain Icon Treatment Follow-Up") &&
            developmentStatus.contains("VerifyPlainIconTreatmentContract.swift"),
        "Audit ledgers must record the plain icon treatment pass and verifier."
    )

    print("Plain icon treatment verified: Focus removes the decorative center object, ordinary marks use the branded icon family, and primary tabs stay quiet.")
} catch {
    let message = "Plain icon treatment verification failed: \(error)\n"
    FileHandle.standardError.write(Data(message.utf8))
    exit(1)
}
