import XCTest

final class DynamicTypeTypographyMapTests: XCTestCase {
    func testLeftoverUnusedDynamicTypeTypographyMapStaysDeleted() throws {
        let testsDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let root = testsDir.deletingLastPathComponent().deletingLastPathComponent()

        let leftover = root.appendingPathComponent("ReFocus/Core/Models/DynamicTypeTypographyMap.swift")
        XCTAssertFalse(
            FileManager.default.fileExists(atPath: leftover.path),
            "Leftover unused DynamicTypeTypographyMap stays deleted."
        )

        let package = try String(contentsOf: root.appendingPathComponent("Package.swift"), encoding: .utf8)
        XCTAssertFalse(
            package.contains("DynamicTypeTypographyMap.swift"),
            "Package.swift must drop leftover unused DynamicTypeTypographyMap."
        )
        XCTAssertFalse(
            package.contains("enum DynamicTypeTypographyMap"),
            "Package.swift must not keep leftover unused DynamicTypeTypographyMap."
        )

        let designSystem = try String(contentsOf: root.appendingPathComponent("ReFocus/DesignSystem/DesignSystem.swift"), encoding: .utf8)
        XCTAssertFalse(
            designSystem.contains("static let displayHero"),
            "Leftover unused displayHero stays deleted."
        )
        XCTAssertFalse(
            designSystem.contains("displayHero"),
            "DesignSystem must not reintroduce leftover unused displayHero."
        )
        XCTAssertTrue(
            designSystem.contains("static let displayTitle = Font.system(.title, design: .serif).weight(.semibold)"),
            "Live DesignSystem displayTitle stays."
        )
        XCTAssertTrue(
            designSystem.contains("static let displayHeadline = Font.system(.title2, design: .serif).weight(.semibold)"),
            "Live DesignSystem displayHeadline stays."
        )
        XCTAssertTrue(
            designSystem.contains("static var timerLarge: Font { scaled(size: 96, weight: .ultraLight, design: .default, relativeTo: .largeTitle) }"),
            "Live DesignSystem timerLarge stays."
        )
        XCTAssertTrue(
            designSystem.contains("static let title = Font.system(.title).weight(.semibold)"),
            "Live DesignSystem title stays."
        )
        XCTAssertTrue(
            designSystem.contains("static let headline = Font.system(.title3).weight(.semibold)"),
            "Live DesignSystem headline stays."
        )
        XCTAssertTrue(
            designSystem.contains("static var body: Font { scaled(size: 15, weight: .regular, design: .default, relativeTo: .body) }"),
            "Live DesignSystem body stays."
        )
        XCTAssertTrue(
            designSystem.contains("static let caption = Font.system(.caption)"),
            "Live DesignSystem caption stays."
        )
        XCTAssertTrue(
            designSystem.contains("static let label = Font.system(.caption2).weight(.semibold)"),
            "Live DesignSystem label stays."
        )
        XCTAssertTrue(
            designSystem.contains("static var button: Font { scaled(size: 15, weight: .semibold, design: .default, relativeTo: .body) }"),
            "Live DesignSystem button stays."
        )
        XCTAssertTrue(
            designSystem.contains("static var metric: Font { scaled(size: 32, weight: .medium, design: .monospaced, relativeTo: .title) }"),
            "Live DesignSystem metric stays."
        )
        XCTAssertTrue(
            designSystem.contains("static func scaled("),
            "Live DesignSystem scaled typography helper stays."
        )
        XCTAssertTrue(
            designSystem.contains("ScaledSystemFont.font"),
            "Live DesignSystem.Typography stays on ScaledSystemFont."
        )
        XCTAssertTrue(
            designSystem.contains("enum Typography"),
            "Live DesignSystem.Typography stays."
        )
        XCTAssertFalse(
            designSystem.contains("DynamicTypeTypographyMap"),
            "DesignSystem must not reintroduce leftover unused DynamicTypeTypographyMap."
        )
        XCTAssertFalse(
            designSystem.contains("enum DynamicTypeTypographyMap"),
            "DesignSystem must not reintroduce leftover unused DynamicTypeTypographyMap."
        )

        let scaled = root.appendingPathComponent("ReFocus/DesignSystem/ScaledSystemFont.swift")
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: scaled.path),
            "Live ScaledSystemFont stays."
        )
        let scaledSource = try String(contentsOf: scaled, encoding: .utf8)
        XCTAssertTrue(
            scaledSource.contains("enum ScaledSystemFont"),
            "Live ScaledSystemFont stays."
        )

        let design = try String(contentsOf: root.appendingPathComponent("DESIGN.md"), encoding: .utf8)
        XCTAssertTrue(
            design.contains("Leftover unused `DynamicTypeTypographyMap` stays deleted"),
            "DESIGN.md must lock leftover unused DynamicTypeTypographyMap stays deleted."
        )
        XCTAssertTrue(
            design.contains("Live ScaledSystemFont / DesignSystem.Typography stay"),
            "DESIGN.md must lock live ScaledSystemFont / DesignSystem.Typography stay."
        )
    }
}
