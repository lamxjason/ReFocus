import XCTest
@testable import ReFocus

final class BlocksLaneHonestyPlannerTests: XCTestCase {
    func testEmptyAppsAskToChoose() {
        XCTAssertEqual(
            BlocksLaneHonestyPlanner.apps(
                hasSelection: false,
                screenTimeApproved: false,
                isSimulator: false
            ),
            .choose
        )
        XCTAssertEqual(BlocksLaneHonestyPlanner.appsStatus(.choose), "Choose")
        XCTAssertFalse(BlocksLaneHonestyPlanner.appsStatus(.choose).localizedCaseInsensitiveContains("protect"))
    }

    func testSelectedAppsNeedScreenTimeOnARealDevice() {
        XCTAssertEqual(
            BlocksLaneHonestyPlanner.apps(
                hasSelection: true,
                screenTimeApproved: false,
                isSimulator: false
            ),
            .allowScreenTime
        )
        XCTAssertEqual(
            BlocksLaneHonestyPlanner.appsStatus(.allowScreenTime),
            "Allow Screen Time"
        )
    }

    func testSimulatorDoesNotAskForScreenTime() {
        XCTAssertEqual(
            BlocksLaneHonestyPlanner.apps(
                hasSelection: true,
                screenTimeApproved: false,
                isSimulator: true
            ),
            .selected
        )
    }

    func testEmptySitesAskToAdd() {
        XCTAssertEqual(
            BlocksLaneHonestyPlanner.sites(
                hasSites: false,
                safariEnabled: false,
                isSimulator: false,
                isMac: false,
                macFilterEnabled: true,
                macNeedsSignedBuild: false
            ),
            .add
        )
        XCTAssertEqual(BlocksLaneHonestyPlanner.sitesStatus(.add), "Add")
    }

    func testSitesNeedSafariOnARealDevice() {
        XCTAssertEqual(
            BlocksLaneHonestyPlanner.sites(
                hasSites: true,
                safariEnabled: false,
                isSimulator: false,
                isMac: false,
                macFilterEnabled: true,
                macNeedsSignedBuild: false
            ),
            .turnOnSafari
        )
    }

    func testSimulatorDoesNotClaimSafariRepair() {
        XCTAssertEqual(
            BlocksLaneHonestyPlanner.sites(
                hasSites: true,
                safariEnabled: false,
                isSimulator: true,
                isMac: false,
                macFilterEnabled: true,
                macNeedsSignedBuild: false
            ),
            .saved
        )
        XCTAssertEqual(BlocksLaneHonestyPlanner.sitesStatus(.saved), "Saved")
        XCTAssertFalse(BlocksLaneHonestyPlanner.sitesDetail(.saved).localizedCaseInsensitiveContains("block"))
    }

    func testMacUnsignedFilterIsSetUpMac() {
        XCTAssertEqual(
            BlocksLaneHonestyPlanner.sites(
                hasSites: true,
                safariEnabled: true,
                isSimulator: false,
                isMac: true,
                macFilterEnabled: false,
                macNeedsSignedBuild: true
            ),
            .setUpMac
        )
    }

    func testMacFilterOffIsTurnOnMac() {
        XCTAssertEqual(
            BlocksLaneHonestyPlanner.sites(
                hasSites: true,
                safariEnabled: true,
                isSimulator: false,
                isMac: true,
                macFilterEnabled: false,
                macNeedsSignedBuild: false
            ),
            .turnOnMac
        )
    }
}
