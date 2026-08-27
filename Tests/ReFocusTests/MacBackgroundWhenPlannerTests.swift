import XCTest
@testable import ReFocus

final class MacBackgroundWhenPlannerTests: XCTestCase {
    func testLeftoverUnusedMacBackgroundCopyStaysDeleted() throws {
        let testsDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let root = testsDir.deletingLastPathComponent().deletingLastPathComponent()
        let planner = try String(
            contentsOf: root.appendingPathComponent("ReFocus/Core/Models/MacBackgroundWhenPlanner.swift"),
            encoding: .utf8
        )

        XCTAssertFalse(
            planner.contains("appsNeedProcessCopy"),
            "Leftover unused appsNeedProcessCopy stays deleted."
        )
        XCTAssertFalse(
            planner.contains("sitesSurviveCopy"),
            "Leftover unused sitesSurviveCopy stays deleted."
        )
        XCTAssertFalse(
            planner.contains("sitesNeedFilterCopy"),
            "Leftover unused sitesNeedFilterCopy stays deleted."
        )
        XCTAssertFalse(
            planner.contains("mixedSurviveCopy"),
            "Leftover unused mixedSurviveCopy stays deleted."
        )
        XCTAssertTrue(
            planner.contains("loginRelaunchTitle"),
            "Live login relaunch title stays."
        )
        XCTAssertTrue(
            planner.contains("loginRelaunchDetail"),
            "Live login relaunch detail stays."
        )
        XCTAssertTrue(
            planner.contains("guardNeedsProcessCopy"),
            "Live guardNeedsProcessCopy stays."
        )
        XCTAssertTrue(
            planner.contains("func websitesSurviveQuit"),
            "Live websitesSurviveQuit stays."
        )
        XCTAssertTrue(
            planner.contains("func shouldRegisterLoginRelaunch"),
            "Live shouldRegisterLoginRelaunch stays."
        )

        let design = try String(
            contentsOf: root.appendingPathComponent("DESIGN.md"),
            encoding: .utf8
        )
        XCTAssertTrue(
            design.contains("Leftover unused `appsNeedProcessCopy` / `sitesSurviveCopy` / `sitesNeedFilterCopy` / `mixedSurviveCopy` stay deleted"),
            "DESIGN.md must lock leftover unused MacBackgroundWhenPlanner copy stays deleted."
        )
        XCTAssertTrue(
            design.contains("Live Mac background-when stays `websitesSurviveQuit` / `shouldRegisterLoginRelaunch` / login relaunch copy / `guardNeedsProcessCopy`"),
            "DESIGN.md must lock live Mac background-when."
        )
    }

    func testWebsiteFilterMustBeOnToSurviveQuit() {
        XCTAssertTrue(
            MacBackgroundWhenPlanner.websitesSurviveQuit(
                filterEnabled: true,
                blockingIsActive: true
            )
        )
        XCTAssertFalse(
            MacBackgroundWhenPlanner.websitesSurviveQuit(
                filterEnabled: false,
                blockingIsActive: true
            )
        )
        XCTAssertFalse(
            MacBackgroundWhenPlanner.websitesSurviveQuit(
                filterEnabled: true,
                blockingIsActive: false
            )
        )
    }

    func testLoginRelaunchIsOptIn() {
        XCTAssertTrue(MacBackgroundWhenPlanner.shouldRegisterLoginRelaunch(userEnabled: true))
        XCTAssertFalse(MacBackgroundWhenPlanner.shouldRegisterLoginRelaunch(userEnabled: false))
        XCTAssertTrue(
            MacBackgroundWhenPlanner.loginRelaunchDetail.localizedCaseInsensitiveContains("quit")
        )
        XCTAssertTrue(
            MacBackgroundWhenPlanner.guardNeedsProcessCopy.localizedCaseInsensitiveContains("reFocus is open")
        )
        XCTAssertEqual(MacBackgroundWhenPlanner.loginRelaunchTitle, "Open at login")
    }
}
