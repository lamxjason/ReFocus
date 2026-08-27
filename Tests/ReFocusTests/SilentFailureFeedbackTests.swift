import XCTest
@testable import ReFocus

final class SilentFailureFeedbackTests: XCTestCase {
    func testPickerDoesNotOpenWhenAuthorizationIsDenied() {
        XCTAssertEqual(
            ScreenTimePickerPresentationPolicy.decision(for: .denied),
            .showDeniedRepair
        )
        XCTAssertEqual(
            ScreenTimePickerPresentationPolicy.decision(for: .notDetermined),
            .requestAuthorizationThenPresent
        )
        XCTAssertEqual(
            ScreenTimePickerPresentationPolicy.decision(for: .approved),
            .presentPicker
        )
    }

    func testEmptyPickerConfirmDoesNotKeepChooseCopy() {
        XCTAssertEqual(
            ScreenTimePickerRowCopyPolicy.detail(
                tokenCount: 0,
                confirmedEmpty: true,
                authorization: .approved
            ),
            "Nothing selected yet"
        )
        XCTAssertEqual(
            ScreenTimePickerRowCopyPolicy.detail(
                tokenCount: 0,
                confirmedEmpty: false,
                authorization: .approved
            ),
            "Optional — selection stays on this iPhone"
        )
        XCTAssertEqual(
            ScreenTimePickerRowCopyPolicy.detail(
                tokenCount: 3,
                confirmedEmpty: true,
                authorization: .approved
            ),
            "3 selected on this iPhone"
        )
    }

    func testDeniedPickerRowSendsUserToSettings() {
        XCTAssertEqual(
            ScreenTimePickerRowCopyPolicy.detail(
                tokenCount: 0,
                confirmedEmpty: false,
                authorization: .denied
            ),
            "Turn on Screen Time in system Settings"
        )
    }

    func testScreenTimeSettingsSubtitleHasThreeStates() {
        XCTAssertEqual(
            ScreenTimeSettingsCopyPolicy.subtitle(.approved, surface: .appBlocking),
            "Screen Time is on for the apps you choose."
        )
        XCTAssertEqual(
            ScreenTimeSettingsCopyPolicy.subtitle(.denied, surface: .appBlocking),
            "Turn on Screen Time in system Settings"
        )
        XCTAssertEqual(
            ScreenTimeSettingsCopyPolicy.subtitle(.notDetermined, surface: .appBlocking),
            "Turn on Screen Time before app blocking can work."
        )
        XCTAssertEqual(
            ScreenTimeSettingsCopyPolicy.subtitle(.notDetermined, surface: .diagnostics),
            "Turn this on to block selected apps."
        )
        XCTAssertEqual(
            ScreenTimeSettingsCopyPolicy.failedAuthorizationCaption(.denied),
            "Screen Time was not turned on."
        )
        XCTAssertNil(ScreenTimeSettingsCopyPolicy.failedAuthorizationCaption(.approved))
    }

    func testPaywallRetryCaptionOnlyAppearsAfterAFailedRetry() {
        XCTAssertNil(
            PaywallProductRetryCopyPolicy.caption(didRetryFail: false, isLoading: false)
        )
        XCTAssertNil(
            PaywallProductRetryCopyPolicy.caption(didRetryFail: true, isLoading: true)
        )
        XCTAssertEqual(
            PaywallProductRetryCopyPolicy.caption(didRetryFail: true, isLoading: false),
            "Still couldn't load — App Store may be unavailable"
        )
    }

    func testDuplicateWebsiteAddHasVisibleCaption() {
        XCTAssertEqual(
            WebsiteAddFeedbackPolicy.caption(for: .skipExisting),
            "Already saved"
        )
        XCTAssertNil(WebsiteAddFeedbackPolicy.caption(for: .skipInvalid))
        XCTAssertNil(WebsiteAddFeedbackPolicy.caption(for: .addLocalOnly))
    }

    func testPickerButtonCopyUsesEmptyAndDeniedStates() {
        XCTAssertEqual(
            ScreenTimePickerButtonCopyPolicy.title(hasSelection: false, authorization: .denied),
            "Open Settings"
        )
        XCTAssertEqual(
            ScreenTimePickerButtonCopyPolicy.subtitle(
                tokenCount: 0,
                confirmedEmpty: true,
                authorization: .approved,
                lastAuthFailed: false
            ),
            "Nothing selected yet"
        )
        XCTAssertEqual(
            ScreenTimePickerButtonCopyPolicy.subtitle(
                tokenCount: 0,
                confirmedEmpty: false,
                authorization: .notDetermined,
                lastAuthFailed: true
            ),
            "Screen Time was not turned on."
        )
    }

    func testAppsSurfaceDoesNotClaimBlockedWithoutSelection() {
        XCTAssertEqual(
            AppsSurfaceHonestyCopyPolicy.idleSubtitle(authorized: false, hasSelection: false),
            "Choose apps to block during Focus."
        )
        XCTAssertEqual(
            AppsSurfaceHonestyCopyPolicy.listSubtitle(
                authorized: false,
                tokenCount: 0,
                confirmedEmpty: false,
                lastAuthFailed: false
            ),
            "Turn on Screen Time in system Settings"
        )
        XCTAssertEqual(
            AppsSurfaceHonestyCopyPolicy.listSubtitle(
                authorized: true,
                tokenCount: 0,
                confirmedEmpty: true,
                lastAuthFailed: false
            ),
            "Nothing selected yet"
        )
    }

    func testPermissionCardShowsFailedCaptionAndSettingsWhenDenied() {
        XCTAssertEqual(
            ScreenTimePermissionCardCopyPolicy.primaryTitle(
                needsScreenTime: true,
                authorization: .denied
            ),
            "Open Settings"
        )
        XCTAssertEqual(
            ScreenTimePermissionCardCopyPolicy.detail(
                needsScreenTime: true,
                authorization: .notDetermined,
                lastAuthFailed: true
            ),
            "Screen Time was not turned on."
        )
        XCTAssertEqual(
            ScreenTimePermissionCardCopyPolicy.status(
                needsScreenTime: true,
                authorization: .denied,
                lastAuthFailed: false
            ),
            "Settings"
        )
        XCTAssertEqual(
            ScreenTimePickerButtonCopyPolicy.subtitle(
                tokenCount: 0,
                confirmedEmpty: true,
                authorization: .approved,
                lastAuthFailed: false
            ),
            "Nothing selected yet"
        )
        XCTAssertNotEqual(
            ScreenTimePickerButtonCopyPolicy.subtitle(
                tokenCount: 0,
                confirmedEmpty: true,
                authorization: .approved,
                lastAuthFailed: false
            ),
            ScreenTimePickerButtonCopyPolicy.subtitle(
                tokenCount: 0,
                confirmedEmpty: false,
                authorization: .approved,
                lastAuthFailed: false
            )
        )
    }
}
