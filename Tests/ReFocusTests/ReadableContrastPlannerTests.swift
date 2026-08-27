import XCTest

final class ReadableContrastPlannerTests: XCTestCase {
    func testLeftoverUnusedReadableContrastPlannerStaysDeleted() throws {
        let testsDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let root = testsDir.deletingLastPathComponent().deletingLastPathComponent()

        let leftover = root.appendingPathComponent("ReFocus/Core/Models/ReadableContrastPlanner.swift")
        XCTAssertFalse(
            FileManager.default.fileExists(atPath: leftover.path),
            "Leftover unused ReadableContrastPlanner stays deleted."
        )

        let package = try String(contentsOf: root.appendingPathComponent("Package.swift"), encoding: .utf8)
        XCTAssertFalse(
            package.contains("ReadableContrastPlanner.swift"),
            "Package.swift must drop leftover unused ReadableContrastPlanner."
        )
        XCTAssertFalse(
            package.contains("enum ReadableContrastPlanner"),
            "Package.swift must not keep leftover unused ReadableContrastPlanner."
        )

        let designSystem = try String(contentsOf: root.appendingPathComponent("ReFocus/DesignSystem/DesignSystem.swift"), encoding: .utf8)
        XCTAssertTrue(
            designSystem.contains("static let textMuted = Color(hex: \"848A94\")"),
            "Live DesignSystem textMuted stays."
        )
        XCTAssertTrue(
            designSystem.contains("static let textTertiary = Color(hex: \"8B919E\")"),
            "Live DesignSystem textTertiary stays."
        )
        XCTAssertTrue(
            designSystem.contains("static let background = Color(hex: \"0B0C0F\")"),
            "Live DesignSystem field background stays."
        )
        XCTAssertTrue(
            designSystem.contains("static let backgroundElevated = Color(hex: \"16171C\")"),
            "Live DesignSystem elevated background stays."
        )
        XCTAssertTrue(
            designSystem.contains("static let backgroundCard = Color(hex: \"1C1D22\")"),
            "Live DesignSystem card background stays."
        )
        XCTAssertFalse(
            designSystem.contains("enum ReadableContrastPlanner"),
            "DesignSystem must not reintroduce leftover unused ReadableContrastPlanner."
        )

        let design = try String(contentsOf: root.appendingPathComponent("DESIGN.md"), encoding: .utf8)
        XCTAssertTrue(
            design.contains("Leftover unused `ReadableContrastPlanner` stays deleted"),
            "DESIGN.md must lock leftover unused ReadableContrastPlanner stays deleted."
        )
        XCTAssertTrue(
            design.contains("Live DesignSystem `textMuted` / `textTertiary` stay"),
            "DESIGN.md must lock live DesignSystem textMuted / textTertiary stay."
        )
    }
}
