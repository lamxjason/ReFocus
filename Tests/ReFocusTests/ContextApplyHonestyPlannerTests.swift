import XCTest
@testable import ReFocus

final class ContextApplyHonestyPlannerTests: XCTestCase {
    func testStoreSuccessDoesNotClaimWhenSafariFails() {
        XCTAssertFalse(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: true,
                websiteWriteSucceeded: false,
                needsStore: true,
                needsWebsite: true
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.shouldPublishName(mayClaimActive: false)
        )
    }

    func testBothNeededPipesMustSucceed() {
        XCTAssertTrue(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: true,
                websiteWriteSucceeded: true,
                needsStore: true,
                needsWebsite: true
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: false,
                websiteWriteSucceeded: true,
                needsStore: true,
                needsWebsite: true
            )
        )
    }

    func testWebsiteOnlyRequiresASuccessfulWrite() {
        XCTAssertTrue(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: false,
                websiteWriteSucceeded: true,
                needsStore: false,
                needsWebsite: true
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: false,
                websiteWriteSucceeded: false,
                needsStore: false,
                needsWebsite: true
            )
        )
    }

    func testMacNonTimerDoesNotClaimBorrowedTerminator() {
        XCTAssertFalse(
            ContextApplyHonestyPlanner.macNonTimerStoreSucceeded(
                hadApps: true,
                terminatorEnabled: true,
                savedApps: ["com.apple.Music"],
                enforcingApps: ["com.tinyspeck.slackmacgap"]
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.macNonTimerStoreSucceeded(
                hadApps: true,
                terminatorEnabled: true,
                savedApps: ["com.apple.Music"],
                enforcingApps: ["com.apple.Music", "com.tinyspeck.slackmacgap"]
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.macPartnerLockMayClaim(
                hadApps: true,
                terminatorEnabled: true,
                websiteWriteSucceeded: true,
                hasWebsiteTargets: true,
                savedApps: ["com.apple.Music"],
                enforcingApps: ["com.tinyspeck.slackmacgap"]
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.macPartnerLockMayClaim(
                hadApps: true,
                terminatorEnabled: true,
                websiteWriteSucceeded: true,
                hasWebsiteTargets: true,
                savedApps: ["com.apple.Music"],
                enforcingApps: ["com.apple.Music"]
            )
        )
    }

    func testMacScheduleStoreDoesNotClaimBorrowedTerminator() {
        let scheduleApps: Set<String> = ["com.apple.Music"]
        let leftoverEnforcing: Set<String> = ["com.tinyspeck.slackmacgap"]
        let borrowedStore = ContextApplyHonestyPlanner.macNonTimerStoreSucceeded(
            hadApps: !scheduleApps.isEmpty,
            terminatorEnabled: true,
            savedApps: scheduleApps,
            enforcingApps: leftoverEnforcing
        )
        XCTAssertFalse(borrowedStore)
        XCTAssertFalse(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: borrowedStore,
                websiteWriteSucceeded: true,
                needsStore: !scheduleApps.isEmpty,
                needsWebsite: false
            )
        )

        let unionStore = ContextApplyHonestyPlanner.macNonTimerStoreSucceeded(
            hadApps: !scheduleApps.isEmpty,
            terminatorEnabled: true,
            savedApps: scheduleApps,
            enforcingApps: scheduleApps.union(leftoverEnforcing)
        )
        XCTAssertTrue(unionStore)
        XCTAssertTrue(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: unionStore,
                websiteWriteSucceeded: true,
                needsStore: !scheduleApps.isEmpty,
                needsWebsite: false
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: ContextApplyHonestyPlanner.macNonTimerStoreSucceeded(
                    hadApps: !scheduleApps.isEmpty,
                    terminatorEnabled: true,
                    savedApps: scheduleApps,
                    enforcingApps: leftoverEnforcing
                ),
                websiteWriteSucceeded: true,
                needsStore: !scheduleApps.isEmpty,
                needsWebsite: true
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.macNonTimerStoreSucceeded(
                hadApps: !scheduleApps.isEmpty,
                terminatorEnabled: false,
                savedApps: scheduleApps,
                enforcingApps: []
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.macNonTimerStoreSucceeded(
                hadApps: false,
                terminatorEnabled: false,
                savedApps: [],
                enforcingApps: []
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: false,
                websiteWriteSucceeded: false,
                needsStore: false,
                needsWebsite: false
            )
        )
    }

    func testMacPartnerLockDoesNotClaimWithoutApply() {
        XCTAssertFalse(
            ContextApplyHonestyPlanner.macPartnerLockMayClaim(
                hadApps: true,
                terminatorEnabled: false,
                websiteWriteSucceeded: false,
                hasWebsiteTargets: false,
                savedApps: ["com.apple.Music"],
                enforcingApps: []
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.macPartnerLockMayClaim(
                hadApps: true,
                terminatorEnabled: true,
                websiteWriteSucceeded: false,
                hasWebsiteTargets: false,
                savedApps: [],
                enforcingApps: []
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.macPartnerLockMayClaim(
                hadApps: true,
                terminatorEnabled: true,
                websiteWriteSucceeded: false,
                hasWebsiteTargets: false,
                savedApps: ["com.apple.Music"],
                enforcingApps: ["com.apple.Music"]
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.macPartnerLockMayClaim(
                hadApps: false,
                terminatorEnabled: false,
                websiteWriteSucceeded: true,
                hasWebsiteTargets: true,
                savedApps: [],
                enforcingApps: []
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.macPartnerLockMayClaim(
                hadApps: true,
                terminatorEnabled: true,
                websiteWriteSucceeded: false,
                hasWebsiteTargets: true,
                savedApps: ["com.apple.Music"],
                enforcingApps: ["com.apple.Music"]
            )
        )
    }

    func testMacNonTimerDoesNotListAfterClearedSavedApps() {
        XCTAssertFalse(
            ContextApplyHonestyPlanner.macNonTimerMayListReasons(
                contextActive: true,
                savedApps: [],
                terminatorEnabled: false,
                enforcingApps: []
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.macNonTimerMayListReasons(
                contextActive: true,
                savedApps: ["com.apple.Music"],
                terminatorEnabled: true,
                enforcingApps: ["com.tinyspeck.slackmacgap"]
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.macNonTimerMayListReasons(
                contextActive: true,
                savedApps: ["com.apple.Music"],
                terminatorEnabled: true,
                enforcingApps: ["com.apple.Music"]
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.macNonTimerMayListReasons(
                contextActive: false,
                savedApps: ["com.apple.Music"],
                terminatorEnabled: true,
                enforcingApps: ["com.apple.Music"]
            )
        )
    }

    func testFamilyLockNamesDeviceOnlyAfterApply() {
        XCTAssertEqual(
            ContextApplyHonestyPlanner.familyLockSectionTitle(deviceApplied: true),
            ContextApplyHonestyPlanner.familyLockOnDeviceTitle
        )
        XCTAssertEqual(
            ContextApplyHonestyPlanner.familyLockSectionTitle(deviceApplied: false),
            ContextApplyHonestyPlanner.familyLockApprovedTitle
        )
        XCTAssertEqual(
            ContextApplyHonestyPlanner.familyLockBadge(deviceApplied: false),
            ContextApplyHonestyPlanner.familyLockNotOnDeviceBadge
        )
        XCTAssertEqual(
            ContextApplyHonestyPlanner.familyLockMetricLabel(deviceApplied: false),
            "approved"
        )
        XCTAssertEqual(
            ContextApplyHonestyPlanner.familyLockRequesterLine(name: "Alex", deviceApplied: false),
            "Approved by Alex"
        )
    }

    func testEmptyNamedStoreDoesNotClaimOnNow() {
        XCTAssertFalse(
            ContextApplyHonestyPlanner.needsNamedStore(
                applicationCount: 0,
                categoryCount: 0,
                webDomainCount: 0
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.needsNamedStore(
                applicationCount: 1,
                categoryCount: 0,
                webDomainCount: 0
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.namedStoreApplySucceeded(
                applyDidNotThrow: true,
                storeIsActive: false
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.namedStoreApplySucceeded(
                applyDidNotThrow: true,
                storeIsActive: true
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: ContextApplyHonestyPlanner.namedStoreApplySucceeded(
                    applyDidNotThrow: true,
                    storeIsActive: false
                ),
                websiteWriteSucceeded: false,
                needsStore: ContextApplyHonestyPlanner.needsNamedStore(
                    applicationCount: 0,
                    categoryCount: 0,
                    webDomainCount: 0
                ),
                needsWebsite: false
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: false,
                websiteWriteSucceeded: true,
                needsStore: ContextApplyHonestyPlanner.needsNamedStore(
                    applicationCount: 0,
                    categoryCount: 0,
                    webDomainCount: 0
                ),
                needsWebsite: true
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: ContextApplyHonestyPlanner.namedStoreApplySucceeded(
                    applyDidNotThrow: true,
                    storeIsActive: true
                ),
                websiteWriteSucceeded: false,
                needsStore: ContextApplyHonestyPlanner.needsNamedStore(
                    applicationCount: 2,
                    categoryCount: 0,
                    webDomainCount: 0
                ),
                needsWebsite: false
            )
        )
    }

    func testScheduleActivateEmptySelectionDoesNotClaim() {
        let emptyPicker = ContextApplyHonestyPlanner.needsNamedStore(
            applicationCount: 0,
            categoryCount: 0,
            webDomainCount: 0
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: ContextApplyHonestyPlanner.namedStoreApplySucceeded(
                    applyDidNotThrow: true,
                    storeIsActive: false
                ),
                websiteWriteSucceeded: false,
                needsStore: emptyPicker,
                needsWebsite: false
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: false,
                websiteWriteSucceeded: true,
                needsStore: emptyPicker,
                needsWebsite: true
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: ContextApplyHonestyPlanner.namedStoreApplySucceeded(
                    applyDidNotThrow: true,
                    storeIsActive: false
                ),
                websiteWriteSucceeded: true,
                needsStore: ContextApplyHonestyPlanner.needsNamedStore(
                    applicationCount: 1,
                    categoryCount: 0,
                    webDomainCount: 0
                ),
                needsWebsite: true
            )
        )
    }

    func testScheduleActiveNowRequiresApply() {
        XCTAssertFalse(
            ContextApplyHonestyPlanner.scheduleMayShowActiveNow(applySucceeded: false)
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.scheduleMayShowActiveNow(applySucceeded: true)
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.shouldPublishName(mayClaimActive: false)
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.shouldPublishName(mayClaimActive: true)
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.scheduleRowMayShowActive(
                applySucceeded: false,
                isThisSchedule: true
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.scheduleRowMayShowActive(
                applySucceeded: true,
                isThisSchedule: true
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.scheduleRowMayShowActive(
                applySucceeded: true,
                isThisSchedule: false
            )
        )
    }

    func testLeftoverUnusedScheduleMayUseNextFallbackStaysDeleted() throws {
        let testsDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let root = testsDir.deletingLastPathComponent().deletingLastPathComponent()
        let planner = try String(
            contentsOf: root.appendingPathComponent("ReFocus/Core/Models/ContextApplyHonestyPlanner.swift"),
            encoding: .utf8
        )

        XCTAssertFalse(
            planner.contains("scheduleMayUseNextFallback"),
            "Leftover unused scheduleMayUseNextFallback stays deleted."
        )
        XCTAssertTrue(
            planner.contains("func scheduleMayShowActiveNow"),
            "Live scheduleMayShowActiveNow stays."
        )
        XCTAssertTrue(
            planner.contains("func scheduleRowMayShowActive"),
            "Live scheduleRowMayShowActive stays."
        )

        let design = try String(
            contentsOf: root.appendingPathComponent("DESIGN.md"),
            encoding: .utf8
        )
        XCTAssertTrue(
            design.contains("Leftover unused `scheduleMayUseNextFallback` stays deleted"),
            "DESIGN.md must lock leftover unused scheduleMayUseNextFallback stays deleted."
        )
        XCTAssertTrue(
            design.contains("Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay"),
            "DESIGN.md must lock live schedule apply helpers."
        )
    }

    func testFailedInWindowApplyIsNotNextFocus() {
        XCTAssertFalse(
            ContextApplyHonestyPlanner.scheduleMayShowActiveNow(applySucceeded: false)
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.shouldPublishName(mayClaimActive: false)
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.scheduleRowMayShowActive(
                applySucceeded: false,
                isThisSchedule: true
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.scheduleMayShowActiveNow(applySucceeded: true)
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.shouldPublishName(mayClaimActive: true)
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.scheduleRowMayShowActive(
                applySucceeded: true,
                isThisSchedule: true
            )
        )
    }

    func testFailedStoreDoesNotClaimActive() {
        XCTAssertFalse(
            ContextApplyHonestyPlanner.mayClaimActive(
                storeApplySucceeded: false,
                websiteWriteSucceeded: true,
                needsStore: true,
                needsWebsite: false
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.shouldPublishName(mayClaimActive: false)
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.refusedCopy.localizedCaseInsensitiveContains("not active")
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.refusedGuardCopy.localizedCaseInsensitiveContains("not on now")
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.guardRowMayShowOnNow(
                applySucceeded: false,
                isThisWindow: true,
                storeOwnsApps: true
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.guardRowMayShowOnNow(
                applySucceeded: true,
                isThisWindow: true,
                storeOwnsApps: true
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.guardRowMayShowOnNow(
                applySucceeded: true,
                isThisWindow: true,
                storeOwnsApps: false
            )
        )
        XCTAssertFalse(
            ContextApplyHonestyPlanner.guardSurfaceMayShowActive(
                protectionRecorded: true,
                storeOwnsApps: false
            )
        )
        XCTAssertTrue(
            ContextApplyHonestyPlanner.guardSurfaceMayShowActive(
                protectionRecorded: true,
                storeOwnsApps: true
            )
        )
    }
}
