import XCTest
@testable import ReFocus

final class ScheduleWebsiteBackgroundPlannerTests: XCTestCase {
    func testWorkHoursPayloadKeepsYoutube() {
        let domains = ScheduleWebsiteBackgroundPlanner.payloadWebsiteDomains([
            "youtube.com",
            "reddit.com",
            "x.com",
            "tiktok.com",
            "discord.com"
        ])
        XCTAssertTrue(domains.contains("youtube.com"))
        XCTAssertEqual(domains, domains.sorted())
    }

    func testCompiledKeepsLiveSessionHost() {
        let compiled = ScheduleWebsiteBackgroundPlanner.compiled(
            global: [],
            session: ["instagram.com"],
            matchingScheduleDomains: ["youtube.com"]
        )
        XCTAssertEqual(
            compiled,
            ["instagram.com", "instagr.am", "youtube.com", "youtu.be"]
        )
        XCTAssertTrue(compiled.contains("instagram.com"))
        XCTAssertTrue(compiled.contains("youtube.com"))
    }

    func testEmptyTokensAndEmptyDomainsClearSafari() {
        let written = ScheduleWebsiteBackgroundPlanner.domainsToWrite(
            compiled: [],
            sessionActive: false,
            scheduleWindowsActive: false
        )
        XCTAssertTrue(written.isEmpty)
        let data = try! ScheduleWebsiteBackgroundPlanner.blockerListJSON(domains: [])
        let json = String(data: data, encoding: .utf8) ?? ""
        XCTAssertTrue(json.contains("url-filter"))
        XCTAssertTrue(json.contains("^$"))
    }

    func testFailedSafariWriteDoesNotPublishReasons() {
        XCTAssertFalse(
            ScheduleWebsiteBackgroundPlanner.shouldPublishScheduleReasons(
                needsSafari: true,
                writeSucceeded: false,
                blockerEnabled: true
            )
        )
        XCTAssertTrue(
            ScheduleWebsiteBackgroundPlanner.shouldPublishScheduleReasons(
                needsSafari: true,
                writeSucceeded: true,
                blockerEnabled: true
            )
        )
        XCTAssertFalse(
            ScheduleWebsiteBackgroundPlanner.shouldPublishScheduleReasons(
                needsSafari: true,
                writeSucceeded: true,
                blockerEnabled: false
            )
        )
        XCTAssertTrue(
            ScheduleWebsiteBackgroundPlanner.shouldPublishScheduleReasons(
                needsSafari: false,
                writeSucceeded: false,
                blockerEnabled: false
            )
        )
    }

    func testEmptyGuardDoesNotPublishMonitorName() {
        XCTAssertFalse(
            ScheduleWebsiteBackgroundPlanner.monitorMayPublishContextName(
                hasStoreTokens: false,
                needsSafari: false,
                writeSucceeded: true,
                blockerEnabled: false
            )
        )
        XCTAssertTrue(
            ScheduleWebsiteBackgroundPlanner.monitorMayPublishContextName(
                hasStoreTokens: true,
                needsSafari: false,
                writeSucceeded: false,
                blockerEnabled: false
            )
        )
        XCTAssertFalse(
            ScheduleWebsiteBackgroundPlanner.monitorMayPublishContextName(
                hasStoreTokens: false,
                needsSafari: true,
                writeSucceeded: true,
                blockerEnabled: false
            )
        )
        XCTAssertTrue(
            ScheduleWebsiteBackgroundPlanner.monitorMayPublishContextName(
                hasStoreTokens: false,
                needsSafari: true,
                writeSucceeded: true,
                blockerEnabled: true
            )
        )
    }

    func testScheduleMonitorEmptyPayloadUsesCompiledUnion() {
        XCTAssertFalse(
            ScheduleWebsiteBackgroundPlanner.monitorMayPublishContextName(
                hasStoreTokens: false,
                needsSafari: true,
                writeSucceeded: false,
                blockerEnabled: true
            )
        )
        XCTAssertFalse(
            ScheduleWebsiteBackgroundPlanner.monitorMayPublishContextName(
                hasStoreTokens: false,
                needsSafari: !ScheduleWebsiteBackgroundPlanner.compiled(
                    global: ["youtube.com"],
                    session: [],
                    matchingScheduleDomains: []
                ).isEmpty,
                writeSucceeded: false,
                blockerEnabled: true
            )
        )
    }

    func testNonTimerBitKeepsHostsWhenScheduleIsOff() {
        XCTAssertTrue(
            ScheduleWebsiteBackgroundPlanner.domainsToWrite(
                compiled: ["youtube.com"],
                sessionActive: false,
                scheduleWindowsActive: false,
                nonTimerContextActive: true
            ).contains("youtube.com")
        )
    }

    func testGuardOnlyPersistKeepsYoutubeAfterScheduleEnd() {
        let suite = "refocus.test.union.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        ScheduleWebsiteBackgroundPlanner.persistUnionInputs(
            defaults: defaults,
            global: ["youtube.com"],
            session: [],
            sessionActive: false,
            nonTimerActive: true
        )
        let inputs = ScheduleWebsiteBackgroundPlanner.loadUnionInputs(defaults: defaults)
        let compiled = ScheduleWebsiteBackgroundPlanner.compiled(
            global: inputs.global,
            session: inputs.sessionActive ? inputs.session : [],
            matchingScheduleDomains: []
        )
        let written = ScheduleWebsiteBackgroundPlanner.domainsToWrite(
            compiled: compiled,
            sessionActive: inputs.sessionActive,
            scheduleWindowsActive: false,
            nonTimerContextActive: inputs.nonTimerActive
        )
        XCTAssertEqual(written, ["youtube.com", "youtu.be"])
        XCTAssertTrue(written.contains("youtube.com"))
        defaults.removePersistentDomain(forName: suite)
    }

    func testSaturdayStillRejectsWeekdayWorkHours() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        var components = DateComponents()
        components.year = 2026
        components.month = 1
        components.day = 10
        components.hour = 10
        let saturday = calendar.date(from: components)!
        let saturdayWeekday = calendar.component(.weekday, from: saturday)
        let id = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        XCTAssertNotEqual(saturdayWeekday, 2)
        XCTAssertNotEqual(
            DeviceActivityBudgetPlanner.payloadKey(scheduleId: id, weekdayRawValue: 2),
            DeviceActivityBudgetPlanner.payloadKey(scheduleId: id, weekdayRawValue: saturdayWeekday)
        )
        let names = DeviceActivityBudgetPlanner.activityNames(
            scheduleId: id,
            startMinutes: 9 * 60,
            endMinutes: 12 * 60
        )
        XCTAssertEqual(names, ["AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE-seg-0"])
        XCTAssertFalse(names[0].contains("-wd-"))
    }
}
