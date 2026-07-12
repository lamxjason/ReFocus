# ReFocus Physical Device QA

Date: 2026-06-25

This is the gate for claiming that ReFocus actually blocks on a real iPhone and syncs with a real Mac runtime. Simulator builds, Supabase smoke tests, and screenshots are not enough for this claim because Screen Time app shields and Safari Content Blocker enablement require a signed app on physical hardware.

Current design reference rule: new wording and design-language passes use Opal and Calm only. Older entries are historical audit notes, not active design direction.

## 2026-07-10 Runtime Proof Boundary Refresh

Status: **release/retention/build proof passed; physical iPhone blocking, StoreKit sandbox purchase, signed macOS Network Filter blocking, and live Mac/iPhone sync remain unproved**.

Current verification evidence:
- Full release sweep: `RELEASE_VERIFY_OK:152 FAILED:0` in `scratch/qa/goal-continuation-20260709/activity-calm-sentence-case-record/release-logs-after-onboarding-aligned/`.
- Full retention sweep: `RETENTION_VERIFY_OK:17 FAILED:0` in `scratch/qa/goal-continuation-20260709/activity-calm-sentence-case-record/retention-logs-after-release-green/`.
- Devices verifier sweep: `DEVICES_VERIFY_OK:5 FAILED:1` in `scratch/qa/goal-continuation-20260710/runtime-proof-boundary/device-logs/`; the single failing item is the expected runtime gate `VerifyPhysicalDeviceReadiness`.
- Temp-copy Xcode build: `Tools/Release/build-xcode-from-temp-copy.sh --all` completed with `** BUILD SUCCEEDED **` for iOS Simulator and macOS with signing disabled.
- Whitespace sanity: `git diff --check` exited 0 and is recorded at `scratch/qa/goal-continuation-20260710/runtime-proof-boundary/git-diff-check.log`.

Current physical-device evidence:
- `xcrun devicectl list devices` sees `Jason's iPhone` but reports it as `unavailable`; log: `scratch/qa/goal-continuation-20260710/runtime-proof-boundary/devicectl-devices.log`.
- `xcrun xctrace list devices` lists `Jason's iPhone (26.5)` under `Devices Offline`; log: `scratch/qa/goal-continuation-20260710/runtime-proof-boundary/xctrace-devices.log`.
- `xcrun xcdevice list` reports device error code `-27`: `Browsing on the local area network for Jason's iPhone`; recovery says to unlock the device, attach with cable or same LAN, and enable Developer Mode for wireless; log: `scratch/qa/goal-continuation-20260710/runtime-proof-boundary/xcdevice-list.json`.
- `security find-identity -v -p codesigning` currently shows Developer ID Application identities only, not an Apple Development identity for physical iPhone install; log: `scratch/qa/goal-continuation-20260710/runtime-proof-boundary/codesigning-identities.log`.
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` exits `1`; log: `scratch/qa/goal-continuation-20260710/runtime-proof-boundary/physical-device-readiness.log`.
- The readiness report says the configured team is a free Personal Team, no Apple Development signing identity is installed, the current Mac Network Filter runtime is ad-hoc/missing content-filter entitlements, and CoreDevice reports the iPhone tunnel unavailable, Developer Mode disabled, and DDI services unavailable.

Still required before claiming end-to-end runtime:
- Unlock/trust the physical iPhone, enable Developer Mode if needed, and make it available to Xcode/CoreDevice.
- Install a signed iPhone build with the needed Screen Time and App Group entitlements.
- Prove selected-app Screen Time shielding on the physical iPhone.
- Prove Safari Content Blocker enforcement for saved websites on the physical iPhone.
- Prove StoreKit sandbox purchase/restore on a signed build.
- Prove signed macOS app blocking and signed macOS Network Filter website blocking.
- Prove live Mac/iPhone saved-site sync using the same account.
- Once signing/device prerequisites are fixed, run:
  `REFOCUS_PHYSICAL_IOS_DESTINATION='platform=iOS,id=00008130-000A506C01D3803A' Tools/Release/build-xcode-from-temp-copy.sh --physical-ios`

## 2026-07-09 Blocks Website Mac and iPhone Status Copy

Status: **source/design contract update in progress; Xcode builds currently blocked locally before compilation; physical blocking and live sync remain unproved**.

This Blocks status cleanup uses only Opal and Calm wording/design language. Fresh Mobbin MCP auth is still blocked in this thread, so this pass references the saved Opal completed-session result and Calm weekly progress/profile captures already in `scratch/qa/goal-continuation-20260709/post-session-calm-saved-review/mobbin/`.

Source change: the Blocks Websites lane now uses `Mac and iPhone` for matching saved sites instead of exposing `Matched` or `Ready` as user-facing state.

Verification target:
- `swift Tools/Release/VerifyBlocksWebsiteMatchedStatusCopyContract.swift`

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Focus Status Calm Labels

Status: **source/design contracts passed; Xcode builds currently blocked locally before compilation; physical blocking and live sync remain unproved**.

This Focus status cleanup uses only Opal and Calm wording/design language. Fresh Mobbin MCP auth is still blocked in this thread, so this pass references the saved Opal completed-session result and Calm weekly progress/profile captures already in `scratch/qa/goal-continuation-20260709/post-session-calm-saved-review/mobbin/`.

Source change: iOS and Mac Focus status labels now use sentence case and remove uppercase transforms/wide tracking for the live focus and schedule states.

Verification passed:
- `swift Tools/Release/VerifyFocusStatusCalmLabelsContract.swift`
- current design-reference policy, status-ledger freshness, and `git diff --check`

Build blocker:
- Minimal `xcodebuild -list -project ReFocus.xcodeproj` still exits 134 before project listing; log is saved in `scratch/qa/goal-continuation-20260709/focus-status-calm-labels/xcodebuild-list.log`.

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Smart Scheduling Calm Language

Status: **source/design contracts passed; Xcode builds currently blocked locally before compilation; physical blocking and live sync remain unproved**.

This smart-scheduling cleanup uses only Opal and Calm wording/design language. Fresh Mobbin MCP auth is still blocked in this thread, so this pass references the saved Opal completed-session result and Calm weekly progress/profile captures already in `scratch/qa/goal-continuation-20260709/post-session-calm-saved-review/mobbin/`.

Source change: Smart Scheduling now says `Suggested times`, `Based on your focus history.`, `Notes`, `Suggested schedules`, and `Focus by day` instead of AI/all-caps helper copy.

Verification passed:
- `swift Tools/Release/VerifySmartSchedulingCalmLanguageContract.swift`
- current design-reference policy, status-ledger freshness, and `git diff --check`

Build blocker:
- Minimal `xcodebuild -list -project ReFocus.xcodeproj` still exits 134 before project listing; log is saved in `scratch/qa/goal-continuation-20260709/smart-scheduling-calm-language/xcodebuild-list.log`.

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Duration Picker Calm Labels

Status: **source/design contracts passed; Xcode builds currently blocked locally before compilation; physical blocking and live sync remain unproved**.

This duration-picker cleanup uses only Opal and Calm wording/design language. Fresh Mobbin MCP auth is still blocked in this thread, so this pass references the saved Opal completed-session result and Calm weekly progress/profile captures already in `scratch/qa/goal-continuation-20260709/post-session-calm-saved-review/mobbin/`.

Source change: the timer duration sheet now says `Hours`, `Minutes`, and `Presets` instead of all-caps setup labels.

Verification passed:
- `swift Tools/Release/VerifyDurationPickerCalmLabelContract.swift`
- current design-reference policy, status-ledger freshness, and `git diff --check`

Build blocker:
- Minimal `xcodebuild -list -project ReFocus.xcodeproj` still exits 134 before project listing; log is saved in `scratch/qa/goal-continuation-20260709/duration-picker-calm-labels/xcodebuild-list.log`.

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Hard Mode Calm Labels

Status: **source/design contracts passed; Xcode builds currently blocked locally before compilation; physical blocking and live sync remain unproved**.

This Hard Mode label cleanup uses only Opal and Calm wording/design language. Fresh Mobbin MCP auth is still blocked in this thread, so this pass references the saved Opal completed-session result and Calm weekly progress/profile captures already in `scratch/qa/goal-continuation-20260709/post-session-calm-saved-review/mobbin/`.

Source change: Strict Mode now says `Plan`, `Focus lock`, `Lock summary`, `Exit history`, `Fixed $1.99 exit`, and `Same purchase every time.` The fixed-price/no-escalation trust behavior remains.

Verification passed:
- `swift Tools/Release/VerifyHardModeCalmLabelContract.swift`
- `VerifyHardModeCommitmentTrustContract.swift`, premium-language consistency, current design-reference policy, status-ledger freshness, and `git diff --check`

Build blocker:
- Minimal `xcodebuild -list -project ReFocus.xcodeproj` still exits 134 before project listing; log is saved in `scratch/qa/goal-continuation-20260709/hard-mode-calm-labels/xcodebuild-list.log`.

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Routine Schedule Calm Labels

Status: **source/design contracts passed; Xcode builds currently blocked locally before compilation; physical blocking and live sync remain unproved**.

This routine/schedule label cleanup uses only Opal and Calm wording/design language. Fresh Mobbin MCP auth is still blocked in this thread, so this pass references the saved Opal completed-session result and Calm weekly progress/profile captures already in `scratch/qa/goal-continuation-20260709/post-session-calm-saved-review/mobbin/`.

Source change: routine setup now says `Saved`, `Starter routines`, `Routine ready`, `Name`, `Duration`, `Apps`, `Websites`, and `Preview`; schedule setup now says `Schedule name`, `Time`, `Active days`, `Rule`, `Apps`, and `Websites`; schedule handoff now says `Ready check`.

Verification passed:
- `swift Tools/Retention/VerifyRoutineScheduleCalmLabelContract.swift`
- affected starter-kit/schedule/routine/status guards, full Retention sweep `RETENTION_VERIFY_OK:17`, current design-reference policy, status-ledger freshness, and `git diff --check`

Build blocker:
- Minimal `xcodebuild -list -project ReFocus.xcodeproj` still exits 134 before project listing; log is saved in `scratch/qa/goal-continuation-20260709/routine-schedule-calm-labels/xcodebuild-list.log`.

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Activity Calm Sentence Case Record

Status: **source/design contracts passed; Xcode builds blocked locally before compilation; physical blocking and live sync remain unproved**.

This Activity label cleanup uses only Opal and Calm wording/design language. Fresh Mobbin MCP auth is currently blocked in this thread, so this pass references the saved Opal completed-session result and Calm weekly progress/profile captures already in `scratch/qa/goal-continuation-20260709/post-session-calm-saved-review/mobbin/`.

Source change: Activity now says `All devices`, `Metrics`, `This week`, `Most defended sites`, `Showing`, `Device usage`, `Session log`, `History`, `Streaks`, and `Blocking check` instead of all-caps dashboard labels. The runtime post-session header also says `Blocking check`.

Verification passed:
- `swift Tools/Retention/VerifyActivityCalmSentenceCaseRecordContract.swift`
- Full Retention sweep: `RETENTION_VERIFY_OK:16`
- Adjacent Activity/summary/release guards, current design policy, status-ledger freshness, and `git diff --check`

Build blocker:
- iOS and macOS temp-copy builds both aborted before compilation because local `xcodebuild` failed at startup. `simctl` also could not reach `com.apple.CoreSimulator.CoreSimulatorService`.
- Logs are saved in `scratch/qa/goal-continuation-20260709/activity-calm-sentence-case-record/`.

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Post-Session Calm Saved Review

Status: **source/Mobbin/contracts/builds passed; physical blocking and live sync remain unproved**.

This post-session review cleanup uses only Opal and Calm wording/design language. The normal review path now says `Session saved`, `Review your focus.`, `Protected`, `Sites and apps stayed out of the way.`, `Activity`, `Saved in Activity.`, and `Save` instead of all-caps proof/report language.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal completed/session result](https://mobbin.com/screens/ecea96fb-1e50-46ef-abee-c6fbf2d8d601)
- [Opal focus/session result](https://mobbin.com/screens/cbc44964-debe-45f2-8ec5-5a3f7e38fdaf)
- [Calm progress/profile summary](https://mobbin.com/screens/56e1a984-3812-4790-988c-76c793ab1b67)
- [Calm stats/progress row](https://mobbin.com/screens/23000d42-daf8-47e7-8795-535ca7edd24a)

Verification passed:
- `swift Tools/Retention/VerifyPostSessionCalmSavedReviewContract.swift`
- `swift Tools/Retention/VerifyPostSessionValueProofContract.swift`
- `swift Tools/Retention/VerifySessionReviewHistoryContract.swift`
- Full Retention verifier sweep: `RETENTION_VERIFY_OK:15`
- Adjacent release guards: `VerifyActivityQuietEmptyStateContract.swift`, `VerifyNonGameActivityContract.swift`, and `VerifyQuietProgressCompletionContract.swift`
- `swift Tools/Release/VerifyCurrentDesignReferencePolicyContract.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `git diff --check`
- iOS temp-copy build: `scratch/qa/goal-continuation-20260709/post-session-calm-saved-review/ios-build.log`
- macOS temp-copy build: `scratch/qa/goal-continuation-20260709/post-session-calm-saved-review/macos-build.log`
- Reference captures: `scratch/qa/goal-continuation-20260709/post-session-calm-saved-review/mobbin/`

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.
`swift test --jobs 1` was attempted but interrupted after hanging during build output, so it is not counted as passed evidence for this slice.

## 2026-07-09 Connected Devices Plain Saved Sites Choice

Status: **source/Mobbin/contracts/builds passed; physical blocking and live sync remain unproved**.

This connected-device copy cleanup uses only Opal and Calm wording/design language. The connected-devices route now treats `Saved sites` as the page object, uses `Block sites on Mac and iPhone` for the unpaid state, keeps the plan line as `$99/year. Add sites once.`, says `Ready on Mac and iPhone.` when ready, and uses `Check Mac` or `Check iPhone` for missing-device action copy.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription/account row](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Opal settings/account row](https://mobbin.com/screens/1b48cc21-f8a1-4442-86e2-763ff355bc18)
- [Calm subscription row](https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27)
- [Calm plan row](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)

Verification passed:
- `swift Tools/Sync/VerifyConnectedDevicesPlainSavedSitesChoiceContract.swift`
- Full Sync verifier sweep: `SYNC_VERIFY_OK:98`
- `swift Tools/Release/VerifyCurrentDesignReferencePolicyContract.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `git diff --check`
- iOS temp-copy build: `scratch/qa/goal-continuation-20260709/connected-devices-plain-saved-sites/ios-build.log`
- macOS temp-copy build: `scratch/qa/goal-continuation-20260709/connected-devices-plain-saved-sites/macos-build.log`
- Reference captures: `scratch/qa/goal-continuation-20260709/connected-devices-plain-saved-sites/mobbin/`

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Premium Paywall Block Both Devices

Status: **source/Mobbin/contracts/builds passed; StoreKit purchase and physical runtime proof remain unproved**.

This paywall copy cleanup uses only Opal and Calm wording/design language. The unpaid paywall now leads with `Block sites on Mac and iPhone`, then explains the action as `Add sites once. Start Focus on Mac or iPhone.` The annual row says `Add sites once. Use them on Mac and iPhone.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription/account row](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Calm yearly plan row](https://mobbin.com/screens/10f69108-890c-47b1-8b41-26feee42d44b)

Verification passed:
- `swift Tools/StoreKit/VerifyPremiumPaywallBlockBothDevicesContract.swift`
- Full StoreKit verifier sweep: `STOREKIT_PAYWALL_SWEEP_OK:73`
- iOS temp-copy build: `** BUILD SUCCEEDED **` in `scratch/qa/goal-continuation-20260709/premium-paywall-block-both-devices/ios-build.log`
- macOS temp-copy build: `** BUILD SUCCEEDED **` in `scratch/qa/goal-continuation-20260709/premium-paywall-block-both-devices/macos-build.log`
- Reference captures: `scratch/qa/goal-continuation-20260709/premium-paywall-block-both-devices/mobbin/`

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Mac Ready Saved Sites Status

Status: **source/Mobbin/contracts/builds passed; physical blocking and live sync remain unproved**.

This macOS onboarding copy cleanup uses only Opal and Calm wording/design language. The final details drawer now labels the paid row as `Saved sites` and uses plain status words: `Saved`, `Plan`, `Sign in`, `Update`, and `Open`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription/account row](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Calm plan/account row](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)

Verification passed:
- `swift Tools/Onboarding/VerifyMacReadySavedSitesStatusContract.swift`
- Full onboarding verifier sweep: `Tools/Onboarding/Verify*.swift`
- Focused paid/onboarding guards: `VerifyPremiumOnboardingOpalCalmAnnualValueContract.swift` and `VerifyOpalCalmPaidPathNoCopyLoopContract.swift`
- Policy and ledger guards: `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, and `git diff --check`
- iOS temp-copy build: `** BUILD SUCCEEDED **` in `scratch/qa/goal-continuation-20260709/mac-ready-saved-sites-status/ios-build.log`
- macOS temp-copy build: `** BUILD SUCCEEDED **` in `scratch/qa/goal-continuation-20260709/mac-ready-saved-sites-status/macos-build.log`
- Reference captures: `scratch/qa/goal-continuation-20260709/mac-ready-saved-sites-status/mobbin/`

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Sync Sign-In Device Echo Reduction

Status: **source/Mobbin/contracts/builds passed; StoreKit purchase and physical runtime proof remain unproved**.

This Sync Sign-In copy cleanup uses only Opal and Calm wording/design language. The setup sheet now keeps the paid Mac/iPhone value in one yearly-plan row and uses sparse setup copy elsewhere: `Saved sites`, `Use one account.`, `Add sites once.`, and `Saved.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription/account row](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Calm subscription account row](https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27)
- [Calm annual plan row](https://mobbin.com/screens/69d20ec2-2ea7-4f96-a582-ed94adccac99)

Verification passed:
- `swift Tools/StoreKit/VerifySyncSignInDeviceEchoReductionContract.swift`
- Full StoreKit verifier sweep: `Tools/StoreKit/Verify*.swift`
- Policy and ledger guards: `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, and `git diff --check`
- iOS temp-copy build: `** BUILD SUCCEEDED **` in `scratch/qa/goal-continuation-20260709/sync-signin-device-echo/ios-build.log`
- macOS temp-copy build: `** BUILD SUCCEEDED **` in `scratch/qa/goal-continuation-20260709/sync-signin-device-echo/macos-build.log`
- Reference captures: `scratch/qa/goal-continuation-20260709/sync-signin-device-echo/mobbin/`

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Selected Blockers Deselect Clarity

Status: **source/Mobbin/contracts/builds passed; physical blocking and live sync remain unproved**.

This selected-target cleanup uses only Opal and Calm wording/design language. It clarifies how a user removes already chosen Screen Time targets before starting Focus: the selected set is `Selected blockers`, the bulk action is `Clear all`, and each row has a direct `Deselect` action with a minus-circle icon.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal selected apps row](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal apps blocked row](https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf)
- [Calm settings row](https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b)

Verification passed:
- `swift Tools/Release/VerifySelectedBlockersDeselectClarityContract.swift`
- Supporting selected-target guards: `VerifyAppSelectionEditingContract.swift`, `VerifyAppSelectionDeselectAffordanceContract.swift`, `VerifyAppPermissionSetupFirstViewportContract.swift`, `VerifyBlockerIdentityIconContract.swift`, `VerifyBlockingSelectedAppIconPolishContract.swift`, `VerifyBlockingObjectIconPriorityContract.swift`, `VerifySelectedAppIconHeaderCleanupContract.swift`, `VerifyCleanAppIconSummaryTreatmentContract.swift`, `VerifySelectedTokenRemoveSimplicityContract.swift`, `VerifyAppIconFirstSelectionSurfaceContract.swift`, `VerifyObjectIconNoExtraChromeContract.swift`, and `VerifyFirstLaunchAddBlockersPrimaryContract.swift`
- Policy and ledger guards: `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, and `git diff --check`
- iOS temp-copy build: `** BUILD SUCCEEDED **` in `scratch/qa/goal-continuation-20260709/selected-blockers-deselect/ios-build.log`
- macOS temp-copy build: `** BUILD SUCCEEDED **` in `scratch/qa/goal-continuation-20260709/selected-blockers-deselect/macos-build.log`
- Reference captures: `scratch/qa/goal-continuation-20260709/selected-blockers-deselect/mobbin/`

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Runtime Proof Info Labels

Status: **source/Mobbin/contract proof passed; physical blocking and live sync remain unproved**.

This physical-readiness pass uses only Opal and Calm wording/design language. The readiness report now uses `INFO` for rows that are skipped or not checkable yet, so `Apple provisioning profiles` and `Source/build contract refresh` no longer look like successful blocking proof while the paid Apple Developer account, Apple Development certificate, Mac Network Filter signing, and iPhone Developer Mode still fail.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal setup prerequisite](https://mobbin.com/screens/e43bb560-bf44-4567-a495-9861e59c635b)
- [Calm status row](https://mobbin.com/screens/cfb6213f-6b88-4868-9d88-baedc66c7efe)

Verification passed:
- `swift Tools/Devices/VerifyPhysicalReadinessBoundedRunnerContract.swift`
- `swift Tools/Devices/VerifyPhysicalProofHandoffContract.swift`
- Fresh readiness output: `scratch/qa/goal-continuation-20260709/runtime-proof-readiness-info-label.log`
- Fresh physical handoff: `scratch/qa/physical-proof-handoff-20260709-113439/handoff.md`

Current physical blocker remains external setup, not source proof: paid Apple Developer account with Network Extension, Apple Development certificate, signed Mac app/filter entitlements, available trusted iPhone, and iPhone Developer Mode.

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Onboarding Ready Paid Plan Simplicity

Status: **source/Mobbin/contracts/builds passed; StoreKit purchase and physical runtime proof remain unproved**.

This final onboarding ready-step copy pass uses only Opal and Calm wording/design language. The final iOS and macOS Start step now says `$99/year. Sites on Mac and iPhone.`, `Sign in once.`, `Update saved sites`, and `Saved sites.` instead of introducing `Mac and iPhone sync`, bare device-pair price copy, or device-diagnostic action copy.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal setup status](https://mobbin.com/screens/53f28485-7291-423e-8c28-30cc28c86192)
- [Calm annual plan screen](https://mobbin.com/screens/10f69108-890c-47b1-8b41-26feee42d44b)

Verification passed:
- `swift Tools/Onboarding/VerifyOnboardingReadyPaidPlanSimplicityContract.swift`
- Full onboarding sweep: `ONBOARDING_READY_PAID_SWEEP_OK:34`
- Full StoreKit verifier sweep: `STOREKIT_READY_PAID_SWEEP_OK:71`
- iOS temp-copy build: `** BUILD SUCCEEDED **`
- macOS temp-copy build: `** BUILD SUCCEEDED **`
- Evidence logs and reference captures: `scratch/qa/goal-continuation-20260709/onboarding-ready-paid-simpler/`

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Onboarding Paid Step Sparse Plan

Status: **source/Mobbin/contracts/builds passed; StoreKit purchase and physical runtime proof remain unproved**.

This onboarding paid-step copy pass uses only Opal and Calm wording/design language. iOS and macOS onboarding no longer repeat `Mac and iPhone` as the page title, subtitle, and plan detail. The unpaid page now says `Saved sites`, `$99/year. Add sites once.`, `$99/year. Sites on Mac and iPhone.`, and keeps the local-app boundary as `Apps stay on each device.` or `Apps stay on Mac.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal trial/purchase state](https://mobbin.com/screens/ed54bc76-1c39-44cb-8e42-76c2ae9c64fe)
- [Calm yearly plan card](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)

Verification passed:
- `swift Tools/Onboarding/VerifyOnboardingPaidStepSparsePlanContract.swift`
- `swift Tools/Release/VerifyIOSOnboardingDynamicStepHeaderContract.swift`
- `swift Tools/Release/VerifyOnboardingOpalCalmFirstRunSimplicityContract.swift`
- `swift Tools/Onboarding/VerifyOnboardingSyncHonestPolicyCopyContract.swift`
- `swift Tools/Release/VerifyMacOnboardingQASnapshotRoutingContract.swift`
- `swift Tools/StoreKit/VerifyPremiumOnboardingOpalCalmAnnualValueContract.swift`
- `swift Tools/StoreKit/VerifyOpalCalmPaidPathNoCopyLoopContract.swift`
- Focused sparse-plan sweep: `ONBOARDING_PAID_SPARSE_SWEEP_OK:7`
- Full onboarding sweep: `ONBOARDING_SWEEP_OK:33`
- Full StoreKit verifier sweep: `STOREKIT_SWEEP_OK:71`
- iOS temp-copy build: `** BUILD SUCCEEDED **`
- macOS temp-copy build: `** BUILD SUCCEEDED **`
- Evidence logs: `scratch/qa/goal-continuation-20260709/onboarding-paid-sparse/`

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Sync Sign-In Sparse Yearly Plan

Status: **source/Mobbin/contract proof passed; StoreKit and physical runtime proof remain unproved**.

This paid Sync Sign-In copy pass uses only Opal and Calm wording/design language. The sheet keeps the first-scan header `Saved sites on Mac and iPhone` with `$99/year. Add sites once.` The unpaid yearly-plan card no longer repeats the same value as a three-line benefits stack. It now uses one paid value line, `$99/year. Sites on Mac and iPhone.`, followed by the important boundary, `Apps stay on each device.`, and the action `See yearly plan`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription/account status](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Calm account sign-in action screen](https://mobbin.com/screens/44cfe7e2-bdde-45c6-84e6-f9b2360d17e0)

Verification passed:
- `swift Tools/StoreKit/VerifySyncSignInSparseYearlyPlanContract.swift`
- `swift Tools/StoreKit/VerifySyncSignInYearlyPlanHandoffContract.swift`
- Full Sync Sign-In verifier sweep: `Tools/StoreKit/VerifySyncSignIn*.swift`
- Full StoreKit verifier sweep: `STOREKIT_SWEEP_OK:71` in `scratch/qa/goal-continuation-20260709/sync-signin-simpler/storekit-sweep.log`
- iOS temp-copy build: `scratch/qa/goal-continuation-20260709/sync-signin-simpler/build-ios.log`
- macOS temp-copy build: `scratch/qa/goal-continuation-20260709/sync-signin-simpler/build-macos.log`

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-07-09 Physical Readiness Install Command

Status: **source/Mobbin/contract proof passed; physical blocking and live sync remain unproved**.

This proof-tooling pass uses only Opal and Calm wording/design language. Physical readiness now prefers the iPhone hardware UDID from `xctrace` for the build/install command and falls back to CoreDevice IDs only when no hardware UDID is available. The checklist now prints the temp-copy command:

```bash
REFOCUS_PHYSICAL_IOS_DESTINATION='platform=iOS,id=<physical-device-id>' Tools/Release/build-xcode-from-temp-copy.sh --physical-ios
```

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal setup-status screen](https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8)
- [Calm status/action row](https://mobbin.com/screens/fd29ca49-45e8-4339-b27b-4d427e76a6eb)

Verification passed:
- `swift Tools/Devices/VerifyPhysicalReadinessInstallCommandContract.swift`
- `swift Tools/Devices/VerifyPhysicalProofHandoffContract.swift`
- `swift Tools/Devices/VerifyPhysicalReadinessOfflineIPhoneContract.swift`
- `swift Tools/Devices/VerifyPhysicalReadinessBoundedRunnerContract.swift`
- Fresh readiness evidence: `scratch/qa/goal-continuation-20260709/runtime-proof-audit-install-command/physical-readiness.log`
- Fresh Mac runtime evidence: `scratch/qa/goal-continuation-20260709/runtime-proof-audit-install-command/mac-network-filter-runtime.log`
- Fresh device listings: `scratch/qa/goal-continuation-20260709/runtime-proof-audit-install-command/xctrace-devices.log` and `devicectl-devices.log`
- Fresh handoff package: `scratch/qa/physical-proof-handoff-20260709-100526/handoff.md`

Current runtime result:
- Readiness still exits 1. The proof gate correctly blocks on a free/personal Apple Developer account, missing Apple Development identity, ad-hoc/missing-entitlement Mac Network Filter runtime, and disabled iPhone Developer Mode.
- The generated physical iPhone command now uses the xctrace hardware UDID: `REFOCUS_PHYSICAL_IOS_DESTINATION='platform=iOS,id=00008130-000A506C01D3803A' Tools/Release/build-xcode-from-temp-copy.sh --physical-ios`.

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-06-27 Opal Calm No Generic Upgrade Copy

Status: **source/Mobbin/contract proof only; physical blocking and live sync remain unproved**.

This wording pass uses only Opal and Calm design language. Active Websites, native Mac Websites, Settings, Focus, app blocks, focus modes, schedules, stats, family locks, regret windows, and Mac social paid setup states now use `See plan`, `See yearly plan`, `Plan`, `Yearly`, `Yearly plan for saved sites on Mac and iPhone.`, and `$99/year. Mac and iPhone.` instead of generic `Upgrade` / `Premium` labels.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal plan/account row](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810)
- [Calm subscription account row](https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27)
- [Calm yearly plan card](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)

Verification passed:
- `swift Tools/Release/VerifyOpalCalmNoGenericUpgradeCopyContract.swift`

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-06-26 Opal Calm Starter Sites No Tiny Upgrade Copy

Status: **source/Mobbin/contract proof only; physical blocking and live sync remain unproved**.

This copy pass uses only Opal and Calm wording/design language. Website starter-pack receipts no longer make the paid Mac/iPhone feature feel like paying for one saved site. Shared Websites now says `Starter sites saved here. See plan for Mac and iPhone.` Native Mac Websites now says `Starter sites saved here. See plan for iPhone.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal selected blockers](https://mobbin.com/screens/1c506fb0-0146-49c2-9cf6-fd8466c9d705)
- [Calm subscription/settings](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)

Verification passed:
- `swift Tools/Sync/VerifyOpalCalmStarterSitesNoTinyUpgradeCopyContract.swift`

This pass does **not** prove StoreKit sandbox purchase, signed physical iPhone Screen Time/Safari blocking, signed macOS Network Filter blocking, or live Mac/iPhone runtime sync.

## 2026-06-26 Buyer Path No List Jargon

Status: **source/Mobbin/contracts/tests/iOS build/macOS build proof passed; StoreKit and physical runtime proof remain unproved**.

This paid-copy pass uses only Opal and Calm wording/design language. Active Premium, Sync Sign-In, and onboarding paid copy now sells the outcome as `Sites on Mac and iPhone` and `$99/year. Mac and iPhone.` instead of `One list`, `One website list`, `Same saved sites`, or `Same list`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal trial/paywall screen](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [Calm annual plan card](https://mobbin.com/screens/69d20ec2-2ea7-4f96-a582-ed94adccac99)

Verification passed:
- `swift Tools/StoreKit/VerifyOpalCalmNoOneListBuyerPathContract.swift`
- Focused StoreKit/onboarding sweep, active buyer-copy scan, `git diff --check`, Supabase config/schema contracts including live schema probe, and `swift test --jobs 1` (23/23).
- No-sign generic iOS build passed: `scratch/qa/goal-continuation-20260626/buyer-path-no-list-jargon/build-ios-temp-generic-nosign.log`.
- macOS temp-copy build passed: `scratch/qa/goal-continuation-20260626/buyer-path-no-list-jargon/build-macos-temp.log`.
- Signed generic iOS build failed on missing provisioning profiles: `scratch/qa/goal-continuation-20260626/buyer-path-no-list-jargon/build-ios-temp-generic.log`.

This pass does **not** prove StoreKit sandbox purchase, signed-device blocking, or live Mac/iPhone runtime sync.

## 2026-06-26 Website Latest Sites Plain Action

Status: **source/Mobbin/contract proof passed; physical runtime sync remains unproved**.

This wording pass uses only Opal and Calm design language. Websites and native Mac Websites now use `Get latest sites` for the account-pull action, with receipts that say `Latest sites saved here.` or `Latest sites saved on Mac.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal account/settings row](https://mobbin.com/screens/fc07a514-1863-49d3-be36-d0aa00548471)
- [Calm settings/account rows](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)

Verification passed:
- `swift Tools/Sync/VerifyWebsiteLatestSitesPlainActionContract.swift`
- `swift Tools/Sync/VerifyOpalCalmWebsiteSyncRepairCopyContract.swift`

This pass does **not** prove Apple sign-in, StoreKit sandbox purchase, signed-device blocking, or live Mac/iPhone runtime sync.

## 2026-06-26 Supabase Sync Configuration Truth

Status: **source/live-schema contract proof passed; physical sign-in and runtime sync remain unproved**.

This sync-configuration pass uses only Opal and Calm wording/design language. The source change makes ReFocus fail honestly when sync configuration is placeholder, non-HTTPS, or uses an unrecognized public key format, and keeps the customer-facing message as a plain app state.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal account verification/settings row](https://mobbin.com/screens/1b48cc21-f8a1-4442-86e2-763ff355bc18)
- [Calm settings subscription row](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm account support rows](https://mobbin.com/screens/b32f6927-6566-43dd-b278-22aabc925efe)

Verification passed:
- `swift Tools/Supabase/VerifySupabaseContract.swift`
- `swift Tools/Supabase/VerifySupabaseContract.swift --live`
- `swift Tools/Supabase/VerifySupabaseSyncConfigTruthContract.swift`

This pass does **not** prove Apple sign-in, StoreKit sandbox purchase, signed-device blocking, or live Mac/iPhone runtime sync.

## 2026-06-26 Physical Readiness Offline iPhone

Status: **readiness source/contract/evidence proof passed; real purchase, blocking, and live sync remain unproved**.

This physical-readiness pass uses only Opal and Calm wording/design language. The fix is not a blocking claim; it makes the proof gate tell the real next action when Xcode can see a phone but cannot deploy to it. The current readiness report now says `Physical device is visible but not available` for the offline iPhone and the first action is `iPhone: unlock, trust this Mac, turn on Developer Mode, and reconnect.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal account/status row](https://mobbin.com/screens/2b27afad-7efd-4e3f-9aee-d5122e18d6a0)
- [Calm manage account rows](https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79)

Current readiness evidence:
- `scratch/qa/goal-continuation-20260626/physical-readiness-current/readiness.log`
- `scratch/qa/goal-continuation-20260626/physical-readiness-current/xctrace-devices.log`
- `scratch/qa/goal-continuation-20260626/physical-readiness-current/build-ios-temp-generic.log`
- `scratch/qa/goal-continuation-20260626/physical-readiness-current/build-macos-temp.log`

Current blocking result: the project team is configured, but the machine only has a free Personal Team cached, no Apple Development signing identity, an ad-hoc Mac Network Filter build without blocking entitlements, and an offline physical iPhone. The verifier exits non-zero and correctly refuses physical blocking proof.

Verification passed: `VerifyPhysicalReadinessOfflineIPhoneContract.swift`, `VerifyBlockingReadinessPlainStatusContract.swift`, `VerifyPhysicalReadinessVerifierHardeningContract.swift`, connected-device guards, `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, `git diff --check`, `swift test --jobs 1` (23/23), and temp-copy generic iOS/macOS builds. Both build logs contain `** BUILD SUCCEEDED **`; the known CoreSimulator version warning remains local Xcode startup noise.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Sync Sign-In Yearly Plan Handoff

Status: **source/contract/build proof passed; real purchase, blocking, and live sync remain unproved**.

This Sync Sign-In handoff pass uses only Opal and Calm wording/design language. The fix is not a blocking or sync claim; it makes the unpaid Mac/iPhone handoff easier to understand by showing one yearly-plan card instead of `Upgrade` and `Premium` row states. The visible copy is now `Saved sites on Mac and iPhone`, `"$99/year. Add sites once."`, `Yearly plan`, `$99/year. Mac and iPhone.`, `Add sites once`, `Mac and iPhone`, `Start Focus`, `Apps stay on each device.`, and `See yearly plan`. Premium paywall and Sync Sign-In yearly-plan benefit rows are text-first now, with generic checkmark icons removed from the paid conversion card.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal annual paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal habit/account setup](https://mobbin.com/screens/ed11e747-e234-4577-8c74-3431275ad0f9)
- [Calm yearly plan card](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)
- [Calm account/settings rows](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)

Verification passed: `VerifySyncSignInYearlyPlanHandoffContract.swift`, full Sync Sign-In sweep `Tools/StoreKit/VerifySyncSignIn*.swift`, full StoreKit verifier sweep `SUMMARY total=69 fail=0`, `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, `git diff --check`, `swift test --jobs 1` (23/23), temp-copy generic iOS build `scratch/qa/goal-continuation-20260626/sync-signin-yearly-plan-handoff/build-ios-temp-generic.log`, temp-copy macOS build `scratch/qa/goal-continuation-20260626/sync-signin-yearly-plan-handoff/build-macos-temp.log`, and visual QA snapshot `scratch/qa/goal-continuation-20260626/sync-signin-yearly-plan-handoff/sync-signin-yearly-plan-macos.png`. Both build logs contain `** BUILD SUCCEEDED **`; CoreSimulator still emits the known out-of-date warning locally, so this pass did not use an iPhone simulator destination.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 iOS Onboarding Start No Ambush

Status: **source/contract/build proof passed; real purchase, blocking, and live sync remain unproved**.

This onboarding Start pass uses only Opal and Calm wording/design language. The fix is not a blocking claim; it makes the final first-run step respect the user's choice and avoid surprise navigation into paywall or settings. The final iOS Start step now leads to `Choose what to block`, `Turn on Safari`, or `Start Focus`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal completing app setup](https://mobbin.com/flows/210e154f-3fc0-42db-8c2e-ba584f2a0254)
- [Opal scheduling a session](https://mobbin.com/flows/4e2af26e-876e-40e3-a590-edf12cd53a99)
- [Calm onboarding](https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245)
- [Calm Sleep](https://mobbin.com/flows/bdd52f6f-3495-46c7-b68a-3363523e08f6)

Verification passed: `VerifyIOSOnboardingStartNoAmbushContract.swift`, the focused onboarding readiness/action contracts, paid-path guards, `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, `swift test --jobs 1` (23/23), `git diff --check`, temp-copy generic iOS build `scratch/qa/goal-continuation-20260626/ios-onboarding-start-no-ambush/build-ios-temp-generic.log`, and temp-copy macOS build `scratch/qa/goal-continuation-20260626/ios-onboarding-start-no-ambush/build-macos-temp.log`.

The simulator-specific `iPhone 17` build is still blocked by the local CoreSimulator mismatch. A direct in-place generic iOS build also hit the known `Re:Focus` path/dependency-file issue, so the successful iOS proof is the temp-copy generic iOS build.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Mac Onboarding Dynamic Step Header

Status: **source/contract/build/screenshot proof passed; real purchase, blocking, and live sync remain unproved**.

This onboarding header pass uses only Opal and Calm wording/design language. The fix is not a blocking claim; it makes the macOS onboarding flow easier to understand by changing the shell header with the active step instead of showing `Saved sites` on every screen. The header sequence is now `Sites`, `Plan`, `Apps`, and `Start`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal selecting apps](https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b)
- [Opal completing app setup](https://mobbin.com/flows/210e154f-3fc0-42db-8c2e-ba584f2a0254)
- [Calm onboarding](https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245)
- [Calm playing sleep content](https://mobbin.com/flows/63600e37-39b0-4a11-9724-556be88f1b31)

Verification passed: `VerifyMacOnboardingQASnapshotRoutingContract.swift`, temp-copy macOS build, and refreshed screenshots `scratch/qa/goal-continuation-20260626/mac-onboarding-flow/onboarding-sync-after.png`, `scratch/qa/goal-continuation-20260626/mac-onboarding-flow/onboarding-apps-after.png`, and `scratch/qa/goal-continuation-20260626/mac-onboarding-flow/onboarding-ready-after.png`.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Mac Onboarding QA Snapshot Routing

Status: **source/contract/build/screenshot proof passed; real purchase, blocking, and live sync remain unproved**.

This onboarding QA-route pass uses only Opal and Calm wording/design language. The fix is not a user-facing blocking claim; it makes macOS screenshot evidence honest by rendering the requested onboarding step directly. `onboarding-sync` now shows the Mac/iPhone onboarding step instead of falling through to Settings, and the visible plan card now says `Annual` with `$99/year. One list.` instead of repeating the saved-sites label.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal onboarding](https://mobbin.com/flows/91394aa7-8b77-461f-b95a-ad3f177e98f3)
- [Opal completing setup](https://mobbin.com/flows/210e154f-3fc0-42db-8c2e-ba584f2a0254)
- [Calm onboarding](https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245)
- [Calm sleep/onboarding flow](https://mobbin.com/flows/bdd52f6f-3495-46c7-b68a-3363523e08f6)

Verification passed: `VerifyMacOnboardingQASnapshotRoutingContract.swift`, temp-copy macOS build, and refreshed macOS screenshot `scratch/qa/goal-continuation-20260626/onboarding-sync-after-macos.png`.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Premium Paywall Opal Calm Value Sequence

Status: **source/contract/build/screenshot proof passed; real purchase, blocking, and live sync remain unproved**.

This paywall value-sequence pass uses only Opal and Calm wording/design language. The annual card now explains the paid value before the primary action with `Add sites once`, `Mac and iPhone`, and `Start Focus`; the blocking detail is deliberately bounded as `Ready devices block the list.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal trial timeline paywall](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal free-week value timeline](https://mobbin.com/screens/7020174d-74a8-4552-8734-7ff0ec82ac49)
- [Calm plan card](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)
- [Calm premium benefits](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)

Verification passed: `VerifyPremiumPaywallOpalCalmValueSequenceContract.swift`, premium paywall StoreKit/source guard chain, `swift test --jobs 1` (23/23), `git diff --check`, generic iOS device build with `CODE_SIGNING_ALLOWED=NO`, temp-copy macOS build, and refreshed macOS screenshot `scratch/qa/goal-continuation-20260626/paywall-unpaid-after-macos.png`.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Mac Focus Opal Calm Setup Simplicity

Status: **source/contract/build/screenshot proof passed; real purchase, blocking, and live sync remain unproved**.

This Mac Focus setup pass uses only Opal and Calm wording/design language. Mac Focus no longer repeats setup across the header, hero subtitle, body copy, right-side setup card, and primary button. The visible setup-needed state is now `Sites selected.`, `Sites selected`, `Chrome still opens until Mac is set up.`, and one `Set up Mac` primary action.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal session sheet](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal focus setup/session screen](https://mobbin.com/screens/c94af1d1-8917-4a10-933e-ba5579871620)
- [Calm session player](https://mobbin.com/screens/642c1c8a-90b9-4ebd-ae3c-f8163dca2aa5)
- [Calm session detail/player entry](https://mobbin.com/screens/69f9636a-92c3-4730-b7fa-41f62a4626cf)

Verification passed: `VerifyMacFocusOpalCalmSetupSimplicityContract.swift`, temp-copy macOS build, and fresh macOS screenshot `scratch/qa/goal-continuation-20260626/focus-saved-sites-setup-simple-macos.png`.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Website Small List Value First

Status: **source/contract/build/screenshot proof passed; real purchase, blocking, and live sync remain unproved**.

This Websites small-list pass uses only Opal and Calm wording/design language. Websites now keeps starter lists visible when the user has one to four saved sites, removes `$99/year for Mac and iPhone.` from the first Websites paid prompt, and uses direct local-state copy such as `tinder.com is saved. Turn on Mac to block it.` Mac starter-list rows now say `Add`, with `Add 5 at once` only as section metadata.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal app/block-list selection rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal blocked app/object row](https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf)
- [Calm settings rows](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm subscription/account rows](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)

Verification passed: `VerifyWebsiteOpalCalmSavedSitesSimplicityContract.swift`, `VerifyWebsiteUpgradePromiseCopyContract.swift`, `VerifyProtectionOverviewFirstViewportContract.swift`, `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS device build with `CODE_SIGNING_ALLOWED=NO` (CoreSimulator warning, exit 0), temp-copy macOS build, and fresh macOS screenshot `scratch/qa/goal-continuation-20260626/websites-small-list-value-first-macos.png`.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Premium Paywall See Yearly Plan Fallback

Status: **source/contract/build/screenshot proof passed; real purchase, blocking, and live sync remain unproved**.

This paywall fallback pass uses only Opal and Calm wording/design language. The StoreKit-unavailable fallback now says `See yearly plan` instead of `Continue`, with `Loading yearly plan` while products load. Loaded annual products still say `Subscribe for $99/year`, so screenshots do not claim purchase readiness before StoreKit products are available.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal annual subscription paywall](https://mobbin.com/screens/d0e1b80e-c7b5-4554-a5a8-72f3f592288d)
- [Opal trial timeline paywall](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Calm settings rows](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm subscription account rows](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)

Verification passed: `VerifyPremiumPaywallSeeYearlyPlanFallbackContract.swift`, focused paywall fallback/purchase-language guards, temp-copy macOS build, and fresh macOS screenshot `scratch/qa/goal-continuation-20260626/paywall-see-yearly-plan-macos.png`.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Connected Devices Save On Mac iPhone

Status: **source/contract/build/screenshot proof passed; real purchase, blocking, and live sync remain unproved**.

This connected-device wording pass uses only Opal and Calm wording/design language. Settings and Connected Devices now use `Save on Mac` / `Save on iPhone`, `Check iPhone` / `Check Mac`, `Details` with `Mac and iPhone`, `Sites` count copy such as `3 sites`, and `Saved here.` instead of `Saved sites stay here.` The Connected Devices summary no longer repeats the saved-site favicon stack; site identity appears once in the `Sites` row. The macOS renderer QA route seeds Connected Devices directly so the screenshot does not use cached one-site evidence.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus session state](https://mobbin.com/screens/c355b42f-3141-4e99-baf4-4e0c1f04ed75)
- [Opal app/block-list selection rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal settings/account rows](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Calm settings rows](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)

Verification passed: `VerifyConnectedDeviceOpalCalmSaveOnLanguageContract.swift`, `VerifyConnectedDeviceFirstViewportDeviceRowsContract.swift`, `ConnectedDeviceOpalCalmCurrentGuard.swift`, `VerifyConnectedDevicePlainLanguageContract.swift`, `VerifyNativeDeviceIconResetContract.swift`, `VerifyCurrentDesignReferencePolicyContract.swift`, stale reference/copy scan across active Swift source, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build with `CODE_SIGNING_ALLOWED=NO` (CoreSimulator warning, exit 0), temp-copy macOS build, and final macOS snapshot `scratch/qa/goal-continuation-20260626/connected-devices-save-on-macos.png`.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Premium Setup Count-Free Rows

Status: **source/contract/build/screenshot proof passed; real purchase, blocking, and live sync remain unproved**.

This paid setup row pass uses only Opal and Calm wording/design language. Premium setup now uses `Ready` or `Set up` instead of a visible setup fraction, active Premium setup says `Save on Mac` or `Save on iPhone` instead of `Add Mac` / `Add iPhone`, the collapsed row says `Details` with `Mac and iPhone`, and selected app rows say `Apps selected.` / `Mac apps selected.` instead of count-led setup copy. Diagnostic counts stay behind Help/support copy. macOS QA snapshots can render active Premium directly with `premium-active`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal free-plan/settings rows](https://mobbin.com/screens/fc07a514-1863-49d3-be36-d0aa00548471)
- [Calm settings/account rows](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)

Verification passed: `VerifyPremiumSetupCountFreeRowsContract.swift`, `VerifyPremiumActiveSetupLanguageResetContract.swift`, `VerifyPremiumSetupTextFirstActionContract.swift`, full StoreKit sweep `SUMMARY total=66 fail=0`, `swift test --jobs 1` (23/23), `git diff --check`, generic iOS simulator build, temp-copy macOS build, and screenshot `scratch/qa/goal-continuation-20260626/premium-active-opal-calm-details-macos.png`.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Premium Paywall No-Echo Buyer Copy

Status: **source/contract/build proof passed; real purchase, blocking, and live sync remain unproved**.

This annual buyer-copy pass uses only Opal and Calm wording/design language. Unpaid Premium now says `Block the sites you keep opening`, `One list for Mac and iPhone.`, `One list. Mac and iPhone.`, and `Add sites once. They appear on Mac and iPhone.` App-specific limits stay behind Help as `Saved sites work on Mac and iPhone. Apps stay on each device.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal annual paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Calm App Store subscription sheet](https://mobbin.com/screens/10f69108-890c-47b1-8b41-26feee42d44b)

Verification passed: full StoreKit verifier sweep with `SUMMARY total=65 fail=0`, `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 App Selection Icon Clarity

Status: **source/contract/build proof passed; real deselection on device and blocking remain unproved**.

This selected-target and row-icon pass uses only Opal and Calm wording/design language. Selected Screen Time targets now show grouped real token rows for `Apps`, `Categories`, and `Websites`, with direct remove actions and a visible `Clear` action. Website setup/test prompt rows avoid repeated favicons, Connected Devices uses saved-site favicons when available, and the compact shared-site glyph is a simple website symbol.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal selected app/object row](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal apps blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Calm edit/settings row](https://mobbin.com/screens/ca465b6b-e0cc-4628-ac87-4dd67aa4b4be)
- [Calm settings row](https://mobbin.com/screens/73835178-41cc-4045-888f-96d9ea3b102b)

Verification passed: `VerifyAppSelectionEditingContract.swift`, `VerifyBlockingRowsUseTargetIconsContract.swift`, `VerifyNativeDeviceIconResetContract.swift`, `VerifyNativeRowIconResetContract.swift`, `VerifyCleanIconOverflowTreatmentContract.swift`, `VerifyCalmIconFamilyContract.swift`, `VerifySimpleNativeIconVocabularyContract.swift`, `VerifyStarterListIconSimplicityContract.swift`, `VerifyWebsiteFaviconFallbackClarityContract.swift`, `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove FamilyActivityPicker deselection on a physical iPhone, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Sync Sign-In Save On Mac iPhone

Status: **source/contract/build proof passed; real purchase, blocking, and live sync remain unproved**.

This paid setup pass uses only Opal and Calm wording/design language. Sync Sign-In now says `Save on Mac`, `Save on iPhone`, `Add sites after setup.`, `Saved sites stay here.`, `Open Mac`, `Open iPhone`, and `Start Focus` instead of generic setup/ready language.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal paid setup/subscription detail](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [Opal Premium paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Calm settings/account rows](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm subscription/account rows](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)

Verification passed: full StoreKit verifier sweep with `SUMMARY total=65 fail=0`, `VerifySyncSignInActivationCockpitContract.swift`, `VerifySyncSignInDeviceSetupCopyContract.swift`, `VerifySyncSignInDistractingSitesCopyContract.swift`, `VerifySyncSignInLessSetupCopyContract.swift`, `VerifySyncSignInLinkedDeviceSnapshotContract.swift`, `VerifySyncSignInMacIPhoneCopyContract.swift`, `VerifySyncSignInNextStepContract.swift`, `VerifySyncSignInOpalCalmSavedReceiptContract.swift`, `VerifySyncSignInSimpleNextActionContract.swift`, `VerifyPremiumOneWebsiteListBuyerPathContract.swift`, `VerifyPremiumPersistentSetupGuideContract.swift`, `VerifyPremiumSyncIconographyParityContract.swift`, `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Website Focus Safari Mac Setup Test Copy

Status: **source/contract/build proof passed; real purchase, blocking, and live sync remain unproved**.

This setup/check-copy pass uses only Opal and Calm wording/design language. Focus preflight now says `Safari setup` and `Turn on Safari before Focus can block saved sites.` Websites now separates setup, Focus, and browser check copy with `Turn on Safari first.`, `Turn on Mac to block sites.`, `Start Focus when ready.`, `Open a saved site to check.`, and simulator `Details`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal active focus setup](https://mobbin.com/screens/ff6f576c-2e5d-4fbd-ad98-599b618879ce)
- [Opal blocking/list row](https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc)
- [Calm settings/support row](https://mobbin.com/screens/fd29ca49-45e8-4339-b27b-4d427e76a6eb)
- [Calm settings row](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)

Verification passed: `VerifyFocusStartSafariSetupGateContract.swift`, `VerifyWebsiteBlockingTestRowSimpleCopyContract.swift`, `VerifyWebsiteSimulatorBlockingTruthContract.swift`, `WebsiteOpalCalmCurrentGuard.swift`, `VerifyWebsiteOpalCalmSupportSummaryLanguageContract.swift`, the full current Website Sync sweep with `SUMMARY total=96 fail=0`, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, real browser blocking, or live Mac/iPhone sync.

## 2026-06-26 Settings Opal Calm Sentence Case Sections

Status: **source/contract/build proof passed; real purchase, blocking, and live sync remain unproved**.

This Settings label pass uses only Opal and Calm wording/design language. Settings now uses sentence case for visible section labels: `Privacy`, `Billing summary`, `More focus tools`, `Device sync`, `Data & privacy`, `Local apps`, `Experience`, `Accountability`, `Notifications`, `System Focus`, `Blocking`, and `About`. Data/privacy details now say `Copy data export`, `Share data export`, and `Reset app picks`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Calm settings list](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm account settings](https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b)
- [Opal account/settings rows](https://mobbin.com/screens/2b27afad-7efd-4e3f-9aee-d5122e18d6a0)
- [Opal utility settings rows](https://mobbin.com/screens/658bc582-2421-4474-9dda-3dd05b6cadb1)

Verification passed: `VerifySettingsOpalCalmSentenceCaseSectionsContract.swift`, `VerifySettingsSingleSyncPitchContract.swift`, `VerifySettingsDataPrivacyExportContract.swift`, `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, affected Settings/Premium/voice guardrails, focused all-caps Settings label scans, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Settings Premium Opal Calm Support Language

Status: **source/contract/build proof passed; real purchase, blocking, and live sync remain unproved**.

This Settings and Premium support-language pass uses only Opal and Calm wording/design language. Settings now favors short help/check labels: `Blocking check`, `Check again`, `Help topic`, `Based on what needs attention`, and `Device`. Copied Settings summaries now say `Current status`, `Devices`, `Account updates`, `Blocking`, `Before we say it works everywhere`, `Ready steps`, `Signed-device check`, and `Next steps`. Premium setup help now says `Help & Support`, `Private until you copy or share.`, `Help copied`, and `ReFocus Premium Help`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus session sheet](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal solo focus setup](https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd)
- [Calm manage account rows](https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79)
- [Calm help and support rows](https://mobbin.com/screens/9d68f114-6a7d-4747-9ca4-5661a03fca2a)

Verification passed: `VerifySettingsPremiumOpalCalmSupportLanguageContract.swift`, affected support/premium guards, `VerifyOpalCalmProductVoiceContract.swift`, `VerifyRuntimeProofTestFocusContract.swift`, `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, focused stale diagnostic wording scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Focus Settings Opal Calm Help Language

Status: **source/contract/build proof passed; real blocking and live sync remain unproved**.

This Focus and Settings wording pass uses only Opal and Calm wording/design language. Focus status now says `Mac and iPhone: ... Open help.` instead of diagnostics language. Mac Focus now uses `Mac: ... iPhone: ...` and `Help`. Settings now uses `Check blocking`, `Open blocking help`, `Copy blocking summary`, `Share blocking summary`, `Share a blocking summary. Local app choices stay private.`, `Based on what needs attention`, and `ReFocus Blocking Summary`. Settings blocking summary source proof stays separate from real signed-device blocking proof. Activity empty device state says `Sessions from Mac and iPhone will appear here.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus session sheet](https://mobbin.com/screens/c355b42f-3141-4e99-baf4-4e0c1f04ed75)
- [Opal active focus session](https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4)
- [Calm manage account rows](https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79)
- [Calm settings list](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)

Verification passed: `VerifyFocusSettingsOpalCalmHelpLanguageContract.swift`, `VerifyFocusStartOpalCalmSingleActionContract.swift`, `VerifySettingsSyncHealthReportContract.swift`, `VerifyConnectedDeviceOpalCalmNoProofClutterContract.swift`, `ConnectedDeviceOpalCalmCurrentGuard.swift`, `VerifyProtectionOpalCalmHelpSummaryLanguageContract.swift`, `VerifyProtectionSupportReportContract.swift`, `VerifyProtectionSupportShareContract.swift`, `VerifyProtectionSupportCategoryContract.swift`, `VerifyPrimaryTabFirstViewportContract.swift`, `VerifySettingsNextStepFirstViewportContract.swift`, `VerifyMacFocusFriendlyDashboardContract.swift`, `VerifyOpalCalmProductVoiceContract.swift`, `VerifyRuntimeProofTestFocusContract.swift`, `VerifyCurrentDesignReferencePolicyContract.swift`, and `VerifyStatusLedgerFreshnessContract.swift`.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Premium Opal Calm Billing Summary Language

Status: **source/contract/build proof passed; real StoreKit and live sync remain unproved**.

This Premium billing wording pass uses only Opal and Calm wording/design language. The account route now favors a simple `Subscription` row with `Active` or `Free plan`, `Billed by Apple. Saved sites stay in ReFocus.`, `ReFocus Billing Summary`, `BILLING SUMMARY`, `Only if support asks`, `Copy summary`, `Share summary`, `Copy billing summary`, and `Share billing summary`. Paywall purchase/restore copy now says `Purchase pending. Check the App Store.`, `Purchase did not finish. Try again or restore.`, `No active subscription found`, and `Yearly plan did not load`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal account/subscription settings](https://mobbin.com/screens/0bdcfae4-a70b-4fc3-9a05-a07858d2232d)
- [Opal subscription status row](https://mobbin.com/screens/ec638378-159b-4234-8e0c-e6e1db7fe5f9)
- [Opal subscription/account row](https://mobbin.com/screens/5097c3fe-ae25-40af-bd42-c5bba3d92215)
- [Calm settings subscription row](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm manage account rows](https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79)
- [Calm account/subscription settings](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)
- [Calm account support rows](https://mobbin.com/screens/b32f6927-6566-43dd-b278-22aabc925efe)

Verification passed: `VerifyPremiumOpalCalmBillingSummaryLanguageContract.swift`, `VerifyBillingAccessReportContract.swift`, `VerifyPremiumSubscriptionControlContract.swift`, `VerifySettingsSyncStateClarityContract.swift`, `VerifyOpalCalmProductVoiceContract.swift`, `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, focused stale Premium billing wording scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, App Store renewal/restore behavior, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Activity Opal Calm Weekly Summary Language

Status: **source/contract/build proof passed; real blocking and live sync remain unproved**.

This Activity wording pass uses only Opal and Calm wording/design language. Activity now favors simple weekly-summary language: `ReFocus Weekly Summary`, `Devices included`, `Copy summary`, `Share summary`, `Summary copied`, `Copy weekly summary`, `Share weekly summary`, and `View Screen Time`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal profile weekly stats](https://mobbin.com/screens/b8d0f092-b1b3-4a57-af2b-90edb8229111)
- [Opal progress/session rows](https://mobbin.com/screens/2a079073-55dc-4fad-a1e8-7aa7ddf175f5)
- [Calm activity/history rows](https://mobbin.com/screens/be793c29-cf4d-4324-8202-dbbc9848e41b)
- [Calm profile history](https://mobbin.com/screens/419d74b6-6ac7-4f33-a0fe-3841d807b838)

Verification passed: `VerifyActivityOpalCalmWeeklySummaryLanguageContract.swift`, `VerifyWeeklyProtectionReportContract.swift`, `VerifyWeeklyProtectionReportActionsContract.swift`, `VerifyActivitySyncReceiptFirstViewportContract.swift`, `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyOpalCalmProductVoiceContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, focused stale Activity summary wording scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Protection Opal Calm Help Summary Language

Status: **source/contract/build proof passed; real blocking and live sync remain unproved**.

This Protection help pass uses only Opal and Calm wording/design language. Settings Protection help now favors short summary/support labels: `Test once`, `Check blocking`, `Copy steps`, `Share steps`, `Support`, `Copy summary`, `Share summary`, `PRIVACY`, `Copy ID`, `Include device IDs`, `Based on what needs attention`, and `Contact support`. The copied handoff says `ReFocus Blocking Steps` and keeps `Mac and iPhone check: still needed`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal support/settings rows](https://mobbin.com/screens/7836b32b-ea78-47b8-a249-76b75a6598b8)
- [Opal settings utility rows](https://mobbin.com/screens/f30dfd90-45e7-490a-87ae-099f9a256973)
- [Calm settings support rows](https://mobbin.com/screens/25c2a0ce-0847-4cb3-976c-b3c0a3b367b4)
- [Calm account settings](https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b)

Verification passed: `VerifyProtectionOpalCalmHelpSummaryLanguageContract.swift`, `VerifyRuntimeProofChecklistContract.swift`, `VerifyRuntimeProofAttemptReceiptContract.swift`, `VerifyProtectionSupportReportContract.swift`, `VerifyProtectionSupportShareContract.swift`, `VerifyProtectionSupportPrivacyExportContract.swift`, `VerifyProtectionSupportCategoryContract.swift`, `VerifyProtectionContactSupportContract.swift`, `VerifyCurrentDesignReferencePolicyContract.swift`, `VerifyOpalCalmProductVoiceContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, `VerifyResidualProofLanguageCleanupContract.swift`, focused stale Protection help wording scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Opal Calm Summary Check Language

Status: **source/contract/build proof passed; real blocking and live sync remain unproved**.

This Activity/session/schedule wording pass uses only Opal and Calm design language. The visible copy now favors summary/check/history/help language: `Session Summary`, `BLOCKING CHECK`, `Check ID`, `Check window`, `Copy summary`, `Share summary`, `Summary copied`, `Help`, `HISTORY`, `From Activity`, `ReFocus Schedule Check`, and `Test on Mac and iPhone`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal profile/session stats](https://mobbin.com/screens/b8d0f092-b1b3-4a57-af2b-90edb8229111)
- [Opal focus score/activity rows](https://mobbin.com/screens/f8d327d0-dba6-4a81-ac52-f9443ae1015b)
- [Calm manage account rows](https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79)
- [Calm profile history](https://mobbin.com/screens/1ee16947-c00a-4a9f-864d-43432ecd2350)

Verification passed: `VerifyOpalCalmSummaryCheckLanguageContract.swift`, runtime receipt/history/action contracts, schedule receipt/history contracts, current design-reference policy guard, status-ledger freshness, product-voice guard, focused stale wording scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Website Opal Calm Support Summary Language

Status: **source/contract/build proof passed; real blocking and live sync remain unproved**.

This Websites support/recovery pass uses only Opal and Calm wording/design language. iOS and macOS recovery actions now read as summary/help rows: `Copy summary`, `Share summary`, `Summary copied`, `Support summary is in More.`, `Help`, and `Start Focus`. User-facing support summaries no longer say `Copy Details`, `Share Details`, `Details copied`, `Technical sync detail`, `Policy fingerprint`, `Policy domains`, `Realtime connected`, `Website Sync Check`, or `Website Policy Conflict`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal support rows](https://mobbin.com/screens/6fb15136-2f82-4ec3-bc60-228a0f07af16)
- [Opal settings utility rows](https://mobbin.com/screens/f30dfd90-45e7-490a-87ae-099f9a256973)
- [Opal account rows](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Calm manage account](https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79)
- [Calm settings list](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm account settings](https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b)

Verification passed: `VerifyWebsiteOpalCalmSupportSummaryLanguageContract.swift`, current design-reference policy guard, adjacent Website Opal/Calm recovery/saved-site guardrails, focused stale Website support wording scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Onboarding Opal Calm First Run Simplicity

Status: **source/contract/build proof passed; real blocking and live sync remain unproved**.

This onboarding pass uses only Opal and Calm wording/design language. iOS and macOS onboarding now lead with the object the user recognizes: sites, Mac and iPhone, apps, Safari, and the start action. Secondary actions say `Skip for now`, and ready states say `Start here. Mac can wait.` or `Start here. iPhone can wait.` The first run no longer shows `Settings path`, `Review setup before Safari blocks them.`, `Continue on iPhone`, `Continue on Mac`, `Apps are optional`, `Websites are separate`, or `Set up Mac next.` as active onboarding copy.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal onboarding](https://mobbin.com/flows/91394aa7-8b77-461f-b95a-ad3f177e98f3)
- [Opal selecting apps](https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b)
- [Calm onboarding](https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245)
- [Calm welcome choice screen](https://mobbin.com/screens/1c39558d-3f43-42bf-b2f6-3f2c37b495e3)

Verification passed: `VerifyOnboardingOpalCalmFirstRunSimplicityContract.swift`, current design-reference policy guard, `VerifyNoVagueBothDeviceCopyContract.swift`, `VerifyPremiumOnboardingOpalCalmAnnualValueContract.swift`, `VerifyMacSetupPlainLanguageContract.swift`, `VerifyFocusStartOpalCalmStartLanguageContract.swift`, `VerifyOpalCalmPaidPathNoCopyLoopContract.swift`, `VerifyOpalCalmPrimaryNavigationNamingContract.swift`, stale onboarding-copy scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Opal Calm Object Icon Overflow

Status: **source/contract/build proof passed; real blocking and live sync remain unproved**.

The current icon pass uses only Opal and Calm wording/design language. ReFocus keeps app/site object identity clean: native Screen Time labels, Mac app icons, and favicons stay unframed, and overflow counts sit beside the artwork as muted metadata instead of colored sticker badges.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal selected app/object row](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Opal blocking list row](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Calm account settings](https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b)
- [Calm settings list](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)

Verification passed: `VerifyOpalCalmObjectIconOverflowContract.swift`, `VerifyCurrentDesignReferencePolicyContract.swift`, focused icon guardrails, stale badged-icon scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Opal Calm Brand Palette Reset

Status: **source/contract/build proof passed; real blocking and live sync remain unproved**.

The current brand pass uses only Opal and Calm wording/design language. ReFocus product chrome is constrained to paper surfaces, ink actions, quiet steel status, and restrained destructive color. App icons, favicons, and user-selected objects can carry identity color; ordinary setup/readiness rows should stay calm and neutral.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal settings/detail surface](https://mobbin.com/screens/1d0d89ab-2742-4247-a8ec-f6c04cb20d8d)
- [Opal blocking object list](https://mobbin.com/screens/ce07e249-834d-4da3-89b4-ebf79f31a183)
- [Calm account settings](https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b)
- [Calm settings list](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)

Verification passed: `VerifyOpalCalmBrandPaletteContract.swift`, focused Opal/Calm guard sweep (27 files), rejected-color source scan, stale Opal/Calm wording scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Website Opal Calm Contract Consolidation

Status: **Website source/contract proof passed; real blocking and live sync remain unproved**.

Website verifier contracts now use only Opal and Calm wording/design language for this pass. The current guard enforces `Distracting sites`, `Sites`, `Add sites to block.`, `Saved. Focus is off.`, `Blocking during Focus.`, `Saved sites on Mac and iPhone.`, real website identity, and local setup copy such as `Turn on Safari to block sites.` and `Turn on Mac to block sites.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus session](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal selected apps row](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Calm settings list](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm account settings](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)

Verification passed: `WebsiteOpalCalmCurrentGuard.swift` plus every `VerifyWebsite*.swift` contract in `Tools/Sync`.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Connected Devices Opal Calm Contract Consolidation

Status: **connected-device source/contract proof passed; real blocking and live sync remain unproved**.

Connected-device verifier contracts now use only Opal and Calm wording/design language for this pass. The current guard enforces sparse account rows: `Sites`, current device, other device, real saved-site favicons, `Mac and iPhone`, support behind `More`, `Add this device.`, `Saved on Mac and iPhone.`, and `Saved on this device.` Old choose-list, visible handoff, visible proof, linked-device, and telemetry-style copy stays banned.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal settings rows](https://mobbin.com/screens/fc07a514-1863-49d3-be36-d0aa00548471)
- [Opal utility settings](https://mobbin.com/screens/f30dfd90-45e7-490a-87ae-099f9a256973)
- [Opal account settings](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Calm account settings](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)

Verification passed: `ConnectedDeviceOpalCalmCurrentGuard.swift` plus every `VerifyConnectedDevice*.swift` contract in `Tools/Sync`.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Connected Devices Opal Calm Account Rows

Status: **source/contract/build proof passed; real blocking and live sync remain unproved**.

Connected Devices now uses only Opal and Calm wording/design language for this pass. The first read is a sparse account-row model: `Sites`, the current device, the other device, and one action. Device setup says `Add this device.`, matched saved-site policy says `Saved on Mac and iPhone.`, and current-device policy says `Saved on this device.` Sync Sign-In stops after `Done` instead of sending the user into another Settings screen.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal settings rows](https://mobbin.com/screens/ec638378-159b-4234-8e0c-e6e1db7fe5f9)
- [Opal account settings](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Opal settings detail](https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d)
- [Calm account settings](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)

Verification passed: `VerifyConnectedDevicePlainLanguageContract.swift`, `VerifyConnectedDeviceFirstViewportDeviceRowsContract.swift`, `VerifyConnectedDeviceOpalCalmNoProofClutterContract.swift`, `VerifySettingsOpalCalmPlainAccountRowsContract.swift`, focused active-source stale-copy scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Website Opal Calm Saved Blocking Truth

Status: **source/contract proof only; real blocking and live sync remain unproved**.

Websites now uses only Opal and Calm wording/design language for this pass. The first read is `Distracting sites`; the saved-domain list label is `Sites`; local state copy is `Saved. Turn on Safari to block.`, `Saved. Turn on Mac to block.`, `Saved. Focus is off.`, or `Blocking during Focus.` The browser check says `Open a saved site to check.` Simulator copy says `Preview. Blocking works on iPhone or Mac.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus session](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal selected apps row](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Calm settings list](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm account/settings](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)

Verification passed: `VerifyWebsiteListPlainSyncCopyContract.swift`, `VerifyWebsiteOpalCalmSavedSitesSimplicityContract.swift`, `VerifyWebsiteBlockingTestRowSimpleCopyContract.swift`, `VerifyWebsiteBlockingDeviceSpecificActionContract.swift`, and `VerifyWebsiteSimulatorBlockingTruthContract.swift`. Active Website source scan found no rejected phrases. `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build passed.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Premium Paid Path Opal Calm Simplification

Status: **source/contract/build proof only; real purchase, blocking, and live sync remain unproved**.

Premium now uses only Opal and Calm wording/design language for the current paid-path pass. The first read is `Block the sites you keep opening`, `Saved sites on Mac and iPhone.`, `Annual`, `$99/year`, and `Billed by Apple.` Active Premium setup no longer says saved sites are `ready` in the primary setup copy. The next action is one plain step: `Sign in once`, `Save on Mac`, `Save on iPhone`, `Add sites`, `Turn on Safari`, `Turn on Mac`, or `Start Focus`. Sync recovery says `Saved sites stay here.` or `Add sites after setup.` Empty Websites paid rows now use `$99/year for Mac and iPhone.` with `See plan`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription ladder](https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978)
- [Opal focus setup sheet](https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365)
- [Calm annual plan](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)
- [Calm Premium detail](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)

Guardrails passed: `VerifyPremiumSetupNextActionFirstContract.swift`, `VerifyPremiumActiveEmptySavedSitesSetupContract.swift`, `VerifyPremiumActiveMacIPhonePromiseContract.swift`, `VerifyPremiumAnnualProofMacIPhoneLanguageContract.swift`, `VerifyPremiumSyncPreparedProofCopyContract.swift`, `VerifyOpalCalmPaidPathNoCopyLoopContract.swift`, `VerifyPremiumNoOneSiteSetupCopyContract.swift`, `VerifyPremiumActiveSetupLanguageResetContract.swift`, `VerifyPremiumPermissionDeviceStateCopyContract.swift`, `VerifyPremiumPersistentSetupGuideContract.swift`, `VerifyPremiumPostPurchaseHandoffReportContract.swift`, `VerifyPremiumProtectionHandoffContract.swift`, `VerifyPremiumSetupCompletionContract.swift`, `VerifyPremiumSetupTextFirstActionContract.swift`, `VerifyPremiumSyncGatingContract.swift`, and `VerifyWebsitePremiumSyncUpgradeContract.swift`. Full StoreKit verifier sweep passed with `SUMMARY total=64 fail=0`. Focused active-source stale wording scan found no rejected paid-path phrases. `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build passed. Existing screenshot proofs remain `scratch/qa/premium-no-one-site-20260626/iphone17-paywall-after.png` and `scratch/qa/premium-no-one-site-20260626/iphone17-sync-signin-recovery-after.png`.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync. The broad non-physical sweep at `scratch/qa/goal-continuation-20260626/nonphysical-verifiers.log` still reports `SUMMARY total=408 fail=200`.

## 2026-06-26 Blocking Truth Row Labels Opal Calm

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Focus block-list previews now show `Setup` when saved websites cannot block yet on a real device. Saved website rows now say `Not blocking`, `Focus off`, or `Blocking`; macOS rows say `Not blocking on Mac`, `Focus off`, or `Blocking`. Simulator-only saved-site previews can still say `Saved` because simulator builds cannot prove runtime blocking.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal blocking/list row](https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc)
- [Calm settings/account row](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)

Verification passed:
- `swift Tools/Enforcement/VerifyActiveBlockListPreviewContract.swift`, `swift Tools/Enforcement/VerifySavedWebsiteDoesNotPromiseBlockingContract.swift`, `swift Tools/Enforcement/VerifyWebsiteBlockingTestRowSimpleCopyContract.swift`, focused stale false-blocking scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

Remaining audit state:
- The broad non-physical sweep at `scratch/qa/goal-continuation-20260626/nonphysical-verifiers.log` still reports `SUMMARY total=408 fail=200`, so this pass is not an end-to-end completion claim.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Connected Devices Opal Calm No Proof Clutter

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Connected Devices details now use only Opal and Calm wording/design language for the current pass. Expanded details show saved-sites/Mac/iPhone rows, device rows, and a small support row. Copy/share support receipts sit behind `More`. Sync Sign-In no longer routes the other-device instruction into Settings; it closes after `Done`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal account/settings](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Opal settings modal](https://mobbin.com/screens/1b48cc21-f8a1-4442-86e2-763ff355bc18)
- [Calm settings list](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm settings/account list](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)

Verification passed:
- `swift Tools/Sync/VerifyConnectedDeviceOpalCalmNoProofClutterContract.swift`, focused stale proof-clutter scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build, and temp-copy macOS build.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Sync Sign-In Opal Calm Saved Receipt

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Sync Sign-In now uses only Opal and Calm wording/design language for the current pass. Completed saved sites say `Saved sites on Mac and iPhone.`, current-device setup says `Save on Mac` or `Save on iPhone`, paired-device handoff says `Open Mac` or `Open iPhone`, and rows use compact statuses such as `Saved`, `On`, `Open`, and `Add`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal account/settings](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Opal settings detail](https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d)
- [Calm account/settings](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm subscription/settings row](https://mobbin.com/screens/174fd6d1-5441-4769-a173-9f73a84b4375)

Verification target:
- `swift Tools/StoreKit/VerifySyncSignInOpalCalmSavedReceiptContract.swift`, the full Sync Sign-In guard sweep, focused Opal/Calm language guards, `git diff --check`, `swift test --jobs 1`, and focused platform builds.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Premium Opal Calm Annual Help Copy

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Premium now keeps the annual buyer line shorter: `Add sites once for Mac and iPhone.` The app/device boundary sits behind Help as `After purchase` with `Saved sites work on Mac and iPhone. Pick apps on each device.` Plan-loading copy now names the App Store and annual plan instead of plan/status/catalog language.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal premium paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal annual/trial explainer](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal account setup flow](https://mobbin.com/flows/79ce4841-55da-4728-9ea4-29b3b162ba02)
- [Calm Premium detail](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)
- [Calm annual subscription](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)
- [Calm onboarding/subscription flow](https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245)

Verification target:
- `swift Tools/StoreKit/VerifyPremiumOpalCalmAnnualHelpCopyContract.swift`, focused Premium paywall guardrails, stale annual-card wording scan, `git diff --check`, `swift test --jobs 1`, and focused platform builds.

This pass does **not** prove StoreKit sandbox purchase, Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, or live Mac/iPhone sync.

## 2026-06-26 Website Opal Calm No Sync Jargon

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Websites, Settings, and Mac Focus now remove visible list-choice/internal sync wording from the saved-sites recovery path. The conflict card says `Update saved sites` and `Saved sites on Mac and iPhone.`, while secondary recovery actions sit behind `More`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal account/settings](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Opal selecting apps flow](https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b)
- [Calm account/settings](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)
- [Calm onboarding/subscription flow](https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245)

Verification target:
- `swift Tools/Release/VerifyWebsiteOpalCalmNoSyncJargonContract.swift`, focused stale visible Websites jargon scan, `git diff --check`, `swift test --jobs 1`, and focused platform builds.

This pass does **not** prove Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-26 Opal Calm No One Site Value Language

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Premium setup, Websites sync notices, Mac Focus, onboarding, and Activity now avoid visible one-site value framing. The replacement language is `Saved sites are ready on Mac and iPhone.`, `Saved here. Open ReFocus...`, `Saved`, `Choose what to block.`, and `Add sites or apps to the next Focus.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal premium paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal annual/trial explainer](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Calm Premium detail](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)
- [Calm annual subscription](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)

Verification passed:
- `swift Tools/Release/VerifyOpalCalmNoOneSiteValueLanguageContract.swift`, Premium no-one-site setup guard, focused Activity guards, stale one-site value scan, `git diff --check`, `swift test --jobs 1` (23/23), temp-copy macOS build, and generic iOS simulator build.

This pass does **not** prove Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-26 Focus Start Opal Calm Single Action

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Focus, onboarding, Websites, Settings, Premium, schedules, and start-refusal copy now use only Opal/Calm-style single-action wording for this pass. The visible vocabulary is `What blocks`, `Choose what to block`, `Nothing will block yet`, `Start a timer, or choose sites and apps first.`, `Turn on Safari first.`, `Turn on Mac`, `Turn on Mac to block sites.`, and `Timer only`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus session](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal block setup](https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd)
- [Calm session start](https://mobbin.com/screens/6c398958-ef13-4273-be7b-4fc10e95d447)
- [Calm activity/start surface](https://mobbin.com/screens/bf8215e2-70a0-4d2e-bf96-7bc4db0cb170)

Verification passed:
- `swift Tools/Release/VerifyFocusStartOpalCalmSingleActionContract.swift`, product-voice guard, no-instruction-chain guard, Mac setup guard, stale active-source wording scan, `git diff --check`, `swift test --jobs 1` (23/23), generic iOS simulator build from temp source, and temp-copy macOS build.

This pass does **not** prove Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-26 Opal Calm Saved Sites Simplicity

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Websites now simplifies the saved-sites flow using only Opal and Calm wording/design language. The empty state shows starter lists before upgrade, the starter list header says `Add 5 at once`, the paid prompt says `Saved sites on Mac and iPhone.`, and saved-site rows stay quiet with `Saved` unless Focus is actively blocking. The single action row is responsible for setup, start, open, sign-in, upgrade, retry, or update.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal blocking setup](https://mobbin.com/screens/3ad2ad02-3dd4-4a0a-8ad3-ca81a76256f0)
- [Opal blocked list row](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Calm settings row](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm settings/subscription row](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)

Verification target:
- `swift Tools/Sync/VerifyWebsiteOpalCalmSavedSitesSimplicityContract.swift`, stale Websites copy scan, `git diff --check`, `swift test --jobs 1`, and temp-copy iOS/macOS builds.

This pass does **not** prove Safari Content Blocker enforcement, signed macOS Network Filter blocking, physical Screen Time shields, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-26 Premium Opal Calm Plan Value Line

Status: **source/contract/build/simulator screenshot proof only; real blocking and live sync remain unproved**.

Premium now uses one plain annual value line: `Add sites once for Mac and iPhone.` Help copy says `Saved sites work on Mac and iPhone. Pick apps on each device.` iOS and macOS onboarding now avoid `Sync`, `Same site list`, and shared-list wording in favor of `Mac and iPhone`, `Saved sites on Mac and iPhone.`, and `$99/year for Mac and iPhone.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal annual paywall](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal trial plan](https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978)
- [Opal annual option](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9)
- [Calm annual sheet](https://mobbin.com/screens/a9a819be-799d-43a2-99c0-4c0c1e3c14ac)
- [Calm Premium detail](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)
- [Calm annual detail](https://mobbin.com/screens/0beefc95-b82f-4542-87d0-620267d5b94d)

Screenshot evidence:
- `scratch/qa/premium-opal-calm-value-line-20260626/iphone17-paywall-value-line.png`
- `scratch/qa/premium-opal-calm-value-line-20260626/iphone17-onboarding-sync-value-line.png`
- `scratch/qa/premium-opal-calm-value-line-20260626/macos-paywall-unpaid-value-line.png`
- `scratch/qa/premium-opal-calm-value-line-20260626/macos-sites-saved-sites-value-line.png`

Verification passed:
- stale paid/setup wording scan across active Swift source
- focused Opal/Calm Premium, paid path, Settings, Focus, Mac Focus, and saved-sites vocabulary guardrail batch
- `git diff --check`
- `swift test --jobs 1` (23/23)
- temp-copy iOS simulator build
- temp-copy macOS build
- iPhone 17 simulator install, launch, paywall screenshot capture, and onboarding Mac/iPhone screenshot capture
- macOS QA snapshot render for paywall value copy and Mac saved-sites shell

This pass does **not** prove live Mac/iPhone sync or real blocking.

## 2026-06-26 Settings Opal Calm Plain Rows

Status: **source/contract/build/simulator screenshot proof only; real blocking and live sync remain unproved**.

Settings now avoids vague first-viewport row language. The Mac/iPhone setup row says `Devices`, its detail says `Saved sites on Mac and iPhone.`, collapsed actions say `Open`, and Data & Privacy no longer surfaces `Export not copied`; helper copy defaults to `Export data`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal Settings account](https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d)
- [Opal Settings dark account](https://mobbin.com/screens/eb66e14a-164f-403b-8197-0960e9030593)
- [Calm Account Settings](https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b)
- [Calm Manage Account](https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79)

Screenshot evidence:
- `scratch/qa/settings-plain-language-20260626/iphone17-settings-after.png`

Verification passed:
- `swift Tools/Release/VerifySettingsOpalCalmPlainRowsContract.swift`, stale Settings first-viewport copy scan, `git diff --check`, `swift test --jobs 1` (23/23), temp-copy iOS/macOS builds, and iPhone 17 simulator screenshot capture.

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-26 Premium No One Site Setup Copy

Status: **source/contract/build/simulator screenshot proof only; real blocking and live sync remain unproved**.

Premium setup now avoids one-site value copy. The paid setup row says `Add sites for Mac and iPhone.`, sync setup says `Add sites after setup.`, and Activity website setup says `Add sites` / `Saved sites can work on Mac and iPhone.` This keeps the $99/year value sized around a saved-site system rather than a single blocked domain.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal Apps blocked](https://mobbin.com/screens/e31b694f-e53b-4a35-b0e0-0a12cecaa8ac)
- [Opal block setup](https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf)
- [Calm Premium detail](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)
- [Calm History empty](https://mobbin.com/screens/1ee16947-c00a-4a9f-864d-43432ecd2350)

Screenshot evidence:
- `scratch/qa/premium-no-one-site-20260626/iphone17-paywall-after.png`
- `scratch/qa/premium-no-one-site-20260626/iphone17-sync-signin-recovery-after.png`

Verification passed:
- `swift Tools/StoreKit/VerifyPremiumNoOneSiteSetupCopyContract.swift`, focused Activity contracts, stale copy scan, `git diff --check`, `swift test --jobs 1` (23/23), temp-copy iOS/macOS builds, and iPhone 17 simulator screenshot capture.

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-26 Activity Opal Calm Less Copy

Status: **source/contract/build/simulator screenshot proof only; real blocking and live sync remain unproved**.

Activity now removes the duplicate empty-state explanation stack and keeps the true-empty state to `No sessions yet`, `This week`, and one primary action: `Choose site or app`. This follows fresh Opal/Calm references where activity/history screens stay record-like and the main action is obvious.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal Focus Session](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal Focus Score](https://mobbin.com/screens/ba1e3583-96ab-4457-bf6d-66e8fd8ff073)
- [Calm History](https://mobbin.com/screens/419d74b6-6ac7-4f33-a0fe-3841d807b838)
- [Calm annual detail](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)

Screenshot evidence:
- `scratch/qa/activity-opal-calm-less-copy-20260626/iphone17-activity-after.png`

Verification passed:
- Activity Opal/Calm guardrails, stale copy scan, `git diff --check`, `swift test --jobs 1`, temp-copy iOS/macOS build, and iPhone 17 simulator screenshot capture.

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Opal Calm Final Language Cleanup

Status: **source/contract/build/simulator screenshot proof only; real blocking and live sync remain unproved**.

The latest active-source wording pass removes the remaining rejected visible phrases from Focus, Activity, and Settings. Activity now says `Sign in once` and `Activity on Mac and iPhone.` Focus says `Saved sites on Mac and iPhone. Apps stay on this device.` Settings says `Save sites for Mac and iPhone.` Older guardrail scripts now protect `Saved sites on Mac and iPhone.`, `For Mac and iPhone.`, `App Store`, and `Billed by Apple.` instead of stale `Same saved sites`, `Checkout stays`, `Use this list`, or `Unlock Mac and iPhone` copy.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal block list](https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4)
- [Opal block setup](https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf)
- [Opal blocked apps](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal list detail](https://mobbin.com/screens/1c506fb0-0146-49c2-9cf6-fd8466c9d705)
- [Calm annual subscription sheet](https://mobbin.com/screens/10f69108-890c-47b1-8b41-26feee42d44b)
- [Calm annual subscription detail](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)
- [Calm premium detail](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)
- [Calm subscription sheet](https://mobbin.com/screens/a9a819be-799d-43a2-99c0-4c0c1e3c14ac)

Screenshot evidence:
- `scratch/qa/opal-calm-final-language-cleanup-20260625/iphone17-focus-start.png`
- `scratch/qa/opal-calm-final-language-cleanup-20260625/iphone17-activity.png`

Verification passed:
- 15 updated guardrail contracts.
- 11 current Opal/Calm product-voice contracts.
- Rejected-phrase active-source scan.
- `git diff --check`
- `swift test --jobs 1`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`
- iPhone 17 simulator install, launch, and screenshot capture.

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Opal Calm App Store Billing Line

Status: **source/contract/build/simulator screenshot proof only; real blocking and live sync remain unproved**.

The Premium paywall billing line now reads `App Store` and `Billed by Apple.` instead of a longer billing explanation. Purchase progress says `App Store is confirming...`; restore progress says `Checking App Store purchases.` This follows the Opal/Calm direction of keeping paid trust native, short, and secondary to the plan.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal App Store purchase](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810)
- [Opal premium paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal annual plan](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal purchase detail](https://mobbin.com/screens/37016f85-5aa3-42d7-982b-454b97668360)
- [Calm annual subscription sheet](https://mobbin.com/screens/10f69108-890c-47b1-8b41-26feee42d44b)
- [Calm annual subscription detail](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)
- [Calm billing screen](https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27)
- [Calm premium detail](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)

Screenshot evidence:
- `scratch/qa/opal-calm-app-store-billing-20260625/iphone17-paywall-unpaid.png`
- `scratch/qa/opal-calm-app-store-billing-20260625/iphone17-premium-settings.png`
- `scratch/qa/opal-calm-app-store-billing-20260625/iphone17-sync-signin-recovery.png`

Verification target:
- `swift Tools/Release/VerifyNoVagueBothDeviceCopyContract.swift`
- `swift Tools/StoreKit/VerifyOpalCalmPaidPathNoCopyLoopContract.swift`
- `swift Tools/Sync/VerifyOpalCalmNoTinySavedSiteValueCopyContract.swift`
- `swift Tools/StoreKit/VerifyPremiumPaywallOpalCalmAnnualDecisionContract.swift`
- stale paid-copy source scan
- `git diff --check`
- `swift test --jobs 1`
- iOS simulator screenshot recapture and macOS temp-copy build

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Opal Calm Connect Device Language

Status: **source/contract/build/simulator screenshot proof only; real blocking and live sync remain unproved**.

The paid sync setup language now says `Connect this iPhone/Mac`, `Saved sites are ready.`, `Connect to saved sites.`, and `Connect` instead of generic setup wording. The setup sheet also hides the duplicate current-device snapshot row while the recovery card already targets that device. Active Premium setup uses the same device-connect vocabulary after purchase. Actual blocking permission gates remain explicit: `Turn on Safari`, `Turn on Mac`, `Mac not blocking`, and `Fix blockers before starting.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal block list rows](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal apps blocked sheet](https://mobbin.com/screens/e31b694f-e53b-4a35-b0e0-0a12cecaa8ac)
- [Opal app lists](https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f)
- [Opal app selection](https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e)
- [Calm premium sheet](https://mobbin.com/screens/d19dc017-528b-46a7-8a7e-397b36e0f0c1)
- [Calm premium detail](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)
- [Calm setup/premium screen](https://mobbin.com/screens/7154121b-42cf-4f05-bc1e-9f642e9a5b30)
- [Calm setup screen](https://mobbin.com/screens/2dbe81f4-da91-4144-89d2-63fccc9b27c5)

Screenshot evidence:
- `scratch/qa/opal-calm-connect-device-20260625/iphone17-paywall-unpaid.png`
- `scratch/qa/opal-calm-connect-device-20260625/iphone17-premium-settings.png`
- `scratch/qa/opal-calm-connect-device-20260625/iphone17-sync-signin-recovery.png`

Verification passed:
- `swift Tools/Release/VerifyNoVagueBothDeviceCopyContract.swift`
- `swift Tools/StoreKit/VerifyOpalCalmPaidPathNoCopyLoopContract.swift`
- `swift Tools/Sync/VerifyOpalCalmNoTinySavedSiteValueCopyContract.swift`
- `swift Tools/StoreKit/VerifyPremiumPaywallOpalCalmAnnualDecisionContract.swift`
- stale visible-copy source scan
- `git diff --check`
- `swift test --jobs 1`
- iOS temp-copy build, install, launch, and iPhone 17 simulator screenshots
- macOS temp-copy build

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Opal Calm Paid Density Simplified

Status: **source/contract/build/simulator screenshot proof only; real blocking and live sync remain unproved**.

The paid/setup first viewport now removes repeated saved-site wording. The annual plan row reads `For Mac and iPhone.`, the paywall trust line reads `Billed by Apple.`, and Sync Sign-In recovery uses `Finish setup`, `This iPhone`, `Sites`, and `Use saved sites here.`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription plan](https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978)
- [Opal annual subscription](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal subscription detail](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [Calm annual subscription sheet](https://mobbin.com/screens/10f69108-890c-47b1-8b41-26feee42d44b)
- [Calm annual subscription detail](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)
- [Calm subscription sheet](https://mobbin.com/screens/a9a819be-799d-43a2-99c0-4c0c1e3c14ac)

Screenshot evidence:
- `scratch/qa/opal-calm-paid-density-simplified-20260625/iphone17-paywall-unpaid.png`
- `scratch/qa/opal-calm-paid-density-simplified-20260625/iphone17-premium-settings.png`
- `scratch/qa/opal-calm-paid-density-simplified-20260625/iphone17-sync-signin-recovery.png`

Verification target:
- `swift Tools/Release/VerifyNoVagueBothDeviceCopyContract.swift`
- `swift Tools/StoreKit/VerifyOpalCalmPaidPathNoCopyLoopContract.swift`
- `swift Tools/Sync/VerifyOpalCalmNoTinySavedSiteValueCopyContract.swift`
- `swift Tools/StoreKit/VerifyPremiumPaywallOpalCalmAnnualDecisionContract.swift`

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Opal Calm Paid Setup No There Copy

Status: **source/contract/build/simulator screenshot proof only; real blocking and live sync remain unproved**.

The paid setup wording now uses Opal/Calm language only and avoids vague location copy. Sync Sign-In names Mac/iPhone directly; Mac Focus no longer sends users to `there`; paid Settings screenshots show `Add sites` instead of match/sync repair language.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription App Store sheet](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810)
- [Opal subscription detail](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [Calm annual subscription sheet](https://mobbin.com/screens/10f69108-890c-47b1-8b41-26feee42d44b)
- [Calm annual subscription detail](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)

Screenshot evidence:
- `scratch/qa/opal-calm-paid-language-no-there-20260625/iphone17-paywall-unpaid.png`
- `scratch/qa/opal-calm-paid-language-no-there-20260625/iphone17-premium-settings.png`
- `scratch/qa/opal-calm-paid-language-no-there-20260625/iphone17-sync-signin-recovery.png`

Verification passed:
- `swift Tools/Release/VerifyNoVagueBothDeviceCopyContract.swift`
- `swift Tools/StoreKit/VerifyOpalCalmPaidPathNoCopyLoopContract.swift`
- `swift Tools/Sync/VerifyOpalCalmNoTinySavedSiteValueCopyContract.swift`
- iOS simulator build and fresh iPhone 17 simulator screenshots.

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Blocks Overview Category Icon

Status: **source/simulator proof only; real blocking and live sync remain unproved**.

The Blocks overview now treats `Sites` as a category row instead of showing the first saved website favicon in that slot. This should prevent the hub from visually implying that one saved distraction is the whole website-blocking feature. Concrete saved-site rows still use real favicons; the overview row uses `ReFocusTargetMark(kind: .websites, size: 34...)`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal block list rows](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal apps blocked sheet](https://mobbin.com/screens/e31b694f-e53b-4a35-b0e0-0a12cecaa8ac)
- [Opal app lists](https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f)
- [Calm settings rows](https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b)
- [Calm notifications rows](https://mobbin.com/screens/c1a1d6b0-50c1-42d6-be66-64c98eb58565)

Screenshot evidence:
- `scratch/qa/blocks-overview-category-icon-opal-calm-20260625/iphone17-blocks-category-icon.png`

Verification passed:
- Focused Opal/Calm Blocks and Settings guardrails passed.
- `swift Tools/Release/VerifyNoVagueBothDeviceCopyContract.swift`
- `swift Tools/Release/VerifySettingsFriendlyDetailsContract.swift`
- `git diff --check`
- `swift test --jobs 1`
- Installed and launched the current build on iPhone 17 simulator with the `blocks-saved-sites` QA route.
- Captured the Blocks overview screenshot above.
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Opal Calm Setup Surface Language

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Current design wording and design language now use Opal and Calm only. The audited setup rows no longer ask the customer to understand `Website policy`, `Schedule sync`, `Different`, `same sites`, or `Sync fix ran`. The visible setup language now centers `Saved sites`, `Schedules`, `Plan`, `Ready`, `Update`, `Open`, and `Add`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus/blocking setup row](https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8)
- [Opal saved blocker/list row](https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc)
- [Opal blocker setup row](https://mobbin.com/screens/ce07e249-834d-4da3-89b4-ebf79f31a183)
- [Calm subscription/account row](https://mobbin.com/screens/fe887a6f-5806-400d-b560-e874893b8f73)
- [Calm settings/subscription row](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)
- [Calm account/settings row](https://mobbin.com/screens/f7b6055d-a700-4807-b055-7d43e50bd120)

Verification passed:
- `VerifyOpalCalmProductVoiceContract.swift`
- `VerifySettingsFriendlyDetailsContract.swift`
- stale-copy source scan
- `git diff --check`
- `swift test --jobs 1`
- iOS and macOS temp-copy build

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Settings Ready Update Details Copy

Status: **source/contract proof only; real blocking and live sync remain unproved**.

The Settings paid/setup language now uses `Saved sites`, `Ready`, `Update`, `Will update`, and `Details` instead of `Saved sites match`, `Same`, `Different`, `Will match`, and `How it works`. This keeps the visible cross-device setup in Opal/Calm design language while leaving the technical mismatch state inside implementation/support reporting.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription/settings row](https://mobbin.com/screens/fc07a514-1863-49d3-be36-d0aa00548471)
- [Opal saved blocker/list row](https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc)
- [Calm settings/subscription row](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)
- [Calm account/settings row](https://mobbin.com/screens/f75163d0-1025-4cf4-ab70-92a6bcf9f399)

Verification passed:
- `VerifyOpalCalmProductVoiceContract.swift`
- `VerifyPremiumPersistentSetupGuideContract.swift`
- `VerifySettingsFriendlyDetailsContract.swift`
- `VerifyOpalCalmNoTinySavedSiteValueCopyContract.swift`
- `git diff --check`
- `swift test --jobs 1`
- `Tools/Release/build-xcode-from-temp-copy.sh --all` for iOS simulator and macOS

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Opal Calm Product Voice Cleanup

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

The product voice now keeps `Block List` only where it means the selected apps/sites object, matching the inspected Opal active-session reference. Diagnostics now says `Check blocking` instead of `Run test focus`, and support utilities use `Copy summary` instead of `Copy Summary`. The paid onboarding fallback now says `Continue on iPhone` / `Continue on Mac`, and adjacent setup/support actions use `Add websites`, `Skip apps`, `Start Focus`, `Share access report`, and `Share summary`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal active session Block List](https://mobbin.com/screens/ff6f576c-2e5d-4fbd-ad98-599b618879ce)
- [Opal Blocks row language](https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc)
- [Calm Settings rows](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)
- [Calm subscription modal](https://mobbin.com/screens/fe887a6f-5806-400d-b560-e874893b8f73)

Verification passed:
- `VerifyOpalCalmProductVoiceContract.swift`
- focused Opal/Calm contracts
- stale-copy source scans
- `git diff --check`
- `swift test --jobs 1`
- iOS temp-copy build
- macOS temp-copy build

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Opal Calm Only Final Language Pass

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

The audited Swift surfaces now use Opal/Calm-style product wording: `Sites`, `Saved sites`, `Mac and iPhone`, `Update Mac and iPhone`, `Check`, and `Try again`. The confusing labels `Make devices match`, `Update Devices`, `Check Saved Account`, `Use Saved Account`, `Website blocker`, and `Website sync status` are removed from active audited copy. The connected-device conflict preview now uses `Current` and `Update`, and the shared-list mark is quieter and monochrome.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus start](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal focus list](https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd)
- [Calm settings list](https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b)
- [Calm annual paywall](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)

Verification passed:
- 11 focused Opal/Calm copy/icon contracts
- stale active-source copy scans
- `git diff --check`
- `swift test --jobs 1` (23 tests)
- iOS temp-copy build
- macOS temp-copy build

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Opal Calm No Tiny Saved Site Value Copy

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Connected-device mismatch now avoids `1 saved site` as paid value copy. The mismatch state uses `Save sites`, `Save again.`, `Saved here`, `Will update`, `Current`, and `Check`. Onboarding readiness no longer says the other device has the same count. Sync recovery now says `Add sites for Mac and iPhone.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal settings/subscription row](https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8)
- [Opal settings/list row](https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc)
- [Calm settings/subscription row](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)
- [Calm account/settings row](https://mobbin.com/screens/f75163d0-1025-4cf4-ab70-92a6bcf9f399)

Verification passed:
- `VerifyOpalCalmNoTinySavedSiteValueCopyContract.swift`
- source scan for old one-site and list-choice wording
- `git diff --check`
- `swift test --jobs 1`
- iOS temp-copy build
- macOS temp-copy build

No new screenshot was captured for this conditional mismatch/readiness pass. This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Focus Start Opal Calm Saved Sites Language

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Focus start copy now uses `Saved sites and apps.`, `Add sites for Focus.`, `Same saved sites on Mac and iPhone.`, and `See plan`. Mac Focus now uses `Same saved sites on iPhone.` and `Mac and iPhone` instead of blocker-engine phrases. The old `distracting sites`, `Block distracting`, `Blocking sites on Mac and iPhone`, and `See Premium` strings are removed from app Swift sources.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal selected blockers](https://mobbin.com/screens/20d447c5-a8df-493b-b472-de1f0466c7f1)
- [Calm session start](https://mobbin.com/screens/4f5043f0-55ac-4f4b-8bbe-8806351d5120)
- [Calm session detail](https://mobbin.com/screens/3ce61cf7-f62e-4433-b115-30ecef236f02)

Verification passed:
- `VerifyFocusStartOpalCalmSavedSitesLanguageContract.swift`
- source scan for old Focus/start premium wording
- `git diff --check`
- `swift test --jobs 1`
- iOS temp-copy build
- macOS temp-copy build

No new screenshot was captured for this conditional copy pass. This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Premium Onboarding Opal Calm Annual Value

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Premium and onboarding copy now use one paid promise: `Saved sites on Mac and iPhone`, `Same saved sites on Mac and iPhone.`, `See yearly plan`, and `Update to use the same saved sites on Mac and iPhone.` The old `Unlock Mac and iPhone`, `Block the sites you keep opening`, `Save once. Focus on either device.`, and `Mac and iPhone will use these sites.` language is removed from app Swift sources.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription paywall](https://mobbin.com/screens/41c2f3cf-66f9-4daa-b185-6f78e61c9974)
- [Opal yearly/paywall option](https://mobbin.com/screens/04e70a53-b1e1-4882-9f06-69d160ca49b8)
- [Calm annual plan](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)
- [Calm settings/subscription row](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)

Verification passed:
- `VerifyPremiumOnboardingOpalCalmAnnualValueContract.swift`
- source scan for old premium/onboarding device wording
- `git diff --check`
- `swift test --jobs 1`
- iOS temp-copy build
- macOS temp-copy build

No new screenshot was captured for this conditional copy pass. This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Opal Calm No Instruction Chains

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

The app source no longer keeps the remaining visible instruction-chain phrases from onboarding, Activity, paywall, Focus start, Mac Focus, and sync error states. The updated copy uses `Same on Mac and iPhone`, `Mac or iPhone appears in Activity.`, `Same saved sites on Mac and iPhone.`, `Choose a site or app.`, `Start Focus. Test one app or website.`, and `Sync could not finish. Refresh your account. Try again.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal saved blocker list](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [Opal selected blockers](https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d)
- [Calm settings/subscription row](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)
- [Calm settings list](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)

Verification passed:
- `VerifyOpalCalmNoInstructionChainsContract.swift`
- source scan for old instruction-chain UI phrases
- `git diff --check`
- `swift test --jobs 1`
- iOS temp-copy build
- macOS temp-copy build

No new screenshot was captured because this pass removes broad copy debt across conditional states and existing screens. This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Website Device Action Copy Opal Calm

Status: **source/contract/build proof only; real blocking and live sync remain unproved**.

Website cross-device copy no longer tells users to `load the same sites`. iOS and macOS now use plain actions: `Open ReFocus on Mac.`, `Open ReFocus on iPhone.`, and `Open ReFocus on the other device.` Mismatch copy now says `Pick which saved sites to keep.` Restore copy now says `Restore this version. Keep it after the sites look right.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal saved blocker list](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [Opal block list selection](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Opal selected blockers](https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d)
- [Calm settings/subscription row](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)
- [Calm settings list](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)
- [Calm account row](https://mobbin.com/screens/b32f6927-6566-43dd-b278-22aabc925efe)

Verification passed:
- `VerifyWebsiteDeviceOpalCalmActionCopyContract.swift`
- `VerifyWebsiteSavedSitesOpalCalmVocabularyContract.swift`
- stale-copy scan for old website/device instruction chains
- `git diff --check`
- `swift test --jobs 1`
- iOS temp-copy build
- macOS temp-copy build

No new screenshot was captured because this pass changes conditional paired-device and mismatch states. This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Settings Opal Calm Plain Account Rows

Status: **source/contract/simulator-design proof only; real blocking and live sync remain unproved**.

Settings no longer tells users to perform a setup chain in the first row. The signed-out account row now says `Sign in once. Same saved sites on both.` Unpaid and setup states say `Same saved sites on Mac and iPhone.`, `Add this device.`, and `Add sites for Mac and iPhone.` The old `Sign in here, then open ReFocus on Mac/iPhone.` and `Add once. They appear on Mac and iPhone.` language is gone from `SettingsView`, and the sign-in sheet no longer uses `Sign in here`, `then`, `Add sites once`, or `load the same sites` chains.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal settings rows](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Opal account/settings row](https://mobbin.com/screens/1b48cc21-f8a1-4442-86e2-763ff355bc18)
- [Calm settings list row](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm settings/subscription row](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)

Evidence:
- Before Settings: `scratch/qa/settings-opal-calm-plain-account-20260625/iphone17-settings-before.png`
- After Settings: `scratch/qa/settings-opal-calm-plain-account-20260625/iphone17-settings-after.png`

Verification passed:
- `VerifySettingsOpalCalmPlainAccountRowsContract.swift`
- `VerifyOpalCalmSavedSitesSyncLanguageContract.swift`
- stale-copy scan
- iOS simulator build and screenshot capture
- `git diff --check`
- `swift test --jobs 1`
- macOS temp-copy build

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Blocks Opal Calm Plain Rows

Status: **source/contract/simulator-design proof only; real blocking and live sync remain unproved**.

Blocks now reads as a simple saved block list instead of an account/setup explainer. It keeps one `Blocks` title, uses `Saved for Focus.`, removes the count-chip row, and avoids framing the paid value as `1 site`. The Websites row says `Saved sites stay here.`, `Saved sites on Mac and iPhone.`, `Saved`, or `Synced`; the sync card owns setup with `Mac and iPhone` and `Sign in once. Same saved sites on both.` The iPhone apps row says `Choose apps for Focus.` and `Saved on this iPhone.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal block-list row](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [Opal selected blockers](https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d)
- [Calm settings/subscription row](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)
- [Calm settings list row](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)

Evidence:
- Before Blocks: `scratch/qa/blocks-opal-calm-audit-20260625/iphone17-blocks-before.png`
- After Blocks: `scratch/qa/blocks-opal-calm-audit-20260625/iphone17-blocks-after.png`

Verification passed:
- `VerifyBlocksOpalCalmPlainRowsContract.swift`
- adjacent Opal/Calm saved-site guards
- stale-copy scan
- iOS simulator build and screenshot capture
- `git diff --check`
- `swift test --jobs 1`
- macOS temp-copy build

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Activity Opal Calm Record Vocabulary

Status: **source/contract/simulator-design proof only; real blocking and live sync remain unproved**.

Activity now reads like a calm session record instead of a technical progress placeholder. It opens with `Focus record` and `Sessions appear here.` The saved-target empty state says `Today`, `no sessions yet`, `Saved sites ready`, and `Start Focus to create your record.` The ready row names the object as `Saved sites`, `iPhone apps`, `Mac apps`, or `Saved sites and apps`, and the no-target state says `Choose a site or app` instead of `Choose one blocker`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal progress/activity reference](https://mobbin.com/screens/ff6f576c-2e5d-4fbd-ad98-599b618879ce)
- [Opal progress/activity alternate](https://mobbin.com/screens/fb6290a7-5528-49d6-a643-e3d2ee3dc154)
- [Calm profile/stat reference](https://mobbin.com/screens/35f22939-d4c7-43b7-a69f-ae12108ca590)
- [Calm profile/stat alternate](https://mobbin.com/screens/efbc1e20-0fdd-4b59-ab04-423a9e0982a3)

Evidence:
- Before Activity: `scratch/qa/full-loop-opal-calm-current-20260625-0920/iphone17-activity-saved-sites.png`
- After Activity: `scratch/qa/activity-opal-calm-value-20260625/iphone17-activity-after.png`
- References: `scratch/qa/activity-opal-calm-value-20260625/mobbin_refs/opal-progress-1.jpg`, `scratch/qa/activity-opal-calm-value-20260625/mobbin_refs/opal-progress-2.jpg`, `scratch/qa/activity-opal-calm-value-20260625/mobbin_refs/calm-profile-stats-1.jpg`, and `scratch/qa/activity-opal-calm-value-20260625/mobbin_refs/calm-profile-stats-2.jpg`

Verification passed:
- `VerifyActivityOpalCalmRecordVocabularyContract.swift`
- adjacent Activity source contracts
- stale-copy scan
- iOS simulator build and screenshot capture
- `git diff --check`
- `swift test --jobs 1`
- macOS temp-copy build

This pass does **not** prove StoreKit purchase, physical Safari Content Blocker enforcement, physical Screen Time shields, signed macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-25 Website And Blocks Saved Sites Opal Calm Vocabulary

Status: **source/contract/simulator-design proof only; real blocking and live sync remain unproved**.

The Websites first scan no longer calls the list `Distracting sites`. iOS and macOS now lead with `Saved sites`; saved-site details use `Start Focus when ready.`, `Start when you're ready.`, and `Add sites first.` The Blocks configured state now says `Saved sites and apps for Focus.`, and the website lane says `Saved sites stay here. Upgrade for Mac/iPhone.` instead of `Unlock Mac and iPhone.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal saved blocker list](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [Opal block list selection](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Opal focus setup list](https://mobbin.com/screens/1d0d89ab-2742-4247-a8ec-f6c04cb20d8d)
- [Calm settings/subscription row](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)
- [Calm settings account row](https://mobbin.com/screens/b32f6927-6566-43dd-b278-22aabc925efe)
- [Calm settings list](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)

Evidence:
- Before Websites: `scratch/qa/top-loop-opal-calm-current-20260625-0900/iphone17-websites.png`
- Before Blocks: `scratch/qa/top-loop-opal-calm-current-20260625-0900/iphone17-blocks-saved-sites.png`
- After Websites: `scratch/qa/websites-saved-sites-opal-calm-vocabulary-20260625/iphone17-websites-after.png`
- After Blocks: `scratch/qa/websites-saved-sites-opal-calm-vocabulary-20260625/iphone17-blocks-after.png`

Verification passed:
- `VerifyWebsiteSavedSitesOpalCalmVocabularyContract.swift`
- stale-copy scan for the old Website/Blocks vocabulary
- iOS simulator build and screenshot capture
- `git diff --check`
- `swift test --jobs 1`
- macOS temp-copy build

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Website Empty Premium Row Opal Calm

Status: **source/contract/simulator-design proof only; real purchase, blocking, and live sync remain unproved**.

The empty Websites subtitle now says `Add sites to block.` The paid row no longer repeats a decorative shared-list object. It now shows one quiet device-pair icon with `Mac and iPhone`, `$99/year. One list for both.`, and `See plan` on iOS and macOS.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal block list](https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f)
- [Opal blocker setup](https://mobbin.com/screens/ce07e249-834d-4da3-89b4-ebf79f31a183)
- [Calm settings/subscription row](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)
- [Calm settings list](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)

Evidence:
- After: `scratch/qa/websites-empty-premium-row-opal-calm-20260625/iphone17-websites-empty-premium-row-after.png`
- References: `scratch/qa/websites-empty-premium-row-opal-calm-20260625/mobbin_refs/opal-block-list-1.jpg`, `opal-block-list-2.jpg`, `calm-settings-row-1.jpg`, and `calm-settings-row-2.jpg`

Verification target:
- `VerifyWebsiteUpgradePromiseCopyContract.swift`
- iOS simulator build and screenshot capture
- macOS temp-copy build

This pass does **not** prove StoreKit purchase, physical Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-25 Protection Opal Calm Quiet Setup

Status: **source/contract/simulator-design proof only; real blocking and live sync remain unproved**.

Protection diagnostics no longer asks website-only users to turn on Screen Time. The sheet now says `Protection`, `Turn on`, and `Test once`; missing setup rows use neutral app styling instead of amber warning styling; the website-only iOS state says `Turn on Safari to block saved websites.` The saved-site mismatch row now says `Make sites match` with a compact `Match` action instead of transfer-style wording. Visible copy/report status labels now say `Copy steps` and `Copy report`, and the help footer says `Share a blocking summary.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal settings VPN off](https://mobbin.com/screens/7918f2a4-7cce-4b05-8fd5-398c5bdd851f)
- [Opal settings VPN on](https://mobbin.com/screens/f3559037-9b2f-450a-994b-9dc14b99f944)
- [Opal saved blocking setup](https://mobbin.com/screens/491d3329-d6ac-4b62-852e-cf7b5f292e0c)
- [Opal setup action row](https://mobbin.com/screens/1836b79c-caf9-4d93-8303-52960f2e9f28)
- [Calm settings list](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm notifications list](https://mobbin.com/screens/eadd6a45-8b89-492b-a584-be44f2cdcfb3)

Evidence:
- Before: `scratch/qa/top-loop-opal-calm-audit-20260625-0725/iphone17-protection-diagnostics.png`
- After: `scratch/qa/protection-match-language-20260625/iphone17-protection-diagnostics-after.png`
- References: `scratch/qa/opal-calm-protection-setup-20260625/mobbin_refs/opal-settings-status-1.jpg`, `opal-settings-status-2.jpg`, `calm-settings-list-1.jpg`, `calm-settings-list-2.jpg`, plus `scratch/qa/protection-match-language-20260625/mobbin_refs/opal-setup-action-1.jpg`, `opal-setup-action-2.jpg`, `calm-settings-subscription.jpg`, and `calm-settings-row.jpg`

Verification target:
- Protection diagnostics friendly-entry and runtime checklist source contracts
- iOS simulator build and screenshot capture

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Apps Opal Calm Quiet Block List

Status: **source/contract/simulator-design proof only; real Screen Time blocking and live sync remain unproved**.

Apps no longer reads like a permission explainer. The first viewport now says `iPhone apps`, `Blocked during Focus.`, and one `Choose` action. The selected state keeps the plain remove model: selected count in the card, `Selected apps`, `Clear`, and compact per-row remove icons.

Selected-row rule: selected Screen Time rows keep a token icon, target title, compact remove icon.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal no-apps state](https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf)
- [Calm settings/list row](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)
- [Calm downloads list](https://mobbin.com/screens/ef11dd5e-45c2-450f-9ec6-ec87aaf66057)

Evidence:
- Apps after: `scratch/qa/opal-calm-apps-simplification-20260625/iphone17-apps-after.png`
- References: `scratch/qa/opal-calm-apps-simplification-20260625/mobbin_refs/opal-app-blockers-1.jpg`, `opal-app-blockers-2.jpg`, `calm-settings-list-1.jpg`, and `calm-settings-list-2.jpg`

Verification passed:
- Apps setup, deselect, and `VerifyAppIconFirstSelectionSurfaceContract.swift` source contracts
- Blocks overview Apps row contracts
- iOS simulator build and screenshot capture

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Blocks Activity Opal Calm Object Icons

Status: **source/contract/simulator-design proof only; real blocking and live sync remain unproved**.

Blocks and Activity no longer use cramped repeated favicon stacks in summary rows. The current screenshots show one real saved-site favicon with the count in text, and Blocks no longer sends a signed-out user into an `Open Mac` / `Open Mac.` loop.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal blocker rows](https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8)
- [Opal blocker setup/list](https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc)
- [Calm settings/list row](https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33)
- [Calm account/list row](https://mobbin.com/screens/ef11dd5e-45c2-450f-9ec6-ec87aaf66057)

Evidence:
- Blocks before: `scratch/qa/opal-calm-object-icon-count-20260625/iphone17-blocks-before.png`
- Blocks after: `scratch/qa/opal-calm-object-icon-count-20260625/iphone17-blocks-after.png`
- Activity before: `scratch/qa/opal-calm-object-icon-count-20260625/iphone17-activity-before.png`
- Activity after: `scratch/qa/opal-calm-object-icon-count-20260625/iphone17-activity-after.png`
- References: `scratch/qa/opal-calm-object-icon-count-20260625/mobbin_refs/opal-selected-blockers-1.jpg`, `opal-selected-blockers-2.jpg`, `calm-list-row-1.jpg`, and `calm-list-row-2.jpg`

Verification passed:
- Focused Blocks/Activity object-icon and copy contracts
- Blocks stale-copy scan for the old `Open Mac` loop
- iOS simulator build and screenshot capture

This pass does **not** prove live Mac/iPhone sync, physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, or StoreKit purchase.

## 2026-06-25 Premium Paywall Opal Calm Annual Decision

Status: **source/contract/simulator-design proof only; real purchase, blocking, and live sync remain unproved**.

The unpaid Premium paywall no longer puts setup instructions in the purchase card. It now says `Saved sites on Mac and iPhone`, explains `Add sites once. They appear on both devices.`, sells the annual plan as `For website blocking.`, and keeps the device boundary to `Apps stay on each device.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal paywall benefits](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9)
- [Calm annual subscription](https://mobbin.com/screens/69d20ec2-2ea7-4f96-a582-ed94adccac99)
- [Calm annual plan](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)

Evidence:
- Before screenshot: `scratch/qa/paywall-opal-calm-subscription-20260625/iphone17-paywall-before.png`
- After screenshot: `scratch/qa/paywall-opal-calm-subscription-20260625/iphone17-paywall-after.png`
- References: `scratch/qa/paywall-opal-calm-subscription-20260625/opal-paywall-1.jpg`, `opal-paywall-2.jpg`, `calm-paywall-1.jpg`, and `calm-paywall-2.jpg`

Verification passed:
- `swift Tools/StoreKit/VerifyPremiumPaywallOpalCalmAnnualDecisionContract.swift`
- Paywall stale-copy scan
- `git diff --check`
- `swift test --jobs 1`
- iOS simulator build and screenshot capture
- macOS temp-copy build
- macOS temp-copy build

This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, live Mac/iPhone sync, physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or Mac app termination.

## 2026-06-25 Connected Devices Opal Calm Same Sites

Status: **source/contract/simulator-design proof only; real blocking and live sync remain unproved**.

Connected Devices no longer frames the Mac/iPhone repair state as a transfer task. It now says `Same saved sites`, explains `Mac and iPhone will use these sites.`, shows `Saved` for saved sites, and uses `Update Mac` / `Update iPhone` as the primary action. The saved-sites row uses real favicons for `instagram.com`, `reddit.com`, and `youtube.com` in the QA route instead of a single lonely site icon.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription settings](https://mobbin.com/screens/f4c14b70-c644-42ff-ace3-fb74ccd9a874)
- [Opal settings rows](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Calm subscription/settings](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)
- [Calm settings copy](https://mobbin.com/screens/b32f6927-6566-43dd-b278-22aabc925efe)

Evidence:
- Before screenshot: `scratch/qa/connected-devices-opal-calm-plain-match-20260625/iphone17-connected-devices-before.png`
- After screenshot: `scratch/qa/connected-devices-opal-calm-plain-match-20260625/iphone17-connected-devices-after.png`
- References: `scratch/qa/cross-device-opal-calm-20260625/mobbin_refs/opal-settings-1.jpg`, `opal-settings-2.jpg`, `calm-settings-1.jpg`, and `calm-settings-2.jpg`

Verification passed:
- Connected-device same-sites contracts
- Adjacent connected-device first-row, conflict, and friendly refresh contracts
- Connected-device stale-copy scan
- Current-section Opal/Calm-only ledger scan
- `git diff --check`
- `swift test --jobs 1`
- iOS simulator build and screenshot capture
- macOS temp-copy build

This pass does **not** prove live Mac/iPhone sync, physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, or StoreKit purchase.

## 2026-06-25 Focus First Run Opal Calm Session Copy

Status: **source/contract/simulator-design proof only; real blocking and live sync remain unproved**.

The iPhone simulator Focus saved-sites state no longer says `Start on iPhone to block`. It now says `Saved sites are ready` with one `Start Focus` action. Real iPhone setup still says `Turn on Safari`, so this does not claim saved sites can block before the local Safari blocker is enabled.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus session setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal ready start](https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd)
- [Calm session check-in](https://mobbin.com/screens/3ce61cf7-f62e-4433-b115-30ecef236f02)
- [Calm session player](https://mobbin.com/screens/ed381ff0-896b-40b6-9c3c-6935afefd8bf)

Evidence:
- Before screenshot: `scratch/qa/focus-opal-calm-first-run-20260625/iphone17-focus-before.png`
- After screenshot: `scratch/qa/focus-opal-calm-first-run-20260625/iphone17-focus-after.png`
- References: `scratch/qa/focus-opal-calm-first-run-20260625/mobbin_refs/opal-focus-session-start.jpg`, `opal-ready-start.jpg`, `calm-session-start.jpg`, and `calm-session-player.jpg`

Verification passed:
- Focus saved-site/start copy contracts
- Current focused stale-copy scan
- `git diff --check`
- `swift test --jobs 1`
- iOS simulator build and screenshot capture
- macOS temp-copy build

This pass does **not** prove live Mac/iPhone sync, physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, or StoreKit purchase.

## 2026-06-25 Website One Site First Scan Opal Calm

Status: **source/contract/simulator-design proof only; real blocking and live sync remain unproved**.

Websites no longer leads a one-site saved state with a `1 site` header badge. The normal first scan now says `Start Focus to block saved sites.`, the action row says `Ready for Focus` with a short `Start` button, and the saved-list subtitle is hidden when it would only repeat the ready state. macOS follows the same count-badge rule.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal selected distractions](https://mobbin.com/screens/1c506fb0-0146-49c2-9cf6-fd8466c9d705)
- [Opal category counts](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Calm home/session list](https://mobbin.com/screens/fd29ca49-45e8-4339-b27b-4d427e76a6eb)
- [Calm alternate session list](https://mobbin.com/screens/f2dbc8b8-cd62-4853-b6bc-b2c34e1ae7ae)

Evidence:
- Before screenshot: `scratch/qa/websites-opal-calm-simplicity-20260625/iphone17-websites-before.png`
- After screenshot: `scratch/qa/websites-opal-calm-simplicity-20260625/iphone17-websites-after.png`
- References: `scratch/qa/websites-opal-calm-simplicity-20260625/mobbin_refs/opal-selected-distractions.jpg`, `opal-category-counts.jpg`, `calm-home-session-list.jpg`, and `calm-session-list-alt.jpg`

Verification passed:
- Focused Websites contracts, blocking row contracts, device-specific action contract, and macOS runtime preflight contract
- Current focused stale-copy scan
- `git diff --check`
- `swift test --jobs 1`
- iOS simulator build and screenshot capture
- macOS temp-copy build

This pass does **not** prove live Mac/iPhone sync, physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, or StoreKit purchase.

## 2026-06-25 Premium Paywall Opal Calm Hero Simplification

Status: **source/contract/simulator-design proof only; live purchase, sync, and real blocking remain unproved**.

The unpaid Premium paywall no longer shows a large abstract shared-list hero before the plan. The first viewport now starts with the paid outcome and annual decision, while active Premium can still show one compact readiness mark. Fake starter favicons remain blocked; real saved-site favicons stay limited to actual setup rows.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription detail](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810)
- [Opal trial explainer](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Calm subscription](https://mobbin.com/screens/d29cda7f-2539-42e7-b7da-a35636e42e19)
- [Calm Premium benefits](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)

Evidence:
- Screenshot: `scratch/qa/premium-paywall-opal-calm-hero-simplification-20260625/iphone17-paywall-hero-simplified.png`
- References: `scratch/qa/premium-paywall-opal-calm-hero-simplification-20260625/mobbin_refs/opal-subscription-detail.jpg`, `opal-trial-explainer.jpg`, `calm-subscription.jpg`, and `calm-premium-benefits.jpg`

Verification passed:
- Focused Premium/paywall iconography contracts
- iOS simulator build and screenshot capture
- Broader paywall copy/fallback contracts and stale paid-copy scans
- macOS temp-copy build

This pass does **not** prove StoreKit sandbox purchase, Apple Sign In, live Mac/iPhone sync, physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or Mac app termination.

## 2026-06-25 Sync Sign-In Opal Calm No Count Paid Path

Status: **source/contract/simulator-design proof only; live purchase, sync, and real blocking remain unproved**.

Sync Sign-In and paid setup copy no longer sell a one-site count or saved-site storage. The path now uses the direct paid outcome: `$99/year. Block distracting sites on Mac and iPhone.` Ready state copy says `Websites are ready` / `Websites are ready on Mac and iPhone.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal subscription detail](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [Opal trial explainer](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Calm annual subscription](https://mobbin.com/screens/69d20ec2-2ea7-4f96-a582-ed94adccac99)
- [Calm Premium benefits](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)

Evidence:
- References: `scratch/qa/opal-calm-sync-signin-no-count-20260625/mobbin_refs/opal-subscription-detail.jpg`, `opal-trial-explainer.jpg`, `calm-annual-subscription.jpg`, and `calm-premium-benefits.jpg`
- Paid sign-in screenshot: `scratch/qa/opal-calm-sync-signin-no-count-20260625/iphone17-sync-signin-no-count.png`
- Unpaid annual plan screenshot: `scratch/qa/opal-calm-sync-signin-no-count-20260625/iphone17-sync-signin-unpaid-no-count.png`

Verification passed:
- Focused copy contracts and release vocabulary guard
- `git diff --check`
- `swift test --jobs 1`
- iOS simulator build and screenshot capture
- macOS temp-copy build

This pass does **not** prove StoreKit sandbox purchase, Apple Sign In, live Mac/iPhone sync, physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or Mac app termination.

## 2026-06-25 Focus Start Opal Calm Saved Websites

Status: **source/contract/simulator-design proof only; real blocking and live sync remain unproved**.

The active Focus start screen no longer says `Sites are saved, not blocking here.` The user-facing state is now calmer and simpler: `Focus session.`, `Timer running`, and `Websites saved.` The protection summary also says `Websites saved` instead of showing a one-site count or a false `On` state in simulator preview. On a real iPhone, the same row can still route to Safari setup when site blocking is missing.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal Focus Session start sheet](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal Focus Session setup/options](https://mobbin.com/screens/8b78333e-ce77-41dc-8c42-24d31d9ae993)
- [Calm session player](https://mobbin.com/screens/feb92e75-a5ba-4cc8-ba68-5e976576ba5e)

Evidence:
- Final screenshot: `scratch/qa/opal-calm-focus-start-audit-20260625/iphone17-focus-active-websites-saved-v2.png`
- Compact final screenshot: `scratch/qa/opal-calm-focus-start-audit-20260625/iphone17-focus-active-websites-saved-v2-small.png`
- References: `scratch/qa/opal-calm-focus-start-audit-20260625/mobbin_refs/opal-focus-session-start.jpg`, `opal-focus-session-setup.jpg`, and `calm-session-player.jpg`

Verification passed:
- Focus start copy and visual contracts
- Active block-list preview contract
- Saved-site truth copy contracts
- `git diff --check`
- `swift test --jobs 1`
- iOS simulator temp-copy build and iPhone 17 screenshot capture
- macOS temp-copy build

This pass does **not** prove live Mac/iPhone sync, physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, or StoreKit purchase.

## 2026-06-25 Protection Diagnostics Opal Calm Setup Language

Status: **source/contract/simulator-design proof only; real blocking and live sync remain unproved**.

The setup sheet no longer opens with `Blocking Setup`, a `5/8` readiness fraction, `5 actions`, or competing saved-site repair rows. It now uses `Finish Setup`, one plain setup sentence, one saved-sites repair row, then direct permission actions like `Allow Screen Time` and `Turn on Safari`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal Screen Time permission](https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc)
- [Opal privacy/permission setup](https://mobbin.com/screens/7d462c63-7051-4f8c-98b0-8035ded1aefb)
- [Calm Premium benefits/paywall](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)

Evidence:
- Before: `scratch/qa/opal-calm-setup-language-audit-20260625/iphone17-protection-diagnostics-small.png`
- After: `scratch/qa/opal-calm-setup-language-audit-20260625/iphone17-protection-diagnostics-after.png`
- Compact after: `scratch/qa/opal-calm-setup-language-audit-20260625/iphone17-protection-diagnostics-after-small.png`
- References: `scratch/qa/opal-calm-setup-language-audit-20260625/mobbin_refs/opal-setup-permission-1.jpg`, `opal-setup-permission-3.jpg`, and `calm-paywall-simple-1.jpg`

Verification passed:
- `swift Tools/Release/VerifyProtectionDiagnosticsFriendlyEntryContract.swift`
- `swift Tools/Sync/VerifySettingsPolicySyncStatusContract.swift`
- iOS simulator build and iPhone 17 simulator screenshot capture
- `swift test --jobs 1`
- macOS temp-copy build

This pass does **not** prove live Mac/iPhone sync, physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, or StoreKit purchase.

## 2026-06-25 Connected Devices Opal Calm Update Device

Status: **source/contract/simulator-design proof only; live sync and real blocking remain unproved**.

Connected Devices no longer asks the user to understand a saved-site sync error as `Update saved sites` or `Mac has older saved sites.` The first viewport now names the actual action: `Update Mac`. The supporting line says `Mac will use the same sites as this iPhone.`, and the rows show `Ready`, `Latest`, and `Needs update`.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus setup sheet](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal selected categories/counts](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Calm premium confirmation/paywall](https://mobbin.com/screens/3b5a5bb5-94e1-4063-b51b-4547b4582288)

Evidence:
- `scratch/qa/opal-calm-sync-language-audit-20260625/iphone17-connected-devices-after.png`
- `scratch/qa/opal-calm-sync-language-audit-20260625/iphone17-connected-devices-after-small.png`
- `scratch/qa/opal-calm-sync-language-audit-20260625/mobbin_refs/opal-focus-setup.jpg`
- `scratch/qa/opal-calm-sync-language-audit-20260625/mobbin_refs/opal-setup-2.jpg`
- `scratch/qa/opal-calm-sync-language-audit-20260625/mobbin_refs/calm-paywall-1.jpg`

Verification target:
- `swift Tools/Sync/VerifyConnectedDeviceOpalCalmUpdateDeviceCopyContract.swift`
- Connected-device copy contracts and iOS simulator build

This pass does **not** prove live Mac/iPhone sync, physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, or StoreKit purchase.

## 2026-06-25 Focus Active Blocking Truth

Status: **source/contract/simulator-design proof only; real blocking remains unproved**.

The active Focus hero no longer claims `Distractions are blocked` when saved websites are not blocking on the current device. Saved-sites-only active sessions now read as `Timer running` until Safari blocking or the macOS Network Filter can actually enforce sites. Mixed app/site sessions narrow the claim to app blocking while site setup is incomplete.

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Calm annual plan card](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)

Evidence:
- `scratch/qa/opal-calm-setup-language-audit-20260625/iphone17-focus-start-session.png`
- `scratch/qa/opal-calm-setup-language-audit-20260625/iphone17-focus-start-session-after.png`
- `scratch/qa/opal-calm-setup-language-audit-20260625/iphone17-websites.png`
- `scratch/qa/opal-calm-setup-language-audit-20260625/iphone17-connected-devices.png`
- `scratch/qa/opal-calm-setup-language-audit-20260625/iphone17-premium-settings.png`
- `scratch/qa/opal-calm-setup-language-audit-20260625/iphone17-protection-diagnostics.png`

Verification passed:
- `swift Tools/Release/VerifyFocusActiveBlockingTruthContract.swift`
- `swift test --jobs 1`
- iOS simulator build and macOS build for the changed Focus code

This pass does **not** prove physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-25 Premium Paywall No Count Anchoring

Status: **source/contract/simulator-design proof only; StoreKit purchase, live sync, and blocking remain unproved**.

The annual paywall no longer frames `$99/year` around the buyer's current site count. The visible buyer promise is now `Block distracting sites on Mac and iPhone`, with the annual row saying `Every distracting site you add.` The app-choice boundary is still present as `Choose apps separately`, but it is no longer tied to `1 saved site`. The post-CTA helper says `After` / `Sign in on Mac and iPhone.` rather than `Then` / `Sign in once.`

Fresh references inspected for this pass are limited to Opal and Calm:
- [Opal trial explainer](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal subscription paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Calm Premium benefits](https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a)
- [Calm annual plan card](https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c)

Evidence:
- `scratch/qa/premium-paywall-value-audit-20260625/iphone17-paywall-before.png`
- `scratch/qa/premium-paywall-value-audit-20260625/iphone17-paywall-after.png`
- `scratch/qa/premium-paywall-value-audit-20260625/mobbin-opal-1.jpg`
- `scratch/qa/premium-paywall-value-audit-20260625/mobbin-opal-2.jpg`
- `scratch/qa/premium-paywall-value-audit-20260625/mobbin-calm-1.jpg`
- `scratch/qa/premium-paywall-value-audit-20260625/mobbin-calm-2.jpg`

Verification target:
- `swift Tools/StoreKit/VerifyPremiumPaywallNoCountAnchoringContract.swift`

This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-24 Connected Device Update Sites Copy

Status: **source/contract/simulator-design proof only; physical live sync and blocking remain unproved**.

Connected Devices and Premium setup no longer present saved-site sync errors as repeated `Retry` warnings. The visible model is now `Update saved sites`, `Mac has older saved sites`, and `Update`, with a refresh icon instead of a warning-triangle primary button.

Fresh references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp device status](https://mobbin.com/screens/2b63d664-eed1-46b4-a87f-1dd662dcc492)
- [Opal settings/block setup](https://mobbin.com/screens/15dc1f6e-1475-401f-abcc-05a2e2ef6a25)

Evidence:
- `scratch/mobbin/sync-error-simplification-20260624/whatsapp-linked-devices.jpg`
- `scratch/mobbin/sync-error-simplification-20260624/whatsapp-device-list.jpg`
- `scratch/mobbin/sync-error-simplification-20260624/opal-settings-setup.jpg`
- `scratch/qa/connected-device-update-sites-copy-20260624/iphone17-connected-devices-update-sites.png`
- `scratch/qa/connected-device-update-sites-copy-20260624/iphone17-premium-update-sites.png`
- `scratch/qa/connected-device-update-sites-copy-20260624/macos-connected-devices-update-sites.png`

Verification target:
- `swift Tools/Sync/VerifyConnectedDeviceUpdateSitesCopyContract.swift`

This pass does **not** prove Supabase live sync on two signed devices, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or Mac app termination. Those remain behind the physical readiness gate.

## 2026-06-24 Schedule Starter Icon Polish

Status: **source/contract/simulator-design proof only; physical schedule blocking remains unproved**.

The Schedule starter rows no longer show overlapping website logos. Each row uses one bare saved-site favicon and a small `+n` chip for the remaining saved sites, following the Opal selected-app row pattern.

Fresh references inspected:
- [Opal selected-app rows](https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d)
- [Opal selected blocking setup](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)

Evidence:
- `scratch/mobbin/schedule-starter-icon-polish-20260624/opal-selected-apps-1.jpg`
- `scratch/mobbin/schedule-starter-icon-polish-20260624/opal-selected-apps-2.jpg`
- `scratch/qa/schedule-starter-icon-polish-20260624/iphone17-schedule-starter-icons.png`

Verification:
- `swift Tools/Release/VerifyScheduleStarterIconPolishContract.swift`

This pass does **not** prove automatic Screen Time schedules, Safari blocking, signed macOS Network Filter blocking, StoreKit purchase, or live Mac/iPhone sync. Those still require the physical readiness checklist.

## 2026-06-24 Action-Language Simplification

Status: **source/contract/simulator proof only; physical Mac/iPhone sync and blocking remain unproved**.

The latest pass removes vague action language from the Mac/iPhone saved-sites path. Focus now says `Saved sites ready.` and `Start on iPhone to block` while the button remains `Start Focus`. Schedule templates say `Add`. Settings/Connected Devices use `Keep Mac sites`, `Keep iPhone sites`, `Pick saved sites`, and `Different` instead of `Use this list`, `Use this Mac list`, or `Use these sites`; the mismatch detail says the other device's saved sites will change to match the current device. Blocks, Premium, Sync Sign-In, onboarding, Websites, and macOS Websites use `Keep saved sites`, `Unlock Mac and iPhone`, `They appear on Mac and iPhone`, and `Saved sites on Mac and iPhone.` instead of vague `Use...` copy.

Fresh references inspected:
- [Opal selected blocking setup](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal schedule row](https://mobbin.com/screens/b5774690-358b-4b78-a807-22a792ccb4b0)
- [Numo schedule row](https://mobbin.com/screens/48179f9b-91f6-438c-94a8-d9ea1a0bc4dd)

Evidence:
- `scratch/qa/focus-schedule-action-language-20260624/iphone17-focus-saved-sites-action-language.png`
- `scratch/qa/focus-schedule-action-language-20260624/iphone17-schedule-action-language.png`
- `scratch/qa/focus-schedule-action-language-20260624/iphone17-connected-devices-action-language.png`

Verification passed: focused action-language contract sweep and iPhone 17 simulator build/screenshot capture. This pass does **not** prove real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-23 Latest Physical Readiness Check

Command: `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift`

Result: **failed physical blocking readiness**. Saved-site source/build logic is ready, but actual blocking proof is still gated by signing and device setup.

Current blockers:
- Apple Developer account is still a free/personal team: `28B2GM7V22`.
- No valid local Apple Development signing identity was found.
- The macOS Network Filter runtime is ad-hoc or missing content-filter/App Group entitlements, so Chrome/Safari blocking cannot be claimed.
- Jason's iPhone is visible but unavailable; Developer Mode is disabled, the CoreDevice tunnel is unavailable, and DDI services are unavailable.

Required before claiming real blocking: paid Apple Developer account with Network Extension capability, Apple Development certificate, signed Mac app/filter entitlements, Developer Mode enabled on the iPhone, then the physical Screen Time/Safari/Mac Network Filter runtime checklist.

## 2026-06-23 Saved Sites Language Simplification Follow-Up

Status: **source/contract copy proof only; physical Mac/iPhone sync and blocking remain unproved**.

The latest copy pass removes first-scan wording that made the product feel like a settings maze: `Use iPhone`, `Choose one list`, `Choose one set`, `Use Account Copy`, `Use this list`, `Use this Mac`, and `One list for Mac and iPhone.` Websites now says `Saved sites stay here. Start Focus when ready.`, simulator setup says `Preview only` / `Details`, paid value copy says `Saved sites on Mac and iPhone.`, conflict repair says `Pick saved sites`, and actions are `Keep iPhone Sites`, `Keep Mac Sites`, `Keep Account Sites`, plus `Keep Mac sites` / `Keep iPhone sites` in Connected Devices. Adjacent Blocks, Focus repair, Mac Focus, and paywall copy now use `Saved sites` language instead of list/set jargon.

Fresh references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f)
- [WhatsApp linked devices final reference](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp linked-device list](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)
- [Opal selected app setup](https://mobbin.com/screens/a1fc465a-9b0a-45fd-b485-085e395c63f1)
- [Opal focus setup](https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd)

Related audit entries: Website Focus First Copy, Website Saved Site First Scan Calm, Website List Plain Sync Copy, Website Policy Conflict Resolution, Website Policy Reconcile, Website Support Actions Tucked Away, Settings Saved Sites No Premature Blocking, and Connected Devices Keep Sites.

Evidence:
- `scratch/qa/saved-sites-language-simplification-20260623/iphone17-websites-saved-sites-language.png`
- `scratch/qa/saved-sites-language-simplification-20260623/iphone17-connected-devices-keep-sites-language.png`
- `scratch/qa/saved-sites-language-simplification-20260623/iphone17-settings-saved-sites-language.png`

Verification passed: focused saved-sites/contracts sweep, adjacent Settings/StoreKit/Focus contracts, `swift test --jobs 1` (23 tests), `git diff --check`, final iPhone 17 simulator install/screenshot capture, `REFOCUS_IOS_DESTINATION='platform=iOS Simulator,name=iPhone 17,OS=26.5' Tools/Release/build-xcode-from-temp-copy.sh --ios`, and `Tools/Release/build-xcode-from-temp-copy.sh --macos`.

This pass does **not** prove real Screen Time shields, Safari Content Blocker enforcement, or macOS Network Filter blocking. Physical runtime proof still blocked by paid Apple Developer signing, local Apple Development identity, signed Network Filter entitlements, iPhone Developer Mode, and CoreDevice/DDI availability.

## 2026-06-23 Connected Devices Keep Sites

Status: **source/renderer proof only; physical Mac/iPhone sync and blocking remain unproved**.

The confusing connected-device mismatch state no longer says `Use this list`, `Use this Mac list`, `This list`, or `Other` in Settings. It now says `Saved sites differ`, `Keep Mac sites` / `Keep iPhone sites`, and explicitly explains that the other device's saved sites will change to match the current device. The mismatch action now reconciles first and returns to Websites instead of sending the user into another settings/setup loop.

Fresh references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp device status](https://mobbin.com/screens/ed94a202-7d25-4fb9-8433-c630dbfc15b0)
- [Opal selected app setup](https://mobbin.com/screens/a1fc465a-9b0a-45fd-b485-085e395c63f1)

Evidence:
- `scratch/qa/connected-devices-keep-sites-20260623/macos-connected-devices-keep-sites.png`
- `scratch/mobbin/sync-conflict-refs/whatsapp-linked-devices-1.jpg`
- `scratch/mobbin/sync-conflict-refs/whatsapp-linked-devices-2.jpg`
- `scratch/mobbin/sync-conflict-refs/opal-list-action.jpg`

Verification passed:
- `swift Tools/Sync/VerifyConnectedDeviceChooseOneListContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceFirstViewportDeviceRowsContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceEmptyHandoffSimplicityContract.swift`
- `swift Tools/Sync/VerifyWebsitePolicyFreshnessContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceLinkedSnapshotContract.swift`
- `swift Tools/Release/VerifyFriendlyWebsiteRefreshCopyContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`
- `REFOCUS_IOS_DESTINATION='platform=iOS Simulator,name=iPhone 17,OS=26.5' Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` failed as expected on signing/device prerequisites

Remaining physical gates:
- This pass does **not** prove live Mac/iPhone sync, signed physical iPhone Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or real website blocking.
- Current blockers remain the free/personal Apple team `28B2GM7V22`, no valid Apple Development signing identity, Developer Mode disabled on Jason's iPhone, DDI/CoreDevice unavailable, and macOS Network Filter developer-signing/content-filter/App Group entitlements missing.

## 2026-06-23 Native Screen Time Icon No-Chrome Follow-Up

Status: **source/simulator proof only; real selected Screen Time app icons remain unproved**.

Selected app/category/site icons no longer get a ReFocus-added scale transform, rounded clipping shell, background, overlay, stroke, or custom border. `ReFocusScreenTimeTargetIcon` and `AppSelectionRemovalRail.ScreenTimeTokenIdentityIcon` now leave Apple's native `FamilyControls` token artwork alone in a stable slot. The launcher icon proof also confirms the current app icon does not carry an inner framed asset.

Fresh references inspected:
- [Opal selected-app rows](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9)
- [Opal selected apps flow](https://mobbin.com/screens/c16d7bd9-2e1b-4049-8a15-a6a43e065227)
- [Opal app picker rows](https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf)
- [Opal app blocking rows](https://mobbin.com/screens/4f1c105c-c4c0-4af6-a114-2f724961aa89)

Evidence:
- `scratch/qa/native-screen-time-icon-no-chrome-20260623/refocus-app-icon-no-inner-border.png`
- `scratch/qa/native-screen-time-icon-no-chrome-20260623/iphone17-apps-native-icon-slot.png`

Verification passed:
- `swift Tools/Release/VerifyNativeScreenTimeIconNoChromeContract.swift`
- `swift Tools/Release/VerifySelectedAppIconChromeContract.swift`
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- Adjacent borderless icon contracts
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `swift test --jobs 1` (23 tests)
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` failed as expected on signing/device prerequisites

Remaining physical gates:
- This pass does **not** prove real selected Screen Time app icons, signed physical iPhone app shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- Current blockers remain the free/personal Apple team `28B2GM7V22`, no valid Apple Development signing identity, Developer Mode disabled on Jason's iPhone, DDI/CoreDevice unavailable, and macOS Network Filter developer-signing/content-filter/App Group entitlements missing.

## 2026-06-23 Premium Paywall Purchase Language

Status: **source/simulator proof only; StoreKit and physical runtime proof remain unproved**.

The unpaid Premium fallback paywall now reads like a purchase path instead of a plan preview. The annual card shows `$99/year`, the fallback CTA is `Continue`, loaded StoreKit product rows still use `Subscribe for $99/year`, and the helper says `Next` / `Sign in to sync.` The annual saved-site line now says `1 saved site for Mac and iPhone.` instead of `ready for both devices`.

Fresh references inspected:
- [Opal App Store annual sheet](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810)
- [Bevel Pro paywall](https://mobbin.com/screens/29eb56e2-5a4e-41bb-bedd-d8a413c4c012)
- [one year subscription choice](https://mobbin.com/screens/df0d769a-48b0-46b0-beb4-9f8225d4ce5a)

Evidence:
- `scratch/qa/premium-paywall-purchase-language-20260623/iphone17-paywall-purchase-language-final.png`
- `scratch/mobbin/paywall-refs/opal-annual-paywall-live.jpg`
- `scratch/mobbin/paywall-refs/annual-subscribe-paywall-live.jpg`
- `scratch/mobbin/paywall-refs/premium-product-paywall-live.jpg`

Verification passed:
- `swift Tools/StoreKit/VerifyPremiumPaywallPurchaseLanguageContract.swift`
- Adjacent StoreKit/paywall contracts
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `swift test --jobs 1` (23 tests)
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` failed as expected on signing/device prerequisites

Remaining physical gates:
- This pass does **not** prove StoreKit sandbox purchase/restore, renewal handling, signed physical iPhone Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- Current blockers remain the free/personal Apple team `28B2GM7V22`, no valid Apple Development signing identity, Developer Mode disabled on Jason's iPhone, DDI/CoreDevice unavailable, and macOS Network Filter developer-signing/content-filter/App Group entitlements missing.

## 2026-06-23 Settings Sync State Clarity

Status: **source/simulator proof only; physical sync and blocking proof remain unproved**.

Settings and Connected Devices were simplified after the first viewport still made paid sync look contradictory. Settings now uses one signed-out action, `Sign in to sync`, with `Use the same saved sites on Mac and iPhone.` The detailed `DEVICE SYNC` panel is hidden until Premium plus authenticated state, billing reads as a short `Subscription active` / `Manage` account row, and Connected Devices owns retry state with `Mac needs latest sites` plus `Retry so Mac and iPhone use this list.`

Fresh references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp compact linked-device rows](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)
- [Opal subscription settings](https://mobbin.com/screens/0bdcfae4-a70b-4fc3-9a05-a07858d2232d)
- [Opal settings/account rows](https://mobbin.com/screens/1b48cc21-f8a1-4442-86e2-763ff355bc18)

Evidence:
- `scratch/qa/settings-sync-state-clarity-20260623/iphone17-settings-sync-state-clarity-final.png`
- `scratch/qa/settings-sync-state-clarity-20260623/iphone17-connected-devices-sync-state-clarity-final.png`
- `scratch/mobbin/settings-sync-refs/whatsapp-linked-devices-live.jpg`
- `scratch/mobbin/settings-sync-refs/opal-settings-subscription-live.jpg`

Verification passed so far:
- `swift Tools/Release/VerifySettingsSyncStateClarityContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSubscriptionControlContract.swift`
- `swift Tools/StoreKit/VerifySettingsPremiumSyncAccountStateContract.swift`
- `swift Tools/Release/VerifySettingsNextStepFirstViewportContract.swift`
- `swift Tools/Release/VerifySettingsSingleSyncPitchContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSyncGatingContract.swift`
- `swift Tools/Sync/VerifySettingsSyncHealthControlRoomContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceFirstViewportDeviceRowsContract.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `swift test --jobs 1` (23 tests)
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` failed as expected on signing/device prerequisites

Remaining physical gates:
- Physical runtime remains blocked by the free/personal Apple team `28B2GM7V22`, no valid Apple Development signing identity, Developer Mode is disabled on Jason's iPhone, DDI/CoreDevice services are unavailable, and macOS Network Filter proof still needs signed content-filter/App Group entitlements.
- StoreKit sandbox purchase/restore and live Mac/iPhone website-list sync still need signed runtime QA.

## 2026-06-23 Active Block List Icon Border Cleanup

Status: **source/simulator proof only; physical selected-app icon rendering and blocking remain unproved**.

The active Focus `Block List` preview no longer collapses selected objects into a generic counted badge. When blockers exist, iOS leads with the native Screen Time token icon, macOS leads with `MacAppIcon`, saved sites use bare favicons, and overflow is plain `+n` text. The generic mark remains only for the empty fallback. A DEBUG-only active-session QA seed adds `youtube.com` locally with `syncToServer: false` for screenshot proof.

Fresh references inspected:
- [Opal clean selected-app icon row](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9)
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [WhatsApp clean settings rows](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)

Evidence:
- `scratch/qa/active-block-list-icon-border-cleanup-20260623/iphone17-active-session-block-list-clean-preview.png`
- `scratch/qa/active-block-list-icon-border-cleanup-20260623/iphone17-focus-saved-sites-clean-preview.png`

Verification passed so far:
- `swift Tools/Enforcement/VerifyActiveBlockListPreviewContract.swift`
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`
- `swift Tools/Sync/VerifyFocusStartVisualLifeContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- iPhone 17 simulator install and screenshot capture

Remaining physical gates:
- Signed physical iPhone with Screen Time authorization and real Family Activity token selection.
- Active Focus shield proof against selected apps and Safari website domains.
- Signed macOS app/filter entitlement proof for real Mac app and website blocking.
- StoreKit sandbox purchase/restore and live Mac/iPhone website-list sync proof.

## 2026-06-23 Website Focus First Copy

Status: **source/simulator proof only; physical runtime proof still blocked**.

The iOS Websites saved-site path now leads with one product action: `Ready for Focus` and `Start Focus`. The header says `Saved sites stay here. Start Focus on iPhone or Mac.` The older simulator-first `Use iPhone` primary action is no longer the main model, and the Mac empty state now uses the same plain copy: `Add sites you want quiet.`

Fresh references inspected:
- [Opal focus sheet](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal saved blocking rows](https://mobbin.com/screens/491d3329-d6ac-4b62-852e-cf7b5f292e0c)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Evidence:
- `scratch/qa/website-focus-first-copy-20260623/iphone17-websites-focus-first.png`

Verification passed so far:
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- iPhone 17 simulator install and screenshot capture
- `swift Tools/Enforcement/VerifyWebsiteSimulatorBlockingTruthContract.swift`
- `swift Tools/Sync/VerifyWebsiteListPlainSyncCopyContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteBlockingDeviceSpecificActionContract.swift`
- `swift Tools/Sync/VerifyWebsiteSavedSiteFirstScanCalmContract.swift`

Remaining physical gates:
- Signed physical iPhone with Safari Content Blocker enabled.
- Signed macOS app and Network Filter accepted.
- Active Focus session, real Safari/Chrome navigation, StoreKit sandbox purchase/restore, and live Mac/iPhone sync observation.

## 2026-06-23 Activity Ready Target Chrome Cleanup

Status: **source/simulator proof only; physical selected-app icon rendering and blocking remain unproved**.

The Activity empty state no longer wraps the saved target icon in an inner bordered row. `Ready blockers` now sits directly in the parent Activity card with the real saved-site favicon or native selected app token icon. The `This iPhone` source pill is text-only, removing the tiny boxed device/proof icon that looked like another bordered app mark.

Fresh references inspected:
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal selected app rows](https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf)
- [Opal app blocking setup](https://mobbin.com/screens/ce07e249-834d-4da3-89b4-ebf79f31a183)
- [Opal selected blocker detail](https://mobbin.com/screens/0e07e3ed-753e-4593-8680-2de04517f4e2)

Evidence:
- `scratch/qa/current-icon-border-check-20260623/iphone17-activity-unframed-ready-blockers.png`

Verification passed:
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- iPhone 17 simulator install and screenshot capture
- `swift Tools/Retention/VerifyActivityReadyTargetIconsContract.swift`
- adjacent borderless/object-icon contracts
- `swift test --jobs 1`
- `git diff --check`

Remaining physical gates:
- Signed physical iPhone with Screen Time authorization and real Family Activity token selection.
- Active Focus shield proof against selected apps and Safari website domains.
- Signed macOS app/filter entitlement proof for real Mac app and website blocking.
- StoreKit sandbox purchase and live Mac/iPhone website-list sync proof.

## 2026-06-23 Borderless App Identity Follow-Up

Status: **source/build/screenshot proof only; physical selected-app icon rendering and blocking remain unproved**.

The latest icon-border follow-up removes the large-size rounded shell exception from `ReFocusBrandIcon`, removes the filled/stroked stage from `ReFocusHeroObject`, and removes the rounded shell from `ReFocusLinkMark`. Selected app identity still flows through `ReFocusScreenTimeTargetIcon`, `MacAppIcon`, and `AppSelectionRemovalRail`, so ReFocus no longer adds its own decorative border around app identity marks.

Fresh references inspected:
- [WhatsApp linked-device rows](https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a)
- [WhatsApp compact device rows](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)
- [WhatsApp linked-device list](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal app rows](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)

Evidence:
- `scratch/qa/borderless-app-identity-20260623/mac-blocks-borderless-identity.png`

Verification passed:
- `swift Tools/Release/VerifyBorderlessReFocusMarksContract.swift`
- `swift Tools/Release/VerifyPlainIconTreatmentContract.swift`
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- `swift Tools/Release/VerifyObjectIconNoExtraChromeContract.swift`
- `swift Tools/Release/VerifyBareAppIconTreatmentContract.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `swift test --jobs 1` (23 tests, 0 failures)
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- macOS QA snapshot at the evidence path above

Remaining physical gates:
- Signed physical iPhone with Screen Time authorization and real Family Activity token selection.
- Active Focus shield proof against selected apps.
- Signed macOS app/filter entitlements for real Mac app and website blocking.
- StoreKit sandbox purchase and live Mac/iPhone website-list sync proof.

## 2026-06-23 Website Simulator Use iPhone Copy

Status: **source/simulator proof only; physical runtime proof still blocked**.

The iOS simulator Websites screen no longer uses `Test on iPhone`, `Set up iPhone`, or `A real iPhone blocks Safari during Focus.` as first-scan product copy. It now shows the saved-list state first: `Saved. Use iPhone or Mac to block.`, with the row `Saved here`, `Open ReFocus on iPhone or Mac to block.`, and `Use iPhone`. The device strip labels the simulator preview as `This app` / `Saved` instead of `Simulator` / `Preview`.

Fresh references inspected:
- [Opal focus sheet](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [WhatsApp settings rows](https://mobbin.com/screens/0d8f5285-5ed9-4da5-87b1-02bda0c8f5d7)

Evidence:
- `scratch/qa/website-simulator-use-iphone-copy-20260623/iphone17-websites-use-iphone.png`
- Prior related Focus proof: `scratch/qa/simulator-blocking-handoff-plain-copy-20260621/iphone17-focus-after.png`

Verification passed:
- `swift Tools/Enforcement/VerifySimulatorBlockingHandoffPlainCopyContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteSimulatorBlockingTruthContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteBlockingDeviceSpecificActionContract.swift`
- `swift Tools/Onboarding/VerifyWebsitePlatformPreparedStatusContract.swift`
- `swift Tools/Sync/VerifyWebsiteListPlainSyncCopyContract.swift`
- `swift Tools/Sync/VerifyWebsiteSavedSiteFirstScanCalmContract.swift`

Remaining physical gates:
- Signed physical iPhone with Safari Content Blocker enabled.
- Signed macOS app and Network Filter accepted.
- Active Focus session, real Safari/Chrome navigation, and live Mac/iPhone sync observation.

## 2026-06-23 Routine App Editor Plain Language

Status: **source/build/simulator proof only; this does not prove real Screen Time picker token rendering or real app blocking**.

The routine and schedule editors no longer use `BLOCK APPS`, `Select blockers`, `Change blockers`, `No blockers selected`, or the generic `app.badge` fallback in app-picking rows. They now use `APPS`, `Choose apps`, `Change apps`, and `Only this iPhone.` Selected items still render through native Screen Time token icons when available, and the Schedule app-picking row no longer adds a bordered card around those icons.

Fresh references inspected:
- [Opal activity/app picker clean icons](https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf)
- [Opal app rows without extra chrome](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Opal selected blocker rows](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [Opal app/category setup](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)

Evidence:
- `scratch/qa/routine-editor-apps-plain-language-20260623/iphone17-mode-editor-before.png`
- `scratch/qa/routine-editor-apps-plain-language-20260623/iphone17-mode-editor-after.png`
- `scratch/qa/routine-editor-apps-plain-language-20260623/iphone17-schedule-editor-after.png`
- `scratch/qa/routine-editor-apps-plain-language-20260623/mac-sidebar-borderless-icons.png`

Verification passed:
- `swift Tools/Enforcement/VerifyAppSelectionDeselectAffordanceContract.swift`
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- `swift Tools/Release/VerifyObjectIconNoExtraChromeContract.swift`
- `swift Tools/Release/VerifyBareAppIconTreatmentContract.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

Verification target:
- `swift Tools/Enforcement/VerifyAppSelectionDeselectAffordanceContract.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`

Remaining physical gates:
- Signed physical iPhone with Screen Time authorization.
- Real Family Activity picker selection and deselection.
- Active Focus shield behavior against selected apps.

## 2026-06-23 Website Saved List Local Subtitle

Status: **source/build/screenshot proof only; this does not prove real website blocking**.

The Websites screen now sells Mac/iPhone once in the header and keeps the saved-list section local: `Saved in this list.` on the iOS simulator, `Saved on this iPhone.` on a signed physical iPhone build, and `Saved on this Mac.` on macOS. The compact target-icon preview shadow was also removed so app/site icons stay clean objects instead of bordered mini cards.

Fresh references inspected:
- [Opal blocking setup](https://mobbin.com/screens/1d0d89ab-2742-4247-a8ec-f6c04cb20d8d)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)

Evidence:
- `scratch/qa/website-saved-list-local-subtitle-20260623/iphone17-websites-local-subtitle.png`
- `scratch/qa/website-saved-list-local-subtitle-20260623/mac-websites-local-subtitle.png`

Verification passed:
- `swift Tools/Sync/VerifyWebsiteSavedListLocalSubtitleContract.swift`
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- `swift Tools/Release/VerifyObjectIconNoExtraChromeContract.swift`
- `swift Tools/Release/VerifyBareAppIconTreatmentContract.swift`
- `swift Tools/Release/VerifyBorderlessAppIconContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

Remaining physical gates:
- Signed physical iPhone with Developer Mode enabled and Screen Time authorization.
- Safari Content Blocker enabled and verified against real Safari.
- Signed macOS Network Filter/App Group entitlements verified against Safari/Chrome.
- Live Mac/iPhone sync and StoreKit purchase proof.

## 2026-06-23 Mac Apps Plain List

Status: **source/build/screenshot proof only; signed macOS app-blocking proof still blocked by signing/runtime QA**.

The Mac Apps screen now removes the duplicate scope strip and keeps one plain local/shared sentence above real `MacAppIcon` rows. The selected count is now `1 app selected.` so the page reads like a simple app list, not setup documentation.

Fresh references inspected:
- [Opal selected app row](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)

Evidence:
- `scratch/qa/mac-apps-plain-list-20260623/mac-apps-plain-list.png`

Verification passed:
- `swift Tools/Release/VerifyMacAppsPlainListContract.swift`
- `swift Tools/Onboarding/VerifyMacAppSetupPreparedCopyContract.swift`
- `swift Tools/Release/VerifyNativeDeviceIconResetContract.swift`
- `swift Tools/Release/VerifyCalmIconFamilyContract.swift`
- `swift Tools/Release/VerifyNativeRowIconResetContract.swift`
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- `swift Tools/Release/VerifyObjectIconNoExtraChromeContract.swift`
- `swift Tools/Release/VerifyBareAppIconTreatmentContract.swift`
- `swift Tools/Release/VerifyBorderlessAppIconContract.swift`
- `swift Tools/Release/VerifyBorderlessReFocusMarksContract.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `swift test --jobs 1`
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

Physical readiness re-check:
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` failed because the current Apple team is free/personal, no Apple Development signing identity is installed, the Mac Network Filter build is ad-hoc/missing content-filter/App Group entitlements, and Jason's iPhone still has Developer Mode disabled / CoreDevice tunnel unavailable.

Still required:
- Signed macOS app-blocking proof.
- Signed Mac Network Filter blocking.
- Physical iPhone Screen Time app selection and shields.
- StoreKit purchase and restore.
- Live Mac/iPhone sync after sign-in.

This pass does not prove real blocking.

## 2026-06-23 Premium Paywall Sync Value Strip

Status: **source/simulator proof only; StoreKit purchase and live sync proof still blocked by runtime QA**.

The Paywall Calm Fallback Decision now shows `See $99/year plan` and a simple `PaywallSyncValueStrip`: websites are saved once, Mac and iPhone share that website list, and apps are picked locally. This is a visual/buyer-language proof, not purchase or sync proof.

Fresh references inspected:
- [Opal annual paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal trial timeline paywall](https://mobbin.com/screens/7020174d-74a8-4552-8734-7ff0ec82ac49)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Evidence:
- `scratch/qa/premium-paywall-sync-value-20260623/iphone17-paywall-sync-value.png`
- `scratch/qa/premium-paywall-sync-value-20260623/mac-paywall-sync-value-direct.png`

Verification passed:
- `swift Tools/StoreKit/VerifyPaywallCalmFallbackDecisionContract.swift`
- `swift Tools/StoreKit/VerifyPremiumAnnualValuePaywallContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSubscribeCTAContract.swift`
- `swift Tools/StoreKit/VerifyPremiumPaywallFirstViewportCopyContract.swift`
- `swift Tools/StoreKit/VerifyPaywallStoreKitFailureRecoveryContract.swift`
- `swift Tools/StoreKit/VerifyPremiumFallbackContinueCTAContract.swift`
- `swift Tools/StoreKit/VerifyPremiumBuyerValueSnapshotContract.swift`
- `swift Tools/StoreKit/VerifyPaywallFirstPaintPlanCardContract.swift`
- `swift Tools/StoreKit/VerifyPremiumPaywallButtonFirstContract.swift`
- `swift Tools/StoreKit/VerifyPremiumPaywallPlainValueStripContract.swift`
- `swift Tools/StoreKit/VerifyPremiumProofLineIconRestraintContract.swift`
- `swift Tools/StoreKit/VerifyPremiumAnnualProofMacIPhoneLanguageContract.swift`
- `swift Tools/Release/VerifyPremiumPaywallValueContract.swift`
- `swift Tools/Release/VerifyBlockTogetherPaidPathPlainLanguageContract.swift`
- iPhone 17 simulator paywall screenshot
- macOS renderer paywall screenshot

Still required:
- StoreKit sandbox purchase and restore.
- Signed physical-device Screen Time app selection and shields.
- Signed Safari Content Blocker and Mac Network Filter blocking.
- Live Mac/iPhone sync proof after purchase/sign-in.

## 2026-06-23 Clean Object App Icons

Status: **source/simulator proof only; real selected app icon proof still blocked by signed physical iPhone QA**.

The selected-blocker rows now start with the actual native Screen Time token icon instead of a separate selected/check glyph plus the app icon. The Mac app picker empty header also dropped the rounded accent tile and now uses a bare app mark. This keeps app identity closer to the Opal reference pattern: the icon is the object, the row carries the state.

Fresh references inspected:
- [Opal app setup](https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e)
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal app rows](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)

Evidence:
- `scratch/qa/clean-object-icons-20260623/iphone17-apps-clean-object-icons.png`
- `scratch/qa/clean-object-icons-20260623/mac-apps-clean-row.png`

Verification passed:
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- `swift Tools/Release/VerifyObjectIconNoExtraChromeContract.swift`
- `swift Tools/Release/VerifySelectedAppIconHeaderCleanupContract.swift`
- `swift Tools/Release/VerifyBareAppIconTreatmentContract.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`
- iPhone 17 simulator Apps screenshot
- macOS renderer Apps screenshot

Still required:
- Signed physical-device Screen Time QA showing real selected iPhone app icons.
- Signed physical-device Screen Time shields and real app blocking.
- Signed macOS app-blocking and website-blocking proof.

## 2026-06-23 Activity Momentum Empty State

Status: **source/simulator proof only; physical runtime proof still blocked**.

Activity now opens as a simple history surface instead of a proof dashboard. The first viewport says `Focus history`, `Your completed sessions will appear here.`, `0 min`, `this week`, and `Start one session`. The empty-state card no longer repeats a top-right proof badge, and the primary action is a one-line filled button instead of another bordered proof row.

Fresh references inspected:
- [Opal Focus Score list](https://mobbin.com/screens/fc0a380a-1637-411d-a6a5-ffed424d83fa)
- [Opal Focus Score progress](https://mobbin.com/screens/40a93b64-b072-42eb-9ee9-3b28001c518c)
- [Opal Daily Insights](https://mobbin.com/screens/fb6290a7-5528-49d6-a643-e3d2ee3dc154)

Simulator evidence:
- `scratch/qa/activity-momentum-empty-20260623/iphone17-activity-momentum.png`

Verification passed:
- `swift Tools/Release/VerifyActivityQuietEmptyStateContract.swift`
- `swift Tools/Retention/VerifyActivityNextBestActionContract.swift`
- `swift Tools/Retention/VerifyActivitySyncReceiptFirstViewportContract.swift`
- `swift Tools/Retention/VerifyActivityReadyTargetIconsContract.swift`
- `swift Tools/Retention/VerifyActivityProofIconographyContract.swift`
- `swift Tools/Release/VerifyNonGameActivityContract.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- iOS and macOS temp-copy builds
- `swift test --jobs 1` (23 tests, 0 failures)
- `git diff --check`
- full non-physical verifier sweep: `SUMMARY total=357 fail=0`, log `scratch/qa/activity-momentum-empty-20260623/nonphysical-verifiers.log`

This pass does not prove physical blocking, StoreKit purchase, live Mac/iPhone sync, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or App Store behavior.

Latest readiness check: `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still reports `Saved sites are ready. Blocking is not.` Failed rows are paid Apple Developer account access, Apple Development signing identity, signed Mac Network Filter runtime entitlements/signature, available physical iPhone services, and Developer Mode on Jason's iPhone.

## 2026-06-23 Flat Focus Cut Icon

Status: **source/icon proof only; physical SpringBoard/Dock proof still blocked**.

The launcher icon no longer uses the internal focus-disc treatment that made the mark feel like it was sitting inside another bordered object. `Tools/IconFactory/GenerateReFocusAppIcon.swift` now draws flat dots plus one cut stroke directly on the iOS field, while macOS keeps a transparent glyph asset.

Fresh references inspected:
- [Opal app lists](https://mobbin.com/screens/bfae038b-9ea6-4d0e-8c2a-c68c2b5c3d71)
- [Opal selected app list](https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f)
- [WhatsApp settings icons](https://mobbin.com/screens/fd2ef080-a856-4e23-b194-67b162b71479)

Visual evidence:
- `scratch/qa/flat-focus-cut-icon-20260623/refocus-app-icon-flat-cut.png`
- `scratch/qa/flat-focus-cut-icon-20260623/refocus-mac-icon-flat-cut.png`
- `scratch/qa/flat-focus-cut-icon-20260623/small/refocus-ios-120.png`
- `scratch/qa/flat-focus-cut-icon-20260623/small/refocus-ios-64.png`
- `scratch/qa/flat-focus-cut-icon-20260623/compiled-ios-appicon-120.png`
- `scratch/qa/flat-focus-cut-icon-20260623/compiled-macos-appicon.icns`
- `scratch/qa/flat-focus-cut-icon-20260623/iphone17-springboard-flat-cut.png`

Verification:
- `swift Tools/IconFactory/GenerateReFocusAppIcon.swift`
- `swift Tools/Release/VerifyAppIconWebsiteListContract.swift`
- `swift Tools/Release/VerifyBorderlessAppIconContract.swift`
- `swift Tools/Release/VerifyBareAppIconTreatmentContract.swift`
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- `swift test --jobs 1` (23 tests, 0 failures)
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`
- iPhone 17 simulator install plus SpringBoard screenshot
- Full non-physical verifier sweep: `SUMMARY total=357 fail=0`, log `scratch/qa/flat-focus-cut-icon-20260623/nonphysical-verifiers.log`

This pass does not prove physical blocking, StoreKit purchase, live Mac/iPhone sync, App Store icon rendering, physical iPhone SpringBoard rendering, or macOS Dock rendering until a signed build is installed on real devices.

Latest readiness check: `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still reports `Saved sites are ready. Blocking is not.` Failed rows are paid Apple Developer account access, Apple Development signing identity, signed Mac Network Filter runtime entitlements/signature, available physical iPhone services, and Developer Mode on Jason's iPhone.

## 2026-06-23 Focus Cut Launcher Icon

Status: **source/icon proof only; physical SpringBoard/Dock proof still blocked**.

The launcher icon no longer uses the saved-list mini UI mark that still read like a bordered app tile. `Tools/IconFactory/GenerateReFocusAppIcon.swift` now generates a colon-plus-cut mark for iOS default/dark/tinted icons and for the transparent macOS icon assets.

Fresh references inspected:
- [Opal block rows](https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8)
- [Opal app lists](https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f)
- [Opal App Store icon](https://apps.apple.com/au/app/opal-screen-time-control/id1497465230)

Visual evidence:
- `scratch/qa/focus-cut-launcher-icon-20260623/refocus-app-icon-focus-cut.png`
- `scratch/qa/focus-cut-launcher-icon-20260623/refocus-mac-icon-focus-cut.png`
- `scratch/qa/focus-cut-launcher-icon-20260623/compiled-ios-appicon-120.png`
- `scratch/qa/focus-cut-launcher-icon-20260623/iphone17-springboard-focus-cut.png`
- `scratch/qa/focus-cut-launcher-icon-20260623/macos-app-icon.iconset/icon_128x128@2x.png`
- `scratch/qa/focus-cut-launcher-icon-20260623/small/refocus-ios-120.png`
- `scratch/qa/focus-cut-launcher-icon-20260623/small/refocus-ios-64.png`
- `scratch/icon-concepts/refocus-icon-contact-sheet.png`

Verification:
- `swift Tools/IconFactory/GenerateReFocusAppIcon.swift`
- `swift Tools/Release/VerifyAppIconWebsiteListContract.swift`
- `swift Tools/Release/VerifyBorderlessAppIconContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`
- Full non-physical verifier sweep: `SUMMARY total=357 fail=0`, log `scratch/qa/focus-cut-launcher-icon-20260623/nonphysical-verifiers.log`

This pass does not prove physical blocking, StoreKit purchase, or live Mac/iPhone sync. It also does not prove physical iPhone SpringBoard or macOS Dock rendering until a signed build is installed on real devices.

## 2026-06-23 Settings Single Sync Pitch

Status: **source/simulator proof only; physical runtime proof still blocked**.

Settings now has one unpaid Mac/iPhone sync pitch in the first card. The lower `DEVICE SYNC` detail only appears for active Premium and no longer contains a second unpaid `Upgrade` button. Data/privacy export is compact by default, with export/reset details behind disclosure. This follows the callable Mobbin MCP pattern from WhatsApp and Opal settings: one account/device action, then plain utility rows.

Fresh Mobbin MCP references inspected:
- [WhatsApp settings](https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a)
- [WhatsApp compact settings rows](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)
- [Opal settings](https://mobbin.com/screens/0bdd6015-1f56-4c0d-8ad3-0915353494a3)
- [Opal focus settings](https://mobbin.com/screens/fdb4ebf1-bc45-4f26-aff7-4f3c4c800aa6)

Simulator evidence:
- `scratch/qa/settings-single-sync-pitch-20260623/iphone17-settings-single-sync-pitch.png`

Verification:
- `swift Tools/Release/VerifySettingsSingleSyncPitchContract.swift`
- `swift Tools/Release/VerifySettingsDataPrivacyExportContract.swift`
- `swift Tools/Release/VerifySettingsUtilityFirstViewportContract.swift`
- `swift Tools/Release/VerifySettingsNextStepFirstViewportContract.swift`
- `swift Tools/StoreKit/VerifySettingsPremiumSyncAccountStateContract.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `swift test --jobs 1` (23 tests, 0 failures)
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

Physical readiness remains **not ready**. `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still reports `Saved sites are ready. Blocking is not.` The current blockers are the free/personal Apple Developer team, no valid Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, Jason's iPhone unavailable with Developer Mode disabled, and unavailable CoreDevice/DDI services. This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-23 Clean Launcher Icon Follow-Up

Status: **source/simulator proof only; physical SpringBoard/Dock proof still blocked**.

The shipping iOS app icon variants no longer draw decorative distraction fragments around the saved-list mark, and the transparent macOS Dock icon no longer has floating side bars around it. The icon is now a larger ReFocus saved-list/block object that fills the icon canvas more cleanly, while selected app/category targets in the product continue to use native borderless `ReFocusScreenTimeTargetIcon` rendering.

Fresh Mobbin MCP references inspected:
- [Opal blocker rows](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal selected apps](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9)
- [Opal app blocking setup](https://mobbin.com/screens/a1fc465a-9b0a-45fd-b485-085e395c63f1)

Visual evidence:
- `scratch/qa/clean-launcher-icon-20260623/refocus-app-icon-clean.png`
- `scratch/qa/clean-launcher-icon-20260623/refocus-mac-icon-clean.png`
- `scratch/qa/clean-launcher-icon-20260623/compiled-ios-appicon-120.png`
- `scratch/qa/clean-launcher-icon-20260623/iphone17-springboard-clean-icon.png`
- `scratch/qa/clean-launcher-icon-20260623/small/refocus-ios-120.png`
- `scratch/qa/clean-launcher-icon-20260623/small/refocus-ios-64.png`

Verification:
- `swift Tools/Release/VerifyAppIconWebsiteListContract.swift`
- `swift Tools/Release/VerifyBorderlessAppIconContract.swift`
- `swift Tools/Release/VerifyBareAppIconTreatmentContract.swift`
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- Full non-physical verifier sweep: `SUMMARY total=357 fail=0`, log `scratch/qa/clean-launcher-icon-20260623/nonphysical-verifiers.log`
- `swift test --jobs 1` (23 tests, 0 failures)
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

Physical readiness remains **not ready**. `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still reports `Saved sites are ready. Blocking is not.` The current blockers are only a free/personal Apple Developer team, no valid Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, Jason's iPhone unavailable with Developer Mode disabled, and unavailable CoreDevice/DDI services. This pass does **not** prove App Store icon rendering, physical iPhone SpringBoard appearance, macOS Dock appearance after install, StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-23 Premium Paywall Icon Restraint

Status: **source/simulator proof only; physical runtime proof still blocked**.

The Premium paywall no longer uses fake starter site favicons in the hero, and the Premium setup card header no longer repeats saved-site favicons as decorative chrome. The paid surface uses one shared-list product mark; real saved-site identity remains reserved for the detailed Websites setup row after saved domains exist.

Fresh Mobbin MCP references inspected:
- [Opal paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal app blocking setup](https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e)

Simulator evidence:
- `scratch/qa/premium-paywall-icon-restraint-20260623/iphone17-paywall-icon-restraint.png`

Verification:
- `swift Tools/StoreKit/VerifyPremiumPaywallStarterSiteIconsContract.swift`
- `swift Tools/StoreKit/VerifyPremiumIconFirstCalmChromeContract.swift`
- `swift Tools/StoreKit/VerifyPremiumRealSavedTargetIconsContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSavedSitesContextPaywallContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSyncIconographyParityContract.swift`
- `swift Tools/Release/VerifyPaidSyncIconVocabularyContract.swift`

Physical readiness remains **not ready**. This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-23 Blocking Rows Target Icon Restraint

Status: **source/simulator proof only; physical runtime proof still blocked**.

The iOS and macOS Websites setup/test prompt no longer repeats the first saved site's favicon above the saved-sites list. The prompt now uses the current setup/test state glyph, while the saved row keeps the real favicon as the blocked-object identity.

Fresh Mobbin MCP references inspected:
- [Opal Apps Blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Opal selected blocker rows](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [Apple Health compact row hierarchy](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)

Simulator evidence:
- `scratch/qa/blocking-target-icon-restraint-20260623/iphone17-websites-target-icon-restraint.png`

Verification:
- `swift Tools/Enforcement/VerifyBlockingRowsUseTargetIconsContract.swift`
- Adjacent website blocking/action contracts
- `swift test --jobs 1`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`
- `git diff --check`
- Non-physical verifier sweep: `SUMMARY total=356 fail=0`, log `scratch/qa/blocking-target-icon-restraint-20260623/nonphysical-verifiers.log`

Physical readiness remains **not ready**. `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails on the paid Apple Developer account/certificate requirement, ad-hoc or missing Network Filter signing and entitlements, and Jason's iPhone being unavailable with Developer Mode disabled. This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-23 App Icon Borderless Setup

Status: **source/simulator proof only; physical runtime proof still blocked**.

The iPhone Apps setup card no longer shows a generic app/grid mark before selection, and selected app/category targets still route through the native `ReFocusScreenTimeTargetIcon`. Resolved macOS app icons also no longer get force-clipped into our own rounded shell.

Fresh Mobbin MCP references inspected:
- [Opal app selection](https://mobbin.com/screens/97ec3c07-0315-4518-b164-6314543313eb)
- [WhatsApp settings rows](https://mobbin.com/screens/0d8f5285-5ed9-4da5-87b1-02bda0c8f5d7)

Simulator evidence:
- `scratch/qa/app-icon-borderless-20260623/iphone17-apps-empty-no-fake-icon.png`

Verification:
- `swift Tools/Release/VerifyBareAppIconTreatmentContract.swift`
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- `swift Tools/Enforcement/VerifyAppIconFirstSelectionSurfaceContract.swift`
- `swift test --jobs 1`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`
- Non-physical verifier sweep: `SUMMARY total=356 fail=0`, log `scratch/qa/app-icon-borderless-20260623/nonphysical-verifiers.log`
- `git diff --check`

Physical readiness remains **not ready**. `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails because only the free/personal team `Jason Lam (Personal Team)` is available, no valid Apple Development signing identity exists, the Mac Network Filter runtime is ad-hoc or missing content-filter/App Group entitlements, and Jason's iPhone is unavailable with Developer Mode disabled. This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-23 Focus Simulator Start Copy

Status: **source/simulator proof only; physical runtime proof still blocked**.

The simulator-only Focus saved-site state now keeps the primary action as `Start Focus` with `Saved. Use iPhone to block.` as the supporting proof boundary. Real iPhone setup still reads `Turn on Safari`, so the UI remains honest that saved sites cannot block locally until Safari blocking is enabled.

Fresh Mobbin MCP references inspected:
- [Opal focus session sheet](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [WhatsApp settings rows](https://mobbin.com/screens/0d8f5285-5ed9-4da5-87b1-02bda0c8f5d7)

Simulator evidence target:
- `scratch/qa/focus-simulator-start-copy-20260623/iphone17-focus-start-focus.png`

Verification:
- `swift Tools/Release/VerifyFocusStartIPhoneTestCopyContract.swift`
- Adjacent Focus start copy contracts.
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails on physical prerequisites: only a free/personal Apple Developer team is present, no valid Apple Development signing identity exists, the Mac Network Filter build is ad-hoc or missing required entitlements, and the paired iPhone is unavailable with Developer Mode disabled.

This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-23 Connected Devices Use This List

Status: **source/simulator proof only; physical runtime proof still blocked**.

The connected-device mismatch state now reads as one plain choice: `Two saved lists`, `Use this iPhone list` or `Use this Mac list`, rows labeled `This list` and `Other`, then the single primary action `Use this list`. The mismatch summary no longer repeats the same saved-site favicon before the row list, and shared fallback app/site/blocklist marks no longer draw a fake rounded app-icon shell.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f)
- [WhatsApp linked devices row](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal selected app list](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9)
- [Opal blocker rows](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)

Simulator evidence target:
- `scratch/qa/connected-devices-use-this-list-20260623/iphone17-connected-devices-use-this-list.png`

Verification:
- `swift Tools/Sync/VerifyConnectedDeviceChooseOneListContract.swift`
- `swift Tools/Release/VerifyBareAppIconTreatmentContract.swift`
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails on physical prerequisites: only a free/personal Apple Developer team is present, no valid Apple Development signing identity exists, the Mac Network Filter build is ad-hoc or missing required entitlements, and the paired iPhone is unavailable with Developer Mode disabled.

This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-22 Paywall First Paint Plan Card

Status: **source/simulator proof only; physical runtime proof still blocked**.

The unpaid Premium paywall no longer turns StoreKit loading into a spinner-only first paint. It keeps the annual plan card visible with the $99/year value, one `Continue` action, and the Mac/iPhone website-sync promise while the Apple subscription product loads.

Fresh Mobbin MCP references inspected:
- [Opal trial explainer](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal paywall choice](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Simulator evidence target:
- `scratch/qa/paywall-first-paint-plan-card-20260622/iphone17-paywall-unpaid.png`

Verification:
- `swift Tools/StoreKit/VerifyPaywallFirstPaintPlanCardContract.swift`

This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-22 Bare App Icon Treatment

Status: **source/simulator proof only; physical runtime proof still blocked**.

The Apps and Blocks icon treatment no longer wraps shared app/site summary marks in a gray rounded tile. Real site favicons and native selected app icons remain preferred; unknown `.bare` website fallbacks now use a plain website glyph instead of a second icon shell.

Fresh Mobbin MCP reference inspected:
- [Opal selected app list](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9)

Simulator evidence:
- `scratch/qa/bare-app-icons-20260622/iphone17-apps-bare-icons.png`
- `scratch/qa/bare-app-icons-20260622/iphone17-blocks-bare-icons.png`

Verification:
- `swift Tools/Release/VerifyBareAppIconTreatmentContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`

This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-22 Connected Devices Keep This List

Status: **source/simulator proof only; physical runtime proof still blocked**.

The Settings connected-device mismatch state now reads as one decision: `Keep this iPhone list` or `Keep this Mac list`, then `Keep this list`. The current-device row is marked `Keep`, the other list is marked `Different`, and the old `Choose one list` / `Choose list` / `Use the saved sites on this device` mismatch model is guarded against.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f)
- [Opal selected app list](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9)

Simulator evidence target:
- `scratch/qa/connected-devices-keep-this-list-20260622/iphone17-connected-devices-keep-this-list.png`

Verification:
- `swift Tools/Sync/VerifyConnectedDeviceChooseOneListContract.swift`

This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-22 Sync Sign-In Borderless Saved-Site Icons

Status: **source/simulator proof only; physical runtime proof still blocked**.

Sync Sign-In now uses the same borderless saved-site icon treatment as Connected Devices. This removes the old nested framed-tile treatment around YouTube/Instagram-style saved-site icons in the post-paywall setup sheet, and the saved-sites row now says `On Mac and iPhone.` instead of the list-centric older copy.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal blocker rows](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal settings icon rows](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)

Simulator evidence:
- `scratch/qa/sync-setup-audit-20260622/iphone17-sync-signin-recovery-borderless-icons.png`

Verification:
- `swift Tools/Sync/VerifyConnectedDeviceSavedSiteIconsContract.swift`

This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-22 Premium Borderless Paid Path

Status: **source/simulator proof only; physical runtime proof still blocked**.

The Premium paywall now uses one clean, borderless site-icon hero and no longer repeats the same YouTube/Instagram/Reddit icon stack inside the annual or monthly plan rows. This is a visual paid-path cleanup only.

Fresh Mobbin MCP references inspected:
- [Opal annual paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal trial explainer](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal trial-choice paywall](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9)

Simulator evidence:
- `scratch/qa/premium-borderless-paid-path-20260622/iphone17-paywall-borderless-icons-final.png`

Verification:
- `swift Tools/StoreKit/VerifyPremiumIconFirstCalmChromeContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`

This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-22 Premium Icon-First Calm Chrome

Status: **source/design proof only; physical runtime proof still blocked**.

The Premium paywall now keeps the paid decision visually tied to the blocked objects. The lilac/blue wash was removed from visible purchase chrome, and the annual plan rows show a larger three-site `WebsiteFaviconStack` before the plan copy.

Fresh Mobbin MCP references inspected:
- [Opal annual paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal paywall variant](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [WhatsApp chat list rows](https://mobbin.com/screens/f5304ab1-cd5e-4c68-b363-3900431ca4a5)

Verification:
- `swift Tools/StoreKit/VerifyPremiumIconFirstCalmChromeContract.swift`

Simulator evidence:
- `scratch/qa/premium-icon-first-calm-chrome-20260622/iphone17-paywall-unpaid.png`

This pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-22 Mac Focus Local Setup Card

Status: **source/snapshot proof only; physical runtime proof still blocked**.

The Mac Focus side card now describes the current Mac setup before cross-device status. If saved sites exist but this Mac cannot block yet, it says `This Mac` with `Chrome still opens until this Mac is set up.` or `Turn on this Mac before testing saved sites.` The iPhone/Premium message is kept out of this state so the user sees one local next action.

Fresh Mobbin MCP references inspected:
- [Opal permission setup](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390)
- [Opal setup action](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862)
- [WhatsApp linked-device status](https://mobbin.com/screens/2b63d664-eed1-46b4-a87f-1dd662dcc492)

Evidence target:
- `scratch/qa/mac-focus-local-setup-card-20260622/mac-focus-local-setup-card.png`

Verification:
- `swift Tools/Release/VerifyMacFocusFriendlyDashboardContract.swift`

This pass does **not** prove signed Mac Network Filter blocking, Chrome/Safari blocking, signed physical Screen Time shields, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-22 Website Setup Action First

Status: **source/snapshot proof only; physical runtime proof still blocked**.

The Mac saved-site setup gate now leads with `Set up this Mac` instead of making `Chrome not blocked` the first visible headline. The saved-site header says `tinder.com is saved. Set up this Mac to block it.`, while the setup row keeps the honest proof detail `Chrome still opens.`

Fresh Mobbin MCP references inspected:
- [Opal setup action](https://mobbin.com/screens/7d462c63-7051-4f8c-98b0-8035ded1aefb)
- [Opal permission setup](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390)
- [WhatsApp device status row](https://mobbin.com/screens/2b63d664-eed1-46b4-a87f-1dd662dcc492)

Evidence target:
- `scratch/qa/website-setup-action-first-20260622/mac-websites-setup-action-first.png`

Verification:
- `swift Tools/Enforcement/VerifyMacSignedAppFirstActionConsistencyContract.swift`

This pass does **not** prove signed Mac Network Filter blocking, Chrome/Safari blocking, signed physical Screen Time shields, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-22 Website Brand Favicon Fallback

Status: **source/snapshot proof only; physical runtime proof still blocked**.

Saved website rows still prefer fetched favicons, but common blocked-site rows now have local brand fallbacks during first paint. `tinder.com` uses `flame.fill` instead of a generic globe, and other common distractions use small brand-specific marks before falling back to the generic website icon.

Fresh Mobbin MCP references inspected:
- [Opal block list rows](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal blocked apps sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Opal app blocker detail](https://mobbin.com/screens/e31b694f-e53b-4a35-b0e0-0a12cecaa8ac)

Evidence target:
- `scratch/qa/website-empty-premium-favicon-20260622/mac-websites-empty-premium-favicon.png`

Verification:
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`

This source/snapshot pass does **not** prove the icon or shield on a signed physical iPhone, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-22 Website Empty Premium Favicon Prompt

Status: **source/build proof only; physical runtime proof still blocked**.

The empty unpaid Websites prompt now shows starter website favicons on iOS and macOS before the `Same saved sites` copy. The row uses `youtube.com`, `instagram.com`, and `reddit.com` as recognizable examples, keeps `Use them on Mac and iPhone.`, and opens the paywall through `Upgrade`.

Fresh Mobbin MCP references inspected:
- [Opal free-trial paywall](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal annual paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification:
- `swift Tools/StoreKit/VerifyWebsitePremiumSyncUpgradeContract.swift`

This source/build pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-22 Shield Plain Blocked Copy

Status: **source/build proof only; physical runtime proof still blocked**.

The iOS shield now keeps the blocked object as the visual identity. The shield still prefers Apple's native `Screen Time token label` icon for apps, categories, and web domains, but the surrounding copy is now plain: `Available after this session.` with one primary action, `Back to Focus`. The old randomized motivational quote bank and blue CTA were removed so app/site icons do the visual work.

Fresh Mobbin MCP references inspected:
- [Opal blocking status sheet](https://mobbin.com/screens/3ad2ad02-3dd4-4a0a-8ad3-ca81a76256f0)
- [Opal blocked-app education](https://mobbin.com/screens/22aafe8d-933d-4dd8-b50d-f47a80d7514a)
- [Opal active focus session](https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4)

Verification:
- `swift Tools/Enforcement/VerifyShieldBlockedObjectIconContract.swift`

This source/build pass does **not** prove the real Screen Time shield icon or copy on a signed physical iPhone. That still requires a physical iPhone with Screen Time authorization, signed app/extension, active blocker selection, and an attempted blocked app/site open.

## 2026-06-22 Connected Devices Use This List

Status: **source/design proof only; physical runtime proof still blocked**.

The connected-device mismatch state now frames the choice as one plain action: `Use this list on both`. The current device list leads with saved-site favicons, the other device is labeled `Different`, and tapping `Use this list` routes directly to policy reconciliation.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal block list rows](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)

Evidence target:
- `scratch/qa/current-visual-audit-20260622/iphone17-connected-devices-use-this-list.png`

Verification:
- `swift Tools/Sync/VerifyConnectedDeviceChooseOneListContract.swift`

This source/design pass does **not** prove signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-22 Mac Block List Editor Real Icons

Status: **source/design proof only; physical runtime proof still blocked**.

The Mac `Block List` editor now keeps selected blocker identity visible in the sheet header and section headers. Selected apps use `MacAppIconStack`, saved sites use `WebsiteFaviconStack`, and empty sections are actionable rows (`Choose apps`, `Add a website`) instead of `No apps blocked` / `No websites blocked`.

Fresh Mobbin MCP references inspected:
- [Opal selected app blocker screen](https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f)
- [Opal website blocker screen](https://mobbin.com/screens/57df3f70-da5e-419e-8db6-f986762c73b2)
- [Opal block list rows](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal block list controls](https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d)

Verification:
- `swift Tools/Enforcement/VerifyMacBlockListEditorRealIconsContract.swift`

This source/design pass does **not** prove signed Mac app termination, signed Safari/Chrome website blocking, physical Screen Time shields, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-22 Mac Focus Real Icon Block List

Status: **source/build proof only; physical runtime proof still blocked**.

The macOS Focus timer and schedule previews now show one `Block List` row led by real target identity. Selected Mac apps use `MacAppIconStack`, saved sites use `WebsiteFaviconStack`, and generic block-list artwork is reserved for the empty state. Sites-only Focus copy now reads `1 site on Mac and iPhone` instead of `No apps, 1 site on Mac and iPhone`.

Fresh Mobbin MCP references inspected:
- [Opal block list rows](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal block list controls](https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d)
- [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification:
- `swift Tools/Enforcement/VerifyActiveBlockListPreviewContract.swift`
- `swift Tools/Sync/VerifyFocusStartVisibleProtectionCountContract.swift`

This source/build pass does **not** prove signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Website Support Actions Tucked Away

Status: **source/design proof only; physical runtime proof still blocked**.

Websites now shows `Mac and iPhone` for the sync receipt, `Saved sites` for the saved-list check, and one visible `Try blocking` action. Support export remains available under `More` as `Copy Details` / `Share Details`, including the website conflict-resolution card, so the UI no longer leads with `Latest check`, `Setup check`, `Run`, or `Copy Summary`.

Fresh Mobbin MCP references inspected:
- [WhatsApp device status](https://mobbin.com/screens/ed94a202-7d25-4fb9-8433-c630dbfc15b0)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal block list controls](https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d)
- [Opal block list rows](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)

Verification:
- `swift Tools/Sync/VerifyWebsiteSupportActionsTuckedAwayContract.swift`
- Updated website receipt/list-check/action-fit/plain-language contracts

This source/design pass does **not** prove signed Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, physical Screen Time shields, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Blocking Selected App Icon Polish

Status: **source/design proof only; physical runtime proof still blocked**.

Selected blocker surfaces now keep the selected object visible. The iOS selected-blockers rail starts with the real Screen Time token icon stack, the quick blocker editor shows selected token icons instead of a generic slider, and the Mac app picker keeps real app icons undimmed with a small selected badge.

Fresh Mobbin MCP references inspected:
- [Opal selected blocker rows](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [Opal selected block list controls](https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d)
- [Opal Apps Blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Opal app selection intro](https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e)

Verification passed:
- `swift Tools/Enforcement/VerifyBlockingSelectedAppIconPolishContract.swift`
- Adjacent icon-first contracts
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

This source/design pass does **not** prove signed physical Screen Time shield icons, Safari Content Blocker enforcement, signed Mac app termination, signed Mac Network Filter blocking, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Focus Empty Block List Prompt

Status: **source/build proof only; physical runtime proof still blocked**.

The Focus protection pill now treats an empty block list as one setup prompt, not two empty counters. Empty setup says `Add apps or sites` with `Add`; a timer-only state says `Timer only`; selected targets keep the real app/site icon preview and `Edit` / `On` action state.

Fresh Mobbin MCP references inspected:
- [Opal compact focus session sheet](https://mobbin.com/screens/c355b42f-3141-4e99-baf4-4e0c1f04ed75)
- [Opal active block list session](https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4)
- [Opal focus setup sheet](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal selected blocker rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)

Verification passed:
- `swift Tools/Sync/VerifyFocusEmptyBlockListPromptContract.swift`
- Adjacent Focus icon/readiness contracts
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

This source/build pass does **not** prove real Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Premium Paywall Starter Site Icons

Status: **source/build proof only; physical runtime proof still blocked**.

The unpaid paywall and setup path now use concrete website identity for blocking value. Empty unpaid states preview `youtube.com`, `instagram.com`, and `reddit.com` favicons; saved states use the user's saved website domains; product rows receive the same preview. Premium active with no saved sites keeps the shared-list fallback so example domains are not shown as saved.

Fresh Mobbin MCP references inspected:
- [Opal setup-aware subscription paywall](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810)
- [Opal free-trial timeline](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal annual paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)

Verification:
- `swift Tools/StoreKit/VerifyPremiumPaywallStarterSiteIconsContract.swift`
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

This source/build pass does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-21 Shield Token Icon Main Thread Rendering

Status: **source/build proof only; physical runtime proof still blocked**.

The iOS shield now tries to render the real blocked-object `Screen Time token label` icon on the main queue before falling back to generic marks. This closes a visual gap where an off-main shield callback could make a blocked app/site look generic even though a token existed.

Fresh Mobbin MCP references inspected:
- [Opal block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal app lists](https://mobbin.com/screens/62f0ad06-529a-445f-a927-a29d69baaa75)
- [Opal app selection intro](https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e)

Implementation note:
- `ShieldConfigurationExtension` uses `DispatchQueue.main.sync` in `renderShieldIconOnMain` for the synchronous token render. The app/category/globe fallback and sparkle-free shield remain fallback-only.

Verification passed:
- `swift Tools/Enforcement/VerifyShieldBlockedObjectIconContract.swift`
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`
- `swift Tools/Enforcement/VerifyBlockingRowsUseTargetIconsContract.swift`
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

This source/build pass does **not** prove the real Screen Time shield icon on a signed physical iPhone.

## 2026-06-21 Together Setup Visible Steps

Status: **source/build proof only; physical runtime proof still blocked**.

The Mac/iPhone setup card now visibly renders the setup steps it receives instead of hiding them from the UI. The saved-sites row can show saved-site favicons when domains exist, then the local-device and other-device handoff rows explain what remains.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal selected blocker list](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [Opal app/category setup](https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e)
- [Revolut Business activation checklist](https://mobbin.com/screens/15bb35c9-44d8-4c5d-bdf0-a77a86307f62)

Verification passed:
- `swift Tools/Sync/VerifyTogetherSetupCardVisibleStepsContract.swift`

This source/build pass does **not** prove signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Focus Preflight Target Icons

Status: **source/build proof only; physical runtime proof still blocked**.

Focus preflight rows now show real selected blocker identity before the status text. The `What blocks` row uses the selected app/site preview, and the website/sync rows show saved-site favicons when domains exist. Generic ReFocus glyphs remain fallback-only.

Fresh Mobbin MCP references inspected:
- [Opal block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal app/category selection](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal selected app list](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [WhatsApp linked-device row](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification passed:
- `swift Tools/Sync/VerifyFocusPreflightTargetIconsContract.swift`

This source/build pass does **not** prove signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Activity Session History Target Identity

Status: **source/build proof only; physical runtime proof still blocked**.

Activity history rows now show recorded saved-site favicons and app/site counts before expansion. Runtime proof history also uses recorded saved-site favicons for the protected-target detail row. Historical app icons are not shown because the saved session data only stores app counts.

Fresh Mobbin MCP references inspected:
- [Opal focus summary](https://mobbin.com/screens/ecea96fb-1e50-46ef-abee-c6fbf2d8d601)
- [Opal history/detail](https://mobbin.com/screens/fdaffb7b-4301-497a-beac-17e71e02be2c)
- [Opal completed focus state](https://mobbin.com/screens/ba1e3583-96ab-4457-bf6d-66e8fd8ff073)
- [Apple Health summary rows](https://mobbin.com/screens/c4a99041-293c-49bc-8a64-8c9a9fbbd802)

Verification passed:
- `swift Tools/Retention/VerifyActivitySessionHistoryTargetIdentityContract.swift`

This source/build pass does **not** prove historical iPhone app identities, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Session Review Protected Website Favicons

Status: **source/build proof only; physical runtime proof still blocked**.

The post-session receipt now uses recorded website favicons in protected-target summaries and chips, and removes the decorative target overlay. App counts remain counts because the session model does not store real app identities.

Fresh Mobbin MCP references inspected:
- [Opal session completion](https://mobbin.com/screens/cbc44964-debe-45f2-8ec5-5a3f7e38fdaf)
- [Opal focus summary](https://mobbin.com/screens/ecea96fb-1e50-46ef-abee-c6fbf2d8d601)
- [Speak completion summary](https://mobbin.com/screens/29567449-acbd-4571-b115-24ef4d8a4e16)

Verification passed:
- `swift Tools/Enforcement/VerifySessionReviewProtectedWebsiteFaviconContract.swift`

This source/build pass does **not** prove signed physical iPhone app icons, Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Website Starter List Favicon Identity

Status: **source/build proof only; physical runtime proof still blocked**.

Website starter lists and preset-saved handoffs now show the real site favicon stack for the domains being saved. Custom preset-pack symbols are no longer used in this blocking-object flow.

Fresh Mobbin MCP references inspected:
- [Opal selected blocker list](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [Opal block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal Apps Blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [WhatsApp linked-device rows](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification passed:
- `swift Tools/Enforcement/VerifyWebsiteStarterListFaviconIdentityContract.swift`
- `swift Tools/Sync/VerifyWebsiteSuggestedPacksClarityContract.swift`
- `swift Tools/Sync/VerifyWebsiteSavedSitesBeforePacksContract.swift`
- `swift Tools/Release/VerifySavedSitesIconCleanupContract.swift`
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

This source/build pass does **not** prove Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Active Block List Preview

Status: **source/build proof only; physical runtime proof still blocked**.

The active Focus/Schedule blocking preview now shows one `Block List` row with real app/site identity where available. Active timer and active schedule rows use `On`; empty rows use a neutral ReFocus block-list fallback.

Fresh Mobbin MCP references inspected:
- [Opal active block list](https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4)
- [Opal focus session sheet](https://mobbin.com/screens/f31ea0c6-cd57-404a-95d9-0361b3e1a036)
- [Opal active focus controls](https://mobbin.com/screens/c94af1d1-8917-4a10-933e-ba5579871620)
- [Tiimo focus timer](https://mobbin.com/screens/ffeedfca-2932-4798-9f5a-fccdaff4f095)

Verification passed:
- `swift Tools/Enforcement/VerifyActiveBlockListPreviewContract.swift`
- `swift Tools/Enforcement/VerifyFocusScheduleSelectorTargetIconsContract.swift`
- `swift Tools/Enforcement/VerifyScheduleRealTargetIconRowsContract.swift`
- `swift Tools/Enforcement/VerifyBlockingRowsUseTargetIconsContract.swift`
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

This source/build pass does **not** prove physical Screen Time icon rendering, real Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Focus Schedule Selector Target Icons

Status: **source/design proof only; physical runtime proof still blocked**.

The Focus tab schedule selector now leads with the selected schedule's real target icon stack when a schedule has app/category/domain picks, saved websites, or local Mac app picks. Empty schedules still use the generic ReFocus focus mark.

Fresh Mobbin MCP references inspected:
- [Opal work-hours schedule](https://mobbin.com/screens/7dc95465-556d-40e0-95e3-4bb3fa98ce0d)
- [Opal weekday schedule](https://mobbin.com/screens/98c21d0e-9a15-4402-9bbf-126c84928d95)
- [Opal schedule edit sheet](https://mobbin.com/screens/7bb03847-6fae-4393-bedb-bf4bae02d640)
- [Opal schedule/timer editor](https://mobbin.com/screens/1bb0e93c-467a-4879-a069-9f70605cd6cc)

Verification passed:
- `swift Tools/Enforcement/VerifyFocusScheduleSelectorTargetIconsContract.swift`
- `swift Tools/Enforcement/VerifyScheduleRealTargetIconRowsContract.swift`
- `swift Tools/Onboarding/VerifyScheduleFirstViewportSimplicityContract.swift`
- `swift Tools/Release/VerifyMacFocusScheduleDashboardContract.swift`
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

This pass does **not** prove physical Screen Time icon rendering, real Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Connected Device Saved-Site Icons

Status: **source/design proof only; physical runtime proof still blocked**.

Connected Devices now uses real saved-site favicons in the Mac/iPhone hero, the first `Saved sites` scan row, and the saved-sites detail row when domains exist. Generic website/list symbols remain fallback-only for empty states.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp device status](https://mobbin.com/screens/ed94a202-7d25-4fb9-8433-c630dbfc15b0)
- [Opal block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal Apps Blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)

Verification passed:
- `swift Tools/Sync/VerifyConnectedDeviceSavedSiteIconsContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceFriendlyPairingContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceLinkedSnapshotContract.swift`
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

This pass does **not** prove physical Screen Time icon rendering, real Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Blocking Rows Target Icon Priority

Status: **source/design proof only; physical runtime proof still blocked**.

Blocking rows now prefer the actual target identity: saved website actions lead with the saved site's favicon, and Focus timer status pills show saved-site favicons plus selected Screen Time app/category icons when those targets exist. Generic website/app symbols remain fallback-only.

Fresh Mobbin MCP references inspected:
- [Opal Apps Blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Opal app/category selection](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal selected app list](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [Opal created block list](https://mobbin.com/screens/491d3329-d6ac-4b62-852e-cf7b5f292e0c)

Verification passed:
- `swift Tools/Enforcement/VerifyBlockingRowsUseTargetIconsContract.swift`
- Existing real-target icon contracts.
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

This pass does **not** prove physical Screen Time icon rendering from a signed picker, real Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, Chrome/Safari blocking, StoreKit purchase, or live Mac/iPhone sync.

## 2026-06-21 Premium Paywall Quiet Next Step

Status: **source/design proof only; physical purchase and runtime proof still blocked**.

The unpaid paywall keeps the next setup expectation, but it no longer renders `After purchase` as a separate boxed setup card under the plan action. The note is now inline and secondary, so the annual plan, price, and Subscribe/Continue action stay first.

Fresh Mobbin MCP references inspected:
- [Opal App Store sheet](https://mobbin.com/screens/4b7d0e28-eee4-4411-9693-3080587b5da5)
- [Opal annual trial explainer](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal premium restore/paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal subscription detail](https://mobbin.com/screens/41c2f3cf-66f9-4daa-b185-6f78e61c9974)

Verification target:
- `swift Tools/StoreKit/VerifyPremiumPaywallQuietNextStepContract.swift`

This pass does **not** prove StoreKit sandbox purchase, StoreKit restore, signed-device Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-21 Protection Overview Plain Device Copy

Status: **source/design proof only; physical runtime proof still blocked**.

Blocks overview now uses state-colored status chips and names the paired platform in setup prompts: iPhone can say `Open Mac`; Mac can say `Open iPhone`. This makes the protection overview closer to Opal's active-session status and WhatsApp's linked-device rows without claiming runtime blocking has passed.

Fresh Mobbin MCP references inspected:
- [Opal break/session status](https://mobbin.com/screens/38aa8ad4-5249-41ef-9aa4-b79c0782c2ed)
- [Opal active focus session](https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp device status](https://mobbin.com/screens/b5e29574-b2a7-4b61-8fae-27ecae519dd0)

Verification target:
- `swift Tools/Release/VerifyProtectionOverviewPlainDeviceCopyContract.swift`

Latest source/build verification passed:
- `swift Tools/Release/VerifyProtectionOverviewPlainDeviceCopyContract.swift`
- Existing Protection overview contracts.
- `swift Tools/Enforcement/VerifyBlocksOverviewRealTargetIconsContract.swift`
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

This pass does **not** prove real signed-device Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, StoreKit purchase, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-21 Shield Blocked Object Icon Priority

Status: **source/design proof only; physical Screen Time shield proof blocked**.

The iOS shield extension now treats the blocked object as the visual identity. App, category, and web-domain shields try to render Apple's native Screen Time token label into the shield icon slot. If the token cannot be rendered, the fallback is a plain app/category/globe symbol, then the ReFocus shield. The old sparkle icon is removed.

Fresh Mobbin MCP references inspected:
- [Opal Apps Blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Opal selected blockers](https://mobbin.com/screens/e31b694f-e53b-4a35-b0e0-0a12cecaa8ac)
- [Opal blocking setup](https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d)
- [WhatsApp settings rows](https://mobbin.com/screens/0d8f5285-5ed9-4da5-87b1-02bda0c8f5d7)

Verification target:
- `swift Tools/Enforcement/VerifyShieldBlockedObjectIconContract.swift`

Latest source/build verification passed:
- `swift Tools/Enforcement/VerifyShieldBlockedObjectIconContract.swift`
- `swift Tools/Enforcement/VerifyAppIconFirstSelectionSurfaceContract.swift`
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`
- `swift Tools/Sync/VerifyBlockingTargetRealIconSummaryContract.swift`
- Direct `ReFocusShield` iPhone 17 simulator build.
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`

This pass does **not** prove real signed-device Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, StoreKit purchase, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-21 Connected Devices Empty Handoff Simplicity

Status: **source/simulator design proof only; physical runtime proof blocked**.

Connected Devices empty setup no longer shows list-conflict rows before this device has any saved sites. The first viewport stays on `Add saved sites`, `Add one site. It appears on Mac and iPhone.`, and `Add sites`; mismatch choices remain available only when there is a current saved-site list to compare.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f)
- [WhatsApp linked-device row](https://mobbin.com/screens/1d413f7b-65e2-45ed-af36-ebacc57333f6)
- [WhatsApp linked-device list](https://mobbin.com/screens/b5e29574-b2a7-4b61-8fae-27ecae519dd0)
- [Opal app selection intro](https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e)
- [Opal blocker setup row](https://mobbin.com/screens/f260f975-64e7-4bda-9656-280d3813eb71)

Verification target:
- `swift Tools/Sync/VerifyConnectedDeviceEmptyHandoffSimplicityContract.swift`
- Fresh iPhone 17 simulator screenshot target: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/connected-devices-empty-simple-handoff-20260621/iphone17-connected-devices-after.png`.

This pass does **not** prove real Mac/iPhone sync convergence, StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, real Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-21 Premium Paywall Quiet Annual Decision

Status: **source/design proof only; physical runtime proof blocked**.

The unpaid Premium paywall now keeps the annual buyer decision to one plan row, one action, and one quiet value line: `Same sites on Mac and iPhone. Apps stay on each device.` The old annual chip strip and duplicate annual badge are removed.

Fresh Mobbin MCP references inspected:
- [Opal premium paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal subscription screen](https://mobbin.com/screens/37016f85-5aa3-42d7-982b-454b97668360)
- [Opal plan decision](https://mobbin.com/screens/8215792c-f484-4a89-b5fe-b8d3fdabdd71)
- [Opal subscription detail](https://mobbin.com/screens/7020174d-74a8-4552-8734-7ff0ec82ac49)
- [WhatsApp linked devices](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f)

Verification targets:
- `swift Tools/Release/VerifyPremiumPaywallValueContract.swift`
- `swift Tools/StoreKit/VerifyPremiumAnnualValuePaywallContract.swift`
- `swift Tools/StoreKit/VerifyPremiumPaywallButtonFirstContract.swift`
- `swift Tools/StoreKit/VerifyPremiumPaywallPlainValueStripContract.swift`
- `swift Tools/StoreKit/VerifyPremiumProofLineIconRestraintContract.swift`
- Fresh iPhone 17 simulator screenshot: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-paywall-quiet-annual-decision-20260621/iphone17-paywall-quiet-annual.png`.

Latest source/simulator verification passed focused paywall/StoreKit contracts, adjacent paid-path contracts, stale duplicate-verifier cleanup, full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=318 fail=0`, `git diff --check`, `swift test --jobs 1`, `swift build -c release --jobs 1`, and `Tools/Release/build-xcode-from-temp-copy.sh --all`.

This is source/design proof only. This does **not** prove StoreKit sandbox purchase, StoreKit restore, real Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, real Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-21 Selected Blocker Icon Priority Follow-Up

Status: **source/design proof only; physical selected-app and runtime proof still blocked**.

Focus selected-blocker states now prefer real identity previews over product artwork: Screen Time token labels on iOS, saved-site favicons, and stored/resolved Mac app icons on macOS. Generic marks remain fallback-only.

Fresh Mobbin MCP references inspected:
- [Opal selected blocker row](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9)
- [Opal selected blocker rows](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [Opal blocker setup row](https://mobbin.com/screens/042a8f83-94c6-4c72-a927-9dc1d7349ea7)
- [Opal blocker list treatment](https://mobbin.com/screens/4f1c105c-c4c0-4af6-a114-2f724961aa89)

Verification:
- `swift Tools/Release/VerifyIconographyPolishContract.swift`
- `swift Tools/Sync/VerifyFocusStartVisualLifeContract.swift`
- `swift Tools/Enforcement/VerifyAppIconFirstSelectionSurfaceContract.swift`
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`
- `swift Tools/Sync/VerifyBlockingTargetRealIconSummaryContract.swift`
- `swift Tools/StoreKit/VerifyPremiumRealSavedTargetIconsContract.swift`

This pass does **not** prove real selected iPhone app icons from the signed Screen Time picker, real Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, StoreKit purchase, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-21 Premium Mac and iPhone Literal Paywall Copy

Status: **source/simulator design proof only; physical purchase and runtime proof still blocked**.

The unpaid paywall now says Mac and iPhone directly in the $99/year promise and post-purchase preview. This improves buyer clarity without claiming Apple checkout, physical blocking, or live sync has passed.

Fresh Mobbin MCP references inspected:
- [Opal restore/free-week paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal trial-choice paywall](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9)

Screenshot:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-mac-iphone-literal-copy-20260621/iphone17-paywall-after.png`

Verification:
- `swift Tools/StoreKit/VerifyPremiumMacIPhoneLiteralPaywallContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSavedSitesContextPaywallContract.swift`
- `swift Tools/StoreKit/VerifyPremiumAnnualValuePaywallContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

This pass does **not** prove StoreKit sandbox purchase, StoreKit restore, real Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, Safari/Chrome blocking, or live Mac/iPhone sync.

## 2026-06-21 Simulator Blocking Handoff Plain Copy

Status: **source/simulator design proof only; physical runtime proof still blocked**.

Websites and Focus now stop pretending the iOS simulator can block. The simulator state says `Saved here`, `Use iPhone`, and `Start Focus` with a small proof boundary so users see the saved list as a preview and the real blocking routes as signed Mac app or signed iPhone.

Fresh Mobbin MCP references inspected:
- [Opal apps blocked](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Opal block list](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Screenshots:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/simulator-blocking-handoff-plain-copy-20260621/iphone17-websites-after.png`
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/simulator-blocking-handoff-plain-copy-20260621/iphone17-focus-after.png`

Verification:
- `swift Tools/Enforcement/VerifySimulatorBlockingHandoffPlainCopyContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteSimulatorBlockingTruthContract.swift`
- `swift Tools/Enforcement/VerifyFocusStartSingleSimulatorActionContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

This pass does **not** prove real Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, StoreKit purchase, or live Mac/iPhone sync. Real blocking proof still needs signed iPhone install, Screen Time authorization, Safari Content Blocker enablement, signed macOS Network Filter acceptance, and observed browser/app blocking on both devices.

## 2026-06-21 Focus Timer-Led Empty Start

Status: **source/design proof only; physical runtime proof still blocked**.

Empty Focus now uses a timer-led setup hero instead of the large shared-list object: `Focus`, `Pick blockers first`, the selected duration, one short state line, and one primary action. This follows the Opal pattern of making the session timer the main object and the WhatsApp pattern of keeping Mac/iPhone relationships literal.

Fresh Mobbin MCP references inspected:
- [Opal focus setup rows](https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365)
- [Opal focus session](https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4)
- [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Existing simulator screenshots still referenced by the visual-life guard:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-start-core-audit-20260620/iphone17-focus-after-life-v2.png`
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-start-core-audit-20260620/iphone17-focus-saved-sites-after-life-v2.png`

Verification targets:
- `swift Tools/Release/VerifyFocusStartSoftSetupContract.swift`
- `swift Tools/Sync/VerifyFocusStartFriendlyProtectionCheckContract.swift`
- `swift Tools/Sync/VerifyStartPreflightPreparedCopyContract.swift`
- `swift Tools/Sync/VerifyFocusStartVisualLifeContract.swift`

This does **not** prove real Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, signed Mac app termination, StoreKit purchase, Chrome/Safari blocking, or live Mac/iPhone sync. Real blocking proof still needs signed iPhone install, Screen Time authorization, Safari Content Blocker enablement, signed macOS Network Filter acceptance, and observed browser/app blocking on both devices.

## 2026-06-21 Premium Paywall Current Value Reconciliation

Status: **source/contract proof only; StoreKit and physical runtime proof still blocked**.

The paywall release contracts now match the current buyer-facing copy: `$99/year. Add sites once. Use them on Mac and iPhone.`, `Continue` while Apple plans are unavailable, and `Subscribe` only when StoreKit products are loaded. The annual card keeps one quiet line, `Same sites on Mac and iPhone. Apps stay on each device.`, not a setup report.

Fresh Mobbin MCP references inspected:
- [Opal restore/free-week paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal yearly plan](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal loading plan](https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978)
- [Opal subscribe sheet](https://mobbin.com/screens/04e70a53-b1e1-4882-9f06-69d160ca49b8)

Verification targets:
- `swift Tools/Release/VerifyPremiumPaywallValueContract.swift`
- `swift Tools/Release/VerifyBlockTogetherPaidPathPlainLanguageContract.swift`

This does **not** prove StoreKit sandbox purchase, restore, renewal, refund handling, signed physical iPhone Screen Time app selection/shields, Safari Content Blocker enforcement, signed macOS Network Filter/browser blocking, Mac app termination, Chrome/Safari blocking, or live Mac/iPhone sync.

## 2026-06-21 Onboarding First Action Copy Reconciliation

Status: **source/design proof only; physical runtime proof still blocked**.

iOS and macOS onboarding now tie the secondary starter-list action to the selected sites: `Use them on Mac and iPhone`. iOS Safari setup now says `Add a site on Mac or iPhone. It appears on Mac and iPhone.` instead of vague `both` wording.

Fresh Mobbin MCP references inspected:
- [Opal selecting apps](https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b)
- [Opal completing setup](https://mobbin.com/flows/210e154f-3fc0-42db-8c2e-ba584f2a0254)
- [WhatsApp linking a device](https://mobbin.com/flows/dd21cacc-071a-4f4a-8813-ecf59e796ac7)
- [WhatsApp linking a device short flow](https://mobbin.com/flows/68f4feef-9d10-4a55-bee2-e907a859ca4e)

Verification targets:
- `swift Tools/Onboarding/VerifyOnboardingWebsiteFirstQuickAddContract.swift`
- `swift Tools/Release/VerifyNoVagueBothDeviceCopyContract.swift`

This does **not** prove Safari, Chrome, StoreKit purchase, signed physical iPhone Screen Time app selection/shields, Safari Content Blocker enforcement, signed macOS Network Filter/browser blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-20 Focus Start Visual Life

Status: **simulator visual proof only; physical runtime proof still blocked**.

Focus Start now has a warmer shared-list object and simpler first action copy: `Block together`, `Add a site once. Use it on Mac and iPhone.`, and synced prepared state `Ready together`. This fixes the lifeless first viewport direction without claiming that simulator saves equal real blocking.

Fresh Mobbin MCP references inspected:
- [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal session start](https://mobbin.com/screens/6901a9f3-92a4-45bf-9388-baa9d403e373)
- [WhatsApp linked devices](https://mobbin.com/screens/aa96680a-12b9-4449-9a64-d8f4a162fba0)
- [Forest focus timer](https://mobbin.com/screens/efb6eb28-0c29-45d6-bd3d-324276212d83)

Screenshots:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-start-core-audit-20260620/iphone17-focus-after-life-v2.png`
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-start-core-audit-20260620/iphone17-focus-saved-sites-after-life-v2.png`

Verification:
- `swift Tools/Sync/VerifyFocusStartVisualLifeContract.swift`

This pass does **not** prove real Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, StoreKit purchase, or live Mac/iPhone sync. Real blocking proof still needs signed iPhone install, Screen Time authorization, Safari Content Blocker enablement, signed macOS Network Filter acceptance, and observed browser/app blocking on both devices.

## 2026-06-20 Focus Start Single Simulator Action

Status: **simulator visual proof only; physical runtime proof still blocked**.

Focus Start no longer repeats `Use iPhone` in a compact warning strip when the iOS simulator already shows `Use iPhone` as the primary action. The compact repair strip still appears for real repair states, but simulator saved-site proof stays to one first-viewport action. Unpaid or sign-in-needed saved-site states now say `sites saved` instead of implying Mac+iPhone sync before Premium is active.

Screenshot target:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-start-single-action-20260620/iphone17-focus-after-single-action.png`

Verification:
- `swift Tools/Enforcement/VerifyFocusStartSingleSimulatorActionContract.swift`

This pass does not prove physical Safari, Network Filter, or Screen Time enforcement. Real blocking proof still needs signed-device install, Safari Content Blocker enablement, Screen Time authorization, Mac Network Filter acceptance, and observed browser/app blocking.

## 2026-06-20 Premium Decision-First Paywall

Status: **simulator visual proof only; physical purchase and blocking proof still blocked**.

This pass does not prove StoreKit sandbox purchase, restore, renewal, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

Simulator proof: the unpaid Premium paywall no longer shows a separate buyer-value snapshot before the plan. The annual card owns the value, and the fallback action reads `Check Apple Plan` instead of implying a purchase can happen while StoreKit products are unavailable.

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-decision-first-20260620/iphone17-paywall-before.png`
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-decision-first-20260620/iphone17-paywall-after.png`

Verification:
- `swift Tools/StoreKit/VerifyPremiumBuyerValueSnapshotContract.swift`

## 2026-06-20 Apps Local Scope Strip

Status: **source/Mobbin visual and flow guard added; physical runtime proof still blocked**.

iOS Apps now explains the product model without a tutorial paragraph: the setup card is titled `iPhone apps`, uses `Choose apps` before permission, then opens the native picker immediately after Screen Time permission succeeds. It also shows `Apps / This iPhone` and `Sites / Mac and iPhone`; macOS Apps mirrors the model with `Apps / This Mac`. Empty Mac app setup says `No apps picked` and `Choose a few apps to quiet during Focus.` The visible copy and one-tap permission continuation are design/flow improvements only.

Fresh Mobbin MCP references inspected:
- [Opal app-selection setup](https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e)
- [Opal setup choice](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal selected rows](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9)
- [Opal Apps Blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp linked-device list](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)

Screenshot target:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/apps-local-scope-strip-20260620/iphone17-apps-after.png`

Verification target: `VerifyAppPermissionSetupFirstViewportContract.swift`, `VerifyAppSelectionDeselectAffordanceContract.swift`, `VerifyMacAppSetupPreparedCopyContract.swift`, and `VerifyMacProtectionEmptyStateContract.swift`.

This pass does not prove real Screen Time shields, Mac app termination, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live Mac/iPhone runtime sync.

## 2026-06-20 Premium Buyer Row Badge Cleanup

Status: **source/Mobbin visual guard added; StoreKit and physical runtime proof still blocked**.

The unpaid paywall buyer snapshot no longer uses tiny trailing `Included` / `Local` badges. On iPhone 17 those badges compressed into unreadable marks, which made the $99/year screen look unfinished. The rows now explain the value directly: saved sites work as the Mac+iPhone website list, while app picks stay per device.

Fresh Mobbin MCP references inspected:
- [Opal annual subscription](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal paid setup](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [Opal premium paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)

Screenshots:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/goal-continuation-20260620/iphone17-paywall-unpaid-before.png`
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/goal-continuation-20260620/iphone17-paywall-unpaid-after.png`

Verification passed: `VerifyPremiumBuyerValueSnapshotContract.swift`, adjacent paywall/StoreKit contracts, `VerifyWebsiteSetupPreparedCopyContract.swift` after stale-contract alignment, full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=297 fail=0`, `swift test --jobs 1`, `swift build -c release --jobs 1`, `git diff --check`, iPhone 17 simulator build, and macOS temp-copy build.

This pass does not prove StoreKit sandbox purchase, restore, renewal, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, or live Mac/iPhone runtime sync.

## 2026-06-20 Website Saved Domain Summary

Status: **source/Mobbin copy guard added; physical runtime proof still blocked**.

The Websites screen now names a saved domain only when exactly one visible site is saved. With multiple visible sites, the header says `Sites are saved. Safari will still open them.` on iOS or `Sites are saved. Chrome will still open them.` on Mac. This avoids the confusing state where the header named `tinder.com` while the first visible saved row was `youtube.com`.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked-device list](https://mobbin.com/screens/2b63d664-eed1-46b4-a87f-1dd662dcc492)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal setup/status rows](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal setup list](https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d)

Screenshots:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/saved-sites-blocking-clarity-20260620/ios-websites-before.png`
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/saved-sites-blocking-clarity-20260620/ios-websites-after.png`
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/saved-sites-blocking-clarity-20260620/iphone17-websites-after.png`
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/saved-sites-blocking-clarity-20260620/mac-websites-before.png`
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/saved-sites-blocking-clarity-20260620/mac-websites-after.png`

This pass does not prove StoreKit purchase, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone runtime sync.

Verification target: `swift Tools/Enforcement/VerifyWebsiteSavedSiteVisibleDomainContract.swift`.

## 2026-06-20 Sync Sign-In Distracting Sites Copy

Status: **source/Mobbin copy guard added; physical runtime proof still blocked**.

The paid sync sign-in sheet now uses the same site-first language as Websites, onboarding, and Premium: `Add distracting sites once. Use them on Mac and iPhone.` Its linked-device snapshot now says `Use this list on Mac and iPhone.`, `Add distracting sites after setup.`, and `Upgrade to use this list here.` This keeps the Mac/iPhone value concrete without claiming active blocking.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp linked-device setup/help](https://mobbin.com/screens/8433ddae-44a7-4b76-a8ad-34be4b913d00)
- [Opal subscription setup](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810)
- [Opal paid setup](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)

Screenshot target: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/sync-signin-distracting-sites-copy-20260620/ios-sync-signin-unpaid.png`.

This pass does not prove StoreKit sandbox purchase, restore, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, or live Mac/iPhone runtime sync.

Verification target: `swift Tools/StoreKit/VerifySyncSignInDistractingSitesCopyContract.swift`.

## 2026-06-20 Premium Buyer Value Snapshot

Status: **source/Mobbin paywall guard added; StoreKit and physical runtime proof still blocked**.

The unpaid paywall now starts the plan decision with a compact snapshot: saved sites use one website list on Mac and iPhone, while app choices stay local to each device. This reduces the first scan before the annual plan without claiming active blocking.

Fresh Mobbin MCP references inspected:
- [Opal premium paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal subscription setup](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [Opal annual plan](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

This pass does not prove StoreKit sandbox purchase, restore, renewal, signed-device install, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone runtime sync.

Verification target: `swift Tools/StoreKit/VerifyPremiumBuyerValueSnapshotContract.swift`.

## 2026-06-20 Website Saved Site First Scan Calm

Status: **source/Mobbin copy guard added; physical runtime proof still blocked**.

Websites first scan now says `Distracting sites`, keeps the count badge single-line, hides starter lists after a site is saved, and uses calmer simulator language: `Saved. Use iPhone or Mac to block.` plus `Saved here` / `Use iPhone`. Saved rows simply say `Saved`. This removes a visible `1 ...` badge failure and reduces the saved-site screen to one job.

Fresh Mobbin MCP references inspected:
- [Opal setup/list](https://mobbin.com/screens/a1fc465a-9b0a-45fd-b485-085e395c63f1)
- [Opal permission gate](https://mobbin.com/screens/491d3329-d6ac-4b62-852e-cf7b5f292e0c)
- [Opal start setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp device row](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)

This pass does not prove real blocking, StoreKit purchase, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.

Fresh readiness on 2026-06-20 still says saved sites are ready but blocking is not: Xcode only exposes a free/personal Apple team, `security find-identity -v -p codesigning` returns `0 valid identities found`, the built Mac app/filter are ad-hoc signed with missing content-filter/App Group runtime entitlements, the macOS filter is not registered/listed, the iPhone is visible but unavailable, and iPhone Developer Mode is disabled.

Verification passed: `swift Tools/Sync/VerifyWebsiteSavedSiteFirstScanCalmContract.swift`, adjacent Websites first-viewport contracts, `git diff --check`, iOS simulator build, screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/websites-first-scan-simplification-20260620/ios-websites-after.png`, and final rebuilt screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/websites-saved-list-calm-20260620/iphone17-websites-final-latest.png`.

## 2026-06-20 Activity Protected Time Simplification

Status: **source/Mobbin copy guard added; physical runtime proof still blocked**.

Activity now opens as a simpler protected-time record: `Protected time`, `today` / `this week` / `sessions`, `No protected time yet`, and `Add one site or app, then start.` Mac/iPhone actions now say `Sync Mac and iPhone`, `Sign in to sync`, and `Open the other device`.

Fresh Mobbin MCP references inspected:
- [Opal activity](https://mobbin.com/screens/ba1e3583-96ab-4457-bf6d-66e8fd8ff073)
- [Opal progress](https://mobbin.com/screens/695d8aa7-6ef1-4bac-86cc-ec58f1f8a383)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp settings device rows](https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a)

This pass does not prove real blocking, StoreKit purchase, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync. Those still require signed-device QA.

Fresh verification passed: focused Activity contracts, final iPhone screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/activity-protected-time-simplification-20260620/ios-activity-final.png`, full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=293 fail=0`, `swift test --jobs 1` with 23 tests, `swift build -c release --jobs 1`, `git diff --check`, and `Tools/Release/build-xcode-from-temp-copy.sh --all`.

Fresh physical-readiness check still fails as expected: saved sites are ready, but blocking is not. The current blockers are a free/personal Apple team, no Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, unavailable iPhone services, and iPhone Developer Mode disabled.

## 2026-06-20 Mac Blocking Apple Account Gate

Status: **blocked; saved sites work, browser blocking does not**.

Fresh diagnostics now show the exact account-level blocker behind the `tinder.com` screenshot: the project has team `28B2GM7V22`, but the local Xcode session only has a free Personal Team cache and no valid Apple Development signing identity. That can save/sync sites, but it cannot produce a signed Mac app plus Network Filter runtime that macOS will accept for Chrome/Safari blocking.

Fresh verification:
- `security find-identity -v -p codesigning` -> `0 valid identities found`
- `defaults read com.apple.dt.Xcode IDEProvisioningTeamByIdentifier` -> `Jason Lam (Personal Team) (28B2GM7V22, Personal Team, free)`
- `xcodebuild -scheme ReFocus -destination 'platform=macOS' -configuration Debug -allowProvisioningUpdates build` -> no account/provisioning profiles for `Zero.Re-Focus` and `Zero.Re-Focus.NetworkFilter`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` now reports `FAIL Apple Developer account` before certificate/profile/runtime checks.

Do not claim Chrome, Safari, Network Filter, StoreKit, Screen Time, or live Mac/iPhone blocking sync until a paid Apple Developer account with Network Extension enabled, an Apple Development certificate, signed profiles, iPhone Developer Mode, and one real browser-block check all pass.

## 2026-06-20 Mac Focus Plain Site Start Copy

Status: **source/Mobbin copy guard added; physical runtime proof still blocked**.

Mac Focus now uses friendlier site-first setup language: `Add distracting sites`, `Add sites`, and `Matched` instead of older `Add websites once`, `Add Sites`, and `Seen`. This improves the paid start path, but it does not prove Chrome, Safari, Screen Time, Network Filter, StoreKit, or live Mac/iPhone runtime sync.

Fresh Mobbin MCP references inspected:
- [Opal focus setup/start](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal focus setup state](https://mobbin.com/screens/6901a9f3-92a4-45bf-9388-baa9d403e373)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp linked-device row](https://mobbin.com/screens/b5e29574-b2a7-4b61-8fae-27ecae519dd0)

Verification target:
- `swift Tools/Release/VerifyMacFocusPlainSiteStartCopyContract.swift`

Physical readiness must still pass before claiming browser blocking or physical Mac/iPhone sync proof.

## 2026-06-20 Mac Website Blocking Root Cause Recheck

Status: **blocked; saved sites work, browser blocking does not**.

The `tinder.com` screenshot is expected with the current local runtime. The app has a saved site, but macOS will not accept the ReFocus Network Filter until the Mac app and embedded filter are signed by an Apple Development team with the content-filter and App Group entitlements.

Fresh verification:
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift`
- `swift Tools/Enforcement/VerifyWebsiteStartFocusRequiresLocalBlockerContract.swift`
- `swift Tools/Enforcement/VerifySavedWebsiteDoesNotPromiseBlockingContract.swift`
- `swift Tools/Enforcement/VerifyMacNetworkFilterRuntimeEntitlementPreflightContract.swift`
- `swift Tools/Enforcement/VerifyMacWebsiteRuntimeBlockingGateContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Current blockers:
- Xcode only has a free Personal Team cache; protected Network Filter signing needs a paid Apple Developer account with Network Extension enabled.
- No valid Apple Development signing identity is installed locally.
- Current Mac app/filter runtime is ad-hoc or missing TeamIdentifier.
- Signed app/filter blocking entitlements are missing from the runtime product.
- macOS PlugIn/System Extension state is not registered/listed.
- Physical iPhone is paired/visible but unavailable, with Developer Mode disabled and device services unavailable.

Do not claim Chrome, Safari, Screen Time, Network Filter, app blocking, or live Mac/iPhone blocking sync until this readiness check passes and one saved site is tested in a signed runtime.

## 2026-06-20 Website Check Visible Privacy Copy

Status: **source/Mobbin copy guard added; physical runtime proof still blocked**.

The visible Website List Check card now hides support fingerprints and says `Names hidden`, while the copied/shared report keeps the privacy-preserving fingerprint for troubleshooting. This improves trust and clarity, but it does not prove websites block.

Fresh Mobbin MCP references inspected:
- [Opal setup permission](https://mobbin.com/screens/d9e77656-3674-4a7b-8733-214baae75932)
- [Opal setup rows](https://mobbin.com/screens/1d0d89ab-2742-4247-a8ec-f6c04cb20d8d)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp linked-device rows](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)

Verification passed:
- `swift Tools/Sync/VerifyWebsitePolicyProofReportContract.swift`

Physical readiness still has to pass before claiming Chrome, Safari, Screen Time, Network Filter, or live Mac/iPhone runtime blocking.

## 2026-06-20 Settings Distracting Sites Setup Copy

Status: **source/Mobbin copy guard added; physical runtime proof still blocked**.

Settings, Connected Devices, setup sidebar, Blocks overview, and Focus preflight now use the same concrete object as onboarding and Premium: `distracting sites`. This makes the Mac/iPhone setup story easier to understand, but it does not prove that websites are currently blocked on either platform.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/5cb0f441-d4e6-4861-adfc-e1832a598fa1)
- [WhatsApp linked-device rows](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)
- [WhatsApp connected-device detail](https://mobbin.com/screens/ed94a202-7d25-4fb9-8433-c630dbfc15b0)
- [Opal settings setup](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)
- [Opal settings detail](https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978)

Verification passed for source/copy:
- `swift Tools/Release/VerifySettingsUtilityFirstViewportContract.swift`
- `swift Tools/Sync/VerifySettingsSavedSitesNoPrematureBlockingContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceLinkedSnapshotContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceFriendlyPairingContract.swift`
- `swift Tools/Release/VerifySettingsNextStepFirstViewportContract.swift`
- `swift Tools/Release/VerifyPrimaryTabFirstViewportContract.swift`
- `swift Tools/Release/VerifyBlockTogetherPaidPathPlainLanguageContract.swift`
- `swift Tools/Release/VerifyFocusStartSoftSetupContract.swift`
- `swift Tools/Sync/VerifyFocusStartSyncReadinessContract.swift`
- `swift Tools/Release/VerifyProtectionOverviewFirstViewportContract.swift`
- Full non-physical sweep: `VERIFY_SWEEP_NO_PHYSICAL total=292 fail=0`
- `git diff --check`
- `swift test --jobs 1` (23 tests, 0 failures)
- `swift build -c release --jobs 1`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Physical readiness check still fails with `Saved sites are ready. Blocking is not.` Current blockers: no valid Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, visible-but-unavailable iPhone services, and Developer Mode disabled. This pass does not prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone runtime sync.

## 2026-06-20 Premium Paywall Distracting Sites Value Copy

Status: **source/Mobbin copy guard added; physical runtime proof still blocked**.

Premium now sells the empty $99/year value as `Add distracting sites once. Use them on Mac and iPhone.` This improves paid clarity, but it does not mean blocking has been proven on either platform.

Fresh Mobbin MCP references inspected:
- [Opal subscription paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal paid setup detail](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [Opal annual plan](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9)
- [Opal yearly plan](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Focused verification passed:
- `swift Tools/StoreKit/VerifyPremiumAnnualValuePaywallContract.swift`
- `swift Tools/StoreKit/VerifyPaywallCalmFallbackDecisionContract.swift`
- `swift Tools/StoreKit/VerifyPaywallStoreKitFailureRecoveryContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSubscribeCTAContract.swift`
- `swift Tools/Release/VerifyPremiumPaywallValueContract.swift`
- `swift Tools/Release/VerifyBlockTogetherPaidPathPlainLanguageContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSetupHonestPolicyCopyContract.swift`
- `swift Tools/StoreKit/VerifySyncSignInActivationCockpitContract.swift`
- `swift Tools/StoreKit/VerifySyncSignInDeviceSetupCopyContract.swift`
- Full non-physical sweep: `VERIFY_SWEEP_NO_PHYSICAL total=292 fail=0`
- iOS and macOS temp-copy Xcode builds passed.

Physical readiness check: `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still reports `Saved sites are ready. Blocking is not.` This does not prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone runtime sync.

## 2026-06-20 Onboarding Site-First Value Copy

Status: **source/Mobbin copy guard added; physical runtime proof still blocked**.

The first-run onboarding now starts with the user's concrete object, `Add distracting sites`, then says `Use those sites on Mac and iPhone`. This makes the paid cross-device promise easier to understand without implying that app selections sync or that runtime blocking is already proven.

Fresh Mobbin MCP references inspected:
- [Opal setup prerequisite](https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918)
- [Opal permission setup](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390)
- [WhatsApp linked-device setup](https://mobbin.com/screens/aa96680a-12b9-4449-9a64-d8f4a162fba0)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification passed for source/copy:
- `swift Tools/Onboarding/VerifyOnboardingWebsiteFirstQuickAddContract.swift`
- `swift Tools/Onboarding/VerifyOnboardingActionHonestyContract.swift`
- `swift Tools/Onboarding/VerifyOnboardingSyncHonestPolicyCopyContract.swift`
- `swift Tools/Onboarding/VerifyOnboardingNoSoftExitContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSyncPreparedProofCopyContract.swift`
- Full non-physical sweep: `VERIFY_SWEEP_NO_PHYSICAL total=292 fail=0`
- iOS and macOS temp-copy Xcode builds passed.

Physical readiness check: `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still reports `Saved sites are ready. Blocking is not.` This does not prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone runtime sync.

## 2026-06-20 Physical Blocking Setup Gate

Current result: **blocked**.

Progress:
- Xcode iOS platform support: **passed**.
- Xcode development team: **passed** (`28B2GM7V22`).
- Jason's iPhone is visible but not available for deploy as `iPhone 15 Pro Max (iPhone16,2)` on iOS 26.5.

Remaining blockers:
- Apple Development signing identity: **failed** with `0 valid identities found`.
- Mac Network Filter runtime: **failed** because the current app/filter are ad-hoc signed, missing signed content-filter/App Group entitlements, and not registered with macOS.
- Physical iOS Developer Mode: **failed** because Developer Mode is disabled.
- CoreDevice tunnel is unavailable.
- DDI services are unavailable.

Fresh Mobbin MCP references inspected:
- [Opal permission setup](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390)
- [Opal setup action](https://mobbin.com/screens/e2c948f1-cd18-4012-ae50-e0e39a2382d9)
- [Opal setup requirement](https://mobbin.com/screens/f732f197-abbe-4e64-9966-e7b271050e72)

Verification:
- `swift Tools/Signing/SetDevelopmentTeam.swift --dry-run --auto`
- `swift Tools/Signing/SetDevelopmentTeam.swift --auto`
- `swift Tools/Release/VerifyDevelopmentTeamSetupHelperContract.swift`
- `swift Tools/Devices/VerifyPhysicalProofHandoffContract.swift`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift`

This still does not prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, StoreKit purchase, restore, or live Mac/iPhone runtime sync.

## 2026-06-20 Website Saved Sites Subtitle Truth

Status: **source/Mobbin copy guard added; physical runtime proof still blocked**.

The Websites saved-sites caption now avoids claiming both devices until the policy proof says both devices match. Before proof, it uses local/pending/failure copy such as `Saved on this Mac.`, `Saved on this iPhone.`, `Saving for iPhone.`, or `Saved sites stay here. Retry for iPhone.`

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp linked-device setup](https://mobbin.com/screens/aa96680a-12b9-4449-9a64-d8f4a162fba0)
- [Opal permission setup](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390)
- [Opal focus setup](https://mobbin.com/screens/93ea9332-6a17-4f88-973d-bdd4fd68cc6c)

Verification target:
- `swift Tools/Sync/VerifyWebsiteSavedSitesSubtitleTruthContract.swift`
- Full non-physical sweep: `VERIFY_SWEEP_NO_PHYSICAL total=292 fail=0`
- macOS temp-copy build: passed
- iOS temp-copy build: passed
- Fresh Mac runtime diagnostic: `NOT READY This build cannot block websites in Chrome/Safari yet.`

Fresh UI evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/website-saved-sites-subtitle-truth-20260620/mac-websites-subtitle-truth.png`

This does not prove Chrome drops saved domains or that iPhone Safari is blocked. Real proof still requires Apple signing, approved Network Filter entitlement, App Group entitlement, macOS filter acceptance, active Focus, and real browser navigation.

## 2026-06-20 Mac Blocking Runtime Truth Audit

Status: **real Mac browser blocking still blocked by signing/runtime prerequisites**.

The user's `tinder.com` screenshot is explained by runtime state, not domain matching. `tinder.com`, `www.tinder.com`, and subdomains are covered by the matcher, but the Network Filter provider intentionally allows traffic unless Focus is active and the signed Mac filter is accepted by macOS.

Fresh UI evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/website-blocking-not-active-20260620/mac-websites-saved-not-blocking.png`

Fresh runtime diagnostic:
- `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift /tmp/refocus-dd-temp-macos/Build/Products/Debug/ReFocus.app`
- Result: built app present, embedded `ReFocusNetworkFilter.appex` present, but app/filter developer signatures are ad-hoc, signed blocking entitlements are missing, macOS plug-in registration is not present, and System Extensions does not list the filter.

Real proof remains blocked until an Apple-signed macOS build has the content-filter provider entitlement and App Group entitlement on both the app and embedded filter, macOS accepts/registers the filter, Focus is active, and real Chrome/Safari navigation to a saved root domain and subdomain is observed dropping.

Verification target:
- `swift Tools/Release/VerifyMacBlockingRuntimeTruthContract.swift`

## 2026-06-20 Website Favicon Fallback Clarity

Status: **source/Mobbin visual guard added; physical runtime proof still blocked**.

Saved-site rows now fall back to a neutral website glyph instead of a random letter tile, the Mac add-site field has a readable explicit `website.com` placeholder, and normal setup rows no longer use warning color before a real sync failure or conflict exists.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal focus setup](https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf)
- [Opal blocker categories](https://mobbin.com/screens/42c77c83-ef4f-4b95-8cbe-176270918860)

Verification target:
- `swift Tools/Release/VerifyWebsiteFaviconFallbackClarityContract.swift`

This does not prove Chrome drops saved domains or that iPhone Safari is blocked. Real proof still requires Apple signing, approved Network Filter entitlement, App Group entitlement, macOS filter acceptance, active Focus, and real browser navigation.

## 2026-06-19 Website Add-First First Viewport

Status: **source/Mobbin first-viewport guard added; physical runtime proof still blocked**.

Shared Websites and Mac Websites now put the add-site field before the blocking/status row and keep header chips out of the first scan. This makes the saved-site flow read like a simple consumer app: add a site, then act on the one current state.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp linked-device rows](https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a)
- [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal focus setup rows](https://mobbin.com/screens/8001d3fd-d197-473b-a062-648fbf47aed8)

Verification targets:
- `swift Tools/Sync/VerifyWebsitePlainLanguageFirstViewportContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteBrowserStillOpensPlainStateContract.swift`

This does not prove Chrome drops saved domains. Real proof still requires Apple signing, approved Network Filter entitlement, App Group entitlement, macOS filter acceptance, active Focus, and real browser navigation.

## 2026-06-19 Connected Device Next-Step Icon Truth

Status: **source/Mobbin icon guard added; physical runtime proof still blocked**.

The paid sync handoff now uses action/literal icons for unfinished work: payment for Upgrade, this-device icon for setup, other-device icon for opening the other app, proof-run for checking sites, and the Focus timer for Start Focus. This prevents the setup row from looking complete before StoreKit, signed install, sync, and blocking are actually proven.

Fresh Mobbin MCP references inspected:
- [Opal settings rows](https://mobbin.com/screens/b7b9c91b-9252-4983-8e98-d5d294d47f9a)
- [WhatsApp linked-device rows](https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a)

Verification target:
- `swift Tools/Sync/VerifyConnectedDeviceNextStepIconTruthContract.swift`

This does not prove StoreKit purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-19 Chrome Still Opens Detail Trim

Status: **source/Mobbin copy guard added; physical runtime proof still blocked**.

Saved-site setup states now use the concrete browser outcome: `Chrome still opens.` Domain-specific saved-site copy still says Chrome will open the saved site until this Mac is set up. This makes the product more honest in the exact screenshot state where a saved `tinder.com` page was still reachable.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked-device rows](https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a)
- [Opal permission setup](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390)

Verification target:
- `swift Tools/Enforcement/VerifyChromeStillOpensDetailTrimContract.swift`

This does **not** prove Chrome drops saved domains. Real proof still requires Apple signing, approved Network Filter entitlement, App Group entitlement, macOS filter acceptance, active Focus, and real browser navigation.

## 2026-06-19 Connected Devices Linked Snapshot

Status: **source/Mobbin visual guard added; physical runtime proof still blocked**.

The Settings Mac+iPhone route now shows the relationship directly with `Saved sites`, `This Mac/iPhone`, and the other device in the first card. The title stays `Mac and iPhone`, empty-list copy says `Add sites once. They appear on Mac and iPhone.`, and visible setup details no longer use `Pair` / `Mac and iPhone pair`.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked-device rows](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal setup rows](https://mobbin.com/screens/0e07e3ed-753e-4593-8680-2de04517f4e2)

Verification target:
- `swift Tools/Sync/VerifyConnectedDeviceLinkedSnapshotContract.swift`

This does **not** prove StoreKit purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, real Chrome/Safari blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-19 Sync Sign-In Linked Device Snapshot

Status: **source/Mobbin visual guard added; StoreKit and physical runtime proof still blocked**.

The paid sync sign-in sheet now shows the paid relationship directly: `Saved sites`, `This Mac/iPhone`, and the other `Mac/iPhone`. It keeps the main value as `Same list on Mac and iPhone.`, gives the other-device instruction as `Open ReFocus there next.`, and avoids vague `Ready` copy.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/5cb0f441-d4e6-4861-adfc-e1832a598fa1)
- [Opal App Store subscription sheet](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810)

Verification target:
- `swift Tools/StoreKit/VerifySyncSignInLinkedDeviceSnapshotContract.swift`

This does not prove StoreKit sandbox purchase, Apple sign-in, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-19 Premium Setup Text First Action

Status: **source/Mobbin visual guard added; physical runtime proof still blocked**.

Premium setup now keeps its primary action text-first. The main button no longer shows decorative setup icons; it shows a spinner only while work is happening. The collapsed row says `What this sets up`, with deeper status icons only inside the collapsed checklist.

Fresh Mobbin MCP references inspected:
- [Opal setup permission](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390)
- [Opal setup action](https://mobbin.com/screens/e2c948f1-cd18-4012-ae50-e0e39a2382d9)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification target:
- `swift Tools/StoreKit/VerifyPremiumSetupTextFirstActionContract.swift`

This does not prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-19 Plain Setup Copy No Reliance

Status: **source/Mobbin setup-copy guard added; physical runtime proof still blocked**.

Premium, Settings, Websites, Focus, schedules, and onboarding now avoid `before relying` style copy in the main product files. The setup model is friendlier: same saved sites on Mac and iPhone, each device turns blocking on once, and deeper setup details are help-only.

Fresh Mobbin MCP references inspected:
- [Opal purchase-success setup](https://mobbin.com/screens/8215792c-f484-4a89-b5fe-b8d3fdabdd71)
- [Opal Screen Time setup](https://mobbin.com/screens/e43bb560-bf44-4567-a495-9861e59c635b)
- [WhatsApp linked devices](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)

Verification target:
- `swift Tools/Release/VerifyPlainSetupCopyNoRelianceContract.swift`

This does not prove StoreKit purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-19 Saved Here Retry Copy

Status: **source/Mobbin copy guard added; live cross-device proof still blocked**.

Focus, Settings, Websites, Mac Websites, and Mac Focus now keep retry copy honest: `Sites saved here`, `Saved here`, and `Retry` mean the local website list exists, while Mac or iPhone still needs to catch up. This is a copy and routing improvement only; it does not prove live Supabase sync, StoreKit purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, or Mac app termination.

Fresh Mobbin MCP references inspected:
- [Opal permission setup](https://mobbin.com/screens/93ea9332-6a17-4f88-973d-bdd4fd68cc6c)
- [Opal Screen Time access](https://mobbin.com/screens/e43bb560-bf44-4567-a495-9861e59c635b)
- [Opal Screen Time explanation](https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918)
- [Calm settings list](https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509)
- [Calm account settings](https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff)

Verification:
- `swift Tools/Sync/VerifySavedHereRetryCopyContract.swift`
- Focused start/sync contracts passed.
- Full non-physical sweep: `VERIFY_SWEEP_NO_PHYSICAL total=281 fail=0`
- `git diff --check`, SwiftPM tests/build, iPhone 17 simulator build, and unsigned macOS build passed.

Physical proof remains blocked by Apple signing/team/certificate setup, StoreKit sandbox QA, macOS Network Filter acceptance, available iPhone services, iPhone Developer Mode, active Focus, and real Chrome/Safari navigation.

## 2026-06-19 Sync Sign-In Simple Next Action

Status: **source/Mobbin paid-sync guard passed; StoreKit and physical runtime proof blocked**.

The paid Mac/iPhone sign-in sheet now keeps one plain next action. If saved sites already exist, the unpaid action says `Use your saved sites`; after sign-in, the sheet routes to set up this device, add the first site, open the other device, or start Focus. This is a copy/product-model improvement only; it does not prove StoreKit sandbox purchase, Apple sign-in, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal paid setup detail](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)

Verification target:
- `swift Tools/StoreKit/VerifySyncSignInSimpleNextActionContract.swift`
- `swift Tools/Release/VerifySameSavedSitesVocabularyContract.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- Full non-physical sweep: `VERIFY_SWEEP_NO_PHYSICAL total=279 fail=0`
- `git diff --check`
- `swift test --jobs 1` (23 tests, 0 failures)
- `swift build -c release --jobs 1`
- `Tools/Release/build-xcode-from-temp-copy.sh --macos`
- `Tools/Release/build-xcode-from-temp-copy.sh --ios`

Physical proof remains blocked by Apple signing/team/certificate setup, StoreKit sandbox QA, macOS Network Filter acceptance, available iPhone services, iPhone Developer Mode, active Focus, and real Chrome/Safari navigation. Latest Mac runtime and physical readiness checks fail because the current Mac app/filter are ad-hoc signed, missing content-filter/App Group runtime entitlements, not registered with macOS, 8 `DEVELOPMENT_TEAM` settings are empty, no valid Apple Development signing identity exists, Jason's iPhone is visible but unavailable, and Developer Mode is disabled. Latest handoff: `scratch/qa/physical-proof-handoff-20260619-200132/handoff.md`.

## 2026-06-19 Mac Apps Optional Saved Sites Copy

Status: **source/Mobbin onboarding copy guard passed; physical runtime proof blocked**.

Mac onboarding now keeps app blocking optional without confusing the saved-site promise: `Saved sites still work` and `Your saved sites stay on Mac and iPhone.` This is a copy/product-model improvement only; it does not prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

Fresh Mobbin MCP references inspected:
- [Opal setup checklist](https://mobbin.com/screens/0f1a011c-228d-4885-97bf-5fba181a5ff8)
- [Opal setup requirement](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [WhatsApp linked-device setup row](https://mobbin.com/screens/2b63d664-eed1-46b4-a87f-1dd662dcc492)

Verification target:
- `swift Tools/Onboarding/VerifyMacAppsOptionalSavedSitesCopyContract.swift`

Physical proof remains blocked by Apple signing/team/certificate setup, macOS Network Filter acceptance, available iPhone services, iPhone Developer Mode, active Focus, and real Chrome/Safari navigation.

## 2026-06-19 Premium Purchase Failure Plain Copy

Status: **source/Mobbin paid-path guard passed; StoreKit and physical runtime proof blocked**.

Premium purchase and restore failure copy is now plain in the visible UI, while raw Apple/System detail is kept only in support reports. This is a buyer-trust improvement only; it does not prove StoreKit sandbox purchase, restore, renewal, refund handling, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

Fresh Mobbin MCP references inspected:
- [Opal subscription checkout](https://mobbin.com/screens/b41b47ab-b6ba-4f21-9e45-14960b8df6b2)
- [Opal annual plan](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [WhatsApp linked-device setup](https://mobbin.com/screens/02ccc6e4-7831-4ebf-af0c-5c8e4e5e901a)

Verification target:
- `swift Tools/StoreKit/VerifyPremiumPurchaseFailurePlainCopyContract.swift`

Source verification passed the focused paid-path guard, full StoreKit sweep `STOREKIT_VERIFY total=38 fail=0`, full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=277 fail=0`, `git diff --check`, SwiftPM tests/build, and temp-copy Xcode builds for macOS and iOS.

Physical proof remains blocked by StoreKit sandbox purchase QA, Apple signing/team/certificate setup, macOS Network Filter acceptance, available iPhone services, iPhone Developer Mode, active Focus, and real Chrome/Safari navigation. Latest readiness run still says `Saved sites do not block yet.` and fails on empty `DEVELOPMENT_TEAM` settings, no valid Apple Development signing identity, ad-hoc Mac app/filter signatures, missing content-filter/App Group runtime entitlements, no macOS filter registration, and iPhone Developer Mode/DDI unavailable.

## 2026-06-19 Mac Websites Compact Linked Devices

Status: **source/Mobbin compile guard passed; physical runtime proof blocked**.

Native Mac Websites now defines its compact linked-device helper and keeps the compact copy honest: `saved on this Mac` until matched Mac/iPhone proof exists. This fixes a macOS Xcode compile failure found during final verification, but it does not prove Chrome/Safari blocking.

Fresh Mobbin MCP references inspected:
- [Opal setup status](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862)
- [WhatsApp unavailable linked device](https://mobbin.com/screens/8e235bbd-3136-4ac7-b6c1-3275af019e9c)

Verification target:
- `swift Tools/Enforcement/VerifyMacWebsitesCompactLinkedDevicesContract.swift`

Physical proof remains blocked until Apple signing/team/certificate setup, signed Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real Chrome/Safari navigation pass.

## 2026-06-19 Blocking Readiness Plain Status

Status: **source/Mobbin readiness guard passed; physical runtime proof blocked**.

The latest `tinder.com` screenshot still does not prove blocking. The local Mac can save the site, but the current physical readiness gate still needs Apple Development team/certificate setup, signed Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real Chrome/Safari navigation proof.

Fresh Mobbin MCP references inspected:
- [Opal setup status](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862)
- [WhatsApp unavailable linked device](https://mobbin.com/screens/8e235bbd-3136-4ac7-b6c1-3275af019e9c)

Verification target:
- `swift Tools/Devices/VerifyBlockingReadinessPlainStatusContract.swift`

Physical proof remains blocked until the signed Mac runtime diagnostic passes and a saved site is tested in Chrome and Safari during active Focus.

## 2026-06-19 Premium Value Strip Human Phrase

Status: **source/Mobbin copy guard passed; StoreKit and physical runtime proof blocked**.

The annual value strip now says `Websites on Mac and iPhone` and `Apps stay local`. This is a buyer-language improvement only; it does not prove StoreKit sandbox purchase, restore, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

Fresh Mobbin MCP references inspected:
- [Opal yearly subscription plan](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal subscription value](https://mobbin.com/screens/d0e1b80e-c7b5-4554-a5a8-72f3f592288d)
- [Opal subscription detail](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)

Verification targets:
- `swift Tools/StoreKit/VerifyPaywallCalmFallbackDecisionContract.swift`
- `swift Tools/StoreKit/VerifyPremiumPaywallPlainValueStripContract.swift`
- `swift Tools/StoreKit/VerifyPremiumAnnualValuePaywallContract.swift`
- `swift Tools/Release/VerifyBlockTogetherPaidPathPlainLanguageContract.swift`
- StoreKit/paywall sweep

Physical proof remains blocked by Apple signing/team/certificate setup, macOS Network Filter acceptance, available iPhone services, iPhone Developer Mode, and StoreKit sandbox purchase QA.

## 2026-06-19 Onboarding Saved-Sites Setup Copy

Status: **source/Mobbin copy guard passed; physical runtime proof blocked**.

First-run setup now says `Turn on this iPhone for saved sites.` and `Turn on this Mac for saved sites.` This is a wording simplification only; it does not prove Safari blocks saved sites, Chrome drops a domain, Screen Time shields apps, StoreKit works, or Mac/iPhone sync works on physical devices.

Fresh Mobbin MCP references inspected:
- [Opal account/setup flow](https://mobbin.com/flows/79ce4841-55da-4728-9ea4-29b3b162ba02)
- [Opal onboarding flow](https://mobbin.com/flows/7b6dc8e9-56e3-4db3-a898-cfdddc9b1e8a)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification targets:
- `swift Tools/Onboarding/VerifyOnboardingProofPreparedCopyContract.swift`
- `swift Tools/Onboarding/VerifyMacFirstSessionReadinessContract.swift`
- `swift Tools/Sync/VerifyStartPreflightPreparedCopyContract.swift`

Physical proof remains blocked by Apple signing/team/certificate setup, macOS Network Filter acceptance, available iPhone services, and iPhone Developer Mode.

## 2026-06-19 Mac Blocking Screenshot Follow-up

Status: **source/Mobbin copy guard passed; physical runtime proof blocked**.

The latest `tinder.com` screenshot still does not prove blocking because this Mac cannot run the Network Filter yet. The saved site row is legitimate, but Chrome will keep opening the site until a signed Mac app/filter is installed, macOS accepts the filter, and Focus is active.

Fresh Mobbin MCP references inspected:
- [Opal plain setup rows](https://mobbin.com/screens/d9e77656-3674-4a7b-8733-214baae75932)
- [Opal setup status rows](https://mobbin.com/screens/6215151d-719f-4bbf-9516-2bfb8e3e26be)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Source/copy hardening in this pass keeps schedule setup proof honest: `This Mac` is `Prepared`, not `Ready`, until live blocking has been proven. The related audit contracts now preserve the same plain setup language.

Latest source/build verification passed full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=271 fail=0`, `git diff --check`, `swift test --jobs 1` (23 tests, 0 failures), `swift build -c release --jobs 1`, iPhone 17 simulator build `/tmp/refocus-blocking-ios`, and unsigned macOS build `/tmp/refocus-blocking-macos`.

Fresh physical readiness remains blocked: `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` fails because the current Mac app and embedded filter are ad-hoc signed, missing content-filter/App Group runtime entitlements, and not registered with macOS. `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` also fails because 8 `DEVELOPMENT_TEAM` settings are empty, no valid Apple Development signing identity is installed, Mac Network Filter runtime is not ready, Jason's iPhone is visible but unavailable, and Developer Mode is disabled.

This does **not** prove Chrome drops `tinder.com`, Safari blocks saved sites, Screen Time shields selected apps, StoreKit purchase works, or Mac/iPhone live sync works on physical devices.

## 2026-06-19 Mac Schedule Accountability Enforcement Truth

Status: **source/Mobbin enforcement guard; physical runtime proof blocked**.

The latest `doesnt block?` check still fails physical readiness: this Mac build cannot block Chrome because the app/filter are ad-hoc signed, missing runtime content-filter/App Group entitlements, and not registered with macOS. The iPhone is visible but unavailable for physical install because Developer Mode is disabled and device services are unavailable.

Source hardening in this pass prevents a remaining false-active path: Mac schedules and accountability now wait for `enableFilterAndWait` before setting website enforcement active. They keep enforcement on only when macOS accepts the website filter or real local Mac app targets exist; otherwise they surface the Network Filter error and clear active website policy.

Fresh Mobbin MCP references inspected:
- [Opal setup prerequisite](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [WhatsApp device status](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f)

Verification targets:
- `swift Tools/Enforcement/VerifyMacWebsiteEnforcementTruthContract.swift`
- `swift Tools/Enforcement/VerifyMacWebsiteSessionGatedFilterContract.swift`
- `swift Tools/Enforcement/VerifyMacWebsiteRuntimeBlockingGateContract.swift`
- `swift Tools/Enforcement/VerifyMacNetworkFilterFocusActivationContract.swift`

Latest source/build verification for this pass also passed full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=268 fail=0`, `VerifyStatusLedgerFreshnessContract.swift`, `git diff --check`, `swift test --jobs 1` (23 tests, 0 failures), `swift build -c release --jobs 1`, iPhone 17 simulator build `/tmp/refocus-blocking-truth-ios`, and unsigned macOS build `/tmp/refocus-blocking-truth-macos`.

Fresh physical readiness remains blocked: `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` fails because the current Mac app and embedded filter are ad-hoc signed, missing content-filter/App Group runtime entitlements, and not registered with macOS. `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` also fails because 8 `DEVELOPMENT_TEAM` settings are empty, no valid Apple Development signing identity is installed, Mac Network Filter runtime is not ready, Jason's iPhone is visible but unavailable, and Developer Mode is disabled.

This does **not** prove Chrome drops `tinder.com`, Safari blocks saved sites, Screen Time shields selected apps, StoreKit purchase works, or Mac/iPhone live sync works on physical devices. Real proof still requires Apple team/signing/certificate setup, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser/device QA.

## 2026-06-19 Website Sign-In Mac And iPhone Language

Status: **source/Mobbin copy guard; physical runtime proof blocked**.

Website, Settings, onboarding, schedule, and Mac Focus sign-in copy now names `Mac and iPhone` directly instead of saying `both devices`.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal proof bullets](https://mobbin.com/screens/d0e1b80e-c7b5-4554-a5a8-72f3f592288d)

Verification target: `swift Tools/Sync/VerifyWebsiteSignInMacIPhoneLanguageContract.swift`.

This does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-19 Premium Annual Proof Mac And iPhone Language

Status: **source/Mobbin copy guard; physical runtime proof blocked**.

Annual paywall proof strips now say `Same sites on Mac and iPhone.` instead of `Same sites on both devices.` The local app boundary remains visible as `Apps stay private on each device.`

Fresh Mobbin MCP references inspected:
- [Opal proof bullets](https://mobbin.com/screens/d0e1b80e-c7b5-4554-a5a8-72f3f592288d)
- [Opal subscription value](https://mobbin.com/screens/20b51a55-d3a6-46d9-85a9-78eab06eaed9)

Verification target: `swift Tools/StoreKit/VerifyPremiumAnnualProofMacIPhoneLanguageContract.swift`.

Latest source verification for this pass also passed the focused annual proof guard, adjacent paid-path contracts, full StoreKit sweep `STOREKIT_VERIFY total=36 fail=0`, `VerifyStatusLedgerFreshnessContract.swift`, `git diff --check`, package tests, release build, full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=263 fail=0`, iPhone 17 simulator build, and unsigned macOS build.

Fresh physical readiness remains blocked: `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` fails on empty `DEVELOPMENT_TEAM`, no valid Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, unavailable iPhone services, and Developer Mode disabled. `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` also fails because the current Mac app and embedded filter are ad-hoc signed, missing content-filter/App Group runtime entitlements, and not registered with macOS.

This does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-19 Premium Active Empty Saved Sites Setup

Status: **source/Mobbin copy guard; physical runtime proof blocked**.

Active Premium empty setup now says the current device is `set up for saved sites` instead of implying saved sites already exist. The next action remains `Add websites`.

Fresh Mobbin MCP references inspected:
- [Opal empty block-list setup](https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf)
- [Opal empty selection next action](https://mobbin.com/screens/7538898e-cd79-44d5-b0a2-f70cd06ee68b)

Verification target: `swift Tools/StoreKit/VerifyPremiumActiveEmptySavedSitesSetupContract.swift`.

Latest source verification for this pass also passed the focused active Premium empty-state guard, adjacent paid/setup contracts, full StoreKit sweep `STOREKIT_VERIFY total=35 fail=0`, `VerifyStatusLedgerFreshnessContract.swift`, `git diff --check`, package tests, release build, full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=262 fail=0`, iPhone 17 simulator build, and unsigned macOS build.

Fresh physical readiness remains blocked: `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` fails on empty `DEVELOPMENT_TEAM`, no valid Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, unavailable iPhone services, and Developer Mode disabled. `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` also fails because the current Mac app and embedded filter are ad-hoc signed, missing content-filter/App Group runtime entitlements, and not registered with macOS.

This does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-19 Premium Active Mac And iPhone Promise

Status: **source/Mobbin copy guard; physical runtime proof blocked**.

Active Premium now names the paid sync model literally: `Use your saved sites on Mac and iPhone. Turn on blocking on each device.` The first post-purchase scan still keeps one setup/next action before support details.

Fresh Mobbin MCP references inspected:
- [stoic. premium activated](https://mobbin.com/screens/9281e4ca-debf-452b-9b59-76fff251a678)
- [Citizen premium setup complete](https://mobbin.com/screens/edadfa50-fe78-4053-b29e-68c955498e7b)
- [Deezer subscription confirmation](https://mobbin.com/screens/789bdd09-de9e-4782-81b7-d5699366d4cf)

Verification target: `swift Tools/StoreKit/VerifyPremiumActiveMacIPhonePromiseContract.swift`.

Latest source verification for this pass also passed the focused active Premium guard, adjacent paid/setup contracts, full StoreKit sweep `STOREKIT_VERIFY total=34 fail=0`, `VerifyStatusLedgerFreshnessContract.swift`, `git diff --check`, package tests, release build, full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=261 fail=0`, iPhone 17 simulator build, and unsigned macOS build.

Fresh physical readiness remains blocked: `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` fails on empty `DEVELOPMENT_TEAM`, no valid Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, unavailable iPhone services, and Developer Mode disabled. `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` also fails because the current Mac app and embedded filter are ad-hoc signed, missing content-filter/App Group runtime entitlements, and not registered with macOS.

This does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

## 2026-06-19 Same Saved Sites Vocabulary Reset

Status: **passed source/Mobbin vocabulary guard; physical runtime proof blocked**.

Visible app copy now avoids the old `One website list` abstraction across Blocks, Sync Sign-In, onboarding, Settings, Stats, Focus, Mac Focus, Websites, Mac Websites, and Schedules. The app says `Same saved sites`, `saved sites`, and `Choose which sites to keep.` instead.

Fresh Mobbin MCP references inspected:
- [Opal setup permission](https://mobbin.com/screens/e2c948f1-cd18-4012-ae50-e0e39a2382d9)
- [Opal setup status](https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification target: `swift Tools/Release/VerifySameSavedSitesVocabularyContract.swift`.

Latest verification for this source pass also passed full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=257 fail=0`, `git diff --check`, package tests, release build, iPhone 17 simulator build, and unsigned macOS build.

This does **not** prove StoreKit purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync. Current physical proof remains blocked by Apple signing/team/certificate, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real browser navigation.

## Current Status

Command:

```bash
swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift
```

Current result: **blocked**.

Latest run on 2026-06-19 returns a bounded report instead of hanging. It still fails on empty `DEVELOPMENT_TEAM` settings, no valid Apple Development signing identity, macOS Network Filter runtime readiness, and Developer Mode disabled. The iPhone is now visible and paired as Jason's iPhone / iPhone 15 Pro Max, but Developer Mode is disabled and DDI services are unavailable. The Mac runtime row still reports that the DerivedData `ReFocus.app` and embedded `ReFocusNetworkFilter.appex` are ad-hoc signed, missing the content-filter/App Group runtime entitlements, and not registered with macOS. The run passes Xcode iOS SDK support and intentionally skips slower source/build refreshes because signing/device/Mac filter prerequisites already block physical proof. Simulator builds and renderer screenshots remain useful UI proof, but they do not prove real Screen Time shields, Safari Content Blocker enforcement, StoreKit sandbox purchase, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live two-device sync.

- Website Domain Matcher Single Source: **passed source/Mobbin/tests/contract update; physical Network Filter proof blocked** on 2026-06-19. The saved-site model, Safari Content Blocker rule builder, and Mac Network Filter provider now share the same matcher behavior for pasted URLs, numeric ports, credentials, wildcards, `www.`, trailing dots, root domains, and subdomains while preserving lookalike-domain safety. Fresh Mobbin MCP references inspected: [Opal blocked object rows](https://mobbin.com/screens/57df3f70-da5e-419e-8db6-f986762c73b2) and [Opal setup/list row](https://mobbin.com/screens/f260f975-64e7-4bda-9656-280d3813eb71). Guarded by `WebsiteDomainMatcherTests` and `VerifyWebsiteDomainNormalizationContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing/team/certificate, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Mac Website Enforcement Truth: **passed source/Mobbin/runtime contract update; signed runtime proof blocked** on 2026-06-19. Follow-up to `doesnt block?`: macOS enforcement no longer marks website Focus as enforcing before `enableFilterAndWait` succeeds. The runtime now computes requested website domains before the session-gated guard can hide them, keeps `isEnforcing` only when website filtering was accepted or real local Mac app targets exist, surfaces the Network Filter error, and clears active website policy when the filter fails without an app-blocking fallback. Fresh Mobbin MCP references inspected: [Opal setup prerequisite](https://mobbin.com/screens/76948985-3cad-4966-9c1c-5575abc656e0), [Opal setup action](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390), and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyMacWebsiteEnforcementTruthContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing/team/certificate, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Mac Network Filter UDP Coverage: **passed source/Mobbin/provider contract update; signed runtime proof blocked** on 2026-06-19. The current `doesnt block?` diagnosis still fails for runtime reasons: empty `DEVELOPMENT_TEAM`, `0 valid identities found`, ad-hoc app/filter signatures, missing content-filter/App Group runtime entitlements, and no macOS filter registration. Source hardening now applies outbound TCP and UDP filter rules in `ReFocusNetworkFilter`, so a signed build is not TCP-only when Chrome uses HTTP/3/QUIC. Fresh Mobbin MCP references inspected: [Opal setup permission](https://mobbin.com/screens/d9e77656-3674-4a7b-8733-214baae75932) and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyMacNetworkFilterProviderContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing/team/certificate, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Premium Setup Action Icon Truth: **passed source/Mobbin/focused contract update; physical runtime proof blocked** on 2026-06-19. Premium setup actions no longer use `checkmark.circle` before anything is complete: `Start Focus` uses the Focus `timer` cue, the setup handoff row uses `doc.on.clipboard` for copy/share setup steps, and Settings `Check sites` uses the action-style `proofRun` icon instead of the matched-sync checkmark. Fresh Mobbin MCP references inspected: [Opal setup permission](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390) and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyPaidSyncIconVocabularyContract.swift`, `VerifyPremiumSyncIconographyParityContract.swift`, `VerifyPremiumPostPurchaseHandoffReportContract.swift`, and `VerifyWebsiteSignInCopyContract.swift`. This pass does **not** prove StoreKit sandbox purchase, Chrome/Safari blocking, Screen Time shields, or live Mac/iPhone sync; real proof still requires Apple signing, approved Network Filter entitlement, Developer Mode, active Focus, and physical browser/device QA.

- Premium Diagnostic Icon And Fix Label: **passed source/Mobbin/focused contract update; physical runtime proof blocked** on 2026-06-19. Premium/Settings diagnostic rows now use the plain `wrench` diagnostic icon instead of a success-looking checkmark when Mac website blocking cannot run, and native Mac Websites scope chips say `Fix Mac` instead of `Fix`. Fresh Mobbin MCP references inspected: [Opal setup permission](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390) and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyPaidSyncIconVocabularyContract.swift` and `VerifyMacWebsiteBlockingImpossibleStateContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Website Conflict Waits For Blocking: **passed source/Mobbin/contract update; physical runtime proof blocked** on 2026-06-19. Websites no longer shows the lower `Choose which sites to keep` conflict panel while the local website blocker is unavailable. Shared Websites waits for `platformProtectionIsReady`; native Mac Websites waits for `networkManager.isEnabled`, keeping the first issue as `Fix Mac` or iPhone setup. Fresh Mobbin MCP references inspected: [Opal setup blocker](https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918), [Opal setup status](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862), and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyWebsitePolicyConflictResolutionContract.swift`. This pass does **not** prove Chrome drops `tinder.com`, Safari blocks saved sites, or live Mac/iPhone sync resolves; real proof still requires Apple signing, local blocker readiness, active Focus, and physical Mac/iPhone QA.

- Current Mac Websites Blocking Truth Snapshot: **passed runtime diagnosis/screenshot/contracts/build; signed runtime proof blocked** on 2026-06-19. Fresh render for the `doesnt block?` state shows `Saved. Chrome still opens.`, `Not blocking`, `Chrome not blocked`, `Fix Mac`, and saved `tinder.com` as `Not blocking on this Mac`. Screenshot evidence: `scratch/qa/blocking-truth-20260619/mac-websites-current.png`. Fresh Mobbin MCP references inspected and locally reviewed: [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2) and [Opal setup prerequisite](https://mobbin.com/screens/16db13e7-38bd-41f0-a0fc-efd605c9ff90). This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Website Not-Blocking Badge Visibility: **passed source/Mobbin/contract update; signed runtime proof blocked** on 2026-06-19. Shared Websites and native Mac Websites now show `Not blocking`, `Focus off`, or `Blocking` beside the saved-site count whenever sites exist, so `1 site` no longer reads like active browser blocking. Fresh Mobbin MCP references inspected: [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2) and [Opal app blocking rows](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3). Guarded by `VerifySavedWebsiteDoesNotPromiseBlockingContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Website Focus-Off Status Separation: **passed source/Mobbin/contracts/builds/full sweep; signed runtime proof blocked** on 2026-06-19. Saved website headers, manual receipts, preset receipts, and Mac Focus matched-site detail now say `Saved. Focus is off.`, `Added. Focus is off.`, and `Saved on both. Focus is off here.` instead of embedding `Start Focus to block` inside status copy. Fresh Mobbin MCP references inspected: [Opal setup blocker](https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918) and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Verification passed the focused website/Mac Focus copy contracts, full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=254 fail=0`, package tests/build, and the iPhone 17 simulator build. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Physical Proof Handoff Paste-Ready Command: **passed source/Mobbin/contract update; physical runtime proof blocked** on 2026-06-19. `RunPhysicalProofHandoff.swift` now prefers the xctrace hardware UDID for the generated `REFOCUS_PHYSICAL_IOS_DESTINATION` command, falls back to CoreDevice UUIDs only when needed, and fixes duplicate setup step numbering. Latest generated evidence folder: `scratch/qa/physical-proof-handoff-20260619-115520`; its next physical install command uses `platform=iOS,id=00008130-000A506C01D3803A`. Fresh Mobbin MCP references inspected: [Opal setup status](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862), [Opal permission setup](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390), and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyPhysicalProofHandoffContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, iPhone Developer Mode, active Focus, and real browser navigation.

- Website Manual Handoff Truth Title: **passed source/Mobbin/contract update; signed runtime proof blocked** on 2026-06-19. Follow-up to the live `doesnt block?` screenshot: shared Websites and native Mac Websites now title a newly added manual domain as `<domain> not blocking yet` when local website blocking is unavailable, `<domain> is blocking` during active enforcement, and `<domain> added` only for the saved/ready/non-active state. Fresh Mobbin MCP references inspected: [Opal setup action](https://mobbin.com/screens/8b78333e-ce77-41dc-8c42-24d31d9ae993), [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f), and [Opal setup state](https://mobbin.com/screens/5dae6b78-7ae1-4a1a-8304-67f568f32047). Guarded by `VerifyWebsiteManualAddHandoffContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; the Mac Network Filter runtime diagnostic still fails until Apple signing/team/runtime entitlements and macOS filter registration are fixed.

- Focus Schedule Clock Simplification: **passed source/Mobbin/contract update; physical runtime proof blocked** on 2026-06-19. The iOS Focus Schedule path no longer renders the circular 24-hour schedule clock overlay. It keeps schedule state in the main ring and uses rows/actions for selection and management, matching the Opal row-led references instead of a visual timeline widget. Fresh Mobbin MCP references inspected: [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f), [Opal setup detail](https://mobbin.com/screens/20d447c5-a8df-493b-b472-de1f0466c7f1), and [Opal focus setup rows](https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365). Guarded by `VerifyMacFocusScheduleDashboardContract.swift`. This pass does **not** prove real schedule shields, Safari blocking, macOS Network Filter blocking, or live Mac/iPhone sync.

- Blocking Audit Gate Refresh: **passed non-physical verifier sweep; physical runtime proof blocked** on 2026-06-19. Follow-up to the latest `doesnt block?` proof check: the stale verifier gates for Focus Start Safari setup, first-launch Add Blockers, and Runtime Proof Test Focus now match the current product truth. Saved sites must route through Add Blockers first, local blocker setup second, and only then Start Focus. Fresh Mobbin MCP references inspected and locally reviewed: [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f) and [Opal focus setup state](https://mobbin.com/screens/6901a9f3-92a4-45bf-9388-baa9d403e373). Verification passed `VerifyFocusStartSafariSetupGateContract.swift`, `VerifyFirstLaunchAddBlockersPrimaryContract.swift`, `VerifyRuntimeProofTestFocusContract.swift`, `git diff --check`, and the full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=254 fail=0`. The same physical readiness run still fails on empty `DEVELOPMENT_TEAM`, no Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, unavailable iPhone services, and Developer Mode disabled, so this pass does **not** prove Chrome/Safari blocking or real iPhone Screen Time shields.

- Focus Saved Sites Not Blocking State: **passed source/Mobbin/contracts/screenshot/builds; physical runtime proof blocked** on 2026-06-19, then simplified again on 2026-06-20. Focus avoids active-blocking language when saved sites exist but this local blocker is unavailable: selected sites stay visible, simulator-specific browser limits move into `Use iPhone` / `Simulator saves sites. iPhone blocks them.`, and the main action is `Use iPhone` instead of a generic setup label. Screenshot evidence: `scratch/qa/setup-truth-20260619/ios-focus-saved-site-safari-off-final3.png`, fresh sweep input `scratch/qa/current-goal-sweep-20260620/iphone17-focus.png`, and rebuilt after screenshot `scratch/qa/focus-start-simulator-calm-20260620/iphone17-focus-after.png`. Fresh Mobbin MCP references inspected: [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f), [Opal focus setup rows](https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365), [Opal active focus timer](https://mobbin.com/screens/fb8b2e36-3ddc-4750-a06a-74acc284eac0), and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Verification is guarded by the focused contracts and simulator/macOS builds. This pass does **not** prove Chrome drops `tinder.com` or Safari blocks saved sites; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, Safari Content Blocker enablement, active Focus, and real browser navigation.

- Website List Check Plain Language: **passed source/Mobbin/contracts/builds; signed runtime proof blocked** on 2026-06-19. Websites and Mac Websites now say `Focus off` instead of `Ready for Focus`, exported support text now says `ReFocus Website List Check`, `privacy-preserving list fingerprint`, and `Live blocking check`, and Settings/Schedule reports no longer use proof language for ordinary setup states. Fresh Mobbin MCP references inspected: [Opal setup action](https://mobbin.com/screens/7d462c63-7051-4f8c-98b0-8035ded1aefb), [Opal setup check](https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918), and [WhatsApp linked-device rows](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Verification passed focused contracts, full non-physical sweep, package build/test, and temp-copy iOS/macOS builds. This pass does **not** prove Chrome drops `tinder.com`; the physical gate still fails on Apple signing/team/certificate, Mac Network Filter runtime entitlements/registration, and iPhone Developer Mode.

- Onboarding Same-Sites Plain Language: **passed source/Mobbin/contract update; physical runtime proof blocked** on 2026-06-19. First-run Mac+iPhone setup now says `Use the same sites`, `Same saved sites`, `Save websites once. Use them on Mac and iPhone.`, `Apps stay on each device.`, and `Only this iPhone` / `Only this Mac` so the paid setup reads like a simple benefit instead of repeated setup jargon. Fresh Mobbin MCP references inspected: [Opal setup checklist](https://mobbin.com/screens/67d54a31-7d72-4715-9f8c-46fc3907be61), [Opal setup state](https://mobbin.com/screens/1d0d89ab-2742-4247-a8ec-f6c04cb20d8d), [WhatsApp linked-device detail](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f), and [WhatsApp linked-device setup](https://mobbin.com/screens/aa96680a-12b9-4449-9a64-d8f4a162fba0). Guarded by `VerifyOnboardingSyncHonestPolicyCopyContract.swift`. This pass does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

- App Selection Change Remove Simplicity: **passed source/Mobbin/contract update; physical Screen Time proof blocked** on 2026-06-19. The selected Screen Time target editor now says `Selected blockers`, uses `Deselect all`, keeps per-row `Remove`, and changes selected-state buttons to `Change` / `Change apps` with `Remove below` copy across Apps, Focus modes, quick blocker, and Schedule editing. Fresh Mobbin MCP references inspected: [Opal block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58), [Opal selected rows](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9), and [Opal Apps Blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3). This pass does **not** prove real iPhone Screen Time shields or native picker token behavior; signed physical iPhone QA remains blocked by signing and Developer Mode readiness.

- Website Blocking Plain Setup Language: **passed source/Mobbin/contract update; signed runtime proof blocked** on 2026-06-19. The saved-site blocking follow-up keeps the core diagnosis unchanged: a saved domain is not browser blocking until Mac blocking is set up and Focus is active. Websites, native Mac Websites, Mac Focus, Premium, Settings, schedule preflight, and timer-start refusal now keep saved-site state separate from real browser blocking, and sync failures say `Saved sites stay here. Your other device did not update yet.` Fresh Mobbin MCP references inspected: [Opal setup permission](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390) and [WhatsApp linked devices](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f). This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Mac Website Status Plain Label: **passed source/Mobbin/contract update; signed runtime proof blocked** on 2026-06-19. Settings now labels the Mac browser blocker as `Website blocking`, and the visible runtime status uses `Chrome not blocked` instead of `Needs Signed App`; detailed diagnostics still report the real signing/content-filter/App Group failures. Fresh Mobbin MCP references inspected: [Opal allow access](https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc), [Opal setup action](https://mobbin.com/screens/7d462c63-7051-4f8c-98b0-8035ded1aefb), [WhatsApp linked devices](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f), and [WhatsApp device row](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce). Guarded by `VerifyMacSignedAppPlainCopyContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Mac Chrome Not Blocked Plain State: **passed source/Mobbin/contract update; signed runtime proof blocked** on 2026-06-19. Direct follow-up to the saved `tinder.com` screenshot: Websites, native Mac Websites, Mac Focus, Settings, Premium, Schedule, and timer-start refusal now say `Chrome not blocked`, `Chrome still opens.`, and `Saved. Chrome still opens.` in the signed-build impossible state, while `Fix Mac` keeps the Apple signing/team details behind the action. Fresh Mobbin MCP references inspected: [Opal setup status](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862), [Opal allow access](https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc), [Opal setup action](https://mobbin.com/screens/7d462c63-7051-4f8c-98b0-8035ded1aefb), and [WhatsApp linked-device rows](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyMacSignedAppPlainCopyContract.swift`, `VerifyMacSignedAppFirstActionConsistencyContract.swift`, and `VerifyMacWebsiteBlockingImpossibleStateContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Schedule Mac Fix Action Trim: **passed source/Mobbin/contract update; signed runtime proof blocked** on 2026-06-19. Schedule refusals now use the same short `Fix Mac` action as Websites, Mac Focus, Settings, and Premium when a Mac website schedule cannot block Chrome yet; the detail now says `Chrome still opens.` Fresh Mobbin MCP references inspected: [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f), [Opal setup action](https://mobbin.com/screens/8b78333e-ce77-41dc-8c42-24d31d9ae993), and [Opal setup state](https://mobbin.com/screens/8001d3fd-d197-473b-a062-648fbf47aed8). Guarded by `VerifyScheduleAutomaticPlatformReadinessContract.swift`. This pass does **not** prove scheduled Chrome blocking; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active schedule/Focus enforcement, and real browser navigation.

- Connected Devices First View Device Rows: **passed source/Mobbin/contract/iOS screenshot/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-19. The Connected Devices first card now shows concrete device strips for this device and the other Mac/iPhone before the main action, while the detailed rows, setup handoff, and proof summary remain behind `How it works`. Screenshot evidence: `scratch/qa/connected-device-first-rows-20260619/ios-connected-devices.png`. Fresh Mobbin MCP references inspected: [WhatsApp linked devices](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f), [WhatsApp linked-device rows](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2), [WhatsApp device row](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce), [Opal setup state](https://mobbin.com/screens/f260f975-64e7-4bda-9656-280d3813eb71), [Opal annual setup context](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9), and [Opal setup action](https://mobbin.com/screens/e2c948f1-cd18-4012-ae50-e0e39a2382d9). Guarded by `VerifyConnectedDeviceFirstViewportDeviceRowsContract.swift`. This pass does **not** prove StoreKit purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

- Premium Proof-Line Icon Restraint: **passed source/Mobbin/contract/screenshot update; StoreKit and physical runtime proof blocked** on 2026-06-19. Premium plan proof lines now use tiny neutral dot markers instead of three SF Symbol metaphors, keeping the Annual card and Subscribe action visually dominant while preserving `Save websites once for Mac and iPhone.`, `Apps stay separate on each device.`, and `Apple checkout. Restore anytime.` Fresh Mobbin MCP references inspected: [Opal yearly subscription plan](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d) and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Screenshot evidence: `scratch/qa/premium-proof-line-icon-restraint-20260619/ios-paywall-unpaid.png`. Guarded by `VerifyPremiumProofLineIconRestraintContract.swift`. This pass does **not** prove StoreKit sandbox purchase, restore, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

- Websites Fix Mac Setup Handoff: **passed source/Mobbin/contract update; signed runtime proof blocked** on 2026-06-19. Shared Websites and native Mac Websites now copy the `ReFocus Mac Blocking Setup` handoff before opening Protection diagnostics when `Fix Mac` is tapped in the impossible signed-build state. Visible copy changes to `Steps copied. Chrome will keep opening sites until this Mac is fixed.` after the handoff is copied. Fresh Mobbin MCP references inspected: [Opal setup prerequisite](https://mobbin.com/screens/67d54a31-7d72-4715-9f8c-46fc3907be61), [Opal setup status](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862), and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyWebsitesFixMacCopiesSetupHandoffContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Paid Sync Icon Vocabulary: **passed source/Mobbin/contract update; physical runtime proof blocked** on 2026-06-19. Website-list/policy marks now use `list.bullet.rectangle` instead of a generic `globe` across setup, Websites, Premium, Focus preflight, Settings, Schedule editing, and session review; `globe` remains only for actual favicon/browser fallback. Proof-run actions now use `play.circle` instead of a completed-check symbol. Fresh Mobbin MCP references inspected: [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f) and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyPaidSyncIconVocabularyContract.swift`. This pass does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

- Premium Fix Mac One-Tap Handoff: **passed source/Mobbin/contract update; signed runtime proof blocked** on 2026-06-19. Active Premium setup now copies the `ReFocus Mac Blocking Setup` handoff before routing to Protection diagnostics when saved sites exist but this Mac cannot run the website blocker. Visible copy stays plain: `This copy can save websites, but Chrome will keep opening them.` Fresh Mobbin MCP reference inspected: [Opal setup prerequisite](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390). Guarded by `VerifyPremiumProtectionHandoffContract.swift`. This pass does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

- Mac Signed Build Fix Handoff: **passed source/Mobbin/contracts/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-19. `Fix Mac` now copies a `ReFocus Mac Blocking Setup` handoff instead of retrying the Network Filter enable path when this Mac copy is not signed for website blocking. The copied handoff includes Apple Development certificate/team steps and `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready`; the visible Settings detail then says `Steps copied. This copy can save websites, but Chrome will keep opening them until a signed build is installed.` Fresh Mobbin MCP references inspected: [Opal setup prerequisite](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862), [Opal setup requirement](https://mobbin.com/screens/f732f197-abbe-4e64-9966-e7b271050e72), [Opal blocking setup](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390), [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2), [WhatsApp device status](https://mobbin.com/screens/2b63d664-eed1-46b4-a87f-1dd662dcc492), and [WhatsApp linked-device help](https://mobbin.com/screens/8e235bbd-3136-4ac7-b6c1-3275af019e9c). Verification passed `VerifyMacSignedBuildFixCopiesHandoffContract.swift`, adjacent Mac/diagnostics contracts, `VerifyStatusLedgerFreshnessContract.swift`, `git diff --check`, package tests/build, temp-copy iOS simulator build, and temp-copy macOS build. The latest `VerifyPhysicalDeviceReadiness.swift` still fails on empty `DEVELOPMENT_TEAM`, no Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, and iPhone Developer Mode disabled. This pass does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

- Premium Mac And iPhone Headline: **passed source/Mobbin/contracts/iOS build/macOS build/full sweep verification; StoreKit and physical runtime proof blocked** on 2026-06-19. The paid path now names the subscription outcome directly: `Use your saved sites on Mac and iPhone`, `One website list for Mac and iPhone`, and `Websites work on Mac and iPhone. Apps stay local.` Fresh Mobbin MCP references inspected: [Opal yearly subscription plan](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d), [Opal subscription detail](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a), [Opal premium paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518), [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2), [WhatsApp link-device setup](https://mobbin.com/screens/3049a86b-11a7-4f97-abbe-b84ae4318006), and [WhatsApp device detail](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f). Verification passed the focused Premium/StoreKit/paid-path contract set, adjacent Subscribe/StoreKit/sign-in saved-site contracts, `VerifyStatusLedgerFreshnessContract.swift`, stale-copy scan, `git diff --check`, full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=243 fail=0`, `swift test --jobs 1` (18 tests, 0 failures), `swift build -c release --jobs 1`, temp-copy iOS simulator build, and temp-copy macOS build. The latest `VerifyPhysicalDeviceReadiness.swift` run still fails on empty `DEVELOPMENT_TEAM`, no Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, and visible-but-unavailable iPhone with Developer Mode disabled. This pass does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

- Connected Devices Detail Simplification: **passed source/Mobbin/contracts/iOS build/macOS build/full sweep verification; physical runtime proof blocked** on 2026-06-19. The Mac+iPhone detail drawer removes the repeated setup checklist and keeps rows, one handoff, and compact details. Visible detail copy now uses `Opened`, `Saved`, `Saving`, `Try again`, `No sites`, `Block check`, and `Needed` instead of `Seen`, raw sync status, `Empty`, `Blocking test`, and `Test needed`. Fresh Mobbin MCP references inspected: [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2), [WhatsApp device row](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce), [WhatsApp link-device setup](https://mobbin.com/screens/02ccc6e4-7831-4ebf-af0c-5c8e4e5e901a), [Opal setup prerequisite](https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918), and [Opal setup status](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862). Verification passed `VerifyConnectedDevicePairingProofContract.swift`, `VerifyConnectedDeviceFriendlyPairingContract.swift`, `VerifyConnectedDeviceRouteContract.swift`, `VerifyConnectedDevicePlainLanguageContract.swift`, `VerifySettingsFriendlyDetailsContract.swift`, `VerifyConnectedDevicePairingHandoffContract.swift`, full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=246 fail=0`, `swift test --jobs 1` (18 tests, 0 failures), `swift build -c release --jobs 1`, temp-copy iOS simulator build, temp-copy macOS build, and `git diff --check`. This pass does **not** prove StoreKit purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync; the latest physical readiness run still fails on Apple signing/team, Mac Network Filter runtime readiness, unavailable iPhone CoreDevice services, and Developer Mode disabled.

- Connected Device Friendly Actions: **passed source/Mobbin/contracts/builds verification; physical runtime proof blocked** on 2026-06-19. The connected-device handoff now shows the actual next action instead of `Do Next Step`, uses compact `Copy` and `Share` support buttons, and reduces setup to four plain Mac+iPhone lines. Fresh Mobbin MCP references inspected: [WhatsApp linked devices](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f), [WhatsApp linked-device row](https://mobbin.com/screens/b5e29574-b2a7-4b61-8fae-27ecae519dd0), [WhatsApp link-device setup](https://mobbin.com/screens/02ccc6e4-7831-4ebf-af0c-5c8e4e5e901a), [Opal setup prerequisite](https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918), and [Opal setup action](https://mobbin.com/screens/76948985-3cad-4966-9c1c-5575abc656e0). Verification passed `VerifyConnectedDevicePairingHandoffContract.swift`, adjacent connected-device/premium contracts, full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=246 fail=0`, `swift test --jobs 1`, `swift build -c release --jobs 1`, temp-copy iOS simulator build, temp-copy macOS build, and `git diff --check`. This pass does **not** prove StoreKit purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync; the latest physical readiness run still fails on Apple signing/team, Mac Network Filter runtime readiness, and iPhone Developer Mode disabled.

- Mac Website Signed Runtime Plain Failure: **passed source/Mobbin/contracts/builds verification; signed runtime proof blocked** on 2026-06-19. The latest `doesnt block?` check confirms the local blocker cannot work yet: `security find-identity -v -p codesigning` returns `0 valid identities found`, there are no local provisioning profiles, `DEVELOPMENT_TEAM` is empty, and `InspectMacNetworkFilterRuntime.swift --require-ready` reports ad-hoc app/filter signatures with missing content-filter/App Group runtime entitlements. Shared Websites and native Mac Websites now say `This copy can save sites, but Chrome will keep opening them.`; schedule-start refusal says `This copy can save sites, but Chrome will keep opening them.` Fresh Mobbin MCP references inspected: [Opal setup prerequisite](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390), [Opal setup action](https://mobbin.com/screens/7d462c63-7051-4f8c-98b0-8035ded1aefb), and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Verification passed `VerifyMacWebsiteSignedRuntimePlainFailureContract.swift`, adjacent Mac/schedule/start contracts, full non-physical sweep `VERIFY_SWEEP_NO_PHYSICAL total=246 fail=0`, package tests/build, temp-copy iOS simulator build, temp-copy macOS build, and `git diff --check`. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Mac Cannot Block Plain Setup: **passed source/Mobbin/focused contract update; signed runtime proof blocked** on 2026-06-19. Settings, Premium, start refusals, and the Network Extension user-facing error now avoid `Use signed Mac app` / `Signed app` as visible setup language and instead say `Mac cannot block yet`, `Cannot block`, `This copy can save websites, but Chrome will keep opening them.`, and `This Mac cannot block Chrome yet. Use Fix Mac in ReFocus.` Fresh Mobbin MCP references inspected: [Opal setup prerequisite](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862), [Opal allow access](https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc), and [Opal setup action](https://mobbin.com/screens/7d462c63-7051-4f8b-98b0-8035ded1aefb). Guarded by `VerifyMacCannotBlockPlainSetupContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Website Setup Icon Calm: **passed source/Mobbin/focused contract update; signed runtime proof blocked** on 2026-06-19 and simplified again on 2026-06-20. Normal setup now uses literal icons instead of warning triangles or the Safari compass: shield/checkmark-shield for iPhone setup states, Mac+iPhone only for the simulator handoff, shield for Mac setup, and wrench only for the impossible unsigned Mac state. Fresh Mobbin MCP references inspected: [Opal app list rows](https://mobbin.com/screens/62f0ad06-529a-445f-a927-a29d69baaa75), [Opal App Groups setup](https://mobbin.com/screens/d581a41f-e692-43c7-9c57-1cfb28982139), and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyWebsiteSetupIconCalmContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; the fresh Mac runtime diagnostic still fails because the current app/filter are ad-hoc signed, missing content-filter/App Group runtime entitlements, and not registered with macOS.

- Website Blocking Plain Readiness Copy: **passed source/Mobbin/enforcement contract update; signed runtime proof blocked** on 2026-06-19. Websites and Mac Focus now avoid the heavier signed-app wording on first-action surfaces and use `Saved only`, `iPhone not blocking`, `Mac not blocking`, `Mac cannot block yet`, `This copy can save sites, but Chrome will keep opening them.`, and `Turn on this Mac before testing a saved site.` Fresh Mobbin MCP references inspected: [Opal Screen Time permission](https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918), [Opal allow access](https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc), [Opal Face ID permission](https://mobbin.com/screens/e43bb560-bf44-4567-a495-9861e59c635b), and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). This pass does **not** prove Chrome drops `tinder.com`; the current keychain still has `0 valid identities`, and real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.

- Premium Annual Primary Choice: **passed source/Mobbin/focused contract update; StoreKit sandbox proof blocked** on 2026-06-19. Loaded StoreKit products now render Annual as the only full purchase card and keep Monthly as a compact `Monthly option` row, so the $99/year path is the clear buyer default instead of one equal button among several. Fresh Mobbin MCP references inspected: [Opal yearly subscription plan](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d), [Opal subscription paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518), [Opal annual plan](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9), and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyPremiumPaywallValueContract.swift` and `VerifyPremiumSavedSitesContextPaywallContract.swift`. This pass does **not** prove StoreKit sandbox purchase, restore, renewal, refunds, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone sync.
- Website Blocking State Badge: **passed source/Mobbin/focused contract update; signed Network Filter runtime proof blocked** on 2026-06-19. The latest `tinder.com` diagnostic still fails: current DerivedData app/filter are ad-hoc signed, missing content-filter/App Group runtime entitlements, unregistered with macOS, and this keychain has `0 valid identities`. Shared Websites and Mac Websites now show a plain `Not blocking` / `Focus off` / `Blocking` badge beside the saved-site count so `1 site` is never mistaken for active browser blocking. Fresh Mobbin MCP references inspected: [Opal setup prerequisite](https://mobbin.com/screens/7d462c63-7051-4f8c-98b0-8035ded1aefb) and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifySavedWebsiteDoesNotPromiseBlockingContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; real proof still requires Apple signing, approved Network Filter entitlement, macOS filter acceptance, active Focus, and real browser navigation.
- StoreKit Product Metadata Plain Promise: **passed source/Mobbin/focused contract update; StoreKit sandbox proof blocked** on 2026-06-19. Local StoreKit annual/monthly descriptions now sell `One website list for Mac and iPhone.` instead of bundling schedules/session-lock language into the Apple purchase sheet. Fresh Mobbin MCP references inspected: [Opal yearly plan](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810), [Opal subscription paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518), and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyStoreKitConfig.swift`. This does **not** prove App Store Connect product metadata, sandbox purchase, restore, renewal, refunds, signed-device blocking, or live Mac/iPhone sync.
- Mac Signed App First Action Consistency: **passed source/Mobbin/focused contract update; signed Network Filter runtime proof blocked** on 2026-06-19. Websites and Mac Focus now use `Use signed Mac app` instead of `Install signed app` for the signed-build prerequisite, keep `Fix Mac` as the single action, and continue to say `This app can save sites, but it cannot block Chrome yet.` Fresh Mobbin MCP references inspected: [Opal setup check](https://mobbin.com/screens/67d54a31-7d72-4715-9f8c-46fc3907be61), [Opal setup status](https://mobbin.com/screens/491d3329-d6ac-4b62-852e-cf7b5f292e0c), [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2), and [WhatsApp link-device setup](https://mobbin.com/screens/e51aa830-b8ac-4e53-8638-3ca2688b771e). Guarded by `VerifyMacSignedAppFirstActionConsistencyContract.swift`. This pass does **not** prove Chrome blocking; the current runtime still fails on Apple signing, content-filter/App Group entitlements, macOS filter acceptance, and real browser navigation.
- Sync Sign-In Saved Sites Context: **passed source/Mobbin/focused contract update; StoreKit and physical sync proof blocked** on 2026-06-18. Sync sign-in now mirrors the saved-site object through the paid setup path: `Use your saved sites on Mac and iPhone`, `$99/year keeps your 2 saved sites on Mac and iPhone.`, `Use your 2 saved sites here.`, and `Open ReFocus on iPhone. Your 2 saved sites will show up there.` Fresh Mobbin MCP references inspected: [Opal subscription sheet](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810), [Opal annual plan](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9), and [WhatsApp linked devices](https://mobbin.com/screens/5cb0f441-d4e6-4861-adfc-e1832a598fa1). Guarded by `VerifySyncSignInSavedSitesContextContract.swift`. This pass does **not** prove StoreKit sandbox purchase, Apple sign-in, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone website sync.
- iOS App Deselect Plain Action: **passed source/Mobbin/focused contract update; physical Screen Time token proof blocked** on 2026-06-18 and superseded by the 2026-06-19 simplicity pass. The main Apps card now says `Change` after targets are selected, explains `Tap a row below to remove.`, and keeps grouped `Selected blockers` rows with per-token `Remove` plus inline `Deselect all` across global Apps, focus modes, quick block editing, and schedules. Fresh Mobbin MCP references inspected: [Opal Apps Blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3), [Opal app selection rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7), [Opal Blocking Mode](https://mobbin.com/screens/92871f73-1047-4f0e-ae6b-853dc92bd80c), and [Opal Apps Blocked categories](https://mobbin.com/screens/e31b694f-e53b-4a35-b0e0-0a12cecaa8ac). Guarded by `VerifyAppSelectionDeselectAffordanceContract.swift`. This pass does **not** prove real iPhone Screen Time shields or native picker token behavior; signed physical iPhone QA remains blocked by signing/device readiness.
- Mac Website Blocking Impossible State: **passed source/Mobbin/focused contract update; signed Network Filter runtime proof blocked** on 2026-06-18. Mac Websites now treats the current ad-hoc signed build as an impossible blocking state: signed-build failures say `Use signed Mac app`, explain `This app can save sites, but it cannot block Chrome yet.`, and route to `Fix Mac` in the single global action row instead of a generic `Turn on` button. Saved website rows stay informational until blocking is active, then expose `Try site`. Fresh Mobbin MCP reference inspected: [Opal permission/setup](https://mobbin.com/screens/0e07e3ed-753e-4593-8680-2de04517f4e2). Guarded by `VerifyMacWebsiteBlockingImpossibleStateContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; the current runtime diagnostic still fails on ad-hoc signing, missing content-filter/App Group entitlements, and missing macOS filter registration.
- Premium Active Saved Sites Setup Card: **passed source/Mobbin/focused contract update; StoreKit and physical runtime proof blocked** on 2026-06-18. Active Premium now mirrors the paid saved-site object after purchase: completed setup shows `2 saved sites` and `Use this list on Mac and iPhone.` before the single next action. Fresh Mobbin MCP references inspected: [Opal post-purchase setup](https://mobbin.com/screens/37016f85-5aa3-42d7-982b-454b97668360) and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyPremiumActiveSavedSitesSetupCardContract.swift`. This pass does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.
- Premium Saved Sites Context Paywall: **passed source/Mobbin/focused contract update; StoreKit and physical runtime proof blocked** on 2026-06-18. Unpaid Premium now uses the saved-site count as the paid value moment: `Use your saved sites on Mac and iPhone`, `$99/year keeps your 2 saved sites on Mac and iPhone.`, annual row `Use your 2 saved sites on Mac and iPhone.`, and proof line `Keep your 2 saved sites on Mac and iPhone.` Fresh Mobbin MCP references inspected: [Opal setup-aware subscription paywall](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810), [Opal annual plan](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7f8bcd4e9a64), and [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2). Guarded by `VerifyPremiumSavedSitesContextPaywallContract.swift`. This pass does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.
- Onboarding Website First Quick Add: **passed source/Mobbin/focused contract update; physical runtime proof blocked** on 2026-06-18. First-run onboarding now starts with `Add sites once` and capped `Quick add` starter lists on both iOS and macOS. `Add Websites` still opens Websites when no site is saved, and the primary action becomes `Continue` after a starter list is saved. Fresh Mobbin MCP flows inspected: [Opal starting a timer](https://mobbin.com/flows/b9e9caad-df96-47a8-9477-51ded4b72d37), [Opal starting a session](https://mobbin.com/flows/62610278-84d2-49b6-a69d-8db452434530), and [WhatsApp linking a device](https://mobbin.com/flows/68f4feef-9d10-4a55-bee2-e907a859ca4e). Guarded by `VerifyOnboardingWebsiteFirstQuickAddContract.swift`. This pass does not prove Safari, Chrome, StoreKit, or live Mac/iPhone sync; signed physical runtime QA remains required.
- Saved Website Does Not Promise Blocking: **passed source/Mobbin/focused contract update; signed Network Filter runtime proof blocked** on 2026-06-18. The live `tinder.com` state is now treated as a product promise bug: saved sites say `Saved, not blocking on this Mac yet.`, `Chrome will still open saved sites until this Mac is on.`, `Not blocking on this Mac`, and `Not blocking now` until Mac blocking and Focus enforcement are actually active. Fresh Mobbin MCP references inspected: [Truecaller permission setup](https://mobbin.com/screens/dbeae924-9c68-493c-8d1d-aa8a7594c14a) and [Opal focus session setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f). Guarded by `VerifySavedWebsiteDoesNotPromiseBlockingContract.swift`. This pass does **not** prove Chrome drops `tinder.com`; the current local runtime still fails signing, content-filter/App Group entitlement, macOS registration, active-Focus, and real-browser validation.
- Premium Permission Device State Copy: **passed source/Mobbin/contracts/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-18. Premium setup permission rows now use `Allowed` instead of `Ready`, and Settings device setup now says `Devices`, `Opened`, and `Set up` instead of `Linked devices`, `Linked`, or `Ready`. Fresh Mobbin MCP references inspected: [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2), [WhatsApp linked-device setup](https://mobbin.com/screens/e51aa830-b8ac-4e53-8638-3ca2688b771e), [Opal Screen Time approved](https://mobbin.com/screens/ab969a7a-94bb-40b4-b41b-b86754ddad1f), and [Opal Screen Time setup](https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc). Guarded by `VerifyPremiumPermissionDeviceStateCopyContract.swift`; temp-copy app-target builds passed for iOS and macOS. This pass does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Mac Signed App Plain Copy: **passed source/Mobbin/focused contract update; signed Network Filter runtime proof blocked** on 2026-06-18. The signed-app Mac website state now says `Use signed Mac app`, `This app can save sites, but it cannot block Chrome yet.`, `Saved, but this app cannot block Chrome yet.`, and `Fix Mac` across Websites, Mac Focus, Settings, and Premium setup. Fresh Mobbin MCP references inspected: [Opal permission setup](https://mobbin.com/screens/e2c948f1-cd18-4012-ae50-e0e39a2382d9), [Opal app lists](https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f), and [Opal list setup](https://mobbin.com/screens/d9e77656-3674-4a7b-8733-214baae75932). Guarded by `VerifyMacSignedAppPlainCopyContract.swift`. This pass does **not** prove Chrome blocking; the current runtime still fails on Apple signing, content-filter/App Group entitlements, macOS filter acceptance, and real browser navigation.
- Connected Device Plain Language: **passed source/Mobbin/focused contract update; physical runtime proof blocked** on 2026-06-18. Connected Devices now explains the paid Mac+iPhone setup as `Both apps opened`, `This app is set up`, `Set up` / `Add`, and final action `Start Focus` instead of `Devices linked`, `This Mac is linked`, or another `Check Blocking` step. Fresh Mobbin MCP references inspected: [WhatsApp linked devices](https://mobbin.com/screens/5cb0f441-d4e6-4861-adfc-e1832a598fa1) and [Opal permission setup](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862). Guarded by `VerifyConnectedDevicePlainLanguageContract.swift`. This pass does **not** prove StoreKit purchase, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync; signed physical runtime QA remains required.
- Website Plain Device State: **passed source/Mobbin/focused contract update; physical runtime proof blocked** on 2026-06-18. iOS and macOS Websites now say the other app was `Opened` instead of `Linked`, and iOS latest-check chips say `Matched` instead of `Ready` when saved site lists match. Fresh Mobbin MCP references inspected: [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2) and [Opal setup status](https://mobbin.com/screens/491d3329-d6ac-4b62-852e-cf7b5f292e0c). Guarded by `VerifyWebsitePlainDeviceStateContract.swift`. This pass does **not** prove Chrome/Safari drops a blocked domain; signed Mac/iPhone runtime QA remains required.
- Website Saved State First Viewport: **passed source/Mobbin/contracts/build/snapshot verification; physical browser proof blocked** on 2026-06-18. Websites now puts the blocking-state row before the add-site editor once sites exist, and the header subtitle says whether saved sites are not blocking yet, cannot block on the current Mac build, or are blocking during Focus. Fresh Mobbin MCP references inspected: Opal focus setup and WhatsApp linked devices. Verification passed `VerifyWebsiteSavedStateFirstViewportContract.swift`, adjacent Websites order/copy contracts, status-ledger freshness, package tests/build, full non-physical sweep, temp-copy iOS/macOS app builds, and macOS snapshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/website-saved-state-first-20260618/mac-websites-saved-state-first.png`. This pass does **not** prove Chrome/Safari drops a blocked domain; the current Mac runtime diagnostic still fails on ad-hoc signing, missing content-filter/App Group entitlements, and no macOS filter registration.
- iOS Simulator Website Blocking Truth: **passed source/Mobbin/focused contract update; physical browser proof blocked** on 2026-06-18 and simplified again on 2026-06-23. The `doesnt block?` screenshot is explained by the running process: iOS Simulator ReFocus cannot block Mac Chrome. Websites now detects simulator builds, labels the preview as `This app`, says `Saved here`, and shows `Use iPhone or Mac` with the signed Mac/iPhone route instead of opening iOS Settings. Fresh Mobbin MCP reference inspected: [Opal setup permission](https://mobbin.com/screens/16db13e7-38bd-41f0-a0fc-efd605c9ff90). Guarded by `VerifyWebsiteSimulatorBlockingTruthContract.swift`. This pass does **not** prove Chrome/Safari drops a blocked domain; real blocking still requires signed native Mac/iPhone runtime setup and a real browser test.
- Trusted Accountability Simplicity: **passed source/Mobbin contract update; physical runtime proof blocked** on 2026-06-18. Social/accountability now presents trusted protection, not a social network: iOS `FriendsView` is `Trusted people`, iOS family setup is `Family locks`, macOS tabs are `People` and `Family locks`, friend rows no longer show first-scan streak metrics, and sign-in/invite copy is private and plain. Fresh Mobbin MCP references inspected: WhatsApp contact rows and Opal accountability/focus. Guarded by `VerifyTrustedAccountabilitySimplicityContract.swift` and the updated competitive-social deprecation guard. This pass does **not** prove trusted locks actually enforce blocking on signed devices; it keeps the visible accountability surface aligned with the paid blocker promise.
- Physical Handoff Mac Runtime Evidence: **integrated into the handoff; runtime still blocked** on 2026-06-18. `RunPhysicalProofHandoff.swift` now writes `mac-network-filter-runtime.txt` beside `readiness-output.txt` and `handoff.md`, prints the diagnostic path, and adds a `Mac Website Blocking Runtime` section with the exact command `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready`. Fresh Mobbin MCP reference inspected: Opal permission setup, where missing Screen Time access is the primary prerequisite before the blocker can be trusted. This pass does **not** prove Chrome/Safari blocking; it preserves the evidence needed before anyone can claim the signed Mac runtime blocks websites.
- Physical Readiness Mac Runtime Gate: **integrated into the main readiness command; runtime still blocked** on 2026-06-18. `VerifyPhysicalDeviceReadiness.swift` now runs `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready`, reports `macOS Network Filter runtime`, treats that row as a physical-proof prerequisite, and prints the Mac diagnostic before the iPhone install command in the required validation checklist. Verification passed `VerifyPhysicalReadinessBoundedRunnerContract.swift`, `VerifyPhysicalReadinessVerifierHardeningContract.swift`, `VerifyMacNetworkFilterRuntimeDiagnosticContract.swift`, status-ledger freshness, scoped `git diff --check`, non-physical verifier sweep `SUMMARY total=228 fail=0`, `swift test --jobs 1`, and `swift build -c release --jobs 1`; the readiness run at `/tmp/refocus-physical-readiness-mac-runtime-gate.log` failed as expected with the new Mac runtime row. This does **not** prove Chrome drops `tinder.com`; it prevents the release gate from missing the current Mac signing/entitlement blocker.
- Mac Network Filter Runtime Diagnostic: **failed on the current built Mac app; diagnostic added** on 2026-06-18. `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift` inspected `/Users/jasonlam/Library/Developer/Xcode/DerivedData/ReFocus-eovjkvmxosecuagamnyubgfvzfrv/Build/Products/Debug/ReFocus.app` and reported an ad-hoc app signature, missing app content-filter/App Group entitlements, an embedded but ad-hoc `ReFocusNetworkFilter.appex`, missing filter entitlements, no PlugIn registration, and no System Extensions listing. `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` exits 1 as expected. Verification passed `VerifyMacNetworkFilterRuntimeDiagnosticContract.swift`, adjacent Mac blocking gates, non-physical verifier sweep `SUMMARY total=228 fail=0`, `swift test --jobs 1`, and `swift build -c release --jobs 1`. This directly explains why Chrome still opens `tinder.com`: this build cannot block websites until Apple signing, the approved Network Filter entitlement, App Group entitlement, macOS filter acceptance, active Focus, and a real browser navigation are all verified.
- Onboarding Start Clarity: **passed source/Mobbin/focused contract update; physical runtime proof blocked** on 2026-06-18. First-run setup now says `Safari is on`, `Start a one-minute test.`, and `Start Focus, then try one saved site.` Mac/iPhone setup badges say `Seen` or `Set up` instead of `Linked` / `Link`. Fresh Mobbin MCP references inspected: Opal setup timeline and WhatsApp Linked Devices. This pass does **not** prove Safari, Screen Time, Network Filter, StoreKit, or live Mac/iPhone sync; it only keeps first-run copy honest before signed runtime QA.
- App Intent Dynamic Refusal Dialog: **passed focused contracts plus temp-copy macOS/iOS app-target builds; physical runtime proof blocked** on 2026-06-18. App Shortcut protected-start refusals now wrap dynamic setup text with `IntentDialog(stringLiteral:)`, so the Xcode AppIntents metadata pass can compile while still telling users why Focus did not start when Safari or Mac blocking is off. Fresh Mobbin MCP reference carried forward: Opal setup/start. This pass does **not** prove Chrome, Safari, Screen Time, Network Filter, StoreKit, or live Mac/iPhone sync; it only removes an app-target build blocker on the way to signed runtime QA.
- Saved Not Blocking Row Clarity: **passed source/Mobbin/contracts/build verification; physical browser proof blocked** on 2026-06-18. Saved website rows now say `Saved, not blocking yet` until local setup and Focus enforcement are actually active, then switch to `Blocking during Focus`. Fresh Mobbin MCP references inspected: Opal setup check and WhatsApp Linked Devices. Verification passed focused contracts, non-secret verifier sweep `SUMMARY total=225 fail=0`, `swift test --jobs 1`, `swift build -c release --jobs 1`, iOS simulator app-target build, and macOS app-target build. Live Supabase smoke was not run because `REFOCUS_SUPABASE_SERVICE_ROLE_KEY` is unavailable. This pass does **not** prove Chrome, Safari, or another browser dropped `tinder.com`; signing, Network Filter approval, System Settings acceptance, active Focus, and real browser navigation remain required.
- Mac Xcode Build Swift 6 Source Fix: **passed source contract update; signed runtime proof blocked** on 2026-06-18. The temp-copy macOS Xcode app build found Swift 6 source issues in timer/schedule readiness outside the website UI: snapshot refusal is now stored during main-actor construction, and ScheduleManager owns the website-domain normalization helper it calls. Guarded by `VerifyMacXcodeBuildSwift6SourceContract.swift`. This pass does **not** prove Chrome, Safari, Screen Time, StoreKit, Network Filter, or live sync; it only removes app-target source blockers before signed runtime testing.
- Mac Website One-Tap Blocking Start: **passed source/Mobbin/focused contract update; signed Network Filter runtime proof blocked** on 2026-06-18. Mac Websites now uses the primary saved-site action to turn on the Mac filter and continue into guarded Focus start after setup succeeds, instead of stopping at setup and leaving Chrome open unless the user finds a second action. Fresh Mobbin MCP reference inspected: Opal Focus Session setup. Guarded by `VerifyMacWebsiteOneTapBlockingStartContract.swift`. This pass does **not** prove Chrome, Safari, or another browser actually dropped `tinder.com`; that still requires Apple signing, the approved Network Filter entitlement, System Settings acceptance, active Focus, and real browser navigation.
- Mac Website Plain Connected Device Copy: **passed source/Mobbin/focused contract update; signed Network Filter runtime proof blocked** on 2026-06-18. Mac Websites setup now reads as a simple connected-device state: `This Mac is off`, `Install signed Mac app`, `Seen`, `Matched`, and `Sites are saved. Turn this Mac on before Focus can block them.` Fresh Mobbin MCP references inspected: WhatsApp Linked Devices and Opal Focus Session setup. This pass does **not** prove Chrome, Safari, or another browser actually dropped a blocked domain; that still requires a signed Mac app with Network Filter entitlement, System Settings acceptance, active Focus, and a real browser navigation.
- Blocks Website Matched Status Copy: **passed source/Mobbin/focused contract update; physical runtime proof blocked** on 2026-06-18. The Blocks tab Websites row now says `Matched` with `Same sites on Mac and iPhone.` instead of `Ready`, so it no longer implies active blocking just because the saved list matches. Fresh Mobbin MCP references inspected: WhatsApp settings/Linked Devices and Opal blocking setup. This pass does **not** prove Screen Time shields, Safari rules, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Mac Focus Exact Website Status Copy: **passed source/Mobbin/focused contract update; signed Network Filter runtime proof blocked** on 2026-06-18. Mac Focus now says `This Mac is on. Saved sites block during Focus.` and `Seen` for the paired iPhone saved-list state instead of vague `Ready` copy. Fresh Mobbin MCP references inspected: Opal Focus Session setup and WhatsApp Linked Devices. This pass does **not** prove Chrome, Safari, or another browser actually dropped a blocked domain; signed Mac Network Filter setup, active Focus, and real browser navigation are still required.

- Plain Mac Icon Rendering: **passed source/Mobbin/focused contract update; physical runtime proof blocked** on 2026-06-18. Mac Focus now uses one linked-device mark instead of stacked website/app icons, the brand sync mark is one native Mac+iPhone symbol, and routine setup rows avoid tinted icon tiles. Fresh Mobbin MCP references inspected: Opal plain row icons and WhatsApp monochrome linked-device rows. This pass does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Settings Plain Blocking Check: **passed source/Mobbin/focused contract update; physical runtime proof blocked** on 2026-06-18. Protection diagnostics now uses `LAST BLOCKING CHECK`, `Copy Check`, `Copy Test Checklist`, `Share Test Checklist`, `ReFocus Blocking Check`, and `ReFocus Blocking Test Checklist` instead of proof-attempt language. Fresh Mobbin MCP references inspected: Opal blocker setup/status, WhatsApp linked-device status, and Starlink diagnostic test-result screens. This pass does **not** prove real blocking; it makes the diagnostics path easier to understand while signed Mac/iPhone runtime QA remains blocked.
- Schedule Plain Test Record: **passed source/Mobbin/focused contract update; physical runtime proof blocked** on 2026-06-18. Schedule test results now use `Record ID`, `Test window`, `Physical check still needed`, `Copy Record`, `Share Record`, and `ReFocus Schedule Test Record` instead of receipt/proof wording. Fresh Mobbin MCP references inspected: Opal schedule/focus results, Todoist scheduled history, and WhatsApp status/device rows. This pass does **not** prove schedule shields, Safari blocking, Network Filter blocking, or live sync; those still require signed physical Mac/iPhone runtime QA.
- Activity Plain Value Record: **passed source/Mobbin/focused contract update; physical runtime proof blocked** on 2026-06-18. Activity and post-session Runtime Proof Test UI now use `BLOCKING TEST RECORD`, `Record ID`, `Test window`, `Physical check still needed`, `Copy Record`, and `Share Record` instead of proof-receipt language; weekly exports now say `Renewal value` and `Physical blocking check`. Fresh Mobbin MCP references inspected: Opal activity/progress, Todoist activity/history, and WhatsApp linked-device/status rows. This pass does **not** prove real blocking or sync; it keeps the signed Mac/iPhone caveat clearer while Apple signing/device readiness remains blocked.
- Mac Blocking Honest Failure Copy: **passed source/Mobbin/focused contract update; signed Network Filter runtime proof blocked** on 2026-06-18. The live `tinder.com` screenshot was explained by runtime evidence: the running Mac app at `/private/tmp/refocus-dd-temp-macos/Build/Products/Debug/ReFocus.app` is ad-hoc signed, has `TeamIdentifier=not set`, and has no signed App Group or Network Filter entitlement, so macOS cannot block Chrome from that build. The Mac UI now says `This Mac build cannot block websites yet`, `Saved, Mac cannot block yet`, and `Fix Mac` instead of vague setup/start copy. Fresh Mobbin MCP references inspected: Opal setup and blocking permission screens. This pass does **not** prove Chrome drops `tinder.com`; that still requires a signed Mac build with the approved Network Filter entitlement, System Settings acceptance, active Focus, and a real browser navigation.
- Residual Ready Copy Cleanup: **passed source/Mobbin/focused contract verification; physical runtime proof blocked** on 2026-06-18. Remaining visible ready labels in Guard times, Settings reports, diagnostics, support export, and Connected Devices now say set, connected, authorized, allowed, or copied instead. Fresh Mobbin MCP references inspected: Opal settings/protection rows and WhatsApp linked-device rows. Verification passed `VerifyResidualProofLanguageCleanupContract.swift`, `VerifyRegretPreventionTrustContract.swift`, `VerifySettingsSyncHealthReportContract.swift`, and `VerifyConnectedDeviceFriendlyPairingContract.swift`. This pass does **not** prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Premium Saved Not Ready Copy: **passed source/Mobbin/focused contracts/package build verification; physical runtime proof blocked** on 2026-06-18. Paid and sync copy now says saved/set up instead of ready: active Premium says `Premium keeps one website list for Mac and iPhone.`, completed paid setup says `One website list`, Sync Sign-In says `Your website list is set up.`, Settings says `This device is set up`, and iOS/macOS Websites say `Saved sites on Mac and iPhone.` Fresh Mobbin MCP references inspected: Opal paid setup/subscription screens and WhatsApp linked-device screens. Verification passed focused paid/sync/website contracts, edited-file Swift parse, and `swift build -c release --jobs 1`. This pass does **not** prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- iPhone Website Handoff Setup Gate: **passed source/Mobbin/contract verification; physical Safari proof blocked** on 2026-06-18. Post-save iPhone website cards now show `Turn on Safari` while Safari blocking is off, then `Start Focus` after setup, and `Try site` / `Check Blocking` only during active protection. Fresh Mobbin MCP references inspected: Opal focus session setup, Brave content filtering, and Arc default site settings. Guarded by `VerifyWebsiteHandoffSetupGateContract.swift`. This pass does **not** prove Safari drops the saved domain; that still requires a signed iPhone install, Safari Content Blocker enabled in Settings, active Focus, and real root/subdomain navigation.
- Premium Subscribe Standard CTA: **passed source/Mobbin/contract verification; physical StoreKit proof blocked** on 2026-06-18. Loaded StoreKit rows now use Apple's standard `Subscribe` purchase verb instead of custom `Start annual` / `Start monthly`, while the unavailable StoreKit fallback keeps `Get Premium` because that action reloads Apple plan data. Fresh Mobbin MCP references inspected: Opal yearly plan, Opal subscription paywall, and WhatsApp Linked Devices. Verification target: `VerifyPremiumSubscribeCTAContract.swift`, with adjacent paywall guards updated to reject the stale custom purchase labels. Existing fallback screenshot evidence remains `scratch/qa/premium-subscribe-cta-20260617/ios-paywall-unpaid.png`. This pass does **not** prove StoreKit sandbox purchase, restore, renewal, refunds, Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Mac Website Focus Activation Gate: **passed source/Mobbin/contracts/package build/full sweep verification; signed Network Filter runtime proof blocked** on 2026-06-18. The latest `doesnt block?` pass separates staged website policy from active browser blocking: `NetworkFilterProvider` now checks `networkFilterBlockingIsActive`, `BlockEnforcementManager` stages saved domains while Focus is off, and Focus writes the staged policy as active. The Mac saved-site handoff now uses one `Start Blocking` action, Mac Focus setup stages saved sites instead of an empty policy, and routed `start-session` / `runtime-proof-test` navigation actually starts through guarded Focus preflight. Fresh Mobbin MCP reference inspected: Opal focus session setup. Verification passed focused contracts, Swift parse, `swift build -c release --jobs 1`, status ledger freshness, `git diff --check`, and the non-physical verifier sweep `SUMMARY total=210 fail=0`. `VerifyPhysicalDeviceReadiness.swift` still fails on empty `DEVELOPMENT_TEAM`, no Apple Development signing identity, unavailable iPhone, and Developer Mode disabled. This pass does **not** prove Chrome drops `tinder.com`; that still requires a signed Mac build with approved Network Filter entitlement, System Settings acceptance, active Focus, and real browser navigation.
- Saved Website Row Guard: **passed source/Mobbin/contracts/package build/iOS build/macOS build verification; physical Network Filter proof blocked** on 2026-06-18. Saved website rows now show a single pre-enforcement state, `Saved, not blocking yet`, and only say `Blocking during Focus` after enforcement is active. Opening a saved domain still routes to setup/focus before it can open the site. The shared Websites fallback prioritizes Mac blocker-off and signed-build copy before sync errors, so blocker setup cannot hide behind a sync message. Fresh Mobbin MCP references inspected: Opal setup check, Opal focus status action, and WhatsApp Linked Devices. Verification passed `VerifyWebsiteBlockingTestRowSimpleCopyContract.swift`, adjacent website enforcement contracts, `swift build -c release --jobs 1`, the non-physical verifier sweep `SUMMARY total=213 fail=0`, temp-copy iPhone simulator build `/tmp/refocus-saved-row-guard-ios-build.log`, temp-copy native macOS build `/tmp/refocus-saved-row-guard-macos-build.log`, and scoped `git diff --check`. This pass does **not** prove Chrome, Safari, or another browser dropped a blocked domain; that still requires Apple signing, Network Filter approval in System Settings, and a real browser test.
- Physical Signing Handoff Clarity: **passed source/Mobbin/contracts/readiness run verification; physical runtime proof blocked** on 2026-06-18. `VerifyPhysicalDeviceReadiness.swift` now also checks local provisioning profiles and prints step zero for Apple signing setup: sign into Xcode Accounts, create/download an Apple Development certificate, set the same `DEVELOPMENT_TEAM` on ReFocus and all extensions, and let Automatic Signing create provisioning profiles. `RunPhysicalProofHandoff.swift` writes the same steps into the generated `handoff.md`. The latest local inspection found zero valid signing identities and zero provisioning profiles, so nothing can be auto-wired from this machine yet. This pass does **not** prove any physical blocking; it makes the blocked handoff precise.
- Premium StoreKit Path Re-Audit: **passed StoreKit config and all StoreKit/paywall contracts; physical StoreKit sandbox proof blocked** on 2026-06-18. Local config proves the expected product IDs and prices are present (`$99.00` yearly, `$12.99` monthly, `$1.99` emergency exit) and the app contracts cover Subscribe CTA, restore/support, premium sync gating, purchase trust state, setup completion, billing access reports, and post-purchase handoff. This pass does **not** prove App Store sandbox purchase, renewal, refund, restore, or entitlement behavior on a signed physical install.
- Temp Xcode Copy Tool Hardening: **passed source/Mobbin/contracts/package build/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-18. The temp-copy Xcode build path now prefers `/usr/bin/ditto --norsrc`, prints the selected copy tool, defaults to `/tmp/refocus-xcode-unblocked.*`, keeps `rsync` as fallback, bounds each source-root copy, supports `REFOCUS_XCODEBUILD_BIN`, and keeps Xcode running outside the Documents/File Provider path. `VerifyPhysicalDeviceReadiness.swift` uses the same ditto-first temp copy for generic iOS signing build-settings inspection. Verification passed `VerifyTempXcodeBuildWorkflowContract.swift`, `VerifyPhysicalReadinessVerifierHardeningContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, package build, temp-copy list, iOS simulator build, macOS build, and scoped `git diff --check`. The readiness rerun still fails on empty `DEVELOPMENT_TEAM`, no Apple Development identity, unavailable iPhone, and Developer Mode disabled. This makes build proof less likely to hang before Xcode starts; it does **not** prove Chrome, Safari, Screen Time, StoreKit, Network Filter, app termination, or live two-device sync.
- Mac Website Runtime Blocking Gate: **passed source/Mobbin/contracts/package build/iOS build/macOS build verification; signed Network Filter runtime proof blocked** on 2026-06-18. This slice addresses the latest Tinder screenshot at the runtime-state boundary: a saved website is no longer allowed to masquerade as active protection, Network Extension setup verifies the ReFocus provider before claiming readiness, and the newer focus-activation gate stages saved domains while keeping browser blocking inactive until Focus starts. Fresh Mobbin MCP references inspected: Opal protection choice, Opal focus session setup, and Opal setup ready state. Verification passed `VerifyMacWebsiteRuntimeBlockingGateContract.swift`, adjacent blocking/session/provider/entitlement contracts, `swift build -c release --jobs 1`, temp-copy iPhone 17 simulator build `/tmp/refocus-runtime-gate-ios-build.log`, alternate-temp native macOS build `/tmp/refocus-runtime-gate-macos-alt-build.log`, scoped `git diff --check`, and a bounded physical-readiness rerun. The readiness rerun still fails on empty `DEVELOPMENT_TEAM`, no Apple Development identity, unavailable iPhone, and Developer Mode off. This pass does **not** prove Chrome, Safari, or another browser actually dropped `tinder.com`; that still requires Apple signing, an approved content-filter entitlement, System Settings acceptance, and a real browser test.
- Network Filter Debug Entitlements: **passed source/Mobbin/contracts/package build/iOS build/macOS build/provider build verification; signed Network Filter runtime proof blocked** on 2026-06-18. This slice closes the embedded-provider side of the `tinder.com` saved-but-not-blocking root cause: the `ReFocusNetworkFilter` Debug target now uses `ReFocusNetworkFilter/ReFocusNetworkFilter.entitlements` and no longer forces ad-hoc `CODE_SIGN_IDENTITY = "-"`. Fresh Mobbin MCP reference inspected: Opal blocking setup. Verification passed `VerifyMacNetworkFilterDebugEntitlementsContract.swift`, `VerifyEntitlements.swift`, existing Network Filter/gate/session/domain contracts, `VerifyStatusLedgerFreshnessContract.swift`, `swift build -c release --jobs 1`, temp-copy iPhone 17 simulator build `/tmp/refocus-network-filter-debug-entitlements-ios-build.log`, temp-copy native macOS app build `/tmp/refocus-network-filter-debug-entitlements-macos-build.log`, temp-copy standalone `ReFocusNetworkFilter` build `/tmp/refocus-network-filter-debug-entitlements-provider-build.log`, scoped `git diff --check`, and a bounded physical-readiness rerun. The readiness rerun still fails on empty `DEVELOPMENT_TEAM`, no Apple Development identity, unavailable iPhone, and Developer Mode off. This pass does **not** prove Chrome, Safari, or another browser actually dropped a blocked domain until a signed build with an approved content-filter entitlement is installed, accepted by System Settings, and tested against a real browser session.
- Mac Debug Blocking Entitlements: **passed source/Mobbin/contracts/package build/iOS build/macOS build verification; signed Network Filter runtime proof blocked** on 2026-06-18. This slice addresses the `tinder.com` saved-but-not-blocking screenshot at the build-capability layer: the Debug macOS app now carries App Group, Sign in with Apple, and Network Extension content-filter entitlements; Debug sandboxing is on; and the project no longer forces ad-hoc `-` signing for the Mac app expected to enable the Network Filter. Fresh Mobbin MCP reference inspected: Opal blocking setup. Verification passed `VerifyMacDebugBlockingEntitlementsContract.swift`, `VerifyEntitlements.swift`, existing Network Filter/gate/session/domain contracts, `VerifyStatusLedgerFreshnessContract.swift`, `swift build -c release --jobs 1`, temp-copy iPhone 17 simulator build `/tmp/refocus-mac-debug-entitlements-ios-build.log`, temp-copy native macOS build `/tmp/refocus-mac-debug-entitlements-macos-build.log`, scoped `git diff --check`, and a bounded physical-readiness rerun. The readiness rerun still fails on empty `DEVELOPMENT_TEAM`, no Apple Development identity, unavailable iPhone, and Developer Mode off. This pass does **not** prove Chrome, Safari, or another browser actually dropped a blocked domain until a signed build with an approved content-filter entitlement is installed, accepted by System Settings, and tested against a real browser session.
- Physical Readiness Bounded Runner: **passed source/Mobbin/contract/package build/bounded readiness run verification; physical runtime proof blocked** on 2026-06-18. This slice fixes the verifier itself after the physical-readiness command hung without output: subprocess output is now streamed with `readabilityHandler`, long checks print `[readiness]` checkpoints, subprocesses use bounded 60-120 second windows, timed-out Xcode/CoreDevice commands terminate, a force-kill grace path prevents `readDataToEndOfFile()` pipe waits from blocking forever, and expensive source/build refreshes are skipped when signing/device prerequisites already block physical proof. Fresh Mobbin MCP reference inspected: Opal setup/status next action. Verification passed `VerifyPhysicalReadinessBoundedRunnerContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, `swift build -c release --jobs 1`, scoped `git diff --check`, and a bounded `VerifyPhysicalDeviceReadiness.swift` run that returned the real blockers. This pass does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Start Action Timer Icon Reset: **passed source/Mobbin/contracts/package build/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-18. This slice removes the media-play cue from visible start-focus paths: website Start Focus uses `timer`, routine handoff Start Focus uses `ReFocusIconography.Tab.focus`, and schedule Start Now uses `ReFocusIconography.Tab.focus`. Fresh Mobbin MCP references inspected: Opal focus setup and WhatsApp Linked Devices. Verification passed `VerifyStartActionTimerIconContract.swift`, website action iconography parity, focused icon vocabulary guards, `VerifyStatusLedgerFreshnessContract.swift`, `swift build -c release --jobs 1`, temp-copy iPhone 17 simulator build `/tmp/refocus-start-timer-icon-ios-build.log`, temp-copy native macOS build `/tmp/refocus-start-timer-icon-macos-build.log`, and scoped `git diff --check`. This pass does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Website Single Next Action: **passed source/Mobbin/contracts/package build/iOS build/macOS build verification; physical Network Filter proof blocked** on 2026-06-18. This slice makes the Websites first path direct after the Tinder screenshot: one next-action row, no second Safari/Mac setup notice underneath. Setup-off state says `Sites are saved. Turn this iPhone on before Focus can block them.` on iOS and `Sites are saved. Turn this Mac on before Focus can block them.` on macOS, focus-off state says `Start Focus, then try one saved site.` with `Start`, and active Focus uses `Try site`. Settings ready-state CTAs now say `Start Focus`. Fresh Mobbin MCP references inspected: Opal blocking setup, Opal permission setup, and WhatsApp Linked Devices. Verification passed `VerifyWebsiteBlockingTestRowSimpleCopyContract.swift`, existing website blocking/simplicity guards, `swift build -c release --jobs 1`, temp-copy iPhone simulator build, temp-copy native macOS build, and scoped `git diff --check`. This pass does **not** prove Chrome, Safari, or another browser actually dropped a blocked domain.
- Icon Vocabulary Consolidation: **passed source/Mobbin/icon contracts; fresh Xcode build/screenshots blocked; physical runtime proof blocked** on 2026-06-18. This slice consolidates the icon language after the latest awkward-icon critique: Focus `timer`, Apps `app`, Websites `globe`, Blocks `shield`, Activity `clock`, Settings `slider.horizontal.3`, with `macbook.and.iphone` reserved for actual Mac/iPhone sync. Fresh Mobbin MCP references inspected: Opal setup/category rows and WhatsApp linked devices. Verification passed the focused icon contract set. Fresh simulator/macOS screenshots are not claimed because temp-copy and direct Xcode builds stalled while Codex-spawned Xcode git workers repeatedly ran `git add`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Sync Sign-In Next Step: **passed source/Mobbin/contracts/package build/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-18. This slice changes the paid authenticated sign-in sheet from a generic setup loop into a state-based next action: set up this device, add the first website, open ReFocus on the other device, or start Focus. Fresh Mobbin MCP references inspected: Opal setup next action and WhatsApp linked devices. Verification passed `VerifySyncSignInNextStepContract.swift`, adjacent paid setup contracts, `swift build -c release --jobs 1`, temp-copy iPhone 17 simulator build `/tmp/refocus-sync-signin-next-step-ios-build.log`, temp-copy native macOS build `/tmp/refocus-sync-signin-next-step-macos-build.log`, and scoped `git diff --check`. This pass does **not** prove StoreKit sandbox purchase, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Mac Website Session-Gated Filter: **passed source/Mobbin/contracts/package build/iOS build/macOS build verification; physical Network Filter proof blocked** on 2026-06-18. This slice fixes a source-level trust bug: saved website sync no longer pushes every saved domain directly into the macOS Network Filter. Saved websites still sync and update device policy fingerprints, but platform blockers are fed through `BlockEnforcementManager.activeWebsiteDomains`, which is empty outside Focus, Schedule, Accountability, or Family Lock state. Fresh Mobbin MCP references inspected: Opal policy/status and WhatsApp Linked Devices. Verification passed `VerifyMacWebsiteSessionGatedFilterContract.swift`, `VerifyMacNetworkFilterProviderContract.swift`, `VerifyMacWebsiteBlockingGateContract.swift`, `VerifyWebsiteBlockingTestRowContract.swift`, `swift build -c release --jobs 1`, temp-copy iPhone 17 simulator build `/tmp/refocus-mac-session-gated-filter-ios-build.log`, temp-copy native macOS build `/tmp/refocus-mac-session-gated-filter-macos-build.log`, and scoped `git diff --check`. This pass does **not** prove a signed macOS Network Filter was accepted by System Settings or that Chrome/Safari dropped a blocked domain.
- Website Blocking Test Row: **passed source/Mobbin/contracts/package build/iOS build/macOS build verification; physical Network Filter proof blocked** on 2026-06-18. This slice adds a compact `Test blocking` row to iOS and macOS Websites after saved sites/setup state and before optional starter packs. The row is setup-first: iOS says `Turn on Safari first. Sites will not block here yet.`, macOS says `Turn on Mac blocking first. Chrome will not block yet.`, focus-off state routes to the guarded 60-second proof run, and only active Focus opens the saved domain. Fresh Mobbin MCP references inspected: Opal blocking setup and WhatsApp Linked Devices. Verification passed `VerifyWebsiteBlockingTestRowContract.swift`, `VerifyWebsiteProtectionTestContract.swift`, first-viewport website simplicity contracts, `swift build -c release --jobs 1`, temp-copy iPhone 17 simulator build `/tmp/refocus-website-blocking-test-row-ios-build.log`, temp-copy native macOS build `/tmp/refocus-website-blocking-test-row-macos-build.log`, and scoped `git diff --check`. This pass does **not** prove a signed macOS Network Filter was accepted by System Settings or that Chrome/Safari dropped a blocked domain.
- Website Domain Normalization: **passed source/Mobbin/contracts/package build/iOS build/macOS build verification; SwiftPM test runner stalled; physical Network Filter proof blocked** on 2026-06-18. This slice hardens the actual blocker path after the Tinder-in-Chrome report: pasted full URLs, ports, query strings, fragments, credentials, wildcard prefixes, `www.`, and trailing DNS dots now collapse to the same saved domain in `BlockedWebsite` and the macOS `NetworkFilterProvider`. It also normalizes tested hosts so `tinder.com` and its subdomains match while lookalikes such as `tinder.com.evil.example` stay allowed. Fresh Mobbin MCP reference inspected: Opal blocking list/setup. Verification passed `VerifyWebsiteDomainNormalizationContract.swift`, `VerifyMacNetworkFilterProviderContract.swift`, `VerifyMacWebsiteBlockingGateContract.swift`, `swift build -c release --jobs 1`, temp-copy iPhone 17 simulator build `/tmp/refocus-website-domain-normalization-ios-build.log`, temp-copy native macOS build `/tmp/refocus-website-domain-normalization-macos-build.log`, and scoped `git diff --check`. Focused SwiftPM tests were added but the test runner stalled before pass/fail. This pass does **not** prove a signed macOS Network Filter was accepted by System Settings or that Chrome/Safari dropped a blocked domain.
- Simple Native Icon Vocabulary: **superseded by Icon Vocabulary Consolidation**. Earlier proof remains useful historically, but the high-visibility icon meanings changed again after the latest critique.
- Focus Start Visible Protection Count: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer screenshot/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-18. This slice fixes the Focus timer first-scan mismatch where local Screen Time web-domain tokens could make the session startable while the visible card still said `No apps, No sites`. `FocusSessionView` now counts synced website domains plus local Screen Time web-domain tokens and labels scope as `on both`, `on this iPhone`, or a neutral mixed site count. Fresh Mobbin MCP references inspected: Opal focus setup/session controls and WhatsApp linked devices. Verification passed `VerifyFocusStartVisibleProtectionCountContract.swift`, iPhone 17 simulator build `/tmp/refocus-dd-focus-visible-count-ios`, native macOS build `/tmp/refocus-dd-focus-visible-count-macos`, screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-visible-protection-count-20260618/ios-focus.png`, and macOS renderer screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-visible-protection-count-20260618/mac-focus.png`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Premium Active Setup Language Reset: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer screenshot/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice removes the last active Premium `Link this iPhone` / `Link this Mac` wording from `PremiumPaywallView`, the remaining `Link this device` wording from live Settings paid setup, and the false-ready paid/sync copy that made saved sites feel like active blocking. It replaces that with `Set up this iPhone` / `Set up this Mac`, `Set up this device`, `One website list`, `Premium keeps one website list for Mac and iPhone.`, `Your website list is set up.`, `Setup` / `How it works`, `Help`, and short `Copy` / `Share` support controls. Fresh Mobbin MCP references inspected: Opal trial/subscription screens and WhatsApp linked-device screens. Verification passed `VerifyPremiumActiveSetupLanguageResetContract.swift`, iPhone 17 simulator build `/tmp/refocus-dd-premium-setup-language-ios`, native macOS build `/tmp/refocus-dd-premium-setup-language-macos`, screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-active-setup-language-20260617/ios-premium-settings.png`, and macOS renderer screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-active-setup-language-20260617/mac-premium-settings.png`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Small Icon Clarity Reset: **passed source/Mobbin/contracts/iOS simulator screenshots/iOS build/macOS build verification; macOS runtime screenshot blocked; physical runtime proof blocked** on 2026-06-17. This slice responds to the latest awkward-icon critique by replacing small custom mini-illustrations with plain native `link`, `globe`, `square.grid.2x2`, and `laptopcomputer` marks. Fresh Mobbin MCP references inspected: WhatsApp settings rows, WhatsApp linked-device row treatment, and Opal setup/category icons. Verification passed `VerifySmallIconClarityContract.swift`, focused icon contracts, iPhone 17 simulator build `/tmp/refocus-dd-icon-clarity-ios`, native macOS build `/tmp/refocus-dd-icon-clarity-macos`, and iOS screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/small-icon-clarity-20260617/ios-connected-devices.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/small-icon-clarity-20260617/ios-websites-unpaid.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/small-icon-clarity-20260617/ios-apps.png`, and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/small-icon-clarity-20260617/ios-paywall-unpaid.png`. The fresh macOS debug app did not present a capturable foreground window, so macOS screenshot proof is not claimed in this slice. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Premium Subscribe CTA: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice changes the loaded StoreKit product button from `Get Premium` to `Subscribe`, while keeping the unavailable StoreKit fallback action as `Get Premium` because that path reloads the plan. Fresh Mobbin MCP references inspected: Opal yearly plan, Opal subscription paywall, and WhatsApp linked devices. Verification passed `VerifyPremiumSubscribeCTAContract.swift`; screenshot evidence `scratch/qa/premium-subscribe-cta-20260617/ios-paywall-unpaid.png`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Saved-Sites Icon Cleanup: **passed source/Mobbin/contracts/iOS simulator screenshots/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice responds to the remaining awkward-icon critique by changing the shared website mark from the old slashed document treatment to a calmer saved-sites card, slightly rebalancing the Mac/iPhone pair mark, and replacing generic/fill starter-pack symbols with `moon.stars`, `bubble.left.and.bubble.right`, and `play.rectangle`. Fresh Mobbin MCP references inspected: Opal active focus session, Opal focus setup rows, WhatsApp linked devices, and WhatsApp linked-device rows. Verification passed `VerifySavedSitesIconCleanupContract.swift`, focused icon/copy contracts, `VerifyStatusLedgerFreshnessContract.swift`, scoped `git diff --check`, temp-copy iPhone 17 simulator build `/tmp/refocus-dd-temp-ios`, temp-copy native macOS build `/tmp/refocus-dd-temp-macos`, and screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/saved-sites-icon-cleanup-20260617/ios-websites-unpaid.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/saved-sites-icon-cleanup-20260617/ios-sync-signin-recovery.png`, and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/saved-sites-icon-cleanup-20260617/ios-connected-devices.png`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Sync Sign-In Device Setup Copy: **passed source/Mobbin/contracts/iOS simulator screenshots/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice changes the paid sync sign-in/recovery sheet from `Link this iPhone` / `Link iPhone` / `Both` to `Use websites on this iPhone`, `One list for Mac and iPhone.`, `Set up this iPhone`, and `Use your website list here.` Fresh Mobbin MCP references inspected: WhatsApp linked devices, WhatsApp device/help rows, and MasterClass subscription confirmation. Verification passed `VerifySyncSignInDeviceSetupCopyContract.swift`, updated sync/paywall contracts, temp-copy iPhone 17 simulator build `/tmp/refocus-dd-temp-ios`, temp-copy native macOS build `/tmp/refocus-dd-temp-macos`, screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/sync-signin-device-setup-20260617/ios-sync-signin-recovery.png`, and paywall control screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/sync-signin-device-setup-20260617/ios-paywall-unpaid.png`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Calm Icon Family Follow-Up: **passed source/Mobbin/contracts/iOS simulator screenshots/macOS renderer screenshots/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice responds to the latest awkward-icon critique by replacing the mixed icon set with one calm family: the custom blocked-list motif for websites/blocklists, one compact Mac+iPhone mark for device-linking summaries, literal iPhone/laptop app cues, and outline primary tabs. Fresh Mobbin MCP references inspected: WhatsApp linked devices, WhatsApp linked-device rows, WhatsApp device/settings rows, and Opal focus setup. Verification passed `VerifyCalmIconFamilyContract.swift`, focused icon contracts, temp-copy iPhone 17 simulator build `/tmp/refocus-dd-temp-ios`, temp-copy native macOS build `/tmp/refocus-dd-temp-macos`, iOS screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/calm-icon-family-20260617/ios-focus.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/calm-icon-family-20260617/ios-apps.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/calm-icon-family-20260617/ios-websites-unpaid.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/calm-icon-family-20260617/ios-connected-devices.png`, and macOS screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/calm-icon-family-20260617/mac-apps.png` and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/calm-icon-family-20260617/mac-connected-devices.png`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Physical Proof Handoff Runner: **passed source/Mobbin/contract handoff verification; physical runtime proof blocked** on 2026-06-17. `Tools/Devices/RunPhysicalProofHandoff.swift` packages the current readiness gate into a timestamped `scratch/qa/physical-proof-handoff-*` folder with `readiness-output.txt` and `handoff.md`, then stops as `BLOCKED_BEFORE_PHYSICAL_PROOF` if signing/device checks fail. `Tools/Release/build-xcode-from-temp-copy.sh` now supports `--physical-ios` through `REFOCUS_PHYSICAL_IOS_DESTINATION` for signed physical iOS builds once Apple setup is ready. Fresh Mobbin MCP reference inspected: Opera VPN setup/status. Guarded by `VerifyPhysicalProofHandoffContract.swift`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Native Device Icon Reset: **passed source/Mobbin/contracts/iOS simulator screenshots/macOS renderer screenshots/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice responds to the latest awkward-icon critique by making app/device icons literal: iOS Apps uses an iPhone, macOS Apps uses a laptop, Connected Devices uses one quiet Mac+iPhone summary with separate device rows, and Websites uses the Safari compass. Fresh Mobbin MCP references inspected: Opal focus/setup screens and WhatsApp linked-device/device-row screens. Verification passed `VerifyNativeDeviceIconResetContract.swift`, focused icon/sync contracts, temp-copy iPhone 17 simulator build `/tmp/refocus-dd-temp-ios`, temp-copy native macOS build `/tmp/refocus-dd-temp-macos`, iOS screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/native-device-icon-reset-20260617/ios-apps.png` and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/native-device-icon-reset-20260617/ios-connected-devices.png`, plus macOS screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/native-device-icon-reset-20260617/mac-apps.png` and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/native-device-icon-reset-20260617/mac-connected-devices.png`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Onboarding Add Websites Action Honesty: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer screenshot/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice now remains true under the quick-add model: `Add Websites` opens Websites when no site is saved, and the primary action changes to `Continue` after an inline starter list creates a saved website list. `Use on Mac and iPhone` remains the secondary paid setup path. Fresh Mobbin MCP references inspected: Opal setup/action screens and WhatsApp linked-device setup rows. Verification passed `VerifyOnboardingActionHonestyContract.swift`, focused onboarding readiness contracts, iOS screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/onboarding-action-honesty-20260617/ios-onboarding-add-websites.png`, macOS screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/onboarding-action-honesty-20260617/mac-onboarding-add-websites.png`, temp-copy iPhone 17 simulator build `/tmp/refocus-dd-temp-ios`, and temp-copy native macOS build `/tmp/refocus-dd-temp-macos`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Website Sign-In Copy Reset: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer screenshot/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice makes the paid Websites setup row say `Use on Mac and iPhone`, `Sign in with the same Apple account.`, and `Sign in`, moves it above starter lists so it is visible on iOS and macOS, and removes the last audited `rectangle.2.swap` fallback. Fresh Mobbin MCP references inspected: Opal block-list/setup screens and WhatsApp linked-device/setup rows. Verification passed `VerifyWebsiteSignInCopyContract.swift`, focused icon/copy contracts, iPhone 17 simulator build `/tmp/refocus-dd-temp-ios`, native macOS build `/tmp/refocus-dd-temp-macos`, iOS screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/website-signin-copy-20260617/ios-websites-signin-copy.png`, and macOS screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/website-signin-copy-20260617/mac-websites-signin-copy.png`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Temp Xcode Build Workflow: **passed script/list verification; not physical runtime proof** on 2026-06-17. `Tools/Release/build-xcode-from-temp-copy.sh` creates a fresh `/tmp/refocus-xcode-unblocked.*` copy before invoking `xcodebuild`, which avoids the Documents/File Provider coordination hang on the original project path. Guarded by `VerifyTempXcodeBuildWorkflowContract.swift`. This only makes simulator/macOS build proof repeatable; it does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Native Symbol Discipline Follow-Up: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice responds to the latest awkward-icon critique by replacing the busy compound Mac+iPhone mark with `desktopcomputer` for linked-device setup, making the brand marks plain `timer` / `globe` / `lock` / `checkmark.circle`, and simplifying Focus proof/preflight rows to check/warning/question/calendar/lock/desktop/phone symbols. Fresh Mobbin MCP references inspected: WhatsApp settings rows, WhatsApp linked-device help row, Opal active focus controls, and Opal session edit controls. Verification passed focused icon contracts, `VerifyStatusLedgerFreshnessContract.swift`, scoped `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-native-symbol-ios`, native macOS build `/tmp/refocus-dd-native-symbol-macos`, and iOS screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/native-symbol-discipline-20260617/ios-focus-native-symbols.png`. The original Documents project path still times out on `xcodebuild -list -project ReFocus.xcodeproj` due File Provider coordination metadata, so build proof used `/tmp/refocus-xcode-unblocked`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Plain Icon Treatment Follow-Up: **passed source/Mobbin/contracts verification; fresh Xcode build/screenshots blocked; physical runtime proof blocked** on 2026-06-17. This slice responds to the latest awkward-icon critique by removing the normal Focus timer's decorative center object, disabling ordinary icon shells for shared link/target/preset marks, making Focus status glyphs plain monochrome symbols, and changing primary tab marks to native timer/lock/chart/gear symbols without an extra underline ornament. Fresh Mobbin MCP references inspected: WhatsApp linked-device setup, WhatsApp linked-device row, and WhatsApp settings rows. Verification passed `VerifyPlainIconTreatmentContract.swift`, focused Focus/icon/onboarding contracts, and scoped `git diff --check`. Fresh iOS/macOS app build and screenshot proof is **not claimed** because `xcodebuild -list -project ReFocus.xcodeproj` and simulator build commands hung before project/build output. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Safari Onboarding Primary Action: **passed source/Mobbin/contract/screenshot/build verification; physical runtime proof blocked** on 2026-06-18. This slice makes enabled Safari onboarding render `Continue` as the primary action while keeping disabled Safari setup focused on `Open Settings App`. Fresh Mobbin MCP reference re-inspected: [Opal setup instructions](https://mobbin.com/screens/502b160e-bd5a-40a5-8445-f1978787f26d), with earlier Opal subscription setup and WhatsApp setup-row references retained in the Mobbin ledger. `VerifySafariOnboardingPrimaryActionContract.swift` now guards the enabled/disabled action split, rejects stale in-progress status, and requires screenshot evidence at `scratch/qa/safari-onboarding-primary-action-20260618/ios-onboarding-safari-primary.png`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.
- Website-list premium mark: **passed source/Mobbin/contracts/iOS simulator screenshots/macOS renderer screenshot/iOS build/macOS build/test/full sweep verification; physical runtime proof blocked** on 2026-06-17. This slice removes the paired Mac+iPhone glyph from subscription and active Premium website-list surfaces, replacing it with the website-list mark while keeping paired-device iconography for actual device-linking rows. Fresh Mobbin MCP references inspected: WhatsApp Settings rows, Opal Home, Opal focus dashboard, and Blinkist subscription settings. Verification passed `VerifyPremiumSyncIconographyParityContract.swift`, adjacent icon/pairing contracts, `swift test` 15/15, `git diff --check`, full non-physical sweep `SUMMARY total=177 fail=0`, iPhone 17 simulator build `/tmp/refocus-dd-premium-website-mark-ios`, native macOS build `/tmp/refocus-dd-premium-website-mark-macos`, iOS screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/website-list-premium-mark-20260617/ios-settings-unpaid.png` and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/website-list-premium-mark-20260617/ios-premium-settings.png`, and macOS screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/website-list-premium-mark-20260617/mac-premium-settings.png`. This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Connected Devices Website-List Icon Reset: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer screenshot/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice responds to the awkward icon critique by replacing the oversized connected-device summary glyph with the website-list mark on the Mac+iPhone route; iPhone and Mac remain plain row icons below it. Fresh Mobbin MCP references inspected: WhatsApp Linked Devices, WhatsApp linked-device rows, and Opal focus setup. Verification passed `VerifyConnectedDeviceFriendlyPairingContract.swift`, iPhone 17 simulator build `/tmp/refocus-dd-website-icon-ios`, native macOS build `/tmp/refocus-dd-website-icon-macos`, iOS screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/connected-devices-website-list-icon-20260617/ios-connected-devices.png`, and macOS renderer screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/connected-devices-website-list-icon-20260617/mac-connected-devices.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Connected Devices Flat Rows: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer screenshot/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice makes the Mac+iPhone connected-device route read like a linked-device list instead of a status dashboard: first-viewport row status is plain trailing text, success/warning capsules are removed from the visible device rows, and the only dominant action is `Add sites`. Fresh Mobbin MCP references inspected: WhatsApp Linked Devices, Telegram desktop linking, and Opal focus setup. Verification passed `VerifyConnectedDeviceFriendlyPairingContract.swift`, connected-device route/handoff/proof guards, iPhone 17 simulator build `/tmp/refocus-dd-connected-flat-ios`, native macOS build `/tmp/refocus-dd-connected-flat-macos`, iOS screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/connected-devices-flat-rows-20260617/ios-connected-devices.png`, and macOS renderer screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/connected-devices-flat-rows-20260617/mac-connected-devices.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Soft Icon Treatment: **passed source/Mobbin/contracts/iOS simulator screenshots/macOS renderer screenshots/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice responds to the latest awkward-icon critique by making ordinary row/action marks plain native SF Symbols, reserving framed shells for summary-sized marks, removing the custom hand-drawn Mac/iPhone glyph, and requiring fresh screenshot evidence under `scratch/qa/soft-icon-treatment-20260617/`. Fresh Mobbin MCP references inspected: Opal focus session rows and WhatsApp Linked Devices. iPhone 17 simulator build `/tmp/refocus-dd-soft-icons-ios` and native macOS build `/tmp/refocus-dd-soft-icons-macos` passed. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Empty Protection Start Sheet: **passed source/Mobbin/contracts/iOS simulator screenshot/iPhone+iPad simulator builds/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. This slice changes the empty-start route from a native dialog into a branded iOS/macOS sheet with `Nothing will block yet`, `Add websites once to use them on Mac and iPhone.`, `Websites` / `Mac and iPhone`, and `Apps` / this device only. Fresh Mobbin MCP references inspected: Opal active focus/setup screens and WhatsApp Linked Devices rows. Verification passed `VerifyEmptyProtectionStartSheetContract.swift`, focused start contracts, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-empty-sheet-ios`, iPad Pro 13-inch simulator build `/tmp/refocus-dd-empty-sheet-ipad`, native macOS build `/tmp/refocus-dd-empty-sheet-macos`, full non-physical sweep `SUMMARY total=177 fail=0`, and screenshot `scratch/qa/focus-active-value-loop-20260617/after/ios-active-session.png`. This does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone runtime sync.
- Website Manual Saved Row Reset: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer screenshot/iPhone+iPad simulator builds/macOS build/test/full sweep verification; physical runtime proof blocked** on 2026-06-17. This slice changes the manual website-add completion from a custom marked card with proof/debug actions into a quiet saved row: `domain saved`, a local or Mac/iPhone saved sentence, and one text-only `Start Focus` action. The follow-up icon pass also removes boxed starter-list pack marks and icon-heavy upgrade/sync prompts from iOS and macOS Websites. Fresh Mobbin MCP references inspected: Opal block list/setup rows, WhatsApp Linked Devices/setup, and a simple add/list pattern. Verification passed `VerifyWebsiteManualAddHandoffContract.swift`, `swift test` 15/15, `git diff --check`, full non-physical sweep `SUMMARY total=177 fail=0`, iPhone 17 simulator build `/tmp/refocus-dd-manual-saved-row-ios`, iPad Pro 13-inch simulator build `/tmp/refocus-dd-manual-saved-row-ipad`, native macOS build `/tmp/refocus-dd-manual-saved-row-macos`, iOS screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/website-manual-saved-row-20260617/ios-websites-manual-saved-row-no-icons.png`, and macOS renderer screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/website-manual-saved-row-20260617/mac-websites-manual-saved-row-no-icons.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Premium Paywall Button-First Plan: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. This slice responds to the paid-path simplicity/icon audit by changing Premium from a proof-row checklist into one compact annual plan with no decorative plan icon, one plain proof line, and an explicit `Get Premium` button in the loaded StoreKit product card. Fresh Mobbin MCP references inspected: Opal purchase/subscription/trial screens and WhatsApp linked devices. Verification passed `VerifyPremiumPaywallButtonFirstContract.swift`, focused StoreKit/paywall contracts, iPhone 17 simulator build `/tmp/refocus-dd-paywall-button-ios`, native macOS build `/tmp/refocus-dd-paywall-button-macos`, full non-physical sweep `SUMMARY total=176 fail=0`, and screenshot `scratch/qa/premium-paywall-button-first-20260617/ios-paywall-unpaid.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Native Row Icon Reset: **passed source/Mobbin/contracts/iOS simulator screenshots/macOS renderer screenshot/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice responds to the latest icon critique by keeping the Mac+iPhone mark in summaries only, changing Connected Devices rows to native iPhone/Mac/globe row icons, making the Apps first action text-first, and using the website icon for iOS/macOS shared-site footnotes. Fresh Mobbin MCP references inspected: WhatsApp linked devices, Opal block list, and WhatsApp settings rows. `VerifyNativeRowIconResetContract.swift` guards the row-icon reset and requires screenshot evidence at `scratch/qa/native-row-icon-reset-20260617/ios-apps.png`, `scratch/qa/native-row-icon-reset-20260617/ios-connected-devices.png`, and `scratch/qa/native-row-icon-reset-20260617/mac-settings-connected-devices.png`. iPhone 17 simulator build `/tmp/refocus-dd-native-row-icons-ios` and native macOS build `/tmp/refocus-dd-native-row-icons-macos` passed. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Friendly Icon Vocabulary Reset: **passed source/Mobbin/contracts/iOS simulator screenshots/macOS renderer screenshots/iOS build/macOS build/test verification; physical runtime proof blocked** on 2026-06-17. This slice responds to the latest icon critique by replacing badged/technical core-surface symbols with a calmer vocabulary: timer, lock, gear, grid, globe, Mac/iPhone, check, and error. Fresh Mobbin MCP references inspected: Opal Blocks/focus list screens and WhatsApp Settings rows. `VerifyFriendlyIconVocabularyContract.swift` guards against the old awkward tokens returning to audited core surfaces and requires screenshot evidence at `scratch/qa/friendly-icon-vocabulary-20260617/`. Verification passed focused icon contracts, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-friendly-icons-ios`, native macOS build `/tmp/refocus-dd-friendly-icons-macos`, iOS screenshots for Focus/Websites/Apps/Settings/Connected Devices, and macOS renderer screenshots for Focus/Websites/Settings. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Icon De-Ornamentation Follow-Up: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer screenshot/iOS build/macOS build/test/pixel-scan verification; physical runtime proof blocked** on 2026-06-17. This slice removes the remaining split-ring sync badge from `ReFocusBrandIcon`, removes the oversized active Premium setup badge, and changes `Add sites` to a plain plus action icon. Fresh Mobbin MCP references inspected: Opal subscription/account settings and WhatsApp linked-device screens. Verification passed focused icon/Premium/Settings/no-green contracts, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-icon-deornament-ios`, native macOS build `/tmp/refocus-dd-icon-deornament-macos`, screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/icon-deornamentation-20260617/ios-premium-settings.png` and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/icon-deornamentation-20260617/mac-premium-settings.png`, plus `0.0000%` saturated green screenshot scan. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Premium Active Setup One-Action Reset: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer screenshot/iOS build/macOS build/test verification; physical runtime proof blocked** on 2026-06-17. This slice changes active Premium Settings from `Setup details` and `Add website` with a sliders icon to the later-safe saved-sites model, `Add sites once. Use them on Mac and iPhone.`, one `Add sites` action with a plus icon, no oversized sync badge, and a `How it works` disclosure. Fresh Mobbin MCP references inspected: Opal subscription/account settings and WhatsApp linked-device screens. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Icon simplification and one-website brand lock: **passed source/Mobbin/contracts/iOS simulator screenshots/macOS renderer screenshots/iOS build/macOS build/color-scan verification; physical runtime proof blocked** on 2026-06-17. This slice replaces the awkward custom icon micro-illustrations with simple shield/link/globe/app/chat/play/news/chart/sliders tiles, bans the old `globe.badge.chevron.backward`, `iphone.and.arrow.forward`, `rectangle.connected.to.line.below`, `app.connected.to.app.below.fill`, `app.dashed`, and `app.badge.checkmark` symbols outside verifier checks, and keeps the product in a paper/ink/steel system. Fresh Mobbin MCP references inspected: Opal focus/paywall screens and WhatsApp linked-device screens. Verification passed `VerifyIconographyPolishContract.swift`, `VerifyWebsiteActionIconographyParityContract.swift`, iPhone 17 simulator build `/tmp/refocus-dd-icon-simplify-ios`, native macOS build `/tmp/refocus-dd-icon-simplify-macos`, screenshot proof under `/Users/jasonlam/Documents/Re:Focus/scratch/qa/icon-simplification-20260617/`, and a Swift/CoreGraphics pixel scan showing `0.0000%` saturated green across all 11 fresh iOS/macOS screenshots. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Website Sync Value First Viewport: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer/iPhone+iPad simulator builds/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. This slice changes the empty Websites first viewport from `website.com` -> `Starter lists` -> paid row to `website.com` -> `One website list` -> `Starter lists`, with the row copy `One website list`, `$99/year. Use on Mac and iPhone.`, and one ink `Upgrade` action. Fresh Mobbin MCP references inspected: Opal focus/block-list setup screens and WhatsApp linked-device screens. Verification passed focused Website contracts, full non-physical sweep `SUMMARY total=170 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-websites-first-viewport-reset-ios`, iPad Pro 13-inch simulator build `/tmp/refocus-dd-websites-first-viewport-reset-ipad`, native macOS build `/tmp/refocus-dd-websites-first-viewport-reset-macos`, iOS screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/websites-first-viewport-reset-20260617/ios-websites-unpaid-after.png`, and macOS renderer screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/websites-first-viewport-reset-20260617/macos-websites-unpaid-after.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Premium Subscription Clarity Reset: **passed source/Mobbin/contracts/iOS simulator screenshot/iPhone+iPad simulator builds/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. This slice changes unpaid Premium from a proof/setup panel into one paid decision: `Websites on Mac and iPhone`, `$99/year. One website list.`, `Annual`, `$99/year`, `One website list for Mac and iPhone.`, `Apps stay on each device.`, and one ink `Get Premium` action. The plan proof rows now use custom ReFocus target/link marks instead of generic row symbols. Fresh Mobbin MCP references inspected: Opal annual subscription/trial screens and WhatsApp linked-device screens. Verification passed `VerifyPremiumAnnualValuePaywallContract.swift`, `VerifyPaywallCalmFallbackDecisionContract.swift`, `VerifyPaywallStoreKitFailureRecoveryContract.swift`, `VerifyPremiumSetupNextActionFirstContract.swift`, `VerifyPremiumSyncIconographyParityContract.swift`, `VerifyBlockTogetherPaidPathPlainLanguageContract.swift`, `VerifyPremiumSyncPreparedProofCopyContract.swift`, `VerifyOnboardingSyncHonestPolicyCopyContract.swift`, `VerifyPremiumSetupHonestPolicyCopyContract.swift`, `VerifyWebsitePremiumSyncUpgradeContract.swift`, full non-physical sweep `SUMMARY total=170 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-premium-clarity-ios`, iPad Pro 13-inch simulator build `/tmp/refocus-dd-premium-clarity-ipad`, native macOS build `/tmp/refocus-dd-premium-clarity-macos`, and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-subscription-clarity-20260617/ios-paywall-unpaid-final.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Apps Row Simplicity Reset: **passed source/Mobbin/contracts/iOS simulator screenshot/iPhone+iPad simulator builds/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. This slice changes Apps from the old permission billboard (`Apps on this iPhone` / `Allow Screen Time once.`) to one compact row: `This iPhone`, `Pick apps.`, one `Allow` action, and `Sites work on Mac and iPhone. Apps stay on this iPhone.` Fresh Mobbin MCP references inspected: Opal focus/app-selection screens and WhatsApp settings/list rows. Verification passed `VerifyAppPermissionSetupFirstViewportContract.swift`, `VerifyAppSelectionDeselectAffordanceContract.swift`, `VerifyMacAppSetupPreparedCopyContract.swift`, `VerifyMacProtectionEmptyStateContract.swift`, `VerifyMacAndIPhoneLanguageContract.swift`, stale-string scan, iPhone 17 simulator build `/tmp/refocus-brand-reset-apps-row-ios`, iPad Pro 13-inch simulator build `/tmp/refocus-brand-reset-apps-row-ipad`, native macOS build `/tmp/refocus-brand-reset-apps-row-macos`, full non-physical sweep `SUMMARY total=170 fail=0`, and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/brand-reset-apps-row-20260617-final/ios-apps-final.png`. This does **not** prove real Screen Time shields, Mac app termination, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live Mac/iPhone runtime sync.
- Plain Sync Copy Reset: **passed source/Mobbin/contracts/iOS simulator screenshots/iPhone+iPad simulator builds/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. This slice removes customer-visible `Websites sync. Apps stay here.` and replaces it with `Same sites on Mac and iPhone.` on Focus plus device-specific Apps copy, `Sites work on Mac and iPhone. Apps stay on this iPhone.` / `Apps stay on this Mac.` Fresh Mobbin MCP references inspected: Opal focus home/setup screens and WhatsApp linked-device rows. Verification passed focused language/app guards, `git diff --check`, `swift test` 15/15, full non-physical sweep `SUMMARY total=171 fail=0`, iPhone 17 simulator build `/tmp/refocus-dd-plain-sync-copy-ios`, iPad Pro 13-inch simulator build `/tmp/refocus-dd-plain-sync-copy-ipad`, native macOS build `/tmp/refocus-dd-plain-sync-copy-macos`, and screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/plain-sync-copy-20260617/ios-focus.png` and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/plain-sync-copy-20260617/ios-apps.png`. `VerifyPhysicalDeviceReadiness.swift` still fails on empty development-team settings, no valid Apple Development signing identity, Developer Mode disabled, disconnected CoreDevice tunnel, and unavailable DDI services, so this does **not** prove real Screen Time shields, Mac app termination, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live Mac/iPhone runtime sync.
- Focus Timer Default Entry: **passed source/Mobbin/contracts/iOS simulator screenshots/iPhone+iPad simulator builds/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. Ordinary Focus, Timer, and start-session routes force Timer mode while explicit Schedule routes preserve Schedule. Verification passed `VerifyFocusTimerDefaultEntryContract.swift`, `VerifyFocusScheduleEmptyHeroContract.swift`, `VerifyNoGreenBrandLeakContract.swift`, full non-physical sweep `SUMMARY total=171 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-plain-sync-copy-ios`, iPad Pro 13-inch simulator build `/tmp/refocus-dd-plain-sync-copy-ipad`, native macOS build `/tmp/refocus-dd-plain-sync-copy-macos`, and screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-timer-default-entry-20260617/ios-focus-after.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-timer-default-entry-20260617/ios-schedule-explicit-after.png`, and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/plain-sync-copy-20260617/ios-focus.png`. This does **not** prove real Screen Time shields, Mac app termination, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live Mac/iPhone runtime sync.
- Paper Shell No-Green Reset: **passed source/Mobbin/contracts/tests/iOS screenshot/iOS build/macOS build verification; physical runtime proof blocked** on 2026-06-17. This slice removes the forced dark shell from `ContentView`, Schedule editor, Session Review, Guard times, Guard custom editor, and Strict Mode settings, and resets the remaining mode-colored Focus/Session Review hero cards to paper/ink. Fresh Mobbin MCP references inspected: Opal focus/session screens and WhatsApp Linked Devices. Verification passed `VerifyNoGreenBrandLeakContract.swift`, `VerifyBlackWhiteRoutineSimplicityContract.swift`, `VerifyMacFocusFriendlyDashboardContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, `VerifyFirstLaunchAddBlockersPrimaryContract.swift`, literal scan with no remaining `.preferredColorScheme(.dark)` in active app surfaces, `git diff --check`, `swift test` 15/15, full non-physical verifier sweep `SUMMARY total=168 fail=0`, iPhone 17 simulator build `/tmp/refocus-dd-paper-shell-ios`, native macOS build `/tmp/refocus-dd-paper-shell-macos`, and iPhone 17 simulator screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/paper-shell-no-green-20260617/ios-focus-paper-shell.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Premium One-Path Language: **passed source/Mobbin/contracts/tests verification; physical runtime proof blocked** on 2026-06-17. This slice tightens the Premium buyer/setup vocabulary after the no-green pass: `Check plan`, `App Store`, sentence-case restore labels, device-specific `Link this iPhone` / `Link this Mac`, `Start Focus`, and `Save websites once. Use them on Mac and iPhone.` Fresh Mobbin MCP references inspected: WhatsApp Linked Devices and Opal subscription/block-list setup. Verification passed focused paid-path contracts, `git diff --check`, `swift test` 15/15, and full non-physical verifier sweep `SUMMARY total=169 fail=0`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Ink-Action No-Green Brand Lock: **passed source/Mobbin/contracts/iOS simulator screenshots/iOS build/color scan verification; physical runtime proof blocked** on 2026-06-17. This slice changes the active product chrome from generic blue action to ink action, keeps blue only as `DesignSystem.Colors.info` for sync/proof, updates the asset accent to ink, and fixes the faint Websites add-field placeholder after screenshot review. Fresh Mobbin MCP references inspected: Opal focus-home/session screens. Verification passed `VerifyNoGreenBrandLeakContract.swift`, `VerifyMacFocusFriendlyDashboardContract.swift`, `VerifyPrimaryTabFirstViewportContract.swift`, `VerifyPremiumVisualBrandConsistencyContract.swift`, iPhone 17 simulator build `/tmp/refocus-dd-ink-action-ios`, screenshots under `/Users/jasonlam/Documents/Re:Focus/scratch/qa/ink-action-no-green-20260617/`, and a Swift/CoreGraphics pixel scan showing `0.0000%` saturated green across Focus, Blocks, Websites, Routines, Schedules, and Guard times. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, schedule enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Paper-Blue Brand Reset: **passed source/Mobbin/contracts/iOS simulator screenshots/macOS renderer/iOS build/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. This slice changes the shared visual system from the rejected green/dark defensive feel to pale paper surfaces, ink text, and one blue action/proof color. First-run paid setup now says `Same sites on both`, `$99/year. One list on Mac and iPhone.`, `Just this iPhone`, and `Just this Mac`; major paid actions now say `Use on Mac and iPhone` / `Use history on both` instead of the task-like `Link Mac and iPhone`. Fresh Mobbin MCP references inspected: Opal annual subscription/paywall and WhatsApp Linked Devices. Verification passed focused paper-blue/no-green/iconography/onboarding/paywall/plain-language contracts, full non-physical sweep `SUMMARY total=168 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-paper-blue-ios`, native macOS builds `/tmp/refocus-dd-paper-blue-macos` and `/tmp/refocus-dd-paper-blue-macos-direct`, iOS screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/paper-blue-brand-reset-20260617/ios-onboarding-sync-paper-blue.png` and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/paper-blue-brand-reset-20260617/ios-paywall-unpaid-paper-blue.png`, and macOS renderer screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/paper-blue-brand-reset-20260617/macos-websites-swiftui-paper-blue.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Focus Subflow Sheet Simplification: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build verification; physical runtime proof blocked** on 2026-06-17. This slice tightens Routines and Schedules after the paper-blue whole-app sweep: repeated starter actions now use ink pills, starter routine rows no longer show explanatory subtitles in the first scan, and Schedules no longer forces dark mode. Fresh Mobbin MCP references inspected: Opal app/block lists and Opal schedule setup/edit sheets. Verification passed `VerifyBlackWhiteRoutineSimplicityContract.swift`, `VerifyFocusModeStarterKitsContract.swift`, `VerifyScheduleFirstViewportSimplicityContract.swift`, `VerifyNoGreenBrandLeakContract.swift`, iPhone 17 simulator build `/tmp/refocus-dd-focus-subflows-ios`, and screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/paper-blue-focus-subflows-20260617/routines.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/paper-blue-focus-subflows-20260617/schedules.png`, and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/paper-blue-focus-subflows-20260617/guard-times.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, schedule enforcement, Safari Content Blocker enforcement, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone runtime sync.
- Mac Focus First-Viewport Calm: **passed source/Mobbin/contracts/macOS renderer screenshot/iOS build/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. This slice rechecked the current Mac Focus UI after the rejected green screenshot and removed the remaining technical first-viewport copy: `Upgrade` / `$99/year` no longer sits inside the timer panel, selected-state copy says `2 blockers selected` and `Start when ready.`, the repair row says `Turn on websites`, and the macOS QA/deep-link route now writes `Activity` while preserving old stored `Stats` values. Fresh Mobbin MCP references inspected: Opal focus session setup/rows and WhatsApp device status. Verification passed `VerifyMacFocusFriendlyDashboardContract.swift`, `VerifyStartPreflightPreparedCopyContract.swift`, `VerifyMacFocusStartReadinessContract.swift`, `VerifyFocusStartFriendlyProtectionCheckContract.swift`, full non-physical sweep `SUMMARY total=168 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-mac-focus-calm-ios`, native macOS build `/tmp/refocus-dd-mac-focus-calm`, and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/mac-focus-sidebar-brand-20260617/macos-focus-calm-final.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Mac app termination, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Website Help-First Simplicity: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer/iOS build/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. This slice changes iOS and macOS Websites so users see add/list/starter work before the paid `One website list` row, and renames starter packs to `Deep work`, `Social`, `Video`, and `News and shopping`. Verification passed `VerifyWebsiteHelpFirstSimplicityContract.swift`, focused website contracts, `VerifyNoGreenBrandLeakContract.swift`, iPhone 17 simulator build `/tmp/refocus-dd-website-help-ios`, native macOS build `/tmp/refocus-dd-website-help-macos`, full non-physical sweep `SUMMARY total=168 fail=0`, `swift test` 15/15, `git diff --check`, iOS screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/website-help-first-simplicity-20260617/ios-websites-final.png`, and macOS renderer screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/website-help-first-simplicity-20260617/macos-websites-rendered.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Routine First-Scan Simplicity: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. This slice removes the first-scan routine mess left after the brand reset: yellow `Strict` chips, truncated starter names, and technical `blocklist` copy. Starter rows now read `Deep work`, `Study`, `Social`, and `Admin`, with quiet `duration · site count · locked` metadata and one direct row action. Fresh Mobbin MCP references inspected: Opal routine/block-list hierarchy and Things 3 compact list/action rows. Verification passed `VerifyFocusModeStarterKitsContract.swift`, `VerifyBlackWhiteRoutineSimplicityContract.swift`, `VerifyNoGreenBrandLeakContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, full non-physical sweep `SUMMARY total=168 fail=0`, `swift test` 15/15, `git diff --check`, iPhone screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/routine-first-scan-simplicity-20260617/ios-routines-final.png`, iPhone 17 simulator build `/tmp/refocus-dd-routine-firstscan-ios`, and native macOS build `/tmp/refocus-dd-routine-firstscan-macos`. `VerifyPhysicalDeviceReadiness.swift` still fails on empty development-team settings, no Apple Development signing identity, Developer Mode disabled, tunnel disconnected, and DDI services unavailable on Jason's iPhone, so this still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Focus Empty-State Clarity: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. This slice changes the empty Focus first viewport from `No blocks yet.` to `Add sites to start.` and removes the duplicate empty subtitle after screenshot review. Its earlier native empty-protection dialog was later superseded by the branded Empty Protection Start Sheet. Fresh Mobbin MCP references inspected: Opal focus-home/session screens. Verification passed `VerifyFocusStartSoftSetupContract.swift`, `VerifyFocusStartFriendlyProtectionCheckContract.swift`, `VerifyStartPreflightPreparedCopyContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, iPhone 17 simulator build `/tmp/refocus-dd-focus-empty-clarity-ios`, native macOS build `/tmp/refocus-dd-focus-empty-clarity-macos`, full non-physical sweep `SUMMARY total=168 fail=0`, `swift test` 15/15, `git diff --check`, and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-empty-state-clarity-20260617/ios-focus-final.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- iOS Apps Permission Simplicity: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build/full non-physical sweep verification; physical runtime proof blocked** on 2026-06-17. This slice removes the duplicate Apps title, the separate `Allow app blocking` prerequisite card, and the `No apps selected` filler row from the Apps first viewport. The screen now shows one `This iPhone` row, one `Allow` / `Choose` / `Edit` action, selected-row removal via `AppSelectionRemovalRail`, and one Mac/iPhone website note. Fresh Mobbin MCP references inspected: Opal app/category picker rows and WhatsApp linked devices. Verification passed `VerifyAppPermissionSetupFirstViewportContract.swift`, `VerifyAppSelectionDeselectAffordanceContract.swift`, `VerifyMacAndIPhoneLanguageContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, iPhone 17 simulator build `/tmp/refocus-dd-apps-permission-simple-ios`, native macOS build `/tmp/refocus-dd-apps-permission-simple-macos`, full non-physical sweep `SUMMARY total=168 fail=0`, `swift test` 15/15, `git diff --check`, and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/apps-permission-simplicity-20260617/ios-apps-final.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Mac app termination, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Guard Times Simplicity: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build/full non-physical sweep verification** on 2026-06-17. This slice replaces the confusing `Regret Prevention` first scan with `Guard times`, concrete `Late night` and `After focus` rows, and one `Use` or `Upgrade` action, while the global toggle only appears after guard times are enabled. Fresh Mobbin MCP references inspected: Opal Blocks action sheet, Work Hours schedule setup, block type picker, schedule edit rows, and block-list rows. Verification passed iPhone 17 simulator build `/tmp/refocus-dd-guard-times-ios`, native macOS build `/tmp/refocus-dd-guard-times-macos`, full non-physical sweep `SUMMARY total=167 fail=0`, `swift test` 15/15, `git diff --check`, focused guard-times/no-green contracts, and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/guard-times-simplicity-20260617/ios-guard-times-final.png`. `VerifyPhysicalDeviceReadiness.swift` still fails on 8 empty development-team settings, no Apple Development signing identity, Developer Mode disabled, tunnel disconnected, and DDI services unavailable on Jason's paired iPhone, so this still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Schedule First Viewport Simplicity: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build/full non-physical sweep verification** on 2026-06-17. This slice simplifies Schedules from a dense template catalog into compact `Suggested` rows with `Run blocks automatically`, `No schedule yet`, `Pick one below or add your own.`, and one `Add` action per row. It removes the old all-caps starter-template label, visible domain previews, strict/flexible starter badges, `Tune` side action, duplicate empty automation card, and brain-icon header action from the first scan. Fresh Mobbin MCP references inspected: Opal scheduled block list setup, block type picker, work-hours schedule setup, and app-lock bottom sheet. Verification passed iPhone 17 simulator build `/tmp/refocus-dd-schedule-simple-ios`, native macOS build `/tmp/refocus-dd-schedule-simple-macos`, full non-physical sweep `SUMMARY total=167 fail=0`, `swift test` 15/15, `git diff --check`, focused schedule/no-green/status/Mac-schedule guards, and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/schedule-first-viewport-simplicity-20260617/ios-schedules-final.png`. `VerifyPhysicalDeviceReadiness.swift` still fails on 8 empty development-team settings, no Apple Development signing identity, Developer Mode disabled, tunnel disconnected, and DDI services unavailable on Jason's paired iPhone, so this still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Sync Sign-In Mac/iPhone Copy: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build/full non-physical sweep verification** on 2026-06-17. This slice simplifies the paid linked-device sign-in sheet to `Use the same websites`, `One website list for Mac and iPhone.`, `One website list`, `Mac and iPhone`, `Apps stay on each device.`, and `Link iPhone` / `Link Mac`, with neutral linked-device marks instead of positive/status styling. Fresh Mobbin MCP references inspected: WhatsApp linked devices, WhatsApp link-device setup, WhatsApp linked-device row, and Opal account/subscription settings. Verification passed `VerifySyncSignInMacIPhoneCopyContract.swift`, updated StoreKit/Release contracts, iPhone 17 simulator build `/tmp/refocus-dd-sync-signin-copy-ios`, native macOS build `/tmp/refocus-dd-sync-signin-copy-macos`, full non-physical sweep `SUMMARY total=166 fail=0`, `swift test` 15/15, `git diff --check`, and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/sync-signin-mac-iphone-copy-20260617/ios-sync-signin-final.png`. `VerifyPhysicalDeviceReadiness.swift` still fails on empty development-team settings, no Apple Development signing identity, Developer Mode disabled, tunnel disconnected, and DDI services unavailable on Jason's iPhone, so this still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Settings Utility First Viewport / Settings next-step first viewport: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build/full non-physical sweep verification** on 2026-06-17. Settings now opens with one neutral `Mac and iPhone` card and one `Upgrade` action, then `Account and billing`, collapsed `Details`, and ordinary settings rows. The duplicate `syncHealthControlRoom` card was removed, and internal customer-visible `deprecated` wording was removed from Settings. Fresh Mobbin MCP references inspected: WhatsApp settings grouped rows and Opal account/subscription rows. Verification evidence includes iPhone 17 simulator build `/tmp/refocus-dd-settings-simple-ios`, native macOS build `/tmp/refocus-dd-settings-simple-macos`, full non-physical sweep `SUMMARY total=165 fail=0`, `swift test` 15/15, `git diff --check`, screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/settings-utility-first-viewport-20260617/ios-settings-final.png`, and focused guards including `VerifySettingsUtilityFirstViewportContract.swift` and `VerifySettingsNextStepFirstViewportContract.swift`. `VerifyPhysicalDeviceReadiness.swift` still fails on empty development-team settings, no Apple Development signing identity, Developer Mode disabled, tunnel disconnected, and DDI services unavailable on Jason's iPhone, so this still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Black-White Routine Simplicity: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build verification** on 2026-06-17. This slice removes the rejected green/cream routine styling by moving routine metadata to neutral white/steel, deleting the visible routine color picker, putting saved routines before starter routines, removing the duplicate overview card and copy-row action, and using readable `Add`/`On`/`Use` preset actions. Fresh Mobbin MCP references inspected: Opal focus hierarchy, WhatsApp Linked Devices, and Things 3 task lists. Verification passed `VerifyBlackWhiteRoutineSimplicityContract.swift`, `VerifyNoGreenBrandLeakContract.swift`, `VerifyFocusModeStarterKitsContract.swift`, `VerifyStatusLedgerFreshnessContract.swift`, full non-physical sweep `SUMMARY total=164 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-routine-reset-ios`, native macOS build `/tmp/refocus-dd-routine-reset-macos`, and screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/brand-reset-live-20260617/final/ios-routines-final.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/brand-reset-live-20260617/final/ios-new-routine-final.png`, and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/brand-reset-live-20260617/final/ios-focus-final.png`. `VerifyPhysicalDeviceReadiness.swift` still fails on empty development-team settings, no Apple Development signing identity, Developer Mode disabled, tunnel disconnected, and DDI services unavailable on Jason's iPhone, so this still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Paywall Calm Fallback Decision: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build verification** on 2026-06-17. This slice changes the unpaid StoreKit fallback to `One website list`, `$99/year. Mac and iPhone.`, `Annual`, and `Check Apple Plan`, with plan diagnostics behind `Help` and no repeated proof chips in the first buyer scan. Fresh Mobbin MCP references inspected: Ground News annual/monthly paywall, Bear Apple-loading subscription, and WhatsApp Linked Devices. Verification passed full non-physical sweep `SUMMARY total=163 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-paywall-calm-ios`, native macOS build `/tmp/refocus-dd-paywall-calm-macos`, and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/paywall-decision-reset-20260617/ios-paywall-after.png`. `VerifyPhysicalDeviceReadiness.swift` still fails on empty development-team settings, no Apple Development identity, unavailable iPhone CoreDevice tunnel/DDI services, and Developer Mode disabled. This still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Onboarding One-Sentence Sync: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build verification** on 2026-06-17. This slice changes first-run Mac/iPhone setup to `Save sites once. Use them on Mac and iPhone.`, `One website list`, `$99/year. Mac and iPhone.`, and `Apps are chosen on each device.` It removes the old `because Apple does not let app selections sync` explanation from the first scan and keeps macOS starter packs out of the device-linking step. Verification passed full non-physical sweep `SUMMARY total=161 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-onboarding-one-sentence-ios`, native macOS build `/tmp/refocus-dd-onboarding-one-sentence-macos`, and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/onboarding-one-sentence-20260617/ios-onboarding-sync-after.png`. Focused guards included `VerifyOnboardingSyncHonestPolicyCopyContract.swift`, `VerifyPremiumSyncPreparedProofCopyContract.swift`, `VerifyOnboardingWebsitePresetPacksContract.swift`, and `VerifyMacAndIPhoneLanguageContract.swift`. The macOS renderer route landed on Websites rather than the native onboarding sheet, so macOS onboarding screenshot proof is not claimed. `VerifyPhysicalDeviceReadiness.swift` still fails on empty development-team settings, no Apple Development identity, unavailable iPhone CoreDevice tunnel/DDI services, and Developer Mode disabled. This still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Activity Quiet Empty State: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build verification** on 2026-06-17. Empty Activity now opens with `No activity yet`, one short sentence, one `Start Focus` row, and honest `0 min` / `0` metrics instead of the oversized first-focus poster and vague proof chips. Fresh Mobbin MCP references inspected: Opal Focus Score empty states and WhatsApp Broadcast Lists. Verification passed `VerifyActivityQuietEmptyStateContract.swift`, adjacent Activity/primary-tab guards, full non-physical sweep `SUMMARY total=159 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-activity-quiet-ios`, native macOS build `/tmp/refocus-dd-activity-quiet-macos`, and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/activity-quiet-empty-state-20260617/ios-activity-after.png`. `VerifyPhysicalDeviceReadiness.swift` still fails on empty development-team settings, no Apple Development identity, unavailable iPhone CoreDevice tunnel/DDI services, and Developer Mode disabled. This still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Activity Navigation Language: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build verification** on 2026-06-17. This slice changes the iOS tab and macOS sidebar from `Stats` to `Activity`, preserves the old stored macOS `Stats` selection for existing users, and updates Settings sync/export/support language away from stats/level copy. Verification passed `VerifyActivityNavigationLanguageContract.swift`, adjacent primary-tab/iconography/data-export/support-report contracts, iPhone 17 simulator build `/tmp/refocus-dd-activity-language-ios`, native macOS build `/tmp/refocus-dd-activity-language-macos`, and screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/activity-plain-proof-20260617/ios-activity-after.png` plus `/Users/jasonlam/Documents/Re:Focus/scratch/qa/activity-plain-proof-20260617/ios-settings-after.png`. This still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- One-Action Websites Redesign: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer/iOS build/macOS build verification** on 2026-06-17. This slice removes the remaining green-black icon leak, keeps active UI to neutral ink/white/blue, simplifies Focus to one `Add Websites` action, Blocks to two rows, Websites to `Add sites once.`, and Paywall to a visible `ReFocus Annual` row even when raw simulator StoreKit cannot load plans. Verification passed full non-physical sweep `SUMMARY total=161 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-one-action-sites-ios-final`, native macOS build `/tmp/refocus-dd-one-action-sites-macos-final`, screenshots under `/Users/jasonlam/Documents/Re:Focus/scratch/qa/one-action-websites-20260617/final/`, and macOS renderer screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/one-action-websites-20260617/final/macos-websites-unpaid.png`. This still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- White-Blue Buyer Path Reset: **passed source/Mobbin/contracts/iOS simulator screenshot/iOS build/macOS build verification** on 2026-06-17. This slice changes the visual system from the rejected green/olive/cream cast to neutral ink, white action, and one blue sync/proof signal, and simplifies the premium/sign-in path to `One website list` and `$99/year. Save sites once on Mac and iPhone.` Verification passed full non-physical sweep `SUMMARY total=160 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-white-blue-buyer-ios`, native macOS build `/tmp/refocus-dd-white-blue-buyer-macos`, and simulator screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/white-blue-buyer-path-20260617/ios-paywall-unpaid.png` plus `/Users/jasonlam/Documents/Re:Focus/scratch/qa/white-blue-buyer-path-20260617/ios-sync-signin.png`. Physical readiness still fails on empty `DEVELOPMENT_TEAM` settings, no Apple Development signing identity, unavailable iPhone CoreDevice tunnel/DDI services, and Developer Mode disabled. This still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Settings Friendly Details Reset: **passed source/Mobbin/contracts/iOS simulator build/macOS build verification** on 2026-06-17. Settings visible setup language now uses `Premium`, `Apple account`, `Saved sites`, `Details`, `Same`, `Different`, `Linked`, and `Test needed`, with `VerifySettingsFriendlyDetailsContract.swift` guarding against old customer-facing `SETUP PROOF`, `Apple sync account`, `Reconcile Policy`, and `Mac realtime sync` wording. Verification passed full non-physical sweep `SUMMARY total=160 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-settings-friendly-ios`, and native macOS build `/tmp/refocus-dd-settings-friendly-macos`. This still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Protection Overlay Brand Lock: **passed source/Mobbin/contract/iOS simulator/build verification** on 2026-06-16. Regret Prevention and Emergency Exit no longer use old saturated purple/blue protection gradients; `RegretPreventionView` no longer repaints by protection mode; Premium included-feature rows no longer use old named gradient slots. Verification passed full non-physical sweep `SUMMARY total=159 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-protection-brand-ios`, native macOS build `/tmp/refocus-dd-protection-brand-macos`, and screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/protection-overlay-brand-lock-20260616/ios-regret-settings-after.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/protection-overlay-brand-lock-20260616/ios-emergency-exit-after.png`, and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/protection-overlay-brand-lock-20260616/ios-paywall-after.png`. This still does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live Mac/iPhone runtime sync.
- Stone Brand Copy-Final Audit: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer/build verification** on 2026-06-16. The latest pass removes green/blue product chrome and locks active UI to graphite, paper, and warm stone; copy now names `Mac and iPhone` directly, with Websites syncing and Apps staying local. Verification passed full non-physical sweep `SUMMARY total=159 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build `/tmp/refocus-dd-stone-copy-ios`, native macOS build `/tmp/refocus-dd-stone-copy-macos`, and screenshots under `/Users/jasonlam/Documents/Re:Focus/scratch/qa/stone-brand-copy-final-20260616/`. The macOS modal paywall screenshot path rendered Settings, so macOS paywall screenshot proof is not claimed from that file. This still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live two-device runtime sync.
- No-Green Simplicity Sweep: **passed source/Mobbin/contracts/iOS simulator screenshot/macOS renderer/build verification** on 2026-06-16. The latest pass removes the remaining green/status-board feel, locks the brand to warm ink/paper/stone plus rare blue sync proof, and simplifies Mac Focus to one hero, one `Manage` action, one account prompt, and no duplicate header/status/metric sign-in chrome. Verification passed full non-physical sweep `SUMMARY total=159 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build, and native macOS build. Verified screenshots: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/no-green-redesign-20260616/ios-focus.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/no-green-redesign-20260616/ios-websites.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/no-green-redesign-20260616/ios-paywall-unpaid.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/no-green-redesign-20260616/mac-focus-final.png`, and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/no-green-redesign-20260616/mac-websites.png`. This still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live two-device runtime sync.
- Onboarding and Premium simplicity pass: **passed source/Mobbin/contracts/iOS simulator screenshot/build verification** on 2026-06-16. iOS and macOS onboarding now explain the model as one website list, Mac and iPhone, and optional local app blocking; the final ready action no longer forces app setup before the one-minute focus test. Premium now leads with `Same websites on Mac and iPhone`, `$99/year. Add once, use on both.`, and `After subscribing`. Verification passed full non-physical sweep `SUMMARY total=157 fail=0`, `swift test` 15/15, `git diff --check`, iPhone 17 simulator build, native macOS build, and screenshots under `/Users/jasonlam/Documents/Re:Focus/scratch/qa/onboarding-premium-simplicity-20260616/`. Simulator StoreKit has an active entitlement, so the fresh Premium screenshot proves post-purchase setup only. This still does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live Mac/iPhone runtime sync.
- Full Simplicity Brand Audit: **passed source/Mobbin/contracts/iOS simulator screenshot/build verification** on 2026-06-16. Settings now opens with `Mac and iPhone`, `One website list. Apps are chosen on each device.`, one large sign-in/setup action, and device/activity proof below. Blocks keeps `Websites sync. Apps stay local.` with Websites before local app selection, and the Mac sidebar no longer exposes Social as a top-level product mode. Verified screenshots live under `/Users/jasonlam/Documents/Re:Focus/scratch/qa/full-redesign-audit-20260616-simple-brand/`; focused contracts and iOS/macOS builds passed. This still does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live Mac/iPhone runtime sync.
- Simple Brand Reset: **passed source/Mobbin/contracts/iOS simulator screenshot/build verification** on 2026-06-16. Focus now opens with a custom Focus object, one timer, one state line, and one action; Blocks now says `Websites sync. Apps stay local.` and puts the shared Websites row before local iPhone apps. Full non-physical verifier sweep passed with `SUMMARY total=158 fail=0`, `swift test` passed 15/15, `git diff --check` passed, iPhone 17 simulator build passed, and native macOS build passed. Verified screenshots: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/simple-brand-reset-20260616/ios-focus-simple-brand-reset-final.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/simple-brand-reset-20260616/ios-blocks-simple-brand-reset-final.png`, and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/simple-brand-reset-20260616/ios-websites-simple-brand-reset-final.png`. `VerifyPhysicalDeviceReadiness.swift` still fails on empty development-team settings, no Apple Development identity, unavailable iPhone CoreDevice tunnel/DDI services, and disabled Developer Mode, so this still does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live Mac/iPhone runtime sync.
- Brand system reset continuation: **passed source/Mobbin/contracts/iOS simulator/build verification** on 2026-06-16. The latest no-green pass keeps the black/white/stone system, warms graphite surfaces, makes tab icons readable, moves the Mac/iPhone linked website-list card above local blocker rows, and verifies iOS Focus/Blocks/Websites screenshots under `/Users/jasonlam/Documents/Re:Focus/scratch/qa/brand-system-reset-20260616/`. Native macOS builds pass, but the fresh macOS app did not create an accessible foreground window in the current capture path, so this slice does **not** claim fresh macOS screenshot proof. It also does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device runtime sync.
- Warm-white brand simplification: **passed source/build/simulator/renderer verification** on 2026-06-16. The redesign removes the rejected green/coral/clay visual direction in favor of an ink shell, warm-white action, neutral ready states, and blue only for Mac/iPhone sync proof. Websites now hides the Mac/iPhone row when there is no next step, so ready states do not look like a permanent sync dashboard. The app icon was regenerated into the same ink/warm-white/blue palette. Verified screenshots: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-websites-warm-white-2026-06-16.png` and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-macos-websites-warm-white-2026-06-16.png`. This still does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device runtime sync.
- One-list audit reset: **passed source/build/simulator/renderer verification** on 2026-06-16. iOS onboarding now opens around one `Add Website` path, collapsed setup details, and the plain model that websites are shared while app blockers stay local. Mac Schedule mode now renders one hero with one `Manage` row plus Time/Blocks/Device rows; the duplicate lower schedule card, green/olive dashboard feel, and chip parade are gone. Verified screenshots: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-onboarding-one-list-audit-2026-06-16.png` and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-macos-focus-schedule-one-hero-2026-06-16.png`. This does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device runtime sync.
- Focus start repair-only simplification: **passed source/build/simulator/renderer verification** on 2026-06-16. iOS Focus now opens as one simple setup card with `Add Blockers`, while macOS Focus now opens as one hero, one `Start Focus` action, Time/Blocks/Device rows, and at most one compact repair row. The duplicate lower Routine/Blocks setup card is removed, and the first viewport no longer uses green product chrome. Verification passed focused Focus-start contracts, full non-physical verifier sweep `SUMMARY total=156 fail=0`, `git diff --check`, `swift test` 15/15, iPhone 17 simulator build, macOS build, iPhone 17 simulator screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-focus-timer-start-repair-only-2026-06-16.png`, and macOS renderer screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-macos-focus-start-repair-only-2026-06-16.png`. This does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device runtime sync.
- Premium account settings simplification: **passed source/build/simulator verification** on 2026-06-16. Settings Premium now reads as account management, not a billing diagnostics dashboard: `Premium`, one website-list benefit line, `Manage Subscription`, `Refresh Purchase Status`, and collapsed `Support report` details for copy/share/billing support. Verified screenshot: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-settings-premium-account-2026-06-16-v3.png`. This does **not** prove StoreKit sandbox purchase, real renewal handling, or live two-device runtime sync.
- Premium no-green buyer path: **passed source/build/simulator verification** on 2026-06-16. Premium now opens around one plain paid value, `One website list, everywhere`, and Sync Sign-In says `Link Mac and iPhone` / `Use one website list on both devices.` The paid flow removes green status chrome, buyer-facing `blocklist` copy, and first-viewport diagnostic clutter. Verified screenshots: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-paywall-no-green-website-list-2026-06-16.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-sync-signin-no-green-website-list-2026-06-16.png`, and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-paywall-unpaid-no-green-website-list-2026-06-16.png`. This does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or live two-device runtime sync.
- Graphite no-green redesign: **passed source/build/simulator/renderer verification** on 2026-06-16. The app chrome now uses clay actions with graphite neutral ready states, connected-device first viewports avoid amber/green status clutter, Settings requires an opposite-platform device before claiming iPhone+Mac connection, and iOS Websites collapses cramped proof chips into one readable line. Verified screenshots: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-connected-devices-graphite-final-2026-06-16.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-website-list-graphite-compact-final-2026-06-16.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-macos-connected-devices-graphite-final-2026-06-16.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-macos-focus-graphite-final-2026-06-16.png`, and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-macos-websites-graphite-final-2026-06-16.png`. This does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device runtime sync.
- Websites linked-device row: **passed source/build/simulator/renderer verification** on 2026-06-16. iOS/macOS Websites now use a compact `One website list` row with `Add sites once. Use them on Mac and iPhone.` / `Sign in once to link both apps.`, one `Use on both` or `Link` action, and no setup-step/checklist mini dashboard in the first scan. Verified screenshots: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-websites-one-list-simple-2026-06-16.png` and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-macos-websites-one-list-simple-2026-06-16.png`. This does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device runtime sync.
- No-green Mac Focus simplification: **passed source/build/renderer verification** on 2026-06-16. Mac Focus Schedule mode now uses a neutral black wash, coral actions, one Schedule hero, and a single `Manage` path instead of the green/olive backdrop plus schedule-chip/block-preview/lower-card clutter. Verified screenshot: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-macos-focus-schedule-one-hero-2026-06-16.png`. This does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device runtime sync.
- Less-is-more brand audit: **passed source/design/simulator verification** on 2026-06-16. The green-heavy schedule/focus surfaces were reset to neutral warm-stone cards with coral reserved for primary action/status, schedule/template labels were simplified (`Schedule added`, `Latest schedule test`, `Recent tests`, `Use`), and the verified screenshots are `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-schedules-less-green.png` plus `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-macos-schedule-less-green.png`. This does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device runtime sync.
- Website starter lists simplification: **passed source/build/simulator verification** on 2026-06-16. Websites now opens as `Build your website list`, a direct `website.com` add field, one `Mac and iPhone` upgrade/setup row, saved sites first when present, then grouped `Starter lists` with warm-stone secondary `Add` buttons instead of repeated coral cards. Verification passed the full non-physical sweep `SUMMARY total=156 fail=0`, `swift test` 15/15, iPhone 17 simulator build, macOS build, and screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-websites-starter-lists.png` plus `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-macos-websites-starter-lists.png`. This does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device runtime sync.
- Same-sites simplification: **passed source/design/simulator verification** on 2026-06-15. The app now explains cross-device blocking as `Same sites on both`, `Saved sites`, `Turn on this iPhone/Mac`, `Open Mac/iPhone`, and `App blocking stays separate on each device`, backed by WhatsApp/Opal Mobbin references. Final verification passed the non-physical sweep `SUMMARY total=153 fail=0`, `git diff --check`, `swift test` 15/15, iPhone 17 simulator build, macOS build, and screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-brand-reset-ios-focus-final.png` plus `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-brand-reset-ios-connected-devices-final.png`. This does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device runtime sync.
- Xcode iOS platform support: **passed**. `xcodebuild` reports Xcode 26.5 / build 17F42 with iOS device and simulator SDK support present.
- Brand system reset: **passed source/design/simulator verification** on 2026-06-15. SwiftUI source removed literal green/cyan/mint UI tokens from active app surfaces; coral is now the primary action color, porcelain is a neutral brand surface, blue is reserved for sync/proof, and empty same-sites states stay neutral instead of using warning/gold. This does **not** prove real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device runtime sync.
- Xcode project signing: **passed** for team `28B2GM7V22` across the app, iOS extension targets, and macOS Network Filter target.
- Apple Development certificate: **failed** because `security find-identity -v -p codesigning` reports `0 valid identities found`.
- Physical iPhone: **visible but not available for deploy**. The readiness gate sees `Jason's iPhone` / `Jasons-iPhone.coredevice.local` / `379A4140-E63C-5AC5-918A-171C0364CF0E` as `iPhone 15 Pro Max (iPhone16,2)` on iOS 26.5, while `devicectl` reports it unavailable until Developer Mode, tunnel, and DDI services are usable.
- CoreDevice iPhone diagnostics: **failed** because the CoreDevice tunnel is unavailable, Developer Mode is disabled, and DDI services are unavailable.
- Physical iOS Developer Mode: **failed** because CoreDevice reports `Developer Mode disabled` for the paired iPhone. Enable Developer Mode on the iPhone in Settings -> Privacy & Security, then reconnect/unlock/trust it until Xcode can deploy.
- Generic iOS signing settings: **passed** for bundle `Zero.Re-Focus`, `Apple Development`, signing required, and provisioning required.
- Blocking entitlement mapping: **passed** through `Tools/Entitlements/VerifyEntitlements.swift`.
- iOS app extension embedding: **passed** through `Tools/Enforcement/VerifyAppExtensionEmbedding.swift`; the simulator app bundle contains `ReFocusContentBlocker.appex` and `ReFocusDeviceMonitor.appex`.
- macOS Network Filter provider wiring: **passed** through `Tools/Enforcement/VerifyMacNetworkFilterProviderContract.swift`; the provider target, bundle wiring, App Group policy, and host verdict source checks are present.
- Premium sync gating: **passed** through `Tools/StoreKit/VerifyPremiumSyncGatingContract.swift`; unpaid Apple sign-in, diagnostics, deep-link sync, status-panel retry, core coordinator paths, and direct sync-manager paths route to upgrade/disconnect/local-only instead of bootstrapping Supabase device sync.
- Premium setup completion: **passed** through `Tools/StoreKit/VerifyPremiumSetupCompletionContract.swift`; after purchase or restore, active Premium users stay in a setup checklist until Apple account, realtime sync, and current-device registration are ready.
- App Store privacy manifest: **passed** through `Tools/Release/VerifyPrivacyManifestContract.swift`; the main app declares linked/no-tracking app-functionality collection for email address, user/account ID, device ID, user-generated content, contacts/social graph, and product interaction sync; the app and UserDefaults-using extensions declare required-reason API usage for app-only and same-App-Group defaults, and local Debug app bundles contain the expected manifests.
- Account deletion: **passed** through `Tools/Release/VerifyAccountDeletionContract.swift` and live `npm --prefix Tools/Supabase run smoke:delete-account`; Settings exposes a confirmed destructive delete-account path and the deployed Edge Function deletes synced data, social/family/accountability references, challenge participant arrays, and the Supabase auth user.
- App Intent local fallback: **passed** through `Tools/AppIntents/VerifyAppIntentLocalFallbackContract.swift`; App Shortcuts, Focus Filters, Control Center controls, and `refocus://` timer links do not silently drop premium-sync errors and fall back to local timer sessions.
- Website sync feedback: **passed** through `Tools/Sync/VerifyWebsiteSyncFeedbackContract.swift`; iOS and macOS website policy edits expose pending/failed state, retry queued mutations, and keep failed remote deletes queued instead of silently resurrecting domains from realtime.
- Website device pairing: **passed** through `Tools/Sync/VerifyWebsiteDevicePairingContract.swift`; Protection overview, iOS Websites, and macOS Websites now separate solo synced-device status from paired Mac+iPhone readiness and route solo synced users to connected-device setup. Real two-device app-runtime proof still requires signed Mac/iPhone QA.
- Connected-device route: **passed** through `Tools/Sync/VerifyConnectedDeviceRouteContract.swift`; Pair Device now opens a route-first Settings setup panel with the connected-device surface above generic Sync Health, plus pairing checklist and registry refresh. Simulator screenshots: `/tmp/refocus-connected-device-pairing-handoff.png` caught the buried route, and `/tmp/refocus-connected-device-route-first-fixed.png` verifies the route-first paid pairing surface. Real paired-device proof still requires signed app runtime on both devices.
- Activity sync receipt first viewport: **passed source/design/simulator verification** through `Tools/Retention/VerifyActivitySyncReceiptFirstViewportContract.swift`; Activity now opens with `THIS WEEK`, plain weekly copy, one next action, proof metrics, then `SHOWING` source detail and lower `Copy Summary` / `Share` actions. Simulator screenshot: `/tmp/refocus-activity-weekly-summary-after.png`. This does not prove real Screen Time shields, Safari blocking, macOS Network Filter blocking, or live two-device sync.
- Device freshness: **passed** through `Tools/Sync/VerifyDeviceFreshnessContract.swift`; paired-device readiness now requires another device seen within seven days, and stale device records show warning copy instead of current Mac+iPhone readiness. Real freshness proof still requires signed app runtime on both devices.
- Website policy freshness: **passed** through `Tools/Sync/VerifyWebsitePolicyFreshnessContract.swift`, hosted migration `20260120000000_device_website_policy_snapshot.sql`, live schema verification, live REST smoke, and live realtime smoke. Connected-device rows now carry privacy-preserving website policy domain count, SHA-256 fingerprint, and update timestamp; Mac+iPhone website sync requires a recent paired device with a matching non-empty policy fingerprint. Real policy-match proof still requires signed app runtime on both devices.
- Website policy reconcile: **passed** through `Tools/Sync/VerifyWebsitePolicyReconcileContract.swift`; paired-device website fingerprint mismatch states now expose `Reconcile Policy`, retry queued website changes, refresh this device proof, reload paired-device status, and show timestamped `Policy reconciled` feedback. This is source proof only; real policy repair and blocking still require signed iPhone/Mac runtime QA.
- Website policy snapshot history: **passed** through `Tools/Sync/VerifyWebsitePolicySnapshotHistoryContract.swift`; local website-policy versions now persist with count, fingerprint, reason, timestamp, restore domains, iOS/macOS `POLICY HISTORY` restore controls, and Settings Sync History context. This is source proof only; real restored-policy sync and blocking still require signed iPhone/Mac runtime QA.
- Device registry realtime: **passed** through `Tools/Sync/VerifyDeviceRegistryRealtimeContract.swift`, hosted migration `20260121000000_device_registry_realtime_publication.sql`, live schema verification, live realtime smoke, and simulator/macOS builds. `DeviceRegistryManager` now subscribes to Supabase `devices` realtime events and `SyncCoordinator` starts/stops that subscription with paid sync; the hosted realtime smoke proves private `devices` INSERT/UPDATE delivery with website policy fingerprints plus cross-user device-event isolation. Real app-runtime device proof still requires signed app runtime on both devices.
- Policy sync echo prevention: **passed** through `Tools/Sync/VerifyPolicySyncEchoContract.swift`; remote focus modes and schedules apply locally without echoing back to Supabase, and schedule enable/disable toggles sync across devices.
- Policy sync feedback: **passed** through `Tools/Sync/VerifyPolicySyncFeedbackContract.swift`; focus mode and schedule edits expose pending/failed state, retry queued mutations, and keep failed remote deletes queued instead of silently resurrecting routines or automations from realtime.
- Settings policy sync status: **passed** through `Tools/Sync/VerifySettingsPolicySyncStatusContract.swift`; Settings account status, launch readiness, diagnostics, and retry actions include website, routine, and schedule pending/failed state before claiming device sync is healthy.
- Website enforcement source contract: **passed** through `Tools/Enforcement/VerifyWebsiteEnforcementContract.swift`; synced Safari rules are expected to be empty while protection is idle and populated only during active enforcement.
- Timer mode policy enforcement: **passed** through `Tools/Enforcement/VerifyTimerModePolicyEnforcementContract.swift`, live Supabase REST smoke, and live Supabase realtime smoke; iOS, macOS, App Shortcuts, Focus Filters, Control Center, and `refocus://start` use the shared protected-start policy, selected focus modes prepare timer policy before activation, `timer_states` carries selected mode metadata plus active website domains, realtime delivers and clears that snapshot, and empty-protection starts warn/refuse/route before proceeding.
- Timer session finalization: **passed** through `Tools/Sync/VerifyTimerSessionFinalizationContract.swift`, simulator builds, and live Supabase schema/smoke checks; synced/local TimerSyncManager sessions carry `active_session_id`, manual stops finalize incomplete sessions, natural expiry finalizes completed sessions, stats dedupe XP by session id, and focus-session sync upserts by id.
- Start Preflight Prepared Copy: **passed** through `Tools/Sync/VerifyStartPreflightPreparedCopyContract.swift`; iOS/macOS start surfaces now say blocklists and platform paths are prepared/selected for a session, not proven blocking before signed-device runtime proof.
- Mac app setup prepared copy: **passed** through `Tools/Onboarding/VerifyMacAppSetupPreparedCopyContract.swift`; Mac app setup now says selected apps are prepared/focus-only instead of ready-to-block until a running focus session or schedule validates Accessibility enforcement.
- Onboarding proof prepared copy: **passed** through `Tools/Onboarding/VerifyOnboardingProofPreparedCopyContract.swift`; iOS/macOS final onboarding now says first-session setup is prepared for proof instead of ready/protected. This is source/copy proof only; real Screen Time, Safari, Network Filter, and Mac+iPhone sync proof still require signed runtime QA.
- Protection settings prepared copy: **passed** through `Tools/Release/VerifyProtectionSettingsPreparedCopyContract.swift`; Protection overview and Settings now say permission/policy/sync states are prepared proof inputs instead of ready/proven blocking. This is source/copy proof only; real Screen Time, Safari, Accessibility, Network Filter, and Mac+iPhone sync proof still require signed runtime QA.
- Premium sync prepared proof copy: **passed** through `Tools/StoreKit/VerifyPremiumSyncPreparedProofCopyContract.swift`; Premium paywall and onboarding now sell a prepared paid sync proof path instead of calling the sync path, blocklist, or protection ready before paired/runtime proof. This is source/copy proof only; real paid Mac+iPhone sync still requires signed app runtime on both devices.
- Residual proof language cleanup: **passed** through `Tools/Release/VerifyResidualProofLanguageCleanupContract.swift`; remaining Websites, Activity, Settings, Schedule, Guard times, support reports, Connected Devices, and Family copy now says synced/prepared/proven/set/authorized/allowed instead of passive ready or guaranteed blocked promises. This is source/copy proof only; real blocking and trusted locks still require signed runtime QA.
- Iconography polish: **passed source/design/simulator verification** through `Tools/Release/VerifyIconographyPolishContract.swift`; main tabs now use a custom ReFocus tab rail with bespoke focus/protection/progress/control marks, and onboarding setup/proof rows, brand proof treatment, and custom app icon wiring are guarded as design/source quality. This does not prove Screen Time shields, Safari content blocking, macOS Accessibility termination, Network Filter blocking, or real Mac+iPhone sync.
- Signature color and icon reset: **passed source/design/simulator verification** through the updated Protection and Website first-viewport contracts plus screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-websites-coral-reset.png` and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-macos-websites-coral-reset.png`; Blocks/Websites now use a neutral ink base, coral action color, blue sync/proof color, warm repair color, and custom ReFocus linked-device/target marks instead of generic first-viewport SF Symbol boxes. This does not prove Screen Time shields, Safari content blocking, macOS Accessibility termination, Network Filter blocking, StoreKit purchase, or real Mac+iPhone sync.
- Website action iconography parity: **passed source/design verification** through `Tools/Sync/VerifyWebsiteActionIconographyParityContract.swift`; iOS/macOS Websites share named icons for add-domain, test/open, refresh, sync, proof, conflict resolution, policy history, copy/share, pairing, start-focus, diagnostics, and remove actions. This does not prove Safari content blocking, macOS Network Filter blocking, or real two-device sync.
- Premium sync iconography parity: **passed source/design verification** through `Tools/StoreKit/VerifyPremiumSyncIconographyParityContract.swift`; Paywall, Premium setup, and Apple sync activation share named icons for purchase state, device pairing, StoreKit recovery, account/device setup, diagnostics, reports, billing support, and platform readiness. This does not prove StoreKit sandbox purchase, Safari content blocking, macOS Network Filter blocking, or real two-device sync.
- Premium paywall friendly subscription path: **passed source/design/simulator verification** through `Tools/StoreKit/VerifyPremiumAnnualValuePaywallContract.swift`, `Tools/StoreKit/VerifyPremiumPurchaseTrustStateContract.swift`, `Tools/StoreKit/VerifyPaywallStoreKitFailureRecoveryContract.swift`, and screenshots `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-paywall-no-green-website-list-2026-06-16.png` plus `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-paywall-unpaid-no-green-website-list-2026-06-16.png`; the paywall now sells one website list for Mac and iPhone and keeps plan-loading recovery friendly. This does not prove StoreKit sandbox purchase, real renewal handling, Screen Time shields, Safari content blocking, macOS Network Filter blocking, or live two-device sync.
- Premium active setup friendly first action: **passed source/design/simulator verification** through `Tools/StoreKit/VerifyPremiumSetupNextActionFirstContract.swift` and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-paywall-no-green-website-list-2026-06-16.png`; active Premium now confirms `Premium is on`, shows one `Link Mac and iPhone` setup card, and moves users to `Link This Device` or `Start First Focus` before technical setup rows. This does not prove StoreKit sandbox purchase, real Screen Time shields, Safari content blocking, macOS Network Filter blocking, or live two-device sync.
- First Launch Add Blockers Primary: **passed source/design/simulator verification** through `Tools/Onboarding/VerifyFirstLaunchAddBlockersPrimaryContract.swift`, iPhone 17 simulator build, clean simulator reinstall, and screenshots `/tmp/refocus-first-launch-add-blockers-after.png`, `/tmp/refocus-first-launch-tab-clearance-after.png`, and `/tmp/refocus-quick-block-editor-friendly.png`; empty first launch now leads with `Add Blockers`, the root-mounted setup sheet opens from the routed path, and duplicate lower detail stays clear of the floating tab bar. This does not prove real Screen Time shields, Safari content blocking, macOS Network Filter blocking, StoreKit sandbox purchase, or live two-device sync.
- Blocks Hub Plain Language: **passed source/design/simulator verification** through the updated Protection overview first-viewport, honest-readiness, local-target-count, website-device-pairing, and website-policy freshness contracts plus iPhone 17 screenshot `/tmp/refocus-blocks-hub-plain-language-after.png`; the hub now leads with `One blocklist`, `Apps on this iPhone`, `Websites`, and `Sync websites on iPhone + Mac` instead of technical policy copy. This does not prove real Screen Time shields, Safari content blocking, macOS Network Filter blocking, StoreKit sandbox purchase, or live two-device sync.
- Block on iPhone + Mac simple checklist: **passed source/design/simulator verification** through the full non-physical verifier sweep (`SUMMARY total=152 fail=0`), `swift test` 15/15, `git diff --check`, iPhone 17 simulator build, macOS build, and screenshot `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-block-on-iphone-mac-simple.png`; Websites, Focus, Mac Focus, and Blocks now explain the model as `Website list`, `This iPhone blocks` / `This Mac blocks`, and `Your Mac blocks` / `Your iPhone blocks`. This does not prove real Screen Time shields, Safari content blocking, macOS Network Filter blocking, StoreKit sandbox purchase, or live two-device runtime sync.
- Settings next-step first viewport: **passed source/design/simulator verification** through `Tools/Release/VerifySettingsNextStepFirstViewportContract.swift` and screenshot `/tmp/refocus-settings-soft-sync.png`; Settings now opens with `Your setup`, a calm `Next` card, one primary sync/setup action, no first-card score chip, and lower `Details` for metrics, history, diagnostics, and report sharing. This does not prove real Screen Time shields, Safari content blocking, macOS Network Filter blocking, StoreKit sandbox purchase, or live two-device sync.
- Connected Devices Friendly Pairing: **passed source/design/simulator verification** through `Tools/Sync/VerifyConnectedDeviceFriendlyPairingContract.swift`, `Tools/Sync/VerifyConnectedDeviceRouteContract.swift`, `Tools/Sync/VerifyConnectedDevicePairingHandoffContract.swift`, `Tools/Sync/VerifyConnectedDevicePairingProofContract.swift`, and screenshots `/tmp/refocus-connected-devices-friendly.png` plus `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-connected-devices-coral-action.png`; direct connected-device routes now show one focused iPhone + Mac linked-device surface with a coral next action, blue linked/synced proof, human states like `Linked` and `Connected`, and the proof layer behind `Details`, instead of stacking the generic Settings dashboard under the route. This does not prove real paired-device sync, Screen Time shields, Safari content blocking, macOS Network Filter blocking, StoreKit sandbox purchase, or live two-device runtime sync.
- Connected device setup proof: **passed source/design verification** through `Tools/Sync/VerifyConnectedDevicePairingProofContract.swift`; Settings connected-device setup now exposes copy/share setup proof with this-device, other-device, saving, saved-sites evidence, and signed-device caveat. This does not prove real paired-device sync, Screen Time shields, Safari content blocking, or macOS Network Filter blocking.
- Connected device setup steps: **passed source/design verification** through `Tools/Sync/VerifyConnectedDevicePairingHandoffContract.swift`; Settings connected-device setup now exposes a collapsed next-step surface with copy/share setup steps, existing repair/setup/proof routing, and signed-device caveat. This does not prove real paired-device sync, Screen Time shields, Safari content blocking, or macOS Network Filter blocking.
- Settings setup summary: **passed source/design verification** through `Tools/Sync/VerifySettingsSyncHealthReportContract.swift`; Settings now exposes copy/share summary proof with support ID, ready steps, next action, device state, privacy-safe website-policy fingerprint prefix, recent sync history, and signed-device caveat. This does not prove real paired-device sync, Screen Time shields, Safari content blocking, or macOS Network Filter blocking.
- macOS Network Filter provider contract: **passed** through `Tools/Enforcement/VerifyMacNetworkFilterProviderContract.swift`; the macOS filter target/provider/source wiring exists and Debug builds locally, but Release/runtime filtering still requires Apple Network Extension entitlement approval, a configured team, signing, installation, and macOS filter activation QA.
- Schedule enforcement source contract: **passed** through `Tools/Enforcement/VerifyScheduleEnforcementContract.swift`; foreground schedule windows use schedule-specific app/site policy, DeviceActivity monitor packaging is present, and background DeviceActivity registration now creates one weekday-specific monitor name plus App Group payload for each selected schedule day.
- First-session readiness: **passed** through `Tools/Onboarding/VerifyFirstSessionReadinessContract.swift`; iOS onboarding now ends with a first-session checklist for local app blocking, website policy, Safari blocker, and Mac+iPhone sync, then opens Blocks setup so first use creates a real protection policy.
- macOS first-session readiness: **passed** through `Tools/Onboarding/VerifyMacFirstSessionReadinessContract.swift`; macOS onboarding now scores app permission, app policy, website policy, Network Filter state, and Mac+iPhone sync before routing to Apps, Websites, Settings, or Focus. Runtime Network Filter and real cross-device proof still require signed Mac/iPhone QA.
- Safari onboarding honest enforcement copy: **passed** through `Tools/Onboarding/VerifySafariOnboardingHonestEnforcementCopyContract.swift`; iOS Safari setup now says enabled content-blocker rules are prepared for active proof and does not claim real website blocking before signed-device validation.
- Website platform prepared status copy: **passed** through `Tools/Onboarding/VerifyWebsitePlatformPreparedStatusContract.swift`; iOS/macOS website setup and test chips now say Safari/Network Filter policy is prepared instead of ready until active signed-device proof validates blocking.
- Onboarding website preset packs: **passed** through `Tools/Onboarding/VerifyOnboardingWebsitePresetPacksContract.swift`; iOS Safari setup and macOS Sync setup can seed the shared first-run website policy through `WebsiteSyncManager.addWebsite`. This still proves source behavior only; real Safari/Network Filter blocking remains gated by signed-device runtime QA.
- Focus mode starter kits: **passed** through `Tools/Onboarding/VerifyFocusModeStarterKitsContract.swift`; starter kits create selected focus modes with duration, strictness, and website domains, then hand off to guarded start or edit. This still proves source behavior only; real app shields and browser blocking remain gated by signed-device runtime QA.
- Schedule starter templates: **passed** through `Tools/Onboarding/VerifyScheduleStarterTemplatesContract.swift`; starter templates create enabled recurring schedules with synced website domains, then hand off to manual start or edit. This still proves source behavior only; real schedule shields, Safari blocking, and macOS Network Filter blocking remain gated by signed-device runtime QA.
- Schedule activation checklist: **passed** through `Tools/Onboarding/VerifyScheduleActivationChecklistContract.swift`; template-created schedules show schedule, website, sync, paired-device, and platform readiness before activation. This still proves source behavior only; real schedule shields, Safari blocking, and macOS Network Filter blocking remain gated by signed-device runtime QA.
- Schedule 60-second test run: **passed** through `Tools/Onboarding/VerifyScheduleProofTestRunContract.swift`; schedules now expose `Run 60s Test` and show `Test Active` while a bounded proof run uses the real schedule enforcement path. This still proves source behavior only; real schedule shields, Safari blocking, and macOS Network Filter blocking remain gated by signed-device runtime QA.
- Schedule test receipt: **passed** through `Tools/Onboarding/VerifyScheduleProofReceiptContract.swift`; completed or stopped schedule proof runs now leave a copyable/shareable record with status, test window, and target counts. This still proves source behavior only; real schedule shields, Safari blocking, and macOS Network Filter blocking remain gated by signed-device runtime QA.
- Supabase live schema: **passed on 2026-06-13** through `swift Tools/Supabase/VerifySupabaseContract.swift --live`; hosted public REST schema still matches the app-critical table, column, RPC, realtime-publication, and hard-mode reward contracts.
- Supabase authenticated write/realtime smoke: **not rerun on 2026-06-13** because this shell does not have `REFOCUS_SUPABASE_SERVICE_ROLE_KEY` and the Supabase CLI is not installed/logged in. The last recorded authenticated REST/realtime smoke proof remains 2026-06-07. Do not call paid website sync freshly proven until the service-role smoke and realtime smoke are rerun or a signed two-device runtime test captures the same behavior.

## Setup Required Before Runtime Blocking QA

1. Make `Jason's iPhone` deployable from Xcode: keep it unlocked/trusted/online and enable Developer Mode in Settings -> Privacy & Security until CoreDevice reports an available tunnel and DDI services.
2. Sign into Xcode with the Apple developer account for ReFocus.
3. Install or create a valid `Apple Development` signing identity on this Mac.
4. Set `DEVELOPMENT_TEAM` for the ReFocus app, ReFocusContentBlocker, ReFocusDeviceMonitor, and ReFocusNetworkFilter target build configurations.
5. Confirm the Apple developer account has the macOS Network Extension content-filter entitlement approved before release/archive validation.
6. Rerun:

```bash
swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift
```

Latest rerun on 2026-06-17 still fails physical readiness: 8 `DEVELOPMENT_TEAM` settings are empty, no valid Apple Development signing identity is installed, Jason's iPhone is visible and paired on iOS 26.5 but deploy-blocked, Developer Mode is disabled, the CoreDevice tunnel is disconnected, and DDI services are unavailable.

## Required Runtime Proof After The Gate Passes

1. Build and install on the available physical iPhone:

```bash
xcodebuild -scheme ReFocus -destination 'platform=iOS,id=<physical-device-id>' build
```

2. Sign into the same paid/test account on iPhone and macOS.
3. Authorize Screen Time in the iOS app.
4. Select at least one app/category with `FamilyActivityPicker`.
5. Select a focus mode with app/category and website targets, start a focus session, and verify the selected app is shielded.
6. Verify the same timer state appears on the Mac and that the synced `active_session_id` plus `active_website_domains` snapshot match the selected focus session/mode.
7. Create or enable a schedule with app/category picks, wait for its interval, and verify DeviceActivity schedule shields apply without the app foregrounded.
8. Enable the ReFocus Safari Content Blocker in iOS Settings.
9. Add a website in ReFocus, refresh rules, and verify Safari blocks both the root domain and a subdomain during active protection.
10. On macOS, add and remove a website and verify realtime sync appears on iPhone without relaunch.
11. Verify Settings and Website surfaces on both devices show a recent matching website policy fingerprint after both apps refresh; deliberately stale one app if possible and confirm the UI does not show current Mac+iPhone readiness.
12. On macOS, install the signed app with the Network Filter extension, activate the filter, and verify a synced blocked domain and subdomain are dropped during active protection.
13. Stop the session or wait for the schedule to end and verify app shields and website rules relax as expected.

Do not mark physical iOS blocking or full app-runtime cross-device sync as complete until the runtime proof above is captured.

## 2026-06-16 Clay Brand And One-List Redesign Audit

This pass is source/design/simulator proof only. It does not prove real iOS Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device sync.

Source changes covered:
- Clay action token, neutral ready state, and no green product chrome.
- Protection overview states `Choose blocks` and `Your blocks`.
- Websites on iOS and macOS use one `One website list` row and the same Mac and iPhone copy.
- Premium paywall shows one buyer promise plus one short `How it works` proof.
- Sync sign-in uses the WhatsApp-style linked-device model: one list, one action, apps stay local.
- Simulator/design screenshots captured: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-paywall-clay-one-list.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-sync-signin-clay-one-list.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-websites-clay-one-list.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-blocks-clay-one-list.png`, `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-ios-focus-schedule-panel-clay-compact.png`, and `/Users/jasonlam/Documents/Re:Focus/scratch/qa/refocus-macos-websites-clay-one-list.png`.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-17 Paid Handoff Simplicity

This pass is source/design/simulator proof only. It simplifies the Premium and Sync Sign-In handoff around one paid outcome and one linked-device action.

Fresh non-physical verification passed with `SUMMARY total=158 fail=0`. This includes the paid website-sync guard that keeps the main paid value on same saved websites while keeping app choices per-device.

It does not prove:
- Real StoreKit sandbox purchase or restore.
- Real iOS Screen Time app shields.
- Real Safari Content Blocker enforcement.
- Real macOS Network Filter blocking.
- Live two-device sync between physical Mac and iPhone.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-18 Premium Paywall Value

This pass is source/StoreKit-config proof only. It makes the $99/year value path clearer before physical purchase testing.

Verification:
- `swift Tools/Release/VerifyPremiumPaywallValueContract.swift`

It does not prove App Store sandbox purchase or restore yet.

What the physical StoreKit test must still collect:
- The annual product loads as `com.refocus.premium.yearly`.
- The paywall shows the annual plan and `Start annual`.
- A sandbox purchase flips Premium on.
- Premium activation registers this device and enables paid sync.
- Restore/refresh purchase works after reinstall or on the other device.
- The same Apple account on Mac and iPhone sees the same saved website list.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-18 Website Protection Test Card Retirement

This pass is source/UI proof only. It removes the unused standalone `Test website protection` card so physical QA starts from the same customer path users see.

Verification:
- `swift Tools/Enforcement/VerifyWebsiteProtectionTestContract.swift`

It does not prove physical iOS or macOS browser blocking yet.

What the physical test must still collect:
- Add a saved site.
- Confirm the next-action row routes setup before any browser opens.
- Start Focus.
- Use `Try site` only while Focus is active.
- On macOS, confirm diagnostics later show a runtime receipt such as `Last blocked <domain>` after a fresh browser navigation/reload.
- On iOS, confirm Safari Content Blocker and Screen Time behavior on a physical device.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-17 Friendly Website Refresh Copy

This pass is source/copy proof only. It makes website refresh and mismatch states easier to understand, but it does not prove real blocking or real two-device sync.

Verification:
- `swift Tools/Release/VerifyFriendlyWebsiteRefreshCopyContract.swift`

It does not prove:
- Real iOS Screen Time shields.
- Real Safari Content Blocker enforcement.
- Real macOS Network Filter blocking.
- Live runtime sync between a physical Mac and iPhone.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-17 Mac Website Blocking Gate

This pass fixes the source-level product bug shown in the Tinder screenshot: saved website rows cannot present `Start Focus` as the primary action while macOS website blocking is off.

Verification:
- `swift Tools/Release/VerifyMacWebsiteBlockingGateContract.swift`
- Screenshot evidence: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/mac-website-blocking-gate-20260617/mac-websites-turn-on-blocking.png`

It does prove:
- The Mac Websites UI routes saved-site start actions through `Turn On Blocking` while the Network Extension is off.
- The Mac Websites action attempts the awaited Network Extension enable path before falling back to System Settings.
- The warning copy plainly says the browser will not block until Mac blocking is on.

It does not prove:
- A signed macOS Network Filter was accepted by System Settings.
- Chrome, Safari, or another browser actually dropped a blocked domain on this Mac.
- Real iOS Screen Time shields, Safari Content Blocker enforcement, StoreKit purchase, or live Mac/iPhone runtime sync.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, DDI services, and macOS Network Filter approval are fixed.

## 2026-06-18 Physical Readiness Bounded Runner

This pass fixes the readiness gate's boundedness. It does not prove physical blocking yet.

Verification:
- `swift Tools/Devices/VerifyPhysicalReadinessBoundedRunnerContract.swift`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `swift build -c release --jobs 1`
- scoped `git diff --check`

It does prove:
- The readiness runner no longer waits on `readDataToEndOfFile()` after subprocess termination.
- Xcode/CoreDevice command output is captured while the command runs.
- Long phases print `[readiness]` checkpoints instead of staying blank.
- Subprocesses stay bounded with 60-120 second timeouts.
- Timed-out subprocesses receive terminate, then force-kill if needed.
- Source/build refreshes are skipped when signing/device prerequisites already make physical proof impossible.
- The current run now returns a clear blocked report instead of requiring manual interruption.

It does not prove:
- StoreKit sandbox purchase.
- A signed iPhone or Mac install.
- Live Supabase sync across a real Mac and iPhone session.
- Real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or Mac app termination.

## 2026-06-18 Sync Sign-In Next Step

This pass makes the paid post-sign-in path point to the next real setup action. It does not prove StoreKit purchase or live Mac/iPhone sync yet.

Verification:
- `swift Tools/StoreKit/VerifySyncSignInNextStepContract.swift`
- `swift Tools/StoreKit/VerifySyncSignInDeviceSetupCopyContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSetupNextActionFirstContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSetupCompletionContract.swift`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `swift build -c release --jobs 1`
- iPhone 17 simulator build log: `/tmp/refocus-sync-signin-next-step-ios-build.log`
- native macOS build log: `/tmp/refocus-sync-signin-next-step-macos-build.log`
- scoped `git diff --check`

It does prove:
- The source has a dedicated paid authenticated next-step panel.
- The visible action can route to Websites, Connected Devices, Focus, or Diagnostics.
- The old generic setup loop is no longer the authenticated paid success state.

It does not prove:
- StoreKit sandbox purchase.
- A signed iPhone or Mac install.
- Live Supabase sync across a real Mac and iPhone session.
- Real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, or Mac app termination.

## 2026-06-18 Mac Website Session-Gated Filter

This pass fixes a source-level blocker policy boundary. It does not prove a signed macOS Network Filter actually blocked traffic yet.

Verification:
- `swift Tools/Enforcement/VerifyMacWebsiteSessionGatedFilterContract.swift`
- `swift Tools/Enforcement/VerifyMacNetworkFilterProviderContract.swift`
- `swift Tools/Release/VerifyMacWebsiteBlockingGateContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteBlockingTestRowContract.swift`
- `swift build -c release --jobs 1`
- iPhone 17 simulator build log: `/tmp/refocus-mac-session-gated-filter-ios-build.log`
- native macOS build log: `/tmp/refocus-mac-session-gated-filter-macos-build.log`
- scoped `git diff --check`

It does prove:
- Saved website sync no longer writes every saved domain directly into the macOS Network Filter.
- Saved website changes still notify `BlockEnforcementManager`.
- Saved website changes still update device policy fingerprints for Mac/iPhone sync proof.
- The Mac Network Filter receives `activeWebsiteDomains` from `BlockEnforcementManager`, and that set is empty when no protection context is active.

It does not prove:
- A signed macOS Network Filter was accepted by System Settings.
- Chrome, Safari, or another browser actually dropped a blocked domain on this Mac.
- Real iOS Screen Time shields, Safari Content Blocker enforcement, StoreKit purchase, or live Mac/iPhone runtime sync.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, DDI services, and macOS Network Filter approval are fixed.

## 2026-06-18 Start Action Timer Icon Reset

This pass makes the visible start-focus icon vocabulary more coherent. It does not prove signed runtime blocking.

Verification:
- `swift Tools/Release/VerifyStartActionTimerIconContract.swift`
- `swift Tools/Sync/VerifyWebsiteActionIconographyParityContract.swift`
- focused icon vocabulary contracts
- `swift build -c release --jobs 1`
- temp-copy iPhone 17 simulator build log: `/tmp/refocus-start-timer-icon-ios-build.log`
- temp-copy native macOS build log: `/tmp/refocus-start-timer-icon-macos-build.log`
- scoped `git diff --check`

It does prove:
- Website Start Focus uses `ReFocusIconography.Website.focusStart`, which now resolves to `timer`.
- Routine Start Focus uses `ReFocusIconography.Tab.focus`.
- Schedule Start Now uses `ReFocusIconography.Tab.focus`.
- Audited visible start-focus paths no longer use `play.fill`.

It does not prove:
- StoreKit sandbox purchase.
- Signed-device install.
- Real Screen Time shields.
- Safari Content Blocker enforcement.
- macOS Network Filter blocking.
- Mac app termination.
- Live Mac/iPhone runtime sync.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, DDI services, and macOS Network Filter approval are fixed.

## 2026-06-18 Website Blocking Test Row Simple Copy

This pass makes the website test row easier to understand after the Tinder screenshot. It does not prove a signed macOS Network Filter actually blocked traffic yet.

Verification:
- `swift Tools/Enforcement/VerifyWebsiteBlockingTestRowSimpleCopyContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteBlockingTestRowContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteProtectionTestContract.swift`
- `swift Tools/Sync/VerifyWebsitePlainLanguageFirstViewportContract.swift`
- `swift Tools/Sync/VerifyWebsiteSavedSitesBeforePacksContract.swift`
- `swift Tools/Sync/VerifyWebsiteHelpFirstSimplicityContract.swift`
- `swift build -c release --jobs 1`
- temp-copy iPhone 17 simulator build
- temp-copy native macOS build
- scoped `git diff --check`

It does prove:
- Setup-off state now says `Sites are saved. Turn this iPhone on before Focus can block them.` or `Sites are saved. Turn this Mac on before Focus can block them.`
- Focus-off state now says `Start Focus, then try one saved site.`
- The focus-off action is `Start`.
- The active Focus action is `Try site`.
- The row still refuses to open a distracting domain until platform blocking is on and Focus is active.

It does not prove:
- A signed macOS Network Filter was accepted by System Settings.
- It does not prove Chrome, Safari, or another browser actually dropped a blocked domain.
- Real iOS Screen Time shields, Safari Content Blocker enforcement, StoreKit purchase, or live Mac/iPhone runtime sync.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, DDI services, and macOS Network Filter approval are fixed.

## 2026-06-18 Website Blocking Test Row

This pass makes the website test path harder to misuse. It does not prove a signed macOS Network Filter actually blocked traffic yet.

Verification:
- `swift Tools/Enforcement/VerifyWebsiteBlockingTestRowContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteProtectionTestContract.swift`
- `swift Tools/Sync/VerifyWebsitePlainLanguageFirstViewportContract.swift`
- `swift Tools/Sync/VerifyWebsiteSavedSitesBeforePacksContract.swift`
- `swift Tools/Sync/VerifyWebsiteHelpFirstSimplicityContract.swift`
- `swift build -c release --jobs 1`
- iPhone 17 simulator build log: `/tmp/refocus-website-blocking-test-row-ios-build.log`
- native macOS build log: `/tmp/refocus-website-blocking-test-row-macos-build.log`
- scoped `git diff --check`

It does prove:
- iOS and macOS Websites expose one compact next-action row after saved sites and before optional starter packs.
- The row routes setup-off users to setup instead of opening the distracting website.
- The row routes focus-off users to the guarded 60-second Runtime Proof Test.
- The row only opens a saved domain when Focus is already active.

It does not prove:
- A signed macOS Network Filter was accepted by System Settings.
- Chrome, Safari, or another browser actually dropped a blocked domain on this Mac.
- Real iOS Screen Time shields, Safari Content Blocker enforcement, StoreKit purchase, or live Mac/iPhone runtime sync.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, DDI services, and macOS Network Filter approval are fixed.

## 2026-06-17 Website Domain Normalization

This pass hardens source-level website policy matching. It does not prove a signed macOS Network Filter actually blocked traffic yet.

Verification:
- `swift Tools/Enforcement/VerifyWebsiteDomainNormalizationContract.swift`
- `Tests/ReFocusTests/BlockedWebsiteNormalizationTests.swift`
- `Tests/ReFocusTests/WebsiteSyncMutationPlannerTests.swift`

It does prove:
- Full pasted URLs, ports, queries, fragments, credentials, wildcard prefixes, `www.`, and trailing DNS dots normalize to one saved website domain.
- `BlockedWebsite.matches` normalizes tested hosts before comparing.
- The macOS `NetworkFilterProvider` mirrors the same cleanup before root/subdomain matching.
- Lookalike domains such as `tinder.com.evil.example` are not treated as matches.

It does not prove:
- A signed macOS Network Filter was accepted by System Settings.
- Chrome, Safari, or another browser actually dropped a blocked domain on this Mac.
- Real iOS Screen Time shields, Safari Content Blocker enforcement, StoreKit purchase, or live Mac/iPhone runtime sync.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, DDI services, and macOS Network Filter approval are fixed.

## 2026-06-17 Settings Quiet List First Viewport

This pass is source/design/simulator proof only. It collapses Settings device, website, and activity proof rows behind Details so the first viewport is a simple account/control list.

It does not prove:
- Real StoreKit sandbox purchase or restore.
- Real iOS Screen Time app shields.
- Real Safari Content Blocker enforcement.
- Real macOS Network Filter blocking.
- Live two-device sync between physical Mac and iPhone.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-17 Settings Single Upgrade First Viewport

This pass is source/design/simulator proof only. It removes the duplicate unpaid `Same websites` upgrade card from normal Settings so the first viewport has one Mac/iPhone paid action instead of two.

It does not prove:
- Real StoreKit sandbox purchase or restore.
- Real iOS Screen Time app shields.
- Real Safari Content Blocker enforcement.
- Real macOS Network Filter blocking.
- Live two-device sync between physical Mac and iPhone.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

Latest readiness run for this pass:
- Passed Xcode/iOS SDK support, generic iOS signing settings, entitlement mapping, extension embedding, and macOS Network Filter wiring.
- Failed `DEVELOPMENT_TEAM`: 8 empty settings across app/extension targets.
- Failed Apple Development identity: 0 valid identities found.
- Failed physical iPhone availability: Jason's iPhone is paired and visible, but tunnel/DDI are unavailable and Developer Mode is disabled.

Do not claim real Screen Time shields, Safari blocking, macOS Network Filter blocking, StoreKit purchase, or live two-device sync until those failures are fixed and the runtime checklist passes.

## 2026-06-17 Activity Quiet Empty State

This pass is source/design/simulator proof only. It simplifies empty Activity from an onboarding poster into a quiet weekly status with one action and honest zero metrics.

Verification passed: focused Activity guards, status-ledger guard, `git diff --check`, `swift test` (15 tests), full non-physical contract sweep (`SUMMARY total=159 fail=0`), iPhone 17 simulator build/screenshot, and macOS build.

It does not prove:
- Real StoreKit sandbox purchase or restore.
- Real iOS Screen Time app shields.
- Real Safari Content Blocker enforcement.
- Real macOS Network Filter blocking.
- Live two-device sync between physical Mac and iPhone.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

Latest readiness run for this pass:
- Passed Xcode/iOS SDK support, generic iOS signing settings, entitlement mapping, extension embedding, and macOS Network Filter wiring.
- Failed `DEVELOPMENT_TEAM`: 8 empty settings across app/extension targets.
- Failed Apple Development identity: 0 valid identities found.
- Failed physical iPhone availability: Jason's iPhone is paired and visible, but tunnel/DDI are unavailable and Developer Mode is disabled.

## 2026-06-17 Paywall Calm Fallback Decision

This pass is source/design/simulator proof only. It simplifies the unpaid StoreKit fallback from technical loading language into one buyer decision: one website list, $99/year, Mac and iPhone, and a plain Apple-plan check.

Verification passed: focused paywall guards, status-ledger guard, `git diff --check`, `swift test` (15 tests), full non-physical contract sweep (`SUMMARY total=163 fail=0`), iPhone 17 simulator build/screenshot, and macOS build.

It does not prove:
- Real StoreKit sandbox purchase or restore.
- Real iOS Screen Time app shields.
- Real Safari Content Blocker enforcement.
- Real macOS Network Filter blocking.
- Live two-device sync between physical Mac and iPhone.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

Latest readiness run for this pass:
- Passed Xcode/iOS SDK support, generic iOS signing settings, entitlement mapping, extension embedding, and macOS Network Filter wiring.
- Failed `DEVELOPMENT_TEAM`: 8 empty settings across app/extension targets.
- Failed Apple Development identity: 0 valid identities found.
- Failed physical iPhone availability: Jason's iPhone is paired and visible, but tunnel/DDI are unavailable and Developer Mode is disabled.

## 2026-06-16 Mac Graphite Reset

This pass is source/design proof only. It does not prove real iOS Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, StoreKit purchase, or live two-device sync.

Source changes covered:
- Graphite shell, paper action, and soft-blue sync/proof tokens replace the remaining green/muddy brand direction.
- Mac Focus now uses one timer-led hero, one ReFocus object, one action, and one quiet Time/Blocks/Device row.
- Website copy now says `same websites`, `same sites`, and `both devices` instead of visible `website list` language.
- Guardrails include `VerifyNoGreenBrandLeakContract.swift`, `VerifyMacFocusFriendlyDashboardContract.swift`, `VerifySyncSignInActivationCockpitContract.swift`, and `VerifyIconographyPolishContract.swift`.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-17 Icon Meaning Reset

This pass is source/design/simulator proof only. It replaces awkward repeated chain-link sync icons with clearer list/device meanings:
- `list.bullet.rectangle` for the shared website list.
- `macbook.and.iphone` for Mac/iPhone device linking.
- Text-only recovery CTA in `SyncSignInView`.
- Unboxed bottom tab icons.

Verification passed:
- `swift Tools/Release/VerifyIconographyPolishContract.swift`
- `swift Tools/StoreKit/VerifySyncSignInMacIPhoneCopyContract.swift`
- `swift Tools/StoreKit/VerifySyncSignInActivationCockpitContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceFriendlyPairingContract.swift`
- `swift Tools/Sync/VerifyWebsiteActionIconographyParityContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSyncIconographyParityContract.swift`
- raw chain-link scan outside negative verifier assertions
- `git diff --check`
- `swift test` (15 tests)
- iPhone 17 simulator build `/tmp/refocus-dd-icon-reset-ios`
- native macOS build `/tmp/refocus-dd-icon-reset-macos`
- iOS/macOS screenshots under `/Users/jasonlam/Documents/Re:Focus/scratch/qa/icon-meaning-reset-20260617/`

It does not prove:
- Real StoreKit sandbox purchase or restore.
- Real iOS Screen Time app shields.
- Real Safari Content Blocker enforcement.
- Real macOS Network Filter blocking.
- Live two-device sync between physical Mac and iPhone.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-17 App Icon Website List Mark

This pass is source/design/generated-asset proof only. It replaces the selected app icon's face-like colon/window mark with a saved website list and quiet block stroke.

Generated proof:
- `swift Tools/IconFactory/GenerateReFocusAppIcon.swift`
- `/Users/jasonlam/Documents/Re:Focus/ReFocus/Assets.xcassets/AppIcon.appiconset/refocus-app-icon-focus-window.png`
- `/Users/jasonlam/Documents/Re:Focus/ReFocus/Assets.xcassets/AppIcon.appiconset/refocus-app-icon-focus-window-dark.png`
- `/Users/jasonlam/Documents/Re:Focus/ReFocus/Assets.xcassets/AppIcon.appiconset/refocus-app-icon-focus-window-tinted.png`
- `/Users/jasonlam/Documents/Re:Focus/ReFocus/Assets.xcassets/AppIcon.appiconset/refocus-app-icon-mac-16.png` through `refocus-app-icon-mac-512.png`
- `/Users/jasonlam/Documents/Re:Focus/scratch/icon-concepts/refocus-icon-contact-sheet.png`

Verification:
- `swift Tools/Release/VerifyAppIconWebsiteListContract.swift`
- `sips -g pixelWidth -g pixelHeight ReFocus/Assets.xcassets/AppIcon.appiconset/*.png`

This pass does not prove physical blocking, StoreKit purchase, or live Mac/iPhone sync.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-17 Physical Readiness Verifier Hardening

This pass narrows the physical proof gate so it fails on real external setup blockers instead of a brittle Xcode timing window.

Changes:
- Generic iOS signing build settings now uses the temp-copy Xcode source path in `Tools/Devices/VerifyPhysicalDeviceReadiness.swift`, matching the verified `/tmp` build workflow instead of reading the Documents/File Provider project path directly.
- Connected-device copy in Settings uses the actual recent device name instead of binding and ignoring it.
- The previous `SettingsView.swift` unused `device` warning is removed by using the value.

Fresh Mobbin MCP reference inspected:
- Opera VPN setup/status: `https://mobbin.com/screens/c6865a3b-78bb-4123-86ee-64ec3fe264c3`

Verification:
- `swift Tools/Release/VerifyPhysicalReadinessVerifierHardeningContract.swift`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift`

Latest physical gate result remains blocked by real external setup:
- `DEVELOPMENT_TEAM` is configured as `28B2GM7V22`.
- No valid Apple Development signing identity is installed.
- Jason's iPhone is visible and paired on iOS 26.5, but unavailable for deploy.
- Developer Mode is disabled.
- Generic iOS signing build settings now passes from a temp source copy.
- CoreDevice tunnel is unavailable.
- DDI services are unavailable.

This pass does not prove physical blocking, StoreKit purchase, or live Mac/iPhone sync.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-17 Plain Native Icon Sweep

This pass is source/design/simulator proof only. It removes awkward visible symbols and proves the app still builds on iOS simulator and macOS, but it does not prove real blocking or real two-device sync.

Verification:
- `swift Tools/Release/VerifySimpleNativeIconVocabularyContract.swift`
- `swift Tools/Release/VerifyPlainSettingsRowIconsContract.swift`
- `swift Tools/Release/VerifyPlainIconTreatmentContract.swift`
- `swift Tools/Release/VerifyCalmIconFamilyContract.swift`
- `swift Tools/Release/VerifyFriendlyIconVocabularyContract.swift`
- `swift Tools/Release/VerifySmallIconClarityContract.swift`
- iOS simulator build: `/tmp/refocus-plain-native-icons-temp-ios-build.log`
- macOS build: `/tmp/refocus-plain-native-icons-temp-macos-build.log`
- iOS screenshot: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/plain-native-icons-20260617/ios-settings-icons.png`
- Cropped macOS screenshot: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/plain-native-icons-20260617/macos-runtime-icons-crop.png`

It does not prove:
- Real iOS Screen Time shields.
- Real Safari Content Blocker enforcement.
- Real macOS Network Filter blocking.
- Real Mac app termination.
- Real StoreKit sandbox purchase or restore.
- Live runtime sync between a physical Mac and iPhone.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-18 Shared Blocking Plain Action

This pass is source/design proof only. It simplifies onboarding and saved-site screens so users see one plain next action: add sites, turn on this device, open the other device, start Focus, then try the site.

Verification:
- `swift Tools/Onboarding/VerifySharedBlockingPlainActionContract.swift`

It does not prove physical Safari, Network Filter, or Screen Time enforcement.

Still required on signed devices:
- Real iPhone Safari Content Blocker blocks a saved site during Focus.
- Real macOS Network Filter blocks a saved site during Focus.
- Real Screen Time app shields work on physical iPhone.
- Real StoreKit purchase and restore work.
- Real Mac/iPhone website list sync stays consistent across app launches.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-18 Network Filter Flow Apply

This pass is source/provider proof only. It updates `ReFocusNetworkFilter` so `startFilter` applies outbound TCP filter settings before the provider reports startup success.

Verification:
- `swift Tools/Enforcement/VerifyMacNetworkFilterProviderContract.swift`

It does not prove physical macOS browser blocking yet.

Still required on the real Mac:
- Install a signed build whose app and Network Filter extension both carry the approved content-filter entitlement.
- Accept the ReFocus Network Filter in System Settings.
- Add a saved domain such as `tinder.com`.
- Start Focus so `BlockEnforcementManager` writes the active domain list.
- Navigate or reload Chrome/Safari to the saved root domain and a subdomain, then confirm the Network Filter drops the request.
- Confirm an already-rendered page is not counted as proof; use a fresh navigation/reload for the blocking check.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-18 Network Filter Runtime Receipt

This pass is source/provider proof only. It adds an App Group runtime receipt so a signed Mac test can confirm whether the Network Filter actually saw and blocked a saved domain.

Verification:
- `swift Tools/Enforcement/VerifyMacNetworkFilterProviderContract.swift`

It does not prove physical macOS browser blocking yet.

What the physical test must collect:
- `Last blocked <domain>` appears in Protection diagnostics after Focus is active and the browser reloads/navigates to the saved domain.
- The support export includes observed/blocked flow counts and last checked/blocked host timestamps.
- If the page was already rendered before Focus started, it is not valid proof; reload or navigate fresh after active Focus writes the domains.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, and DDI services are fixed.

## 2026-06-18 Mac Blocking Signed-Build Follow-Up

This pass is source/UI proof only. It does not prove browser blocking.

What changed:
- The Mac Websites and Focus screens now surface the signing/filter failure as saved-only state: `Saved only. Use a signed Mac build to turn on blocking.`
- The primary action becomes `Setup` while the Network Filter/App Group entitlement path is unavailable.

Verification:
- `swift Tools/Release/VerifyMacWebsiteBlockingGateContract.swift`
- `swift Tools/Enforcement/VerifyMacWebsiteRuntimeBlockingGateContract.swift`
- `swift Tools/Enforcement/VerifyMacNetworkFilterProviderContract.swift`
- `xcrun swiftc -parse -target arm64-apple-macos14.0 ReFocus/Platform/macOS/MacWebsitesView.swift`
- `xcrun swiftc -parse -target arm64-apple-macos14.0 ReFocus/Platform/macOS/MacFocusView.swift`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails on empty `DEVELOPMENT_TEAM`, no Apple Development signing identity, unavailable iPhone, and disabled Developer Mode.

Still required for real blocking proof:
- Install a signed Mac build with the approved Network Filter entitlement.
- Accept ReFocus in System Settings.
- Start Focus so the active saved-domain list is written.
- Reload or freshly navigate to the saved site; an already-rendered page is not proof.

## 2026-06-18 StoreKit Paywall Guard Refresh

This pass is source/contract proof only. It does not prove a real StoreKit sandbox purchase, restore, receipt refresh, or paid Mac/iPhone sync.

What changed:
- Paywall and StoreKit guards now align on `Start annual`, `Start monthly`, and `$99/year. Save distracting sites once for Mac and iPhone.`
- Premium setup copy now says `Add one website for Mac and iPhone.`

Verification:
- Full `Tools/StoreKit/*.swift` suite passed.

Still required for physical paid proof:
- Sign and install the app and extensions.
- Run a StoreKit sandbox annual purchase and restore on a physical/signed runtime.
- Sign in on Mac and iPhone with the same account.
- Confirm the paid website list syncs both directions after relaunch.
- Confirm app blocking remains device-local while websites stay shared.

## 2026-06-18 Mac Active Policy Repair

This pass is source/contract proof only. It fixes a Mac blocker repair path, but it does not prove that Chrome or Safari dropped `tinder.com` on this machine.

What changed:
- Before Focus starts, Mac setup still sends an empty Network Filter policy so saved websites do not become always-on blocking.
- If Focus is already enforcing and the Mac blocker is repaired, the setup path preserves the active saved website list instead of clearing it.
- The manager now treats broader Network Extension activation failures as signed-build/setup failures, so a failed `NEFilterManager` activation does not look like a normal off toggle.

Verification:
- `swift Tools/Enforcement/VerifyMacWebsiteRuntimeBlockingGateContract.swift`
- `swift Tools/Release/VerifyMacWebsiteBlockingGateContract.swift`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails.

Current machine blockers:
- 8 empty `DEVELOPMENT_TEAM` settings.
- `0 valid identities found` for Apple Development code signing.
- Physical iPhone is visible but unavailable.
- Developer Mode is disabled on the iPhone.

Real blocking proof still requires:
- Signed macOS app plus signed `ReFocusNetworkFilter` extension with approved Network Extension entitlement.
- ReFocus accepted in macOS System Settings.
- Active Focus writing saved domains into the filter.
- Fresh browser navigation or reload to the saved root domain and a subdomain.

## 2026-06-18 Native Target Mark Cleanup

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker rules, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Small app target marks now use the native `app` symbol.
- Small website target marks now use the native `globe` symbol.
- Small blocklist marks now use the native `shield` symbol.
- The old tiny custom-drawn app tile, globe crosshair, and blocklist card are gone from `ReFocusTargetMark`.

Verification:
- `swift Tools/Release/VerifyIconographyPolishContract.swift`
- `swift Tools/Release/VerifyFriendlyIconVocabularyContract.swift`
- `swift Tools/Release/VerifySmallIconClarityContract.swift`
- `swift Tools/Release/VerifyNativeDeviceIconResetContract.swift`

Runtime gate remains unchanged: physical blocking and paid sync still require Apple signing, Developer Mode, available iPhone, approved Network Filter runtime, active Focus, and real Mac/iPhone testing.

## 2026-06-18 Mac Runtime Entitlement Preflight

This pass is source/build proof only. It explains why the current Mac screenshot did not block, but it does not prove a real browser was blocked.

What changed:
- The running debug Mac app was inspected and is ad-hoc signed with `TeamIdentifier=not set`; `codesign` shows no runtime App Group or Network Filter entitlement in the app or embedded filter extension.
- `NetworkExtensionManager` now reads the actual signed process entitlements before offering Mac website blocking.
- Mac Websites and Mac Focus now treat missing App Group or Network Filter entitlements as signed-app-needed setup, before attempting to save policy or enable the filter.
- Unsigned/ad-hoc builds route to setup diagnostics instead of implying the `Turn on` action can succeed.

Verification:
- `swift Tools/Enforcement/VerifyMacNetworkFilterRuntimeEntitlementPreflightContract.swift`

Still required for real Mac blocking proof:
- Set `DEVELOPMENT_TEAM` for the app and extensions.
- Install a valid Apple Development signing identity.
- Build and run a signed macOS app with signed `ReFocusNetworkFilter`.
- Accept the ReFocus Network Filter in macOS System Settings.
- Start Focus so saved domains are written into the active filter policy.
- Freshly navigate or reload `tinder.com` and a subdomain while Focus is active.

## 2026-06-18 Connected Devices Vocabulary Alignment

This pass is source/design proof only. It does not prove live Mac/iPhone sync, StoreKit purchase, Screen Time shields, Safari Content Blocker blocking, or macOS Network Filter blocking.

What changed:
- Settings connected-device proof now says the current device is `Linked`.
- Guardrails now align around `Set up`, `Update`, and `Choose` instead of stale `Link`, `Refresh`, or `Different` wording.
- The visible Mac/iPhone setup path stays consumer-friendly while support exports still keep privacy-safe fingerprints.

Verification:
- `swift Tools/Sync/VerifyConnectedDeviceFriendlyPairingContract.swift`
- `swift Tools/Sync/VerifyConnectedDevicePairingProofContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceRouteContract.swift`
- `swift Tools/Release/VerifySettingsFriendlyDetailsContract.swift`
- `swift Tools/Release/VerifySettingsNextStepFirstViewportContract.swift`

Still required for real sync proof:
- Signed Mac and iPhone installs.
- Same paid/test account on both devices.
- Add, remove, and reconcile saved websites in both directions.
- Confirm apps remain local per device while websites stay shared.

## 2026-06-18 Blocking Readiness Rerun

This rerun confirms the current source/contracts are ready for physical proof, but the machine is still not ready to prove real blocking.

Passed:
- Xcode 26.5 with iOS and iOS Simulator SDKs is installed.
- Entitlement files contain Family Controls, App Groups, and Network Extension keys where required.
- Source/build contract refresh is intentionally skipped by the physical verifier when signing/device prerequisites already block proof.

Failed:
- 8 `DEVELOPMENT_TEAM` settings are empty.
- `security find-identity -v -p codesigning` reports `0 valid identities found`.
- Jason's iPhone is visible but `unavailable`.
- Developer Mode is disabled, the CoreDevice tunnel is unavailable, and DDI services are unavailable.

Verification:
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift`
- `git diff --check`
- `swift build -c release --jobs 1`
- `xcrun swiftc -parse ReFocus/Features/Websites/WebsiteListView.swift`
- `xcrun swiftc -parse ReFocus/Platform/macOS/MacWebsitesView.swift`
- `xcrun swiftc -parse ReFocus/App/ContentView.swift`

Runtime gate remains unchanged: do not claim Screen Time, Safari Content Blocker, macOS Network Filter, StoreKit purchase/restore, or live Mac/iPhone sync proof until Apple signing, Developer Mode, available iPhone state, and signed Network Filter acceptance pass.

## 2026-06-18 Activity Target Mark Signal Refresh

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker rules, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Activity proof target marks now keep native `app`, `globe`, and `shield` symbols with a tiny ReFocus signal dash treatment.
- The old fussy saved-sites glyphs remain removed.
- Small marks stay recognizable while Activity proof metrics feel less generic.

Verification:
- `swift Tools/Retention/VerifyActivityProofIconographyContract.swift`
- `swift Tools/Release/VerifyNativeDeviceIconResetContract.swift`
- `swift Tools/Release/VerifySmallIconClarityContract.swift`
- `swift Tools/Release/VerifySavedSitesIconCleanupContract.swift`

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, available iPhone state, and macOS Network Filter approval are fixed.

## 2026-06-18 Focus Start Safari Setup Gate

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker rules, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- The iPhone Focus Start surface no longer lets saved websites look start-ready while Safari Content Blocker is off.
- The primary action says `Turn on Safari` and opens iOS Settings instead of starting a session that cannot block saved sites in Safari.
- Routed Focus starts share the same guard through `startFocusSession`.

Verification:
- `swift Tools/Enforcement/VerifyFocusStartSafariSetupGateContract.swift`

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, available iPhone state, Safari Content Blocker enablement, and macOS Network Filter approval are fixed.

## 2026-06-18 Schedule Platform Setup Gate

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker rules, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Schedule overview copy now says schedules are `set`, not blocking-ready.
- Template handoff `Start Now` is replaced by setup actions when the schedule needs Screen Time, Safari, or Mac website blocking.
- `Start Now` and `Run 60s Test` now guard through the same platform setup check before schedule activation.
- The checklist now matches the schedule target type instead of asking every schedule for every platform permission.

Verification:
- `swift Tools/Enforcement/VerifySchedulePlatformSetupGateContract.swift`

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, available iPhone state, Safari Content Blocker enablement, Screen Time authorization, and macOS Network Filter approval are fixed.

## 2026-06-18 Sync Sign-In First Viewport Simplification

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker rules, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- `SyncSignInSheet` no longer repeats the one-website-list value in a second first-viewport card.
- The sheet moves from the state-specific header directly to Apple sign-in or the authenticated next-step panel.
- Existing routing still sends users to Websites, Connected Devices, or Focus when those are the real next steps.

Verification:
- `swift Tools/StoreKit/VerifySyncSignInActivationCockpitContract.swift`
- `swift Tools/StoreKit/VerifySyncSignInDeviceSetupCopyContract.swift`
- `swift Tools/StoreKit/VerifySyncSignInMacIPhoneCopyContract.swift`
- `swift Tools/StoreKit/VerifySyncSignInNextStepContract.swift`
- `swift Tools/Release/VerifyBlockTogetherPaidPathPlainLanguageContract.swift`
- `xcrun swiftc -parse ReFocus/Features/Premium/SyncSignInView.swift`
- `swift build -c release --jobs 1`
- `git diff --check`
- Non-physical contract sweep passed after this source/design change.

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, available iPhone state, and macOS Network Filter approval are fixed.

## 2026-06-18 Connected Devices First Viewport Simplification

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker rules, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- The Settings Mac and iPhone route now opens with the friendly summary, one primary action, and `How it works`.
- Current-device, other-device, and Websites rows moved into the disclosure with the setup checklist and copy/share proof.
- The visible setup path is calmer while support proof remains available.

Verification:
- `swift Tools/Sync/VerifyConnectedDeviceFriendlyPairingContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceRouteContract.swift`
- `swift Tools/Sync/VerifyConnectedDevicePairingProofContract.swift`
- `xcrun swiftc -parse ReFocus/Features/Settings/SettingsView.swift`
- `swift build -c release --jobs 1`
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- Non-physical contract sweep: `SUMMARY total=210 fail=0`

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, available iPhone state, and macOS Network Filter approval are fixed.

## 2026-06-18 Activity Target Mark Restraint Pass

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker rules, macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- `ReFocusTargetMark` removed the branded signal dash treatment that made small icons feel awkward.
- Apps, websites, and blocklists now use regular-weight native `app`, `globe`, and `shield` symbols.
- The target-mark guard now protects the simpler Mobbin-backed row-icon treatment.

Verification:
- `swift Tools/Retention/VerifyActivityProofIconographyContract.swift`
- `swift Tools/Release/VerifyPlainIconTreatmentContract.swift`
- `swift Tools/Release/VerifySimpleNativeIconVocabularyContract.swift`
- `swift Tools/Release/VerifySmallIconClarityContract.swift`

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, available iPhone state, and macOS Network Filter approval are fixed.

## 2026-06-18 Single First Action Viewport

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, Screen Time shields, Safari Content Blocker rules, macOS Network Filter blocking, Mac app termination, real Chrome website drops, or live Mac/iPhone sync.

What changed:
- The first viewport no longer shows row-level setup/start actions while platform blocking is off.
- Mac Focus gives the setup action to the hero button instead of adding a second inactive setup strip below the timer.
- Saved website rows expose `Try site` only after blocking is active.
- Normal Settings avoids a duplicate setup/sign-in card below the primary Mac/iPhone setup card.

Verification:
- `swift Tools/Release/VerifySingleFirstActionViewportContract.swift`
- Renderer screenshots: `scratch/qa/single-first-action-20260618/mac-focus-after.png`, `scratch/qa/single-first-action-20260618/mac-websites-after.png`, and `scratch/qa/single-first-action-20260618/mac-settings-after.png`

Runtime gate remains unchanged: rerun `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` after Apple signing, `DEVELOPMENT_TEAM`, a valid Apple Development identity, Developer Mode, available iPhone state, Safari Content Blocker enablement, Screen Time authorization, and macOS Network Filter approval are fixed.

## 2026-06-18 Settings Mac Signed Build Gate

This pass is source/design proof only. It does not prove signed Mac Network Filter acceptance, real Chrome drops, Screen Time, Safari Content Blocker, StoreKit, or live Mac/iPhone sync.

What changed:
- Settings now treats an unsigned/ad-hoc Mac build as a blocking prerequisite, not a sync/setup detail.
- With saved websites present, Settings says `Mac cannot block yet` and offers `Fix Mac` before cross-device or refresh actions.
- Diagnostics/readiness rows report `Signed app` so support and QA do not confuse saved website sync with real Mac website enforcement.

Verification:
- `swift Tools/Enforcement/VerifySettingsMacSignedBuildGateContract.swift`
- `swift Tools/Enforcement/VerifyMacNetworkFilterRuntimeEntitlementPreflightContract.swift`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails because `DEVELOPMENT_TEAM` is empty, no valid Apple Development identity is installed, the iPhone is unavailable, and Developer Mode is disabled.

Runtime gate remains unchanged: rerun physical QA only after a signed Mac build with App Group and Network Filter entitlements is installed and accepted by macOS.

## 2026-06-18 Premium Paid Setup Local Gate

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, signed Mac Network Filter acceptance, real Chrome drops, Screen Time, Safari Content Blocker, or live Mac/iPhone sync.

What changed:
- Active Premium setup now requires the local protection prerequisite before the card can offer `Start Focus`.
- The primary paid setup action is state-derived: `Add websites`, `Turn on Safari`, `Fix Mac`, `Turn on Mac`, or `Start Focus`.
- On macOS, unsigned/ad-hoc builds show the signed-app boundary in Premium setup too, not only in Settings.

Verification:
- `swift Tools/StoreKit/VerifyPremiumProtectionHandoffContract.swift`

Runtime gate remains unchanged: after Apple signing and device setup are ready, rerun purchase, restore, Safari, Screen Time, Mac Network Filter, and two-device sync proof on real devices.

## 2026-06-18 Websites Next Action Above List

This pass is source/design proof only. It does not prove signed Mac Network Filter acceptance, real Chrome drops, Safari Content Blocker rules, Screen Time, StoreKit, or live Mac/iPhone sync.

What changed:
- Shared iOS Websites and macOS Websites now show the single next-action row above saved website rows once at least one site exists.
- Saved website rows remain informational until blocking is active; the action row owns `Turn on`, `Fix Mac`, `Start`, or `Try site`.
- This tightens the Tinder failure mode without adding a button to every saved-site row.

Verification:
- `swift Tools/Release/VerifySingleFirstActionViewportContract.swift`

Runtime gate remains unchanged: rerun physical QA only after a signed Mac app with Network Filter entitlements, signed iPhone install, Safari extension enablement, Screen Time authorization, and live two-device account sync are ready.

## 2026-06-18 Shared Websites Signed Mac Blocking Gate

This pass is source/design proof only. It does not prove signed Mac Network Filter acceptance, real Chrome drops, Safari Content Blocker rules, Screen Time, StoreKit, or live Mac/iPhone sync.

What changed:
- Runtime inspection showed the current Mac bundle is ad-hoc signed with `TeamIdentifier=not set`; `security find-identity -v -p codesigning` reported `0 valid identities`.
- Shared Websites now refreshes Mac Network Filter state on appear and routes unsigned/ad-hoc builds to `Fix Mac blocking`.
- Saved website test/open actions now route missing signed-build states to protection diagnostics instead of opening the saved domain.
- Failed Mac filter enable attempts now open diagnostics when signing is the blocker.

Verification:
- `swift Tools/Enforcement/VerifyMacWebsiteRuntimeBlockingGateContract.swift`
- `xcrun swiftc -parse ReFocus/Features/Websites/WebsiteListView.swift ReFocus/Platform/macOS/MacWebsitesView.swift`
- Broad non-physical sweep: `SUMMARY total=213 fail=0`
- `swift build -c release --jobs 1`
- Scoped `git diff --check`

Runtime gate remains unchanged: real Chrome blocking requires a signed Mac app with App Group and Network Filter entitlements, macOS acceptance of the content filter, and an active Focus session.

## 2026-06-18 Website Post-Save Receipt Simplification

This pass is source/design proof only. It does not prove signed Mac Network Filter acceptance, real Chrome drops, Safari Content Blocker rules, Screen Time, StoreKit, or live Mac/iPhone sync.

What changed:
- The global website next-action row now appears before manual and preset post-save receipts.
- Manual and preset receipts no longer include their own start/check/setup buttons or More menus.
- Receipt copy now stays honest about unpaid, signed-out, pending-sync, failed-sync, mismatch, and missing-other-device states.

Verification:
- `swift Tools/Sync/VerifyWebsiteManualAddHandoffContract.swift`
- `swift Tools/Onboarding/VerifyWebsitePresetAppliedHandoffContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteHandoffSetupGateContract.swift`

Runtime gate remains unchanged: after signing is fixed, real proof still requires a signed Mac app, signed iPhone install, Safari extension enablement, Screen Time authorization, active Focus, and live Mac/iPhone account sync.

## 2026-06-18 Website Blocking Verification Boundary

This pass explains the current `doesnt block?` failure. The local Mac app is still ad-hoc signed (`Signature=adhoc`, `TeamIdentifier=not set`) and the keychain reports `0 valid identities found`, so macOS cannot activate ReFocus website blocking from this build.

Verification completed:
- `swift Tools/Sync/VerifyWebsiteActionIconographyParityContract.swift`
- `swift Tools/Sync/VerifyWebsiteHelpFirstSimplicityContract.swift`
- `xcrun swiftc -parse ReFocus/Features/Websites/WebsiteListView.swift ReFocus/Platform/macOS/MacWebsitesView.swift`
- Broad non-physical verifier sweep: `SUMMARY total=213 fail=0`
- `swift build -c release --jobs 1`
- `swift test --jobs 1` with 18 tests and 0 failures
- Scoped `git diff --check`

Verification not completed:
- iOS Simulator and macOS `xcodebuild` project builds were attempted with signing disabled, but both hung before build phase output and were stopped.
- Real Chrome blocking, Safari blocking, Screen Time enforcement, StoreKit purchase, and Mac/iPhone sync proof still require signed runtime testing.

Runtime gate remains unchanged: install a signed Mac build with App Group and Network Filter entitlements, accept the macOS content filter, install a signed iPhone build, enable Safari Content Blocker, authorize Screen Time, sign in on both devices, then rerun physical QA.

## 2026-06-18 Mac Focus Signed-Build Copy Gate

This pass is source/design proof only. It does not prove signed Mac Network Filter acceptance, real Chrome drops, Safari Content Blocker rules, Screen Time, StoreKit, or live Mac/iPhone sync.

What changed:
- Mac Focus setup copy no longer says saved sites can block on Mac and iPhone while local Mac website blocking is unsigned or off.
- The Mac setup row now distinguishes a missing signed build from a signed-but-off filter.
- Focus-side failed Mac filter enable attempts now route signed-build failures to protection diagnostics instead of macOS System Settings.

Verification:
- `swift Tools/Release/VerifyMacFocusFriendlyDashboardContract.swift`
- `swift Tools/Enforcement/VerifyMacWebsiteRuntimeBlockingGateContract.swift`
- `xcrun swiftc -parse ReFocus/Platform/macOS/MacFocusView.swift`

Runtime gate remains unchanged: real browser blocking still requires a signed Mac app with App Group and Network Filter entitlements, macOS acceptance of the content filter, and an active Focus session.

## 2026-06-18 Sync Sign-In Post-Bootstrap Handoff

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, live Apple sign-in, signed-device install, or two-device Supabase sync.

What changed:
- A successful Apple sign-in/device bootstrap no longer dismisses the sync sheet immediately.
- Paid authenticated users stay in the sheet and see the next product action.
- Dismissal now happens only when the user taps a concrete route: Websites, Connected Devices, Focus, or Diagnostics.

Verification:
- `swift Tools/StoreKit/VerifySyncSignInNextStepContract.swift`
- `xcrun swiftc -parse ReFocus/Features/Premium/SyncSignInView.swift`

Runtime gate remains unchanged: live proof still requires StoreKit sandbox or production entitlement, real Apple sign-in, both devices signed into the same account, and observed Mac/iPhone website-list sync.

## 2026-06-18 External Start Platform Readiness

This pass is source/design proof only. It does not prove real App Shortcuts, Control Center, Focus Filter, Safari Content Blocker, Screen Time, signed Mac Network Filter, or live Mac/iPhone sync runtime behavior.

What changed:
- `FocusTimerStartPolicy` now returns a typed start result and refuses external starts when local website blocking setup is missing.
- App Shortcuts return setup-specific refusal copy instead of a generic add-blocker message.
- Timer deep links route failed starts to Websites or protection diagnostics based on the refusal reason.
- Focus Filter blocking-only mode does not start enforcement when platform setup is missing.

Verification:
- `swift Tools/AppIntents/VerifyExternalStartPlatformReadinessContract.swift`

Runtime gate remains unchanged: physical proof requires a signed iPhone install, Safari Content Blocker enabled, Screen Time authorized for app targets, signed Mac app with App Group and Network Filter entitlements, macOS content-filter acceptance, and real external-start testing from Shortcuts, Control Center, Focus Filters, and deep links.

## 2026-06-18 Schedule Automatic Platform Readiness

This pass is source/design proof only. It does not prove real recurring schedule runtime behavior, DeviceActivity background callbacks, Safari Content Blocker changes, Screen Time shields, signed Mac Network Filter activation, or live Mac/iPhone schedule sync.

What changed:
- `ScheduleManager` now refuses automatic schedule activation when local setup is missing.
- App-launch, recurring-window, manual, and proof-test schedule starts all go through the same readiness gate.
- The Schedule screen shows the last refused automatic start with one repair action.

Verification:
- `swift Tools/Enforcement/VerifyScheduleAutomaticPlatformReadinessContract.swift`

Runtime gate remains unchanged: physical proof requires signed iPhone and Mac installs, Screen Time authorization, Safari Content Blocker enabled, macOS Network Filter acceptance, a live recurring schedule window, and observed blocking on both devices.

## 2026-06-18 Premium Restore Truthfulness

This pass is source/design proof only. It does not prove StoreKit sandbox restore, production App Store receipt validation, cancellation/refund behavior, or live subscription entitlement propagation.

What changed:
- Restore purchase now reports whether Premium is actually active.
- Paywall restore UI only shows green verified restore state when Premium is active.
- Missing purchases show a warning state and plain Apple ID guidance.

Verification:
- `swift Tools/StoreKit/VerifyPremiumRestoreTruthfulnessContract.swift`

Runtime gate remains unchanged: physical proof requires a signed app build, StoreKit sandbox account, active and inactive purchase restore cases, and observed entitlement/setup state after each restore attempt.

## 2026-06-18 Mac Website Runtime Signing Preflight

This pass is source/design proof only. It does not prove real Chrome blocking.

Observed root cause:
- `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` reports the built Mac app is ad-hoc signed, the embedded Network Filter is ad-hoc signed, and both are missing runtime content-filter/App Group entitlements.
- `security find-identity -v -p codesigning` reports `0 valid identities found`.
- The Xcode project still has empty `DEVELOPMENT_TEAM` values.

What changed:
- `MacWebsitesView` reloads the Network Filter/signing state on appear.
- Saved websites keep a local-first repair path: `Fix Mac` for unsigned builds, `Turn on` for signed-but-off filters, then Start Focus/Try site only after local setup is ready.

Verification:
- `swift Tools/Enforcement/VerifyMacWebsiteRuntimeSigningPreflightContract.swift`
- `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` failed as expected with the signed-runtime blocker above.

Runtime gate remains unchanged: install an Apple Development certificate, set `DEVELOPMENT_TEAM`, rebuild and install the Mac app, accept the macOS content filter, start Focus, then test a saved domain in Chrome.

## 2026-06-18 Protection Diagnostics Mac Fix Primary

This pass is source/design proof only. It does not prove real Chrome blocking.

What changed:
- Protection Check now shows `Fix Mac` as the main action when a saved website exists but the Mac app/filter cannot enforce website blocking.
- The visible Mac repair row now says `Use signed Mac app` and `This app can save websites, but it cannot block Chrome yet.` instead of entitlement/build language.
- Account, subscription, sync, and generic refresh actions no longer outrank the local Mac blocker failure in this state.

Verification:
- `swift Tools/Enforcement/VerifyProtectionDiagnosticsMacFixPrimaryContract.swift`

Runtime gate remains unchanged: real Chrome blocking is still blocked until an Apple Development certificate is installed, `DEVELOPMENT_TEAM` is set, the Mac app and Network Filter are signed with the required entitlements, macOS accepts the content filter, Focus is active, and a saved domain is tested in Chrome.

## 2026-06-18 Settings Mac Filter Turn On Action

This pass is source/design proof only. It does not prove real Chrome blocking.

What changed:
- Settings now uses one Mac filter setup helper from Protection Check, the recovery row, and the Premium setup card.
- The helper writes the current saved domains, attempts to enable the Mac Network Filter, reloads status, keeps unsigned builds in diagnostics, and opens macOS Network Filter settings for signed builds that still need OS approval.
- Signed-but-off Mac filtering now says `Turn on`, not `Refresh`.

Verification:
- `swift Tools/Enforcement/VerifySettingsMacFilterTurnOnActionContract.swift`

Runtime gate remains unchanged: this still requires signed Mac runtime validation with a valid Apple Development certificate, non-empty `DEVELOPMENT_TEAM`, Network Filter/App Group entitlements, macOS content-filter acceptance, active Focus, and a saved domain tested in Chrome.

## 2026-06-19 Premium Post-Purchase Next Step

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, production receipt validation, renewal, cancellation, refund behavior, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, macOS Network Filter blocking, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Purchase and restore success now route buyers to the next setup action instead of fuzzy Apple-account language.
- The visible paid path stays minimal: confirmation plus sign in, set up this Mac/iPhone, or the current setup action.
- Private support handoff now includes purchase event, next-action detail, current-device registration, and setup issue.

Verification:
- `swift Tools/StoreKit/VerifyPremiumPurchaseTrustStateContract.swift`
- `swift Tools/StoreKit/VerifyPremiumPostPurchaseHandoffReportContract.swift`

Runtime gate remains unchanged: real proof still requires StoreKit sandbox and production subscription cases, signed iPhone and Mac installs, enabled Developer Mode, Screen Time authorization, Safari Content Blocker setup, signed macOS Network Filter acceptance, active Focus, and live two-device website sync.

## 2026-06-19 Website Start Focus Requires Local Blocker

This pass is source/design proof only. It does not prove real Chrome/Safari blocking.

What changed:
- Websites saved-state copy is guarded so `Start Focus` only appears after local website blocking is ready.
- Native macOS saved-site receipts now say `Blocking during Focus.` during active enforcement instead of repeating a start instruction.
- Unsigned/off Mac states remain `Fix Mac` or `Turn on`.

Verification:
- `swift Tools/Enforcement/VerifyWebsiteStartFocusRequiresLocalBlockerContract.swift`

Runtime gate remains unchanged: physical proof still requires a signed Mac app and Network Filter with the required entitlements, macOS filter acceptance, active Focus, and a real saved-domain browser test.

## 2026-06-19 Website Recent Manual Site Visible

This pass is source/design proof only. It does not prove real Chrome/Safari blocking or live two-device sync.

What changed:
- Websites now uses the same `displayedWebsites` list for the header count and the saved-site rows.
- A recent manually saved domain appears as a stable optimistic row above starter lists before persistence catches up.
- The screenshot state `1 site` can no longer render only starter-list suggestions.
- The separate manual saved-receipt card no longer appears in the main path once the saved row is visible.

Verification:
- `swift Tools/Sync/VerifyWebsiteRecentManualSiteVisibleContract.swift`
- Existing saved-state and saved-sites-before-packs contracts now key off `displayedWebsiteCount`.

Runtime gate remains unchanged: physical proof still requires signed iPhone/Mac installs, Safari Content Blocker setup, macOS Network Filter acceptance, active Focus, live Mac/iPhone website sync, and real browser navigation against a saved domain.

## 2026-06-19 Premium and Settings Simplicity Reset

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, production receipt validation, signed iPhone install, Developer Mode, Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Premium paywall copy now sells one clear buyer outcome: one website list for Mac and iPhone, annual subscription, and Subscribe.
- Settings now calls the setup surface `Blocking Setup` and uses plain customer rows like `Saved websites`, `Safari websites`, and `Mac website blocker`.
- Visible Mac setup status now uses `Set up` while still saying `Set up Mac blocking before Chrome can block saved sites.`
- Technical Network Filter/runtime/signing details stay in copied support reports and diagnostics scripts, not primary UI.

Verification:
- `swift Tools/Release/VerifyPremiumPaywallValueContract.swift`
- `swift Tools/Release/VerifyProtectionDiagnosticsFriendlyEntryContract.swift`
- `swift Tools/Release/VerifySettingsNextStepFirstViewportContract.swift`
- `swift Tools/Release/VerifySettingsFriendlyDetailsContract.swift`
- `swift Tools/StoreKit/VerifyPremiumAnnualValuePaywallContract.swift`
- `swift Tools/Enforcement/VerifyMacCannotBlockPlainSetupContract.swift`

Runtime gate remains unchanged: physical proof still requires a valid Apple Development signing identity, non-empty `DEVELOPMENT_TEAM`, required App Group/Network Filter/Screen Time entitlements, installed signed Mac/iPhone apps, enabled iPhone Developer Mode, accepted macOS content filter, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Fix Mac All Targets Handoff

This pass is source/design proof only. It does not prove real Chrome/Safari blocking or live Mac/iPhone sync.

What changed:
- `Fix Mac` copied setup steps now match the physical readiness gate by naming all four targets that need the same Apple team: `ReFocus`, `ReFocusContentBlocker`, `ReFocusDeviceMonitor`, and `ReFocusNetworkFilter`.
- The visible UI stays simple, while the copied setup handoff carries the exact signing target list.
- This prevents a bad handoff where the Mac app and Network Filter are signed but the iOS content blocker or device monitor remains unsigned.

Verification:
- `swift Tools/Enforcement/VerifyMacSignedBuildFixCopiesHandoffContract.swift`
- `swift Tools/Enforcement/VerifyWebsitesFixMacCopiesSetupHandoffContract.swift`
- `swift Tools/StoreKit/VerifyPremiumProtectionHandoffContract.swift`

Runtime gate remains unchanged: physical proof still requires a valid Apple Development identity, non-empty `DEVELOPMENT_TEAM` for every target, signed Mac Network Filter acceptance, enabled iPhone Developer Mode, and real saved-domain browser navigation.

## 2026-06-19 Development Team Setup Helper

This pass is source/tooling proof only. It does not install a certificate, create provisioning profiles, enable Developer Mode, or prove real blocking.

What changed:
- Added `swift Tools/Signing/SetDevelopmentTeam.swift --dry-run TEAMID` to preview all `DEVELOPMENT_TEAM` changes.
- Added `swift Tools/Signing/SetDevelopmentTeam.swift TEAMID` to apply the same team to every target in `ReFocus.xcodeproj/project.pbxproj`.
- Updated `VerifyPhysicalDeviceReadiness.swift` so the failed signing output points to the helper.
- Updated Websites, Settings, Premium, and `RunPhysicalProofHandoff.swift` so copied setup instructions use the same dry-run/apply helper commands.

Verification:
- `swift Tools/Release/VerifyDevelopmentTeamSetupHelperContract.swift`
- `swift Tools/Signing/SetDevelopmentTeam.swift --dry-run ABCD123456`
- `swift Tools/Devices/VerifyPhysicalProofHandoffContract.swift`

Runtime gate remains unchanged: a real Apple Development certificate, provisioning profiles, signed Mac Network Filter acceptance, iPhone Developer Mode, and physical browser/app shield tests are still required.

## 2026-06-19 Coherent Brand Icon Vocabulary

This pass is source/design proof only. It does not prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- `ReFocusBrandIcon.swift` now renders the visible brand/device/website/protection marks from one custom glyph family instead of generic SF Symbols.
- Focus uses a ring mark, Mac+iPhone uses a bridge mark, websites use a globe/list mark, apps use a window mark, protection uses a shield mark, and proof uses a check mark.
- The existing component names stayed stable, so this is a design-system replacement rather than a new flow or behavior change.

Verification:
- `swift Tools/Release/VerifySimpleNativeIconVocabularyContract.swift`
- `swift Tools/Release/VerifyPlainIconTreatmentContract.swift`

Runtime gate remains unchanged: physical proof still requires a valid Apple Development identity, non-empty `DEVELOPMENT_TEAM`, signed Mac Network Filter acceptance, enabled iPhone Developer Mode, and real saved-domain browser navigation.

## 2026-06-19 Website Added Row Receipt

This pass is source/design proof only. It does not prove real Chrome/Safari blocking or live Mac/iPhone sync.

What changed:
- iOS and macOS Websites keep the just-added site visible as the saved row instead of duplicating it with a separate receipt card.
- The row status remains honest about whether this device is blocking yet.
- Setup/start/test behavior stays in the one primary website action row.

Verification:
- `swift Tools/Sync/VerifyWebsiteManualAddHandoffContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteHandoffSetupGateContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteStartFocusRequiresLocalBlockerContract.swift`

Fresh readiness result:
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails because `DEVELOPMENT_TEAM` is empty, no valid Apple Development signing identity exists, the Mac app/filter are ad-hoc or missing runtime content-filter/App Group entitlements, and the visible iPhone has Developer Mode disabled/unavailable services.

Runtime gate remains unchanged: physical proof still requires a valid Apple Development identity, non-empty `DEVELOPMENT_TEAM`, signed Mac Network Filter acceptance, enabled iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Settings Sync Boundary and Runtime Receipt

This pass is source/design proof only. It does not prove real Chrome/Safari blocking, StoreKit purchase, Screen Time shields, or live Mac/iPhone sync.

What changed:
- Settings details now say apps stay on each device while websites, timers, routines, settings, activity, and sessions can follow the account.
- Mac diagnostics now include the short Network Filter runtime receipt in the diagnostics row.
- Mac readiness copy stays scoped to the signed website filter instead of claiming end-to-end runtime proof.

Verification:
- `swift Tools/Enforcement/VerifyMacNetworkFilterProviderContract.swift`
- `swift Tools/Release/VerifyProtectionSettingsPreparedCopyContract.swift`
- `swift Tools/StoreKit/VerifyPremiumPersistentSetupGuideContract.swift`
- `swift Tools/Sync/VerifySettingsSyncHealthControlRoomContract.swift`
- `swift Tools/Onboarding/VerifySharedBlockingPlainActionContract.swift`
- `swift Tools/Sync/VerifyWebsiteHelpFirstSimplicityContract.swift`
- `swift Tools/Sync/VerifyWebsiteSyncReceiptFirstViewportContract.swift`

Runtime gate remains unchanged: physical proof still requires signing, Mac Network Filter acceptance, iPhone Developer Mode, active Focus, and real browser/app shield tests.

## 2026-06-19 Mac Blocking Screenshot Root Cause

This pass directly investigated the `tinder.com` screenshot where the website was saved but Chrome still opened it. It does not prove real blocking.

Fresh readiness result:
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails because `DEVELOPMENT_TEAM` is empty, no valid Apple Development signing identity exists, the Mac app/filter are ad-hoc or missing runtime content-filter/App Group entitlements, and the visible iPhone has Developer Mode disabled/unavailable services.

What changed:
- Websites now uses `Saved. Set up Mac blocking.` for unsigned saved-site state instead of implying Mac blocking is simply off.
- The saved row remains honest until local setup and active Focus are both true.
- The one primary website action still owns setup, Focus start, and try-site.

Verification:
- `swift Tools/Enforcement/VerifyMacSignedAppPlainCopyContract.swift`
- `swift Tools/Enforcement/VerifySavedWebsiteDoesNotPromiseBlockingContract.swift`
- `swift Tools/Enforcement/VerifyMacWebsiteRuntimeBlockingGateContract.swift`
- `swift Tools/Release/VerifyMacWebsiteOneTapBlockingStartContract.swift`

Runtime gate remains unchanged: physical proof still requires Apple signing/team setup, signed Mac Network Filter acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Premium Same Saved Sites Language

This pass is source/contract proof only. It does not prove StoreKit sandbox purchase, live Mac/iPhone sync, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or real Screen Time shields.

What changed:
- Premium and SyncSignIn now sell `Same saved sites on Mac and iPhone` instead of the more technical `one website list`.
- The paywall clarifies the runtime boundary with `Same saved sites. Blocking turns on per device.`
- Post-purchase and setup copy now says saved sites unlock on Mac and iPhone while local blocking still needs each device to be turned on.

Verification:
- Focused Premium/SyncSignIn verifier batch passed.
- Full non-physical sweep passed: `VERIFY_SWEEP_NO_PHYSICAL total=254 fail=0`.
- Build checks passed: `git diff --check`, `swift test --jobs 1` (18 tests, 0 failures), `swift build -c release --jobs 1`, temp-copy iOS simulator build `/tmp/refocus-xcode-unblocked.dR8itm`, and temp-copy macOS build `/tmp/refocus-xcode-unblocked.9zqT1b`.
- Fresh readiness check failed as expected: empty `DEVELOPMENT_TEAM`, no Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, and visible-but-unavailable iPhone with Developer Mode disabled.

Runtime gate remains unchanged: physical proof still requires Apple signing/team setup, signed Mac Network Filter acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Icon Contract Drift Reset

This pass is source/contract proof only. It does not prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Stale icon contracts now match the current custom ReFocus glyph family.
- The app does not regress to the generic saved-list/app/device symbols that previously looked awkward.

Verification:
- The full non-physical verifier sweep passed: `VERIFY_SWEEP_NO_PHYSICAL total=254 fail=0`.

Runtime gate remains unchanged: physical proof still requires Apple signing/team setup, signed Mac Network Filter acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Premium Setup Task-First Copy

This pass is source/contract proof only. It does not prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Active Premium setup now says `Set up this Mac` / `Set up this iPhone` instead of `Connect your devices`.
- Completed account/device sync detail now says `Done`.
- Hidden local-blocker guidance now says `Choose what to block on this device.`.

Verification:
- `swift Tools/StoreKit/VerifyPremiumSetupNextActionFirstContract.swift`
- `swift Tools/StoreKit/VerifyPremiumActiveSetupLanguageResetContract.swift`

Runtime gate remains unchanged: physical proof still requires Apple signing/team setup, signed Mac Network Filter acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 StoreKit Metadata Same Saved Sites Alignment

This pass is source/contract proof only. It does not prove App Store Connect metadata, StoreKit sandbox purchase, restore, renewal, refunds, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Local StoreKit annual metadata now says `Same saved sites on Mac and iPhone.`
- Local StoreKit monthly metadata now says `Same saved sites on Mac and iPhone, billed monthly.`
- The StoreKit verifier now fails if local subscription metadata drifts away from the same saved-sites paid promise.

Verification:
- `swift Tools/StoreKit/VerifyStoreKitConfig.swift`
- Full `Tools/StoreKit/Verify*.swift` batch
- `swift Tools/Release/VerifyStatusLedgerFreshnessContract.swift`
- `swift Tools/Release/VerifyPremiumPaywallValueContract.swift`
- `swift Tools/Release/VerifyBlockTogetherPaidPathPlainLanguageContract.swift`
- `git diff --check`
- `swift test --jobs 1` (18 tests, 0 failures)
- `swift build -c release --jobs 1`
- `xcodebuild -scheme ReFocus -destination 'platform=iOS Simulator,name=iPhone 17' build`
- `xcodebuild -scheme ReFocus -destination 'platform=macOS' build` failed because `ReFocus` and `ReFocusNetworkFilter` entitlements require signing with a development certificate.
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` failed as expected on signing/device/runtime gates: empty `DEVELOPMENT_TEAM`, no Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, and visible-but-unavailable iPhone with Developer Mode disabled.

Runtime gate remains unchanged: physical proof still requires Apple signing/team setup, signed Mac Network Filter acceptance, iPhone Developer Mode, active Focus, StoreKit sandbox purchase/restore testing, and real saved-domain browser navigation.

## 2026-06-19 Development Team Auto-Detect Helper

This pass is source/tooling proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- `swift Tools/Signing/SetDevelopmentTeam.swift --auto` can infer a single Apple Team ID from installed Apple Development or iPhone Developer signing identities.
- `swift Tools/Signing/SetDevelopmentTeam.swift --dry-run --auto` is now the first signing setup command in physical readiness output and copied `Fix Mac` handoffs.
- Manual `swift Tools/Signing/SetDevelopmentTeam.swift TEAMID` remains available when multiple teams are installed.

Verification:
- `swift Tools/Signing/SetDevelopmentTeam.swift --dry-run ABCD123456` passed and reported 8 empty settings it would update.
- `swift Tools/Signing/SetDevelopmentTeam.swift --dry-run --auto` failed honestly because the Mac currently has `0 valid identities found`.
- `swift Tools/Signing/SetDevelopmentTeam.swift --dry-run badid` failed with the invalid-ID guard.
- `swift Tools/Devices/RunPhysicalProofHandoff.swift` generated `scratch/qa/physical-proof-handoff-20260619-131310/handoff.md` with auto dry-run/apply commands, manual fallback, and the physical iPhone build command; status remains `BLOCKED_BEFORE_PHYSICAL_PROOF`.
- Focused helper and handoff contracts passed, plus ledger freshness, `git diff --check`, `swift test --jobs 1`, `swift build -c release --jobs 1`, and iPhone 17 simulator Xcode build.
- Native macOS Xcode build still fails because `ReFocus` and `ReFocusNetworkFilter` entitlements require signing with a development certificate.

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Website Conflict Mac And iPhone Language

This pass is source/copy proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- Website conflict repair copy now says `Pick one list. ReFocus will use it on Mac and iPhone.`
- Settings and Mac Websites mismatch details now say `Choose the saved sites to use on Mac and iPhone.`
- The visible repair path no longer uses vague `both devices` wording for the paid Mac+iPhone website sync promise.

Verification:
- `swift Tools/Sync/VerifyWebsiteConflictMacIPhoneLanguageContract.swift`

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Quiet Icon Geometry Follow-Up

This pass is source/design proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- The shared ReFocus custom glyphs were simplified for small-size readability.
- Focus now uses one timer outline with hands instead of nested rings and extra ticks.
- Websites now use a saved-site list outline instead of a globe/card hybrid.
- Apps now use a simple app grid, and Mac/iPhone sync uses a quieter bridge line.
- The onboarding progress header now says `Same saved sites`, which is copy/design proof only and does not prove live sync.
- Simulator screenshot: `scratch/qa/quiet-icon-geometry-20260619/ios-launch-final.png`.

Verification:
- `swift Tools/Release/VerifySimpleNativeIconVocabularyContract.swift`
- `swift Tools/Release/VerifySmallIconClarityContract.swift`
- `swift Tools/Release/VerifyCalmIconFamilyContract.swift`
- `swift Tools/Release/VerifyPlainIconTreatmentContract.swift`
- `swift Tools/Release/VerifyFriendlyIconVocabularyContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSyncPreparedProofCopyContract.swift`

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Website Empty Domain Sync Guard

This pass is source/contract proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- Website add intent now returns `.skipInvalid` when pasted input normalizes to an empty domain.
- Local website add and remove input now no-op on empty normalized domains.
- Shared website merge/push dedupe now filters stale empty-domain records before remote sync can try to upload them.

Verification:
- `swift Tools/Sync/VerifyWebsiteEmptyDomainGuardContract.swift`
- `swift test --filter WebsiteSyncMutationPlannerTests` passed 13 tests, including invalid add, empty-domain push filtering, and empty-domain dedupe filtering.
- `swift test --jobs 1` passed 21 tests.
- `swift build -c release --jobs 1` passed.
- `xcodebuild -scheme ReFocus -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath /tmp/refocus-empty-domain-ios build` passed.
- `xcodebuild -scheme ReFocus -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO -derivedDataPath /tmp/refocus-empty-domain-macos build` passed.
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still failed on empty `DEVELOPMENT_TEAM`, no Apple Development signing identity, ad-hoc/missing-entitlement Mac Network Filter runtime, and Jason's iPhone visible but unavailable with Developer Mode disabled.

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Website Same Saved Sites First Viewport

This pass is source/design proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- iOS and macOS Websites now use `Same saved sites` for the empty paid row.
- Ready website sync actions now say `Start Focus`.
- Saved-site list captions now say `Saved sites on Mac and iPhone.`
- Website sync QA preview receipts now say `Sites are saved on Mac and iPhone.`

Verification:
- `swift Tools/Sync/VerifyWebsiteSameSavedSitesFirstViewportContract.swift`

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Try Site Refreshes Mac Blocker

This pass is source/contract proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- The saved-site `Try site` action now refreshes macOS Network Filter preferences before opening a saved domain.
- If the signed Mac blocker is missing, disabled, or rejected by macOS, the action routes back to setup/start instead of using stale in-app state.

Verification:
- `swift Tools/Enforcement/VerifyWebsiteTrySiteRefreshesLocalBlockerContract.swift`

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Paywall Friendly Plan Load Failure

This pass is source/copy proof only. It does not prove StoreKit sandbox purchase, restore, renewal, cancellation, refunds, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Visible Premium plan-load failures now say `Annual plan did not load. Try again.`
- StoreKit/debug detail remains available only in the copied paywall support report.

Verification:
- `swift Tools/StoreKit/VerifyPaywallFriendlyPlanLoadFailureContract.swift`

Runtime gate remains unchanged: StoreKit sandbox purchase/restore proof still requires signed-device QA with Apple purchase testing.

## 2026-06-19 Website Blocking Device-Specific Actions

This pass is source/copy proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- Website setup actions now name the current device: `Turn on this Mac`, `Turn on Safari`, or `Use Mac` from Simulator.
- Saved sites continue to stay informational until the current device blocker is set up and Focus is active.

Verification:
- `swift Tools/Enforcement/VerifyWebsiteBlockingDeviceSpecificActionContract.swift`
- `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` still failed because the current Mac app/filter are ad-hoc or missing TeamIdentifier signing and content-filter/App Group entitlements.
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still failed because `DEVELOPMENT_TEAM` is empty, no Apple Development signing identity exists, the Mac Network Filter runtime is not accepted, and Jason's iPhone is unavailable with Developer Mode disabled.

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Mac Focus Device-Specific Setup Actions

This pass is source/copy proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- Mac Focus website preflight rows now say `Turn on this Mac` when local browser blocking is the missing step.
- The Mac Focus primary action now says `Turn On This Mac` instead of `Turn On Blocking` before Focus can start with saved websites.

Verification:
- `swift Tools/Release/VerifyMacFocusDeviceSpecificSetupActionsContract.swift`

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 No Vague Both Device Copy

This pass is source/copy proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- Core setup, Focus, Activity, Settings, and Mac sync copy now says `Mac and iPhone` instead of vague `both` wording for the paid saved-sites relationship.
- Local readiness copy still names `this Mac`, `this iPhone`, `Turn on this Mac`, and `Turn on Safari` separately so shared saved sites are not confused with active browser blocking.

Verification:
- `swift Tools/Release/VerifyNoVagueBothDeviceCopyContract.swift`
- `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` still failed because the current Mac app/filter are ad-hoc or missing TeamIdentifier signing and content-filter/App Group entitlements.

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Mac Schedule Accountability Enforcement Truth

This pass is source/contract proof only. It does not prove signed macOS Network Filter acceptance, scheduled Chrome/Safari blocking, accountability-triggered browser blocking, Mac app termination, StoreKit purchase, real Screen Time shields, Safari Content Blocker enforcement, or live Mac/iPhone sync.

What changed:
- The `Mac Website Enforcement Truth` guard now records that schedule and accountability starts share the same runtime boundary as Focus starts.
- They compute requested saved-site domains before session-gated policy can hide them, await Mac Network Filter acceptance, keep enforcing only when website filtering or real Mac app targets are active, and clear active website policy after failed filter activation with no app fallback.

Verification:
- `swift Tools/Enforcement/VerifyMacWebsiteEnforcementTruthContract.swift`

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, active schedule/accountability enforcement, and real saved-domain browser navigation.

## 2026-06-19 Set Up Mac Action Language

This pass is source/copy proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- Visible Mac repair actions now say `Set up Mac` instead of `Fix Mac`.
- The copied setup handoff still includes the exact Apple Development certificate, team, signing, and Network Filter readiness steps needed before Chrome/Safari can block.

Verification:
- `swift Tools/Release/VerifySetUpMacActionLanguageContract.swift`

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Same Saved Sites Live Copy Cleanup

This pass is source/copy proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- Live copy now says `same saved sites` instead of `same websites` in account, Premium, Focus, Settings, and onboarding paths.
- The app no longer implies that saving a site automatically means browser blocking is active on this Mac or iPhone.

Verification:
- `swift Tools/Release/VerifySameSavedSitesVocabularyContract.swift`

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 13:57 EDT Mac Blocking Runtime Recheck

Fresh runtime evidence for the `tinder.com saved but still opens` screenshot: this Mac still cannot block Chrome/Safari yet.

Verification:
- `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` failed with `MAC_RUNTIME_EXIT=1`.
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` failed with `PHYSICAL_READINESS_EXIT=1`.

Observed blockers:
- Built Mac app exists, and the embedded `ReFocusNetworkFilter.appex` exists.
- The Mac app and embedded filter are ad-hoc or missing `TeamIdentifier`.
- The signed products are missing content-filter/App Group entitlements.
- macOS PlugIn registration is not registered, and the System Extension is not listed.
- `DEVELOPMENT_TEAM` is empty on 8 build settings.
- No valid Apple Development signing identity is installed.
- Jason's iPhone is visible/paired but unavailable; Developer Mode is disabled and CoreDevice tunnel/DDI services are unavailable.

Conclusion: saving `tinder.com` proves the saved-sites list path, not browser enforcement. Real blocking proof still requires Apple Development signing/team setup, a registered signed Network Filter on macOS, iPhone Developer Mode, active Focus, and real Chrome/Safari navigation tests.

## 2026-06-19 Calm System Iconography

This pass is source/design proof only. It does not prove signed-device install, App Store icon acceptance, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, StoreKit purchase, or live Mac/iPhone sync.

What changed:
- Shared brand/target/tab marks now use familiar monochrome SF Symbols inside the Re:Focus shell instead of custom hand-drawn glyphs.
- Core symbols now scan more like high-quality mobile apps: `globe` for websites, `square.grid.2x2` for apps, `gearshape` for setup, `shield` for browser protection, and `chart.bar` for stats.

Verification:
- `swift Tools/Release/VerifyCalmSystemIconographyContract.swift`

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Mac Setup Plain Language

This pass is source/copy proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- Visible Mac setup copy now says `This Mac`, `Set up Mac`, or `Turn on this Mac` instead of `Turn on filter`, `Turn on Mac blocking`, or `Mac website blocker`.
- Diagnostics and copied support reports still preserve the exact signing, entitlement, and Network Filter details needed to finish real Mac browser blocking.

Verification:
- `swift Tools/Release/VerifyMacSetupPlainLanguageContract.swift`

Runtime gate remains unchanged: physical proof still requires a real Apple Development certificate/team, signed app and extensions, Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Premium Plain Value Strip

This is source/design proof only. It does not prove signed-device install, StoreKit sandbox purchase, restore, renewal, refunds, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, real Chrome/Safari blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Premium paywall replaced repeated annual proof bullets with one compact value strip: `Websites on Mac and iPhone` and `Apps stay local`.
- The visible boundary copy now says `One saved list. Blocking turns on per device.`
- Monthly fallback copy now says `Mac and iPhone, billed monthly.`

Fresh Mobbin MCP references inspected:
- [Opal subscription value](https://mobbin.com/screens/d0e1b80e-c7b5-4554-a5a8-72f3f592288d)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification:
- `swift Tools/StoreKit/VerifyPremiumPaywallPlainValueStripContract.swift`

Runtime gate remains unchanged: real Chrome/Safari blocking still requires Apple signing/team setup, signed Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Website Command Header Card

This is source/design proof only. It does not prove signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, StoreKit sandbox purchase, or live Mac/iPhone sync.

What changed:
- Websites now starts with one command card carrying the saved-site count, local blocking state, and compact Mac/iPhone relationship line.
- The primary action below the card still owns setup/start/test, so the app does not imply saved sites are actively blocked before the local blocker is ready and Focus is active.
- The responsive row collapses with `ViewThatFits`, reducing first-viewport crowding on iPhone.

Fresh Mobbin MCP references inspected:
- [Opal blocking status sheet](https://mobbin.com/screens/3ad2ad02-3dd4-4a0a-8ad3-ca81a76256f0)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal setup flow](https://mobbin.com/flows/79ce4841-55da-4728-9ea4-29b3b162ba02)

Verification:
- `swift Tools/Sync/VerifyWebsiteCommandHeaderCardContract.swift`

Runtime gate remains unchanged: real Chrome/Safari blocking still requires Apple signing/team setup, signed Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain browser navigation.

## 2026-06-19 Mac Focus Setup Continues To Start

This is source/flow proof only. It does not prove signed-device install, signed macOS Network Filter acceptance, Chrome blocking, Safari blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

What changed:
- Mac Focus now distinguishes setup-only repair from the actual Start Focus intent.
- When the Start action needs Mac website setup, it asks for setup with `startFocusAfterSetup: true`.
- If macOS accepts the signed filter setup, ReFocus continues into the guarded `startFocusSession()` path instead of leaving the user in a half-on state.

Fresh runtime diagnosis:
- `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` still fails for the current local build.
- The Mac app and embedded filter are ad-hoc or missing TeamIdentifier.
- The signed products are missing content-filter/App Group runtime entitlements.
- macOS PlugIn registration is not registered, and the System Extension is not listed.
- `security find-identity -v -p codesigning` reports `0 valid identities found`.

Fresh Mobbin MCP references inspected:
- [Opal setup prerequisite](https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918)
- [Opal permission setup](https://mobbin.com/screens/ac1b7ce2-fa70-4c8e-9d14-f33522efe390)
- [Opal access gate](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862)

Verification:
- `swift Tools/Enforcement/VerifyMacFocusSetupContinuesToStartContract.swift`

Runtime gate remains blocked: saving `tinder.com` is working, but Chrome cannot be proven blocked until Apple signing/team setup, signed Network Filter runtime acceptance, active Focus, and real browser navigation all pass.

## 2026-06-19 Blocking Readiness Next Action Copy

This is copy/source proof only. It does not prove signed-device install, signed macOS Network Filter acceptance, Chrome blocking, Safari blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

What changed:
- Physical readiness now starts with `Saved sites are ready. Blocking is not.`
- The first failure block names the next work as Mac signing, iPhone Developer Mode, and one blocking check instead of leading with raw diagnostic language.
- Websites, native Mac Websites, Premium, and Settings copied setup reports now explain that ReFocus can save/sync sites, but this Mac cannot stop Chrome until the signed filter setup passes.

Fresh Mobbin MCP references inspected:
- [Opal setup prerequisite](https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918)
- [Opal permission continuation](https://mobbin.com/screens/93ea9332-6a17-4f88-973d-bdd4fd68cc6c)
- [Opal access gate](https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc)

Verification:
- `swift Tools/Devices/VerifyBlockingReadinessPlainStatusContract.swift`

Runtime gate remains blocked: real browser blocking still requires Apple signing/team setup, signed Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain navigation.

## 2026-06-19 Sync Sign-In Simple Next Action

This is source/design proof only. It does not prove StoreKit sandbox purchase, restore, renewal, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Sync Sign-In now says `Same saved sites` with `Add once. Use on Mac and iPhone.`
- The one-action ladder is now plain: `Use on Mac and iPhone`, `Set up Mac` / `Use iPhone`, `Add Website`, `Add first site`, `Open Mac` / `Open iPhone`, then `Start Focus`.
- Removed older setup labels like `Use websites on this Mac`, `Open Setup`, and `Add your first website`.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal subscription setup](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)

Verification:
- `swift Tools/StoreKit/VerifySyncSignInSimpleNextActionContract.swift`

Runtime gate remains blocked: real paid sync and blocking proof still requires StoreKit sandbox purchase/restore, Apple signing/team setup, signed Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real Mac/iPhone browser/device QA.

## 2026-06-19 Settings Saved Sites No Premature Blocking

This is source/design proof only. It does not prove StoreKit sandbox purchase, restore, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Settings Premium setup and Connected Devices empty states now say `Add sites once. Use them on Mac and iPhone.`
- Removed empty/setup-state copy that claimed saved sites `block` on Mac and iPhone before local blockers and Focus are active.

Fresh Mobbin MCP references inspected:
- [Opal subscription setup](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [Opal permission setup](https://mobbin.com/screens/7d462c63-7051-4f8c-98b0-8035ded1aefb)

Verification:
- `swift Tools/Sync/VerifySettingsSavedSitesNoPrematureBlockingContract.swift`

Runtime gate remains blocked: real blocking proof still requires Apple signing/team setup, signed Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real Mac/iPhone browser/device QA.

## 2026-06-19 Website Browser Still Opens State

This is source/design proof only. It does not prove signed-device install, signed macOS Network Filter acceptance, Chrome blocking, Safari blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

What changed:
- The Websites first viewport now names the visible failure mode: a saved site can still open in the browser until local setup passes.
- The Mac/iPhone compact line is hidden until account/device proof makes that relationship useful.
- The saved-site row stays informational until Focus is active and the local blocker is on.

Fresh Mobbin MCP references inspected:
- [Opal setup gate](https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification:
- `swift Tools/Enforcement/VerifyWebsiteBrowserStillOpensPlainStateContract.swift`

Runtime gate remains blocked: real Chrome/Safari blocking still requires Apple signing/team setup, signed Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain navigation.

## 2026-06-20 Focus Start Simulator Calm

This is source/design proof only. It does not prove signed-device install, Safari Content Blocker enforcement, Chrome/Safari blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

What changed:
- The iOS simulator Focus card no longer makes saved-site setup look like a warning dashboard.
- Selected saved sites remain visible in the hero and blocker row.
- The simulator-only limitation is one quiet note: `Use iPhone` and `Simulator saves sites. iPhone blocks them.`
- The main setup action is `Use iPhone`, not a vague setup label.

Fresh Mobbin MCP references inspected:
- [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal focus setup rows](https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365)
- [Opal active focus timer](https://mobbin.com/screens/fb8b2e36-3ddc-4750-a06a-74acc284eac0)

Screenshot evidence:
- Before/input sweep: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/current-goal-sweep-20260620/iphone17-focus.png`
- After rebuilt iPhone 17 simulator install: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/focus-start-simulator-calm-20260620/iphone17-focus-after.png`

Verification:
- `swift Tools/Sync/VerifyFocusStartFriendlyProtectionCheckContract.swift`
- `swift Tools/Enforcement/VerifyFocusStartSafariSetupGateContract.swift`

Runtime gate remains blocked: real iPhone website blocking still requires signed physical install, Safari Content Blocker enablement, active Focus, and real Safari navigation.

## 2026-06-20 Sync Sign-In Finish Setup Recovery

This is source/design proof only. It does not prove StoreKit sandbox purchase, restore, renewal, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Sync Sign-In recovery now says `Finish this iPhone/Mac`, `Saved sites are ready. Finish setup here.`, `This iPhone/Mac still needs setup.`, and `Finish setup`.
- Removed `Setup did not finish.` from the live recovery copy because it sounded like an app failure instead of a normal setup continuation.
- The current-device snapshot row now uses `Finish` with `Finish setup to use saved sites here.`

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/aa96680a-12b9-4449-9a64-d8f4a162fba0)
- [WhatsApp device setup](https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a)
- [WhatsApp device/help rows](https://mobbin.com/screens/8433ddae-44a7-4b76-a8ad-34be4b913d00)
- [Opal setup prerequisite](https://mobbin.com/screens/4b7d0e28-eee4-4411-9693-3080587b5da5)
- [Opal subscription setup](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [Opal annual setup](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9)

Screenshot evidence:
- Before: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/sync-signin-route-audit-20260620/iphone17-sync-recovery-before.png`
- After: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/sync-signin-route-audit-20260620/iphone17-sync-recovery-after.png`

Verification:
- `swift Tools/StoreKit/VerifySyncSignInDeviceSetupCopyContract.swift`

Runtime gate remains blocked: real StoreKit purchase, Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter acceptance, Chrome/Safari blocking, Mac app termination, and live Mac/iPhone sync still require signed physical-device QA.

## 2026-06-19 Focus Hero Selected Protection Copy

This is source/design proof only. It does not prove signed-device install, signed macOS Network Filter acceptance, Chrome blocking, Safari blocking, Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

What changed:
- Focus hero copy names selected apps/sites before Start Focus instead of saying `All set`.
- Active timer-only sessions say nothing is blocked, so a timer is not mistaken for protection.
- Mac Focus says `Start Focus` / `Pick blockers` instead of inactive `Ready`, and it keeps the Chrome-still-opens boundary when sites are selected without a working Mac filter.

Fresh Mobbin MCP references inspected:
- [Opal start-session setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal active focus timer](https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4)

Verification:
- `swift Tools/Sync/VerifyFocusHeroSelectedProtectionCopyContract.swift`

Runtime gate remains blocked: real Chrome/Safari blocking still requires Apple signing/team setup, signed Mac Network Filter runtime acceptance, iPhone Developer Mode, active Focus, and real saved-domain navigation.

## 2026-06-20 Compact Device Icon Simplification

This is source/design proof only. It does **not** prove StoreKit sandbox purchase, restore, renewal, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Sync Sign-In compact rows now use literal iPhone/Mac row marks instead of the compressed Mac+iPhone pair glyph.
- The current-device recovery card uses `currentDeviceMarkKind`; the open-other-device step uses `otherDeviceMarkKind`.
- The broader Mac+iPhone symbol remains available for concept-level setup, but not inside small recovery rows.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp linked-device rows](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)
- [Opal settings/setup icon reference](https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d)
- [Opal setup reference](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)

Screenshot evidence:
- Before: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/icon-simplification-20260620/iphone17-sync-signin-before.png`
- Before: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/icon-simplification-20260620/iphone17-connected-devices-before.png`
- After: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/icon-simplification-20260620/iphone17-sync-signin-after.png`
- After: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/icon-simplification-20260620/iphone17-connected-devices-after.png`

Verification:
- `swift Tools/StoreKit/VerifySyncSignInCompactDeviceIconContract.swift`
- `swift Tools/StoreKit/VerifySyncSignInMacIPhoneCopyContract.swift`
- `swift Tools/StoreKit/VerifySyncSignInActivationCockpitContract.swift`
- `swift Tools/StoreKit/VerifyPremiumSyncIconographyParityContract.swift`

Runtime gate remains blocked: real StoreKit purchase, Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter acceptance, Chrome/Safari blocking, Mac app termination, and live Mac/iPhone sync still require signed physical-device QA.

## 2026-06-20 Mac Blocking Runtime Reality Check

This is a failed physical/runtime proof, not a pass. It confirms why the user could still open `tinder.com` in Chrome after saving the site.

Fresh evidence:
- `security find-identity -v -p codesigning` returns `0 valid identities found`.
- `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready` fails because the built Mac app and embedded Network Filter are ad-hoc or missing TeamIdentifier, runtime content-filter/App Group entitlements are missing, PlugIn registration is absent, and `systemextensionsctl list` does not show the filter.
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` fails because the Apple account is a free Personal Team, no Apple Development signing identity exists, the Mac Network Filter runtime is not ready, and the physical iPhone has Developer Mode disabled.

Fresh current UI evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/mac-websites-blocking-current-20260620/mac-websites-current.png`
- The app no longer implies the saved site is blocked. It says `tinder.com is saved. Chrome will still open it.`, `Chrome not blocked`, and `Set up Mac`.

Passing source guards:
- `swift Tools/Enforcement/VerifyMacWebsiteRuntimeBlockingGateContract.swift`
- `swift Tools/Enforcement/VerifyMacNetworkFilterFocusActivationContract.swift`
- `swift Tools/Enforcement/VerifyMacNetworkFilterRuntimeEntitlementPreflightContract.swift`
- `swift Tools/Enforcement/VerifyMacWebsiteBlockingImpossibleStateContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteBlockingTestRowSimpleCopyContract.swift`
- `swift Tools/Enforcement/VerifyWebsiteTrySiteRefreshesLocalBlockerContract.swift`

Runtime gate remains blocked: real Chrome/Safari blocking still requires paid Apple Developer access with Network Extension capability, an Apple Development certificate, a signed Mac app/filter accepted by macOS, active Focus, and real saved-domain navigation.

## 2026-06-20 Connected Devices Empty Sites First Action

This is source/simulator design proof only. It does **not** prove StoreKit sandbox purchase, restore, renewal, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome/Safari blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Connected Devices empty state now leads with `Add saved sites` and one `Add sites` action.
- The device rows say `Linked` instead of `On`, so linked devices are not confused with active browser blocking.
- The detailed handoff still keeps physical proof honest: Start Focus and try one saved site on signed Mac and iPhone.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal setup prerequisite](https://mobbin.com/screens/083ac22c-d999-4626-b619-234886b9d918)
- [Opal access gate](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/connected-devices-empty-sites-first-action-20260620/iphone17-connected-devices-after.png`

Verification:
- `swift Tools/Sync/VerifyConnectedDeviceEmptySitesFirstActionContract.swift`

Runtime gate remains blocked: real Mac/iPhone blocking and sync proof still require signed physical-device QA with active Focus and real saved-domain navigation.

## 2026-06-20 Premium One Website List Buyer Path

This is source/simulator design proof only. It does **not** prove StoreKit sandbox purchase, restore, renewal, signed-device install, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter acceptance, Chrome/Safari blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- Onboarding now explains Premium as one website list for Mac and iPhone, with apps kept private/local to each device.
- The unpaid Premium paywall now presents one annual value card instead of repeating sync/setup concepts.
- The visual pass replaces the lifeless generic globe with a branded shared-list object and a subtle premium wash; this is visual proof only, not runtime protection proof.
- The wording deliberately avoids claiming saved sites already block on Mac or iPhone.

Fresh Mobbin MCP references inspected:
- [Opal subscription setup](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [Opal focus-session object/sheet](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal annual paywall](https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9)
- [WhatsApp device setup](https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-one-website-list-buyer-path-20260620/iphone17-onboarding-sync-after.png`
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-one-website-list-buyer-path-20260620/iphone17-paywall-unpaid-after.png`

Verification:
- `swift Tools/StoreKit/VerifyPremiumOneWebsiteListBuyerPathContract.swift`

Runtime gate remains blocked: real paid conversion proof still needs StoreKit sandbox purchase/restore, and real blocking still needs signed physical-device QA with real Screen Time shields, signed macOS Network Filter acceptance, active Focus, real Chrome/Safari navigation, and live Mac/iPhone sync.

## 2026-06-20 Blocking Target Real Icon Summary

This is source/simulator design proof only. It does **not** prove real iOS app shielding, real Safari Content Blocker enforcement, signed macOS app termination, signed macOS Network Filter blocking, or live Mac/iPhone sync.

What changed:
- Focus start summary now shows selected blocker identity before the text: Screen Time token icons for iOS apps/categories/web domains, favicons for websites, and stored macOS app icons for Mac app blockers.
- The iPhone simulator screenshot proves the saved-site case with a real favicon in the summary pill.
- The app-token and Mac-app branches are source/build verified; real selected app icons still need physical-device selection because Screen Time tokens cannot be seeded meaningfully in simulator.

Fresh Mobbin MCP reference inspected:
- [Opal selected blocking/app identity](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/blocking-target-real-icon-summary-20260620/iphone17-focus-saved-sites-icons.png`

Verification:
- `swift Tools/Sync/VerifyBlockingTargetRealIconSummaryContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real app icons and blocking need signed physical iPhone selection, real Screen Time shields, signed macOS app blocking, real Safari/Chrome blocking, and live Mac/iPhone sync.

## 2026-06-20 App Icon First Selection Surface

This is source/simulator design proof only. It does **not** prove real iOS app shielding, real selected-app icon rendering from a physical Screen Time picker, signed macOS app termination, signed macOS Network Filter blocking, or live Mac/iPhone sync.

What changed:
- Empty Apps now previews the expected app-icon result instead of leaving a blank first viewport.
- Selected app rows now lead with Apple's native Screen Time `Label(token)` app/category identity, then place `Remove` as a trailing secondary action.
- The simulator screenshot proves the empty-state layout and no-clipping fix; the selected-app icon branch is source/build verified and still needs physical-device selection.

Fresh Mobbin MCP references inspected:
- [Opal selected blocking/app identity](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal apps blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/app-icon-first-selection-surface-20260620/iphone17-apps-after.png`

Verification:
- `swift Tools/Enforcement/VerifyAppIconFirstSelectionSurfaceContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real app icons and blocking need signed physical iPhone app selection, real Screen Time shields, signed macOS app blocking, real Safari/Chrome blocking, and live Mac/iPhone sync.

## 2026-06-20 Routine Real Target Icon Surface

This is source/simulator design proof only. It does **not** prove real iOS app shielding, real selected-app icon rendering from a physical Screen Time picker, signed macOS app termination, signed macOS Network Filter blocking, or live Mac/iPhone sync.

What changed:
- Routines now show starter blocker sets first when saved routines have no blockers.
- Starter rows use real favicons for the websites inside each routine instead of abstract routine symbols.
- Saved routine rows reuse the same target-preview component and can show native Screen Time app/category icons after physical-device app selection.

Fresh Mobbin MCP references inspected:
- [Opal app-selection hero](https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e)
- [Opal selected category list](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/routine-real-target-icon-surface-20260620/iphone17-routines-after.png`

Verification:
- `swift Tools/Enforcement/VerifyRoutineRealTargetIconSurfaceContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real selected app icons and blocking need signed physical iPhone app selection, real Screen Time shields, signed macOS app blocking, real Safari/Chrome blocking, and live Mac/iPhone sync.

## 2026-06-20 App Icon First Selection Surface Follow-Up

This is source/simulator design proof only. It does **not** prove real selected iPhone app icons, real iOS app shielding, signed macOS app termination, signed macOS Network Filter blocking, or live Mac/iPhone sync.

What changed:
- Empty Apps uses recognizable YouTube, Instagram, and TikTok marks instead of fake generic symbols.
- Real selected Screen Time apps, categories, and web domains are rendered through one shared `ScreenTimeTargetIconStack` in Apps, routine editing, and Focus previews.
- The selected-token path is source/build verified, but a physical signed iPhone is still required because simulator cannot provide real FamilyControls app selections.

Fresh Mobbin MCP references inspected:
- [Opal app search/selection](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9)
- [Opal activity picker](https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf)
- [Opal selected blocking/app identity](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal apps blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/blocking-target-icons-everywhere-20260620/iphone17-apps-icon-rule-after.png`

Verification:
- `swift Tools/Enforcement/VerifyAppIconFirstSelectionSurfaceContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real selected app icons and blocking need signed physical iPhone app selection, real Screen Time shields, signed macOS app blocking, real Safari/Chrome blocking, and live Mac/iPhone sync.

## 2026-06-20 Settings Premium Sync Account State

This is source/simulator design proof only. It does **not** prove StoreKit sandbox purchase/restore, Sign in with Apple, live Supabase account sync, real Safari Content Blocker enforcement, signed macOS Network Filter acceptance, or live Mac/iPhone blocking.

What changed:
- The Settings command card is no longer a generic feature pitch when Premium is already active.
- Paid signed-out state now says `Sign in once` and `Premium is active. This connects saved sites on Mac and iPhone.`
- Related command states use plain labels like `Try again`, `Wait a moment`, `Open the other device`, `Add a site`, and `Check both devices`.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal settings/setup](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/settings-premium-sync-account-state-20260620/iphone17-settings-after.png`

Verification:
- `swift Tools/StoreKit/VerifySettingsPremiumSyncAccountStateContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: StoreKit purchase/restore, Apple sign-in, live Mac/iPhone Supabase sync, real iOS Safari blocking, signed macOS Network Filter blocking, and real Chrome/Safari navigation still need physical-device QA.

## 2026-06-20 Blocks Overview Real Target Icons

This is source/simulator design proof only. It does **not** prove real selected iPhone app icons, real iOS app shielding, signed macOS app termination, signed macOS Network Filter blocking, or live Mac/iPhone sync.

What changed:
- The Blocks overview Websites row now leads with saved-site favicons when saved domains exist.
- The iPhone apps row uses native Screen Time token icons after real app/category/web-domain selection.
- Generic marks remain only as empty fallbacks, because a real icon is not available before a user chooses the target.

Fresh Mobbin MCP references inspected:
- [Opal selected blocking/app identity](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal apps blocked sheet](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/real-blocked-target-icons-20260620/iphone17-blocks-real-icons-after.png`

Verification:
- `swift Tools/Enforcement/VerifyBlocksOverviewRealTargetIconsContract.swift`
- `swift Tools/Enforcement/VerifyAppIconFirstSelectionSurfaceContract.swift`
- `swift Tools/Sync/VerifyBlockingTargetRealIconSummaryContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real selected app icons and blocking need signed physical iPhone app selection, real Screen Time shields, signed macOS app blocking, real Safari/Chrome blocking, and live Mac/iPhone sync.

## 2026-06-20 Connected Devices Choose One List

This is source/simulator design proof only. It does **not** prove StoreKit purchase/restore, Apple sign-in, live Supabase sync, real Safari Content Blocker enforcement, signed macOS Network Filter acceptance, or live browser blocking.

What changed:
- The Connected Devices mismatch state now frames recovery as a decision: `Choose one list`.
- The saved-sites row says `Choose`, and the primary button says `Choose list`.
- The old `Update saved sites` / `Update sites` wording is removed from this connected-device mismatch path.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp linked-device row](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)
- [Opal settings status](https://mobbin.com/screens/9e4d2571-bb01-421a-9d63-63154ac865f0)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/connected-devices-choose-one-list-20260620/iphone17-connected-devices-after.png`

Verification:
- `swift Tools/Sync/VerifyConnectedDeviceChooseOneListContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: StoreKit purchase/restore, Apple sign-in, live Mac/iPhone Supabase sync, real iOS Safari blocking, signed macOS Network Filter blocking, and real Chrome/Safari navigation still need physical-device QA.

## 2026-06-20 Premium Real Saved Target Icons

This is source/simulator design proof only. It does **not** prove real selected iPhone app icons, Screen Time shields, StoreKit purchase/restore, signed macOS app termination, signed macOS Network Filter blocking, or live Mac/iPhone sync.

What changed:
- Premium paywall and sync setup now show saved-site favicons when saved domains exist.
- Premium setup app rows use native Screen Time token icons on iOS and stored Mac app icons on macOS when selected app targets exist.
- Generic symbols remain as empty/setup fallbacks only.

Fresh Mobbin MCP references inspected:
- [Opal selected blocker setup](https://mobbin.com/screens/1d0d89ab-2742-4247-a8ec-f6c04cb20d8d)
- [Opal blocker setup empty state](https://mobbin.com/screens/4aaa3151-44d3-48ad-a506-2a493cdced98)
- [Opal category/app setup](https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-real-saved-site-icons-20260620/iphone17-paywall-real-site-icons-final.png`
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-real-saved-site-icons-20260620/iphone17-sync-signin-real-site-icons-final.png`

Verification:
- `swift Tools/StoreKit/VerifyPremiumRealSavedTargetIconsContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real selected app icons and blocking need signed physical iPhone app selection, real Screen Time shields, signed macOS app blocking, real Safari/Chrome blocking, and live Mac/iPhone sync.

## 2026-06-20 Premium Fallback Continue CTA

This is source/simulator design proof only. It does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- The unpaid Premium annual-card fallback now uses `Continue` instead of plan-loading wording.
- The hidden `Help` section still preserves plan-loading support details, copy/share support report actions, and Apple plan status.
- Real saved-site icons stay visible on the annual card when saved sites exist.

Fresh Mobbin MCP references inspected:
- [Opal App Store yearly plan](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810)
- [Opal trial/monthly paywall](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-fallback-continue-cta-20260620/iphone17-paywall-continue-final.png`

Verification:
- `swift Tools/StoreKit/VerifyPremiumFallbackContinueCTAContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: StoreKit purchase/restore, real selected app icons and blocking, signed macOS app blocking, real Safari/Chrome blocking, and live Mac/iPhone sync need signed physical-device QA.

## 2026-06-20 Activity Ready Target Icons

This is source/simulator design proof only. It does **not** prove real selected iPhone app icons, Screen Time shields, signed macOS app termination, signed macOS Network Filter blocking, Safari/Chrome blocking, live Activity sync, or live Mac/iPhone sync.

What changed:
- Activity shows a `Ready blockers` row with real target icons when saved blockers exist but no weekly protected session has finished.
- True-empty users still see honest zero metrics.
- Weekly defended-site chips now include favicons.

Fresh Mobbin MCP references inspected:
- [Opal activity/progress](https://mobbin.com/screens/4fe2f19c-4f1f-4171-8d7f-89b3eb3746f1)
- [Opal progress/detail](https://mobbin.com/screens/57936754-5497-4e8a-99ae-c227f307492e)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/activity-ready-target-icons-20260620/iphone17-activity-ready-targets-after.png`

Verification:
- `swift Tools/Retention/VerifyActivityReadyTargetIconsContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real selected app icons, real blocking, live Activity sync, and live Mac/iPhone sync need signed physical-device QA.

## 2026-06-20 Blocking Object Icon Priority

This is source/simulator design proof only. It does **not** prove real iPhone Screen Time app icons, Screen Time shields, signed macOS app termination, signed macOS Network Filter blocking, Safari/Chrome blocking, or live Mac/iPhone sync.

What changed:
- Blocks header summary chips now show selected app tokens, saved-site favicons, or stored Mac app icons before text.
- Focus setup shows saved-site favicons in the Websites row once domains exist.
- Session history blocked-site chips show the favicon next to each blocked domain.
- Generic symbols remain only where no concrete app/site target exists yet.

Fresh Mobbin MCP references inspected:
- [Opal selected blocker identity](https://mobbin.com/screens/a1fc465a-9b0a-45fd-b485-085e395c63f1)
- [Opal selected category list](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/blocking-object-icon-priority-20260620/iphone17-blocks-target-icons-summary-after.png`

Verification:
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real selected app icons and real blocking need signed physical iPhone Screen Time selection, real shields, signed macOS app blocking, real Safari/Chrome blocking, and live Mac/iPhone sync.

## 2026-06-21 App Icon First Selection Surface

This is source/simulator design proof only. It does **not** prove real iPhone Screen Time app icons on a signed physical device, Screen Time shields, Safari Content Blocker enforcement, signed macOS app termination, signed macOS Network Filter blocking, Safari/Chrome blocking, or live Mac/iPhone sync.

What changed:
- Empty Apps setup now says `Pick distracting apps.` so the first viewport does not repeat `Choose apps` in the card, button, and row.
- Empty Apps now says `Choose apps` and `Apps stay on this iPhone.` instead of describing the placeholder.
- Selected Screen Time blocker rows now use the same object order everywhere: icon tile, target title, compact remove icon.
- The old text-heavy `Remove` pill is removed from selected app/category/web-domain rows.
- Compact Screen Time target stacks now use caller-provided scale so app icons can stay readable in summary chips and focus previews.

Fresh Mobbin MCP references inspected:
- [Opal selected blocker identity](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal selected category list](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal app selection setup](https://mobbin.com/screens/1c5b9690-97fa-495b-9787-326696f08889)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/app-icon-first-selection-rail-20260621/iphone17-app-selection-rail-after.png`

Verification:
- `swift Tools/Enforcement/VerifyAppIconFirstSelectionSurfaceContract.swift`
- `swift Tools/Enforcement/VerifyAppSelectionEditingContract.swift`
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`

Runtime gate remains blocked: real selected app icons and real blocking need signed physical iPhone Screen Time selection, real shields, signed macOS app blocking, real Safari/Chrome blocking, and live Mac/iPhone sync.

## 2026-06-20 Sync Sign-In Less Setup Copy

This is source/simulator design proof only. It does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, or live Mac/iPhone sync.

What changed:
- The sync sign-in recovery card now shows one state sentence: `Your saved sites are ready.`
- The old duplicate `This iPhone still needs setup.` preview message is removed.
- The current-device row says `Set up to use saved sites here.`, leaving the row status badge to say `Finish`.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp linked-device row](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/sync-signin-less-setup-copy-20260620/iphone17-sync-signin-less-setup-final.png`

Verification:
- `swift Tools/StoreKit/VerifySyncSignInLessSetupCopyContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: StoreKit purchase/restore, real selected app icons and blocking, signed macOS app blocking, real Safari/Chrome blocking, and live Mac/iPhone sync need signed physical-device QA.

## 2026-06-20 Premium Annual Card Scan Cleanup

This is source/simulator design proof only. It does **not** prove StoreKit sandbox purchase, StoreKit restore, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, Safari/Chrome blocking, or live Mac/iPhone sync.

What changed:
- The unpaid Premium paywall hero keeps the one-list promise, while the annual card now scans as `Annual`, `$99/year`, and `Continue`.
- The one-list value moved into a smaller badge and summary instead of repeating as the card title.
- The shared-list hero object is smaller so the purchase decision appears sooner.

Fresh Mobbin MCP references inspected:
- [Opal subscription paywall](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-annual-card-scan-cleanup-20260620/iphone17-paywall-after.png`

Verification:
- `swift Tools/StoreKit/VerifyPremiumAnnualCardScanCleanupContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: StoreKit purchase/restore, real selected app icons and blocking, signed macOS app blocking, real Safari/Chrome blocking, and live Mac/iPhone sync need signed physical-device QA.

## 2026-06-20 Blocking Object Icon Priority - Mac app icon fallback

This is source/build design proof only. It does **not** prove real iPhone Screen Time app icons, Screen Time shields, signed macOS app termination, signed macOS Network Filter blocking, Safari/Chrome blocking, or live Mac/iPhone sync.

What changed:
- Mac app icon fallback now tries stored icon data, the installed bundle icon, and the running app icon before using a generic app glyph.
- Blocks summary, Mac app list, Focus preview, Activity ready-target row, and Premium setup rows share the same selected-app icon renderer.
- iOS compact Screen Time token previews render larger so real app icons stay recognizable.

Fresh Mobbin MCP reference inspected:
- [Opal app usage rows](https://mobbin.com/screens/fdaffb7b-4301-497a-beac-17e71e02be2c)

Verification:
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real selected app icons and real blocking need signed physical iPhone Screen Time selection, real shields, signed macOS app blocking, real Safari/Chrome blocking, and live Mac/iPhone sync.

## 2026-06-21 Connected Devices Choose One List - Visible Choices

This is simulator/source design proof only. It does **not** prove real Mac/iPhone policy resolution, StoreKit purchase/restore, signed iPhone Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, Safari/Chrome blocking, or live Mac/iPhone sync.

What changed:
- The connected-device mismatch state now shows visible list choices before the `Choose list` action.
- The current-device list row uses saved-site favicons and site count.
- The other-device row names the paired device and shows its site count.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [Opal app lists](https://mobbin.com/screens/bfae038b-9ea6-4d0e-8c2a-c68c2b5c3d71)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/connected-devices-device-named-20260621/iphone17-connected-devices-after.png`

Verification:
- `swift Tools/Sync/VerifyConnectedDeviceChooseOneListContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real conflict resolution must be tested by editing websites differently on signed Mac and signed iPhone, choosing one list, opening the other device, and confirming both devices show the same saved sites and actually block during Focus.

## 2026-06-21 Schedule Real Target Icon Rows

This is simulator/source design proof only. It does **not** prove real iPhone Screen Time token icons, Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, Safari/Chrome blocking, live schedule sync, or live Mac/iPhone sync.

What changed:
- Schedule template rows now preview the saved-site favicons they add.
- Saved schedule rows now place real target icons before schedule text, with the clock icon only as an empty-blocklist fallback.
- Schedule website editor rows now use shared `WebsiteFavicon` fallback behavior.

Fresh Mobbin MCP references inspected:
- [Opal App Lists](https://mobbin.com/screens/62f0ad06-529a-445f-a927-a29d69baaa75)
- [Opal Block Screens](https://mobbin.com/screens/4c4845de-33a0-47e0-a8ca-cb5339fa8186)

Screenshot evidence:
- `/Users/jasonlam/Documents/Re:Focus/scratch/qa/schedule-real-target-icon-rows-20260621/iphone17-schedules-after.png`

Verification:
- `swift Tools/Enforcement/VerifyScheduleRealTargetIconRowsContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real selected app icons and schedule blocking require signed physical iPhone Screen Time selection/shields, signed macOS blocking, Safari/Chrome proof, and live Mac/iPhone schedule sync.

## 2026-06-21 Physical Proof Handoff First Actions

This is source/readiness proof only. It does **not** prove StoreKit purchase/restore, signed iPhone Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, Safari/Chrome blocking, or live Mac/iPhone sync.

What changed:
- `RunPhysicalProofHandoff.swift` now puts the live `Blocking setup status` block first in the handoff instead of opening with a static setup checklist.
- The current state remains honest: `Saved sites are ready. Blocking is not.`
- Browser testing now reads as `After these pass` until signing/device setup is actually ready.
- Setup notes and the full runtime proof checklist stay below the first actions.

Fresh Mobbin MCP references inspected:
- [Opal Screen Time access](https://mobbin.com/screens/e43bb560-bf44-4567-a495-9861e59c635b)
- [Opal permission explanation](https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862)
- [Opal secure setup](https://mobbin.com/screens/7252919d-22aa-4a38-b779-dd4687e2b080)

Verification:
- `swift Tools/Devices/VerifyPhysicalProofHandoffContract.swift`
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails for real blockers: paid Apple Developer account/certificate setup, signed macOS Network Filter runtime, iPhone availability, and iPhone Developer Mode.

Runtime gate remains blocked: do not claim real blocking or live paid sync until the signed physical-device checklist passes and Chrome/Safari/iPhone Screen Time behavior is observed.

## 2026-06-21 App Icon Identity Cleanup

This is source/build design proof only. It does **not** prove real selected iPhone app icons, Screen Time shields, Safari Content Blocker enforcement, signed macOS app blocking, Safari/Chrome blocking, or live Mac/iPhone sync.

What changed:
- The Apps empty preview no longer fakes app identity with saved-site favicons.
- Schedule app blocking now shows the selected Screen Time app/category/web-domain icon stack when selections exist.
- Selected blocker rows render Apple token icons larger so the real selected target is the scan anchor.

Fresh Mobbin MCP references inspected:
- [Opal app selection intro](https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e)
- [Opal selected apps list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal searchable app picker](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9)

Verification:
- `swift Tools/Enforcement/VerifyAppIconFirstSelectionSurfaceContract.swift`

Runtime gate remains blocked: real selected app icons and actual app blocking still require signed physical iPhone Screen Time selection/shields and signed macOS app blocking proof.

## 2026-06-21 Premium Paywall Consumer CTA Reconciliation

This is source/contract design proof only. It does **not** prove StoreKit sandbox purchase, restore, renewal, refund handling, signed physical iPhone Screen Time app selection/shields, Safari Content Blocker enforcement, signed macOS Network Filter/browser blocking, Mac app termination, Chrome/Safari blocking, or live Mac/iPhone sync.

What changed:
- Premium paywall now keeps the paid promise simple: `$99/year keeps your saved sites on Mac and iPhone.` for saved-site buyers and `$99/year. Add sites once. Use them on Mac and iPhone.` for empty-list buyers.
- StoreKit-unavailable fallback remains buyer-facing with `Continue`; loaded StoreKit product rows remain Apple-standard with `Subscribe`.
- iOS and macOS onboarding now say `Same saved sites`, `$99/year. Use saved sites on Mac and iPhone.`, `Use on Mac and iPhone`, and `Apps stay on each device.`
- Settings paid account-state copy now uses the same `Same saved sites` language.
- Paid setup icon guardrails now verify real saved-site favicons, selected iPhone app/category token stacks, and macOS app icons before generic setup symbols.

Fresh Mobbin MCP references inspected:
- [Opal App Store subscription sheet](https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810)
- [Opal restore/free-week paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal trial explanation](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal plan/loading paywall](https://mobbin.com/screens/1c32fc40-46ae-4531-8371-9877f9d5e978)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification:
- `STOREKIT_VERIFY total=51 fail=0`
- `swift Tools/Onboarding/VerifyOnboardingSyncHonestPolicyCopyContract.swift`
- `git diff --check`
- `swift test --jobs 1` (23 tests)
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: do not claim paid sync, real StoreKit purchase, real app/site blocking, or live Mac/iPhone protection until the signed physical-device checklist and browser/iPhone runtime proof pass.

## 2026-06-21 Blocker Icon Tile Polish

This is source/build design proof only. It does **not** prove real selected iPhone app icons on a signed physical device, Screen Time shields, signed macOS app termination, signed macOS Network Filter blocking, Safari/Chrome blocking, or live Mac/iPhone sync.

What changed:
- Focus blocker summaries now render selected Screen Time target icons in rounded app-icon tiles instead of circular status badges.
- Compact saved-site favicons now use rounded tiles so website and app blockers share one recognizable icon language.
- Selected blocker lists keep the real token icon first and add a small `Remove` column label to make deselection easier after selection.
- Activity verification now checks the shared `MacAppIcon` resolver for stored/installed/running app icons before fallback.

Fresh Mobbin MCP references inspected:
- [Opal app-selection hero](https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e)
- [Opal selected blocker list](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal selected blocker count state](https://mobbin.com/screens/97ec3c07-0315-4518-b164-6314543313eb)

Verification:
- `swift Tools/Sync/VerifyBlockingTargetRealIconSummaryContract.swift`
- `swift Tools/Retention/VerifyActivityReadyTargetIconsContract.swift`
- `swift Tools/Enforcement/VerifyAppIconFirstSelectionSurfaceContract.swift`
- `swift Tools/Enforcement/VerifyAppSelectionDeselectAffordanceContract.swift`
- `swift Tools/Enforcement/VerifyBlocksOverviewRealTargetIconsContract.swift`
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`
- `swift Tools/Enforcement/VerifyRoutineRealTargetIconSurfaceContract.swift`
- `swift Tools/Enforcement/VerifyScheduleRealTargetIconRowsContract.swift`
- `git diff --check`
- `swift test --jobs 1` (23 tests)
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real selected app icons and actual app/site blocking need signed physical iPhone Screen Time selection/shields, signed macOS app blocking, Safari/Chrome proof, and live Mac/iPhone sync.

## 2026-06-21 App Selection Remove Hit Target Follow-Up

This is source/build design proof only. It does **not** prove native `FamilyActivityPicker` behavior, real selected iPhone app icons, Screen Time shields, or real blocking on a signed physical device.

What changed:
- `Deselect all` in the selected blocker rail now has a larger chip-style target.
- Selected app/category/web-domain rows still lead with the native Screen Time token icon and title.
- Row-level removal remains compact, with a small group-level `Remove` label instead of a text-heavy per-row pill.

Fresh Mobbin MCP references inspected:
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal selected app rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal category blocker rows](https://mobbin.com/screens/e31b694f-e53b-4a35-b0e0-0a12cecaa8ac)

Verification:
- `swift Tools/Enforcement/VerifyAppSelectionEditingContract.swift`
- `swift Tools/Enforcement/VerifyAppSelectionDeselectAffordanceContract.swift`
- `swift Tools/Enforcement/VerifyAppIconFirstSelectionSurfaceContract.swift`
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`
- `git diff --check`
- `swift test --jobs 1` (23 tests)
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: real selected app icons and actual app blocking need signed physical iPhone Screen Time selection/shields.

## 2026-06-22 Mac Preflight Real Target Icons

This is source/build design proof only. It does **not** prove signed macOS Accessibility app termination, signed Network Filter browser blocking, Safari Content Blocker behavior, real iPhone Screen Time shields, or live Mac/iPhone sync.

What changed:
- Mac Focus setup now shows actual selected blocker identity in the checklist.
- The combined `Block List` row renders real Mac app icons and saved-site favicons before the count summary.
- The `Apps` row keeps selected app icons even when Accessibility still needs setup.
- The `Websites` and website sync rows keep favicons whenever domains exist, with generic system symbols reserved for empty/setup fallback states.

Fresh Mobbin MCP references inspected:
- [Opal focus setup](https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd)
- [Opal selected apps list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal block list detail](https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d)

Verification:
- `swift Tools/Enforcement/VerifyMacPreflightRealTargetIconsContract.swift`
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: signed macOS app blocking, Safari/Chrome blocking, physical iPhone Screen Time selection/shields, and live Mac/iPhone sync still need real-device QA.

## 2026-06-22 Website Linked Devices Real Site Icons

This is source/build design proof only. It does **not** prove live Mac/iPhone website sync, signed Safari Content Blocker enforcement, signed macOS Network Filter browser blocking, or physical iPhone Screen Time behavior.

What changed:
- The Websites linked-device strip now shows saved-site favicons in the `Sites` cell when saved domains exist.
- The compact linked-device line also uses the saved-site favicon stack.
- The generic website policy symbol remains only for the empty saved-site fallback.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp linked device row](https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f)
- [Opal selected apps list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)

Verification:
- `swift Tools/Sync/VerifyWebsiteLinkedDevicesRealSiteIconsContract.swift`
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Runtime gate remains blocked: this source pass does not prove real website sync or real browser blocking.

## 2026-06-22 Blocking Target Identity Fallback

This is source/build design proof only. It does **not** prove signed macOS app termination, signed Network Filter browser blocking, physical iPhone Screen Time token icons, real shields, or live Mac/iPhone sync.

What changed:
- Mac app icon fallback now stays app-specific: stored icon data, installed bundle icon, and running app icon are tried first.
- If every real Mac icon source fails, the UI falls back to an app-specific initials tile instead of a generic app glyph.
- The macOS app picker row and saved blocked-app rows now share this fallback rule.
- Generic app symbols remain only for empty/setup states before a target exists.

Fresh Mobbin MCP references inspected:
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal selected app rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification:
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`

Runtime gate remains blocked: real app icons and actual blocking still need signed physical-device/runtime QA.

## 2026-06-22 Focus Empty App/Site Primary

This is source/build/simulator design proof only. It does **not** prove signed physical iPhone Screen Time app selection, real shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, Mac app termination, StoreKit sandbox purchase/restore, or live Mac/iPhone sync.

What changed:
- Empty Focus now presents the product as `Apps and sites.` instead of `One website list.`
- The first action is `Choose Apps & Sites`, and the fallback empty-start sheet uses the same app/site-neutral language.
- macOS shares the same empty-start sheet copy and opens the blocker editor on Apps first.

Screenshot evidence:
- `scratch/qa/focus-empty-app-site-primary-20260622/iphone17-focus-after.png`

Fresh Mobbin MCP references inspected:
- [Opal focus setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [Opal blocker setup](https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd)
- [Opal selected app rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)

Runtime gate remains blocked: actual app/site blocking still needs signed device and runtime proof.

## 2026-06-22 First Session Blocker Icon Readiness

This is source/build/simulator design proof only. It does **not** prove physical iPhone Screen Time app selection, real app shields, signed Safari Content Blocker enforcement, signed macOS Network Filter browser blocking, Mac app termination, StoreKit sandbox purchase/restore, or live Mac/iPhone sync.

What changed:
- First-session setup now uses real selected blocker icon renderers where possible: Screen Time target labels on iOS, saved-site favicons, and Mac app icons.
- Empty setup routes through `Choose Apps & Sites` and the shared Blocks surface.
- App-only first-session readiness no longer forces a website-only path.

Screenshot evidence:
- `scratch/qa/first-session-blocker-icons-20260622/iphone17-first-session-saved-sites.png`

Verification:
- `swift Tools/Onboarding/VerifyFirstSessionBlockerIconReadinessContract.swift`
- `swift Tools/Onboarding/VerifyFirstSessionNextActionContract.swift`

Still required on real hardware:
- Pick real iPhone apps in Screen Time and confirm the first-session row shows native app icons.
- Start a focus and confirm the real Shield UI shows the app/site identity.
- Confirm saved-site favicons match real Safari blocking behavior after the signed Safari Content Blocker is enabled.

## 2026-06-22 Focus Saved Sites Timer-First Route

This is source/build/simulator proof only. It does **not** prove real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter browser blocking, signed Mac app termination, StoreKit purchase, or live Mac/iPhone sync.

What changed:
- `focus-saved-sites` and `focus-safari-off` force Timer mode on iOS and macOS.
- The saved-site QA preview resets Focus to Timer before seeding saved websites.
- Mounted iOS and macOS Focus views handle those routes as Timer routes.
- Guardrail: `swift Tools/Sync/VerifyFocusSavedSitesRouteTimerFirstContract.swift`.

Screenshot evidence:
- `scratch/qa/focus-saved-sites-route-timer-first-20260622/iphone17-focus-saved-sites-after.png`

Fresh Mobbin MCP references inspected:
- [Opal focus setup](https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365)
- [Opal timer setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Still required on real hardware:
- Start Focus with saved sites on a signed iPhone and verify real Screen Time/Safari behavior.
- Start the same saved-site policy on signed macOS and verify browser blocking.
- Confirm live Mac/iPhone sync updates both devices without stale route state.

## 2026-06-22 First Session Object-First Readiness

This is source/build/simulator design proof only. It does **not** prove physical iPhone Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter browser blocking, signed Mac app termination, StoreKit purchase/restore, or live Mac/iPhone sync.

What changed:
- The first-session ready step now shows the blocker object first and one next action.
- Saved-site setup with Safari blocking off shows real site favicons, `2 sites`, and `Turn on this iPhone to block them.`
- The old competing action labels are reduced: `Details` is secondary, and the primary button owns the next step.
- The blocker identity contract now verifies real site favicon, Screen Time token, and Mac app icon renderers before generic fallbacks.

Screenshot evidence:
- Before: `scratch/qa/first-use-flow-audit-20260622/iphone17-first-session-setup-saved-sites.png`.
- After: `scratch/qa/first-use-flow-audit-20260622/iphone17-first-session-setup-saved-sites-after.png`.

Verification:
- `swift Tools/Onboarding/VerifyFirstSessionReadinessContract.swift`
- `swift Tools/Onboarding/VerifyMacFirstSessionReadinessContract.swift`
- `swift Tools/Onboarding/VerifySharedBlockingPlainActionContract.swift`
- `swift Tools/Onboarding/VerifyFirstSessionBlockerIconReadinessContract.swift`
- `swift Tools/Onboarding/VerifyBlockerIdentityIconContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Still required on real hardware:
- Pick real iPhone apps in Screen Time and verify selected app icons appear in setup and Focus previews.
- Turn on Safari Content Blocker and verify the saved sites actually block in Safari.
- Run a signed macOS build and verify Mac app termination plus browser blocking.
- Run StoreKit sandbox purchase/restore and live Mac/iPhone sync proof.

## 2026-06-22 Clean App Icon Summary Treatment

This is source/build design proof only. It does **not** prove physical iPhone Screen Time app selection, real shields, signed Mac app termination, Safari/Chrome blocking, StoreKit purchase/restore, or live Mac/iPhone sync.

What changed:
- Summary/header/preview surfaces use one count mark instead of repeating selected app icon stacks.
- Selected app/category removal rows still show native Screen Time icons, but without the fake white bordered tile.
- Real Mac app icons render without the old white bordered shell; missing-icon initials fallbacks keep a plain tile with no outline.

Fresh Mobbin MCP references inspected:
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal selected app rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal app-selection setup](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)

Verification:
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`

Still required on real hardware:
- Pick real iPhone apps in Screen Time and confirm native app icons render cleanly in selected-token rows.
- Start Focus and confirm real shields use the expected app/site identity.
- Verify signed Mac app termination and browser blocking still work after the visual cleanup.

## 2026-06-22 Premium Paywall First-Viewport Copy

This is source/simulator design proof only. It does **not** prove StoreKit sandbox purchase, purchase restore, Apple subscription products loading on a signed device, Screen Time shields, Safari/Chrome blocking, signed Mac app termination, or live Mac/iPhone sync.

What changed:
- The unpaid paywall reduces repeated saved-site copy in the first viewport.
- Saved-site state now uses `Same saved sites on Mac and iPhone`, `$99/year. One list for the sites you saved.`, `Your 1 saved site, on Mac and iPhone.`, and `Same sites on Mac and iPhone. Apps stay on each device.`
- StoreKit copy boundaries remain: loaded product rows can say `Subscribe`; unavailable StoreKit fallback stays `Continue`.

Fresh Mobbin MCP references inspected:
- [Opal annual subscription](https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d)
- [Opal paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [WhatsApp linked-device setup](https://mobbin.com/screens/aa96680a-12b9-4449-9a64-d8f4a162fba0)

Verification:
- `swift Tools/StoreKit/VerifyPremiumPaywallFirstViewportCopyContract.swift`

Still required on real hardware:
- Run StoreKit sandbox purchase and restore.
- Confirm the signed app loads the correct App Store subscription products.
- Verify the paid account actually syncs the saved website list between Mac and iPhone.
- Verify physical iPhone Screen Time shields, Safari Content Blocker enforcement, signed Mac browser blocking, and Mac app termination.

## 2026-06-22 Borderless App Icon Cleanup

This is source/generated-asset proof only. It does **not** prove App Store icon rendering, physical iPhone SpringBoard rendering, macOS Dock rendering, signed blocking, StoreKit purchase, or live Mac/iPhone sync.

What changed:
- The generated ReFocus app icon no longer includes the heavy ivory outer window or inner rounded icon shell that made the icon feel bordered.
- Default, dark, tinted, and macOS icon assets were regenerated from `Tools/IconFactory/GenerateReFocusAppIcon.swift`.
- The saved-sites list mark remains, but it now sits directly on the icon field as the clean app identity.
- Simulator SpringBoard evidence: `scratch/qa/borderless-app-icon-20260622/iphone17-springboard.png`.
- Compiled macOS icon extraction: `scratch/qa/borderless-app-icon-20260622/macos-app-icon.png`.

Fresh Mobbin MCP references inspected:
- [Opal app-selection row](https://mobbin.com/screens/cf02d110-81af-407b-8b73-8e121e5e3cdd)
- [Opal blocker selection](https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf)
- [Opal clean app list](https://mobbin.com/screens/491d3329-d6ac-4b62-852e-cf7b5f292e0c)

Verification:
- `swift Tools/IconFactory/GenerateReFocusAppIcon.swift`
- `swift Tools/Release/VerifyBorderlessAppIconContract.swift`
- `swift Tools/Release/VerifyAppIconWebsiteListContract.swift`

Still required on real hardware:
- Install the signed iOS app and capture the physical iPhone SpringBoard icon.
- Install the signed Mac app and capture the macOS Dock icon.
- Confirm the App Store and TestFlight icon rendering uses the regenerated asset catalog.

## 2026-06-22 Connected Devices Plain Choice

This is source/build/simulator design proof only. It does **not** prove live Mac/iPhone sync resolution, physical iPhone Screen Time shields, Safari/Chrome blocking, signed Mac app termination, StoreKit purchase/restore, or real account subscription state.

What changed:
- Connected Devices now explains mismatched saved-site lists as `Choose one list`.
- The first viewport shows `This iPhone list` / `This Mac list`, saved-site identity, and one `Choose list` action.
- Technical setup/proof remains behind `How it works`.
- The stale `Use this list on both` guardrail was updated to protect the simpler choice model.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp linked-device row](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)
- [Opal selected app setup](https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e)
- [Opal block list](https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9)

Evidence:
- `scratch/qa/connected-devices-plain-choice-20260622/iphone17-connected-devices.png`
- `scratch/qa/connected-devices-plain-choice-20260622/mac-connected-devices-window.png`

Verification:
- `swift Tools/Sync/VerifyConnectedDeviceChooseOneListContract.swift`
- `swift "Tools/Sync/VerifyConnectedDeviceChooseOneListContract 2.swift"`
- `swift Tools/Sync/VerifyConnectedDeviceFriendlyPairingContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceLinkedSnapshotContract.swift`
- `swift Tools/Sync/VerifyConnectedDevicePairingHandoffContract.swift`
- `Tools/Release/build-xcode-from-temp-copy.sh --all`

Still required on real hardware:
- Sign into the same paid/test account on a physical iPhone and Mac.
- Confirm a real saved-site list conflict can be resolved and then appears the same on both devices.
- Start Focus and verify Safari/Chrome blocking, Screen Time shields, and signed Mac app termination.

## 2026-06-22 Clean Mac App Picker Icons

This is source/build design proof only. It does **not** prove signed Mac app termination, Safari/Chrome blocking, physical iPhone Screen Time shields, StoreKit purchase/restore, or live Mac/iPhone sync.

What changed:
- Real resolved Mac app icons in the picker no longer sit inside the old white bordered tile.
- Selected state stays in the trailing row status instead of sitting as a badge on top of the icon.
- Missing app icons still use an initials fallback tile so unresolved apps have a clear identity, but the fallback tile no longer draws an outline.

Fresh Mobbin MCP references inspected:
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal selected app rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [Opal app-selection setup](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)

Verification:
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`

Still required on real hardware:
- Open the signed Mac app picker with installed apps and confirm the real icons render cleanly.
- Select and remove Mac apps, then verify signed app termination still works during Focus.

## 2026-06-22 Activity Value First Viewport

This is source/contract design proof only. It does **not** prove physical iPhone Screen Time shields, Safari/Chrome blocking, signed Mac app blocking, StoreKit purchase/restore, or live Mac/iPhone runtime sync.

What changed:
- Empty Activity now opens with one proof value, `0 min` / `Protected time`.
- The empty first viewport no longer repeats the header summary chips or a second row of zero metrics before there is any real Activity history.
- The ready-blockers row remains conditional and only appears when saved apps or sites exist.
- The empty copy is shorter and less technical: `First session starts the record`, `Your blockers are ready.`, or `Choose one blocker once. Then start focus.`

Fresh Mobbin MCP references inspected:
- [Opal activity proof](https://mobbin.com/screens/5ef4899d-78d2-4cda-8371-0ec85a9e654c)
- [Opal focus score](https://mobbin.com/screens/0c0d8346-ea8c-4b11-8516-46452aa228d2)
- [Opal weekly activity chart](https://mobbin.com/screens/433b99eb-661a-443c-b02f-eff3216c08d4)

Verification:
- `swift Tools/Release/VerifyActivityQuietEmptyStateContract.swift`
- `swift Tools/Retention/VerifyActivitySyncReceiptFirstViewportContract.swift`
- `swift Tools/Retention/VerifyActivityReadyTargetIconsContract.swift`
- `swift Tools/Release/VerifyNonGameActivityContract.swift`
- `swift Tools/Release/VerifyPrimaryTabFirstViewportContract.swift`
- `swift test --jobs 1` passed 23 tests.
- `git diff --check` passed.
- Full verifier sweep passed 348/349; the only failure was `VerifyPhysicalDeviceReadiness.swift` because signing, Mac Network Filter readiness, physical iPhone availability, and Developer Mode are not ready.
- `Tools/Release/build-xcode-from-temp-copy.sh --all` passed iOS Simulator and macOS.
- Fresh simulator screenshot evidence: `scratch/qa/activity-value-first-viewport-20260622/iphone17-activity-ready-targets-after-build.png`.

Still required on real hardware:
- Capture physical iPhone and Mac Activity screenshots for empty, saved-blocker, and post-session states.
- Start a signed physical iPhone focus session and confirm Screen Time/Safari blocking creates Activity history.
- Start a signed Mac focus session and confirm website/app blocking creates Activity history.
- Confirm paid account history appears consistently on Mac and iPhone.

## 2026-06-22 Connected Devices Mismatch Simple Choice

This is source/contract proof only. It does **not** prove live Mac/iPhone sync resolution, physical iPhone Screen Time shields, Safari/Chrome blocking, signed Mac app termination, StoreKit purchase/restore, or real account subscription state.

What changed:
- Connected Devices mismatch mode now shows the two concrete saved-site list choices directly.
- The generic relationship rows no longer stack above the mismatch choice.
- Normal linked-device mode still shows saved sites, this device, and the other device as simple rows.
- VoiceOver uses a conditional label so mismatch reads as a choice and normal mode reads as a relationship.

Fresh Mobbin MCP references inspected:
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)
- [WhatsApp active linked device](https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a)
- [WhatsApp other devices](https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce)

Verification:
- `swift Tools/Sync/VerifyConnectedDeviceChooseOneListContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceLinkedSnapshotContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceFriendlyPairingContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceFirstViewportDeviceRowsContract.swift`
- All 14 `Tools/Sync/VerifyConnectedDevice*.swift` contracts passed.
- `swift test --jobs 1` passed 23 tests.
- `git diff --check` passed.
- `Tools/Release/build-xcode-from-temp-copy.sh --all` passed iOS Simulator and macOS.
- Fresh simulator screenshot evidence: `scratch/qa/connected-devices-mismatch-simple-choice-20260622/iphone17-connected-devices-borderless-icons.png` and `scratch/qa/connected-devices-mismatch-simple-choice-20260622/iphone17-connected-devices-empty-after-build.png`.

Still required on real hardware:
- Capture physical iPhone and Mac Connected Devices screenshots for normal and mismatch states.
- Verify a real saved-site mismatch can be reconciled on a paid account.
- Confirm the reconciled list appears on Mac and iPhone and blocks only after each local blocker is enabled.

## 2026-06-22 Selected Target Icon Border Cleanup

This is source/design proof only. It does **not** prove real selected iPhone app icon rendering from a signed Screen Time picker, physical Screen Time shields, Safari/Chrome blocking, signed Mac app termination, StoreKit purchase/restore, or live Mac/iPhone sync.

What changed:
- The ReFocus launcher icon asset remains borderless from the earlier generated-asset cleanup.
- Native selected app/category/web-domain token icons in `AppSelectionRemovalRail` now render without an extra clipped or bordered tile.
- Focus Mode target previews no longer draw a white stroked rounded square around Screen Time token icons.
- Quick block selected app/category previews no longer sit inside bordered mini-cards.

Fresh Mobbin MCP references inspected:
- [Opal app blocking list](https://mobbin.com/screens/bfae038b-9ea6-4d0e-8c2a-c68c2b5c3d71)
- [Opal selected app rows](https://mobbin.com/screens/62f0ad06-529a-445f-a927-a29d69baaa75)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification:
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- `swift Tools/Enforcement/VerifyBlockingSelectedAppIconPolishContract.swift`
- `swift Tools/Release/VerifyBorderlessAppIconContract.swift`
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`
- `swift test --jobs 1` passed 23 tests.
- `Tools/Release/build-xcode-from-temp-copy.sh --all` passed iOS Simulator and macOS.
- Full verifier sweep passed 348/349; the only failure was `Tools/Devices/VerifyPhysicalDeviceReadiness.swift` on Apple Development signing identity, Mac Network Filter runtime signing/entitlements, physical iPhone availability, and Developer Mode.

Still required on real hardware:
- Pick real iPhone apps in Screen Time and confirm the selected app icons render cleanly in removal rows and focus-mode previews.
- Start a signed focus session and confirm the same selected targets actually shield/block.

## 2026-06-22 Connected Device Borderless Saved-Site Icons

This is simulator/source proof only. It does **not** prove real paid Mac/iPhone sync reconciliation, physical iPhone Screen Time shields, Safari/Chrome blocking, signed Mac app termination, StoreKit purchase/restore, or real selected Screen Time app rendering.

What changed:
- `WebsiteFavicon` now has a `.bare` style for saved-site previews that should look like app/brand icons, not icons inside extra bordered tiles.
- Connected Devices saved-site summary, mismatch list choice, first-viewport Saved sites row, and detail row now use the borderless style.
- The rebuilt iPhone simulator screenshot shows Instagram/YouTube previews without the previous wrapper border.

Fresh Mobbin MCP references inspected:
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal selected app rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification:
- `swift Tools/Sync/VerifyConnectedDeviceSavedSiteIconsContract.swift`
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceFirstViewportDeviceRowsContract.swift`
- `swift Tools/Sync/VerifyConnectedDeviceChooseOneListContract.swift`
- `git diff --check` passed.
- `Tools/Release/build-xcode-from-temp-copy.sh --all` passed iOS Simulator and macOS.
- Simulator screenshot evidence: `scratch/qa/connected-devices-mismatch-simple-choice-20260622/iphone17-connected-devices-borderless-icons.png`.

Still required on real hardware:
- Use a signed physical iPhone and Mac account to prove the reconciled saved-site list syncs and blocks.
- Pick real Screen Time apps on iPhone and confirm their selected app icons render cleanly without wrappers.

## 2026-06-22 Activity Ready Target Object Icons

This is source/simulator proof only. It does **not** prove real selected iPhone Screen Time token rendering, physical Screen Time shields, Safari/Chrome blocking, signed Mac app termination, StoreKit purchase/restore, or live Mac/iPhone sync.

What changed:
- Empty Activity ready blockers now show real selected object identity before generic summary art.
- iOS uses native Screen Time app/category/web-domain token icons when the user has selected apps/categories/sites locally.
- Saved websites use borderless favicons through `WebsiteFaviconStack(... style: .bare)`.
- macOS uses `MacAppIconStack` for blocked app identity before saved-site favicons.
- The count mark remains only as the fallback when there is no app/site identity to show.

Fresh Mobbin MCP references inspected:
- [Opal focus proof](https://mobbin.com/screens/e2ee830f-6dab-4c65-a1cb-9a56b38fa2a0)
- [Opal activity summary](https://mobbin.com/screens/b8d0f092-b1b3-4a57-af2b-90edb8229111)
- [Opal weekly proof](https://mobbin.com/screens/f8d327d0-dba6-4a81-ac52-f9443ae1015b)
- [Opal activity proof](https://mobbin.com/screens/5ef4899d-78d2-4cda-8371-0ec85a9e654c)

Verification:
- Fresh simulator screenshot evidence: `scratch/qa/activity-ready-target-object-icons-20260622/iphone17-activity-ready-targets-object-icons.png`.
- `swift Tools/Retention/VerifyActivityReadyTargetIconsContract.swift`
- Focused Activity/icon contracts, `swift test --jobs 1`, `git diff --check`, `Tools/Release/build-xcode-from-temp-copy.sh --all`, and the 349-script verifier sweep passed with only `Tools/Devices/VerifyPhysicalDeviceReadiness.swift` failing.

Still required on real hardware:
- Select real iPhone apps/categories in the Screen Time picker and confirm their native icons render cleanly in Activity.
- Start a signed focus session and confirm those selected targets actually shield/block.
- Confirm the same saved website list appears on Mac and iPhone and blocks after each local blocker is enabled.

## 2026-06-22 Focus/Blocks Clean Object Icons

This is source/simulator proof only. It does **not** prove physical iPhone Screen Time shields/app-token rendering, Safari/Chrome blocking, signed Mac app termination, StoreKit purchase/restore, or live Mac/iPhone sync.

What changed:
- Focus saved-site state now shows borderless Instagram/YouTube-style site identity instead of a generic bordered blocker count badge.
- Blocks overview Websites row now shows the actual saved-site icons, while the header chip is text-only metadata.
- Generic fallback marks lost the hard outline treatment.
- Simulator-only saved-site copy now keeps `Start Focus` primary while keeping real blocking proof gated to physical devices.

Fresh Mobbin MCP references inspected:
- [Opal app blocking list](https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3)
- [Opal selected blocker rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification:
- Final simulator screenshots: `scratch/qa/clean-object-icons-final-20260622/iphone17-focus-saved-sites-final.png` and `scratch/qa/clean-object-icons-final-20260622/iphone17-blocks-saved-sites-final.png`.
- Focused icon/copy contracts passed.
- `swift test --jobs 1` passed 23 tests.
- `git diff --check` passed.
- `Tools/Release/build-xcode-from-temp-copy.sh --all` passed iOS Simulator and macOS.

Still required on real hardware:
- Select real iPhone apps in Screen Time and confirm their native icons render cleanly in Focus/Activity/editor rows.
- Start a signed iPhone focus session and confirm selected apps/sites actually shield/block.
- Confirm signed Mac website/app blocking and live saved-site sync against the same account.

## 2026-06-22 Object Icon No Extra Chrome

This is source/design proof only. It does **not** prove real selected iPhone Screen Time icon rendering, physical Screen Time shields, Safari/Chrome blocking, signed Mac termination, StoreKit purchase/restore, or live Mac/iPhone sync.

What changed:
- Compact saved-site favicons no longer render inside an extra bordered/elevated tile.
- Selected Screen Time token rows now keep app/category/site icons in a bare 38pt slot and use quiet row fill instead of a bordered nested card.
- The ReFocus AppIcon asset was inspected and was not the border source.

Fresh Mobbin MCP references inspected:
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal app lists](https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f)

Verification:
- `swift Tools/Release/VerifyObjectIconNoExtraChromeContract.swift`
- Screenshot evidence from iPhone 17 simulator: `scratch/qa/object-icon-no-extra-chrome-20260622/iphone17-blocks-target-icons.png`, `scratch/qa/object-icon-no-extra-chrome-20260622/iphone17-apps.png`, `scratch/qa/object-icon-no-extra-chrome-20260622/iphone17-activity-ready-targets.png`, and `scratch/qa/object-icon-no-extra-chrome-20260622/iphone17-focus-saved-sites.png`.
- Source/build verification passed: adjacent icon contracts, `swift test --jobs 1`, `git diff --check`, full verifier sweep 351/351 excluding physical readiness, iOS Simulator build, and macOS compile build.

Still required on real hardware:
- Select real iPhone apps in Screen Time and confirm their native icons render cleanly without extra ReFocus borders.
- Start a signed focus session and confirm those selected targets actually shield/block.

## 2026-06-22 Apps One Action Simplification

This is source/simulator design proof only. It does **not** prove real selected iPhone Screen Time icon rendering, physical app shielding, Safari/Chrome blocking, signed Mac termination, StoreKit purchase/restore, or live Mac/iPhone sync.

What changed:
- The iOS Apps page no longer shows the empty scope badge strip or a duplicate empty `Choose apps` row.
- The first viewport now has one primary action for app selection.
- Real selected app/category token identity still belongs in selected rows: icon tile, target title, compact remove icon.

Fresh Mobbin MCP references inspected:
- [Opal selecting apps flow](https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b)
- [Opal app selection intro](https://mobbin.com/screens/a1fc465a-9b0a-45fd-b485-085e395c63f1)
- [WhatsApp settings list](https://mobbin.com/screens/0d8f5285-5ed9-4da5-87b1-02bda0c8f5d7)

Verification:
- Fresh simulator screenshot evidence: `scratch/qa/apps-one-action-simplification-20260622/iphone17-apps-one-action.png`.
- `swift Tools/Enforcement/VerifyAppPermissionSetupFirstViewportContract.swift`
- `swift Tools/Enforcement/VerifyAppIconFirstSelectionSurfaceContract.swift`
- `swift Tools/Enforcement/VerifyAppSelectionDeselectAffordanceContract.swift`

Still required on real hardware:
- Select real iPhone apps in the Screen Time picker and confirm the selected token icons render cleanly in selected rows.
- Start a signed focus session and confirm those apps actually shield.
- Confirm saved websites still sync between Mac and iPhone and block through Safari/Network Filter once signed runtime prerequisites pass.

## 2026-06-22 Focus One-Screen Start

This is source/simulator design proof only. It does **not** prove physical iPhone Screen Time shields/app-token rendering, Safari/Chrome blocking, signed Mac termination, StoreKit purchase/restore, or live Mac/iPhone sync.

What changed:
- Inactive prepared Focus no longer shows the mode grid below the hero.
- Prepared Focus no longer repeats selected blockers as both a hero object and a summary row.
- Selected blockers now appear once as an editable icon-led row before `Start Focus`.
- The visible Timer segment now says `Now`; storage and deep-link routes still use `FocusViewMode.timer.rawValue`.

Fresh Mobbin MCP references inspected:
- [Opal selecting apps flow](https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b)
- [Opal start-focus screen](https://mobbin.com/screens/491d3329-d6ac-4b62-852e-cf7b5f292e0c)
- [WhatsApp calm list](https://mobbin.com/screens/e683f96d-e3e9-4165-8668-28a35d947d3c)

Verification:
- Fresh simulator screenshot evidence: `scratch/qa/focus-one-screen-start-20260622/iphone17-focus-one-screen.png`.
- `swift Tools/Release/VerifyFocusOneScreenStartContract.swift`
- `swift Tools/Release/VerifyPrimaryTabFirstViewportContract.swift`
- `swift Tools/Onboarding/VerifyFirstLaunchAddBlockersPrimaryContract.swift`

Still required on real hardware:
- Select real iPhone apps in Screen Time and confirm their native selected icons render in the one-row Focus summary.
- Start a signed focus session and confirm those apps/sites actually shield/block.
- Confirm the same saved website list appears on Mac and iPhone and blocks through the signed local blocker on each device.

## 2026-06-23 Selected App Icon Header Cleanup

Source/design pass only. It does **not** prove real selected iPhone app icons, signed Screen Time shields, app/site blocking, StoreKit purchase/restore, or live Mac/iPhone sync.

Changed:
- Selected app headers no longer draw a generic ReFocus count badge above native selected app rows.
- Quick blocker selected state now uses the first native Screen Time token icon instead of a generic selected-app count mark.

Mobbin references inspected:
- [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58)
- [Opal selected app detail row](https://mobbin.com/screens/57df3f70-da5e-419e-8db6-f986762c73b2)

Guardrail:
- `swift Tools/Release/VerifySelectedAppIconHeaderCleanupContract.swift`

Still required:
- signed physical-device Screen Time QA with real selected iPhone app icons.

## 2026-06-23 Native Screen Time App Icon Treatment

Source/design pass only. It does **not** prove real selected iPhone app icons, signed Screen Time shields, app/site blocking, StoreKit purchase/restore, or live Mac/iPhone sync.

Changed:
- Added `ReFocusScreenTimeTargetIcon` so selected app/category/web-domain targets render as one native Screen Time token icon instead of a generic ReFocus app-count badge.
- The helper is borderless by design: no rounded tile, no stroke, no white badge shell around the native app icon.
- Blocks Apps lane/setup, Premium App choices, schedule editing, Focus mode editing, and schedule rows now use the helper when selected Screen Time targets exist.
- Additional selected targets use a small `+N` badge so the first real app identity stays visible.

Mobbin reference inspected:
- [Opal selected app block list](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9)

Guardrails:
- `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`
- `swift Tools/Release/VerifyBareAppIconTreatmentContract.swift`
- `swift Tools/Enforcement/VerifyBlockingObjectIconPriorityContract.swift`
- `swift Tools/StoreKit/VerifyPremiumRealSavedTargetIconsContract.swift`

Still required:
- signed physical-device Screen Time QA with real selected iPhone app icons and actual shielding proof.

## 2026-06-23 Object Icon Border Follow-Up

Source/design pass only. It does **not** prove real selected iPhone app icons, signed Screen Time shields, app/site blocking, StoreKit purchase/restore, or live Mac/iPhone sync.

Changed:
- Standard saved-site favicons and brand fallbacks no longer draw the old white/stroked rounded tile around the icon.
- Selected Screen Time rows no longer sit inside a filled mini-card; they use a simple list separator so the native app icon stays clean.
- Per-row removal now uses a bare `xmark` instead of a circular minus badge.
- Follow-up: newly added saved-site rows no longer draw an accent ring around the favicon or an accent border/fill around the entire row.
- Follow-up: the new-site state is now a tiny adjacent accent dot, and Focus target overflow no longer draws an outlined chip.

Mobbin references inspected:
- [Opal selected app rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [WhatsApp clean chat list rows](https://mobbin.com/screens/3e976e44-0b41-4482-b9fd-f050f7b2c7b4)
- Prior no-extra-chrome references remain: [Opal selected app block list](https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58) and [Opal app lists](https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f)
- Follow-up Opal references: [Opal App Lists selected](https://mobbin.com/screens/cf02d110-81af-407b-8b73-8e121e5e3cdd) and [Opal Blocks](https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc)

Guardrail:
- `swift Tools/Release/VerifyObjectIconNoExtraChromeContract.swift`

Simulator evidence:
- `scratch/qa/object-icon-border-follow-up-20260623/iphone17-blocks-object-icons.png`
- `scratch/qa/object-icon-border-follow-up-20260623/iphone17-websites-clean-icons.png`

Source/build verification:
- Focused icon contracts, `swift test --jobs 1` (23/23), `git diff --check`, iOS/macOS temp-copy builds, and full non-physical verifier sweep `SUMMARY total=357 fail=0`.

Still required:
- signed physical-device Screen Time QA with real selected iPhone app icons and actual shielding proof.

## 2026-06-23 Physical Readiness Check After Icon Border Follow-Up

Command run:
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift`

Result:
- Not ready for physical blocking proof.

Passed:
- Xcode 26.5 iOS platform and simulator SDK support.
- ReFocus project has team `28B2GM7V22` configured.
- Source/build contract refresh was skipped because runtime prerequisites already block proof.

Failed:
- Apple Developer account is still a free Personal Team. Network Filter signing needs a paid Apple Developer account with the Network Extension capability enabled.
- No valid Apple Development signing identity was found.
- macOS Network Filter runtime is not ready because the Mac app/filter are ad-hoc or missing developer TeamIdentifier and content-filter/App Group entitlements.
- Physical iPhone is visible but unavailable: Jason's iPhone, iPhone 15 Pro Max, iOS 26.5, paired, tunnel unavailable.
- Developer Mode is disabled on the physical iPhone.

Boundary:
- This source/simulator pass proves the icon treatment builds and renders in simulator. It does **not** prove real Screen Time selected app icon rendering, physical app shields, Safari blocking, signed Mac Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.

## 2026-06-23 Premium No Sync Jargon Proof Line

Source/simulator/build pass only. It does **not** prove StoreKit sandbox purchase, signed physical Screen Time shields, Safari Content Blocker enforcement, signed Mac Network Filter blocking, Chrome/Safari blocking, or live Mac/iPhone sync.

Changed:
- Premium annual proof line now says `Same sites on Mac and iPhone. Apps stay on each device.`
- Focus block selector helper now says `Same sites on Mac and iPhone. Apps stay on this device.`
- Simulator screenshot: `/Users/jasonlam/Documents/Re:Focus/scratch/qa/premium-no-sync-jargon-20260623/iphone17-paywall-unpaid.png`

Mobbin references inspected:
- [Opal annual paywall](https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518)
- [Opal paywall variant](https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Verification passed:
- `swift test --jobs 1` (23/23)
- Full non-physical verifier sweep `SUMMARY total=353 fail=0`
- `git diff --check`
- `Tools/Release/build-xcode-from-temp-copy.sh --all` for iOS simulator and macOS

Still required:
- StoreKit sandbox purchase/restore.
- Signed physical iPhone Screen Time shields.
- Safari Content Blocker and Chrome/Safari blocking proof.
- Signed Mac Network Filter proof.
- Live Mac/iPhone sync proof.

## 2026-06-23 Physical Readiness Check After Premium Copy Pass

Command: `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift`

Result: **failed as expected; physical blocking proof still blocked.**

Passed:
- Xcode iOS platform support.
- Xcode development team setting exists: `28B2GM7V22`.
- Source/build contract refresh skipped because signing/device prerequisites already block physical proof.

Failed:
- Apple Developer account: only `Jason Lam (Personal Team)` free team is available; Network Filter signing needs a paid Apple Developer account with Network Extension capability.
- Apple Development signing identity: `0 valid identities found`.
- macOS Network Filter runtime: current Mac app/filter are ad-hoc or missing developer TeamIdentifier/content-filter/App Group entitlements, so Chrome/Safari website blocking cannot be proven.
- Physical iPhone: Jason's iPhone is visible but unavailable; CoreDevice tunnel unavailable, Developer Mode disabled, and DDI services unavailable.
- Physical iOS Developer Mode: disabled on Jason's iPhone.

Next physical proof gate:
1. Sign into a paid Apple Developer account with Network Extension capability.
2. Create/download an Apple Development certificate and let Automatic Signing create profiles for ReFocus and extensions.
3. Enable Developer Mode on the iPhone, unlock/trust/reconnect it, and confirm CoreDevice tunnel availability.
4. Rerun `swift Tools/Diagnostics/InspectMacNetworkFilterRuntime.swift --require-ready`.
5. Then run real app/category shields, Safari Content Blocker, Mac Network Filter, StoreKit sandbox purchase/restore, and Mac/iPhone sync tests.

## 2026-06-23 Borderless ReFocus Marks Follow-Up

Source/simulator proof only. This pass does **not** prove real selected Screen Time app icons, physical app shields, Safari blocking, Chrome blocking, signed Mac Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.

Changed:
- Shared ReFocus mark shells no longer draw visible border/stroke chrome.
- First-scan website-list mark uses the clean native `globe` symbol instead of the outlined custom mini-list glyph.
- Selected target rows keep native Screen Time token icons and saved-site favicons bare.
- iOS simulator website copy now says `Saved here`, `Open ReFocus on iPhone or Mac to block.`, and `Use iPhone`.

Mobbin references inspected:
- [Opal selected app list](https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9)
- [Opal selected app rows](https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7)
- [WhatsApp linked devices](https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2)

Simulator evidence:
- `scratch/qa/borderless-refocus-marks-20260623/iphone17-blocks-borderless-icons.png`
- `scratch/qa/websites-test-on-iphone-copy-20260623/iphone17-websites-test-on-iphone.png`

Guardrail:
- `swift Tools/Release/VerifyBorderlessReFocusMarksContract.swift`

Still required:
- Sign with paid Apple Developer account and valid Apple Development identity.
- Enable and trust the physical iPhone with Developer Mode.
- Re-test real selected Screen Time app icon rendering and actual shields.
- Re-test Safari/Chrome blocking, signed Mac Network Filter, StoreKit sandbox purchase/restore, and live Mac/iPhone sync.

## 2026-06-23 Blocks Overview Quiet Rows

Status: **source/simulator visual proof only; physical blocking proof still blocked**

What changed:
- The iOS Blocks overview now uses one quiet grouped row list instead of separate bordered Websites and iPhone Apps cards.
- The row renderer keeps saved-site favicons and native selected Screen Time target icons, but no longer draws per-row border chrome.
- Status pills are softer and unoutlined, matching the Opal/WhatsApp direction already used for selected app rows and linked-device rows.

Evidence collected:
- Mobbin references inspected through MCP: Opal selected app list (`https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9`) and WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`).
- Simulator screenshot: `scratch/qa/blocks-overview-quiet-rows-20260623/iphone17-blocks-quiet-rows.png`.
- Source guard: `swift Tools/Release/VerifyBlocksOverviewQuietRowsContract.swift`.

This does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed Mac Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.

## 2026-06-23 Settings and Website Icon Simplicity

Status: **source/simulator/build proof only; physical blocking proof still blocked**

What changed:
- iOS Settings first viewport now uses one grouped essentials list instead of multiple stacked cards.
- The Settings action label was simulator-checked after an initial ellipsis issue and now renders `Upgrade` correctly.
- iOS and macOS Website starter rows use one plain category mark per row instead of repeating starter favicon stacks.

Evidence collected:
- Mobbin references inspected through MCP: WhatsApp settings grouped rows (`https://mobbin.com/screens/99bada40-ea95-47ce-b326-3066790e09ab`), Opal blocker/settings reference (`https://mobbin.com/screens/6901a9f3-92a4-45bf-9388-baa9d403e373`), and Opal selected app block list (`https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58`).
- Simulator screenshots: `scratch/qa/settings-websites-simplification-20260623/iphone17-settings-fixed.png` and `scratch/qa/settings-websites-simplification-20260623/iphone17-websites.png`.
- Source guards: `swift Tools/Release/VerifyPrimaryTabFirstViewportContract.swift`, `swift Tools/Release/VerifySavedSitesIconCleanupContract.swift`, `swift Tools/Release/VerifySettingsNextStepFirstViewportContract.swift`, and `swift Tools/Release/VerifyProtectionOverviewFirstViewportContract.swift`.
- Verification passed: focused Settings/Websites contracts, `swift test --jobs 1` (23/23), full non-physical verifier sweep `SUMMARY total=356 fail=0`, `git diff --check`, `Tools/Release/build-xcode-from-temp-copy.sh --ios`, and `Tools/Release/build-xcode-from-temp-copy.sh --macos`.

This does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, Chrome blocking, signed Mac Network Filter blocking, StoreKit sandbox purchase/restore, or live Mac/iPhone sync.

## 2026-06-23 Transparent Mac Launcher Icon Follow-Up

Status: **source/asset proof only; signed macOS Dock proof still blocked**

What changed:
- Extended the earlier Borderless App Icon Cleanup so the high-resolution macOS launcher slot uses a transparent Mac-specific asset instead of the opaque iOS square icon.
- `ReFocus/Assets.xcassets/AppIcon.appiconset/Contents.json` now points the macOS 512@2x slot at `refocus-app-icon-mac-1024.png`.
- `Tools/IconFactory/GenerateReFocusAppIcon.swift` now generates the Mac icons with `drawFloatingMacDockIcon`, `renderTransparent`, and `resizeTransparent`.

Evidence collected:
- Fresh Mobbin MCP reference inspected: [Opal activity picker](https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf), with previous Borderless App Icon Cleanup references [Opal app-selection row](https://mobbin.com/screens/cf02d110-81af-407b-8b73-8e121e5e3cdd) and [Opal blocker selection](https://mobbin.com/screens/05b558e5-3834-410f-94a5-460a979750cf).
- `file`/`sips` confirm `refocus-app-icon-mac-1024.png` and `refocus-app-icon-mac-512.png` are RGBA and have alpha.
- `file`/`sips` confirm `refocus-app-icon-focus-window.png` remains opaque for iOS.
- Xcode packaging proof: `Tools/Release/build-xcode-from-temp-copy.sh --all` passed, then the built `AppIcon.icns` was extracted to `scratch/qa/app-icon-no-border-followup-20260623/built-mac-icon.iconset/`; the built Mac icon representations preserve alpha.
- Source guard: `swift Tools/Release/VerifyBorderlessAppIconContract.swift`.

Still required:
- Build and inspect the signed macOS app in the real Dock/App Switcher after paid Apple Developer signing is available.
- Re-test physical iPhone Screen Time selected app icons and actual shields.
- Re-test Safari/Chrome blocking, signed Mac Network Filter, StoreKit sandbox purchase/restore, and live Mac/iPhone sync.

## 2026-06-23 Website Slim Editor Header

Status: **source/simulator visual proof only; physical blocking proof still blocked**

What changed:
- iOS and macOS Websites no longer open with a framed hero-style command card.
- The first viewport now starts with an unframed title/count/subtitle header and moves directly into the add-site field.
- The `Distracting sites` title has a one-line guard so it cannot wrap into the broken two-line header shown in earlier screenshots.

Evidence collected:
- Mobbin references inspected through MCP: Opal compact block editor (`https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8`), Opal block rows (`https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc`), and WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`).
- Simulator screenshot: `scratch/qa/websites-slim-editor-20260623/iphone17-websites-slim-editor.png`.
- Source guard: `swift Tools/Sync/VerifyWebsiteCommandHeaderCardContract.swift`.
- Verification passed: focused Website header/premium/icon contracts, `swift test --jobs 1` (23/23), `git diff --check`, iOS/macOS temp-copy builds, and full non-physical verifier sweep `SUMMARY total=357 fail=0`.

This does **not** prove physical Safari Content Blocker enforcement, Chrome blocking, signed Mac Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.

## 2026-06-23 Website Empty Premium Single Object Prompt

Status: **source/simulator visual proof only; StoreKit and physical blocking proof still blocked**

What changed:
- The empty Websites upgrade row no longer shows repeated fake starter favicons.
- The row now uses one `ReFocusSharedListObject` beside `Same saved sites`, so icons feel branded and intentional instead of generic or decorative.

Evidence collected:
- Mobbin references inspected through MCP: Opal App Lists (`https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f`, `https://mobbin.com/screens/cf02d110-81af-407b-8b73-8e121e5e3cdd`) and Opal compact block editor (`https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8`).
- Source guard: `swift Tools/StoreKit/VerifyWebsitePremiumSyncUpgradeContract.swift`.
- Verification passed with the Website Slim Editor Header sweep above.

Still required:
- StoreKit sandbox purchase and restore for the same-sites paid path.
- Signed physical iPhone Screen Time shielding, Safari blocking, Chrome/Mac blocking, and live Mac/iPhone sync proof.

## 2026-06-23 Selected App Icon Row Follow-Up

Status: **source/simulator visual proof only; physical selected-app icon and blocking proof still blocked**

What changed:
- Selected Screen Time token rows now lead with the native app/category icon and use a simple xmark row action.
- The native token icon remains bare: no extra white tile, outline, clipping shell, separate check badge, or repeated stack.
- The iOS Apps setup card no longer draws a visible outline around the first action surface.

Evidence collected:
- Mobbin MCP references inspected: Opal selected app list (`https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9`) and Opal Choose Activities (`https://mobbin.com/screens/4f1c105c-c4c0-4af6-a114-2f724961aa89`).
- Simulator screenshots: `scratch/qa/selected-app-icon-row-followup-20260623/iphone17-apps-outline-free.png` and `scratch/qa/selected-app-icon-row-followup-20260623/iphone17-blocks-saved-sites-outline-free.png`.
- Verification passed: focused app-icon/app-permission contracts, iOS/macOS temp-copy builds, `swift test --jobs 1` (23/23), and `git diff --check`.

Still required:
- Physical iPhone QA with real selected Screen Time app tokens, because simulator routes cannot create those opaque FamilyControls tokens.
- Signed physical app shielding and actual app/site blocking proof.

## 2026-06-23 Editor Blocking Hierarchy Simplification

Status: **source/simulator visual proof only; physical blocking proof still blocked**

What changed:
- Routine setup now removes the preview card, shows Apps and Websites before Strict Mode, and hides icon picking inside optional Style after the target rows.
- Schedule setup now removes the summary/rule card, decorative duration card, and full-page theme color wash, then moves color choice into optional Style after Apps and Websites.
- Selected app/category/site lists now use the plain `Selected` header with native object icons and xmark removal controls.

Evidence collected:
- Mobbin MCP references inspected: Opal app blocking list (`https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58`), Opal block rows (`https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7`), and WhatsApp settings rows (`https://mobbin.com/screens/0d8f5285-5ed9-4da5-87b1-02bda0c8f5d7`).
- Source guard strengthened: `swift Tools/Enforcement/VerifyAppSelectionDeselectAffordanceContract.swift`.
- Simulator screenshots: `scratch/qa/app-icon-cleanup-20260623/iphone17-routine-editor-clean-icons.png` and `scratch/qa/app-icon-cleanup-20260623/iphone17-schedule-editor-clean-icons.png`.
- Verification passed: focused app-selection/icon contracts, `swift test --jobs 1` (23/23), and `Tools/Release/build-xcode-from-temp-copy.sh --all`.

Still required:
- Physical iPhone QA with real selected Screen Time app tokens.
- Signed iPhone app shielding, Safari blocking, Chrome/Mac blocking, StoreKit sandbox purchase/restore, signed Mac Network Filter proof, and live Mac/iPhone sync proof.

## 2026-06-23 App Icon Summary De-Cluttering Follow-Up

Status: **source/simulator visual proof only; physical selected-app icon and blocking proof still blocked**

What changed:
- Summary surfaces now show one selected Screen Time target icon with a count badge instead of repeated app-icon piles.
- Active Focus and Activity summaries use spaced single object icons with overflow counts, avoiding fake borders and overlapping app artwork.
- Selected-token removal rows stay icon-led and bare, with state/action outside the app artwork.

Evidence collected:
- Mobbin MCP references inspected: Opal selected app list (`https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9`), Opal block rows (`https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7`), and WhatsApp settings rows (`https://mobbin.com/screens/0d8f5285-5ed9-4da5-87b1-02bda0c8f5d7`).
- Simulator screenshots: `scratch/qa/app-icon-cleanup-20260623/iphone17-apps-clean-icons.png`, `scratch/qa/app-icon-cleanup-20260623/iphone17-focus-clean-icons.png`, `scratch/qa/app-icon-cleanup-20260623/iphone17-routine-editor-clean-icons.png`, and `scratch/qa/app-icon-cleanup-20260623/iphone17-schedule-editor-clean-icons.png`.
- Verification passed: focused app-icon contracts, `swift test --jobs 1` (23/23), and `Tools/Release/build-xcode-from-temp-copy.sh --all`.

Still required:
- Physical iPhone QA with real selected Screen Time app tokens, since simulator routes cannot manufacture opaque FamilyControls selections.
- Signed iPhone app shielding and live Mac/iPhone sync proof.

## 2026-06-23 Small Icon Shell Cleanup

Status: **source/macOS renderer visual proof only; signed app and physical selected-app icon proof still blocked**

What changed:
- Small ReFocus brand/link marks now stay bare at row/header sizes instead of drawing a rounded shell that reads like a bordered app icon.
- The macOS sidebar selected state no longer draws a hard outline around the selected row.
- Real Mac app icons remain unwrapped in the Mac Apps list.

Evidence collected:
- Mobbin MCP references inspected: WhatsApp settings rows (`https://mobbin.com/screens/0d8f5285-5ed9-4da5-87b1-02bda0c8f5d7`) and Opal selected app list (`https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9`).
- macOS renderer screenshot: `scratch/qa/small-icon-shell-cleanup-20260623/mac-apps-sidebar-clean.png`.
- Verification passed: `swift Tools/Release/VerifyBorderlessReFocusMarksContract.swift`, `swift Tools/Enforcement/VerifyAppSelectionDeselectAffordanceContract.swift`, focused app-icon contracts, and `Tools/Release/build-xcode-from-temp-copy.sh --macos`.

Still required:
- Signed macOS app QA in the real app shell/Dock.
- Physical iPhone QA with real Screen Time selected app tokens and actual app/site blocking.

## 2026-06-23 Mac App Icon Rows Clean

Status: **source/simulator visual proof only; signed Dock and physical selected-app icon proof still blocked**

What changed:
- Mac app rows and Mac app picker rows now keep real app artwork bare, with no extra tile, border, clipping shell, or selected badge over the icon.
- Visible row subtitles now say `Selected on this Mac`, `Added to Focus`, or `Choose for Focus` instead of showing bundle IDs.
- Bundle IDs still work for search and enforcement behind the scenes.
- The ReFocus AppIcon generator is now guarded against drawing selected-icon border frames or restoring the old stock bordered icon asset.
- Paywall copy now says `Mac and iPhone` instead of `Mac + iPhone`.

Evidence collected:
- Mobbin MCP references inspected: Opal app blocking icon row (`https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf`), Opal selected apps (`https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9`), and WhatsApp linked devices list (`https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce`).
- macOS renderer screenshot: `scratch/qa/mac-app-icon-rows-clean-20260623/mac-apps-clean-row-after.png`.
- Guardrail added: `swift Tools/Release/VerifyMacAppIconRowsCleanContract.swift`.

Still required:
- Signed macOS Dock inspection with the built icon installed.
- Physical iPhone QA with real Screen Time selected app tokens.
- Actual app/site blocking, StoreKit sandbox purchase/restore, signed Mac Network Filter proof, and live Mac/iPhone sync proof.

## 2026-06-23 Selected Token Remove Simplicity

Status: **source/build proof only; physical selected-token rendering and real blocking proof still blocked**

What changed:
- iOS selected app/category/site rows now show a visible `Remove` action after the real Screen Time token label.
- App-selection clear and remove actions use `minus.circle` instead of icon-only xmarks.
- Group headers no longer repeat a remove symbol that is not itself a control.

Evidence collected:
- Mobbin MCP references inspected: Opal app blocking row (`https://mobbin.com/screens/49d52e6e-61fa-421e-809a-419e8c973bbf`), Opal selected apps (`https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9`), and WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`).
- Guardrail added: `swift Tools/Release/VerifySelectedTokenRemoveSimplicityContract.swift`.

Still required:
- Signed physical iPhone QA to inspect real Screen Time selected app/category/domain tokens.
- Actual Screen Time app blocking, Safari website blocking, Mac app blocking, signed Network Filter blocking, StoreKit sandbox purchase/restore, and live Mac/iPhone sync proof.

## 2026-06-23 Blocks Overview Plain Model Copy

Status: **source/iPhone simulator visual proof only; physical blocking and live sync proof still blocked**

What changed:
- The iOS Blocks overview header now says `Sites can sync. Apps stay here.` instead of vague readiness copy.
- The first viewport now shows the product boundary without a setup tutorial: website rows can be shared after account setup, while app picks stay on the device.
- The visible populated-state screenshot still shows the honest next action, `Sign in to share these sites.`

Evidence collected:
- Mobbin MCP references inspected: WhatsApp linked devices (`https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a`), WhatsApp linked-device rows (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`), and Opal app blocking (`https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58`).
- iPhone 17 simulator screenshot: `scratch/qa/blocks-overview-plain-model-copy-20260623/iphone17-blocks-plain-model-copy.png`.
- Verification passed: `swift Tools/Release/VerifyBlockTogetherPaidPathPlainLanguageContract.swift`, `swift Tools/Release/VerifyProtectionSettingsPreparedCopyContract.swift`, `swift Tools/Release/VerifyProtectionOverviewFirstViewportContract.swift`, `swift Tools/Release/VerifyProtectionOverviewHonestReadinessContract.swift`, `swift Tools/Sync/VerifyWebsiteDevicePairingContract.swift`, and `Tools/Release/build-xcode-from-temp-copy.sh --ios`.

Still required:
- Signed physical iPhone QA for real Screen Time app token rendering and app shields.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and Network Filter proof.
- StoreKit sandbox purchase/restore.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

## 2026-06-23 Plain Blocks and Website Copy

Status: **source/iPhone simulator visual proof only; physical blocking, purchase, and live sync proof still blocked**

What changed:
- Blocks first viewport no longer explains sync/local implementation. It says `Choose websites and apps.`
- Website row now says `Add sites to block.`
- iPhone app row now says `Pick apps for this iPhone.`
- Website empty upsell uses a clean Mac/iPhone mark instead of the busy shared-list illustration.
- Starter packs use distinct category symbols plus `+4`, avoiding repeated YouTube/app logos in starter-list rows.

Evidence collected:
- Mobbin MCP references inspected: Opal selected/blocking rows (`https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58`, `https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3`, `https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f`) and WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`).
- iPhone 17 simulator screenshots: `scratch/qa/plain-blocks-website-copy-20260623/iphone17-blocks-plain-copy.png` and `scratch/qa/plain-blocks-website-copy-20260623/iphone17-websites-plain-copy.png`.
- Guardrail: `swift Tools/Release/VerifyPlainBlocksWebsiteCopyContract.swift`.

Physical runtime remains blocked:
- Only a free/personal Apple team is configured.
- No valid Apple Development signing identity exists.
- The macOS app/filter are ad-hoc or missing required content-filter/App Group entitlements.
- The visible iPhone has Developer Mode disabled/unavailable.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

## 2026-06-23 Icon Overflow Metadata Cleanup

Status: **source/iPhone simulator visual proof only; physical selected-app icon and real blocking proof still blocked**

What changed:
- App/site overflow counts now render as plain muted `+N` text instead of icon-shaped tiles across shared favicon/app stacks, routine previews, active Focus summaries, setup previews, and the quick block token rail.
- This keeps the real blocked object icon clean and stops repeated count badges from looking like more app icons.

Evidence collected:
- Mobbin MCP references inspected: Opal app blocking list (`https://mobbin.com/screens/951bdbb6-2d94-4345-95f7-2830a95be5c9`), Opal app blocking rows (`https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58`), and WhatsApp linked devices (`https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a`).
- iPhone 17 simulator screenshot: `scratch/qa/icon-cleanup-20260623/iphone17-blocks-icon-cleanup.png`.
- Guardrail: `swift Tools/Release/VerifyCleanIconOverflowTreatmentContract.swift`.
- iOS simulator build passed: `REFOCUS_IOS_DESTINATION='platform=iOS Simulator,name=iPhone 17,OS=26.5' Tools/Release/build-xcode-from-temp-copy.sh --ios`.

Still required:
- Signed physical iPhone QA with real Screen Time selected app tokens.
- Actual Screen Time app blocking and Safari Content Blocker enforcement.
- Signed macOS app blocking and Network Filter proof.
- StoreKit sandbox purchase/restore.
- Live Mac/iPhone sync proof.

## 2026-06-23 Object Icon Border Follow-Up - Bare Actions

Status: **source/iPhone simulator visual proof only; physical selected-app icon and real blocking proof still blocked**

What changed:
- Saved website rows no longer draw a permanent card outline around the favicon row.
- macOS saved app/site rows no longer add hover strokes around clean object-icon rows.
- iOS selected app/category/site rows now end with one bare `xmark` action instead of a circled remove badge plus repeated `Remove` text.
- The app icon asset set was regenerated and the compiled iOS 120px app icon was saved for proof.

Evidence collected:
- Mobbin MCP references inspected: Opal app blocking list (`https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58`), Opal block-list rows (`https://mobbin.com/screens/d441a106-f7d0-4c7c-90a8-6254fdf0ab6f`), Opal selected app row (`https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7`), and WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`).
- iPhone 17 simulator screenshots: `scratch/qa/object-icon-border-followup-20260623/iphone17-websites-clean-object-icons.png` and `scratch/qa/object-icon-border-followup-20260623/iphone17-blocks-clean-object-icons.png`.
- Compiled app icon proof: `scratch/qa/object-icon-border-followup-20260623/compiled-ios-appicon-120.png`.
- Verification passed: `swift Tools/Release/VerifyObjectIconNoExtraChromeContract.swift`, `swift Tools/Release/VerifySelectedTokenRemoveSimplicityContract.swift`, `swift Tools/Enforcement/VerifyBlockingSelectedAppIconPolishContract.swift`, `swift Tools/Release/VerifyCleanIconOverflowTreatmentContract.swift`, `swift Tools/Release/VerifyBlocksOverviewQuietRowsContract.swift`, `swift Tools/Release/VerifyAppIconWebsiteListContract.swift`, and iOS simulator build.

Still required:
- Signed physical iPhone QA with real Screen Time selected app tokens and app shields.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and Network Filter proof.
- StoreKit sandbox purchase/restore.
- Live Mac/iPhone sync proof.

## 2026-06-23 Premium Paywall Outcome Copy

Status: **source/iPhone simulator visual proof only; StoreKit and live sync proof still blocked**

What changed:
- The paywall first viewport now explains the paid value in one scan: same saved sites on Mac and iPhone, one annual plan, one CTA, one short setup hint.
- Stale copy contracts that required `$99/year. Add sites once.`, `$99/year for your saved sites.`, `One website list.`, or `Same list, billed monthly.` were updated to guard the simpler wording.
- The current screenshot does not use repeated app icons or extra icon borders on the paid decision.

Evidence collected:
- Mobbin MCP references inspected: Opal annual/paywall screens (`https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518`, `https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a`, `https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9`) and WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`).
- iPhone 17 simulator screenshot: `scratch/qa/paywall-outcome-copy-20260623/iphone17-paywall-outcome-copy.png`.
- Verification passed: premium/paywall verifier set and iOS simulator build.

Still required:
- StoreKit sandbox purchase and restore on a signed app build.
- Signed physical iPhone QA with real Screen Time selected app tokens and app shields.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

## 2026-06-23 Connected Devices Retry-State Clarity

Status: **source/iPhone simulator visual proof only; live sync and real blocking proof still blocked**

What changed:
- Connected Devices retry state now says `Try again so Mac gets these sites.` instead of mixing retry with `Open it once`.
- Saved-sites first-viewport row now says `Retry` in the same failure state and `Saving` while sync is pending.
- The connected-devices hero no longer repeats the saved-site favicon. App/site icons appear once in the row that names the app/site object.
- The first viewport hierarchy now reads `Mac and iPhone` route title, then `One list` / `Same saved sites` in the card.

Evidence collected:
- Mobbin MCP references inspected: WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`), Telegram device rows (`https://mobbin.com/screens/26a2393a-80c7-4507-a497-d5908a9f5c81`), and Opal settings rows (`https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d`).
- Before screenshot: `scratch/qa/sync-device-clarity-20260623/iphone17-connected-devices.png`.
- Final iPhone 17 simulator screenshot: `scratch/qa/sync-device-clarity-20260623/iphone17-connected-devices-final.png`.
- Verification passed: connected-device verifier set and iOS simulator build.

Still required:
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.
- Signed physical iPhone Screen Time app-token rendering and real app shields.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and Network Filter proof.
- StoreKit sandbox purchase/restore.

## 2026-06-23 Activity Empty State Simplification

Status: **source/iPhone simulator visual proof only; real blocking and live sync proof still blocked**

What changed:
- Activity no longer shows a fake seven-day rhythm strip before any session exists.
- The saved blocker object appears before the `Start Focus` button.
- The empty ready-state copy now explains the outcome: `After it ends, your time appears here.`

Evidence collected:
- Mobbin MCP references inspected: Opal activity/progress screens (`https://mobbin.com/screens/e2ee830f-6dab-4c65-a1cb-9a56b38fa2a0`, `https://mobbin.com/screens/e3f903c1-4d08-45bc-95dd-984e45de245f`, `https://mobbin.com/screens/ed2950f0-1e1d-414f-bfe8-0886d9bfe74a`).
- Before screenshot: `scratch/qa/top-loop-current-20260623/iphone17-activity-ready-targets.png`.
- Final iPhone 17 simulator screenshot: `scratch/qa/activity-empty-simplification-20260623/iphone17-activity-empty-simplified.png`.
- Verification passed: Activity focused verifier set and iOS simulator build.

Still required:
- Signed physical iPhone Screen Time app-token rendering and real app shields.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and Network Filter proof.
- StoreKit sandbox purchase/restore.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

## 2026-06-23 Selected App Row Chrome Tightening

Status: **source proof only; real Screen Time token artwork still blocked by signed physical-device QA**

What changed:
- Selected app/category/site rows now render native Screen Time token artwork as a clean object icon, then the target name, then one trailing x remove action.
- The header action is `Clear` instead of a long icon pill, so selected app icons are not repeated or wrapped in extra control chrome.
- Rows are no longer full destructive buttons; the remove affordance is explicit at the end of each row.

Evidence collected:
- Mobbin MCP references inspected: Opal app/blocking rows (`https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58`, `https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3`, `https://mobbin.com/screens/e31b694f-e53b-4a35-b0e0-0a12cecaa8ac`, `https://mobbin.com/screens/97ec3c07-0315-4518-b164-6314543313eb`).
- Source guardrails passed: selected-token, object-icon, app-selection, and app-icon borderless verifier set.

Still required:
- Signed physical iPhone screenshot showing real selected app icons from the Screen Time picker in the ReFocus selected-app rail.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and Network Filter proof.
- StoreKit sandbox purchase/restore.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

## 2026-06-23 Clean App Icon Fallback Mark

Status: **source proof only; physical selected-token and signed macOS proof still blocked**

What changed:
- `MacAppInitialTile` no longer wraps missing-icon initials in a filled rounded square.
- Real Mac app icons still render directly from `NSImage` without clipping, fill, stroke, or an extra badge.
- The fallback now behaves like quiet metadata in a stable icon slot instead of a fake app icon with a border/fill.

Evidence collected:
- Mobbin MCP references inspected: Opal selected/app list rows (`https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58`, `https://mobbin.com/screens/ce07e249-834d-4da3-89b4-ebf79f31a183`, `https://mobbin.com/screens/1d0d89ab-2742-4247-a8ec-f6c04cb20d8d`, `https://mobbin.com/screens/9a66f721-ec8b-4d44-afa7-e2d1ed4c880e`).
- Source guardrail updated: `swift Tools/Release/VerifyCleanAppIconSummaryTreatmentContract.swift`.

Still required:
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Signed macOS app picker/Dock screenshot proof.
- Safari Content Blocker enforcement on device.
- StoreKit sandbox purchase/restore.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

## 2026-06-23 Premium Paywall Outcome Copy - Block Saved Sites

Status: **source/iPhone simulator visual proof only; physical purchase, blocking, and live sync proof still blocked**

What changed:
- The unpaid saved-site paywall now says `Block saved sites on Mac and iPhone` instead of the weaker older same-sites headline.
- The Annual card stays buyer-facing: saved site count, both devices, local app boundary, one `$99/year` plan action, restore, and renewal terms.
- The same iOS build was used to recheck the Blocks and Apps icon cleanup: no bordered selected-app placeholder appears before real Screen Time token artwork is available.

Evidence collected:
- Mobbin MCP references inspected: Opal annual/paywall screens (`https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518`, `https://mobbin.com/screens/75d53eed-31bf-4fb6-99f1-c9e00d7b912a`, `https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9`) and Opal selected app list (`https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58`).
- iPhone 17 simulator screenshots: `scratch/qa/premium-outcome-first-20260623/iphone17-paywall-outcome-first.png`, `scratch/qa/premium-outcome-first-20260623/iphone17-blocks-after-icon-paywall-pass.png`, and `scratch/qa/premium-outcome-first-20260623/iphone17-apps-after-icon-paywall-pass.png`.
- Verification passed: focused premium/paywall contract set, app-icon cleanup contract, and iOS simulator temp-copy build.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness rerun:
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails because the configured Apple team is a free/personal team, no Apple Development signing identity exists, the macOS app/filter are ad-hoc or missing required content-filter/App Group entitlements, and the visible iPhone has Developer Mode disabled/unavailable.
- Source/build validation in this pass is current, but real blocking/sync proof must wait until those external signing and device prerequisites are fixed.

## 2026-06-23 Settings Paid Promise Copy Alignment

Status: **source/iPhone simulator visual proof only; physical purchase, blocking, and live sync proof still blocked**

What changed:
- Settings now opens with `Block saved sites` and `One list for Mac and iPhone.` instead of the weaker old saved-sites wording.
- Billing and restore are grouped as `Account and billing` / `Purchase and restore`.
- Generic disclosure rows now read `Sync details` and `Privacy details`.
- Connected-device ready state now resolves to `Saved sites ready` / `Saved sites on Mac and iPhone.`

Evidence collected:
- Mobbin MCP references inspected: Opal settings/account rows (`https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d`, `https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d`, `https://mobbin.com/screens/658bc582-2421-4474-9dda-3dd05b6cadb1`) and WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`, `https://mobbin.com/screens/8433ddae-44a7-4b76-a8ad-34be4b913d00`, `https://mobbin.com/screens/8e235bbd-3136-4ac7-b6c1-3275af019e9c`).
- iPhone 17 simulator screenshot: `scratch/qa/settings-paid-promise-copy-20260623/iphone17-settings-paid-promise-copy.png`.
- Verification passed: focused Settings/Premium/Sync contract set, `swift test --jobs 1` (23/23), `git diff --check`, iOS simulator temp-copy build, and macOS temp-copy build.
- Physical readiness rerun: `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails because only a free/personal Apple team is configured, no valid Apple Development signing identity exists, the macOS app/filter are ad-hoc or missing content-filter/App Group entitlements, and the visible iPhone has Developer Mode disabled/unavailable.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

## 2026-06-23 Focus Empty Copy Calm Pass

Status: **source/iPhone simulator visual proof only; physical blocking and live sync proof still blocked**

What changed:
- Empty Focus now says `Block apps and sites.` at the top instead of the vague `Apps and sites.`
- The empty timer card now says `Nothing selected`.
- The first-scan helper line now says `Choose one site or app, then start.`
- The primary empty action now says `Choose what to block` across Focus and first-session setup handoff.

Evidence collected:
- Mobbin MCP references inspected: Opal Focus/blocking screens (`https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f`, `https://mobbin.com/screens/4bdf9899-74bc-4b8a-8eb8-50b5328585dd`, `https://mobbin.com/screens/06bf8450-f97a-4e49-91ff-88969826e964`, `https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7`) and WhatsApp linked-device/settings row references (`https://mobbin.com/screens/536f7ccf-7902-4196-890e-395200dcd02a`, `https://mobbin.com/screens/16943951-e0d4-420a-8c31-aeda12f1bbce`, `https://mobbin.com/screens/1d413f7b-65e2-45ed-af36-ebacc57333f6`, `https://mobbin.com/screens/02ccc6e4-7831-4ebf-af0c-5c8e4e5e901a`).
- iPhone 17 simulator screenshots: before `scratch/qa/core-tabs-audit-20260623-2/iphone17-focus.png`, final `scratch/qa/focus-empty-copy-calm-20260623/iphone17-focus-empty-copy-calm-final.png`.
- Verification passed so far: focused Focus/onboarding first-scan contract set and iOS simulator temp-copy build.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

## 2026-06-23 Selected App Icon Chrome

Status: **source/iPhone simulator visual proof only; physical Screen Time token artwork still blocked**

What changed:
- Selected iPhone app/category/site rows now render Screen Time token artwork through a bare wrapper with no custom fill, no overlay, and no border.
- Compact blocker previews use the same larger native icon crop so selected app art does not look trapped inside a second tile.
- Starter list rows now show one real website favicon plus `+4`, keeping the object identity clean and avoiding repeated icon clusters.

Evidence collected:
- Mobbin MCP references inspected: Opal selected app rows (`https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9`, `https://mobbin.com/screens/3e3564cf-5b90-4472-b79f-1744f7185f42`).
- iPhone 17 simulator screenshot: `scratch/qa/starter-list-real-site-icons-20260623/iphone17-websites-starter-single-site-icons-final.png`.
- New guardrail: `swift Tools/Release/VerifySelectedAppIconChromeContract.swift`.

Still required:
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and Network Filter proof.
- StoreKit sandbox purchase/restore.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

## 2026-06-23 Focus Saved-Site Truth Copy

Status: **source/iPhone simulator visual proof only; physical blocking and live sync proof still blocked**

What changed:
- Focus no longer uses `Sites saved` as the main saved-website state when local blocking is not proven.
- Simulator proof now says `Saved. Use iPhone to block.` and the timer card says `Use iPhone to block`.
- Real iPhone setup still says `Turn on Safari to block.`
- Accessibility copy no longer announces saved-only websites as `Blocking` until local protection is actually ready.

Evidence collected:
- Mobbin MCP references inspected: Opal start session (`https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365`) and Opal apps blocked sheet (`https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3`).
- iPhone 17 simulator screenshot: `scratch/qa/focus-saved-site-truth-copy-20260623/iphone17-focus-saved-site-truth.png`.
- New guardrail: `swift Tools/Release/VerifyFocusSavedSiteTruthCopyContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Fresh readiness check on 2026-06-25:
- `swift Tools/Devices/VerifyPhysicalDeviceReadiness.swift` still fails before runtime blocking proof.
- Apple Developer account: only a free/personal team is available; Network Filter signing needs a paid Apple Developer account with the Network Extension capability.
- Apple Development signing identity: `0 valid identities found`.
- macOS Network Filter runtime: current app/filter signing is ad-hoc or missing TeamIdentifier/content-filter/App Group entitlements, so Chrome/Safari blocking cannot be claimed.
- Physical iPhone: Jason's iPhone is visible but unavailable; Developer Mode is disabled and DDI/tunnel services are unavailable.

## 2026-06-25 Mac Focus Setup First Hero

Status: **source/iPhone simulator/macOS renderer proof only; physical blocking and live sync proof still blocked**

What changed:
- Mac Focus now leads the saved-site no-local-blocking state with `Set up Mac first`.
- The Mac hero state and primary action both say `Set up Mac`.
- The first viewport keeps the honest detail `Sites selected. Chrome will still open them.`
- Guardrail added: `swift Tools/Enforcement/VerifyMacFocusSetupFirstHeroContract.swift`.

Evidence captured:
- `scratch/qa/mac-focus-setup-first-opal-calm-20260625/macos-focus-after.png`
- `scratch/qa/mac-focus-setup-first-opal-calm-20260625/iphone17-focus-after.png`

Mobbin references inspected:
- Opal Blocks: `https://mobbin.com/flows/271ffd88-5473-4876-9cb9-c631c15b3767`
- Opal Starting a session: `https://mobbin.com/flows/62610278-84d2-49b6-a69d-8db452434530`
- Opal active focus timer: `https://mobbin.com/screens/c8f21e70-3de3-4eb1-b45c-a0b9522f2ce4`
- Calm session player: `https://mobbin.com/screens/f5db152e-638e-4765-8125-0e0fcf55b161`

This pass does **not** prove live Mac/iPhone sync or real blocking.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest blocker check:
- `xcrun xctrace list devices` sees `Jason's iPhone (26.5)` only under Devices Offline.
- `xcrun devicectl list devices` reports `Jason's iPhone` as `unavailable`.
- `security find-identity -v -p codesigning` reports `0 valid identities found`.
- Therefore the remaining proof is blocked on physical-device availability plus valid Apple code-signing identities, not on simulator UI or source readiness.

## 2026-06-25 Connected Devices Cross Device Stack

Status: **source/iPhone simulator/iPad simulator/macOS renderer proof only; physical blocking and live sync proof still blocked**

What changed:
- iOS now keeps the Connected Devices summary stacked on iPhone and iPad.
- iPad no longer stretches the Sites, iPhone, and Mac rows into one line.
- The first viewport keeps `Mac needs these sites`, `Sites`, this device, other device, and `Update Mac` in one readable order.
- Guardrail added: `swift Tools/Sync/VerifyConnectedDeviceCrossDeviceStackContract.swift`.

Evidence captured:
- `scratch/qa/cross-device-opal-calm-audit-20260625/iphone17-connected-devices-after-stack.png`
- `scratch/qa/cross-device-opal-calm-audit-20260625/ipad-connected-devices-after-stack.png`
- `scratch/qa/cross-device-opal-calm-audit-20260625/macos-connected-devices-after-stack.png`

Mobbin references inspected:
- Opal selecting apps: `https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b`
- Opal creating a block list: `https://mobbin.com/flows/00231f11-5049-4da8-96c0-4f53c3877cc9`
- Calm settings/account rows: `https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509`
- Calm settings subscription rows: `https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff`

This pass does **not** prove live Mac/iPhone sync or real blocking.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-23 Connected Device Single Saved-Site Icon

Status: **source/iPhone simulator visual proof only; physical blocking and live sync proof still blocked**

What changed:
- Connected Devices saved-sites rows now show one bare saved-site favicon plus `+1`, not overlapping repeated site logos.
- Sync Sign-In linked-device snapshot now follows the same one-favicon-plus-count rule.
- The guardrail `swift Tools/Sync/VerifyConnectedDeviceSavedSiteIconsContract.swift` now rejects `maxVisible: 2` and negative spacing in these status rows.

Evidence collected:
- Mobbin MCP references inspected: WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`), WhatsApp linked-device status (`https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f`), and Opal selected blocker row (`https://mobbin.com/screens/2bf1f464-e7ed-44ff-bf1f-3e6e1a4883fb`).
- iPhone 17 simulator screenshot: `scratch/qa/connected-device-single-saved-site-icon-20260623/iphone17-connected-devices-single-saved-site-icon.png`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-23 Blocks Single Row Action

Status: **source/iPhone simulator visual proof only; physical blocking and live sync proof still blocked**

What changed:
- Blocks row affordances were simplified after the grouped list still showed both a text action and a chevron.
- Websites now shows one visible action, `Add`.
- iPhone apps now shows one visible action, `Choose`.
- The rows remain tappable, but there is no duplicate chevron competing with the action pill.

Evidence collected:
- Mobbin MCP references inspected: Opal selected app list (`https://mobbin.com/screens/49c672b5-bbfd-4901-9bd5-83c2df995ce9`), Opal blocking setup (`https://mobbin.com/screens/af560b70-4b9e-4c5d-9145-b1179115228d`), Opal selected blocker row (`https://mobbin.com/screens/2bf1f464-e7ed-44ff-bf1f-3e6e1a4883fb`), and WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`).
- iPhone 17 simulator screenshot: `scratch/qa/blocks-single-row-action-20260623/iphone17-blocks-single-row-action.png`.
- Quiet-row baseline screenshot: `scratch/qa/blocks-overview-quiet-rows-20260623/iphone17-blocks-quiet-rows.png`.
- Guardrail: `swift Tools/Release/VerifyBlocksOverviewQuietRowsContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-26 Opal Calm Concrete Device Copy

Status: **source/verifier proof only; physical blocking and live sync proof still blocked**

What changed:
- Paid setup now names the action directly: `Save on Mac` / `Save on iPhone`.
- Settings, Connected Devices, Websites, Mac Websites, Focus, and Blocks now use `Mac` and `iPhone` instead of generic `this device`, `other device`, `Connect this`, `Set up this`, or `Use this` copy in the active paid/setup/blocking files.
- Website and Focus status uses concrete states such as `Open iPhone`, `Open Mac`, `Saved on Mac`, and `Saved on iPhone`.
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal settings subscription (`https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d`), Opal settings account (`https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d`), Calm settings row (`https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509`), and Calm settings rows (`https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b`).
- Guardrail added: `swift Tools/Release/VerifyOpalCalmConcreteDeviceCopyContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-26: Blocking Readiness Opal Calm Setup Truth

Status: **source/build/simulator proof only; physical blocking and live sync proof still blocked**

What changed:
- Mac Sites now presents the saved-but-not-blocking state as `Set up this Mac` with `Chrome still opens.` and a `Set up Mac` action.
- Mac Focus now mirrors the same state in the hero before showing a trusted blocking session.
- Mac Sites no longer says `use this list on iPhone`; it says `Sign in to use saved sites on iPhone.`
- iPhone simulator evidence shows the simplified saved-sites flow with real website icons and `3 sites`.

Evidence:
- macOS renderer screenshots: `scratch/qa/blocking-readiness-opal-calm-20260626/macos-websites.png` and `scratch/qa/blocking-readiness-opal-calm-20260626/macos-focus-safari-off.png`.
- iPhone 17 simulator screenshots: `scratch/qa/blocking-readiness-opal-calm-20260626/iphone17-websites-sync-recovery.png` and `scratch/qa/blocking-readiness-opal-calm-20260626/iphone17-focus-safari-off.png`.
- Builds passed in this pass: iOS simulator temp-copy build and macOS temp-copy build.

Latest readiness failure:
- Apple Developer account is still a free/personal team, not enough for the signed Network Filter path.
- `security find-identity -v -p codesigning` still reports no valid Apple Development signing identity.
- The Mac app/filter runtime still cannot prove content-filter/App Group entitlement readiness.
- The physical iPhone is visible but unavailable/offline for install proof, with Developer Mode disabled.

Still required:
- Signed physical iPhone app install, Screen Time selection, and app shield proof.
- Signed iPhone Safari Content Blocker enforcement proof.
- Signed macOS Network Filter proof in Chrome/Safari with active Focus.
- StoreKit sandbox purchase/restore proof.
- Live Mac/iPhone sync proof with the same saved sites visible and enforced where the platform allows.

## 2026-06-26: Mac Opal Calm Plain Setup

Fresh callable Mobbin MCP references were inspected for the Mac setup and saved-sites blocking language pass. Per the current product direction, this slice only uses Opal and Calm wording/design language: plain account-style rows, short status copy, and one obvious next action.

| Product | Platform | Reference | Applied ReFocus Pattern |
|---------|----------|-----------|-------------------------|
| Opal | iOS | [Opal settings subscription](https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d) | Keep subscription/sync value quiet and row-based. |
| Opal | iOS | [Opal settings account](https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d) | Avoid technical device-state labels in first-run copy. |
| Calm | iOS | [Calm account settings](https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b) | Use short status labels and simple account language. |
| Calm | iOS | [Calm manage account](https://mobbin.com/screens/beefef98-2f15-4483-b81c-3c5e51142a79) | Keep the action plain and secondary details quiet. |

ReFocus decision:
- Mac setup sidebar now says only `Sites` and `Apps`.
- Sync step now says `Same site list`; app scope is `Apps stay local.`
- Mac Focus and Saved Sites use `Turn on website blocking`, `Open setup`, and `Chrome can still open saved sites.`
- The old `This Mac`/`Use this list` mental model is not used on these audited Mac setup surfaces.

Evidence:
- Mac screenshots: `scratch/qa/mac-opal-calm-plain-setup-20260626/mac-focus-saved-sites-after.png`, `scratch/qa/mac-opal-calm-plain-setup-20260626/mac-websites-after.png`, and `scratch/qa/mac-opal-calm-plain-setup-20260626/mac-setup-after.png`.
- Guardrail: `swift Tools/Release/VerifyMacOpalCalmPlainSetupContract.swift`.

Source/screenshot proof only. StoreKit purchase/restore, physical Screen Time token artwork, real app shields, Safari blocking, signed macOS Network Filter proof, and live Mac/iPhone sync still require signed device proof.

## 2026-06-25 Opal Calm Paid Path No Copy Loop

Status: **source/iPhone simulator visual proof only; physical blocking and live sync proof still blocked**

What changed:
- Paywall now avoids repeating the same saved-sites promise across the first viewport.
- Paywall value line is now `Add sites once for Mac and iPhone.`
- StoreKit product descriptions now say `Saved sites on Mac and iPhone.`
- Premium settings now presents the paid capability as `Mac and iPhone` with the short detail `Saved sites.`
- Connected Devices now says `Mac and iPhone`, `Sites`, `Update Mac`, and `Open ReFocus on Mac.`
- Active SwiftUI source now rejects `Same saved sites` and `$99/year. Same saved` via `swift Tools/StoreKit/VerifyOpalCalmPaidPathNoCopyLoopContract.swift` and `swift Tools/Release/VerifyOpalCalmProductVoiceContract.swift`.

Evidence captured from the rebuilt iPhone 17 simulator app:
- `scratch/qa/live-paid-path-20260625/iphone17-paywall-unpaid-after.png`
- `scratch/qa/live-paid-path-20260625/iphone17-premium-settings-after.png`
- `scratch/qa/live-paid-path-20260625/iphone17-connected-devices-after.png`

Mobbin references inspected:
- Opal selecting apps: `https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b`
- Opal completing app setup: `https://mobbin.com/flows/210e154f-3fc0-42db-8c2e-ba584f2a0254`
- Calm subscription plan: `https://mobbin.com/screens/69d20ec2-2ea7-4f96-a582-ed94adccac99`
- Calm annual subscription: `https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c`

This pass does **not** prove live Mac/iPhone sync or real blocking.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

## 2026-06-25 Opal Calm Explicit Mac iPhone Copy Update

Status: **source/build wording proof only; physical blocking and live sync proof still blocked**

What changed:
- Premium Onboarding Opal Calm Annual Value now uses `Block the sites you keep opening`, `Same saved sites on Mac and iPhone.`, `See yearly plan`, and `Update to use the same saved sites on Mac and iPhone.`
- Settings, Connected Devices, Sync Sign-In, Blocks, and the paywall no longer keep visible `both devices` copy in active SwiftUI sources.
- The paid account path now says `Sign in once. Same saved sites on Mac and iPhone.` and `Ready on Mac and iPhone.`

Evidence collected:
- Mobbin MCP references retained: Opal annual paywall (`https://mobbin.com/screens/41c2f3cf-66f9-4daa-b185-6f78e61c9974`), Opal setup row (`https://mobbin.com/screens/04e70a53-b1e1-4882-9f06-69d160ca49b8`), Calm annual subscription (`https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c`), and Calm subscription sheet (`https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33`).
- Guardrails: `swift Tools/StoreKit/VerifyPremiumOnboardingOpalCalmAnnualValueContract.swift`, `swift Tools/Release/VerifyOpalCalmSavedSitesSyncLanguageContract.swift`, `swift Tools/Sync/VerifySettingsOpalCalmPlainAccountRowsContract.swift`, and connected-device copy verifiers.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-25 Opal Calm Primary Navigation Naming

Status: **source/build proof only; physical blocking and live sync proof still blocked**

What changed:
- Mac sidebar display labels now show `Apps` and `Sites` instead of `Mac Apps` and `Websites`.
- Onboarding progress now uses `Sites`.
- Blocks overview, selected-target grouping, and the Mac blocking editor now use `Sites` or `Saved sites`.
- Legacy Mac sidebar raw values remain so existing installs keep their selected section.

Evidence collected:
- Mobbin MCP references inspected: Opal focus start (`https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365`), Opal active focus (`https://mobbin.com/screens/c94af1d1-8917-4a10-933e-ba5579871620`), and Calm settings navigation (`https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b`).
- Guardrail: `swift Tools/Sync/VerifyOpalCalmPrimaryNavigationNamingContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-25 Opal Calm Object Icon Identity

Status: **source/build proof only; physical token artwork and blocking proof still blocked**

What changed:
- Unknown or loading websites now use a quiet domain-initial tile instead of another globe/policy symbol.
- Known websites still prefer real favicons and known brand fallbacks.
- Selected iOS Screen Time app/category/web-domain tokens remain unframed and use Apple's native token artwork.

Evidence collected:
- Mobbin MCP references inspected: Opal app limit (`https://mobbin.com/screens/c0b051d5-2500-4705-9da8-786d6eab1c80`), Opal focus session (`https://mobbin.com/screens/5dae6b78-7ae1-4a1a-8304-67f568f32047`), and Calm settings list (`https://mobbin.com/screens/c8e849ba-7d00-41b8-992e-2b0682397dec`).
- Guardrail: `swift Tools/Sync/VerifyOpalCalmObjectIconIdentityContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-25 Premium Paywall Opal Calm Annual Decision

Status: **source/iPhone simulator visual proof only; physical purchase, blocking, and live sync proof still blocked**

What changed:
- The Premium paywall now leads with `Block the sites you keep opening`.
- The visible cross-device promise is `Same saved sites on Mac and iPhone.`
- The Annual card now says `Save once. Focus on either device.`
- The app/device boundary is no longer in the first buyer decision; it lives behind Help as `Saved sites appear on Mac and iPhone. App choices stay on each device.`
- StoreKit annual/monthly descriptions now match the visible same-sites promise.

Evidence collected:
- Mobbin MCP references inspected for this pass only from Opal and Calm: Opal annual paywall (`https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810`), Opal trial paywall (`https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518`), Opal plan option (`https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9`), Calm annual paywall (`https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c`), and Calm subscription sheet (`https://mobbin.com/screens/a9a819be-799d-43a2-99c0-4c0c1e3c14ac`).
- iPhone 17 simulator paywall screenshot: `scratch/qa/paywall-opal-calm-audit-20260625/iphone17-paywall-after.png`.
- Guardrails: `swift Tools/StoreKit/VerifyPremiumPaywallOpalCalmAnnualDecisionContract.swift`, `swift Tools/StoreKit/VerifyPremiumPaywallPlainValueStripContract.swift`, `swift Tools/StoreKit/VerifyPaywallStoreKitFailureRecoveryContract.swift`, and `swift Tools/StoreKit/VerifyStoreKitConfig.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-25 Settings Saved Sites Opal Calm Language

Status: **source/iPhone simulator visual proof only; physical purchase, blocking, and live sync proof still blocked**

What changed:
- Settings now leads with `Saved sites` instead of `Block saved sites`.
- The unpaid value line is `Add once. They appear on Mac and iPhone.`
- The paid signed-out state now says `Sign in here, then open ReFocus on Mac/iPhone.` instead of `Sign in to sync`.
- Connected Devices is now titled `Saved sites`, with `Mac and iPhone` as context inside the card.
- Connected Devices rows now use `On`, `Open`, and `No sites` instead of more technical linked/needed wording.
- The sign-in sheet now says `Saved sites on both devices`, and local saved sites stay `Saved here` until sign-in is complete.

Evidence collected:
- Mobbin MCP references inspected: Opal settings subscription/account rows (`https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d`, `https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d`) and Calm settings/account rows (`https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509`, `https://mobbin.com/screens/174fd6d1-5441-4769-a173-9f73a84b4375`).
- iPhone 17 simulator screenshots: `scratch/qa/settings-saved-sites-opal-calm-language-20260625/iphone17-settings-after.png`, `scratch/qa/settings-saved-sites-opal-calm-language-20260625/iphone17-connected-devices-after.png`, and `scratch/qa/settings-saved-sites-opal-calm-language-20260625/iphone17-sync-signin-after.png`.
- Guardrail: `swift Tools/Release/VerifyOpalCalmSavedSitesSyncLanguageContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-25 Activity Opal Calm First Record

Status: **source/iPhone simulator visual proof only; physical blocking and live sync proof still blocked**

What changed:
- Activity now opens with `Progress` and `Focus sessions become a simple record here.`
- The empty weekly card no longer leads with a giant `0 min`.
- Saved-target state now reads `First record` and `Saved blockers`.
- The first-record helper says `After the session` with `Your time appears here.`
- True-empty state says `Start` / `choose one blocker` with `Pick one site or app first.`

Evidence collected:
- Mobbin MCP references inspected: Opal profile progress (`https://mobbin.com/screens/5ef4899d-78d2-4cda-8371-0ec85a9e654c`), Opal focus score rows (`https://mobbin.com/screens/ba1e3583-96ab-4457-bf6d-66e8fd8ff073`), Calm progress calendar (`https://mobbin.com/screens/5875389c-0f80-4d98-bb5b-ada43f4a6ab8`), and Calm history empty state (`https://mobbin.com/screens/1ee16947-c00a-4a9f-864d-43432ecd2350`).
- iPhone 17 simulator screenshot: `scratch/qa/activity-opal-calm-record-20260625/iphone17-activity-after.png`.
- Guardrails: `swift Tools/Release/VerifyActivityQuietEmptyStateContract.swift`, `swift Tools/Release/VerifyNonGameActivityContract.swift`, `swift Tools/Retention/VerifyActivitySyncReceiptFirstViewportContract.swift`, `swift Tools/Retention/VerifyActivityReadyTargetIconsContract.swift`, and `swift Tools/Retention/VerifyActivityNextBestActionContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-23 App Icon Clean Current Build

Status: **source/iPhone simulator visual proof only; App Store and physical device icon proof still blocked**

What changed:
- Rebuilt and clean-reinstalled the current iOS simulator app after the app icon border critique.
- The current SpringBoard icon no longer shows the stale smaller rounded list-card inside the app icon.
- The icon uses one flat focus-cut mark on the iOS icon field. The OS mask supplies the only rounded outer shape.
- The same install also shows the simplified Blocks rows without chevrons.

Evidence collected:
- Current iPhone 17 SpringBoard screenshot: `scratch/qa/app-icon-clean-current-20260623/iphone17-springboard-current-icon.png`.
- Current installed Blocks screenshot: `scratch/qa/blocks-single-row-action-20260623/iphone17-blocks-single-row-action-current-build.png`.
- Guardrails: `swift Tools/Release/VerifyBorderlessAppIconContract.swift`, `swift Tools/Release/VerifyAppIconWebsiteListContract.swift`, and `swift Tools/Release/VerifyBlocksOverviewQuietRowsContract.swift`.

Still required:
- App Store icon rendering proof after archive/upload path.
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove App Store icon rendering, physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-23 Website Upgrade Promise Copy

Status: **source/iPhone simulator visual proof only; physical blocking and live sync proof still blocked**

What changed:
- The Websites unpaid upgrade row no longer says `Same saved sites`.
- iOS and macOS Websites now say `Block saved sites` with `One list for Mac and iPhone.`
- The row accessibility label now matches the visible promise: `Block saved sites. One list for Mac and iPhone. Upgrade.`

Evidence collected:
- Mobbin MCP references inspected: Opal blocker value screen (`https://mobbin.com/screens/574bede9-a359-495f-a334-20ac27f928af`) and WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`).
- iPhone 17 simulator screenshot: `scratch/qa/website-upgrade-promise-copy-20260623/iphone17-websites-upgrade-promise-copy.png`.
- Guardrail: `swift Tools/Release/VerifyWebsiteUpgradePromiseCopyContract.swift`.
- Verification passed: website upgrade promise verifier, adjacent copy/icon contracts, `swift test --jobs 1` (23/23), `git diff --check`, iOS simulator temp-copy build, iPhone 17 simulator screenshot capture, and macOS temp-copy build.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-23 Starter List Icon Simplicity

Status: **source/iPhone simulator visual proof only; physical blocking and live sync proof still blocked**

What changed:
- Starter list rows no longer show a secondary `+4` beside every category icon.
- The leading mark is now one fixed-width category symbol.
- The row subtitle remains the single count source, for example `5 sites`.

Evidence collected:
- Mobbin MCP references inspected: Opal category/list rows (`https://mobbin.com/screens/8b1c5782-7a40-4fb1-93d4-3a34633c6dbe`) and WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`).
- iPhone 17 simulator screenshot: `scratch/qa/starter-list-icon-simplicity-20260623/iphone17-websites-starter-list-icon-simplicity.png`.
- Guardrail: `swift Tools/Release/VerifyStarterListIconSimplicityContract.swift`.
- Verification passed: starter-list icon verifier, adjacent Websites copy/icon contracts, `swift test --jobs 1` (23/23), `git diff --check`, iOS simulator temp-copy build, iPhone 17 simulator screenshot capture, and macOS temp-copy build.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-23 Connected Devices Refresh Copy

Status: **source/iPhone simulator visual proof only; physical blocking and live sync proof still blocked**

What changed:
- Connected Devices no longer repeats the pending state as `Saving latest sites` and `Saving your latest sites.`
- The pending card says `Saved sites` with `Updating Mac and iPhone.`
- The saved-sites row says `Updating`.
- The primary action says `Refresh` instead of `Check sites`.

Evidence collected:
- Mobbin MCP references inspected: WhatsApp linked-device status (`https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f`) and WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`).
- iPhone 17 simulator screenshot: `scratch/qa/connected-devices-refresh-copy-20260623/iphone17-connected-devices-refresh-copy.png`.
- Guardrail: `swift Tools/Sync/VerifyConnectedDeviceRefreshCopyContract.swift`.
- Verification passed: connected-device refresh-copy verifier, connected-device verifier set, `swift test --jobs 1` (23/23), `git diff --check`, iOS simulator temp-copy build, iPhone 17 simulator screenshot capture, and macOS temp-copy build.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-23 Paywall Simpler Annual Decision

Status: **source/iPhone simulator visual proof only; physical purchase, blocking, and live sync proof still blocked**

What changed:
- The Premium annual card no longer has the three-column `Saved sites / Both devices / Apps` strip.
- The annual card now says `For website blocking.`
- The value line is one plain sentence: `Add sites once for Mac and iPhone. Apps stay on each device.`
- The next-step helper says `Then Sign in once.`
- iOS and macOS empty Websites upgrade rows now use the same shared-list product object as the paywall.

Evidence collected:
- Mobbin MCP references inspected: Opal annual paywall (`https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518`), Opal trial timeline paywall (`https://mobbin.com/screens/3e5a139c-8db4-4a69-94f7-75198193e53d`), and WhatsApp linked devices (`https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2`).
- iPhone 17 simulator paywall screenshot: `scratch/qa/paywall-simplification-20260623/iphone17-paywall-simplified-final.png`.
- iPhone 17 simulator Websites screenshot: `scratch/qa/paywall-simplification-20260623/iphone17-websites-upgrade-shared-list-final.png`.
- Guardrails: full `Tools/StoreKit/Verify*.swift` suite, including `VerifyPremiumPaywallPlainValueStripContract.swift` and `VerifyWebsitePremiumSyncUpgradeContract.swift`.
- Verification passed: full StoreKit verifier suite, iOS simulator temp-copy build, macOS temp-copy build, and iPhone 17 simulator screenshot capture.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-25 Website Sync Repair Opal Calm Plain Match

Status: **source wording proof only; physical blocking and live sync proof still blocked**

What changed:
- Settings Connected Devices no longer asks the user to understand a list choice. It now says `Update Mac and iPhone`.
- The supporting line is `Mac and iPhone will use these sites.`
- The mismatch preview reads as a simple before/after: `Current` and `Update`.
- iOS and macOS Websites now use `Update Mac and iPhone` instead of `Keep iPhone Sites` or `Keep Mac Sites`.
- The secondary account recovery language is now `Saved account`, `Check account sites`, and `Use account sites`.
- Empty Websites upgrade rows now say `$99/year. Same saved sites.` instead of `$99/year. One list for both.`

Evidence collected:
- Mobbin MCP references inspected: Opal setup permission (`https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc`), Opal setup row (`https://mobbin.com/screens/e43bb560-bf44-4567-a495-9861e59c635b`), Calm annual subscription (`https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c`), and Calm premium benefits (`https://mobbin.com/screens/d3a2e8d0-30b8-461f-8941-093453cc209a`).
- iPhone 17 simulator screenshots: `scratch/qa/website-sync-repair-opal-calm-20260625/iphone17-connected-devices-match-after.png` and `scratch/qa/website-sync-repair-opal-calm-20260625/iphone17-websites-sync-repair-after.png`.
- Guardrails: `swift Tools/Sync/VerifyOpalCalmWebsiteSyncRepairCopyContract.swift` and `swift Tools/Release/VerifyWebsiteUpgradePromiseCopyContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-25 Focus Start Opal Calm Session Language

Status: **source/iPhone simulator visual proof only; physical blocking and live sync proof still blocked**

What changed:
- The saved-sites Focus route now uses one ready line: `Ready to start.`
- The primary action stays `Start Focus`; the borrowed pattern is one session action, not literal button copy.
- The saved-sites row is object/count-led, for example `3 saved sites`, instead of repeating `Websites saved.`
- iOS and macOS onboarding ready copy no longer says `quick test`, `app-blocking test`, `Use them on Mac/iPhone`, or `Finish Mac and iPhone setup after this test`.

Evidence collected:
- Mobbin MCP references inspected: Opal start session (`https://mobbin.com/screens/733ba239-3bdc-4b15-a633-2daa93b5e365`), Opal active focus (`https://mobbin.com/screens/c94af1d1-8917-4a10-933e-ba5579871620`), Calm session player (`https://mobbin.com/screens/642c1c8a-90b9-4ebd-ae3c-f8163dca2aa5`), and Calm breathing start (`https://mobbin.com/screens/2c0ced48-bbe3-417b-bbe7-edbeb82cc432`).
- iPhone 17 simulator screenshot: `scratch/qa/focus-start-opal-calm-20260625/iphone17-focus-saved-sites-after.png`.
- Guardrail: `swift Tools/Sync/VerifyFocusStartOpalCalmStartLanguageContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-26 Opal Calm App Selection Object Icon Pass

Status: **source/verifier proof only; physical blocking and live sync proof still blocked**

What changed:
- Selected app/category/site tokens now render as grouped native rows with `Selected apps`, `Clear`, and a plain remove icon beside each row.
- App selection can be removed from Apps, Focus modes, quick block editing, and Schedule editing without reopening the picker.
- Blocks and Focus summaries avoid repeated decorative icon stacks; real app/site identity appears in the object rows.
- Schedule starter templates now show real saved-site favicons before the template name.
- The active design reference set for this pass is limited to Opal and Calm.

Evidence collected:
- Mobbin MCP references inspected: Opal focus setup (`https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f`), Opal selected app rows (`https://mobbin.com/screens/50f423ca-a627-4053-88b6-aeb8895073b3`), Opal selected blocking setup (`https://mobbin.com/screens/7143cd7a-5665-4374-804f-e0dabdb415e7`), Opal block list (`https://mobbin.com/screens/f3bead37-03d4-46d2-b545-626465432d58`), Calm settings row (`https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509`), and Calm settings rows (`https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b`).
- Guardrails passed so far: `VerifyAppSelectionEditingContract.swift`, `VerifyAppSelectionDeselectAffordanceContract.swift`, `VerifyBlockingObjectIconPriorityContract.swift`, `VerifyBareAppIconTreatmentContract.swift`, `VerifyObjectIconNoExtraChromeContract.swift`, `VerifyNativeScreenTimeIconNoChromeContract.swift`, `VerifySelectedAppIconHeaderCleanupContract.swift`, `VerifyCleanAppIconSummaryTreatmentContract.swift`, and `VerifyScheduleRealTargetIconRowsContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-26 Opal Calm Device Label Cleanup

Status: **source/verifier proof only; physical blocking and live sync proof still blocked**

What changed:
- Active copy no longer uses `This Mac`, `Turn on this Mac`, `Set up this Mac`, `This iPhone`, or vague `both devices` wording.
- Settings, Focus, Activity, Schedules, Premium, and Mac filter errors now use `Mac`, `iPhone`, `Mac only`, or `iPhone only`.
- Mac setup actions now say `Turn on Mac blocking` when the local Mac website blocker is the next step.
- Schedule readiness now says `Mac is prepared for these saved sites.` and `Save schedules again for Mac and iPhone.`
- Diagnostic copy now says `Mac cannot stop Chrome until the signed filter setup passes.` and `Mac app cannot block websites yet.`
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal settings account (`https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d`), Opal settings row (`https://mobbin.com/screens/2eea93c9-f6fa-44ed-aa7e-64179c0dbf56`), Calm settings rows (`https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b`), and Calm settings row (`https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509`).
- Guardrail added: `swift Tools/Release/VerifyOpalCalmDeviceLabelCleanupContract.swift`.
- Verification passed: device-label cleanup, Mac setup plain-language, Mac Opal/Calm setup, no-vague-device copy, no-instruction-chain copy, Opal/Calm product voice, affected schedule/premium/focus/stats guards, stale active-copy scan, `swift test --jobs 1`, `git diff --check`, iOS temp-copy build `/tmp/refocus-xcode-unblocked.M2tAZv`, and macOS temp-copy build `/tmp/refocus-xcode-unblocked.CsLCJ5`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove physical Screen Time app shielding, Safari Content Blocker enforcement, signed macOS Network Filter blocking, StoreKit purchase/restore, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-26 Opal Calm Simple Device Language

Status: **source/verifier proof only; physical blocking and live sync proof still blocked**

What changed:
- Sync Sign-In now uses `Continue` instead of `Add Mac` / `Add iPhone` for current-device recovery.
- Connected Devices no longer shows a first-viewport list-choice comparison table. The visible model is `Saved sites`, `Sites`, `Mac`, `iPhone`, `Update Mac/iPhone`, and `Open ReFocus on Mac/iPhone.`
- Mac Focus and Mac Websites now use the same saved-site repair wording: `Saving sites.`, `Saved here. Retry for iPhone.`, `Open ReFocus on iPhone.`, and `Saved sites are ready.`
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal settings subscription (`https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d`), Opal account/settings rows (`https://mobbin.com/screens/1b48cc21-f8a1-4442-86e2-763ff355bc18`), Calm subscription/settings (`https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff`), and Calm account rows (`https://mobbin.com/screens/174fd6d1-5441-4769-a173-9f73a84b4375`).
- Guardrail added: `swift Tools/Release/VerifyOpalCalmSimpleDeviceLanguageContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove live Mac/iPhone sync or real blocking.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-26 Opal Calm Reference Lock

Status: **source/policy proof only; physical blocking and live sync proof still blocked**

What changed:
- Current design wording and design language now use Opal and Calm only.
- The policy guard reads `PRODUCT_PRINCIPLES.md` and the latest ledger sections, then rejects non-Opal/Calm references in the current design section and active Swift source.
- Older non-Opal/Calm ledger references remain historical audit notes, not active design direction.

Evidence collected:
- Mobbin MCP references inspected: Opal settings account (`https://mobbin.com/screens/55b8b98a-2e6a-4500-824c-dcf56e728e8d`), Opal subscription settings (`https://mobbin.com/screens/658bc582-2421-4474-9dda-3dd05b6cadb1`), Calm settings list (`https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509`), and Calm notification/settings rows (`https://mobbin.com/screens/c1a1d6b0-50c1-42d6-be66-64c98eb58565`).
- Guardrail: `swift Tools/Release/VerifyCurrentDesignReferencePolicyContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove live Mac/iPhone sync, real blocking, or StoreKit purchase.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-26 iOS Onboarding Dynamic Step Header

Status: **source/build proof only; physical blocking, StoreKit, and live sync proof still blocked**

What changed:
- iOS onboarding no longer keeps the shell header stuck on `Saved sites`; the shell now follows the step as `Sites`, `Plan`, `Apps`, `Safari`, and `Start`.
- The iOS paid setup step now uses plan-first copy: `Yearly plan`, `Mac and iPhone`, `Annual`, `$99/year. One list.`, and `Apps stay on each device.`
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal selecting apps (`https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b`), Opal completing app setup (`https://mobbin.com/flows/210e154f-3fc0-42db-8c2e-ba584f2a0254`), Calm onboarding (`https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245`), and Calm Sleep (`https://mobbin.com/flows/bdd52f6f-3495-46c7-b68a-3363523e08f6`).
- Guardrail added: `swift Tools/Release/VerifyIOSOnboardingDynamicStepHeaderContract.swift`.
- Verification performed: focused onboarding/paid-path contracts, `swift test --jobs 1`, `git diff --check`, macOS temp-copy build log `scratch/qa/goal-continuation-20260626/ios-onboarding-dynamic-header/build-macos.log`, and generic iOS build log `scratch/qa/goal-continuation-20260626/ios-onboarding-dynamic-header/build-ios.log`.
- iOS visual note: a fresh simulator screenshot was not captured because CoreSimulator is out of date on this Mac; the generic iOS build still passed.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-07-09 Premium Purchase Entitlement Truthfulness

Status: **source/design proof only; physical purchase, blocking, and live sync proof still blocked**

What changed:
- The Premium paywall now refreshes StoreKit/account state before showing purchase success.
- `Purchase verified` is only shown when `premiumManager.isPremium` is active.
- If StoreKit finishes but the plan is not active, the UI now says `Purchase finished, but your plan is not active yet ... Restore purchases or contact support.`
- Support reports include `Last purchase without active plan`.

Evidence collected:
- Mobbin MCP references inspected: Opal subscription account (`https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d`), Opal subscription/account settings (`https://mobbin.com/screens/0bdcfae4-a70b-4fc3-9a05-a07858d2232d`), Calm manage subscription (`https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff`), and Calm subscription settings (`https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509`).
- Guardrails updated: `swift Tools/StoreKit/VerifyPremiumPurchaseTrustStateContract.swift`, `swift Tools/StoreKit/VerifyPremiumSetupCompletionContract.swift`, and `swift Tools/StoreKit/VerifyPremiumRestoreTruthfulnessContract.swift`.
- Saved reference images: `scratch/qa/goal-continuation-20260709/purchase-entitlement-truth/mobbin/`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-07-09 Focus Start Local Blocking Truth

Status: **source/design proof only; physical blocking and live sync proof still blocked**

What changed:
- Mac Focus now separates idle setup copy from active blocking copy.
- Idle Mac copy says `Start Focus to block here. Saved for iPhone.` or `Start Focus to block here. Apps stay on Mac.`
- Active Mac copy says `Blocking on Mac. Saved for iPhone.` or `Sites blocking. Apps stay on Mac.`
- iPhone setup copy now says `Start Focus to block in Safari.` or `Start Focus to block Safari and apps.`
- Website headers and preset receipts now use `Saved. Focus is off.` / `N sites saved. Focus is off.` before runtime proof.

Evidence collected:
- Mobbin MCP references inspected: Opal Focus start (`https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f`) and Calm session start (`https://mobbin.com/screens/20f9def9-af6d-4bb1-b400-87e1d27ec373`).
- Guardrails updated: `swift Tools/Release/VerifyFocusStartLocalBlockingTruthContract.swift`, `swift Tools/Release/VerifyFocusStartOpalCalmNoReadySummaryContract.swift`, and `swift Tools/Release/VerifyResidualProofLanguageCleanupContract.swift`.
- Saved reference images: `scratch/qa/goal-continuation-20260709/focus-local-blocking-truth/mobbin/`.

Still required:
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-07-09 Focus Start Opal Calm No Ready Summary

Status: **source/design proof only; physical blocking and live sync proof still blocked**

What changed:
- Mac Focus now labels the start summary as `Website list` and uses idle `Start Focus to block here. Saved for iPhone.` and active `Blocking on Mac. Saved for iPhone.` copy.
- Mixed blocker copy now says idle `Start Focus to block here. Apps stay on Mac.` and active `Sites blocking. Apps stay on Mac.`
- The row action is `Edit`, and it opens the blocker editor instead of another diagnostics/settings path.
- iOS Focus dormant helper copy now says `Website list set`, `blockers set`, `Websites saved`, and `Start Focus anytime.`
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal focus start (`https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f`) and Calm session/check-in start (`https://mobbin.com/screens/20f9def9-af6d-4bb1-b400-87e1d27ec373`).
- Guardrails updated: `swift Tools/Release/VerifyFocusStartOpalCalmNoReadySummaryContract.swift` and `swift Tools/Release/VerifyResidualProofLanguageCleanupContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync; real blocking and live sync remain unproved.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-07-09 Premium Active Plan No Ready Copy

Status: **source/design proof only; physical purchase, blocking, and live sync proof still blocked**

What changed:
- Active Premium no longer shows `Ready` / `Set up` as the visible setup chip.
- The chip now says `Done` or `Choose apps`.
- The active-plan disclosure now says `What's included` instead of `Details`.
- Product-row accessibility state now says `Available` instead of `Ready`.
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal settings/subscription (`https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d`) and Calm manage subscription (`https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff`).
- Guardrails updated: `swift Tools/StoreKit/VerifyPremiumSetupCountFreeRowsContract.swift`, `swift Tools/StoreKit/VerifyPremiumActiveSetupLanguageResetContract.swift`, and `swift Tools/StoreKit/VerifyPremiumSetupNextActionFirstContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-07-09 Settings Saved Not Ready Copy

Status: **source/design proof only; physical blocking and live sync proof still blocked**

What changed:
- Settings recent activity now says `Sites saved` instead of `Sites ready`.
- Support and diagnostic reports now say `Setup checks` instead of `Ready steps`.
- Saved-site summaries now say `saved on Mac and iPhone`, `saved on iPhone`, and `saved on Mac` instead of ready states.
- Visible diagnostic summary copy now uses `All set`, `Needs check`, `Device check`, and `Blocking summary`.
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal settings/subscription (`https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d`) and Calm settings/account (`https://mobbin.com/screens/80367bc2-55bc-46ee-9b4e-85a8d447452b`).
- Guardrails updated: `swift Tools/Release/VerifyResidualProofLanguageCleanupContract.swift`, `swift Tools/Sync/VerifySettingsSyncHistoryPanelContract.swift`, `swift Tools/Sync/VerifySettingsSyncHealthReportContract.swift`, `swift Tools/Release/VerifyProtectionSupportCategoryContract.swift`, `swift Tools/Release/VerifySettingsPremiumOpalCalmSupportLanguageContract.swift`, and `swift Tools/Release/VerifyFocusSettingsOpalCalmHelpLanguageContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-07-09 Mac Focus Selected Not Ready Copy

Status: **source/design proof only; physical blocking and live sync proof still blocked**

What changed:
- Mac Focus selected-blocker copy now says `Saved sites selected.` and `Mac apps selected.`
- Removed the old hero phrases `Saved sites are ready.` and `Mac apps are ready.` because they sounded like runtime proof before Focus started.
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal focus session (`https://mobbin.com/screens/c355b42f-3141-4e99-baf4-4e0c1f04ed75`) and Calm progress (`https://mobbin.com/screens/56e1a984-3812-4790-988c-76c793ab1b67`).
- Guardrail updated: `swift Tools/Release/VerifyResidualProofLanguageCleanupContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-07-09 Onboarding Start Not Ready Copy

Status: **source/design proof only; physical blocking and live sync proof still blocked**

What changed:
- iOS and macOS onboarding final-step copy now says `Start Focus` instead of `Ready`.
- Enabled platform states say `On`; selected blockers say `Selected`.
- Final helper copy now says `Start Focus now.` / `Start Focus anytime.` instead of `Ready to start.` / `Start when ready.`
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal selecting apps (`https://mobbin.com/flows/db0a5abc-5507-4b59-a879-68d5c354598b`), Opal completing app setup (`https://mobbin.com/flows/210e154f-3fc0-42db-8c2e-ba584f2a0254`), Calm account/onboarding (`https://mobbin.com/flows/8c8c108e-e98d-46b0-ae11-ff5cf95b3d50`), and Calm onboarding (`https://mobbin.com/flows/38549b00-2fe8-4fd1-914b-13c4905db245`).
- Guardrail updated: `swift Tools/Onboarding/VerifyOnboardingStartClarityContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-07-09 Websites Saved Sites No Ready Copy

Status: **source/design proof only; physical blocking and live sync proof still blocked**

What changed:
- iOS and macOS Websites now say `Saved sites on Mac and iPhone.` when saved-site policy proof is matched.
- Removed the buyer-facing phrase `Saved sites are ready on Mac and iPhone.` from active app source.
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal focus setup (`https://mobbin.com/screens/f39c4e57-c46d-42a0-b73e-0d9947acd94a`), Opal setup/action screen (`https://mobbin.com/screens/ed11e747-e234-4577-8c74-3431275ad0f9`), Calm subscription/settings (`https://mobbin.com/screens/fe887a6f-5806-400d-b560-e874893b8f73`), and Calm settings plan row (`https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33`).
- Guardrail updated: `swift Tools/Release/VerifyOpalCalmNoOneSiteValueLanguageContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-07-09 Settings Mac and iPhone Detail Label

Status: **source/design proof only; physical blocking and live sync proof still blocked**

What changed:
- Settings now labels the signed-in paid account detail `Mac and iPhone` instead of `Device sync`.
- The detail remains gated to active Premium plus sign-in, and keeps its `Active` state and connected-device actions.
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal settings row (`https://mobbin.com/screens/fc07a514-1863-49d3-be36-d0aa00548471`), Opal subscription/settings (`https://mobbin.com/screens/f5abe010-10bc-41a9-bff2-df6dcb23f210`), Opal account/settings (`https://mobbin.com/screens/f30dfd90-45e7-490a-87ae-099f9a256973`), Calm settings plan row (`https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33`), Calm subscription/account (`https://mobbin.com/screens/f75163d0-1025-4cf4-ab70-92a6bcf9f399`), and Calm settings account (`https://mobbin.com/screens/efbc1e20-0fdd-4b59-ab04-423a9e0982a3`).
- Guardrails updated: `swift Tools/Release/VerifySettingsSyncStateClarityContract.swift`, `swift Tools/Release/VerifySettingsSingleSyncPitchContract.swift`, `swift Tools/Release/VerifySettingsOpalCalmSentenceCaseSectionsContract.swift`, and `swift Tools/StoreKit/VerifyPremiumSyncGatingContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-07-09 Schedule Saved Not Ready Copy

Status: **source/design proof only; physical blocking and live sync proof still blocked**

What changed:
- Schedule account state now says `Schedules are saved on this account.` instead of `Schedules are ready on this account.`
- Paired-device saved-site state now says `Saved sites on Mac/iPhone.` with status `Saved` instead of `Ready`.
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal schedule/setup rows (`https://mobbin.com/screens/ff6f576c-2e5d-4fbd-ad98-599b618879ce`, `https://mobbin.com/screens/fbd9128f-82ec-4bb1-8423-930ea27f24f8`, `https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc`) and Calm settings/reminder rows (`https://mobbin.com/screens/feb92e75-a5ba-4cc8-ba68-5e976576ba5e`, `https://mobbin.com/screens/fb9cddf4-e65c-4177-b99e-e4d212418b33`, `https://mobbin.com/screens/f8a32877-5740-4fe0-94d9-4742c73aae72`).
- Guardrails updated: `swift Tools/Enforcement/VerifySchedulePlatformSetupGateContract.swift` and `swift Tools/Release/VerifyResidualProofLanguageCleanupContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-27 Connected Devices Opal Calm Plan Row

Status: **source/design proof only; physical blocking and live sync proof still blocked**

What changed:
- Settings Connected Devices now presents one `Saved sites` account row instead of a first-screen Sites/Mac/iPhone status stack.
- The row can use real saved-site favicons and short account-like statuses: `Yearly`, `Sign in`, `Add`, `Save`, `Open iPhone`, or `Mac and iPhone`.
- Removed remaining `then check again` instruction-chain copy from Settings states.
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal yearly plan (`https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810`), Opal purchase confirmation (`https://mobbin.com/screens/8215792c-f484-4a89-b5fe-b8d3fdabdd71`), Calm yearly plan (`https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27`), and Calm subscription settings (`https://mobbin.com/screens/2f6d3ea2-ada3-4cf1-9836-a9f1713632ff`).
- Guardrails updated: `swift Tools/Sync/VerifyConnectedDeviceFirstViewportDeviceRowsContract.swift`, `swift Tools/Sync/VerifyConnectedDevicePlainLanguageContract.swift`, `swift Tools/Sync/VerifyConnectedDeviceOpalCalmNoProofClutterContract.swift`, `swift Tools/Sync/VerifyConnectedDeviceCrossDeviceStackContract.swift`, and `swift Tools/Release/VerifyOpalCalmSavedSitesSyncLanguageContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-27 Settings Empty Sites Plural Value

Status: **source/design proof only; physical blocking and live sync proof still blocked**

What changed:
- Settings first viewport and iOS/macOS Websites rows now say `Add sites` for an empty paid account instead of `Add a site`.
- This keeps the annual value broad and avoids the one-site price anchor the user called out.
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal yearly plan (`https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810`), Opal settings subscription (`https://mobbin.com/screens/a0ed3d42-eb7b-4bf8-87c8-6fa80177739d`), Calm yearly plan (`https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27`), and Calm account settings (`https://mobbin.com/screens/54cb6ec4-212c-4a12-9260-c5dc7c776a1b`).
- Guardrails updated: `swift Tools/Release/VerifySettingsNextStepFirstViewportContract.swift` and `swift Tools/StoreKit/VerifySettingsPremiumSyncAccountStateContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.

## 2026-06-27 Premium Paywall No List Jargon

Status: **source/design proof only; physical blocking and live sync proof still blocked**

What changed:
- Premium paywall value copy now says `Saved sites appear on both.` and `Focus blocks saved sites.`
- Removed the old paywall phrases `The same site list appears on both.` and `Ready devices block the list.`
- Current design reference set for this pass uses only Opal and Calm wording/design language.

Evidence collected:
- Mobbin MCP references inspected: Opal yearly paywall (`https://mobbin.com/screens/2b025166-9404-4108-986a-c6a507884518`), Opal yearly plan (`https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810`), Opal focus setup (`https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f`), Calm yearly plan (`https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27`), and Calm settings subscription (`https://mobbin.com/screens/6ae27546-7b6a-4635-9ae4-7506f4c81509`).
- Guardrail updated: `swift Tools/StoreKit/VerifyPremiumPaywallOpalCalmValueSequenceContract.swift`.

Still required:
- StoreKit sandbox purchase/restore on a signed build.
- Signed physical iPhone screenshot showing real selected Screen Time app icons.
- Signed physical iPhone app-shield proof for a selected app.
- Safari Content Blocker enforcement on device.
- Signed macOS app blocking and signed macOS Network Filter proof.
- Live Mac/iPhone sync proof with the same saved sites visible on both devices.

Latest readiness boundary:
- This pass does **not** prove StoreKit sandbox purchase, real Screen Time shields, Safari Content Blocker enforcement, signed macOS Network Filter blocking, or live Mac/iPhone sync.
- The latest readiness failure remains external setup: free/personal Apple team, no valid Apple Development signing identity, ad-hoc or missing Mac content-filter/App Group entitlements, and iPhone Developer Mode/CoreDevice unavailable.
