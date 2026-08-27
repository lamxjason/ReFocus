## 2026-08-22 — Leftover unused startScheduleNow deleted

Hypothesis: **confirmed.** Live Schedule Start Now already uses `runScheduleProofTest` / `startScheduleProofTest` / `startManualSchedule`. Unused leftover `startScheduleNow` still compiled and had no app, widget, Device Monitor, or Watch caller — contracts only, and those contracts also froze leftover unused `startAppliedScheduleNow` already gone from ScheduleListView.

Shipped:
- Deleted leftover unused `startScheduleNow` from `ScheduleManager`.
- Live `startScheduleProofTest` / `startManualSchedule` stay. Live Schedule list Start Now stays `startScheduleProofTest`.
- `DESIGN.md` locks leftover unused `startScheduleNow` stays deleted. Live `startScheduleProofTest` / `startManualSchedule` stay.
- Retargeted `VerifyScheduleStarterTemplatesContract` / `VerifySchedulePlatformSetupGateContract` / `VerifyScheduleEnforcementContract` off leftover onto live proof-test start and leftover absence.

Verified: source inspection. Brace balance 0. Leftover `func startScheduleNow` gone. Live `startScheduleProofTest` stays. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Schedule fire / proof test. Cannot do that here.


## 2026-08-22 — Leftover unused focusTimeByDevice / sessionsByDevice deleted

Hypothesis: **confirmed.** Live Activity already uses `sessionSyncManager.completionRate`. Unused leftover `focusTimeByDevice` / `sessionsByDevice` still compiled and had no app, widget, Device Monitor, or Watch caller.

Shipped:
- Deleted leftover unused `focusTimeByDevice` / `sessionsByDevice` from `FocusSessionSyncManager`.
- Live `completionRate` stays.
- `DESIGN.md` locks leftover unused `focusTimeByDevice` / `sessionsByDevice` stay deleted.

Verified: source inspection. Brace balance 0. Leftover gone. Live `completionRate` stays. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Activity. Cannot do that here.


## 2026-08-22 — Leftover unused pearSignal / tideSignal / inkLine deleted

Hypothesis: **confirmed.** Live caution/proof already uses `sunSignal` / `roseSignal`. Unused leftover `pearSignal` / `tideSignal` still compiled with no app callers. Leftover unused `inkLine` was already gone from DesignSystem while contracts still required it.

Shipped:
- Deleted leftover unused `pearSignal` / `tideSignal`.
- Retargeted `VerifyActivityProofIconographyContract` / `VerifyIconographyPolishContract` to pin leftover unused `pearSignal` / `tideSignal` / `inkLine` absence and live `sunSignal` / `roseSignal`.
- `DESIGN.md` locks leftover unused `pearSignal` / `tideSignal` / `inkLine` stay deleted.

Verified: source inspection. Brace balance 0. Leftover names gone. Live `sunSignal` / `roseSignal` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused hasAuthenticatedSession deleted

Hypothesis: **confirmed.** Live Watch already uses `authenticatedUserId`. Unused leftover `hasAuthenticatedSession` still compiled as a wrapper with no caller.

Shipped:
- Deleted leftover unused `hasAuthenticatedSession` from `WatchSupabaseSessionClient`.
- Live `authenticatedUserId` stays.
- `DESIGN.md` locks leftover unused `hasAuthenticatedSession` stays deleted.

Verified: source inspection. Brace balance 0. Leftover gone. Live `authenticatedUserId` stays. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Watch sign-in. Cannot do that here.


## 2026-08-22 — Connected-devices saved-sites detail is identity-gated

Hypothesis: **confirmed.** Connected-devices saved-sites account detail and mismatch detail named both devices from Premium, sign-in, or sync without a catalog identity.

Shipped:
- `connectedDevicesSavedSitesAccountDetail` goes through `livePairDetail`.
- `connectedDevicesKeepCurrentListDetail` / `connectedDevicesUpdateOtherDeviceDetail` go through `livePairDetail`.
- `DESIGN.md` locks connected-devices saved-sites account detail and mismatch detail go through `livePairDetail`.
- Retargeted `VerifyConnectedDevicePlainLanguageContract` onto live `livePairDetail` / `Open ReFocus on`.

Verified: source inspection. Brace balance 0. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused displayHero deleted

Hypothesis: **confirmed.** Live DesignSystem already uses `enum Typography` / `displayTitle` / `displayHeadline`. Unused leftover `displayHero` still compiled as an unused serif largeTitle token with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive. Not a live typography alias.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype38` (`slice/leftover-dead-type-38`). Same leftover delete is on the live tree.
- Deleted leftover unused `displayHero` from `ReFocus/DesignSystem/DesignSystem.swift`.
- Live DesignSystem `enum Typography` / `displayTitle` / `displayHeadline` stay. Live `timerLarge` / `timerSmall` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `displayHero` stays deleted. Live DesignSystem `enum Typography` / `displayTitle` / `displayHeadline` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- Retargeted `DynamicTypeTypographyMapTests` off leftover `displayHero` onto leftover absence and live `displayTitle` / `displayHeadline` / `enum Typography`.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected Settings pairing leftovers: live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` / `connectedDevicesLinkedRows` stay.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: already deleted on live OverrideRecord and locked in DESIGN.md; did not restore. Live OverrideRecord `regretRating` / `focusedTimeFormatted` stay.
- Did not redo leftover unused `macMinWidth` / `macMinHeight` / `sidebarWidth` / `isAccountabilityEnabled` / `borderFocused` / `deviceAdd` / `staleOtherDevices` / `crossDeviceReadiness` / `timerMedium` / `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` / `otherDeviceShortTitle` / `websiteSyncTechnicalErrorDetail` (already deleted on live). Live `timerLarge` / `timerSmall` stay. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live Activity ready targets stay `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`.
- Rejected unused `inkLine` / `focusTimeByDevice` / `startScheduleNow` / `hasAuthenticatedSession`: leftover-looking but not this slice. Live DesignSystem `textMuted` / `textTertiary` / `background` / elevated / card stay. Live `startScheduleProofTest` stays. Live `authenticatedUserId` stays.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.

Verified: source inspection. Brace balance 0 on DesignSystem.swift and retargeted test on live. Python / rg string check: leftover `displayHero` gone from app Swift on live. Live `enum Typography` stays. Live `displayTitle` stays. Live `displayHeadline` stays. Live `timerLarge` stays. Live `timerSmall` stays. Live `buttonHeight` stays. Live `primaryActionWidth` stays. Live `instrumentMaxWidth` stays. Live `iOSReadableMaxWidth` stays. Live `iOSFocusedMaxWidth` stays. Live `textMuted` stays. Live `textTertiary` stays. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Live `startScheduleProofTest` stays. Live `authenticatedUserId` stays. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Focus start / typography render. Cannot do that here.

## 2026-08-22 — Leftover unused macMinWidth / macMinHeight deleted

Hypothesis: **confirmed.** Live Mac windows already use other min-size literals. Unused leftover `macMinWidth` / `macMinHeight` still compiled as unused macOS size tokens with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive. Not live window-size aliases.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype37` (`slice/leftover-dead-type-37`). Same leftover delete is on the live tree.
- Deleted leftover unused `macMinWidth` / `macMinHeight` from `ReFocus/DesignSystem/DesignSystem.swift`.
- Live DesignSystem `buttonHeight` / `primaryActionWidth` / `instrumentMaxWidth` / `iOSReadableMaxWidth` / `iOSFocusedMaxWidth` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `macMinWidth` / `macMinHeight` stays deleted. Live DesignSystem `buttonHeight` / `primaryActionWidth` / `instrumentMaxWidth` / `iOSReadableMaxWidth` / `iOSFocusedMaxWidth` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover tokens. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected Settings pairing leftovers: live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` / `connectedDevicesLinkedRows` stay.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: already deleted on live OverrideRecord and locked in DESIGN.md; did not restore. Live OverrideRecord `regretRating` / `focusedTimeFormatted` stay.
- Did not redo leftover unused `sidebarWidth` / `isAccountabilityEnabled` / `borderFocused` / `deviceAdd` / `staleOtherDevices` / `crossDeviceReadiness` / `timerMedium` / `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` / `otherDeviceShortTitle` / `websiteSyncTechnicalErrorDetail` (already deleted on live). Live `timerLarge` / `timerSmall` stay. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live Activity ready targets stay `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`.
- Rejected unused `displayHero` / `inkLine` / `focusTimeByDevice` / `startScheduleNow` / `hasAuthenticatedSession`: leftover-looking but not this slice. Live DesignSystem `textMuted` / `textTertiary` / `background` / elevated / card stay. Live `enum Typography` / `displayTitle` / `displayHeadline` stay. Live `startScheduleProofTest` stays. Live `authenticatedUserId` stays.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.

Verified: source inspection. Brace balance 0 on DesignSystem.swift on live. Python / rg string check: leftover `macMinWidth` / `macMinHeight` gone from app Swift on live. Live `buttonHeight` stays. Live `primaryActionWidth` stays. Live `instrumentMaxWidth` stays. Live `iOSReadableMaxWidth` stays. Live `iOSFocusedMaxWidth` stays. Live `textMuted` stays. Live `textTertiary` stays. Live `timerLarge` stays. Live `timerSmall` stays. Live `enum Typography` stays. Live `displayTitle` stays. Live `displayHeadline` stays. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Live `startScheduleProofTest` stays. Live `authenticatedUserId` stays. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Focus start / Mac window. Cannot do that here.

## 2026-08-22 — Leftover unused sidebarWidth deleted

Hypothesis: **confirmed.** Live Mac sidebar already uses a literal width. Unused leftover `sidebarWidth` still compiled as an unused macOS size token with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype36` (`slice/leftover-dead-type-36`). Same leftover delete is on the live tree.
- Deleted leftover unused `sidebarWidth` from `ReFocus/DesignSystem/DesignSystem.swift`.
- Live DesignSystem `buttonHeight` / `primaryActionWidth` / `instrumentMaxWidth` / `iOSReadableMaxWidth` / `iOSFocusedMaxWidth` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `sidebarWidth` stays deleted. Live DesignSystem `buttonHeight` / `primaryActionWidth` / `instrumentMaxWidth` / `iOSReadableMaxWidth` / `iOSFocusedMaxWidth` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover token. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected Settings pairing leftovers: live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` / `connectedDevicesLinkedRows` stay.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: already deleted on live OverrideRecord and locked in DESIGN.md; did not restore. Live OverrideRecord `regretRating` / `focusedTimeFormatted` stay.
- Did not redo leftover unused `isAccountabilityEnabled` / `borderFocused` / `deviceAdd` / `staleOtherDevices` / `crossDeviceReadiness` / `timerMedium` / `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` / `otherDeviceShortTitle` / `websiteSyncTechnicalErrorDetail` (already deleted on live). Live `timerLarge` / `timerSmall` stay. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live Activity ready targets stay `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`.
- Rejected unused `displayHero` / `macMinWidth` / `macMinHeight` / `inkLine` / `focusTimeByDevice` / `startScheduleNow` / `hasAuthenticatedSession`: leftover-looking but not this slice. Live DesignSystem `textMuted` / `textTertiary` / `background` / elevated / card stay. Live `enum Typography` stays.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.

Verified: source inspection. Brace balance 0 on DesignSystem.swift on live. Python / rg string check: leftover `sidebarWidth` gone from app Swift on live. Live `buttonHeight` stays. Live `primaryActionWidth` stays. Live `instrumentMaxWidth` stays. Live `iOSReadableMaxWidth` stays. Live `iOSFocusedMaxWidth` stays. Live `textMuted` stays. Live `textTertiary` stays. Live `timerLarge` stays. Live `timerSmall` stays. Live `enum Typography` stays. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Focus start / Mac window. Cannot do that here.

## 2026-08-22 — Leftover unused isAccountabilityEnabled deleted

Hypothesis: **confirmed.** Live Accountability already uses `setEnabled` / `fetchConfig` / `fetchPartnerships` / `subscribe` / `partnerships`. Unused leftover `isAccountabilityEnabled` still compiled as an unused enabled-and-partners helper with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype35` (`slice/leftover-dead-type-35`). Same leftover delete is on the live tree.
- Deleted leftover unused `isAccountabilityEnabled` from `ReFocus/Core/Managers/AccountabilityManager.swift`.
- Live Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` / `subscribe` / `partnerships` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `isAccountabilityEnabled` stays deleted. Live Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` / `subscribe` / `partnerships` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover helper. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected Settings pairing leftovers: live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` / `connectedDevicesLinkedRows` stay.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: already deleted on live OverrideRecord and locked in DESIGN.md; did not restore. Live OverrideRecord `regretRating` / `focusedTimeFormatted` stay.
- Did not redo leftover unused `borderFocused` / `deviceAdd` / `staleOtherDevices` / `crossDeviceReadiness` / `timerMedium` / `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` / `otherDeviceShortTitle` / `websiteSyncTechnicalErrorDetail` (already deleted on live). Live `timerLarge` / `timerSmall` stay. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live Activity ready targets stay `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`.
- Rejected unused `displayHero` / `sidebarWidth` / `macMinWidth` / `macMinHeight` / `inkLine` / `focusTimeByDevice` / `startScheduleNow` / `hasAuthenticatedSession`: leftover-looking but not this slice. Live DesignSystem `textMuted` / `textTertiary` / `background` / elevated / card stay. Live `enum Typography` stays.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.

Verified: source inspection. Brace balance 0 on AccountabilityManager.swift on live. Python / rg string check: leftover `isAccountabilityEnabled` gone from app Swift on live. Live Accountability `setEnabled` stays. Live `fetchConfig` stays. Live `fetchPartnerships` stays. Live `subscribe` stays. Live `partnerships` stay. Live `textMuted` stays. Live `textTertiary` stays. Live `timerLarge` stays. Live `timerSmall` stays. Live `enum Typography` stays. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Accountability / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused borderFocused deleted

Hypothesis: **confirmed.** Live DesignSystem already uses `textMuted` / `textTertiary` / `background` / elevated / card. Unused leftover `borderFocused` still compiled as an unused color token with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype34` (`slice/leftover-dead-type-34`). Same leftover delete is on the live tree.
- Deleted leftover unused `borderFocused` from `ReFocus/DesignSystem/DesignSystem.swift`.
- Live DesignSystem `textMuted` / `textTertiary` / `background` / elevated / card stay. Leftover unused `accentGradient` stays deleted. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `borderFocused` stays deleted. Live DesignSystem `textMuted` / `textTertiary` / `background` / elevated / card stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- Retargeted `VerifyAppSelectionDeselectAffordanceContract` off leftover `borderFocused` onto leftover absence and live `textMuted` / `textTertiary` / `background` / elevated / card.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected Settings pairing leftovers: live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` / `connectedDevicesLinkedRows` stay.
- Did not redo leftover unused `deviceAdd` / `staleOtherDevices` / `crossDeviceReadiness` / `timerMedium` / `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` / `otherDeviceShortTitle` / `websiteSyncTechnicalErrorDetail` (already deleted on live). Live `timerLarge` / `timerSmall` stay. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live Activity ready targets stay `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: already deleted on live OverrideRecord and locked in DESIGN.md; did not restore. Live OverrideRecord `regretRating` / `focusedTimeFormatted` stay.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.

Verified: source inspection. Brace balance 0 on DesignSystem.swift and retargeted contract on live. Python / rg string check: leftover `borderFocused` gone from app Swift on live. Live `textMuted` stays. Live `textTertiary` stays. Live `timerLarge` stays. Live `timerSmall` stays. Live `enum Typography` stays. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Focus start / Settings. Cannot do that here.

## 2026-08-22 — Leftover unused deviceAdd deleted

Hypothesis: **confirmed.** Live Premium already uses `devicePair` / `deviceSync` / `helpDisclosure`. Live Websites already uses `Website.addDomain`. Unused leftover `deviceAdd` still compiled as an unused Premium plus-icon token with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype33` (`slice/leftover-dead-type-33`). Same leftover delete is on the live tree.
- Deleted leftover unused `deviceAdd` from `ReFocus/DesignSystem/ReFocusIconography.swift`.
- Live `Website.addDomain` / Premium `devicePair` / `deviceSync` / `helpDisclosure` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `deviceAdd` stays deleted. Live `Website.addDomain` / Premium `devicePair` / `deviceSync` / `helpDisclosure` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover token. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected Settings pairing leftovers: live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` / `connectedDevicesLinkedRows` stay.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: already deleted on live OverrideRecord and locked in DESIGN.md; did not restore. Live OverrideRecord `regretRating` / `focusedTimeFormatted` stay.
- Did not redo leftover unused `staleOtherDevices` / `crossDeviceReadiness` / `timerMedium` / `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` / `otherDeviceShortTitle` / `websiteSyncTechnicalErrorDetail` (already deleted on live). Live `timerLarge` / `timerSmall` stay. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live Activity ready targets stay `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`.
- Rejected unused `borderFocused`: leftover-looking unused color token plus contract avoid-pin, but not this slice. Live DesignSystem `textMuted` / `textTertiary` / `accentGradient` / `background` / `elevated` / `card` stay.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.

Verified: source inspection. Brace balance 0 on ReFocusIconography.swift on live. Python / rg string check: leftover `deviceAdd` gone from app Swift on live. Live `Website.addDomain` stays. Live Premium `devicePair` stays. Live Premium `deviceSync` stays. Live Premium `helpDisclosure` stays. Live `timerLarge` stays. Live `timerSmall` stays. Live `enum Typography` stays. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Premium / Settings connected-devices / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused staleOtherDevices deleted

Hypothesis: **confirmed.** Live Settings already uses `recentOtherDevices` / `hasRecentlySeenOtherDevice` for paired-device freshness. Unused leftover `staleOtherDevices` still compiled as an unused inverse-filter helper with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype32` (`slice/leftover-dead-type-32`). Same leftover delete is on the live tree.
- Deleted leftover unused `staleOtherDevices` from `ReFocus/Core/Managers/DeviceRegistryManager.swift`.
- Live `recentOtherDevices` / `hasRecentlySeenOtherDevice` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `staleOtherDevices` stays deleted. Live `recentOtherDevices` / `hasRecentlySeenOtherDevice` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- Retargeted `VerifyDeviceFreshnessContract` off leftover `staleOtherDevices` onto leftover absence and live `recentOtherDevices` / `hasRecentlySeenOtherDevice`.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected Settings pairing leftovers: live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` / `connectedDevicesLinkedRows` stay.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: Codable fields on OverrideRecord with automatic synthesis and no custom CodingKeys / decode defaults — live persisted schema, left in place.
- Did not redo leftover unused `crossDeviceReadiness` / `timerMedium` / `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` / `otherDeviceShortTitle` / `websiteSyncTechnicalErrorDetail` (already deleted on live). Live `timerLarge` / `timerSmall` stay. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live Activity ready targets stay `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`.
- Rejected unused `deviceAdd` / `borderFocused`: leftover-looking but not this slice.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.

Verified: source inspection. Brace balance 0 on DeviceRegistryManager.swift and retargeted contract on live. Python / rg string check: leftover `staleOtherDevices` gone from app Swift on live. Live `recentOtherDevices` stays. Live `hasRecentlySeenOtherDevice` stays. Live `readyWebsiteDomains` stays. Live `readyLocalAppTargetCount` stays. Live `activityReadyTargetsIconStack` stays. Live `timerLarge` stays. Live `timerSmall` stays. Live `enum Typography` stays. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings connected-devices / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused crossDeviceReadiness deleted

Hypothesis: **confirmed.** Live Activity already uses `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`. Unused leftover `crossDeviceReadiness` still compiled as an unmounted all-device readiness card with exclusive title/detail/icon/color helpers and exclusive `crossDeviceSection` / `DeviceStatsRow` children, with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive. Body already omitted the card; first-viewport contracts already required absence.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype31` (`slice/leftover-dead-type-31`). Same leftover delete is on the live tree.
- Deleted leftover unused `crossDeviceReadiness` / `crossDeviceReadinessTitle` / `crossDeviceReadinessDetail` / `crossDeviceReadinessIcon` / `crossDeviceReadinessColor` / exclusive unused `crossDeviceSection` / exclusive unused `DeviceStatsRow` from `ReFocus/Features/Stats/StatsView.swift`.
- Live `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `crossDeviceReadiness` stays deleted. Live Activity ready targets stay `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- Retargeted `VerifyActivityReadyTargetIconsContract` off leftover `crossDeviceReadinessTitle` onto live `statsCommandHeader`. First-viewport contracts already require leftover absence from the Activity body.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected Settings pairing leftovers: live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` / `connectedDevicesLinkedRows` stay.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: Codable fields on OverrideRecord with automatic synthesis and no custom CodingKeys / decode defaults — live persisted schema, left in place.
- Did not redo leftover unused `timerMedium` / `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` / `otherDeviceShortTitle` / `websiteSyncTechnicalErrorDetail` (already deleted on live). Live `timerLarge` / `timerSmall` stay. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays.
- Rejected unused `staleOtherDevices` / `deviceAdd` / `borderFocused`: leftover-looking but not this slice.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.

Verified: source inspection. Brace balance 0 on StatsView.swift and retargeted contract on live. Python / rg string check: leftover `crossDeviceReadiness` gone from app Swift on live. Live `readyWebsiteDomains` stays. Live `readyLocalAppTargetCount` stays. Live `activityReadyTargetsIconStack` stays. Live `timerLarge` stays. Live `timerSmall` stays. Live `enum Typography` stays. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Activity / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused timerMedium deleted

Hypothesis: **confirmed.** Live Focus already uses `timerLarge`. Live Sites / Schedule / Blocks / Hard Mode / Mac menu bar already use `timerSmall`. Unused leftover `timerMedium` still compiled as an unused 64pt timer font token with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype30` (`slice/leftover-dead-type-30`). Same leftover delete is on the live tree.
- Deleted leftover unused `timerMedium` from `ReFocus/DesignSystem/DesignSystem.swift`.
- Live `timerLarge` / `timerSmall` stay. Live DesignSystem.Typography stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `timerMedium` stays deleted. Live `timerLarge` / `timerSmall` stay. Live DesignSystem.Typography stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- DynamicTypeTypographyMapTests pins live `timerLarge` / `enum Typography` / ScaledSystemFont, not leftover `timerMedium`. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected Settings pairing leftovers: live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` / `connectedDevicesLinkedRows` stay.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: Codable fields on OverrideRecord with automatic synthesis and no custom CodingKeys / decode defaults — live persisted schema, left in place.
- Did not redo leftover unused `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` / `otherDeviceShortTitle` / `websiteSyncTechnicalErrorDetail` (already deleted on live). Live `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack` stay. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays.
- Rejected unused `crossDeviceReadiness` / `staleOtherDevices` / `deviceAdd` / `borderFocused`: leftover-looking but not this slice.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.

Verified: source inspection. Brace balance 0 on DesignSystem.swift on live. Python / rg string check: leftover `timerMedium` gone from app Swift on live. Live `timerLarge` stays. Live `timerSmall` stays. Live `enum Typography` stays. Live `readyWebsiteDomains` stays. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Focus start / Activity. Cannot do that here.

## 2026-08-22 — Leftover unused readyApplicationTokens deleted

Hypothesis: **confirmed.** Live Activity already uses `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`. Unused leftover `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` still compiled as unused Screen Time token-prefix helpers with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype29` (`slice/leftover-dead-type-29`). Same leftover delete is on the live tree.
- Deleted leftover unused `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` from `ReFocus/Features/Stats/StatsView.swift`.
- Live `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` stays deleted. Live Activity ready targets stay `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover helpers. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected Settings pairing leftovers: live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` / `connectedDevicesLinkedRows` stay.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: Codable fields on OverrideRecord with automatic synthesis and no custom CodingKeys / decode defaults — live persisted schema, left in place.
- Did not redo leftover unused `otherDeviceShortTitle` / `websiteSyncTechnicalErrorDetail` / `websiteSyncUserFacingErrorDetail` (already deleted on live). Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays.
- Rejected unused `crossDeviceReadiness` / `staleOtherDevices` / `timerMedium` / `deviceAdd` / `borderFocused`: leftover-looking but not this slice.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.

Verified: source inspection. Brace balance 0 on StatsView.swift on live. Python / rg string check: leftover `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` gone from app Swift on live. Live `readyWebsiteDomains` stays. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Activity / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused otherDeviceShortTitle deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live Websites already uses `currentDeviceShortTitle` for saved-sites mismatch reports. Unused leftover `otherDeviceShortTitle` still compiled as an unused Mac/iPhone helper with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype28` (`slice/leftover-dead-type-28`). Same leftover delete is on the live tree.
- Deleted leftover unused `otherDeviceShortTitle` from `ReFocus/Features/Websites/WebsiteListView.swift`.
- Live `currentDeviceShortTitle` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `otherDeviceShortTitle` stays deleted. Live `currentDeviceShortTitle` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- Retargeted `VerifyDeviceFreshnessContract` / `VerifyWebsitePresetHonestPolicyHandoffContract` / `VerifyOpalCalmConcreteDeviceCopyContract` / `VerifyWebsiteOpalCalmNoSyncJargonContract` off leftover onto leftover absence and live `currentDeviceShortTitle`.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected Settings pairing leftovers: live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` / `connectedDevicesLinkedRows` stay.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: Codable fields on OverrideRecord with automatic synthesis and no custom CodingKeys / decode defaults — live persisted schema, left in place.
- Did not redo leftover unused `websiteSyncTechnicalErrorDetail` / `websiteSyncUserFacingErrorDetail` (already deleted on live). Live `websiteSyncIssueSummary` stays.

Verified: source inspection. Brace balance 0 on WebsiteListView.swift and retargeted contracts on live. Python / rg string check: leftover `otherDeviceShortTitle` gone from app Swift on live. Live `currentDeviceShortTitle` stays. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings connected-devices / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused websiteSyncTechnicalErrorDetail deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live website sync already uses `websiteSyncIssueSummary`. Unused leftover `websiteSyncTechnicalErrorDetail` still compiled as an unused String(describing: syncError) helper with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype27` (`slice/leftover-dead-type-27`). Same leftover delete is on the live tree.
- Deleted leftover unused `websiteSyncTechnicalErrorDetail` from `ReFocus/Core/Managers/WebsiteSyncManager.swift`.
- Live `websiteSyncIssueSummary` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `websiteSyncTechnicalErrorDetail` stays deleted. Live `websiteSyncIssueSummary` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover helper. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected hinted `otherDeviceShortTitle`: unused leftover (contract-only pins) but not this slice — left for a later slice. Live `currentDeviceShortTitle` stays.
- Rejected Settings pairing leftovers: live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` / `connectedDevicesLinkedRows` stay.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: Codable fields on OverrideRecord with automatic synthesis and no custom CodingKeys / decode defaults — live persisted schema, left in place.
- Did not redo leftover unused `websiteSyncUserFacingErrorDetail` (already deleted on live).

Verified: source inspection. Brace balance 0 on WebsiteSyncManager.swift on live. Python / rg string check: leftover `websiteSyncTechnicalErrorDetail` gone from app Swift on live. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings connected-devices / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused websiteSyncUserFacingErrorDetail deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live website sync already uses `websiteSyncIssueSummary`. Unused leftover `websiteSyncUserFacingErrorDetail` still compiled as an unused Refresh/Try-again helper with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype26` (`slice/leftover-dead-type-26`). Same leftover delete is on the live tree.
- Deleted leftover unused `websiteSyncUserFacingErrorDetail` from `ReFocus/Core/Managers/WebsiteSyncManager.swift`.
- Live `websiteSyncIssueSummary` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `websiteSyncUserFacingErrorDetail` stays deleted. Live `websiteSyncIssueSummary` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover helper. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected Settings pairing leftovers: no leftover still compiling among hinted pairing helpers (`connectedDevicesCurrentDeviceSentenceLabel` already deleted; live `connectedDevicesCurrentDeviceLabel` / `connectedDevicesCurrentDeviceNoun` / `connectedDevicesOtherDeviceFriendlyStatus` / `connectedDevicesSavedSitesAccountStatus` stay).
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: Codable fields on OverrideRecord with automatic synthesis and no custom CodingKeys / decode defaults — live persisted schema, left in place.
- Left unused `websiteSyncTechnicalErrorDetail` / `otherDeviceShortTitle` for a later slice.

Verified: source inspection. Brace balance 0 on WebsiteSyncManager.swift on live. Python / rg string check: leftover `websiteSyncUserFacingErrorDetail` gone from app Swift on live. Live `websiteSyncIssueSummary` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings connected-devices / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused connectedDevicesCurrentDeviceSentenceLabel deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live connected-devices first viewport already uses `connectedDevicesSavedSitesAccountStatus`. Unused leftover `connectedDevicesCurrentDeviceSentenceLabel` still compiled as an unused Mac/iPhone sentence helper with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype25` (`slice/leftover-dead-type-25`). Same leftover delete is on the live tree.
- Deleted leftover unused `connectedDevicesCurrentDeviceSentenceLabel` from `ReFocus/Features/Settings/SettingsView.swift`.
- Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `connectedDevicesCurrentDeviceSentenceLabel` stays deleted. Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover helper. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: Codable fields on OverrideRecord with automatic synthesis and no custom CodingKeys / decode defaults — live persisted schema, left in place.
- Did not redo leftover unused `connectedDevicesOtherDeviceFirstViewportStatus` / `connectedDevicesCurrentDeviceFirstViewportStatus` (already deleted on live).

Verified: source inspection. Brace balance 0 on SettingsView.swift on live. Python / rg string check: leftover `connectedDevicesCurrentDeviceSentenceLabel` gone from app Swift on live. Live `connectedDevicesSavedSitesAccountStatus` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings connected-devices / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused connectedDevicesOtherDeviceFirstViewportStatus deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live connected-devices first viewport already uses `connectedDevicesSavedSitesAccountStatus`. Unused leftover `connectedDevicesOtherDeviceFirstViewportStatus` still compiled as an unused Check/On/Open helper with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype24` (`slice/leftover-dead-type-24`). Same leftover delete is on the live tree.
- Deleted leftover unused `connectedDevicesOtherDeviceFirstViewportStatus` from `ReFocus/Features/Settings/SettingsView.swift`.
- Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `connectedDevicesOtherDeviceFirstViewportStatus` stays deleted. Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover helper. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected hinted `connectedDevicesCurrentDeviceSentenceLabel`: unused leftover but not this slice — left for a later slice.
- Rejected hinted `connectedDevicesMismatchedDeviceTitle` / `connectedDevicesMismatchedDeviceIcon` / `connectedDevicesCurrentPolicySiteCountText` / `connectedDevicesMismatchedPolicySiteCountText`: already gone from live app Swift (concurrent leftover slice).
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: Codable fields on OverrideRecord with automatic synthesis and no custom CodingKeys / decode defaults — live persisted schema, left in place.

Verified: source inspection. Brace balance 0 on SettingsView.swift on live. Python / rg string check: leftover `connectedDevicesOtherDeviceFirstViewportStatus` gone from app Swift on live. Live `connectedDevicesSavedSitesAccountStatus` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings connected-devices / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused connectedDevicesCurrentDeviceFirstViewportStatus deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live connected-devices first viewport already uses `connectedDevicesSavedSitesAccountStatus`. Unused leftover `connectedDevicesCurrentDeviceFirstViewportStatus` still compiled as an unused Saved/On/Checking/Retry/Save helper with no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype23` (`slice/leftover-dead-type-23`). Same leftover delete is on the live tree.
- Deleted leftover unused `connectedDevicesCurrentDeviceFirstViewportStatus` from `ReFocus/Features/Settings/SettingsView.swift`.
- Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `connectedDevicesCurrentDeviceFirstViewportStatus` stays deleted. Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover helper. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected hinted `connectedDevicesMismatchedDeviceTitle` / `connectedDevicesMismatchedDeviceIcon` / `connectedDevicesCurrentPolicySiteCountText` / `connectedDevicesMismatchedPolicySiteCountText`: already gone from live app Swift (concurrent leftover slice).
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: Codable fields on OverrideRecord with automatic synthesis and no custom CodingKeys / decode defaults — live persisted schema, left in place.
- Left unused `connectedDevicesOtherDeviceFirstViewportStatus` / `connectedDevicesCurrentDeviceSentenceLabel` for a later slice.

Verified: source inspection. Brace balance 0 on SettingsView.swift on live. Python / rg string check: leftover `connectedDevicesCurrentDeviceFirstViewportStatus` gone from app Swift on live. Live `connectedDevicesSavedSitesAccountStatus` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings connected-devices / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused connectedDevicesListChoicePreview deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live connected-devices first viewport already uses `connectedDevicesSavedSitesAccountStatus`. Unused leftover `connectedDevicesShouldShowListChoicePreview` was hardcoded false with zero live reads, and unused leftover `connectedDevicesListChoicePreview` / `connectedDevicesListChoiceRow` had zero live mounts — no app, widget, Device Monitor, or Watch caller. Tests-only / contract-only pins do not keep leftovers alive.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype22` (`slice/leftover-dead-type-22`). Same leftover delete is on the live tree.
- Deleted leftover unused `connectedDevicesShouldShowListChoicePreview` / `connectedDevicesListChoicePreview` / `connectedDevicesListChoiceRow` from `ReFocus/Features/Settings/SettingsView.swift`.
- Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `connectedDevicesShouldShowListChoicePreview` / `connectedDevicesListChoicePreview` stays deleted. Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- Retargeted `VerifyOpalCalmSimpleDeviceLanguageContract` / `VerifyOpalCalmNoTinySavedSiteValueCopyContract` / `VerifyOpalCalmSavedSitesSyncLanguageContract` / `VerifyConnectedDevicePlainLanguageContract` / `VerifyConnectedDeviceFirstViewportDeviceRowsContract` / `ConnectedDeviceOpalCalmCurrentGuard` off leftover onto leftover absence and live `connectedDevicesSavedSitesAccountStatus` / first-viewport a11y / `connectedDevicesLinkedRows`.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: Codable fields on OverrideRecord with automatic synthesis and no custom CodingKeys / decode defaults — live persisted schema, left in place.

Verified: source inspection. Brace balance 0 on SettingsView.swift and retargeted contracts on live. Python / rg string check: leftover `connectedDevicesShouldShowListChoicePreview` / `connectedDevicesListChoicePreview` / `connectedDevicesListChoiceRow` gone from app Swift on live. Live `connectedDevicesSavedSitesAccountStatus` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings connected-devices / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused connectedDeviceWebsitePolicyProofStatus deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live connected-devices first viewport already uses `connectedDevicesSavedSitesAccountStatus`. Unused leftover `connectedDeviceWebsitePolicyProofStatus` still compiled as an unused Choose/Check/Add/Save helper with no app, widget, Device Monitor, Watch, test, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype21` (`slice/leftover-dead-type-21`). Same leftover delete is on the live tree.
- Deleted leftover unused `connectedDeviceWebsitePolicyProofStatus` from `ReFocus/Features/Settings/SettingsView.swift`.
- Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `connectedDeviceWebsitePolicyProofStatus` stays deleted. Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover helper. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.
- Rejected hinted list-choice preview: `connectedDevicesShouldShowListChoicePreview` is hardcoded false and `connectedDevicesListChoicePreview` has zero live mounts; left for a later slice.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: unused Codable fields on OverrideRecord, left for a later slice.
- Did not redo leftover unused `connectedDeviceSavingStatus` (already deleted on live).

Verified: source inspection. Brace balance 0 on SettingsView.swift on live. Python / rg string check: leftover `connectedDeviceWebsitePolicyProofStatus` gone from app Swift on live. Live `connectedDevicesSavedSitesAccountStatus` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings connected-devices / Focus start. Cannot do that here.

# Progress

## 2026-08-22 — Leftover unused connectedDeviceSavingStatus deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live connected-devices first viewport already uses `connectedDevicesSavedSitesAccountStatus`. Unused leftover `connectedDeviceSavingStatus` still compiled as an unused Saved/Update/Saving/Plan helper with no app, widget, Device Monitor, Watch, test, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype20` (`slice/leftover-dead-type-20`). Same leftover delete is on the live tree.
- Deleted leftover unused `connectedDeviceSavingStatus` from `ReFocus/Features/Settings/SettingsView.swift`.
- Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `connectedDeviceSavingStatus` stays deleted. Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover helper. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.
- Rejected hinted `connectedDeviceWebsitePolicyProofStatus`: unused but not this slice.
- Rejected hinted list-choice preview: `connectedDevicesShouldShowListChoicePreview` is hardcoded false and `connectedDevicesListChoicePreview` has zero live mounts; left for a later slice.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: unused fields, left for a later slice.
- Did not redo leftover unused `syncHealthPrimaryActionIcon` (already deleted on live).

Verified: source inspection. Brace balance 0 on SettingsView.swift on live. Python / rg string check: leftover `connectedDeviceSavingStatus` gone from app Swift on live. Live `connectedDevicesSavedSitesAccountStatus` stays. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings connected-devices / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused syncHealthPrimaryActionIcon deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live Settings command header already uses `syncHealthPrimaryActionTitle` / `runSyncHealthPrimaryAction()`. Unused leftover `syncHealthPrimaryActionIcon` still compiled as an unused SF Symbol picker with no app, widget, Device Monitor, Watch, or live caller — contract only.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype19` (`slice/leftover-dead-type-19`). Same leftover delete is on the live tree.
- Deleted leftover unused `syncHealthPrimaryActionIcon` from `ReFocus/Features/Settings/SettingsView.swift`.
- Live `syncHealthPrimaryActionTitle` / `runSyncHealthPrimaryAction()` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `syncHealthPrimaryActionIcon` stays deleted. Live `syncHealthPrimaryActionTitle` / `runSyncHealthPrimaryAction` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- Retargeted `VerifySettingsSyncHealthControlRoomContract` off leftover onto leftover absence and live `syncHealthPrimaryActionTitle` / `runSyncHealthPrimaryAction()`.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.
- Rejected hinted `connectedDeviceSavingStatus` / `connectedDeviceWebsitePolicyProofStatus`: unused but not this slice.
- Rejected hinted list-choice preview: `connectedDevicesShouldShowListChoicePreview` is hardcoded false and `connectedDevicesListChoicePreview` has zero live mounts; left for a later slice.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: unused fields, left for a later slice.

Verified: source inspection. Brace balance 0 on SettingsView.swift and retargeted contract on live. Python / rg string check: leftover `syncHealthPrimaryActionIcon` gone from app Swift on live. Live `syncHealthPrimaryActionTitle` stays. Live `runSyncHealthPrimaryAction()` stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings sync action / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused dataPrivacyExportCopiedText deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live Data & Privacy already uses Copy/Copied plus `dataPrivacyExportCopiedAt`. Unused leftover `dataPrivacyExportCopiedText` still compiled as relative-time export-copy status with no app, widget, Device Monitor, Watch, or live caller — contract only.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype18` (`slice/leftover-dead-type-18`). Same leftover delete is on the live tree.
- Deleted leftover unused `dataPrivacyExportCopiedText` from `ReFocus/Features/Settings/SettingsView.swift`.
- Live Data & Privacy Copy/Copied stays. Live `dataPrivacyExportCopiedAt` write stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `dataPrivacyExportCopiedText` stays deleted. Live Data & Privacy Copy/Copied / `dataPrivacyExportCopiedAt` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- Retargeted `VerifySettingsOpalCalmPlainRowsContract` off leftover onto leftover absence and live Copy/Copied plus the inlined Export data subtitle.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.
- Rejected hinted `syncHealthPrimaryActionIcon`: still contract-only, left for a later slice.
- Rejected hinted `connectedDeviceSavingStatus` / `connectedDeviceWebsitePolicyProofStatus`: unused but not this slice.
- Rejected hinted list-choice preview: `connectedDevicesShouldShowListChoicePreview` is hardcoded false; preview helper still exists, not deleted this slice.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: unused fields, left for a later slice.

Verified: source inspection. Brace balance 0 on SettingsView.swift and retargeted contract on live. Python / rg string check: leftover `dataPrivacyExportCopiedText` gone from app Swift on live. Live Copy/Copied stays. Live `dataPrivacyExportCopiedAt` stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings Data & Privacy export / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused localProtectionResetNonSyncedDataCopy deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live local protection reset already uses the confirmation copy plus `localProtectionResetDetailText` / `localProtectionResetStatusText`. Unused leftover `localProtectionResetNonSyncedDataCopy` still compiled as a wrapper around that same confirmation sentence with no app, widget, Device Monitor, Watch, test, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype17` (`slice/leftover-dead-type-17`). Same leftover delete is on the live tree.
- Deleted leftover unused `localProtectionResetNonSyncedDataCopy` from `ReFocus/Features/Settings/SettingsView.swift`.
- Live local protection reset confirmation copy stays inlined. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `localProtectionResetNonSyncedDataCopy` stays deleted. Live local protection reset confirmation copy / `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover helper. Live reset contract still pins the inlined confirmation sentence. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.
- Rejected hinted `dataPrivacyExportCopiedText` / `syncHealthPrimaryActionIcon`: still contract-only, left for a later slice.
- Rejected hinted `connectedDeviceSavingStatus` / `connectedDeviceWebsitePolicyProofStatus`: unused but not this slice.
- Rejected hinted list-choice preview: `connectedDevicesShouldShowListChoicePreview` is hardcoded false; preview helper still exists, not deleted this slice.
- Rejected hinted Hard Mode `whatHappenedNote` / `feedbackCollectedAt`: unused fields, left for a later slice.

Verified: source inspection. Brace balance 0 on SettingsView.swift on live. Python / rg string check: leftover `localProtectionResetNonSyncedDataCopy` gone from app Swift on live. Live confirmation copy stays. Live `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings Data & Privacy reset / Focus start. Cannot do that here.

## 2026-08-22 — Leftover unused runtimeProofUnprovenCopy deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Live runtime proof checklist already uses `runtimeProofChecklistPanel` / Test once / Copy steps. Unused leftover `runtimeProofUnprovenCopy` still compiled as unproven-state copy with no app, widget, Device Monitor, Watch, or live caller — contract only.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype16` (`slice/leftover-dead-type-16`). Same leftover delete is on the live tree.
- Deleted leftover unused `runtimeProofUnprovenCopy` from `ReFocus/Features/Settings/SettingsView.swift`.
- Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `runtimeProofUnprovenCopy` stays deleted. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- Retargeted `VerifyRuntimeProofChecklistContract` off leftover onto leftover absence and live `runtimeProofChecklistPanel` / Test once / Copy steps / Share steps.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.

Verified: source inspection. Brace balance 0 on SettingsView.swift and retargeted contract on live. Python / rg string check: leftover `runtimeProofUnprovenCopy` gone from app Swift on live. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings diagnostics / Focus start. Cannot do that here.


## 2026-08-22 — Leftover unused diagnosticsLastCheckedText deleted

Hypothesis: **confirmed.** Live Settings already uses launchReadiness / See plan / Notifications sheet / eyebrow. Unused leftover `diagnosticsLastCheckedText` still compiled as a diagnostics timestamp helper with no app, widget, Device Monitor, Watch, test, or contract caller. Live `diagnosticsLastCheckedAt` write stays.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype15` (`slice/leftover-dead-type-15`). Same leftover delete is on the live tree.
- Deleted leftover unused `diagnosticsLastCheckedText` from `ReFocus/Features/Settings/SettingsView.swift`.
- Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `diagnosticsLastCheckedText` stays deleted. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.
- No test or contract named the leftover. No retarget needed.
- Did not touch live receipt history / Schedule footer / extraTargetTile / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.
- Rejected hinted `FrostedStartButton` / `FrostedStartButtonStyle`: live Mac menu bar still calls `FrostedStartButton(`.

Verified: source inspection. Brace balance 0 on SettingsView.swift on live. Python / rg string check: leftover `diagnosticsLastCheckedText` gone from app Swift on live. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings diagnostics / Focus start. Cannot do that here.



## 2026-08-22 — Leftover unused shouldShowRewardPopups deleted

Hypothesis: **confirmed.** Live Local Preferences already uses `isMinimalModeEnabled`. Unused leftover `shouldShowRewardPopups` still compiled as a hard-false helper with no app, widget, Device Monitor, Watch, or live caller — contracts only.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype14` (`slice/leftover-dead-type-14`). Same leftover delete is on the live tree.
- Deleted leftover unused `shouldShowRewardPopups` from `ReFocus/Core/Managers/LocalPreferencesManager.swift`.
- Live `isMinimalModeEnabled` stays. Live FocusPressButtonStyle stays. Live HowStrict Soft/Locked / mode save stay.
- `DESIGN.md` locks leftover unused `shouldShowRewardPopups` stays deleted. Live `isMinimalModeEnabled` stays.
- Retargeted `VerifyCalmDefaultExperienceContract` / `VerifyNonGameActivityContract` off leftover onto leftover absence and live `isMinimalModeEnabled`.
- Retargeted `PRODUCT_PRINCIPLES.md` leftover mention onto leftover absence.
- Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch. Live `UnlockRequest` stays without `.create`.

Verified: source inspection. Brace balance 0 on LocalPreferencesManager.swift and retargeted contracts on live. Python / rg string check: leftover `shouldShowRewardPopups` gone from app Swift on live. Live `@Published var isMinimalModeEnabled` stays. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings Experience toggle / Focus start. Cannot do that here.


## 2026-08-22 — Leftover unused scheduleMayUseNextFallback deleted

Hypothesis: **confirmed.** Live Schedule already uses `scheduleMayShowActiveNow` / `scheduleRowMayShowActive`. Unused leftover `scheduleMayUseNextFallback` still compiled and had no app, widget, Device Monitor, Watch, or contract caller — tests only.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype13` (`slice/leftover-dead-type-13`). Same leftover delete is on the live tree.
- Deleted leftover unused `scheduleMayUseNextFallback` from `ReFocus/Core/Models/ContextApplyHonestyPlanner.swift`.
- Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `activateSchedules` / `deactivateSchedule` / `activate(for:)` stay.
- Restored live `UnlockRequest` without `.create` after a concurrent leftover slice removed the type. Keep-live, not a leftover hunt. Leftover unused `UnlockRequest.create` / `UnlockApproval` stay deleted. Live Accountability `setEnabled` / fetch stay.
- `DESIGN.md` locks leftover unused `scheduleMayUseNextFallback` stays deleted. Live schedule apply helpers stay. Live `UnlockRequest` stays without `.create`.
- Retargeted `ContextApplyHonestyPlannerTests` off leftover onto leftover absence and live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive`.
- Retargeted `VerifyTrustedAccountabilitySimplicityContract` / `VerifyPackageManifestTestSurfaceContract` to pin live `UnlockRequest` and leftover `.create` / `UnlockApproval` absence. Restored SwiftPM exclude for the kept type.
- Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd.

Verified: source inspection. Brace balance 0 on ContextApplyHonestyPlanner.swift, UnlockRequest.swift, and retargeted test on live. Python / rg string check: leftover `scheduleMayUseNextFallback` gone from app Swift on live. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for session:)` stay. Live `struct UnlockRequest` stays without `static func create`. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Schedule window / Screen Time apply. Cannot do that here.


## 2026-08-22 — Leftover unused activateSchedule deleted

Hypothesis: **confirmed.** Live schedule start already uses `activateSchedulesIfReady` → `activateSchedules`. Unused leftover `activateSchedule` still compiled as a one-schedule wrapper with no app, widget, Device Monitor, Watch, or test caller — contracts only.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype12` (`slice/leftover-dead-type-12`). Same leftover delete is on the live tree.
- Deleted leftover unused `activateSchedule` from `ReFocus/Core/Managers/BlockEnforcementManager.swift`.
- Live `activateSchedules` / `deactivateSchedule` stay. Live `activateSchedulesIfReady` stays. Live session start stays `activate(for:)`.
- `DESIGN.md` locks leftover unused `activateSchedule` stays deleted. Live schedule start stays `activateSchedules`.
- Retargeted `VerifyScheduleEnforcementContract` / `VerifyScheduleAutomaticPlatformReadinessContract` / `VerifyMacWebsiteEnforcementTruthContract` off leftover onto leftover absence and live `activateSchedules` / `activateSchedulesIfReady`.
- Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd. Did not touch live Accountability fetch.

Verified: source inspection. Brace balance 0 on BlockEnforcementManager.swift on live and worktree. Python / rg string check: leftover `func activateSchedule(_ schedule: FocusSchedule)` gone from app Swift on live and worktree. Live `func activateSchedules` / `func deactivateSchedule` / `func activate(for:)` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Screen Time / Safari / Network Filter / schedule fire. Cannot do that here.

## 2026-08-22 — Leftover unused AccountabilityPartnership invite fields deleted

Hypothesis: **confirmed.** Live Friends already uses partnership `status` via `activePartners`. Unused leftover `inviteCode` / `inviteExpiresAt` / `acceptedAt` / `revokedAt` still compiled and had no app or widget caller after leftover unused unlock/invite APIs were deleted. Family `inviteCode` is a different type and stays.

Shipped:
- Isolated in worktree `subagent-01a02876-9f2c-75d3-aebc-afe5691106f6`. Same leftover delete is on the live tree.
- Deleted leftover unused partnership invite/revoke fields from `AccountabilityPartnership`.
- Live `status` / `activePartners` stay. Live Family invite stays.
- `DESIGN.md` locks leftover unused AccountabilityPartnership invite/revoke fields stay deleted.

Verified: source inspection. Brace balance 0. Leftover partnership invite fields gone. Live `status` stays. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Trusted people / invite. Cannot do that here.


## 2026-08-22 — Leftover unused UnlockRequest type deleted

Hypothesis: **confirmed.** Live Accountability already uses `setEnabled` / config / partnerships. Unused leftover `UnlockRequest.swift` still compiled with no app, widget, or manager caller after leftover unused unlock write and fetch APIs were deleted. A concurrent leftover pin restored the type as "live fetch"; leftover unused fetch is gone.

Shipped:
- Deleted leftover unused `UnlockRequest.swift`.
- Deleted leftover unused AccountabilityConfig `requiredApprovals` / `requestTimeoutMinutes` / `cooldownMinutes` / `allowProximityUnlock`. Live `isEnabled` stays.
- `DESIGN.md` locks leftover unused `UnlockRequest` stays deleted. Live Accountability `setEnabled` / partnerships stay.
- Retargeted `VerifyTrustedAccountabilitySimplicityContract` and `VerifyPackageManifestTestSurfaceContract` to pin leftover absence.

Verified: source inspection. Brace balance 0. Leftover `UnlockRequest.swift` gone. Live partnerships stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Trusted people / partner lock. Cannot do that here.


## 2026-08-22 — Leftover unused Accountability lastRequestTime / lastRequestKey deleted

Hypothesis: **confirmed.** Live Accountability already uses `setEnabled` / `fetchConfig` / `fetchPartnerships` / subscribe / partnerships. Unused leftover `lastRequestTime` / `lastRequestKey` were dangling refs after concurrent unlock-fetch delete — declarations and writers gone, one `loadLocalState` assignment still compiling. No app, widget, Device Monitor, Watch, test, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-lastrequest` (`slice/leftover-last-request`). Same leftover delete is on the live tree.
- Deleted leftover unused dangling `lastRequestTime` / `lastRequestKey` assignment from `AccountabilityManager.loadLocalState`.
- Live Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` / subscribe / partnerships stay.
- Live `UnlockRequest` stays (already restored without `.create`).
- `DESIGN.md` locks leftover unused Accountability `lastRequestTime` / `lastRequestKey` stay deleted. Live Accountability `setEnabled` / fetch stay.
- Retargeted `VerifyTrustedAccountabilitySimplicityContract` to pin leftover absence and live Accountability fetch.
- Did not touch `appleActivityLimit` (another slice: `/workspace/refocus-wt-applelimit`). Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd.

Verified: source inspection. Brace balance 0 on AccountabilityManager.swift on live and worktree. Python / rg string check: leftover `lastRequestTime` / `lastRequestKey` gone from app Swift on live and worktree. Live `setEnabled` / `fetchConfig` / `fetchPartnerships` / subscribe / partnerships stay. Live `struct UnlockRequest` stays. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Friends unlock / partner approve. Cannot do that here.

## 2026-08-22 — Leftover unused appleActivityLimit deleted

Hypothesis: **confirmed.** Live Device Activity / Screen Time already uses `activityNames` / `payloadKey` / `guardWindowRegistrationSucceeded` / background-when failed copy. `DeviceActivityScheduler` registers via `center.startMonitoring` and does not read a compiled cap. Unused leftover `appleActivityLimit` still compiled and had no app, widget, Device Monitor, Watch, or contract caller — tests only.

Shipped:
- Isolated in `/workspace/refocus-wt-applelimit` (`slice/leftover-apple-limit`). Same leftover delete is on the live tree.
- Deleted leftover unused `appleActivityLimit` from `ReFocus/Core/Models/DeviceActivityBudgetPlanner.swift`.
- Live `activityNames` / `payloadKey` / `guardWindowRegistrationSucceeded` / `backgroundWhenFailedCopy` / `guardBackgroundWhenFailedCopy` stay. Live Device Activity register / Guard / timer boundary stay.
- `DESIGN.md` locks leftover unused `appleActivityLimit` stays deleted. Live Device Activity planner helpers stay.
- Retargeted `DeviceActivityBudgetPlannerTests` to pin leftover absence and live helpers. Cap counts use Apple's documented 20 concurrent `DeviceActivityName` limit, not a leftover compiled constant.
- Did not touch `UnlockRequest.create` (another slice: `/workspace/refocus-wt-unlockcreate`). Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd.

Verified: source inspection. Brace balance 0 on DeviceActivityBudgetPlanner.swift and retargeted test on live and worktree. Python / rg string check: leftover `appleActivityLimit` gone from app Swift on live and worktree (ReFocus, Device Monitor, Watch, widgets). Live scheduler still calls `activityNames` / `payloadKey` / `guardWindowRegistrationSucceeded`. Widgets / Device Monitor / Watch had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Screen Time / Safari / Network Filter / login-item apply. Cannot do that here.


## 2026-08-22 — Leftover unused UnlockRequest.create deleted

Hypothesis: **confirmed.** Live Accountability already uses `setEnabled` / `fetchConfig` / `fetchPartnerships` / subscribe / partnerships. Unused leftover `UnlockRequest.create` still compiled and had no app, widget, Device Monitor, Watch, test, or contract caller after leftover unused unlock write APIs and `UnlockApproval` were already gone.

Shipped:
- Isolated in `/workspace/refocus-wt-unlockcreate` (`slice/leftover-unlock-create`). Same leftover delete is on the live tree.
- Deleted leftover unused `UnlockRequest.create` from `ReFocus/Core/Models/UnlockRequest.swift`.
- Live `UnlockRequest` stays. Live Accountability `setEnabled` / fetch stay.
- `DESIGN.md` locks leftover unused `UnlockRequest.create` stays deleted. Live `UnlockRequest` stays. Live Accountability `setEnabled` / fetch stay.
- Retargeted `VerifyTrustedAccountabilitySimplicityContract` to pin leftover absence and live `UnlockRequest`. Restored SwiftPM exclude for the kept type.
- Did not touch MacBackgroundWhenPlanner copy helpers. Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd.

Verified: source inspection. Brace balance 0 on UnlockRequest.swift. Python / rg string check: leftover `static func create` / `UnlockRequest.create` gone from app Swift on live and worktree. Live `struct UnlockRequest` stays. Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `appleActivityLimit` still compiles. Test-only; left it.
- Accountability `lastRequestTime` / `lastRequestKey` dangling refs after concurrent unlock-fetch delete. Left them; this slice was unused `UnlockRequest.create`.
- Hardware Friends unlock / partner approve. Cannot do that here.

## 2026-08-22 — Leftover unused MacBackgroundWhenPlanner copy deleted

Hypothesis: **confirmed.** Live Mac first-run / honesty already uses `loginRelaunchTitle` / `loginRelaunchDetail` (Settings), `shouldRegisterLoginRelaunch` (Mac login relaunch), `guardNeedsProcessCopy` (Guard status), and `websitesSurviveQuit`. Unused leftover `appsNeedProcessCopy` / `sitesSurviveCopy` / `sitesNeedFilterCopy` / `mixedSurviveCopy` still compiled and had no app, widget, Device Monitor, Watch, or contract caller — tests only.

Shipped:
- Isolated in `/workspace/refocus-wt-macbgcopy` (`slice/leftover-mac-bg-copy`). Same leftover delete is on the live tree.
- Deleted leftover unused `appsNeedProcessCopy` / `sitesSurviveCopy` / `sitesNeedFilterCopy` / `mixedSurviveCopy` from `ReFocus/Core/Models/MacBackgroundWhenPlanner.swift`.
- Live `websitesSurviveQuit` / `shouldRegisterLoginRelaunch` / login relaunch copy / `guardNeedsProcessCopy` stay.
- `DESIGN.md` locks leftover unused MacBackgroundWhenPlanner copy stays deleted. Live Mac background-when stays.
- Retargeted `MacBackgroundWhenPlannerTests` to pin leftover absence and live helpers.
- Did not touch `UnlockRequest.create` (another slice: `/workspace/refocus-wt-unlockcreate`). Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd.

Verified: source inspection. Brace balance 0 on MacBackgroundWhenPlanner.swift and retargeted test on live and worktree. Python / rg string check: leftover `appsNeedProcessCopy` / `sitesSurviveCopy` / `sitesNeedFilterCopy` / `mixedSurviveCopy` gone from app Swift on live and worktree. Live login relaunch / Guard / `websitesSurviveQuit` stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `appleActivityLimit` still compiles. Test-only; left it.
- Hardware Screen Time / Safari / Network Filter / login-item apply. Cannot do that here.


## 2026-08-22 — Leftover unused UnlockRequest fetch deleted

Hypothesis: **confirmed.** Live Accountability already uses `setEnabled` / config / partnerships. Unused leftover `UnlockRequest` fetch, realtime, and `activeRequest` still compiled after leftover unused unlock write APIs were deleted. No Friends UI caller.

Shipped:
- Deleted leftover unused unlock fetch / realtime / `activeRequest` / `pendingRequestsToApprove` / `canRequestUnlock` from `AccountabilityManager`.
- Deleted leftover unused `UnlockRequest.swift`.
- Live `setEnabled` / `fetchConfig` / `fetchPartnerships` stay. Live `onAccountabilityActivated` stays.
- Removed leftover unused `onUnlockApproved` from `BlockEnforcementManager`.
- `DESIGN.md` locks leftover unused `UnlockRequest` stays deleted. Live Accountability `setEnabled` / partnerships stay.
- Retargeted `VerifyTrustedAccountabilitySimplicityContract` and `VerifyPackageManifestTestSurfaceContract` to pin leftover absence.

Verified: source inspection. Brace balance 0. Leftover `UnlockRequest` gone from app Swift. Live partnerships stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Trusted people / partner lock. Cannot do that here.


## 2026-08-22 — Leftover unused UnlockApproval deleted

Hypothesis: **confirmed.** Live Accountability already uses `setEnabled` / fetch / subscribe / partnerships, and fetch still decodes `UnlockRequest`. Unused leftover `UnlockApproval` still compiled and had no app, widget, Device Monitor, Watch, test, or contract caller after leftover unused unlock write APIs were already gone.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype11` (`slice/leftover-dead-type-11`). Same leftover delete is on the live tree.
- Deleted leftover unused `UnlockApproval` from `ReFocus/Core/Models/UnlockRequest.swift`.
- Live `UnlockRequest` stays. Live Accountability `setEnabled` / fetch stay.
- `DESIGN.md` locks leftover unused `UnlockApproval` stays deleted. Live Accountability fetch still decodes `UnlockRequest`.
- Retargeted `VerifyTrustedAccountabilitySimplicityContract` to pin leftover absence and live `UnlockRequest` decode.
- Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd.

Verified: source inspection. Brace balance 0 on UnlockRequest.swift. Python / rg string check: leftover `struct UnlockApproval` gone from app Swift on live and worktree. Live `struct UnlockRequest` stays. Accountability `activeRequest: UnlockRequest?` stays. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `UnlockRequest.create` still compiles. No app caller after the type delete; left it. This slice was the unused type.
- Leftover unused `appleActivityLimit` still compiles. Test-only; left it.
- Leftover unused MacBackgroundWhenPlanner `appsNeedProcessCopy` / `sitesSurviveCopy` / `sitesNeedFilterCopy` / `mixedSurviveCopy` still compile. Test-only; left them.
- Hardware Friends unlock / partner approve. Cannot do that here.


## 2026-08-22 — Leftover unused startEnforcement deleted

Hypothesis: **confirmed.** Live session start already uses `handleTimerActivated` → `activate(for:)`, which applies Screen Time, Safari, Mac terminator, and `enableFilterAndWait`. Unused leftover `startEnforcement` still compiled and had no app, widget, or Device Monitor caller — contracts only.

Shipped:
- Deleted leftover unused `startEnforcement` from `BlockEnforcementManager`.
- Live `activate(for:)` stays. Live `stopEnforcement` / `clearStaleEnforcementAfterRelaunch` stay.
- `DESIGN.md` locks leftover unused `startEnforcement` stays deleted. Live session start stays `activate(for:)`.
- Retargeted `VerifyWebsiteEnforcementContract` and `VerifyMacWebsiteEnforcementTruthContract` off leftover onto live `activate(for:)`.

Verified: source inspection. Brace balance 0. Leftover `func startEnforcement()` gone. Live `activate(for:)` stays. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `activateSchedule` still compiles; checkActive is contracted not to call it. Left it; this slice was unused `startEnforcement`.
- Hardware Screen Time / Safari / Network Filter apply. Cannot do that here.


## 2026-08-22 — Leftover unused accentGradient deleted

Hypothesis: **confirmed.** Live surfaces already sit on DesignSystem background / card / accent tokens. Unused leftover `accentGradient` still compiled and had no app or widget caller. Contracts froze leftover paper hexes (`F6F7FB` / `101114`) that the live dark shell no longer uses.

Shipped:
- Deleted leftover unused `accentGradient`. Live `accentSoft` stays for Guard.
- Retargeted `VerifyNoGreenBrandLeakContract` / `VerifyMacFocusFriendlyDashboardContract` / `VerifyIconographyPolishContract` / `VerifyOpalCalmBrandPaletteContract` / `VerifyActivityProofIconographyContract` off leftover paper hexes onto live dark-shell tokens. Leftover unused `accentGradient` is pinned absent.
- `DESIGN.md` locks leftover unused `accentGradient` stays deleted. Live surfaces keep DesignSystem tokens. Live `accentSoft` stays.

Verified: source inspection. Brace balance 0. Leftover `accentGradient` gone. Live dark tokens present. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Label scrape / contrast. Cannot do that here.


## 2026-08-22 — Leftover unused signalBlue / signalCoral / signalAqua / signalLilac deleted

Hypothesis: **confirmed.** Live caution/proof already uses `pearSignal` / `tideSignal` / `sunSignal`. Unused leftover `signalBlue` / `signalCoral` / `signalAqua` / `signalLilac` still compiled and had no app or widget caller — existence-pinned by the paid buyer-path contract, while Premium chrome already forbade using them.

Shipped:
- Deleted leftover unused signal aliases from `DesignSystem.Colors`.
- Live `pearSignal` / `tideSignal` / `sunSignal` / `caution` stay. Live `accentSoft` stays for Guard.
- `DESIGN.md` locks leftover unused `signalBlue` / `signalCoral` / `signalAqua` / `signalLilac` stay deleted.
- Retargeted `VerifyPremiumOneWebsiteListBuyerPathContract` to pin leftover absence.

Verified: source inspection. Brace balance 0. Leftover aliases gone. Live signal tokens stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Label scrape / contrast. Cannot do that here.


## 2026-08-22 — Leftover unused startSyncedOrLocal wrapper deleted

Hypothesis: **confirmed.** Live Focus start already uses `FocusTimerStartPolicy.startSyncedOrLocalResult`. Unused leftover `startSyncedOrLocal` still compiled as a Bool wrapper with no app, widget, or intent caller — contracts only.

Shipped:
- Deleted leftover unused `startSyncedOrLocal` from `FocusTimerStartPolicy`.
- Live `startSyncedOrLocalResult` stays. Live Focus Intents / Control Center / menu bar / app start stay on Result.
- `DESIGN.md` locks leftover unused `startSyncedOrLocal` stays deleted. Live `startSyncedOrLocalResult` stays.
- Retargeted `VerifyExternalStartPlatformReadinessContract` section end onto live `startReadiness`. Retargeted `VerifyAppIntentLocalFallbackContract` / `VerifyTimerModePolicyEnforcementContract` to pin leftover absence.

Verified: source inspection. Brace balance 0. Leftover wrapper gone. Live Result helper stays. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware App Intent / Control Center start. Cannot do that here.


## 2026-08-22 — Leftover unused subtleGradient / focusSurfaceGradient / linkedDeviceGradient deleted

Hypothesis: **confirmed.** Live surfaces already sit on DesignSystem background / card / accent tokens. Unused leftover `subtleGradient` / `focusSurfaceGradient` / `linkedDeviceGradient` still compiled and had no app, widget, Device Monitor, or Watch caller — contract pins only. Live FocusSessionView has no leftover wash.

Shipped:
- Isolated in `/workspace/refocus-wt-surfgrads` (`slice/leftover-surface-gradients`). Same leftover delete is on the live tree.
- Deleted leftover unused `subtleGradient` / `focusSurfaceGradient` / `linkedDeviceGradient` from `ReFocus/DesignSystem/DesignSystem.swift`.
- Live DesignSystem background / surface / `accentGradient` / `timerRingBackground` stay.
- `DESIGN.md` locks leftover unused `subtleGradient` / `focusSurfaceGradient` / `linkedDeviceGradient` stay deleted.
- Retargeted `VerifyMacFocusFriendlyDashboardContract` off leftover presence onto leftover absence.
- Did not touch `DynamicTypeTypographyMap`. Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd.

Verified: source inspection. Brace balance 0 on DesignSystem.swift and retargeted contract on live and worktree. Python / rg string check: leftover `subtleGradient` / `focusSurfaceGradient` / `linkedDeviceGradient` gone from app Swift on live. Live DesignSystem `accentGradient` / background / Typography stay. Widgets / Device Monitor / Watch / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Label scrape / leftover wash pixels. Cannot do that here.


## 2026-08-22 — Leftover unused DynamicTypeTypographyMap deleted

Hypothesis: **confirmed.** Live DesignSystem already uses `Typography` tokens (`displayHero` / `timerLarge` / `title` / `headline` / `body` / `caption` / `label` / `button` / `metric` / `scaled`). Unused leftover `DynamicTypeTypographyMap` still compiled and had no app, widget, Device Monitor, or Watch caller — tests only. One DesignSystem comment pointed at the leftover; comment retargeted. Live typography still renders via `Font.system` / `scaled`.

Shipped:
- Isolated in `/workspace/refocus-wt-dynamictype` (`slice/leftover-dynamic-type`). Same leftover delete is on the live tree.
- Deleted leftover unused `DynamicTypeTypographyMap` from `ReFocus/Core/Models/DynamicTypeTypographyMap.swift`.
- Live DesignSystem typography tokens stay. Live `scaled` helper stays.
- `DESIGN.md` locks leftover unused `DynamicTypeTypographyMap` stays deleted.
- Retargeted `DynamicTypeTypographyMapTests` off leftover onto leftover absence and live DesignSystem typography tokens. Dropped leftover from `Package.swift` test surface.
- Did not touch live `subtleGradient` / `focusSurfaceGradient` / `linkedDeviceGradient`. Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd.

Verified: source inspection. Brace balance 0 on retargeted test and DesignSystem Typography. Python / rg string check: leftover `enum DynamicTypeTypographyMap` gone from app Swift on live and worktree. Live DesignSystem typography tokens stay. Widgets / Device Monitor / contracts had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `subtleGradient` / `focusSurfaceGradient` / `linkedDeviceGradient` still compile. Left them for `/workspace/refocus-wt-surfgrads`.
- Hardware Dynamic Type / Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused compactDurationLabel / activityWeekday deleted

Hypothesis: **confirmed.** Live Schedule already uses `ScheduleWindowPlanner.contains` / `isValid` / `durationMinutes` / `remainingSeconds`. Unused leftover `compactDurationLabel` / `activityWeekday` still compiled and had no app or widget caller — tests only.

Shipped:
- Isolated in worktree `subagent-01a02861-3dac-7273-b82c-a3d685b0366b`. Same leftover delete is on the live tree.
- Deleted leftover unused helpers from `ScheduleWindowPlanner`. Live contains / durationMinutes stay.
- `DESIGN.md` locks leftover unused `compactDurationLabel` / `activityWeekday` stay deleted.
- Retargeted `ScheduleWindowPlannerTests` onto live contains / isValid / durationMinutes / remainingSeconds.

Verified: source inspection. Brace balance 0. Leftover gone. Live helpers stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Schedule window. Cannot do that here.


## 2026-08-22 — Leftover unused DeviceActivityBudgetPlanner limit helpers deleted

Hypothesis: **confirmed.** Live Device Activity already uses `activityNames` / `payloadKey` / `guardWindowRegistrationSucceeded`. Unused leftover `fitsAppleLimit` / `shouldPersistEnabled` / `shouldApplyIntervalFallback` / `countedActivities` still compiled and had no app, widget, or Device Monitor caller — tests only.

Shipped:
- Isolated in worktree `subagent-01a02861-3dac-7273-b82c-a3e8cd276471`. Same leftover delete is on the live tree.
- Deleted leftover unused helpers from `DeviceActivityBudgetPlanner`. Live activityNames / payloadKey stay.
- `DESIGN.md` locks leftover unused `fitsAppleLimit` / `shouldPersistEnabled` / `shouldApplyIntervalFallback` stay deleted.
- Retargeted Device Activity tests onto live helpers.

Verified: source inspection. Brace balance 0. Leftover gone. Live helpers stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Device Activity registration. Cannot do that here.


## 2026-08-22 — Leftover unused TimerWritePlanner session helpers deleted

Hypothesis: **confirmed.** Live timer CAS already uses `TimerWritePlanner.expectedSessionId`. Unused leftover `commandTargetsCurrentSession` / `shouldAdoptAuthoritativeState` still compiled and had no app or widget caller — tests only.

Shipped:
- Isolated in worktree `subagent-01a02861-3dac-7273-b82c-a3fbec63af13`. Same leftover delete is on the live tree.
- Deleted leftover unused helpers from `TimerWritePlanner`. Live `expectedSessionId` stays.
- `DESIGN.md` locks leftover unused `commandTargetsCurrentSession` / `shouldAdoptAuthoritativeState` stay deleted.
- Retargeted `TimerWritePlannerTests` onto live `expectedSessionId`.

Verified: source inspection. Brace balance 0. Leftover gone. Live expectedSessionId stays. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware timer CAS. Cannot do that here.


## 2026-08-22 — Leftover unused fetchPrecedesRetry deleted

Hypothesis: **confirmed.** Live sync refresh already uses `SyncRefreshPlanner.foregroundSteps`. Unused leftover `fetchPrecedesRetry` still compiled and had no app or widget caller — tests only.

Shipped:
- Isolated in worktree `subagent-01a02861-3dac-7273-b82c-a40276313489`. Same leftover delete is on the live tree.
- Deleted leftover unused `fetchPrecedesRetry`. Live `foregroundSteps` stays.
- `DESIGN.md` locks leftover unused `fetchPrecedesRetry` stays deleted.
- Retargeted `SyncRefreshPlannerTests` onto live `foregroundSteps`.

Verified: source inspection. Brace balance 0. Leftover gone. Live foregroundSteps stays. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware sync refresh. Cannot do that here.


## 2026-08-22 — Leftover unused transportRetry deleted

Hypothesis: **confirmed.** Live mutation records already use mutation ID / version / `rebased`. Unused leftover `transportRetry` still compiled and had no app or widget caller — tests only.

Shipped:
- Isolated in worktree `subagent-01a02861-3dac-7273-b82c-a417d824ffa4`. Same leftover delete is on the live tree.
- Deleted leftover unused `transportRetry` from `SyncMutationDescriptor`. Live mutation ID / version stay.
- `DESIGN.md` locks leftover unused `transportRetry` stays deleted.
- Retargeted `SyncRecordVersionTests` onto live mutation ID / version.

Verified: source inspection. Brace balance 0. Leftover gone. Live mutation fields stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware mutation retry. Cannot do that here.


## 2026-08-22 — Leftover unused ReadableContrastPlanner deleted

Hypothesis: **confirmed.** Live DesignSystem already uses `textMuted` / `textTertiary` hex tokens on field / elevated / card surfaces. Unused leftover `ReadableContrastPlanner` still compiled and had no app, widget, or Device Monitor caller — tests only. Confirmed leftover midnight gradient helper does not compile: leftover unused `RichGradients` enum was already deleted; `RichGradients.midnight` is gone.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype10` (`slice/leftover-dead-type-10`). Same leftover delete is on the live tree.
- Deleted leftover unused `ReadableContrastPlanner` from `ReFocus/Core/Models/ReadableContrastPlanner.swift`.
- Live DesignSystem `textMuted` / `textTertiary` stay. Live field / elevated / card surfaces stay.
- `DESIGN.md` locks leftover unused `ReadableContrastPlanner` stays deleted.
- Retargeted `ReadableContrastPlannerTests` off leftover onto leftover absence and live DesignSystem `textMuted` / `textTertiary`. Dropped leftover from `Package.swift` test surface.
- Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update / lateNightStart / lateNightEnd.

Verified: source inspection. Brace balance 0 on retargeted test. Python / rg string check: leftover `enum ReadableContrastPlanner` gone from app Swift on live and worktree. Live DesignSystem `textMuted` / `textTertiary` stay. Widgets / Device Monitor / contracts had no leftover app callers. No leftover midnight gradient helper compiles. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `subtleGradient` / `focusSurfaceGradient` / `linkedDeviceGradient` still compile. No app callers found; left them. This slice was the unused type.
- Leftover unused `DynamicTypeTypographyMap` still compiles. Test-only; left it.
- Hardware contrast / Label scrape. Cannot do that here.



## 2026-08-22 — Leftover unused Accountability unlock write APIs deleted

Hypothesis: **confirmed.** Live Accountability already uses `setEnabled` / fetch / subscribe / partnerships. Unused leftover `setRequiredApprovals` / `revokePartnership` / `createUnlockRequest` / `cancelRequest` / `approveRequest` still compiled and had no app, widget, Device Monitor, or Watch caller.

Shipped:
- Isolated in worktree `subagent-01a02859-f9b5-7c40-a5d7-5853b75e16f2`. Same leftover delete is on the live tree.
- Deleted leftover unused unlock write APIs from `AccountabilityManager`. Live fetch still decodes `UnlockRequest`.
- `DESIGN.md` locks leftover unused write APIs stay deleted. Live Accountability `setEnabled` / fetch stay.
- Retargeted `VerifyTrustedAccountabilitySimplicityContract` to pin leftover absence.

Verified: source inspection. Brace balance 0. Leftover write APIs gone. Live `setEnabled` / fetch stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Friends unlock / partner approve. Cannot do that here.


## 2026-08-22 — Leftover unused UserSettings write wrappers deleted

Hypothesis: **confirmed.** Live settings already expose properties and `pushSettings` / fetch / subscribe. Unused leftover `setStrictModeEnabled` / `setMinimumCommitmentMinutes` / `recordExit` / `setWeeklyGoalHours` still compiled and had no app or widget caller. HardMode `recordExitUsed` is a different API and stays.

Shipped:
- Isolated in worktree `subagent-01a02859-f9b6-7033-908a-6972ff1a5c7c`. Same leftover delete is on the live tree.
- Deleted leftover unused write wrappers from `UserSettingsSyncManager`. Live properties / `pushSettings` / `createInitialSettings` stay.
- `DESIGN.md` locks leftover unused setters stay deleted. Live settings properties / `pushSettings` stay.
- Added `VerifyUserSettingsLeftoverWriteWrappersContract` pinning leftover absence.

Verified: source inspection. Brace balance 0. Leftover setters gone. Live properties stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Settings mutate / Premium sync. Cannot do that here.


## 2026-08-22 — Leftover unused activityMacAppIcon deleted

Hypothesis: **confirmed.** Live Activity already uses `MacAppIcon` / `ReFocusTargetSummaryMark`. Unused leftover `activityMacAppIcon` still compiled and had no caller.

Shipped:
- Isolated in worktree `subagent-01a02859-f9b6-7033-908a-69d7188282be`. Same leftover delete is on the live tree.
- Deleted leftover unused `activityMacAppIcon` from `StatsView`. Live Activity session rows stay.
- `DESIGN.md` locks leftover unused `activityMacAppIcon` stays deleted. Live Activity session rows stay.
- Retargeted `VerifyActivityReadyTargetIconsContract` to pin leftover absence.

Verified: source inspection. Brace balance 0. Leftover gone. Live Activity rows stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Activity Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused MacBackgroundWhenPlanner copy helpers deleted

Hypothesis: **confirmed.** Live Mac background-when already uses `websitesSurviveQuit` / `shouldRegisterLoginRelaunch`. Unused leftover `appsSurviveQuit` / `mayClaimStayBlockedUntilEnd` / `scheduleActiveDetail` still compiled and had no app or widget caller — tests only.

Shipped:
- Isolated in worktree `subagent-01a0285c-3c14-7e50-b5e0-e3d817606168`. Same leftover delete is on the live tree.
- Deleted leftover unused helpers from `MacBackgroundWhenPlanner`. Live websitesSurviveQuit / login relaunch stay.
- `DESIGN.md` locks leftover unused `appsSurviveQuit` / `mayClaimStayBlockedUntilEnd` / `scheduleActiveDetail` stay deleted.
- Retargeted `MacBackgroundWhenPlannerTests` onto live helpers.

Verified: source inspection. Brace balance 0. Leftover gone. Live helpers stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Mac quit / login relaunch. Cannot do that here.


## 2026-08-22 — Leftover unused matchingIdlePreset deleted

Hypothesis: **confirmed.** Live preferred duration already uses `PreferredFocusDurationPlanner` / `loadPreferredFocusDuration`. Unused leftover `matchingIdlePreset` still compiled and had no app or widget caller — tests only.

Shipped:
- Isolated in worktree `subagent-01a0285c-3c14-7e50-b5e0-e3e3903384bb`. Same leftover delete is on the live tree.
- Deleted leftover unused `matchingIdlePreset`. Live `resolved` / `durationChoiceTitle` / `shouldPersistPreferredDuration` stay.
- `DESIGN.md` locks leftover unused `matchingIdlePreset` stays deleted.

Verified: source inspection. Brace balance 0. Leftover gone. Live preferred duration stays. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware duration picker. Cannot do that here.


## 2026-08-22 — Leftover unused weekdayLogSuffix deleted

Hypothesis: **confirmed.** Live Device Monitor already uses schedule apply / window / website planners. Unused leftover private `weekdayLogSuffix` still compiled and had no caller.

Shipped:
- Isolated in worktree `subagent-01a0285c-3c14-7e50-b5e0-e3fc435daa7e`. Same leftover delete is on the live tree.
- Deleted leftover unused `weekdayLogSuffix` from `ScheduleMonitor`. Live apply stays.
- `DESIGN.md` locks leftover unused `weekdayLogSuffix` stays deleted. Live Device Monitor schedule apply stays.
- Retargeted `VerifyScheduleEnforcementContract` to pin leftover absence.

Verified: source inspection. Brace balance 0. Leftover gone. Live apply stays. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Device Activity fire. Cannot do that here.


## 2026-08-22 — Leftover unused TimeComponents.midnight deleted

Hypothesis: **confirmed.** Live Schedule already uses `TimeComponents` hour/minute and DatePicker hourAndMinute. Live Guard already uses `lateNightStart` / `lateNightEnd`. Unused leftover `TimeComponents.midnight` still compiled and had no app, widget, Device Monitor, test, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-midnight` (`slice/leftover-midnight`). Same leftover delete is on the live tree.
- Deleted leftover unused `TimeComponents.midnight` from `RegretWindow.swift`.
- Live TimeComponents hour/minute stay. Live schedule time pickers stay. Live `lateNightStart` / `lateNightEnd` stay.
- `DESIGN.md` locks leftover unused `TimeComponents.midnight` stays deleted.
- No pinning contract named the leftover; none retargeted. `RichGradients.midnight` is a different token and stays.
- Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update.

Verified: source inspection. Brace balance 0 on `RegretWindow.swift`. Python / rg string check: leftover `TimeComponents.midnight` gone from app Swift on live and worktree. Live TimeComponents hour/minute stay. Live schedule DatePicker stays. Live `lateNightStart` / `lateNightEnd` stay. Widgets / Device Monitor / tests / contracts had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Schedule / Guard time pickers. Cannot do that here.


## 2026-08-22 — Leftover unused restoreWebsitePolicySnapshot deleted

Hypothesis: **confirmed.** Live Sites add/remove/reconcile already uses `addWebsite` / `persistAddedWebsite` / `removeWebsite` / `reconcileWebsitePolicyMismatch` / `compareCloudWebsitePolicy` / `recordWebsitePolicySnapshot`. Unused leftover `restoreWebsitePolicySnapshot` still compiled and had no app, widget, or Device Monitor caller.

Shipped:
- Isolated in worktree `subagent-01a02859-f9b6-7033-908a-6998fccd66b8`. Same leftover delete is on the live tree.
- Deleted leftover unused `restoreWebsitePolicySnapshot` from `WebsiteSyncManager`.
- Live `WebsitePolicySnapshotRecord` stays for Settings history. Live add/remove/reconcile/compare stay.
- `DESIGN.md` locks leftover unused `restoreWebsitePolicySnapshot` stays deleted. Live addWebsite / persistAddedWebsite / reconcileWebsitePolicyMismatch stay.
- Retargeted `VerifyWebsitePolicySnapshotHistoryContract` to pin leftover absence.

Verified: source inspection. Brace balance 0. Leftover gone. Live persist/reconcile stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Sites restore / Safari / Network Filter. Cannot do that here.


## 2026-08-22 — Leftover unused scheduleHeroTitle / scheduleIdleSubtitle / schedulePickerSelection deleted

Hypothesis: **confirmed.** Live Schedule already uses `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` / `shouldPublishName`. Unused leftover `scheduleHeroTitle` / `scheduleIdleSubtitle` / `schedulePickerSelection` and leftover schedule copy constants still compiled and had no app, widget, or Device Monitor caller — tests only.

Shipped:
- Isolated in worktree `subagent-01a02859-f9b6-7033-908a-69a959fda188`. Same leftover delete is on the live tree.
- Deleted leftover unused `scheduleHeroTitle` / `scheduleIdleSubtitle` / `schedulePickerSelection` / `nextFocusIsSetCopy` / `emptySchedulesCopy` / `scheduleNotArmedCopy` from `ContextApplyHonestyPlanner`.
- Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` / `shouldPublishName` / `scheduleMayUseNextFallback` stay.
- `DESIGN.md` locks leftover unused `scheduleHeroTitle` / `scheduleIdleSubtitle` / `schedulePickerSelection` / leftover schedule copy constants stay deleted.
- Retargeted `ContextApplyHonestyPlannerTests` off leftover onto live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` / `shouldPublishName`.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover names gone from app Swift and tests. Live schedule honesty helpers stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Schedule fire / Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused expectedSafariRuleCount deleted

Hypothesis: **confirmed.** Live Safari honesty already uses `safariRulesMaySayActive` / `safariRulesAreAligned` / `safariRulesStatus`. Unused leftover `expectedSafariRuleCount` still compiled and had no app, widget, or Device Monitor caller — tests only.

Shipped:
- Isolated in worktree `subagent-01a02859-f9b6-7033-908a-69bbd1727c88`. Same leftover delete is on the live tree.
- Deleted leftover unused `expectedSafariRuleCount` from `FocusHeroHonestyPlanner`.
- Live Safari / Mac filter honesty helpers stay.
- `DESIGN.md` locks leftover unused `expectedSafariRuleCount` stays deleted. Live `safariRulesMaySayActive` stay.
- Retargeted `FocusHeroHonestyPlannerTests` off leftover onto live `safariRulesMaySayActive` / `safariRulesAreAligned`.

Verified: source inspection. Brace balance 0. Leftover gone. Live Safari honesty stays. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Safari rule write. Cannot do that here.


## 2026-08-22 — Leftover unused connectedDevicesFirstViewportDeviceRow helper deleted

Hypothesis: **confirmed.** Live Connected Devices first viewport already mounts `connectedDevicesSavedSitesAccountRow` via `connectedDevicesFirstViewportDeviceRows`. Unused leftover `connectedDevicesFirstViewportDeviceRow(title:status:icon:)` still compiled and had no caller.

Shipped:
- Isolated in worktree `subagent-01a02859-f9b6-7033-908a-69c7307192de`. Same leftover delete is on the live tree.
- Deleted leftover unused private func from `SettingsView`. Live Rows var and saved-sites account row stay. Connected Devices was not restyled.
- `DESIGN.md` locks leftover unused `connectedDevicesFirstViewportDeviceRow` helper stays deleted.

Verified: source inspection. Brace balance 0. Leftover func gone. Live Rows / account row stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused FamilyManager.removeMember deleted

Hypothesis: **confirmed.** Live Family UI already uses `memberCount` / `maxMembers` / `availableSlots` / `joinFamilyByCode` / `leaveFamily` / `fetchFamilyGroup` / `requestLock`. Unused leftover `FamilyManager.removeMember` still compiled and had no app, widget, test, or Device Monitor caller.

Shipped:
- Isolated in worktree `subagent-01a02859-f9b6-7033-908a-6986a0a4b7c7`. Same leftover delete is on the live tree.
- Deleted leftover unused `removeMember` from `FamilyManager`.
- Live Family stays. Live `memberCount` / `maxMembers` / `availableSlots` stay. Live join / leave / fetch / requestLock stay.
- `DESIGN.md` locks leftover unused `FamilyManager.removeMember` stays deleted. Live Family `memberCount` / `join` stay.
- Retargeted `VerifyFamilyAccountabilityTrustContract` to pin leftover absence and live join / leave / fetch / requestLock.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `func removeMember` gone from app Swift on live. Live `joinFamilyByCode` / `leaveFamily` / `fetchFamilyGroup` / `requestLock` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Family join / remove-member on device. Cannot do that here.


## 2026-08-22 — Leftover unused TimeComponents.noon deleted

Hypothesis: **confirmed.** Live Schedule already uses `TimeComponents` hour/minute and DatePicker hourAndMinute. Live Guard already uses `lateNightStart` / `lateNightEnd`. Unused leftover `TimeComponents.noon` still compiled and had no app, widget, Device Monitor, test, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-noon` (`slice/leftover-noon`). Same leftover delete is on the live tree.
- Deleted leftover unused `TimeComponents.noon` from `RegretWindow.swift`.
- Live TimeComponents hour/minute stay. Live schedule time pickers stay. Live `lateNightStart` / `lateNightEnd` stay.
- `DESIGN.md` locks leftover unused `TimeComponents.noon` stays deleted.
- No pinning contract named the leftover; none retargeted.
- Did not touch live `TimeComponents.midnight` (unused leftover, other slice). Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update.

Verified: source inspection. Brace balance 0 on `RegretWindow.swift`. Python / rg string check: leftover `TimeComponents.noon` gone from app Swift on live and worktree. Live TimeComponents hour/minute stay. Live schedule DatePicker stays. Live `lateNightStart` / `lateNightEnd` stay. Widgets / Device Monitor / tests / contracts had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `TimeComponents.midnight` still compiles. No app callers found; left it. This slice was the unused noon static.
- Hardware Schedule / Guard time pickers. Cannot do that here.


## 2026-08-22 — Leftover unused existence-pinned icon tokens deleted

Hypothesis: **confirmed.** Live Sites / Settings / Premium already use `policy` / `openDomain` / `focusStart` / `devicePair` / `proofRun` / `setupHandoff` / Premium `safariPrepared`. Unused leftover Website `policyHistory` / `policyPending` / `policyFingerprint` / `pairedPolicyMatched` / `pairedPolicyPending` / `refreshPolicy` / `safariPrepared` / `setupWarning` and leftover unused Premium `startSetup` still compiled. Contracts froze the leftovers as existence pins even though Sites views did not call them.

Shipped:
- Deleted leftover unused Website `policyHistory` / `policyPending` / `policyFingerprint` / `pairedPolicyMatched` / `pairedPolicyPending` / `refreshPolicy` / `safariPrepared` / `setupWarning` and leftover unused Premium `startSetup`.
- Live Website `policy` / `openDomain` / `focusStart` / `devicePair` / `proofRun` / `restorePolicy` stay. Live Premium `setupHandoff` / `safariPrepared` stay. Live Settings `.refreshPolicy` action enum stays.
- Retargeted `VerifyWebsiteActionIconographyParityContract` / `VerifyPaidSyncIconVocabularyContract` / `VerifyPremiumSyncIconographyParityContract` off leftover existence pins onto live tokens and leftover absence.
- `DESIGN.md` locks leftover unused Website history/pending/fingerprint/paired-policy/refresh/safariPrepared/setupWarning tokens and leftover unused Premium `startSetup` stay deleted.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover token names gone from `ReFocusIconography.swift`. Live keepers present. Contracts pin absence. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — iPad Settings connected-devices detail no longer names Mac and iPhone

Hypothesis: **confirmed.** iPad Settings category row said "Review Mac and iPhone sync" without a catalog identity. That is a pair claim, not enforcement.

Shipped:
- Connected-devices detail is now "Review saved-site sync".
- `DESIGN.md` locks iPad Settings connected-devices detail does not name Mac and iPhone without a catalog identity.
- Yearly-plan / paywall sell copy stays.

Verified: source inspection. No pinning contract named the leftover pair phrase. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Remaining yearly-plan sell copy.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused AccessibilityHelpers deleted

Hypothesis: **confirmed.** Live social/accountability already uses Friends / Family / Mac social. Unused leftover `AccessibilityHelpers` still compiled as an empty type and had no app, widget, Device Monitor, or test caller — only a retirement contract sourced the leftover file.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype9` (`slice/leftover-dead-type-9`). Same leftover delete is on the live tree.
- Deleted leftover unused `AccessibilityHelpers` from `ReFocus/Core/Utilities/AccessibilityHelpers.swift`.
- Live Friends / Family / Mac social stay. Live `Logger` stays. Live VoiceOver stays native SwiftUI labels.
- `DESIGN.md` locks leftover unused `AccessibilityHelpers` stays deleted.
- Retargeted `VerifyCompetitiveSocialBackendRetirementContract` off leftover onto live Friends / Family / Mac social, and pins the leftover file gone.
- Did not touch live Settings eyebrow / launchReadiness / receipt history / Schedule footer / extraTargetTile / See plan / Notifications sheet / isMinimalModeEnabled / FocusPressButtonStyle / live Guard add/update.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `AccessibilityHelpers` gone from app Swift on live and worktree. Live Friends / Family / Mac social stay. Widgets / Device Monitor / tests had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `TimeComponents.noon` still compiles. No app callers found; left it. This slice was the unused type.
- Hardware VoiceOver / Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused config removeWindow deleted

Hypothesis: **confirmed.** Live Guard already uses `isProtectionActive` / `startPostSessionProtection` / `checkProtection`. Live window edit already uses `config.addWindow` / `updateWindow`. Unused leftover config `removeWindow` still compiled and had no app, widget, test, Device Monitor, or contract caller after manager wrapper delete.

Shipped:
- Isolated in `/workspace/refocus-wt-configremove` (`slice/leftover-config-remove`). Same leftover delete is on the live tree.
- Deleted leftover unused `RegretPreventionConfig.removeWindow` from `RegretWindow.swift`.
- Live Guard stays. Live `isProtectionActive` / `startPostSessionProtection` / `checkProtection` stay. Live window edit stays `config.addWindow` / `updateWindow`.
- `DESIGN.md` locks leftover unused config `removeWindow` stays deleted.
- No pinning contract named the leftover; none retargeted.
- Did not touch live `addWindow` / `updateWindow` / live Guard status.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover config `removeWindow` gone from app Swift on live and worktree. Live `isProtectionActive` / `startPostSessionProtection` / `checkProtection` stay. Live `config.addWindow` / `updateWindow` stay. Widgets / Device Monitor / tests / contracts had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Guard / Device Activity apply. Cannot do that here.


## 2026-08-22 — Leftover unused cancelPostSessionProtection / stopPeriodicCheck / addCustomWindow / toggleWindow / manager removeWindow deleted

Hypothesis: **confirmed.** Live Guard already uses `isProtectionActive` / `startPostSessionProtection` / `checkProtection`. Live window edit already uses `config.addWindow` / `updateWindow`. Unused leftover `cancelPostSessionProtection` / `stopPeriodicCheck` / `addCustomWindow` / `toggleWindow` / manager `removeWindow` still compiled and had no app, widget, test, Device Monitor, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-cancelguard` (`slice/leftover-cancel-guard`). Same leftover delete is on the live tree.
- Deleted leftover unused `cancelPostSessionProtection` / `stopPeriodicCheck` / `addCustomWindow` / `toggleWindow` / manager `removeWindow` from `RegretPreventionManager`.
- Live Guard stays. Live `isProtectionActive` / `startPostSessionProtection` / `checkProtection` stay. Live window edit stays `config.addWindow` / `updateWindow`.
- `DESIGN.md` locks leftover unused `cancelPostSessionProtection` / `stopPeriodicCheck` / `addCustomWindow` / `toggleWindow` / manager `removeWindow` stay deleted.
- No pinning contract named the leftover; none retargeted.
- Did not touch `addWebsiteLocal` / `persistAddedWebsiteLocal` (other slice: `/workspace/refocus-wt-addweblocal`).

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `cancelPostSessionProtection` / `stopPeriodicCheck` / `addCustomWindow` / `toggleWindow` / manager `removeWindow` gone from app Swift on live and worktree. Live `isProtectionActive` / `startPostSessionProtection` / `checkProtection` stay. Live `config.addWindow` / `updateWindow` stay. Widgets / Device Monitor / tests / contracts had no leftover app callers. Leftover unused `RegretPreventionView` already gone on live; removed from worktree so leftover name is gone. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused config `removeWindow` still compiles. No app callers after manager wrapper delete; left it. This slice was the unused manager wrappers.
- Hardware Guard / Device Activity apply. Cannot do that here.


## 2026-08-22 — Leftover unused addWebsiteLocal / persistAddedWebsiteLocal deleted

Hypothesis: **confirmed.** Live Sites add already uses `WebsiteSyncManager.addWebsite` / `persistAddedWebsite`. Unused leftover `addWebsiteLocal` / `persistAddedWebsiteLocal` still compiled and had no app, widget, test, or Device Monitor caller.

Shipped:
- Isolated in `/workspace/refocus-wt-addweblocal` (`slice/leftover-add-website-local`). Same leftover delete is on the live tree.
- Deleted leftover unused `addWebsiteLocal` / `persistAddedWebsiteLocal` from `WebsiteSyncManager`.
- Live Sites add stays `WebsiteSyncManager.addWebsite`. Live `persistAddedWebsite` stays.
- `DESIGN.md` locks leftover unused `addWebsiteLocal` / `persistAddedWebsiteLocal` stays deleted.
- Retargeted `VerifyWebsiteEmptyDomainGuardContract` off leftover onto live `persistAddedWebsite` / `addIntent` skipInvalid.
- Did not touch `cancelPostSessionProtection` / `stopPeriodicCheck` / `addCustomWindow` / `toggleWindow` / manager `removeWindow` (other slice: `/workspace/refocus-wt-cancelguard`).

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `addWebsiteLocal` / `persistAddedWebsiteLocal` gone from app Swift on live and worktree. Live `addWebsite` / `persistAddedWebsite` stay. Widgets / Device Monitor / tests / contracts had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `cancelPostSessionProtection` / `stopPeriodicCheck` / `addCustomWindow` / `toggleWindow` / manager `removeWindow` still compile. No app callers found; left them. This slice was the unused `addWebsiteLocal` pair.
- Hardware Sites add / Safari / Network Filter / Screen Time claim. Cannot do that here.


## 2026-08-22 — Leftover unused BypassResult / requestBypass deleted

Hypothesis: **confirmed.** Live Guard already uses `isProtectionActive` / `startPostSessionProtection` / `config.addWindow` / `updateWindow`. Unused leftover `BypassResult` / `requestBypass` still compiled and had no app, widget, test, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype8` (`slice/leftover-dead-type-8`). Same leftover delete is on the live tree.
- Deleted leftover unused `requestBypass` / `BypassResult` from `RegretPreventionManager`.
- Live Guard stays. Live `isProtectionActive` / `startPostSessionProtection` / `checkProtection` stay. Live window edit stays `config.addWindow` / `updateWindow`.
- `DESIGN.md` locks leftover unused `BypassResult` / `requestBypass` stays deleted.
- No pinning contract named the leftover; none retargeted.
- Did not touch `PremiumSessionAccessPolicy` (other slice: `/workspace/refocus-wt-deadtype7`).

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `BypassResult` / `requestBypass` gone from app Swift on live and worktree. Live `isProtectionActive` / `startPostSessionProtection` / `checkProtection` stay. Widgets / Device Monitor / tests / contracts had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `addWebsiteLocal` / `persistAddedWebsiteLocal` still compile. No app callers found; left them. This slice was the unused `BypassResult` type.
- Leftover unused `cancelPostSessionProtection` / `stopPeriodicCheck` / `addCustomWindow` / `toggleWindow` / manager `removeWindow` still compile. No app callers found; left them.
- Hardware Guard / Device Activity apply. Cannot do that here.



## 2026-08-22 — Leftover unused focusEndedScheduleStaysTitle / focusEndedScheduleStaysDetail deleted

Hypothesis: **confirmed.** Live session-end Mac union already uses `leftoverSessionApps` / `sessionContributionRemoved` / `sessionTargets`. Unused leftover `focusEndedScheduleStaysTitle` / `focusEndedScheduleStaysDetail` still compiled and had no app, widget, Device Monitor, or contract caller — title was test-only.

Shipped:
- Isolated in `/workspace/refocus-wt-endedstays` (`slice/leftover-ended-stays`). Same leftover delete is on the live tree.
- Deleted leftover unused `focusEndedScheduleStaysTitle` / `focusEndedScheduleStaysDetail` from `MacAppEnforcementUnionPlanner`.
- Live session-end Mac union stays `leftoverSessionApps` / `sessionContributionRemoved`. Live `compiled` / `shouldTerminate` / `sessionTargets` / `nonTimerTargets` stay.
- `DESIGN.md` locks leftover unused `focusEndedScheduleStaysTitle` / `focusEndedScheduleStaysDetail` stays deleted.
- Retargeted `MacAppEnforcementUnionPlannerTests.testSessionOnlyAppsMustLeaveWhenFocusEnds` off leftover title onto live `leftoverSessionApps` / `sessionContributionRemoved`. No pinning contract named the leftover.
- Did not touch `FamilyGroup.isFull` (other slice: `/workspace/refocus-wt-familyfull`).

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `focusEndedScheduleStaysTitle` / `focusEndedScheduleStaysDetail` gone from app Swift on live and worktree. Live `leftoverSessionApps` / `sessionContributionRemoved` / `compiled` / `shouldTerminate` stay. Widgets / Device Monitor / tests / contracts had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Mac terminate / schedule-still-active session-end on device. Cannot do that here.


## 2026-08-22 — Leftover unused FamilyGroup.isFull deleted

Hypothesis: **confirmed.** Live Family UI already uses `memberCount` / `maxMembers` / `availableSlots`. Live join already uses `memberCount >= maxMembers`. Unused leftover `FamilyGroup.isFull` still compiled and had no app, widget, test, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-familyfull` (`slice/leftover-family-full`). Same leftover delete is on the live tree.
- Deleted leftover unused `isFull` from `FamilyGroup`.
- Live Family stays. Live `memberCount` / `maxMembers` / `availableSlots` stay. Live join stays `memberCount >= maxMembers`.
- `DESIGN.md` locks leftover unused `FamilyGroup.isFull` stays deleted.
- No pinning contract named the leftover; none retargeted.
- Did not touch `focusEndedScheduleStaysTitle` / `focusEndedScheduleStaysDetail` (other slice: `/workspace/refocus-wt-endedstays`).

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `var isFull` / `.isFull` gone from app Swift on live and worktree. Live `memberCount` / `maxMembers` / `availableSlots` stay. Widgets / Device Monitor / tests / contracts had no leftover callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Family join / full-group on device. Cannot do that here.


## 2026-08-22 — Leftover unused PremiumSessionAccessPolicy deleted

Hypothesis: **confirmed.** Live strict start already uses `HowStrictPlanner` / `grantsPremiumAccess`. Unused leftover `PremiumSessionAccessPolicy` still compiled and had no app, widget, or contract caller — tests only.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype7` (`slice/leftover-dead-type-7`). Same leftover delete is on the live tree.
- Deleted leftover unused `PremiumSessionAccessPolicy` / `canStartStrictSession` / `canStopSession` from `PremiumEntitlementState.swift`.
- Live `PremiumEntitlementState.grantsPremiumAccess` stays. Live how-strict stays `HowStrictPlanner`. Live Focus / See plan stay. Live session stop is not entitlement-gated.
- `DESIGN.md` locks leftover unused `PremiumSessionAccessPolicy` stays deleted.
- Retargeted `PremiumEntitlementStateTests` off leftover onto live `HowStrictPlanner.selecting` / `grantsPremiumAccess`. No pinning contract named the leftover.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `PremiumSessionAccessPolicy` / `canStartStrictSession` / `canStopSession` gone from app Swift on live and worktree. Live `grantsPremiumAccess` / `HowStrictPlanner` stay. Widgets / Device Monitor / tests / contracts had no leftover app callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Premium / App Store / Locked start on device. Cannot do that here.


## 2026-08-22 — Leftover unused focusPress static convenience deleted

Hypothesis: **confirmed.** Live Focus already uses `FocusPressButtonStyle()` on idle and active. Unused leftover `focusPress` static convenience still compiled and had no app, widget, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype6` (`slice/leftover-dead-type-6`). Same leftover delete is on the live tree.
- Deleted leftover unused `focusPress` static convenience from `ButtonStyle` where `Self == FocusPressButtonStyle`.
- Live `FocusPressButtonStyle` type stays. Live Focus stays `.buttonStyle(FocusPressButtonStyle())`. Live primary / secondary button-style conveniences stay.
- `DESIGN.md` locks leftover unused `focusPress` static convenience stays deleted.
- No pinning contract named the leftover; none retargeted. `VerifyFocusHeroIconRepetitionContract` still pins the live type and `FocusPressButtonStyle()` call sites.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `static var focusPress` gone from app Swift on live and worktree. Live `struct FocusPressButtonStyle` / `.buttonStyle(FocusPressButtonStyle())` stay. Widgets / Device Monitor / tests / contracts had no leftover `.focusPress` callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Label scrape / press-feel on device. Cannot do that here.

## 2026-08-22 — Leftover unused unregisterAllSchedules / loadAllPayloads deleted

Hypothesis: **confirmed.** Live schedule enable / disable / check already use `registerAllSchedules` / `unregisterSchedule` / `updateSchedule`. Live Device Activity payloads already use `loadAllScheduleData` / `savePayloads`. Unused leftover `unregisterAllSchedules` / `loadAllPayloads` still compiled and had no app, widget, Device Activity, test, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-payloads` (`slice/leftover-payloads`). Same leftover delete is on the live tree.
- Deleted leftover unused `unregisterAllSchedules` / `loadAllPayloads` from `DeviceActivityScheduler`.
- Live schedule register / check / enable stay. Live `registerAllSchedules` / `unregisterSchedule` / `updateSchedule` stay. Live `loadAllScheduleData` / `savePayloads` / `clearAllSchedulePayloads` stay. Live Guard / timer Device Activity stay.
- `DESIGN.md` locks leftover unused `unregisterAllSchedules` / `loadAllPayloads` stays deleted.
- No pinning contract named the leftover; none retargeted. Account-change reset stays per-schedule `unregisterSchedule`.
- Did not touch `isMacAppBlockingEnabled` (other slice: `/workspace/refocus-wt-macblockingenabled`).

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `unregisterAllSchedules` / `loadAllPayloads` gone from app Swift on live and worktree. Live `registerAllSchedules` / `unregisterSchedule` / `updateSchedule` / `loadAllScheduleData` / `savePayloads` stay. Widgets / Device Monitor / tests / contracts had no leftover callers. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Screen Time / Device Activity / Safari claim. Cannot do that here.


## 2026-08-22 — Leftover unused isMacAppBlockingEnabled deleted

Hypothesis: **confirmed.** Live Mac terminate / picker / Accessibility already use `macAppBlocker.isEnabled` / `startBlocking` / `stopBlocking`. Unused leftover `isMacAppBlockingEnabled` still compiled and had no app, widget, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-macblockingenabled` (`slice/leftover-mac-blocking-enabled`). Same leftover delete is on the live tree.
- Deleted leftover unused `isMacAppBlockingEnabled` from `BlockEnforcementManager`.
- Live Mac terminate / picker / Accessibility stay. Live `macAppBlocker.isEnabled` / `startBlocking` / `stopBlocking` stay.
- `DESIGN.md` locks leftover unused `isMacAppBlockingEnabled` stays deleted.
- No pinning contract named the leftover; none retargeted.
- Did not touch `clearBlockedDomains` (other slice: `/workspace/refocus-wt-cleardomains`).

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `isMacAppBlockingEnabled` gone from app Swift on live and worktree. Live `macAppBlocker.isEnabled` / `startBlocking` / `stopBlocking` / `hasAccessibilityPermission` / `MacAppPickerSheet` / `addBlockedApp` / `terminateRunningApp` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `unregisterAllSchedules` / `loadAllPayloads` still compile. No app callers found; left them. This slice was the unused `isMacAppBlockingEnabled` wrapper.
- Hardware Mac app close / Accessibility grant. Cannot do that here.


## 2026-08-22 — Leftover unused clearBlockedDomains deleted

Hypothesis: **confirmed.** Live iOS filter paths already use `updateBlockedDomains`. Live Mac filter disable already uses `disableFilter` / `disableFilterAndWait`. Unused leftover `clearBlockedDomains` still compiled and had no app, widget, Network Extension, filter, schedule, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-cleardomains` (`slice/leftover-clear-domains`). Same leftover delete is on the live tree.
- Deleted leftover unused `clearBlockedDomains` from `SafariContentBlockerManager`.
- Live `updateBlockedDomains` stays. Live Mac `disableFilter` / `disableFilterAndWait` stay. Live schedule enable / disable stay.
- `DESIGN.md` locks leftover unused `clearBlockedDomains` stays deleted.
- No pinning contract named the leftover; none retargeted.
- Did not touch `isMacAppBlockingEnabled` (other slice: `/workspace/refocus-wt-macblockingenabled`).

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `clearBlockedDomains` gone from app Swift on live and worktree. Live `updateBlockedDomains` / `disableFilter` / `disableFilterAndWait` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `unregisterAllSchedules` / `loadAllPayloads` still compile. No app callers found; left them. This slice was the unused `clearBlockedDomains` helper.
- Hardware Safari / Network Filter / Screen Time claim. Cannot do that here.


## 2026-08-22 — Settings report and diagnostics pair copy is identity-gated

Hypothesis: **confirmed.** First-viewport command subtitle was gated. Unpaid sync-health summary, diagnostics recovery, and Premium-setup summary still named Mac and iPhone without a catalog identity.

Shipped:
- `syncHealthSummary` sign-in and saving lines go through `livePairDetail`.
- Unpaid diagnostics recovery title/detail go through `livePairTitle` / `livePairDetail`.
- Premium-setup summary sign-in line goes through `livePairDetail`.
- Yearly-plan sell copy stays.

Verified: source inspection. Brace balance 0. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Remaining yearly-plan sell copy.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused containsMatch deleted

Hypothesis: **confirmed.** Live host matching already uses `BlockedWebsite.matches` and `WebsiteDomainMatcher`. Unused leftover `containsMatch` still compiled and had no app, widget, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype5` (`slice/leftover-dead-type-5`). Same leftover delete is on the live tree.
- Deleted leftover unused `containsMatch` from `BlockedWebsite` collection extension.
- Live `matches` / `WebsiteDomainMatcher` stay. Live `domains` collection helper stays. Live Sites / Network Filter / Device Monitor matching stay.
- `DESIGN.md` locks leftover unused `containsMatch` stays deleted.
- No pinning contract named the leftover; none retargeted.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `containsMatch` gone from app Swift on live and worktree. Live `matches` / `WebsiteDomainMatcher` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `clearBlockedDomains` / `unregisterAllSchedules` / `loadAllPayloads` / `isMacAppBlockingEnabled` still compile. No app callers found; left them. This slice was the unused `containsMatch` helper.
- `focusPress` static convenience has no `.focusPress` caller, but live Focus uses `FocusPressButtonStyle()` directly. Left the live type.
- Hardware Safari / Network Filter / Screen Time claim. Cannot do that here.


## 2026-08-22 — Leftover unused Premium.websitePolicy icon token deleted

Hypothesis: **confirmed.** Live paywall uses `websitePolicyEmpty`. Unused leftover `Premium.websitePolicy` still compiled. Setup `websitePolicy` stays.

Shipped:
- Deleted unused leftover `ReFocusIconography.Premium.websitePolicy`.
- Live `websitePolicyEmpty` and Setup `websitePolicy` stay.

Verified: source inspection. Brace balance 0. Premium leftover gone. Keepers present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused fromRunningApplication deleted

Hypothesis: **confirmed.** Live Mac terminate / picker / Accessibility already construct `BlockedMacApp` via `init` and terminate `NSRunningApplication` directly. Unused leftover `fromRunningApplication` still compiled and had no app, widget, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-fromrunning` (`slice/leftover-from-running`). Same leftover delete is on the live tree.
- Deleted leftover unused `fromRunningApplication` from `BlockedMacApp`.
- Live Mac terminate / picker / Accessibility stay. Live `BlockedMacApp` init stays. Live `addBlockedApp` / `terminateRunningApp` stay.
- `DESIGN.md` locks leftover unused `fromRunningApplication` stays deleted.
- No pinning contract named the leftover; none retargeted.
- Did not touch `macScheduleMayListReasons` (other slice: `/workspace/refocus-wt-macreasons`).

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `fromRunningApplication` gone from app Swift on live and worktree. Live `BlockedMacApp` init / `addBlockedApp` / `terminateRunningApp` / `hasAccessibilityPermission` / `MacAppPickerSheet` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Mac app close / Accessibility grant. Cannot do that here.


## 2026-08-22 — Leftover unused Premium iosDevice / macDevice tokens deleted

Hypothesis: **confirmed.** Live device marks use LinkMark `.iphone` / `.mac` and Website `iosPolicy` / `macPolicy`. Unused leftover Premium `iosDevice` / `macDevice` still compiled.

Shipped:
- Deleted unused leftover `Premium.iosDevice` / `Premium.macDevice`.
- Retargeted native-device icon contract onto live `iosPolicy` / `macPolicy`.

Verified: source inspection. Brace balance 0. Leftover names gone. Keepers present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused macScheduleMayListReasons deleted

Hypothesis: **confirmed.** Live Mac schedule already uses `macNonTimerStoreSucceeded` / `mayClaimActive`. Unused leftover `macScheduleMayListReasons` still compiled and had no app, widget, or contract caller — tests only.

Shipped:
- Isolated in `/workspace/refocus-wt-macreasons` (`slice/leftover-mac-reasons`). Same leftover delete is on the live tree.
- Deleted leftover unused `macScheduleMayListReasons` from `ContextApplyHonestyPlanner`.
- Live Mac schedule stays `macNonTimerStoreSucceeded` / `mayClaimActive`. Live `macNonTimerMayListReasons` stays for guard / family / partner. Live shield publish stays.
- `DESIGN.md` locks leftover unused `macScheduleMayListReasons` stays deleted.
- Retargeted `ContextApplyHonestyPlannerTests` off leftover onto live `macNonTimerStoreSucceeded` / `mayClaimActive`. No pinning contract named the leftover.
- Did not touch `fromRunningApplication` (other slice: `/workspace/refocus-wt-fromrunning`).

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `macScheduleMayListReasons` gone from app Swift on live and worktree. Live `macNonTimerStoreSucceeded` / `macNonTimerMayListReasons` / `mayClaimActive` / `publishShieldReasons` / `publishScheduleReasons` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Screen Time / Safari / Mac terminator claim. Cannot do that here.


## 2026-08-22 — Leftover unused Premium.catalogWarning icon token deleted

Hypothesis: **confirmed.** Live warning chrome uses other tokens. Unused leftover `catalogWarning` still compiled.

Shipped:
- Deleted unused leftover `ReFocusIconography.Premium.catalogWarning`.

Verified: source inspection. Brace balance 0. Leftover name gone. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused Premium.deviceRegistered icon token deleted

Hypothesis: **confirmed.** Live device-add chrome uses `deviceAdd`. Unused leftover `deviceRegistered` still compiled.

Shipped:
- Deleted unused leftover `ReFocusIconography.Premium.deviceRegistered`.
- Live `deviceAdd` stays.

Verified: source inspection. Brace balance 0. Leftover name gone. Keeper present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused Premium.retry icon token deleted

Hypothesis: **confirmed.** Live retry chrome uses `syncRetry`. Unused leftover `Premium.retry` still compiled.

Shipped:
- Deleted unused leftover `ReFocusIconography.Premium.retry`.
- Live `syncRetry` stays.

Verified: source inspection. Brace balance 0. Leftover name gone. Keeper present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused liveBlockingReasons deleted

Hypothesis: **confirmed.** Live Blocks / Focus already use shield publish (`publishSessionReason` / `publishScheduleReasons`). Unused leftover `liveBlockingReasons` still compiled after unused `ActiveBlockingReasonsView` was deleted and had no app, widget, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-blockingreasons` (`slice/leftover-blocking-reasons`). Same leftover delete is on the live tree.
- Deleted leftover unused `liveBlockingReasons` / `liveBlockingReasonsWithoutPublish` from `BlockEnforcementManager`.
- Live shield publish stays. Live Focus stays `FocusIdleView` / `FocusActiveView`. Live Blocks stays.
- `DESIGN.md` locks leftover unused `liveBlockingReasons` stays deleted.
- No pinning contract named the leftover; none retargeted.
- Did not touch `FocusSession.isCompleted` / `successRate` / `formattedDate` (other slice: `/workspace/refocus-wt-sessionstats`).

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `liveBlockingReasons` gone from app Swift on live and worktree. Live `publishShieldReasons` / `publishSessionReason` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `macScheduleMayListReasons` still compiles; after this delete its only remaining callers are tests. Left it; this slice was the unused `liveBlockingReasons` reader.
- Hardware Screen Time / Safari / shield Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused FocusSession.isCompleted / successRate / formattedDate deleted

Hypothesis: **confirmed.** Live Activity / session review / Stats already use `wasCompleted`, `duration`, and `formattedDuration`. Unused leftover `FocusSession.isCompleted` / `successRate` / `formattedDate` still compiled and had no app, widget, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-sessionstats` (`slice/leftover-session-stats`). Same leftover delete is on the live tree.
- Deleted leftover unused `isCompleted` / `successRate` / `formattedDate` from `FocusSession`.
- Live `wasCompleted` / `duration` / `formattedDuration` stay. Live Activity / session review / Stats stay. Live persistence/sync fields stay.
- `DESIGN.md` locks leftover unused `FocusSession.isCompleted` / `successRate` / `formattedDate` stays deleted.
- No pinning contract named the leftover; none retargeted. `isCompletedStop` is a different TimerSync helper and stays.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `var isCompleted` / `var successRate` / `var formattedDate` gone from app Swift on live and worktree. Live `wasCompleted` / `duration` / `formattedDuration` stay in FocusSession, SessionReviewView, StatsView. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `liveBlockingReasons` is another slice: `/workspace/refocus-wt-blockingreasons`. Not touched here.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused Premium icon tokens deleted

Hypothesis: **confirmed.** Live Premium/Settings do not use leftover `deviceSwap` / `schedule` / `strictLock` / `focusHistory`. Those tokens still compiled.

Shipped:
- Deleted unused leftover Premium icon tokens with no app callers and no Tools pins.
- Live `startSetup` / `devicePair` / `cloudBoundary` stay.

Verified: source inspection. Brace balance 0. Leftover names gone. Keepers present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Existence-pinned leftover `startSetup` stays.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused Website icon tokens deleted

Hypothesis: **confirmed.** Live Website icon callers do not use leftover `cloudPolicy` / `localOnly` / `focusGated` / `presetAdded` / `checkedAt` / `domainCount` / `dismiss`. Those tokens still compiled.

Shipped:
- Deleted unused leftover Website icon tokens with no app callers and no Tools pins.
- Live `devicePair`, `policyHistory`, `policyPending`, `policyFingerprint`, and paired-policy tokens stay.

Verified: source inspection. Brace balance 0. Leftover names gone. Keepers present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Existence-pinned leftover `policyHistory` / `policyPending` / paired-policy tokens stay.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused hasActiveStrictSchedule deleted

Hypothesis: **confirmed.** Live Schedule already uses `isCurrentlyActive` and `mayEndOrDelete` for strict end/delete. Unused leftover `hasActiveStrictSchedule` still compiled as a wrapper and had no app, widget, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype4` (`slice/leftover-dead-type-4`). Same leftover delete is on the live tree.
- Deleted leftover unused `hasActiveStrictSchedule` from `ScheduleManager`.
- Live `isCurrentlyActive` / `mayEndOrDelete` stay. Live Schedule list, live idle Schedule footer, live how-strict stay.
- `DESIGN.md` locks leftover unused `hasActiveStrictSchedule` stays deleted.
- No pinning contract named the leftover; none retargeted.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `hasActiveStrictSchedule` gone from app Swift on live and worktree. Live `isCurrentlyActive` / `mayEndOrDelete` stay in ScheduleManager. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused Focus hero caption APIs deleted

Hypothesis: **confirmed.** Live Focus uses `FocusIdleView` / `FocusActiveView` and `mayClaimBlocked`. Unused leftover `timerCaption` / `activeProtectionLine` / `macStartBlockingPhrase` still compiled.

Shipped:
- Deleted leftover unused hero caption copy and helpers from `FocusHeroHonestyPlanner`.
- Live `mayClaimBlocked` and Safari/Mac-filter pipe helpers stay.
- Retargeted honesty tests and `VerifyFocusActiveBlockingTruthContract` off leftover captions and leftover Mac hero title/subtitle.

Verified: source inspection. Brace balance 0. Leftover caption APIs gone. Keepers present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Screen Time / Safari claim. Cannot do that here.

## 2026-08-22 — Leftover unused first-run Setup icon tokens deleted

Hypothesis: **confirmed.** Live Focus uses `FocusIdleView` / `FocusActiveView` and `mayClaimBlocked`. Unused leftover `timerCaption` / `activeProtectionLine` / `macStartBlockingPhrase` still compiled.

Shipped:
- Deleted leftover unused hero caption copy and helpers from `FocusHeroHonestyPlanner`.
- Live `mayClaimBlocked` and Safari/Mac-filter pipe helpers stay.
- Retargeted honesty tests and `VerifyFocusActiveBlockingTruthContract` off leftover captions.

Verified: source inspection. Brace balance 0. Leftover caption APIs gone. Keepers present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Screen Time / Safari claim. Cannot do that here.

## 2026-08-22 — Leftover unused first-run Setup icon tokens deleted

Hypothesis: **confirmed.** Live Setup callers are `localApps` only. Unused leftover first-run Setup symbols still compiled and contracts still pinned them onto ContentView.

Shipped:
- Collapsed `ReFocusIconography.Setup` to live `websitePolicy` / `localApps`.
- Deleted unused leftover policyPlan, paidSync, screenTime, safari, runtimeProof, platformProtection, and the other unused Setup tokens.
- Retargeted iconography contracts onto live `devicePair` / absence of leftover first-run symbols.
- Live app-grid fallback stays `Setup.localApps`.

Verified: source inspection. Brace balance 0. App Swift Setup callers are localApps only. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused macAppsSetupIsReady deleted

Hypothesis: **confirmed.** Live Mac apps setup already uses `hasAccessibilityPermission` / empty-list / picker directly. Unused leftover `macAppsSetupIsReady` still compiled as a header-ready wrapper and had no app, widget, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-macsetupready` (`slice/leftover-mac-setup-ready`). Same leftover delete is on the live tree.
- Deleted leftover unused `macAppsSetupIsReady` from `MacAppsView`.
- Live Mac apps list, live Accessibility row, live picker stay.
- `DESIGN.md` locks leftover unused `macAppsSetupIsReady` stays deleted.
- No pinning contract named the leftover; none retargeted.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `macAppsSetupIsReady` gone from app Swift on live and worktree. Live `macAppsHeader` / `appBlockingNotice` / `hasAccessibilityPermission` / `MacAppPickerSheet` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Mac app close / Accessibility grant. Cannot do that here.

## 2026-08-22 — Leftover unused defaultFocusDuration deleted

Hypothesis: **confirmed.** Live start already loads duration via `loadPreferredFocusDuration()` → `PreferredFocusDurationPlanner.resolved`. Unused leftover `defaultFocusDuration` still compiled on FocusSessionView and had no app, widget, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-defaultduration` (`slice/leftover-default-duration`). Same leftover delete is on the live tree.
- Deleted leftover unused `defaultFocusDuration` from `FocusSessionView`.
- Live `PreferredFocusDurationPlanner` / `loadPreferredFocusDuration` / `preferredFocusDurationKey` stay. Live FocusIdleView / FocusActiveView / live duration picker stay.
- `DESIGN.md` locks leftover unused `defaultFocusDuration` stays deleted.
- Retargeted `VerifyOneTapFocusStartContract` off leftover `defaultFocusDuration` onto live `PreferredFocusDurationPlanner.resolved`.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `defaultFocusDuration` gone from app Swift. Live `loadPreferredFocusDuration` / `PreferredFocusDurationPlanner` / `FocusIdleView` / `FocusActiveView` / `DurationPickerView` stay in FocusSessionView. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `macAppsSetupIsReady` is another slice: `/workspace/refocus-wt-macsetupready`. Not touched here.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Settings sync-health title refuses unknown/Notes both-device claims

Hypothesis: **confirmed.** Command subtitle was gated. Unpaid `syncHealthTitle` still returned "Saved sites on Mac and iPhone" without a catalog identity.

Shipped:
- Unpaid `syncHealthTitle` goes through `livePairTitle` with `pairDomains`.
- Live Settings layout not restyled.

Verified: source inspection. Brace balance 0. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Remaining diagnostics/report pair copy behind fold.
- Yearly-plan sell copy.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused hasLocalScheduleTargets deleted

Hypothesis: **confirmed.** Live Schedule row already uses `scheduleHasScreenTimeTargets` for icons and Screen Time tokens. Unused leftover `hasLocalScheduleTargets` still compiled as a wrapper (iOS → that live check, Mac → false) and had no app, widget, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype3` (`slice/leftover-dead-type-3`). Same leftover delete is on the live tree.
- Deleted leftover unused `hasLocalScheduleTargets` from `ScheduleListView`.
- Live `scheduleHasScreenTimeTargets` stays. Live Schedule list, live idle Schedule footer, live `statusPill`, live how-strict stay.
- `DESIGN.md` locks leftover unused `hasLocalScheduleTargets` stays deleted.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `hasLocalScheduleTargets` gone from app Swift. Live `scheduleHasScreenTimeTargets` stays in ScheduleListView. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `defaultFocusDuration` still compiles on FocusSessionView. No app caller. Left it; this slice was the unused Schedule wrapper.
- Leftover unused `macAppsSetupIsReady` still compiles on MacAppsView. No app caller. Left it.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused Device Activity monitor log writer deleted

Hypothesis: **confirmed.** After `getMonitorLogs` was deleted, the monitor extension still wrote `scheduleMonitorLogs` nobody read.

Shipped:
- Deleted unused leftover `logEvent` and its start/end call sites in `ScheduleMonitor`.
- Live schedule/guard/timer union apply and shield subtitle publish stay.

Verified: source inspection. Brace balance 0. `logEvent` gone. Keepers present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Device Activity apply. Cannot do that here.

## 2026-08-22 — Leftover unused Device Activity monitor log APIs deleted

Hypothesis: **confirmed.** Live schedule register/unregister already exists. Unused leftover `getMonitorLogs` / `clearMonitorLogs` still compiled and had no callers.

Shipped:
- Deleted unused leftover debug `getMonitorLogs()` and `clearMonitorLogs()`.
- Live schedule and regret-window Device Activity register/unregister stay.

Verified: source inspection. Brace balance 0. Leftover names gone. Keepers present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Device Activity apply. Cannot do that here.

## 2026-08-22 — Leftover unused notifySessionCompleted / acceptFriendRequest deleted

Hypothesis: **confirmed.** Live Friends send-by-username and remove. Live family feed posts from other paths. Unused leftover `notifySessionCompleted` and `acceptFriendRequest` still compiled and had no callers.

Shipped:
- Deleted unused leftover `FamilyManager.notifySessionCompleted`.
- Deleted unused leftover `SocialManager.acceptFriendRequest`.
- Live `removeFriend` / `sendFriendRequestByUsername` / family invite stay.

Verified: source inspection. Brace balance 0. Leftover names gone. Keepers present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover iOSBlockEnforcer / clearingOutcome / session-sync / completed-stop / Premium APIs deleted

Hypothesis: **confirmed.** Live apply/remove, deactivate, fetchAllSessions, reason: stops, and purchaseEmergencyExit already exist. These leftovers still compiled and had no app callers.

Shipped:
- Isolated in worktrees `…f0d966584319` through `…f1195c68f1c4`. Same leftovers deleted on the live tree.
- Deleted unused leftover iOSBlockEnforcer remove/applyHardMode/updateWebsites/tokenConversionFailed helpers. Live applyBlocks / removeAllBlocks / named stores stay.
- Deleted unused leftover `clearingOutcome` on Mac apps, Network Filter, and Safari.
- Deleted unused leftover FocusSessionSyncManager `saveSession` / range-fetch / average. Live `fetchAllSessions` stays.
- Deleted unused leftover `stopTimer(completed:)` / `stopLocalTimer(completed:)`. Live `reason:` stays.
- Deleted unused leftover `showManageSubscriptions` / `toggleStrictMode`. Live `setStrictMode` / restore / emergency exit stay.
- Retargeted stale stop/saveSession contracts onto `reason:` and `fetchSession`.

Verified: source inspection. Brace balance 0. Leftover names gone from those files. Keepers present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Screen Time / Network Filter / Safari apply. Cannot do that here.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused Blocks helpers protectionHeaderNeedsAttention / syncIcon / syncColor deleted

Hypothesis: **confirmed.** Live tree call sites of `protectionHeaderNeedsAttention` / `syncIcon` / `syncColor`: none. Live Blocks header is title + subtitle. Live syncCard mounts `ReFocusLinkMark` via `syncMarkTone`. Only `VerifyBlocksOpalCalmPlainRowsContract` pinned `syncColor` as a section bound.

Shipped:
- Isolated in `/workspace/refocus-wt-blocksheader` (`slice/leftover-blocks-header`). Same leftover delete is on the live tree.
- Deleted leftover unused `protectionHeaderNeedsAttention` / `syncIcon` / `syncColor` from BlocksOverviewView.
- Live Blocks list, live syncCard, live `syncMarkTone`, live receipt display stay.
- `DESIGN.md` locks leftover unused Blocks helpers stay deleted.
- Retargeted `VerifyBlocksOpalCalmPlainRowsContract` off leftover `syncColor` onto live `syncMarkTone`.
- Pinned leftover deletion and live header / syncCard keepers.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `protectionHeaderNeedsAttention` / `private var syncIcon` / `private var syncColor` gone from app Swift. Live `protectionHeaderCard` / `syncCard` / `syncMarkTone` / `hasProtectionTargets` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- `ThemeGradient.tertiaryHex` is another slice. Not touched here.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused ThemeGradient.tertiaryHex deleted

Hypothesis: **confirmed.** Live tree call sites of `ThemeGradient.tertiaryHex`: none. RichGradients / mode gradient wrappers were already gone. Unused leftover `tertiaryHex` still compiled on ThemeGradient. HEAD still called it from a FocusMode wrapper and ScheduleEditorView; live files no longer do.

Shipped:
- Isolated in `/workspace/refocus-wt-tertiaryhex` (`slice/leftover-tertiary-hex`). Same leftover delete is on the live tree.
- Deleted leftover unused `ThemeGradient.tertiaryHex` from `FocusMode.swift`.
- Copied live `FocusMode.swift` and `ScheduleEditorView.swift` into the worktree so HEAD callers are not left dangling.
- Live `ThemeGradient` stays. Live `primaryHex` / `secondaryHex` / `primaryColor` / `from(hex:)` stay.
- Blocks `protectionHeaderNeedsAttention` / `syncIcon` / `syncColor` not touched.
- `DESIGN.md` locks leftover unused `ThemeGradient.tertiaryHex` stays deleted.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `tertiaryHex` gone from app Swift on live and worktree. Live `primaryHex` / `secondaryHex` stay in FocusMode, FocusModesView, FocusModeSyncManager, ScheduleSyncManager. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused Blocks `protectionHeaderNeedsAttention` / `syncIcon` / `syncColor` stay. `syncColor` is still a contract section bound. Another slice: `/workspace/refocus-wt-blocksheader`.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused createMode deleted

Hypothesis: **confirmed.** Live Routines create already uses `FocusMode(...)` then `addMode`. Unused leftover `FocusModeManager.createMode` still compiled and had no app, widget, or contract caller.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype2` (`slice/leftover-dead-type-2`). Same leftover delete is on the live tree.
- Deleted leftover unused `createMode` from `FocusModeManager`.
- Live `addMode` stays. Live Focus Filter / shortcuts stay. Live ThemeGradient `primaryHex` / `secondaryHex` stay.
- `DESIGN.md` locks leftover unused `createMode` stays deleted.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `func createMode` gone from app Swift. Live `addMode` stays in FocusModeManager and FocusModesView. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `ThemeGradient.tertiaryHex` still compiles on the live tree after RichGradients / mode gradient wrappers were already gone. No app caller. Left it; this slice was the unused type factory.
- Leftover unused Blocks `protectionHeaderNeedsAttention` / `syncIcon` / `syncColor` stay. `syncColor` is still a contract section bound.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused SystemFocusManager deleted

Hypothesis: **confirmed.** After the Auto-block Settings section was deleted, `SystemFocusManager` had no remaining app callers. Focus Filter activate/deactivate already lives on App Intents and `BlockEnforcementManager`.

Shipped:
- Deleted leftover unused `SystemFocusManager.swift`.
- Live Focus Filter path stays `FocusFilterIntents` → `activateFocusFilterBlocking` / `deactivateFocusFilterBlocking`.

Verified: source inspection. File gone. No app Swift callers. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Focus Filter. Cannot do that here.

## 2026-08-22 — Leftover Auto-block with Focus setting deleted

Hypothesis: **confirmed.** Settings promised "Start blocking when system Focus activates." `shouldAutoBlock` had no callers and never started a session. A misleading state is worse than a missing feature.

Shipped:
- Unmounted and deleted leftover `focusSyncSection` (System Focus status, Auto-block toggle, automatic-blocking copy).
- Removed unused leftover `systemFocusManager` from Settings.
- Retargeted sentence-case Settings contract off leftover `Text("System Focus")`.
- Live App Intents / Focus Filter path stays on `SystemFocusManager`.
- Live Blocking settings stay.

Verified: source inspection. Brace balance 0. Auto-block / focusSyncSection / systemFocusManager gone from Settings. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Focus Filter auto-start. Cannot do that here.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover shouldAutoBlock / Live Activity helpers / pendingNotifications / receipt wrappers deleted

Hypothesis: **confirmed.** Live System Focus, Live Activity, notifications, and receipts already use other APIs. These leftovers still compiled and had no callers.

Shipped:
- Isolated in worktrees `…c836193a03f6` through `…c86721a4dfff`. Same leftovers deleted on the live tree.
- Deleted unused leftover `SystemFocusManager.shouldAutoBlock`. Live Focus Filter deactivate stays.
- Deleted unused leftover `hasActiveActivity` / `areLiveActivitiesEnabled` / public `endAllActivities` / `isLiveActivityActive`. Live start/update/end/reconcile stay.
- Dropped leftover unused `ObservableObject` on `LiveActivityManager`.
- Deleted unused leftover `pendingNotifications`. Streak milestone notification stays.
- Deleted unused leftover `EnforcementReceiptManager.activeSessionId` wrapper and writes-only `lastReceiptError`. Live publish path stays.

Verified: source inspection. Brace balance 0. Leftover names gone. Keepers present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused Settings helpers settingsStatusChip / syncProofStrip / syncHealthOverallIcon deleted

Hypothesis: **confirmed.** Live Settings command header is title, subtitle, and one next-step pill. Live tree call sites of `settingsStatusChip` / `syncProofStrip` / `syncHealthOverallIcon`: none. Only contracts pinned some as section bounds. Exclusive leftover proof-strip helpers only fed the unused strip. Unused leftover `syncHealthOverallColor` had no caller.

Shipped:
- Isolated in `/workspace/refocus-wt-settingschips` (`slice/leftover-settings-chips`). Same leftover delete is on the live tree.
- Deleted leftover unused `settingsStatusChip`, `syncProofStrip`, and `syncHealthOverallIcon` from SettingsView.
- Deleted exclusive leftover proof-strip helpers `syncProofMetric` / `proofDivider` / `pairedDeviceProofCount` / `latestSyncProofText` / `syncProofRecencyIcon` / `syncProofRecencyColor`.
- Deleted leftover unused `syncHealthOverallColor`.
- Live `latestSuccessfulSyncAt` stays for history and support reports. Live See plan / launchReadiness / Notifications sheet / pairing titles / eyebrow stay.
- `DESIGN.md` locks leftover unused Settings helpers stay deleted.
- Retargeted pinning contracts off leftover section bounds onto live `setupAccentColor` / `setupNeedsAttention`.
- Retargeted `VerifySettingsPolicySyncStatusContract` and `VerifySettingsNextStepFirstViewportContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python / rg string check: leftover `settingsStatusChip` / `syncProofStrip` / `syncHealthOverallIcon` / `syncHealthOverallColor` / exclusive proof-strip helpers gone from app Swift. Live `latestSuccessfulSyncAt` / See plan / launchReadiness / Notifications sheet / pairing titles / eyebrow stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `FocusSessionEndReason.naturalExpiry` is another slice. Not touched here.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused FocusSessionEndReason.naturalExpiry deleted

Hypothesis: **confirmed.** Live session end reason is `FocusSessionEndReason`. Live timer stop / expiry uses `.expired`. Unused leftover `static var naturalExpiry` still compiled and had no app, sync, widget, or test caller after the alias delete.

Shipped:
- Isolated in `/workspace/refocus-wt-naturalexpiry` (`slice/leftover-natural-expiry`). Same leftover delete is on the live tree.
- Deleted leftover unused `FocusSessionEndReason.naturalExpiry` spelling from `FocusSessionCommand`.
- Live `FocusSessionEndReason` stays. Live `.expired` / `.userEnded` / `.emergencyExit` stay. Live wire value `natural_expiry` stays on `.expired`. Live FocusSession / TimerSync / Mac Focus / iPhone Focus stay.
- `DESIGN.md` locks leftover unused `FocusSessionEndReason.naturalExpiry` stays deleted.
- Retargeted `FocusSessionCommandTests` name off leftover `naturalExpiry` onto `testOnlyExpiredRecordsCompletedFocus`.

Verified: source inspection. Brace balance 0. Python string check: leftover `naturalExpiry` gone from app Swift. Live `FocusSessionEndReason` stays in FocusSession, FocusSessionCommand, TimerSyncManager, FocusSessionRemoteClient, MacFocusView, FocusSessionView. Live `.expired` stays. Settings helpers `settingsStatusChip` / `syncProofStrip` / `syncHealthOverallIcon` not touched. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Unused Settings helpers (`settingsStatusChip` / `syncProofStrip` / `syncHealthOverallIcon`) stay. Contracts still pin some as section bounds. Not this leftover.
- Live See plan / launchReadiness / Notifications sheet / pairing titles / Schedule footer / extraTargetTile stay.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused updateWidgetData deleted

Hypothesis: **confirmed.** Live widget refresh already goes through `updateSessionState` and `updateStats`. Unused leftover `updateWidgetData` still compiled and had no callers.

Shipped:
- Deleted unused leftover `WidgetDataManager.updateWidgetData()`.
- Live `updateSessionState` / `updateStats` / `reloadWidgets` stay.

Verified: source inspection. Brace balance 0. No callers. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused FocusSessionCompletionReason deleted

Hypothesis: **confirmed.** Live session end reason is `FocusSessionEndReason`. Unused leftover `typealias FocusSessionCompletionReason` still compiled. Live tree call sites: none. Only `FocusSessionCommandTests` pinned the leftover alias via `naturalExpiry` / `userEnded` / `emergencyExit`.

Shipped:
- Isolated in `/workspace/refocus-wt-deadtype` (`slice/leftover-dead-type`). Same leftover delete is on the live tree.
- Deleted leftover unused `typealias FocusSessionCompletionReason` from `FocusSessionCommand`.
- Live `FocusSessionEndReason` stays. Live `recordsCompletedFocus` / timer stop / Mac Focus / iPhone Focus stay.
- `DESIGN.md` locks leftover unused `FocusSessionCompletionReason` stays deleted.
- Retargeted `FocusSessionCommandTests` off the leftover alias onto `FocusSessionEndReason.expired`.

Verified: source inspection. Brace balance 0. Python string check: leftover `FocusSessionCompletionReason` gone from app Swift. Live `FocusSessionEndReason` stays in FocusSession, FocusSessionCommand, TimerSyncManager, FocusSessionRemoteClient, MacFocusView, FocusSessionView. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Leftover unused `naturalExpiry` spelling still compiles on `FocusSessionEndReason`. No app caller after the alias delete. Left it; this slice was the unused type.
- Unused Settings helpers (`settingsStatusChip` / `syncProofStrip` / `syncHealthOverallIcon`) stay. Contracts still pin some as section bounds. Not this leftover.
- Live See plan / launchReadiness / Notifications sheet / pairing titles / Schedule footer / extraTargetTile stay.
- `showStreakWarnings` / LocalPreferencesManager not touched.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Unused leftover Hard Mode aliases, override products, lastSavedReview, Colors.error, partnership computeds deleted

Hypothesis: **confirmed.** Live emergency exit, Premium, session review, and trusted people already use other APIs. These leftovers still compiled and had no app callers.

Shipped:
- Isolated in worktrees `…eccfa4525162` through `…ed1c9a9e0ab3`. Same leftovers deleted on the live tree.
- Deleted unused leftover Hard Mode `emergencyExitPrice` / `canUseEmergencyExit` / `remainingExits` / `Date.startOfWeek`.
- Deleted unused leftover `formatFocusedTime` / `recordFeedback` / `isAvailable` / `message`.
- Deleted unused leftover `strictModeProductId` / override product IDs / `purchaseOverride()`. Live `purchaseEmergencyExit()` stays.
- Deleted unused leftover `lastSavedReview`.
- Deleted unused leftover `DesignSystem.Colors.error`. Live `destructive` stays.
- Deleted unused leftover partnership `isActive` / `isPending` / `requestTimeout`. Live `cooldown` stays.

Verified: source inspection. Brace balance 0. Python string check: leftover names gone. Keepers present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused showStreakWarnings deleted

Hypothesis: **confirmed.** Streak chrome was already deleted from Start. A prior slice kept `isMinimalModeEnabled` / `showStreakWarnings` as possibly live prefs. Live tree readers of `showStreakWarnings`: none. No Settings toggle. No Notifications sheet binding. No live poster. `enableMinimalMode` / `disableMinimalMode` had no callers; they only wrote the leftover pref. Live Settings still binds `isMinimalModeEnabled`. Live Focus still gates session review on `isMinimalModeEnabled`. Live streak milestone still posts from StatsManager.

Shipped:
- Isolated in `/workspace/refocus-wt-streakwarn` (`slice/leftover-streak-warn`). Same leftover delete is on the live tree.
- Deleted leftover unused `showStreakWarnings` from `LocalPreferencesManager`.
- Deleted leftover unused `enableMinimalMode` / `disableMinimalMode`. No live caller.
- Live `isMinimalModeEnabled` stays. Live `sendStreakMilestoneNotification` stays. Live Notifications sheet stays.
- `DESIGN.md` locks leftover unused `showStreakWarnings` stays deleted.
- Retargeted `VerifyCalmDefaultExperienceContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover `showStreakWarnings` / `enableMinimalMode` / `disableMinimalMode` / `StreakWarningBanner` gone from app Swift. Live `isMinimalModeEnabled` / `sendStreakMilestoneNotification` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Unused leftover `primarySyncActionTitle` / Settings pairing helpers stay on their slice.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused Settings section eyebrow / header kept (live)

Hypothesis: **rejected.** Older PROGRESS said Settings section headers / eyebrow still name the Mac and iPhone pair as a feature label. Live tree call sites: `connectedDevicesEyebrow` / `connectedDevicesEyebrowText` (`"Mac and iPhone"`) is mounted in both `connectedDevicesFriendlySummaryWide` and `connectedDevicesFriendlySummaryStacked`. `connectedDevicesPanel` mounts that summary from Settings `body` (connected-devices route) and from live `deviceSyncSection`. Live `deviceSyncSection` also mounts `.sectionHeader()` via `livePairTitle(claimedTitle: "Mac and iPhone")`. A leftover delete would drop displayed Settings pair chrome.

Shipped:
- Nothing deleted. Isolated in `/workspace/refocus-wt-eyebrow` (`slice/leftover-eyebrow`). Live Settings still mounts the eyebrow as product-capacity copy.
- Live See plan / launchReadiness / Notifications sheet / `connectedDevicesFriendlyTitle` / `connectedDevicesFriendlySubtitle` stay.
- `showStreakWarnings` / LocalPreferencesManager not touched.
- Settings not restyled.

Verified: source inspection only. Call sites: Settings `body` → `connectedDevicesPanel` / `deviceSyncSection` → `connectedDevicesFriendlySummary` → `connectedDevicesEyebrow`. Python string check: leftover unused Settings eyebrow helper (defined, not mounted) does not exist. Live `connectedDevicesEyebrow` / `Text(connectedDevicesEyebrowText)` / `return "Mac and iPhone"` stay. Live pairing titles stay. Brace balance not required: no edit. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Live Settings `connectedDevicesEyebrow` stays. Devices / Saved sites still mounts it.
- Live yearly-plan / paywall / sign-in a11y sell copy stays. Product-capacity labels, not leftover unused claims.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused AppWebsiteIdentity alias deleted

Hypothesis: **confirmed.** Live catalog is `BlockerIdentity`. Unused leftover `typealias AppWebsiteIdentity` still compiled in the app and Device Monitor copies.

Shipped:
- Deleted unused leftover `AppWebsiteIdentity` alias from both BlockerIdentity files.
- Catalog comment stays. Live identities stay `BlockerIdentity`.

Verified: source inspection. Brace balance 0. Alias gone. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused Hard Mode typealiases deleted

Hypothesis: **confirmed.** Live types are `StrictModeConfig`, `CommitmentTier`, `EmergencyExitStatus`. Unused leftover `HardModeConfig` / `DelayTier` / `EarlyEndResult` aliases still compiled.

Shipped:
- Deleted unused leftover `typealias HardModeConfig`, `DelayTier`, and `EarlyEndResult`.
- Live emergency exit and commitment tiers stay.

Verified: source inspection. Brace balance 0. Aliases gone from app Swift. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused Sites receipt recording / leftoverReceiptReadyTitle deleted

Hypothesis: **confirmed.** Live Sites is header, add, list, mismatch. Leftover receipt/history cards were already gone. Leftover Sites `recordWebsiteSyncReceipt` still wrote `WebsiteSyncManager` history nothing on Sites displays. Leftover unused Sites-local `syncRetryError` was already gone. Leftover `leftoverReceiptReadyTitle` / `currentWebsiteSyncReceiptStatusTitle` / `currentWebsiteSyncReceiptStatusDetail` / Sites-local `websitePolicyProofIsReady` only fed those leftover Sites recorders. Live tree consumers of persist stay: Blocks still records and shows retry error; Settings still reads history; `WebsiteSyncManager.recordWebsiteSyncReceipt` still uses `leftoverReceiptStatusTitle` / `leftoverReceiptStatusDetail`.

Shipped:
- Isolated in `/workspace/refocus-wt-receipt-dead` (`slice/leftover-receipt-dead`). Same leftover delete is on the live tree.
- Deleted leftover unused Sites `recordWebsiteSyncReceipt` and leftover unused receipt-status helpers from `WebsiteListView` and `MacWebsitesView`.
- Deleted leftover unused `leftoverReceiptReadyTitle`. Persist honesty `leftoverReceiptStatusTitle` / `leftoverReceiptStatusDetail` stay.
- Live `retryWebsiteSync` / `adoptCloudWebsitePolicy` stay. They no longer write leftover Sites receipts.
- Live mismatch share / More menu / `relativeDeviceDate` stay. Live Blocks `syncRetryError` stays. WebsiteSyncManager persist stays.
- `DESIGN.md` locks leftover unused Sites receipt recording / leftover unused leftoverReceiptReadyTitle stay deleted. Persist stays.
- Retargeted `VerifyWebsiteLatestSitesPlainActionContract`, `VerifyWebsiteListPlainSyncCopyContract`, `VerifyMacWebsiteRuntimeSigningPreflightContract`, and `VerifyWebsitesFixMacCopiesSetupHandoffContract` to pin the leftover deletion.
- Retargeted `BlockerIdentityHonestyPlannerTests` to drop leftover ReadyTitle asserts and keep persist StatusTitle / StatusDetail asserts.

Verified: source inspection. Brace balance 0. Python string check: leftover `recordWebsiteSyncReceipt` / `syncRetryError` / `leftoverReceiptReadyTitle` / `currentWebsiteSyncReceiptStatusTitle` gone from Sites app Swift. leftoverReceiptReadyTitle gone from app Swift. Persist `WebsiteSyncManager.recordWebsiteSyncReceipt` / history keys stay. Blocks still has `syncRetryError` + `recordWebsiteSyncReceipt` + `websiteSyncReceiptHistory.first`. Settings still reads history. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware Label scrape. Cannot do that here.
- Leftover mismatch share still names Mac and iPhone after catalog identity. Live share; not this leftover.
- Live Blocks receipt recording stays. It displays.
- Yearly-plan / paywall pair copy stay on their slice.


## 2026-08-22 — Unused leftover pendingInvites / isInviteExpired / reloadWidget(kind:) deleted

Hypothesis: **confirmed.** Invite create/accept leftovers were already deleted. `pendingInvites` / `isInviteExpired` still compiled with no callers. Widget refresh already reloads all timelines.

Shipped:
- Deleted unused leftover `AccountabilityManager.pendingInvites`.
- Deleted unused leftover `AccountabilityPartnership.isInviteExpired`.
- Deleted unused leftover `WidgetDataManager.reloadWidget(kind:)`. Live `reloadWidgets()` stays.

Verified: source inspection. Brace balance 0. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused primarySyncActionTitle / Settings pairing helpers deleted

Hypothesis: **confirmed.** Live tree call sites: none. Live Sync Sign-In mounts `primarySyncActionSection` → unpaid `premiumRequiredPanel` (`See yearly plan`) or `SyncAppleSignInButton`. Live Settings mounts `connectedDevicesFriendlyTitle` / `connectedDevicesFriendlySubtitle` and `otherDevicePairingDetail`. Unused leftover `primarySyncActionTitle` still compiled. Unused leftover Settings pairing helpers `connectedDevicesPanelSubtitle` / `claimedConnectedDevicesPanelSubtitle` / `websiteSyncPairingDetail` / `claimedWebsiteSyncPairingDetail` still compiled. Contracts still pinned `primarySyncActionTitle` and sliced `connectedDevicesPanelSubtitle`. No Mac+iPhone pair leftover.

Shipped:
- Isolated in `/workspace/refocus-wt-syncaction` (`slice/leftover-sync-action`). Same leftover delete is on the live tree.
- Deleted leftover unused `primarySyncActionTitle` from `SyncSignInView`.
- Deleted leftover unused Settings pairing helpers `connectedDevicesPanelSubtitle` / `claimedConnectedDevicesPanelSubtitle` / `websiteSyncPairingDetail` / `claimedWebsiteSyncPairingDetail`.
- Live See plan / PaywallValueStepList / sign-in panel / Notifications sheet / live launchReadiness stay. Live `premiumSetupNextStepTitle` / `premiumPaidWebsiteListText` stay on their slice.
- `DESIGN.md` locks leftover unused `primarySyncActionTitle` and leftover unused Settings pairing helpers stay deleted.
- Retargeted `VerifySyncSignInYearlyPlanHandoffContract`, `VerifyOpalCalmSimpleDeviceLanguageContract`, and `VerifyConnectedDevicesPlainSavedSitesChoiceContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover `primarySyncActionTitle` / `connectedDevicesPanelSubtitle` / `websiteSyncPairingDetail` gone from app Swift. Live See plan / sign-in panel / friendly title/subtitle / `otherDevicePairingDetail` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Live yearly-plan / paywall / sign-in a11y sell copy stays.
- `premiumSetupNextStepTitle` / `premiumPaidWebsiteListText` stay on their slice.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover unlock/accountability DTOs, freeze methods, review helpers, Hard Mode aliases, QA launch policy deleted

Hypothesis: **confirmed.** Live unlock, trusted people, Activity, session review, and emergency exit already use other types. These leftovers still compiled and had no app callers.

Shipped:
- Isolated in worktrees `…c033cdb74381` through `…c0894ede717c`. Same leftovers deleted on the live tree.
- Deleted unused leftover `DevicePushToken` / `PendingApprovalRequest` and unused UnlockRequest remaining-time helpers.
- Deleted unused leftover `PartnerInfo` / `AccountabilityInvite` / `createInvite` / `acceptInvite`. Family invites stay.
- Deleted unused leftover Stats freeze/goal methods. Freeze fields and weeklyGoal still persist.
- Deleted unused leftover `SessionReviewManager.clearReviews` / `topTags` / `recentReviews`.
- Deleted unused leftover Hard Mode `EmergencyExitRecord` alias and unused computed aliases.
- Deleted unused leftover `QALaunchRouteReleasePolicy` and its tautology test. Live DEBUG QA routes stay.
- Deleted unused leftover `AppTheme.error`.

Verified: source inspection. Brace balance 0. Python string check: leftover names gone from those files. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Accountability `pendingInvites` computed leftover remains.
- Hard Mode `shouldPromptForFeedback` leftover remains.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused premiumSetupNextStepTitle / premiumPaidWebsiteListText deleted

Hypothesis: **confirmed.** After leftover unused `connectedDeviceRealtimeProofDetail` was deleted, `premiumSetupNextStepTitle` / `premiumPaidWebsiteListText` still compiled in `PremiumPaywallView`. Live tree mounts: none. Live first-run / paywall still mounts `premiumSetupTitle` and `premiumSetupNextActionTitle`. Live report still uses `premiumSetupNextStepDetail`. Live See plan / `PaywallValueStepList` / sign-in `premiumRequiredPanel` / menu-bar `ReFocusSyncPresence` stay. These leftovers are not yearly-plan pair copy.

Shipped:
- Isolated in `/workspace/refocus-wt-premiumsetup` (`slice/leftover-premium-setup`). Same leftover delete is on the live tree.
- Deleted leftover unused `premiumSetupNextStepTitle` and `premiumPaidWebsiteListText` from `PremiumPaywallView`.
- Live `premiumSetupTitle` / `premiumSetupNextActionTitle` / `premiumSetupNextStepDetail` stay. Live See plan / `PaywallValueStepList` / sign-in panel / menu-bar sign-in stay.
- `DESIGN.md` locks leftover unused `premiumSetupNextStepTitle` / `premiumPaidWebsiteListText` stay deleted.
- Retargeted `VerifyPremiumPaywallValueContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover `premiumSetupNextStepTitle` / `premiumPaidWebsiteListText` / `Set up first focus` gone from app Swift. Live setup titles / See plan / paywall value list / sign-in panel / menu-bar sign-in a11y stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Unused leftover `primarySyncActionTitle` stays. Contracts still pin it.
- Unused leftover Settings pairing helpers (`connectedDevicesPanelSubtitle` / `websiteSyncPairingDetail`) stay. Not this leftover.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused ScheduleEndedView / resume / skip / break helpers deleted

Hypothesis: **confirmed.** After leftover unused `endScheduleEarly()` was deleted, nothing wrote `endedSchedule`. Live tree writers: none. Live tree mounts: Mac Focus still bound a sheet to `scheduleManager.endedSchedule` and still compiled `ScheduleEndedView`. That sheet could never present. `resumeSchedule` / `clearEndedSchedule` / `startBreak` were only called from that dead sheet. Skip state (`skippedScheduleId` / `skipExpiresAt` / `isScheduleSkipped`) had no writer — only nil clears and a dead `checkActiveSchedule` filter. `isOnBreak` was only set by leftover `startBreak`. Live Schedule is still `ScheduleListView` from Start. Live leave-early is still `showingEndDelay`. Live Schedule delete is still `mayEndOrDelete`.

Shipped:
- Isolated in `/workspace/refocus-wt-endedview` (`slice/leftover-ended-view`). Same leftover delete is on the live tree.
- Deleted leftover unused `ScheduleEndedView` and its Mac Focus `endedSchedule` sheet.
- Deleted leftover unused `endedSchedule` / `resumeSchedule` / `clearEndedSchedule`.
- Deleted leftover unused skip helpers (`isScheduleSkipped` / `skippedSchedule` / `skipRemainingTime` / `clearSkip` / `skippedScheduleId` / `skipExpiresAt`) and the dead skip filter in `checkActiveScheduleAndWait`.
- Deleted leftover unused break helpers (`startBreak` / `endBreak` / `cancelBreak` / `isOnBreak` / `breakRemainingTime` / `breakSchedule` / `breakDuration` / `breakTask` / `breakEndTime`).
- Live `mayEndOrDelete` stays. Live `showingEndDelay` stays on iPhone, Mac Focus, and Mac menu bar. Live idle Schedule footer / `showingScheduleList` stay.
- `DESIGN.md` locks leftover unused `ScheduleEndedView` / `resumeSchedule` / skip helpers / break helpers stay deleted.
- Retargeted `VerifyScheduleEnforcementContract`, `VerifyMacFocusScheduleDashboardContract`, and `VerifyNoGreenBrandLeakContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover `ScheduleEndedView` / `resumeSchedule` / `endedSchedule` / `startBreak` / `isOnBreak` / `isScheduleSkipped` gone from app Swift. Live `mayEndOrDelete` / `showingEndDelay` / `ScheduleListView` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Idle Schedule footer stays. It is the iPhone/Mac door to Schedule.
- NotificationManager cancel helpers and yearly-plan/paywall pair copy stay on their slices.
- Hardware Label scrape. Cannot do that here.



## 2026-08-22 — Leftover unused Settings Reminders toggle / showDailyReminders deleted

Hypothesis: **confirmed.** After the unused session-reminder poster and cancel helpers were deleted, Settings Reminders still compiled as live Settings chrome. The toggle only wrote `showDailyReminders` and requested authorization. Live tree readers that post a reminder: none. No app caller scheduled an upcoming-session nudge from that pref.

Shipped:
- Isolated in `/workspace/refocus-wt-reminders` (`slice/leftover-reminders`). Same leftover delete is on the live tree.
- Deleted leftover unused Settings Reminders toggle / `remindersPreferenceCard` / `reminderToggleBinding` / `showDailyReminders`.
- Live `NotificationsSettingsSheet` stays (alert permission + focus alerts). Live `notifyLockRequest` / `notifyLockExpired` / `sendStreakMilestoneNotification` stay. Live Mac terminate `showBlockedNotification` stays.
- `DESIGN.md` locks leftover unused Settings Reminders toggle / `showDailyReminders` stay deleted.

Verified: source inspection. Brace balance 0. Python string check: leftover `showDailyReminders` / `remindersPreferenceCard` / `reminderToggleBinding` / `Upcoming schedule nudges` gone from app Swift. Live request / ended / streak titles and Notifications sheet stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Yearly-plan / paywall pair copy stay on their slice.
- `ScheduleEndedView` / `resumeSchedule` stay on their slice.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused yearly-plan pair helper deleted

Hypothesis: **confirmed for unused leftover; live sell copy kept.** Older notes left yearly-plan / paywall / sign-in a11y copy that still names Mac and iPhone as product capacity. Live tree mounts: Settings See plan (`Yearly plan for Mac and iPhone` / `See plan for saved sites on Mac and iPhone`), Settings account identity (`Sign in for Mac and iPhone`), Settings empty sync history and QA See plan a11y, paywall header / trust timeline / catalog / `PaywallValueStepList` / yearly product row, sign-in `premiumRequiredPanel` (`Sites on Mac and iPhone.`), Mac menu bar `ReFocusSyncPresence` (`Sign in once for Mac and iPhone`). Unused leftover `connectedDeviceRealtimeProofDetail` still compiled `Yearly plan keeps sites on Mac and iPhone.` Nothing mounted it.

Shipped:
- Isolated in `/workspace/refocus-wt-yearlypair` (`slice/leftover-yearly-pair`). Same leftover delete is on the live tree.
- Deleted leftover unused `connectedDeviceRealtimeProofDetail` from `SettingsView`.
- Live yearly-plan / paywall / sign-in a11y sell copy stays. Paywall was not restyled.
- `DESIGN.md` locks leftover unused `connectedDeviceRealtimeProofDetail` stays deleted.
- Retargeted `VerifyOpalCalmNoGenericUpgradeCopyContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover `connectedDeviceRealtimeProofDetail` / `Yearly plan keeps sites on Mac and iPhone.` gone from app Swift. Live See plan / paywall value list / sign-in panel / menu-bar sign-in a11y stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Live yearly-plan / paywall / sign-in a11y sell copy stays. Product-capacity labels, not leftover unused claims.
- Unused leftover `primarySyncActionTitle` / `premiumSetupNextStepTitle` / `premiumPaidWebsiteListText` stay. They do not name Mac and iPhone as a pair. Contracts still pin `primarySyncActionTitle`.
- Unused leftover Settings pairing helpers (`connectedDevicesPanelSubtitle` / `websiteSyncPairingDetail`) stay. Not yearly-plan / paywall / sign-in a11y leftover.
- `endScheduleEarly` and family/streak notification copy stay on their slices.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused NotificationManager cancel helpers deleted

Hypothesis: **confirmed.** After the unused family approved / joined / session-reminder helpers were deleted, `cancelAllNotifications` / `cancelNotification` still compiled. Live tree call sites: none. Settings Reminders / `showDailyReminders` is live Settings chrome and does not call them. Live posters stay on `notifyLockRequest` / `notifyLockExpired` / `sendStreakMilestoneNotification`. Mac terminate stays `showBlockedNotification`.

Shipped:
- Isolated in `/workspace/refocus-wt-notifcancel` (`slice/leftover-notif-cancel`). Same leftover delete is on the live tree.
- Deleted leftover unused `cancelAllNotifications` and `cancelNotification` from `NotificationManager`.
- Live `notifyLockRequest` / `notifyLockExpired` / `sendStreakMilestoneNotification` stay. Live Mac terminate `showBlockedNotification` stays.
- Settings Reminders toggle / `showDailyReminders` stay. They never called the leftover cancel helpers.
- `DESIGN.md` locks leftover unused `cancelAllNotifications` / `cancelNotification` stay deleted.

Verified: source inspection. Brace balance 0. Python string check: leftover `cancelAllNotifications` / `cancelNotification` gone from app Swift. Live request / ended / streak titles and Settings Reminders stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Settings Reminders toggle / `showDailyReminders` stay. Live Settings chrome; the unused session-reminder helper was already gone.
- Yearly-plan / paywall pair copy stay on their slice.
- Hardware Label scrape. Cannot do that here.



## 2026-08-22 — Leftover unused endScheduleEarly() deleted

Hypothesis: **confirmed.** Live Schedule is `ScheduleListView` from Start. Live leave-early is `showingEndDelay` / `EndSessionDelayView` for the timer. Live Schedule delete uses `mayEndOrDelete`. After the leftover unused Mac end-schedule delay sheet delete, `endScheduleEarly()` had no UI, shortcut, widget, notification, test, or other-manager caller. Only contracts pinned the method and its leftover `"Stopped early"` write.

Shipped:
- Isolated in `/workspace/refocus-wt-endearly` (`slice/leftover-end-early`). Same leftover method deleted on the live tree.
- Deleted leftover unused `endScheduleEarly()` from `ScheduleManager`.
- Live `mayEndOrDelete` stays. Live `showingEndDelay` stays on iPhone, Mac Focus, and Mac menu bar. Live idle Schedule footer / `showingScheduleList` stay.
- Live `resumeSchedule` / `ScheduleEndedView` / skip helpers stay. They are not this leftover method.
- `DESIGN.md` locks leftover unused `endScheduleEarly()` stays deleted.
- Retargeted `VerifyScheduleEnforcementContract` and `VerifyScheduleProofReceiptContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover `func endScheduleEarly()` gone from app Swift. Live `mayEndOrDelete` / `showingEndDelay` / `ScheduleListView` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- `ScheduleEndedView` / `resumeSchedule` / skip helpers still compile. Nothing sets `endedSchedule` after the leftover method delete. Left them; this slice was the unused method.
- Idle Schedule footer stays. It is the iPhone/Mac door to Schedule.
- Settings `premiumSection` and first-run/picker cancel-leak stay on their slices.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused family lock approved / member-joined / session-reminder notification copy deleted

Hypothesis: **confirmed for unused leftover; live posters kept.** Older notify2 note said family lock / streak / session-reminder notification copy still compiles and does not claim a block. Live tree call sites: FamilyManager still posts Focus Lock Request; BlockEnforcementManager still posts Focus Lock Ended; StatsManager still posts Streak Milestone. No app caller posted Focus Lock Approved, New Family Member, or Upcoming Focus Session.

Shipped:
- Isolated in `/workspace/refocus-wt-notifcopy` (`slice/leftover-notif-copy`). Same leftover delete is on the live tree.
- Deleted leftover unused `notifyLockApproved`, `notifyMemberJoined`, and `scheduleSessionReminder`.
- Deleted leftover unused categories `familyLockApproved` / `familyMemberJoined` / `sessionReminder` / `streakWarning` and leftover unused actions `startSession` / `viewFamily`. Session reminder category registration died with the unused helper.
- Live `notifyLockRequest` / `notifyLockExpired` / `sendStreakMilestoneNotification` stay. Live Mac terminate `showBlockedNotification` stays.
- `DESIGN.md` locks leftover unused approved / member-joined / session-reminder notification copy stays deleted.

Verified: source inspection. Brace balance 0. Python string check: leftover `notifyLockApproved` / `notifyMemberJoined` / `scheduleSessionReminder` / `Upcoming Focus Session` gone from app Swift. Live request / ended / streak titles stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Settings Reminders toggle / `showDailyReminders` stay. The unused session-reminder helper was the only poster; the toggle is live Settings chrome.
- Unused `cancelAllNotifications` / `cancelNotification` stay. Generic cleanup, not this copy.
- `endScheduleEarly` and the blocking-test row stay on their slices.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused iPad Open in ReFocus sheet kept (live)

Hypothesis: **rejected.** Older notes (2026-08-18 / 2026-08-21) said a leftover iPad Open in ReFocus sheet still compiles. There is no in-app sheet. The leftover is iOS' system `Open in "ReFocus"?` confirmation for custom-scheme URLs.

Shipped:
- Nothing deleted. Isolated in `/workspace/refocus-wt-ipadsheet` (`slice/leftover-ipad-sheet`). A leftover delete would drop live widget / Live Activity / Control Center `refocus://` open-in.
- App Swift has no `Open in ReFocus` string, no `OpenInReFocus` type, and no leftover iPad Open-in sheet helper.
- iPad rails stay on the navigation bus: `IPadFocusWorkspace` / `IPadFocusSessionContext`, `IPadBlocksWorkspace`, `IPadActivityWorkspace`, `IPadSettingsWorkspace`. They do not open `refocus://`.
- Live share/open-in still uses `refocus://` from widgets, Live Activity, and Control Center. `ReFocusApp.handleDeepLink` / `.onOpenURL` stay. `ContentView` QA launch stays `ReFocusQALaunchRoute` / `qaInlineModal` and does not open custom-scheme URLs.
- `VerifyQALaunchRoutingContract` still forbids `UIApplication.shared.open(URL(string: "refocus://`.

Verified: source inspection only. Call sites: Live Activity / widget / Control Center `refocus://` Links; `ReFocusApp.onOpenURL` → `handleDeepLink`; iPad workspaces post `refocusNavigationRequest`. Python string check: leftover `Open in ReFocus` / `OpenInReFocus` / `showingOpenIn` gone from app Swift. Live `refocus://` stays on widget and Live Activity surfaces. Brace balance not required: no edit. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- The system `Open in "ReFocus"?` sheet stays. It is iOS, not unused leftover.
- Live `refocus://` handlers stay. Widgets, Live Activity, and Control Center still use them.
- Idle Schedule footer stays. It is the iPhone/Mac door to Schedule.
- `ScheduleManager.endScheduleEarly` and family/streak notification copy stay on their slices.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused user-stats XP accessors deleted

Hypothesis: **confirmed.** Activity UI already has no XP. `UserStatsSyncManager` still exposed `totalXP` / `currentLevel` / `xpToNextLevel` / `levelProgress` to callers.

Shipped:
- Deleted leftover unused XP accessors on `UserStatsSyncManager`.
- Streak, focus-time, and session accessors stay.
- Legacy `user_stats.total_xp` / `current_level` still decode on the storage model.

Verified: source inspection. Brace balance 0. No app callers of the deleted accessors. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Family member payload still has a level field for storage compatibility.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused brand icon styles deleted

Hypothesis: **confirmed.** Live mounts are `ReFocusBrandIcon(size:)` only. Unused leftover `.sync` / `.protection` / `.proof` still compiled.

Shipped:
- Collapsed `ReFocusBrandIcon` to the live timer mark. Leftover Style enum gone.
- Retargeted `VerifyIconographyPolishContract` off leftover proof/protection styles.

Verified: source inspection. Brace balance 0. Live menu bar and Settings still mount size-only icons. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused blocking-test row kept (live)

Hypothesis: **rejected.** Older PROGRESS said an unused leftover blocking-test row still compiles and still says Mac and iPhone. That leftover was the Sites `websiteBlockingTestRow`. Live Sites already deleted it. The remaining `Text("Blocking test")` is live Settings launch readiness, not unused leftover.

Shipped:
- Nothing deleted. Isolated in `/workspace/refocus-wt-blockingtest` (`slice/leftover-blocking-test`). Live Settings still mounts the row, so a leftover delete would drop displayed Devices readiness.
- Sites `websiteBlockingTestRow` / `websiteBlockingTestTitle` / `runWebsiteBlockingTestPrimaryAction` stay gone. `WebsiteListView` and `MacWebsitesView` have no leftover test-row helpers. `DESIGN.md` already locks that leftover Sites row stays deleted.
- Live Settings still mounts `launchReadinessSection` titled `Blocking test` from `settingsEssentialsSection` → `syncHealthDetailsSection` (Devices disclosure). Live pair copy and live honesty planners stay.
- Blocks / Blocks workspace do not remount a leftover test row.

Verified: source inspection only. Call sites: Settings `body` → `settingsEssentialsSection` → `syncHealthDetailsSection` → `launchReadinessSection`. Python string check: leftover `websiteBlockingTestRow` gone from app Swift. Live `Text("Blocking test")` stays in Settings. Brace balance not required: no edit. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Live Settings `launchReadinessSection` stays. Devices still mounts it.
- Idle Schedule footer stays. It is the iPhone/Mac door to Schedule.
- First-run/picker cancel-leak and `ScheduleManager.endScheduleEarly` stay on their slices.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover SocialMetric / Stats helpers / Log.debug / DesignSystem tokens / AppSelection tokens / Kind.devices / AppTheme aliases deleted

Hypothesis: **confirmed.** Live Friends, Activity, logging, and iconography already use other types. These leftovers still compiled and had no app callers.

Shipped:
- Isolated in worktrees `…baa33d1925d8` through `…33fe7c58df11`. Same leftovers deleted on the live tree.
- Deleted unused leftover `SocialMetric`. Live `SocialMetricPill` stays.
- Deleted unused leftover Stats helpers (`isStreakAtRisk`, `hoursRemainingToProtectStreak`, `thisMonthSessions`, `averageSessionLength`, `estimatedTimeSaved`, `weeklyGoalProgress`).
- Deleted unused leftover `Log.Sync/Blocking/Auth/Schedule.debug`. LiveActivity.debug stays.
- Deleted unused leftover `DesignSystem.Animation.smooth` and `Spacing.section`.
- Deleted unused leftover AppSelection tokens; live `removeTarget` stays.
- Deleted unused leftover `ReFocusLinkMark.Kind.devices`. `.iphone` / `.mac` / `.websiteList` stay.
- Deleted unused leftover AppTheme aliases. Live aliases stay.
- Retargeted iconography / app-selection contracts off the leftover tokens.

Verified: source inspection. Brace balance 0. Python string check: leftover names gone from app Swift. No device run. No xcodebuild. No Jason Mac.

Deferred:
- `ReFocusBrandIcon.Style` leftover `.sync/.protection/.proof` stay because stale contracts still mention them.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover cancel leak already closed

Hypothesis: **rejected.** The leftover token-probe persist-on-cancel is already closed in the live tree. The 2026-08-21 gate is still the live path.

Shipped:
- Nothing deleted. Isolated in `/workspace/refocus-wt-cancelleak` (`slice/leftover-cancel-leak`). No persist-on-cancel leftover remained to remove.
- Live Label reads stage titles only while the picker is open. `applyTokenIdentityProbe` is not called on Apps, first-run, mode, Quick Block, or schedule surfaces.
- Apps / first-run use `.persistGlobalHosts` and persist or discard hosts only after dismiss. Same opened token signature is Cancel and drops unsaved probe hosts. A new set is a committed pick.
- Mode / Quick Block / schedule editors use `.stageTitlesOnly`. Editor Cancel / dismiss does not call Save persist. Catalog hosts still attach only from live Save.
- `updateAppSelection` still saves tokens only. Live Save / Start Focus / schedule enable paths were not changed.

Verified: source inspection. Brace balance 0 on picker / first-run / token-probe persist files. Python string check: Apps and first-run `.persistGlobalHosts`; editors `.stageTitlesOnly`; no live `applyTokenIdentityProbe` on those surfaces; `updateAppSelection` does not call `syncKnownIdentitiesFromScreenTimeSelection`; gate returns while `pickerIsPresented`. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Hardware FamilyActivityPicker Cancel vs Done binding order. Cannot do that here.
- Hardware Label scrape. Unread / localized titles still attach nothing. Cannot do that here.
- Live Save / Start Focus / schedule enable stay.

## 2026-08-22 — Leftover unused premiumSection wrapper deleted

Hypothesis: **confirmed.** Live Settings first viewport already has one plan action in `calmAccountEssentialsStack` (See plan or Manage subscription). About already mounts `premiumSubscriptionControlPanel`. QA premium route still mounts `premiumAccountRouteSection`. Unused leftover `premiumSection` wrapper still compiled and had no live caller. Only contracts pinned the name.

Shipped:
- Isolated in `/workspace/refocus-wt-premiumsection` (`slice/leftover-premium-section`). Same leftover wrapper deleted on the live tree.
- Deleted leftover unused `premiumSection` from `SettingsView`.
- Live See plan / Manage subscription stay. Live About billing disclosure stays. Live paywall value list stays. QA premium route stays.
- `DESIGN.md` locks leftover unused `premiumSection` wrapper stays deleted.
- Retargeted `VerifySettingsUtilityFirstViewportContract`, `VerifySingleFirstActionViewportContract`, and `VerifySettingsNextStepFirstViewportContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover `private var premiumSection` gone from app Swift. Live plan action and About billing panel stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- QA `premiumAccountRouteSection` stays. It is the dedicated premium route, not unused leftover.
- Live `premiumSubscriptionControlPanel` stays. About and the QA route still mount it.
- Idle Schedule footer stays. It is the iPhone/Mac door to Schedule.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused end-schedule delay sheet deleted

Hypothesis: **confirmed.** Live Schedule is `ScheduleListView` from Start. Live leave-early is `showingEndDelay` / `EndSessionDelayView` for the timer. Mac Focus still compiled an unused `showingEndScheduleDelay` sheet. Nothing set it true. iOS never remounted it. Live Schedule delete uses `mayEndOrDelete`, not that delay sheet.

Shipped:
- Isolated in `/workspace/refocus-wt-enddelay` (`slice/leftover-end-delay`). Same leftover sheet deleted on the live tree.
- Deleted leftover unused `showingEndScheduleDelay` state and sheet from `MacFocusView`.
- Deleted leftover unused `LeaveEarlyConfirmationKind.schedule` and its preview. Live `EndSessionDelayView` stays `.session`.
- Live `showingEndDelay` stays on iPhone, Mac Focus, and Mac menu bar. Live idle Schedule footer / `showingScheduleList` stay.
- Live `extraTargetTile`, live how-strict, live mode save, and live receipt-history writes stay.
- `endScheduleEarly()` stays on `ScheduleManager`. The contract still pins the method. It is not a sheet helper.
- `DESIGN.md` locks leftover unused end-schedule delay sheet stays deleted.
- Retargeted `VerifyMacFocusScheduleDashboardContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover `showingEndScheduleDelay` gone from app Swift. Live `showingEndDelay` / `ScheduleListView` / `kind: .session` stay. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- `endScheduleEarly()` still compiles. No UI caller after the sheet delete. Left it; the contract pins the manager method.
- Idle Schedule footer stays. It is the iPhone/Mac door to Schedule.
- Settings `premiumSection` and first-run/picker cancel-leak stay on their slices.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Duplicate Sign out panel deleted

Hypothesis: **confirmed.** Live essentials already have one Sign out tap. Unused leftover `signOutPanel` still compiled and remounted the same action lower in Account.

Shipped:
- Unmounted and deleted leftover `signOutPanel`.
- Essentials Sign out stays one tap. Delete account stays below the fold.
- No Tools contract pinned `signOutPanel`.

Verified: source inspection. Brace balance 0. `signOutPanel` gone. `Text("Sign out")` still in essentials. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused Mac Sites row Added DATE deleted

Hypothesis: **confirmed.** Live Sites rows already show host plus block state. iOS `WebsiteRowView` has no added date. Opal sites rows do not show added dates. The Mac Sites row still rendered leftover unused "Added DATE" chrome. Nothing else depended on that subtitle.

Shipped:
- Isolated in `/workspace/refocus-wt-sitesdate` (`slice/leftover-sites-date`). Same leftover chrome deleted on the live tree.
- Deleted leftover unused Mac Sites row `Added DATE` subtitle from `MacWebsiteRowView`.
- No date-format helper existed. The inline `createdAt.formatted` call died with the subtitle.
- Live site host, live block state, live identity pairing, live Schedule footer, live `extraTargetTile`, live how-strict, and live mode save stay.
- `createdAt` stays on `BlockedWebsite` for sync and sort. Receipt-history writes stay.
- `DESIGN.md` locks leftover unused Mac Sites row added-date stays deleted.
- Retargeted `VerifyOpalCalmNoOneSiteValueLanguageContract` and `VerifyObjectIconNoExtraChromeContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover `createdAt.formatted` / "Added DATE" gone from app Swift. Live host and status stay on the Mac row. iOS row never had the date. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- `BlockedWebsite.createdAt` stays. It is live sync/sort, not unused leftover.
- Idle Schedule footer stays. It is the iPhone/Mac door to Schedule.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused RichGradients / ReFocusSharedListGlyph deleted

Hypothesis: **confirmed.** Live Premium already mounts `PaywallValueStepList`. Live list glyphs already render via `ReFocusLinkMark` / `ReFocusSharedListObject`. Leftover unused `RichGradients` enum and leftover unused `ReFocusSharedListGlyph` still compiled and had no live callers.

Shipped:
- Isolated in `/workspace/refocus-wt-gradients` (`slice/leftover-gradients`). Same leftover `RichGradients` enum deleted on the live tree.
- Deleted leftover unused `RichGradients` from `RichGradients.swift`. Live `AppTheme` / `PremiumBadge` / `FrostedStartButton` / `SettingRow` stay.
- Deleted leftover unused `ReFocusSharedListGlyph` from live `ReFocusBrandIcon.swift`. Live `ReFocusLinkMark` / `ReFocusSharedListObject` / `ReFocusTargetMark` stay.
- Worktree HEAD start still mounts `ReFocusSharedListGlyph` on the old sync status button. Left that definition there; it is live on that dashboard, not leftover unused.
- Live paywall value list, live Schedule footer, live `extraTargetTile`, and live Modes editor stay.
- `DESIGN.md` locks leftover unused `RichGradients` / `ReFocusSharedListGlyph` stay deleted.
- Retargeted palette, buyer-path, visual-brand, no-green, settings-row, and borderless contracts to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: `enum RichGradients` and `struct ReFocusSharedListGlyph` gone from live app Swift. Live idle/active / paywall value list / list glyphs not restyled. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Worktree HEAD start still mounts leftover `ReFocusSharedListGlyph`. Leave it there; it is not unused on that dashboard.
- Idle Schedule footer stays. It is the iPhone/Mac door to Schedule.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover unused Sites-local syncRetryError write deleted

Hypothesis: **confirmed.** iPhone/Mac Sites still wrote a local `syncRetryError` that those Sites surfaces never show. Receipt history is live. Blocks shows its own copy.

Shipped:
- Isolated in `/workspace/refocus-wt-sitesretry` (`slice/leftover-sites-retry`). Same leftover write deleted on the live tree.
- Deleted leftover unused Sites-local `syncRetryError` from `WebsiteListView` and `MacWebsitesView`.
- Live `recordWebsiteSyncReceipt` / `websiteSyncReceiptHistory` / `websitePolicySnapshotHistory` stay.
- Blocks `syncRetryError` / `syncRepairStatusText` / `syncCard` stay. Sites `isSyncRetrying` stays (Saving / Update).
- `DESIGN.md` locks leftover unused Sites-local `syncRetryError` stays deleted.
- Retargeted `VerifyWebsiteListPlainSyncCopyContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover Sites `syncRetryError` gone from app Swift. Blocks still reads its own copy. Receipt writes still present. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Live Sites cards, live receipt UI, live Schedule footer, live extraTargetTile stay.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused receipt history write kept (live)

Hypothesis: **rejected.** Receipt recording is not leftover unused. Sites cards are gone, but the write is still the live persistence path for UI, support, and contracts.

Shipped:
- Nothing deleted. Worktree `/workspace/refocus-wt-receipthist` was not created: the write is live, so a leftover delete would drop displayed history.
- `recordWebsiteSyncReceipt` / `websiteSyncReceiptHistory` stay. Settings Devices disclosure mounts `syncHistoryPanel` and shows the last two receipts. Support report and Copy summary include the same events. Blocks `syncCard` shows `latestWebsiteSyncReceipt`.
- `websitePolicySnapshotHistory` stays. Settings Recent activity and `supportReportPolicySnapshotHistory` read it.
- Blocks `syncRetryError` stays. `syncRepairStatusText` shows it on the live `syncCard`.
- Contracts still pin the write and the reads: `VerifyProtectionOverviewSyncReceiptContract`, `VerifySettingsSyncHistoryPanelContract`, `VerifyProtectionSupportPolicyHistoryContract`, `VerifyWebsiteLatestSitesPlainActionContract`, first-viewport Settings order.

Verified: source inspection only. Call sites: Settings `syncHealthDetailsSection` (first viewport) → `syncHistoryPanel` / support report; Blocks `shouldShowBlocksSyncCard` → `syncCard` → `syncRepairStatusText`. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Sites iPhone/Mac `syncRetryError` is still written and never shown on those surfaces. Blocks does show its own copy. Left it; the receipt write is live, so this slice stopped.
- Live Sites cards, live receipt UI, live Schedule footer, live extraTargetTile, live Modes picker stay.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused modes picker mount deleted

Hypothesis: **confirmed.** Live start is already `FocusIdleView` / `FocusActiveView`. How-strict is Soft or Locked. Mode save stays on Routines / QuickBlockEditor. Leftover unused `showingModesPicker` / `FocusModesView` sheet still mounted from deep links.

Shipped:
- Isolated in `/workspace/refocus-wt-modes-picker` (`slice/leftover-modes-picker`). Same leftover mount deleted on the live tree.
- Deleted leftover unused `showingModesPicker` sheet from iPhone and Mac start hosts.
- Deep links `mode` / `modes` / `focus-modes` / `mode-editor` land on live start. They do not remount the leftover picker.
- Live choose-blocks still uses `showingQuickBlockEditor`. No-mode still opens Routines save. How-strict stays Soft or Locked.
- `DESIGN.md` locks leftover unused modes picker mount stays deleted.
- Retargeted `VerifyFocusHeroIconRepetitionContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover `showingModesPicker` gone from app Swift. Live idle/active / how-strict / mode save stay. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Idle Schedule footer stays. It is the iPhone/Mac door to Schedule.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover unused PulsingModifier no-op deleted

Hypothesis: **confirmed.** Leftover unused `PulsingModifier` was a no-op (`scaleEffect(1)` / `opacity(1)`) still compiled for Schedule/Mac rows. Routine `extraTargetTile` overflow still compiles, but it is live Routine overflow, not unused leftover.

Shipped:
- Isolated in `/workspace/refocus-wt-pulse` (`slice/leftover-pulse`). Same leftover chrome deleted on the live tree.
- Deleted leftover unused `PulsingModifier` from `FocusSessionView`.
- Removed leftover unused `.modifier(PulsingModifier())` from the live Schedule active banner Circle. The Circle and banner stay.
- Live idle Schedule footer stays. It is the iPhone/Mac door to Schedule.
- Routine `extraTargetTile` stays. It is used when a Routine website stack overflows.
- `DESIGN.md` locks leftover unused `PulsingModifier` stays deleted. Live Schedule banner and idle Schedule footer stay.
- Retargeted `VerifyNoGreenBrandLeakContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: `PulsingModifier` gone from app Swift. Live idle/active and live Schedule footer not restyled. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Routine `extraTargetTile` overflow still compiles. Live, not unused leftover.
- Idle Schedule footer still mounted. Schedule still needs an iPhone door.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Settings first viewport has one plan action

Hypothesis: **confirmed.** Unpaid first scan was See plan then a Subscription disclosure. Paid was Manage subscription then Subscription / Active / Manage. Duplicate sales chrome.

Shipped:
- Unmounted `premiumSubscriptionControlPanel` from the essentials first viewport.
- One plan action stays: See plan or Manage subscription.
- Billing help disclosure now sits in About & support, still reachable.
- QA premium route still mounts the panel.
- Unused `premiumSection` wrapper still exists for contracts.
- Retargeted first-viewport order contracts so they no longer require the billing panel in essentials.
- `DESIGN.md` locks one plan action; billing lives in About.

Verified: source inspection. Brace balance 0. Essentials after See plan no longer call the panel. About mounts it. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Unused `premiumSection` wrapper still compiles because contracts pin the name.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Remaining live Settings pair copy goes through the planner

Hypothesis: **confirmed.** Some Settings claimed helpers were already wrapped. First-viewport command subtitle and the Devices disclosure still named Mac and iPhone as saved/ready without a catalog identity.

Shipped:
- Isolated in worktree `subagent-01a02801-4c01-75a3-8cc6-9b5d00b4ff3e`. Same wrap is on the live tree.
- `settingsCommandSubtitle` goes through `livePairDetail`.
- Devices collapsed label, expanded footer, and expanded row title go through `livePairTitle` / `livePairDetail`.
- Planner detector covers Saving sites / Saved sites work / Saved sites are / Sign in once. Saved sites / suffix saved on Mac and iPhone.
- Yearly-plan sell copy, repair verbs, and About stay.
- Activity "Mac and iPhone are synced" / empty sessions / add-sites next-best action are identity-gated.
- Family feed leftover level-up / achievement icons render as a session checkmark. Codable activity types stay for storage.
- Live Settings layout was not restyled.

Verified: source inspection. Brace balance 0. Raw `Text("Saved sites on Mac and iPhone.")` gone from Settings. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Yearly-plan and paywall sell copy still name Mac and iPhone as product capacity.
- Duplicate See plan + Subscription disclosure still sit in the first viewport (order contracts pin `premiumSubscriptionControlPanel`).
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover Focus idle/active overflow chrome deleted

Hypothesis: **confirmed.** Live start is already `FocusIdleView` / `FocusActiveView`. Leftover session-window theater and leftover unused `remainingTimeText` were already off. Leftover unused overflow badge still sat on the live blockers mark stack.

Shipped:
- Isolated in `/workspace/refocus-wt-opal-start3` (`slice/leftover-opal-start3`). Same leftover chrome deleted on the live tree.
- Deleted leftover unused overflow badge (`focusProtectionHiddenTargetCount` / `+N`) from `focusProtectionIconStack`.
- Deleted leftover unused `stopFocusSession`, leftover unused Focus `scheduleManager` holder, leftover unused `openAccessibilitySetup`, and leftover unused `activeProtectionWebsiteDomains` alias.
- Live start stays `FocusIdleView` / `FocusActiveView`. Live blockers stay `focusProtectionIconStack` with real marks. Count stays on the row.
- `DESIGN.md` locks leftover unused overflow badge stays deleted.
- Retargeted leftover overflow contracts to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover overflow / stopFocusSession / remainingTimeText / sessionWindowText gone from start owners. Live idle/active not restyled. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Idle Schedule footer still mounted. Schedule still needs an iPhone door.
- Leftover unused `PulsingModifier` no-op still compiles for Schedule/Mac rows.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Live start press is one token-owned style

Hypothesis: **confirmed.** Idle and active each owned a leftover private press style (`FocusPressButtonStyle` / `FocusActivePressButtonStyle`). Same 0.97 scale. Same motion. Duplicate leftover.

Shipped:
- Isolated in `/workspace/refocus-wt-start-buttons` (`slice/leftover-start-buttons`). Same leftover collapse is on the live tree.
- One token-owned `FocusPressButtonStyle` in `DesignSystem`. Press scale is `Interaction.pressScale`. Reduce Motion skips the scale.
- Idle and active use that style. Leftover private idle/active press styles stay deleted.
- Schedule footer stays. It is the iPhone/Mac door to Schedule.
- No screens added.
- `DESIGN.md` locks leftover duplicate idle/active press styles stay deleted.
- Retargeted `VerifyFocusHeroIconRepetitionContract` to pin the leftover collapse.

Verified: source inspection. Brace balance 0. Python string check of live idle/active owners, tokens, DESIGN, and the retargeted contract. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Idle Schedule footer stays. It is the iPhone/Mac door to Schedule. iOS tabs are Focus / Blocks / Activity / Settings. Mac sidebar has no Schedule section.
- Modes picker still mounts from deep links.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover first-run ready/tour/account extra step deleted

Hypothesis: **confirmed.** Live first-run already dropped wizard chrome and leftover promise / proof / result / Premium steps. A leftover ready extra step still mounted after the pipe came on: "You're ready to start" plus leftover tour/account QA aliases. That extra tap slowed time-to-protected.

Shipped:
- Isolated in `/workspace/refocus-wt-ttp2` (`slice/leftover-ttp2`). Same leftover ready extra step deleted on the live tree.
- Deleted leftover ready extra step. When the chosen pipe comes on, first-run finishes. No "You're ready to start."
- Deleted leftover tour/account QA aliases (`onboarding-promise`, `onboarding-proof`, `onboarding-result`, `onboarding-premium`, `onboarding-sync`, `onboarding-ready`).
- Live first-run stays blockers, then permission only if a chosen pipe is off, then Focus. No tour. No account.
- `DESIGN.md` locks leftover ready extra step and leftover tour/account QA aliases stay deleted.
- Retargeted leftover ready/account first-run contracts to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover ready title and leftover tour/account first-run aliases gone from app Swift. Live blockers/permission not restyled. No device run. No xcodebuild. No Jason Mac.

Deferred:
- HEAD worktree first-run is still the old 5-step tour. That walk is live on that commit, not leftover unused.
- Permission status rows stay. They are the live permission page, not a leftover extra step.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover Sites list/mismatch chrome deleted

Hypothesis: **confirmed.** Live Sites is already header, add, list, mismatch. Leftover list subtitle still sold sign-in, Premium match, and the other device. Leftover unused Mac setup titles, leftover unused search, leftover unused `websiteProtectionTruth`, leftover unused iOS row-action help, and leftover mismatch idle support-summary line still compiled.

Shipped:
- Isolated in `/workspace/refocus-wt-opal-sites2` (`slice/opal-sites2`). Same leftover chrome deleted on the live tree.
- Deleted leftover `savedWebsiteListSubtitle` from iOS and Mac Sites. Live list keeps the object label and rows.
- Deleted leftover unused `websiteProtectionTruth` and leftover unused iOS `savedWebsiteRowActionHelp`.
- Deleted leftover unused Mac `macBlockingSetupTitle` / `macBlockingSetupDetail` / `macBlockingSetupActionTitle`, leftover unused `refreshMacWebsiteProtectionStatus`, and leftover unused `searchText` / `filteredWebsites`.
- Deleted leftover mismatch idle "Support summary is in More." Copied confirmation stays. Share stays.
- Header and add not restyled. Mismatch still says the lists differ.
- `DESIGN.md` locks leftover unused list subtitle and leftover unused Sites chrome stay gone.
- Retargeted leftover list-subtitle, setup-title, and support-summary contracts to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover names gone from app Swift. Live body still header, add, list, mismatch. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Leftover receipt recording still writes history nothing displays.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Unused leftover PaywallSyncValueStrip deleted

Hypothesis: **confirmed.** Live Premium already mounts `PaywallValueStepList` / product rows. Unused leftover `PaywallSyncValueStrip` still compiled and had no callers.

Shipped:
- Isolated in `/workspace/refocus-wt-paywallstrip` (`slice/leftover-paywallstrip`). Same leftover type deleted on the live tree.
- Deleted unused leftover `PaywallSyncValueStrip` from `PremiumPaywallView.swift`.
- Live Premium CTA and `PaywallValueStepList` not restyled.
- `DESIGN.md` locks leftover unused `PaywallSyncValueStrip` stays gone.
- Retargeted buyer-path contracts to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: `struct PaywallSyncValueStrip` gone from app Swift. `PaywallValueStepList` stays. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Live notification copy refuses unenforced blocks and unknown pair claims

Hypothesis: **confirmed.** Live Mac terminate notification said "App Blocked" / "is blocked during this focus session." after a terminate, with no planner. A claimed Mac-and-iPhone body would have shipped for Notes / example.com.

Shipped:
- Isolated in `/workspace/refocus-wt-notify2` (`slice/notify2`). Same live notification honesty is on the live tree.
- `BlockerIdentityHonestyPlanner.liveNotificationMayPost` posts only after the platform enforced.
- `liveNotificationTitle` / `liveNotificationBody` may say blocked only after enforce. Notes / `example.com` refuse Mac and iPhone. Instagram may name both. Repair verbs stay.
- Live `MacAppBlocker.showBlockedNotification` goes through that planner with the terminated bundle id.
- `DESIGN.md` locks live notification copy.

Verified: source inspection. Brace balance 0. Planner tests written, not executed. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Family lock / streak / session-reminder notification copy still compiles. It does not claim a block.
- Screen Time shield still says "is blocked" when the shield is showing. That is platform enforcement.
- Live Activity still says Focusing. It does not claim a block.
- Schedule terminate still uses the session body. That is leftover context, not a pair claim.
- Yearly-plan and paywall sell copy still name Mac and iPhone as product capacity.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Live start drops leftover session theater

Hypothesis: **confirmed.** Live start is already `FocusIdleView` / `FocusActiveView`. Leftover chrome still sat on the instrument: a session-window line (`5:14 PM → 5:24 PM`) that DESIGN leaves as Opal session theater, unused `remainingTimeText`, a lock glyph on the lock line, leftover host padding on top of the instrument pad, and magic 248 / 480 widths.

Shipped:
- Isolated in `/workspace/refocus-wt-opal-start2` (`slice/opal-start2`). Same leftover chrome deleted on the live tree.
- Idle is Time, Duration, Soft or Locked, Blockers, Start. No session-window line.
- Active lock line is text only. Unused `remainingTimeText` stays off the instrument.
- Hosts no longer re-pad the instrument. Start uses `primaryActionWidth` / `buttonHeight`. The instrument uses `instrumentMaxWidth`.
- `DESIGN.md` locks leftover session-window, leftover remainingTimeText, and leftover lock glyph stay gone.
- Retargeted `VerifyFocusHeroIconRepetitionContract` to pin those leftovers.

Verified: source inspection. Brace balance 0. Python string check of live idle/active owners, hosts, tokens, DESIGN, and the retargeted contract. No device run. No xcodebuild. No Jason Mac. No Simulator.

Deferred:
- Idle Schedule footer stays. It is the iPhone/Mac door to Schedule. iOS tabs are Focus / Blocks / Activity / Settings. Mac sidebar has no Schedule section. Paper deleted the footer; leftover contracts still pin `showingScheduleList`.
- Duplicate press button styles on idle and active.
- Modes picker still mounts from deep links.
- Leftover promise, proof, result, and Premium first-run steps stay for QA deep-links.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Mac menu bar pair copy is identity-gated; leftover extra wash gone

Hypothesis: **confirmed.** Live Blocks / Settings pair copy was gated. Mac menu bar still said "Mac · iPhone" / "Saved sites ready on Mac and iPhone" from a policy match, including example.com, and painted a leftover extra wash.

Shipped:
- Isolated in worktree `subagent-01a027f9-7146-7fd3-8fa5-f95d21130c26`. Same honesty is on the live tree.
- `BlockerIdentityHonestyPlanner` gates `"Mac · iPhone"`, `"Saved sites ready on Mac and iPhone"`, and `"Saving to Mac and iPhone"`.
- `ReFocusSyncPresence.current` takes domains. `.magic` / `.saving` title and a11y go through `livePairTitle` / `livePairDetail`.
- Mac menu bar passes `websiteSyncManager.domains`. Preview `.magic([])` does not name both devices.
- Leftover `focusSurfaceGradient` wash removed from the menu bar panel. Background token stays.
- `DESIGN.md` locks Mac menu bar presence copy.

Verified: source inspection. Brace balance 0. Planner tests written, not executed. Grep: menu bar has no `focusSurfaceGradient`. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Sign-in a11y still names Mac and iPhone as capacity.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Activity weekly share refuses unknown/Notes both-device claims

Hypothesis: **confirmed.** Weekly Activity share said Mac and iPhone showed the week without a catalog identity.

Shipped:
- Isolated in worktree `subagent-01a027f9-7146-7fd3-8fa5-f968f34f742b`. Same honesty is on the live tree.
- `SessionProtectionHonestyPlanner.weeklyReportWhyItMatters` takes domains. Unresolved copy does not name Mac and iPhone.
- Stats source lines gate "Showing Mac and iPhone Activity" / "Mac and iPhone are included" / refresh failure.
- Yearly-plan capacity copy stays.
- Session history site rows say Selected sites or Protected sites. Never Blocked sites without a receipt.
- iPad Activity context no longer names Mac and iPhone as a history fact.

Verified: source inspection. Brace balance 0. Planner tests written, not executed. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Yearly-plan and paywall sell copy still name Mac and iPhone as product capacity.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Routines and Schedule pending-save copy is identity-gated

Hypothesis: **confirmed.** Saving-routine and saving-schedule subtitles named Mac and iPhone without a catalog identity. Routines also painted a leftover extra wash.

Shipped:
- Isolated in worktrees `…f9706d7c073c` and `…f98021c8e751`. Same copy is on the live tree.
- Routines list dropped `focusSurfaceGradient`. List sits on the background token.
- Pending-save copy names both devices only after `mayClaimOtherDevice`. Otherwise "is updating on this device."
- Failure copy still says every device.

Verified: source inspection. Brace balance 0. Grep: FocusModesView has no `focusSurfaceGradient`. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leave-early delay drops leftover rotating quotes

Hypothesis: **confirmed.** Leave-early is a calm pause. Rotating motivational quotes were leftover engagement theater.

Shipped:
- Isolated in worktree `…f996f3f2688e`. Same delay is on the live tree.
- Deleted quote card, quote rotation, and `MotivationalQuotes.swift`.
- Package exclude and test-surface contract no longer pin that file.
- Countdown, Keep focusing, and Leave early stay.

Verified: source inspection. Brace balance 0. Python string check: MotivationalQuotes / quoteCard gone from app Swift. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Leftover local XP / level / achievement engine deleted

Hypothesis: **confirmed.** Activity UI already has no XP. `StatsManager` still awarded XP, leveled up, and stored achievements.

Shipped:
- Isolated in worktree `…f9ac92d49f0c`. Same engine deletion is on the live tree.
- Deleted `xp`, `level`, `achievements`, `Achievement` / `AchievementType`, and client XP award.
- Streaks, session history, weeklyGoal, and streak freezes stay.
- `UserStatsSyncManager` server columns stay.
- Retargeted FocusHero deprecation / Minimal Mode isolation contracts off the deleted comment. Sentence-case Settings contract no longer requires an unused Experience header.

Verified: source inspection. Brace balance 0. Python string check: `struct Achievement` / `userXP` gone from StatsManager. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Server `total_xp` / `current_level` columns stay for storage compatibility.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover StatPill / Friends empty-state / a11y helpers / DesignSystem tokens / logger categories / mode gradients / Settings dead helpers deleted

Hypothesis: **confirmed.** Live surfaces already use other rows, glass, and tokens. These leftovers still compiled and had no callers.

Shipped:
- Isolated in worktrees `…17e798c8544d` through `…3dfe52e89e0b`. Same leftovers deleted on the live tree.
- Deleted unused leftover `StatPill`. Blocks unpaid sign-in line stays device-local without a catalog identity.
- Deleted unused leftover `SocialEmptyStateView` / `refocusSocialPanel`.
- Gutted unused leftover `AccessibilityHelpers` APIs. File stays as a retirement-contract pin.
- Deleted unused leftover `DestructiveButtonStyle`, `modeAccent`, `hueComponent`, unused glow/scrubber tokens.
- Deleted unused leftover `Log.Hero` / `Log.Reward` / `Log.Timer` / `Log.Social` / `Log.warning`.
- Deleted unused leftover mode/schedule gradient and duplicate wrappers. `ThemeGradient` and `FocusMode.primaryColor` stay.
- Deleted unused leftover Settings `experienceSection` and `settingsSetupBoundaryRow`. Live Minimal mode row stays.
- `DESIGN.md` locks these leftovers stay gone.

Verified: source inspection. Brace balance 0. Python string check: leftover names gone from app Swift. Live Settings/Start/Sites not restyled. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover main-app Control Center wrappers deleted

Hypothesis: **confirmed.** Live Control Center is already the widget bundle. Unused leftover main-app `StartFocusControl` / `FocusTimerControl` / `StreakDisplayControl` still compiled and had no callers.

Shipped:
- Isolated in `/workspace/refocus-wt-cc2` (`slice/leftover-cc2`). Same leftover wrappers deleted on the live tree.
- Deleted unused leftover main-app `StartFocusControl`, `FocusTimerControl`, and `StreakDisplayControl` from `ControlCenterControls.swift`.
- Deleted unused leftover providers (`StartFocusValueProvider` / `FocusTimerValueProvider` / `StreakValueProvider`), leftover `FocusTimerState`, and leftover `OpenAppIntent` that only served those wrappers.
- Live Control Center stays `ReFocusWidget/ExternalSurfaceControls.swift` registered by `ReFocusWidgetBundle`.
- Live Control Center start/stop intents stay (`StartQuickFocusControlIntent` / `ToggleFocusControlIntent`).
- `DESIGN.md` locks leftover unused main-app Control Center wrappers stay gone.

Verified: source inspection. Brace balance 0. Python string check: leftover wrapper names gone from main-app Swift. Live widget-bundle Control Center type names still present. Live start/stop intent type names still present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover first-run tour/account steps deleted

Hypothesis: **confirmed.** Live first-run is already blockers, then permission only if a chosen pipe is off, then Focus. Leftover promise, proof, result, and Premium first-run steps still compiled for QA deep-links and slowed time-to-protected.

Shipped:
- Isolated in `/workspace/refocus-wt-ttp` (`slice/leftover-ttp`). Same leftover first-run steps deleted on the live tree.
- Deleted leftover unused `ProofFocusResultView`, leftover `OnboardingProofHonestyPlanner`, leftover `OnboardingResultActionPlanner`, and leftover promise / proof / result / Premium / Premium-setup first-run steps.
- Live first-run stays blockers, then permission only if a chosen pipe is off, then Focus. No tour. No account.
- Leftover QA deep-links remapped to live blockers. Premium stays in Settings.
- `DESIGN.md` locks leftover promise, proof, result, and Premium first-run steps stay deleted.
- Retargeted `VerifyOnboardingPaidStepSparsePlanContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover tour/account first-run names gone from app Swift. Live blockers/permission not restyled. No device run. No xcodebuild. No Jason Mac.

Deferred:
- HEAD worktree first-run is still the old 5-step tour. That walk is live on that commit, not leftover unused.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover AppIntents entity/query helpers deleted

Hypothesis: **confirmed.** Live Focus Filter already uses `FocusModeOptionsProvider` with a string id. Unused leftover `FocusModeEntity` / `FocusModeQuery` still compiled and had no callers.

Shipped:
- Isolated in `/workspace/refocus-wt-intents` (`slice/leftover-intents`). Same leftover helpers deleted on the live tree.
- Deleted unused leftover `FocusModeEntity` and leftover `FocusModeQuery` from `FocusFilterIntents.swift`.
- Live Focus Filter stays `ReFocusFocusFilter` / `FocusModeOptionsProvider`. Live shortcuts stay Start / Focus / Stop / Check Streak. Live Control Center start/stop intents stay.
- `DESIGN.md` locks leftover unused `FocusModeEntity` / `FocusModeQuery` stay gone.

Verified: source inspection. Brace balance 0. Python string check: leftover names gone from app Swift. Live intent type names still present. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Main-app Control Center widget wrappers still compile. Live Control Center is the widget bundle. Contracts pin the main-app start/stop intents, so those wrappers stay.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Live Blocks / Settings pair copy refuses unknown/Notes both-device claims

Hypothesis: **confirmed.** Live mismatch share is gated. Live Blocks / Settings pair copy still named Mac and iPhone from Premium, sign-in, or a list match, without a catalog identity.

Shipped:
- Isolated in `/workspace/refocus-wt-settings-honesty` (`slice/settings-honesty`). Same live pair honesty is on the live tree.
- `BlockerIdentityHonestyPlanner.livePairTitle` / `livePairDetail` name both devices only after a catalog identity resolves. Notes / `example.com` stay device-local. Instagram may name both.
- Repair verbs like "Update Mac and iPhone" stay.
- iOS Blocks sync card, Settings pair status / connected-device receipts, and iPad Blocks pair detail use that planner. No invented hosts.
- Live Settings layout, glass, and tokens were not restyled.
- `DESIGN.md` locks live Blocks / Settings pair copy.
- Retargeted leftover together-card and Blocks matched-status contracts to pin the planner.

Verified: source inspection. Brace balance 0. Planner tests written, not executed. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Settings section headers / eyebrow still name the Mac and iPhone pair as a feature label.
- Yearly-plan and paywall sell copy still name Mac and iPhone as product capacity.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Unused leftover Focus views/helpers deleted

Hypothesis: **confirmed.** Live start is already `FocusIdleView` / `FocusActiveView`. Unused leftover `ActiveBlockingReasonsView`, leftover dashboard `CircularProgress`, and leftover `FocusDurationChip` still compiled and had no callers.

Shipped:
- Isolated in `/workspace/refocus-wt-dead-next` (`slice/leftover-dead-next`). Same leftovers deleted on the live tree.
- Deleted unused leftover `ActiveBlockingReasonsView.swift`.
- Deleted unused leftover `CircularProgress.swift` (`CircularProgress` / `CompactCircularProgress`).
- Deleted unused leftover `FocusDurationChip` from the duration picker.
- Live start stays `FocusIdleView` / `FocusActiveView`. Live blockers stay `focusProtectionIconStack`.
- `DESIGN.md` locks leftover unused Focus views stay gone.

Verified: source inspection. Brace balance 0. Python string check: leftover names gone from app Swift. Live start/Sites/settings not restyled. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Leftover promise, proof, result, and Premium first-run steps stay for QA deep-links.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover Premium visual helpers deleted

Hypothesis: **confirmed.** Live Premium already uses its own CTA. Unused leftover `AccentCard` / `AccentButton` / `PressableScaleButtonStyle` / `ModeAccent` still compiled and had no live callers.

Shipped:
- Isolated in `/workspace/refocus-wt-dead-next` (`slice/leftover-dead-next`). Same leftover helpers deleted on the live tree.
- Deleted unused leftover `AccentCard`, `AccentButton`, `PressableScaleButtonStyle`, and `ModeAccent` (plus unused leftover `FocusMode.accent` / `modeGradient`).
- Kept live `FrostedStartButton`, `FrostedButtonStyle`, `SettingRow`, `PremiumBadge`, and contracted leftover `RichGradients` enum.
- Live Premium (`PremiumPaywallView` / `PremiumPrimaryCTAButtonStyle`) not restyled.
- `DESIGN.md` locks leftover unused Accent/ModeAccent helpers stay gone.
- Retargeted `VerifyPremiumVisualBrandConsistencyContract` to pin the leftover deletion.

Verified: source inspection. Brace balance 0. Python string check: leftover names gone from app Swift. Live paywall CTA unchanged. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Contracted leftover `RichGradients` collapsed enum stays; palette contract still reads those tokens.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover glass helpers deleted

Hypothesis: **confirmed.** Live surfaces already use `focusGlassCard`. Unused leftover `liquidGlassCard` / `glassButton` / `PillButtonStyle` / `cardPadding` / `darkBackground` still compiled and had no live callers.

Shipped:
- Isolated in `/workspace/refocus-wt-dead-next` (`slice/leftover-dead-next`). Same leftover glass helpers deleted on the live tree. Worktree kept `PillButtonStyle` because HEAD start still mounts it.
- Deleted unused leftover `LiquidGlassCard`, `GlassButton`, `PillButtonStyle`, `liquidGlassCard()`, `glassButton()`, `cardPadding()`, `darkBackground()`, and unused leftover `accentGlow()` modifier from the live tree.
- Live `focusGlassCard` / `sectionHeader` stay.
- `DESIGN.md` locks leftover unused glass helpers stay gone.

Verified: source inspection. Brace balance 0. Python string check: leftover names gone from live app Swift. Live Settings still uses `focusGlassCard` / `settingsDisclosureInset`. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Worktree HEAD start still mounts leftover `PillButtonStyle` / `StreakWarningBanner`. Leave them there; they are not unused on that dashboard.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover FeatureRow deleted

Hypothesis: **confirmed.** Live Premium already mounts `PaywallValueStepList` / product rows. Unused leftover `FeatureRow` still compiled and had no callers.

Shipped:
- Isolated in `/workspace/refocus-wt-dead-next` (`slice/leftover-dead-next`). Same leftover type deleted on the live tree.
- Deleted unused leftover `FeatureRow` from `PremiumPaywallView.swift`.
- Live Premium CTA and value strip not restyled.
- `DESIGN.md` locks leftover unused `FeatureRow` stays gone.

Verified: source inspection. Brace balance 0. Python string check: `struct FeatureRow` gone from app Swift. `PaywallSyncValueStrip` / `PaywallValueStepList` stay. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Leftover `PaywallSyncValueStrip` still exists because buyer-path contracts pin the type.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover streak chrome deleted

Hypothesis: **confirmed.** Live start is already `FocusIdleView` / `FocusActiveView`. Unused leftover `StreakFreezeIndicator` / `StreakWarningBanner` still compiled and had no live callers.

Shipped:
- Isolated in `/workspace/refocus-wt-dead-next` (`slice/leftover-dead-next`). Live tree deleted both leftover files. Worktree deleted only `StreakFreezeIndicator`; HEAD start still mounts `StreakWarningBanner`.
- Deleted unused leftover `StreakFreezeIndicator.swift` and leftover `StreakWarningBanner.swift` from the live tree.
- Live start/Sites/settings not restyled.
- `DESIGN.md` locks leftover unused streak chrome stays gone.

Verified: source inspection. Brace balance 0. Python string check: leftover names gone from live app Swift. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Worktree HEAD start still mounts leftover `StreakWarningBanner`. Leave it; it is not unused on that dashboard.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover settingsCard / Effects deleted

Hypothesis: **confirmed.** Live Settings already uses `focusGlassCard` / `settingsDisclosureInset`. Unused leftover `settingsCard()` and leftover `DesignSystem.Effects` still compiled and had no callers.

Shipped:
- Isolated in `/workspace/refocus-wt-dead-next` (`slice/leftover-dead-next`). Same leftover helpers deleted on the live tree.
- Deleted unused leftover `settingsCard()` from Settings. Live `settingsDisclosureInset` stays.
- Deleted unused leftover `DesignSystem.Effects` stub (`accentGlow` / empty `glow`).
- Live Settings not restyled.
- `DESIGN.md` locks leftover unused `settingsCard` / `Effects` stay gone.

Verified: source inspection. Brace balance 0. Python string check: leftover names gone from app Swift. Live Settings still `SettingRow` / `settingsDisclosureInset`. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Leftover promise, proof, result, and Premium first-run steps stay for QA deep-links.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover mismatch share refuses unknown/Notes both-device claims

Hypothesis: **confirmed.** Live mismatch card stays. Leftover share text and accessibility still named Mac and iPhone without a catalog identity.

Shipped:
- Isolated in `/workspace/refocus-wt-receipt` (`slice/leftover-receipt`). Same leftover mismatch honesty is on the live tree.
- `BlockerIdentityHonestyPlanner` leftover mismatch share / update / accessibility / blocking-check name both devices only after a catalog identity resolves. Notes / `example.com` stay device-local. Instagram may name both.
- iOS and Mac leftover share reports use that planner. No invented hosts.
- Retargeted leftover together-setup contract to the planner, not a hardcoded pair claim.
- `DESIGN.md` locks leftover mismatch share.

Verified: source inspection. Brace balance 0. Leftover Sites files have no hardcoded Mac-and-iPhone share strings. Planner tests written, not executed. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Hardware Label scrape. Cannot do that here.
- Live Blocks / Settings pair copy is still contracted and was not restyled.

## 2026-08-22 — Leftover receipt copy refuses unknown/Notes both-device claims

Hypothesis: **confirmed.** Leftover receipt cards are gone. Leftover receipt recording still wrote "Saved on Mac and iPhone" when policy proof was ready, without a catalog identity.

Shipped:
- Isolated in `/workspace/refocus-wt-receipt` (`slice/leftover-receipt`). Same leftover receipt honesty is on the live tree.
- `BlockerIdentityHonestyPlanner.leftoverReceiptReadyTitle` names both devices only after a catalog identity resolves. Notes / `example.com` stay on this device. Instagram may say Mac and iPhone.
- Leftover iOS and Mac receipt titles use that planner. No invented hosts.
- `recordWebsiteSyncReceipt` rewrites leftover saved/ready pair claims unless a catalog identity resolved. Repair verbs like "Update Mac and iPhone" stay.
- `DESIGN.md` locks leftover receipt recording.

Verified: source inspection. Brace balance 0 on edited Swift. Leftover helpers no longer return an ungated ready claim. Write path uses honestTitle / honestDetail. Planner tests written, not executed. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Live mismatch share text and accessibility still say Mac and iPhone.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover MeshGradientView deleted

Hypothesis: **confirmed.** Live sheets already sit on `DesignSystem.Colors.background`. Unused leftover `MeshGradientView` / `meshGradient` had no callers.

Shipped:
- Isolated in `/workspace/refocus-wt-meshview` (`slice/leftover-meshview`).
- Deleted unused leftover `MeshGradientView` and unused leftover `PremiumPalette.meshGradient` from `PremiumVisuals.swift`.
- Did not delete `focusBackdrop` / `macFocusBackdrop`. They are still mounted on this worktree's Start (`FocusSessionView` / `MacFocusView` dashboard). Live Start already uses `FocusIdleView` / `FocusActiveView` on the background token and already dropped those backdrops.
- `DESIGN.md` locks leftover unused `MeshGradientView` stays gone.
- Retargeted `VerifyPremiumVisualBrandConsistencyContract` off MeshGradientView-only wash tokens.

Verified: source inspection. Brace balance 0. Python string check: `MeshGradientView` / `meshGradient` gone from worktree app Swift. Live Start still `FocusIdleView` / `FocusActiveView`. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Worktree Start still mounts `focusBackdrop` / `macFocusBackdrop`. Leave them; they are not unused on that dashboard.
- Worktree `PremiumVisuals.swift` still has leftover `FocusOrb` / `PremiumButtonStyle` / `PremiumPalette`. Live tree already deleted the whole file.
- Leftover-mesh worktree still has `MeshGradientView`.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover PremiumButtonStyle / PremiumPalette deleted

Hypothesis: **confirmed.** Live Premium already uses its own CTA. Unused leftover `PremiumButtonStyle` / `PremiumPalette` still compiled and had no live callers.

Shipped:
- Isolated in `/workspace/refocus-wt-premium-dead` (`slice/premium-dead`). Same leftover file deleted on the live tree.
- Deleted unused leftover `PremiumVisuals.swift` (`PremiumPalette`, `PremiumButtonStyle`, and leftover preview). No live callers.
- Live Premium (`PremiumPaywallView` / `PremiumPrimaryCTAButtonStyle`) not restyled.
- `DESIGN.md` locks leftover unused `PremiumButtonStyle` / `PremiumPalette` stay gone.
- Retargeted `VerifyPremiumVisualBrandConsistencyContract` to pin the leftover deletion, not leftover existence.

Verified: source inspection. Brace balance 0. Python string check: leftover names gone from app Swift. Live paywall SHA unchanged. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Leftover promise, result, and proof first-run steps stay for QA deep-links.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover ReFocusTogetherSetupCard deleted

Hypothesis: **confirmed.** Live start and Sites no longer mount the together setup card. Unused leftover `ReFocusTogetherSetupCard` still compiled a default Mac and iPhone title.

Shipped:
- Deleted leftover `ReFocusTogetherSetupCard` and leftover `ReFocusTogetherSetupStep` from `DesignSystem.swift`.
- Live mismatch share stays on iOS and Mac Sites (`websitePolicyConflictResolutionCard`, "These lists don't match.").
- `DESIGN.md` locks leftover together setup card gone.
- Retargeted leftover together-card contracts to keep the type unpublished and keep live mismatch share.

Verified: source inspection. Brace balance 0. Leftover type names gone from app Swift. Live Sites body still header, add, list, mismatch. No device run. No xcodebuild. No Jason Mac. Preferred worktree `/workspace/refocus-wt-together` was not created: HEAD still mounts the card, so a worktree from that commit would delete a live call site. Work is on the live tree.

Deferred:
- Leftover receipt / proof-ready copy still says "Saved on Mac and iPhone".
- Live mismatch share text and accessibility still say Mac and iPhone. Do not remove the share.
- Unused leftover `PremiumButtonStyle` / `PremiumPalette` still compile.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Unused leftover appTokenRail deleted

Hypothesis: **confirmed.** Live start is already `FocusIdleView` / `FocusActiveView`. Unused leftover `appTokenRail` still compiled in `QuickBlockEditorView`.

Shipped:
- Deleted unused leftover `appTokenRail` from iPhone quick-block. Live picker still uses one native target icon and `AppSelectionRemovalRail`.
- Live blockers row stays `focusProtectionIconStack`.
- `DESIGN.md` locks leftover unused `appTokenRail` stays gone.
- Retargeted leftover rail contract to the live instrument.
- Isolated in `/workspace/refocus-wt-rail` (`slice/leftover-rail`). Same leftover rail deleted from the live tree.

Verified: source inspection. Brace balance 0. Python string check of live idle/active owners and leftover name. No device run. No xcodebuild. No Jason Mac.

Deferred:
- Leftover promise, proof, result, and Premium first-run steps stay for QA deep-links.
- Unused leftover `PremiumButtonStyle` / `PremiumPalette` still compile.
- Hardware Label scrape. Cannot do that here.



## 2026-08-22 — Unused leftover start dashboard/hero/preflight deleted

Hypothesis: **confirmed.** Live start is already `FocusIdleView` / `FocusActiveView`. Unused leftover hero objects and unused leftover dashboard fields still compiled.

Shipped:
- Deleted unused leftover `ReFocusHeroObject` and unused leftover `FocusOrb` hero theater.
- Deleted unused leftover dashboard identity preview, overflow badge, unused token-grid helpers, unused idle gate, unused progress, and unused protection-level fields.
- Live blockers row stays `focusProtectionIconStack`.
- `DESIGN.md` locks leftover unused hero objects and leftover unused dashboard progress fields stay gone.
- Retargeted leftover start, icon, overflow, schedule-dashboard, and brand-leak contracts to the live instrument.

Verified: source inspection. Brace balance 0. Python string check of live idle/active owners and leftover names. No device run. No xcodebuild. Preferred worktree `/workspace/refocus-wt-start` did not exist; work is on the live tree.

Deferred:
- Leftover promise, proof, result, and Premium first-run steps stay for QA deep-links.
- Unused leftover `PremiumButtonStyle` / `PremiumPalette` still compile.
- Unused leftover `appTokenRail` still compiles.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Leftover mesh/wash off settings, paywall, family, empty-protection, quick-block, session review

Hypothesis: **confirmed.** Active Focus already sits on `DesignSystem.Colors.background`. Settings already did. Paywall still mounted an extra wash. Family page used the theme alias. Empty-protection sat on `backgroundElevated`. Quick-block and session review sheets still used the system sheet fill.

Shipped:
- Isolated in `/workspace/refocus-wt-mesh` (`slice/leftover-mesh`).
- Paywall is the background token only. `premiumBackgroundWash` deleted.
- Family page uses `DesignSystem.Colors.background`.
- Empty-protection, quick-block, and session review sit on the background token. Copy and actions unchanged.
- Settings was already on the token. Not restyled.
- `DESIGN.md` locks atmosphere to the background token.
- Same leftover wash deleted from the live paywall. Contracts retargeted.

Verified: source inspection. Brace balance 0. Chrome/buyer-path string checks. No device run. No xcodebuild. Device look not recaptured.

Deferred:
- Unused `MeshGradientView` still sits in worktree `PremiumVisuals`.
- Worktree Active Focus still has `focusBackdrop` / `macFocusBackdrop`.
- Quick Block glass cards.
- Hardware Label scrape. Cannot do that here.

## 2026-08-22 — Unused leftover Sites syncNotice chrome deleted

Hypothesis: **confirmed.** Live Sites is header, add, list, and mismatch. Unused leftover syncNotice, devicePairing, and shared-row helpers still compiled Mac-and-iPhone claims.

Shipped:
- Deleted leftover `syncNotice*`, `devicePairing*`, `sharedWebsiteExplanationRow` / `sharedWebsiteStatusPill`, leftover `syncStatusErrorText`, leftover `openOtherDeviceButtonTitle`, and leftover `openConnectedDevicesSetup` from iOS and Mac Sites.
- Retargeted leftover contracts to live Sites owners.
- `DESIGN.md` locks that leftover syncNotice / devicePairing / shared-row helpers are gone.

Verified: source inspection. Brace balance 0. Leftover helper names gone from app Swift. Live body still header, add, list, mismatch. No device run. No xcodebuild.

Deferred:
- Leftover receipt recording still writes "Saved on Mac and iPhone" into history.
- Unused leftover `ReFocusTogetherSetupCard` still compiles a default Mac and iPhone title.
- Live mismatch share text and accessibility still say Mac and iPhone.
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Unknown apps stay device-local; planner refuses a cross-device claim

Hypothesis: **confirmed.** Token probe and `BlockerIdentityTokenSyncPlanner` already persist nothing for Notes / unread titles. Instagram still expands to `instagram.com` / `instagr.am` / `com.burbn.instagram`. Two live holes remained.

Real hole:
- Mac Apps header always said "Sites can appear on Mac and iPhone" even when the only pick was Notes.
- Mac picker `addApp` wrote the bundle only. Catalog chips and schedule save already persisted Instagram hosts. The picker path did not, so Instagram on Mac via Choose did not put `instagram.com` on iPhone.

Shipped:
- `BlockerIdentityHonestyPlanner` refuses a Mac-and-iPhone claim until a catalog identity resolves. Unread titles (`expectedTokenCount > 0`, no labels) refuse. Notes / `com.apple.Notes` / `example.com` refuse. Instagram may mention the other device.
- Mac Apps header is "Apps stay on this Mac." unless a saved bundle is a catalog identity.
- iPhone Apps idle line stays "Saved on iPhone." for Notes / unread / no titles. Instagram titles may add "Matching sites can be saved on Mac."
- Mac picker add persists catalog hosts only (`hostsToPersist`). Notes persist nothing. No invented hosts.
- Same `BlockerIdentity` catalog. Not a second list.
- `DESIGN.md` locks unknown apps on this device.

Verified (source + planner tests written, not executed):
- `BlockerIdentityHonestyPlannerTests` locks Instagram claim, Notes/unread refuse, Notes persist nothing, Mac Instagram hosts only, header copy, iPhone idle copy, Instagram → sites + Mac app.
- Existing token/probe/expansion tests already lock Notes persist nothing and Instagram expansion.
- Brace balance 0 on edited Swift.
- No Swift toolchain on this Linux box. Tests were not run. No device build. No xcodebuild.

Not proven:
- Hardware Label scrape. Unread / localized titles still attach nothing.
- Live two-device Instagram after a Mac picker add or an iPhone Screen Time pick.

Deferred:
- Hardware Label scrape. Cannot do that here.


## 2026-08-22 — Unused leftover Sites handoff / receipt / proof / history cards deleted

Hypothesis: **confirmed.** Live Sites is header, add, list, and mismatch. Unused leftover handoff, receipt, proof, and history cards still compiled.

Shipped:
- Deleted leftover `manualWebsiteAddedHandoffCard`, `websiteSyncReceiptCard`, `websitePolicyProofReportCard`, and `websitePolicySnapshotHistoryCard` plus exclusive helpers from iOS and Mac Sites.
- `DESIGN.md` locks that leftover handoff, receipt, proof, and history cards are gone.

Verified: source inspection. Brace balance 0. Leftover card names gone from app Swift. Live body still header, add, list, mismatch. No device run. No xcodebuild.

Deferred:
- Unused leftover syncNotice / devicePairing / shared-row helpers still compile and still say Mac and iPhone.
- Leftover receipt recording still writes history nothing displays.
- Hardware Label scrape. Cannot do that here.


## 2026-08-21 — Unused leftover Sites linked-device strip deleted

Hypothesis: **confirmed.** Live Sites header is the honesty planner. Unused leftover linked-device strip still compiled Mac-and-iPhone status chrome.

Shipped:
- Deleted leftover linked-device strip, compact line, leftover scope/status helpers, and leftover Safari capability helpers from iOS and Mac Sites.
- `DESIGN.md` locks that leftover linked-device strip is gone.

Verified: source inspection. Brace balance 0. Leftover strip and leftover scope names gone from app Swift. Live body still header, add, list, mismatch. No device run.

Deferred:
- Unused leftover handoff, receipt, proof, and history cards still compile.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused leftover Safari/Mac filter notices deleted

Hypothesis: **confirmed.** Live Sites never mounts a Safari or Mac filter notice. Unused leftover notices still compiled "Safari is on" / "Mac is on".

Shipped:
- Deleted leftover `safariBlockingNotice` / setup / prepared views and leftover `networkExtensionNotice`.
- `DESIGN.md` locks that leftover Safari/Mac filter notices are gone.

Verified: source inspection. Brace balance 0. Leftover notice names gone from app Swift. Live body still header, add, list, mismatch. No device run.

Deferred:
- Unused leftover capability helpers, leftover linked-device strip, and leftover handoff/proof cards still compile.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused leftover Sites blocking-test row deleted

Hypothesis: **confirmed.** Live Sites is header, add, list, and mismatch. Unused `websiteBlockingTestRow` still compiled a Mac-and-iPhone next-action row.

Shipped:
- Deleted the leftover blocking-test row and its copy/action helpers from iOS and Mac Sites.
- `DESIGN.md` locks that leftover blocking-test row is gone. Start is the receipt. Try site stays on saved rows.

Verified: source inspection. Brace balance 0. Leftover test-row names gone from app Swift. Live body still header, add, list, mismatch. No device run.

Deferred:
- Unused leftover Safari/Mac filter notices and unused leftover handoff/proof cards still compile.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused leftover Sites together copy deleted

Hypothesis: **confirmed.** Live Sites never mounts a together row. Unused `websiteTogetherTitle` / subtitle / primary action still compiled Mac-and-iPhone claims.

Shipped:
- Deleted leftover together copy and its primary action from iOS and Mac Sites.
- `DESIGN.md` locks that leftover together copy is gone.

Verified: source inspection. Brace balance 0. Together helpers gone from app Swift. Live body still header, add, list, mismatch. No device run.

Deferred:
- Unused leftover blocking-test row still compiles and still says Mac and iPhone.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused leftover celebration chrome deleted

Hypothesis: **confirmed.** Live navigation is native. Unused `PremiumTabItem` and `CompletionParticles` still compiled reward-theater leftovers.

Shipped:
- Deleted both unused views from Premium visuals.

Verified: source inspection. Brace balance 0. No remaining references. No device run.

Deferred:
- Unused leftover together copy helpers and the unused blocking-test row still compile.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused Sites count badge deleted

Hypothesis: **confirmed.** Live Sites header has no count chip. Unused `websiteListCountBadge` still compiled.

Shipped:
- Deleted the unused count badge, its gate, and unused `policyChip` from iOS and Mac Sites.

Verified: source inspection. Brace balance 0. No remaining count-badge helpers. No device run.

Deferred:
- Unused leftover together copy helpers and the unused blocking-test row still compile.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused Sites blocked-now badge deleted

Hypothesis: **confirmed.** Live Sites header is title plus honesty subtitle. Unused `websiteProtectionStateBadge` could remount Blocked now without living on that header.

Shipped:
- Deleted the unused protection badge helpers from iOS and Mac Sites.
- `DESIGN.md` locks that Sites header has no blocked-now badge.

Verified: source inspection. Brace balance 0. No remaining badge helpers. No device run. No xcodebuild.

Deferred:
- Unused leftover together copy helpers and the unused blocking-test row still compile.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused Sites together row deleted

Hypothesis: **confirmed.** Live Sites is header, add, list, and mismatch card. Unused `websiteTogetherNotice` still compiled a Mac-and-iPhone row.

Shipped:
- Deleted the unused together notice and sync-status row from iOS and Mac Sites.
- `DESIGN.md` locks that there is no leftover together row.

Verified: source inspection. Brace balance 0. Live body has no together notice. No device run. No xcodebuild.

Deferred:
- Unused leftover together copy helpers and the unused blocking-test row still compile.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused leftover GradientText deleted

Hypothesis: **confirmed.** Live type uses DesignSystem tokens. Unused `GradientText` still compiled in Premium visuals.

Shipped:
- Deleted unused `GradientText`.

Verified: source inspection. Brace balance 0. No remaining references. No device run.

Deferred:
- Unused leftover Website together, test, and handoff helpers still compile and still say Mac and iPhone.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused empty Sites Premium row deleted

Hypothesis: **confirmed.** Live empty Sites is header plus add field. Unused `emptyPremiumSyncPrompt` still sold Mac and iPhone from Premium.

Shipped:
- Deleted the unused empty Premium row, empty-state stub, and proof chip from iOS and Mac Sites.
- `DESIGN.md` locks that empty Sites does not sell Mac and iPhone.

Verified: source inspection. Brace balance 0. No device run. No xcodebuild.

Deferred:
- Unused leftover Website together, test, and handoff helpers still compile and still say Mac and iPhone.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Sites mismatch no longer claims both devices

Hypothesis: **confirmed.** Live Sites conflict mounted when lists differ, then said Saved sites on Mac and iPhone. Proof-ready list subtitle said Saved on Mac and iPhone from a match, not a device receipt.

Shipped:
- Conflict card says These lists don't match.
- Proof-ready list subtitle is Saved here.
- Dropped the leftover Restore menu item that wrote a message no live surface shows.
- `DESIGN.md` locks that Sites list never claims Mac and iPhone from a match or Premium.

Verified: source inspection. Brace balance 0. No device run. No xcodebuild.

Deferred:
- Unused leftover Website helpers still compile and still say Mac and iPhone.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Leftover starter packs deleted

Hypothesis: **confirmed.** Live Sites and first-run add through identity chips or typed add. `WebsitePresetPack`, starter-list rows, and pack marks still compiled.

Shipped:
- Deleted `WebsitePresetPack` and unused pack add/handoff helpers from iOS and Mac Sites.
- Deleted `ReFocusPresetPackMark`.
- `DESIGN.md` locks that Sites have no starter packs.
- Retargeted leftover pack contracts to live Sites and first-run owners.

Verified: source inspection. App Swift has no `WebsitePresetPack` / `ReFocusPresetPackMark` / `addPresetPack`. Brace balance 0. No device run. No xcodebuild.

Deferred:
- Unused leftover Website list helpers still compile and still say Mac and iPhone. Contracts still pin them.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — iPad Focus rail is Schedule and Start

Hypothesis: **confirmed.** iPad already has Activity. The Focus rail still sold Review activity and sat in a card. That is leftover chrome on the start surface.

Shipped:
- Rail is Focus, Schedule, Start, and Choose blockers only when Start is not already that door.
- Dropped the leftover Activity row, the narrating subtitle, and the card shell.

Verified: source inspection. Brace balance 0. No device run. No xcodebuild. iPad look not recaptured.

Deferred:
- Unused leftover Website list helpers still compile and still say Mac and iPhone. Contracts still pin them.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused leftover mode pills deleted

Hypothesis: **confirmed.** Live Start has no mode chip row. Unused `ModePill`, `ModePillMac`, `IconButton`, and `PremiumCardStyle` still compiled. Focus still held unused sync/stats managers.

Shipped:
- Deleted those unused views.
- Focus no longer instantiates unused `FocusSessionSyncManager` / `StatsManager` holders.

Verified: source inspection. Brace balance 0. No remaining app references. No device run.

Deferred:
- iPad Focus rail still has leftover Activity and card chrome.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused Focus schedule sheets deleted

Hypothesis: **confirmed.** Live Schedule is `ScheduleListView` from Start. Focus still compiled an unused editor sheet and an unused end-schedule delay that nothing presented.

Shipped:
- Deleted both unused sheets and the leftover schedule accent helper.
- Live Schedule list and editor are unchanged.

Verified: source inspection. No remaining Focus references. Brace balance 0. No device run.

Deferred:
- Unused leftover mode pills and Focus manager holders still compile.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Mac Choose Blocks drops leftover glass

Hypothesis: **confirmed.** Empty Mac Start opens the blocking editor. That first viewport still used glass cards. iOS Choose Blocks already dropped them.

Shipped:
- Mac editor is title, Apps, Sites, Done. No glass shells.
- Sites uses the same word as iOS. Add and remove still go through `WebsiteSyncManager`.

Verified: source inspection. Brace balance 0. No `focusGlassCard` left in Mac Focus. No device run. No xcodebuild. Device look not recaptured.

Deferred:
- Unused Focus schedule editor and end-schedule delay sheets still compile.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — iPad Start is a verb, not a play icon

Hypothesis: **confirmed.** Live Start has no play icon. The iPad Focus rail still put `play.fill` on the start verb.

Shipped:
- iPad Start uses `FocusStartRoutePlanner` title only. No play icon.
- Retargeted the start-icon contract to the live iPad rail.

Verified: source inspection. No `play.fill` left in app Swift. No device run. No xcodebuild. iPad look not recaptured.

Deferred:
- iPad rail still has extra Activity and card chrome.
- Unused end-schedule delay sheet still compiles.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Leftover Schedule mode no longer steers Start

Hypothesis: **confirmed.** Live Schedule is a list from Start. Leftover `viewMode == .schedule` still made idle Start report not-idle. An old persisted Schedule value could skip Choose what to block.

Shipped:
- Idle Start uses `!isTimerActive` only. Same as Mac.
- Deleted leftover schedule-mode icon and color branches.
- Deleted unused `selectedSchedule` picker leftovers and the leftover Now/Schedule labels.
- Retargeted timer-default and first-launch contracts to the live list.

Verified: source inspection. Brace balance 0. Python string check. No device run. No xcodebuild. Did not mark a persisted-Schedule install as verified.

Deferred:
- Unused end-schedule delay sheet still compiles.
- Leftover promise, proof, result, and Premium first-run steps stay for QA.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused leftover timer rings deleted

Hypothesis: **confirmed.** Live Start and Active are `FocusIdleView` / `FocusActiveView`. Unused `timerDisplay`, `TimerRing`, and `GlowingTimerRing` still compiled as leftover progress theater.

Shipped:
- Deleted unused iOS `timerDisplay` and its unused font/color helpers.
- Deleted unused `TimerRing` and `GlowingTimerRing`.
- Deleted unused `timerRingSize` token. Leave-early and emergency exit still use the stroke token.

Verified: source inspection. Brace balance 0. No remaining Swift references. No device run. No xcodebuild.

Deferred:
- Leftover `FocusViewMode.schedule` still can make idle Start think it is not idle.
- Leftover promise, proof, result, and Premium first-run steps stay for QA.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — First-run permission can continue to Focus

Hypothesis: **confirmed.** Live first-run already finishes after blockers when the chosen pipe is on. Permission still had one action: open Settings. If Safari or Screen Time stayed off, first-run could not finish. That leftover “must enable the pipe before leaving” is not a user requirement. Focus Start already repairs the pipe.

Shipped:
- `OnboardingProofStartPlanner.permissionContinueTitle` is “Continue to Focus.” Not a receipt. Not Skip for now.
- iPhone and Mac permission mount that continue when a chosen pipe is still off. It calls `finishFirstRun()`.
- `DESIGN.md` locks that permission can continue to Focus without the pipe.
- Retargeted `VerifyOnboardingNoTrapContract` to the live onboarding files.

Verified: source inspection. Python string check of the retargeted no-trap contract. Planner test added, not executed. No Swift toolchain here. No device run. No xcodebuild.

Deferred:
- Unused leftover iOS timer ring still compiles.
- Leftover promise, proof, result, and Premium steps stay for QA deep-links.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused leftover Mac Focus preflight deleted

Hypothesis: **confirmed.** Live Mac Start is already `FocusIdleView` / `FocusActiveView`. Leftover together-card and preflight still compiled and said saved sites on Mac and iPhone from Premium or sign-in. That is not a device receipt.

Shipped:
- Unmounted leftover Mac dashboard from the live body. Idle is `macInstrumentIdleCanvas`.
- Deleted leftover together-card, together-strip, and Mac preflight rows.
- Neutralized leftover unused hero copy that claimed Mac and iPhone from Premium or sign-in.
- Retargeted Mac start, readiness, icon, schedule-dashboard, and saved-sites contracts to the live idle instrument.

Verified: source inspection. Brace balance 0. Contract string checks for the retargeted Mac start files. No device run. No xcodebuild.

Deferred:
- Unused leftover Mac hero, Now/Schedule toggle, and `syncStatusHelperText` still compile. Helper still says “Saved on Mac and iPhone.”
- Unused leftover iOS timer ring still compiles.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused leftover Focus preflight deleted

Hypothesis: **confirmed.** Live Start is `FocusIdleView` / `FocusBlockersRowPlanner`. Unused preflight rows still compiled and said “Saved sites on Mac and iPhone.” from Premium or sign-in. That is not a device receipt.

Shipped:
- Deleted unused iOS preflight rows, notice helpers, `pairedDeviceStatusTitle`, `SessionPreflightRow`, `ReFocusFocusGlyph`, and leftover status pills.
- Live Start still routes Safari and empty blockers through `FocusStartRoutePlanner`.
- Retargeted start, Safari-gate, sync-readiness, first-viewport, and saved-here contracts to those live owners.

Verified: source inspection. Brace balance 0. Contract string checks for the retargeted start files. No device run. No xcodebuild.

Deferred:
- Unused leftover Mac Focus dashboard / preflight still compiles and still says saved sites on Mac and iPhone.
- Unused leftover iOS timer ring still compiles.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused Focus sync-chip helpers deleted

Hypothesis: **confirmed.** Live Start has no leftover Mac-and-iPhone sync chip. Unused title/icon/color helpers still compiled after the dashboard came off.

Shipped:
- Deleted unused `focusSyncPresence`, sync-status title/icon/color, and leftover local-device title helpers.
- Kept `pairedDeviceStatusTitle` for unused leftover preflight copy.
- Retargeted device-copy and help-language contracts.

Verified: source inspection. Brace balance 0. No device run.

Deferred:
- Unused leftover preflight rows still compile and still say saved sites on Mac and iPhone.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Unused leftover block-preview chrome deleted

Hypothesis: **confirmed.** Live blockers are `FocusBlockersRowPlanner` on idle/active. Unused `BlockingPreviewView`, mode chips, and schedule pills still sat in the Focus file with glass.

Shipped:
- Deleted unused preview views, `ModeChip`, and `SchedulePillView`.
- Kept `PulsingModifier` for live Schedule/Mac rows.
- Retargeted active-preview and Mac-schedule-dashboard contracts.

Verified: source inspection. Brace balance 0. No device run.

Deferred:
- Unused leftover preflight rows still compile and still say saved sites on Mac and iPhone.
- Hardware Label scrape.

## 2026-08-21 — Unused Focus schedule chrome deleted

Hypothesis: **confirmed.** Live Schedule is `ScheduleListView` from the Start footer. Leftover selector, manage, and preview rows still sat on Focus Start.

Shipped:
- Deleted unused schedule-below-ring UI.
- Kept `selectedSchedule` for live protection-domain resolution.
- Retargeted empty-hero and selector-icon contracts to the live list.

Verified: source inspection. Brace balance 0. No device run.

Deferred:
- Unused leftover `blockingPreview` and preflight rows still compile.
- Hardware Label scrape.

## 2026-08-21 — Unused Focus leftover dashboard unmounted

Hypothesis: **confirmed.** Live iOS Start is idle/active instruments. The leftover scrolling dashboard still compiled, including a Now/Schedule toggle DESIGN.md already forbids. Mac never mounts `FocusSessionView`.

Shipped:
- Unused Mac compile path is `Color.clear`.
- Deleted unused canvas, top bar, sync chip, Now/Schedule toggle, and leftover timer-below-ring stack.
- Retargeted first-viewport and one-screen-start contracts to `FocusIdleView` / `FocusActiveView`.

Verified: source inspection. Brace balance 0. No device run. No xcodebuild.

Deferred:
- Unused leftover schedule-below-ring and preflight rows still compile.
- Hardware Label scrape.

## 2026-08-21 — Unused Focus hero lines no longer claim both devices

Hypothesis: **confirmed.** Live Start uses `FocusIdleView` and `FocusBlockersRowPlanner`. Unused leftover hero lines still said sites were “on Mac and iPhone” from Premium plus sign-in.

Shipped:
- Deleted unused hero/selected-protection lines and the leftover Premium-as-receipt helper.
- Live blockers row still counts apps and sites. Start titles stay on `FocusStartRoutePlanner`.
- Retargeted start, first-launch, Safari-gate, and visible-count contracts to those live owners.

Verified: source inspection. Brace balance 0. No device run. No xcodebuild.

Deferred:
- Unused leftover dashboard (`focusScrollingCanvas`, preflight) still compiles on iOS.
- Hardware Label scrape.

## 2026-08-21 — Unused Focus start copy no longer claims both devices

Hypothesis: **confirmed.** Live Start is `FocusIdleView`. Unused leftover helpers still said “Saved for Mac and iPhone.” and “Website list set” without a sync receipt. An unused mode grid said the same.

Shipped:
- Deleted unused ready/hero/metric helpers, the unused mode grid, and leftover schedule-metric copy.
- Retargeted start-language, saved-site, and blocking-truth contracts to the live idle surface and `FocusHeroHonestyPlanner`.
- Live Start still does not say Mac and iPhone from saved sites alone.

Verified: source inspection. Brace balance 0. No device run. No xcodebuild.

Deferred:
- Unused leftover dashboard (`focusScrollingCanvas`, preflight rows) still compiles.
- Hardware Label scrape.

## 2026-08-21 — Unused website input helpers deleted

Hypothesis: **confirmed.** Live site add is Quick Block, the routine editor, the schedule editor, and the website list. `WebsiteInputField` had no callers and appended a raw host. `WebsiteRow` was preview-only.

Shipped:
- Deleted both leftover helpers. Favicon component stays.

Verified: no remaining Swift references. No device run.

Deferred:
- Unused leftover Focus dashboard.

## 2026-08-21 — Leftover Strict Mode toggle deleted

Hypothesis: **confirmed.** Idle Soft/Locked is the how-strict owner. An unused Focus toggle still wrote `premiumManager.isStrictModeEnabled`. Leftover Mac Start painted a lock from that leftover flag.

Shipped:
- Deleted unused `strictModeToggle`.
- Leftover Mac Start lock glyph uses `HowStrictPlanner`.
- Live Start already used HowStrict. Menu bar Start stays unlocked (`isLocked: false`).

Verified: no remaining UI reads of `isStrictModeEnabled`. Sync storage leftover remains. No device run.

Deferred:
- Unused leftover Focus dashboard.
- Hardware Label scrape.

## 2026-08-21 — Catalog site add and remove stay one identity

Hypothesis: **confirmed.** Empty Start opens Quick Block. Typing instagram.com appended that host only. The routine and schedule editors already persist catalog siblings on add, then deleted one row and left the sibling. Compile-at-use expands leftovers, so Instagram would stay on.

Shipped:
- `BlockerIdentityExpansionPlanner.domainsAfterRemoving` drops the host and that identity's persisted siblings.
- Quick Block add uses `domainsToPersist`. Quick Block, routine editor, and schedule editor remove through the planner.
- Website list already expanded identity on remove. Unchanged.
- `DESIGN.md` locks add/remove to one identity.

Verified: source inspection and planner tests added. No Swift toolchain here. No device run. No xcodebuild. Did not mark two-device Instagram as verified.

Deferred:
- Hardware Label scrape. Cannot do that here.
- Unused leftover Focus dashboard still sits unmounted.

## 2026-08-21 — Unused Quick Block empty row deleted

Hypothesis: **confirmed.** Choose Blocks already flattened. `emptyPolicyRow` still had glass and no callers.

Shipped:
- Deleted the unused helper.

Verified: no remaining references. No device run.

Deferred:
- Leftover dashboard helpers still use glass.

## 2026-08-21 — Leftover preflight lock uses HowStrict

Hypothesis: **confirmed.** Start already uses `HowStrictPlanner`. Unmounted preflight still had a lock owner. Live idle is Soft/Locked.

Shipped:
- Leftover preflight lock rows and notice branches read `HowStrictPlanner.startIsStrict(sessionLockChoice)`.
- Unused `FocusModeIcon` and `FocusModeColor` were already gone.

Verified: source inspection. Those rows are not mounted. No device run.

Deferred:
- Unused `strictModeToggle` still writes `premiumManager.isStrictModeEnabled`.

## 2026-08-21 — Quick Block drops glass and a sync claim

Hypothesis: **confirmed.** Empty Start opens Quick Block. The first viewport still used glass cards and said “Mac and iPhone” on Sites without a sync receipt.

Shipped:
- Choose Blocks is title, honesty, Apps, Sites. No card shells on those rows.
- Sites detail is “Add sites for this routine.”

Verified: source inspection. Device look not recaptured. No xcodebuild.

Deferred:
- Other Quick Block helper chrome still uses glass.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Suggested times source deleted

Hypothesis: **confirmed.** Schedule list already opened the pick list for `smart-scheduling`. `SmartSchedulingView` and `SmartSchedulingManager` were still in the tree.

Shipped:
- Deleted both files.
- Leftover routes still land on Schedule.
- Retargeted the calm-language, icon-vocabulary, and plain-brand contracts.

Verified: source inspection. No device run. No xcodebuild.

Deferred:
- Unmounted Focus dashboard leftovers.

## 2026-08-21 — Live surfaces drop leftover mesh

Hypothesis: **confirmed.** Start, schedule, modes, and guard times already sit on `DesignSystem.Colors.background`. Settings, paywall, family, friends, sign-in, session review, and Mac Settings still mounted mesh plus an extra wash.

Shipped:
- Those surfaces use the background token only.
- Deleted unused `MeshGradientView`.
- `DESIGN.md` locks atmosphere to the background token.

Verified: source inspection. Device look not recaptured. No xcodebuild.

Deferred:
- Quick Block still uses glass cards.
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Routine editor is name, duration, blocks

Hypothesis: **confirmed.** Schedule editor already dropped style. Routine editor still mounted Style and kept an unmounted Preview card. Empty sites said “Add sites for Mac and iPhone.” without a sync receipt. Default Deep work stored `isStrictMode` and `lock.fill`.

Shipped:
- Editor is Name, Duration, Apps, Sites, Save. Style and Preview deleted.
- Empty sites: “Add sites for this routine.”
- New Deep work seed is briefcase, not Locked.

Verified: source inspection. Already-saved Deep work rows are not rewritten. No xcodebuild.

Deferred:
- Settings root, paywall, family, and session review still use mesh.
- Suggested times files still sit unmounted.

## 2026-08-21 — Starter routine packs deleted

Hypothesis: **confirmed.** Sites and Schedule already dropped starter packs. Routines still mounted Deep work / Study / Social / Admin kits that dump youtube, reddit, tiktok and write leftover `isStrictMode`. Defaults already exist. New routine is the add path.

Shipped:
- Deleted `FocusModeStarterKit` and the pack gallery / ready handoff.
- Dropped the leftover Saved header. List is Routines + New.
- Retargeted kit, routine-simplicity, calm-label, and icon-surface contracts to pin packs gone.

Verified: source inspection. Device look not recaptured. No xcodebuild.

Deferred:
- Editor still has Style and “Add sites for Mac and iPhone.”
- Default Deep work still stores `isStrictMode` and `lock.fill`.

## 2026-08-21 — Routines no longer claim Locked

Hypothesis: **confirmed.** How-strict is idle Soft/Locked and the schedule Lock row. Start uses `HowStrictPlanner`, not `FocusMode.isStrictMode`. Routines still showed a lock mark and “locked” / “Soft session”. Quick Block said “Hard mode is on.” for Deep work. That is a lock the session will not apply.

Shipped:
- Routine rows are duration · blocks. No lock mark.
- Quick Block honesty is “Choose apps and sites.”
- Editor no longer writes `isStrictMode`. Stored leftover stays for sync.
- `DESIGN.md` locks that routines do not own Soft or Locked.

Verified: source inspection. Device look not recaptured. No xcodebuild.

Deferred:
- Default Deep work still stores `isStrictMode` and uses `lock.fill`.
- Starter routine packs still mount.

## 2026-08-21 — Leave-early and emergency exit drop leftover mesh

Hypothesis: **confirmed.** Active Focus already sits on `DesignSystem.Colors.background`. Leave-early and emergency exit still mounted mesh plus an extra wash.

Shipped:
- Both sheets use the background token only. Keep focusing, the $1.99 exit, and the delay are unchanged.

Verified: source inspection. Device look not recaptured. No xcodebuild.

Deferred:
- Settings root, paywall, family, and session review still use mesh.

## 2026-08-21 — Unused Soft/Locked confirmation sheet deleted

Hypothesis: **confirmed.** Idle Soft/Locked is the how-strict decision. `SoftStrictConfirmationSheet` had no callers.

Shipped:
- Deleted the unused sheet and `SoftStrictConfirmationKind`.

Verified: no remaining references. No device run.

Deferred:
- Settings root, paywall, family, and emergency exit still use mesh.

## 2026-08-21 — Guard times settings drop leftover mesh

Hypothesis: **confirmed.** Live Guard times list and editor still mounted mesh plus an extra wash. Start, schedule editor, and the mode editor already sit on `DesignSystem.Colors.background`.

Shipped:
- Both Guard times screens use the background token only. Rows, Use/See plan, and Save unchanged.

Verified: source inspection. Device look not recaptured.

Deferred:
- Settings root, paywall, family, and emergency exit still use mesh.

## 2026-08-21 — Unused guard overlay deleted

Hypothesis: **confirmed.** `RegretPreventionView` was only mounted from its Preview. Guard times already apply through `RegretPreventionManager` → `activateRegretPrevention`. The overlay still said “Protection is active” / “On now” / “Blocks are on” without a device receipt.

Shipped:
- Deleted the unused overlay.
- Retargeted Guard-times trust, icon-vocabulary, and no-green contracts to the live settings surface.

Verified: no remaining Swift references. Settings + manager path unchanged. No device run.

Deferred:
- Hardware Label scrape. Cannot do that here.
- Guard-times settings still use mesh.

## 2026-08-21 — Dead Mac identity persist helper removed

Hypothesis: **confirmed.** `updateMacAppSelection` / `persistMacIdentityDomains` had no callers. Live Mac app adds go through `MacAppBlocker.addBlockedApp`, which already writes catalog hosts via `addWebsite`.

Shipped:
- Deleted the unused pair. One persist path.

Verified: repo search has no remaining references. No device run.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Bundle-only schedules compile identity hosts at use and sync

Hypothesis: **confirmed.** Save-time attach only helps the next Save. A stored Mac schedule can still be `com.burbn.instagram` with an empty `websiteDomains`. Mac can terminate the app; iPhone `scheduleHasWebsiteTargets` stays false. Bundle IDs are device-local and do not sync.

Shipped:
- `FocusSchedule.compiledWebsiteDomains` attaches catalog hosts from `resolvedMacBundleIds` onto the existing `websiteDomains` field. Same planner.
- Readiness, activate, Mac filter prepare, Device Activity payload, and schedule sync upload use the compiled list.
- A later Mac sync can carry `instagram.com` to iPhone without opening the editor.

Verified (source inspection):
- `ScheduleManager.scheduleHasWebsiteTargets`, both `BlockEnforcementManager` schedule apply sites, `DeviceActivityScheduler`, `ScheduleListView`, and `ScheduleSyncManager` init(from:) read `compiledWebsiteDomains`.
- Planner tests for Mac-bundle attach already written (not executed here).
- No device sync. No xcodebuild.

Not proven:
- An already-saved bundle-only schedule syncing to a real iPhone.
- Chrome drop on that schedule.

Deferred:
- Hardware Label scrape. Cannot do that here.

## 2026-08-21 — Mac schedule Save attaches catalog hosts

Hypothesis: **confirmed.** iPhone schedule Save already attaches `"Instagram"` → `instagram.com` / `instagr.am` onto `websiteDomains`. Mac Save stored `com.burbn.instagram` only. iPhone `scheduleHasWebsiteTargets` stayed false. Instagram on a Mac schedule was not Instagram on iPhone.

Shipped:
- `BlockerIdentityRoutineSitePlanner.websiteDomainsByAttachingIdentities` also unions `macBundleIds`. Same catalog. Typed siblings stay. Notes / `com.apple.Notes` attach nothing.
- Schedule Save uses that on both platforms. Mac then `addWebsite`s those hosts — only after Save, not from the picker.
- Device monitor copy of the planner matches.

Verified (source + tests written, not executed):
- Planner cases: Mac Instagram bundle attaches hosts; unknown bundle attaches nothing; existing token-label cases unchanged (`macBundleIds` defaults to `[]`).
- Cancel of the Mac app sheet still only mutates local `macBlockedBundleIds`.
- No Swift toolchain on this Linux box. No device build. No schedule sync on hardware.

Not proven:
- Premium schedule sync actually delivering those hosts to an iPhone.
- Live two-device Instagram during that schedule.

Deferred:
- Hardware Label scrape. Cannot do that here.
- Focus modes have no Mac bundle field. Mode start still uses the global Mac app list plus mode sites.

## 2026-08-21 — Mode editor drops leftover mesh

Hypothesis: **confirmed.** Schedule editor and start already sit on `DesignSystem.Colors.background`. The mode editor still mounted `MeshGradientView` plus an extra wash.

Shipped:
- Mode editor uses the background token only. Name, blocks, Save unchanged.

Verified: source inspection. Device look not recaptured. No xcodebuild.

Deferred:
- Quick Block still uses glass cards. Settings / regret / social still use mesh (Calm-adjacent).

## 2026-08-21 — Mac non-timer starts enable the system filter before claiming

Hypothesis: **confirmed.** Regret, accountability, family lock, and Focus Filter on Mac wrote the website union and claimed from `networkExtensionManager.isEnabled`. If the filter was never accepted, `websiteOK` was false (honest) and nothing attempted enable. Hosts could sit in the App Group with nothing dropping them. `activateSchedules` itself was the same write-only path; production schedule start already enabled first via `prepareMacScheduleWebsiteFilter`.

Shipped:
- `enableThenWriteWebsiteUnionForClaim` awaits the existing `enableMacLiveWebsiteFilterIfNeeded`, then the same write/claim. Not a second list or a second enable policy.
- Mac regret, partner lock, family lock, Focus Filter, and `activateSchedules` use that helper. iOS stores are unchanged.
- `MacWebsiteLiveFilterPlanner` copy now names those live contexts. Same `mustEnable` / `mayAttemptEnable` rules. Unsigned or unentitled builds still do not prompt.

Verified (source inspection, not executed):
- Four non-timer Mac starts and `activateSchedules` call `await enableThenWriteWebsiteUnionForClaim`.
- `ScheduleManager.activateSchedulesIfReady` still prepares, then awaits `activateSchedules`.
- Callers: regret `Task` + await; accountability and family sinks await; Focus Filter App Intent already awaited; first-run restore `Task { await activateFocusFilterBlocking() }`.
- No Swift toolchain on this Linux box. No device build. No xcodebuild.

Not proven:
- Signed Network Extension accepted by macOS. Chrome drop. Accessibility terminate.
- A live regret window, partner lock, family lock, or Focus Filter actually enabling the filter on hardware.

Deferred:
- Hardware Label scrape. Cannot do that here.
- Leftover `VerifyMacWebsiteEnforcementTruthContract` still wants the old inline `didEnableWebsites` strings. Live path is the shared helper.

## 2026-08-21 — Cancel leak: token probe cannot persist hosts before commit

Hypothesis: **confirmed.** Mode, Quick Block, and schedule editors already stashed titles until Save, but Apps and first-run still called `applyTokenIdentityProbe` with `contextAlreadyCommitted: true` on every live Label read. FamilyActivityPicker can update the binding before Done. That wrote `instagram.com` / `instagr.am` onto the global list. Editor Cancel of the picker could also keep staged Instagram titles and attach them on Save.

Shipped:
- `TokenIdentityProbePersistPlanner.dismissAction` — same token signature as open is Cancel (or Done with no change); a new set is committed.
- `ScreenTimeTokenIdentityCommitGate` is the one picker gate. Apps and first-run persist global hosts only after dismiss. Editors (`stageTitlesOnly`) keep titles in local state; Cancel clears Instagram titles so Save cannot attach them.
- `updateAppSelection` still saves tokens only. Catalog hosts commit from the gate or editor Save. `discardUncommittedTokenIdentityHosts` drops only unsaved probe hosts.
- Same `BlockerIdentity` catalog. Not a second list.

Verified (source + planner tests written, not executed):
- `BlockerIdentityProbePersistPlannerTests` covers save-gated probe, Instagram stage, Notes stages nothing, Cancel discard, Done reuse, Cancel revert, dismissAction.
- Python check of `VerifyAppSelectionEditingContract` patterns: Apps/first-run `.persistGlobalHosts`; mode/schedule/quick block `.stageTitlesOnly`; no live `applyTokenIdentityProbe` on those surfaces; `updateAppSelection` does not call `syncKnownIdentitiesFromScreenTimeSelection`.
- No Swift toolchain on this Linux box. Tests were not run. No device build. No xcodebuild.

Not proven:
- Hardware FamilyActivityPicker Cancel vs Done binding order.
- A real `ApplicationToken` title scrape. Unread / localized titles still attach nothing.

Deferred:
- Hardware Label scrape. Cannot do that here.
- Mac write-only regret / family / Focus Filter / accountability starts — next.

## 2026-08-21 — Mac schedule start already enabled; sync apply now uses the same path

Hypothesis: **start bug already fixed.** Clock fire, manual start, and proof test all go through `ScheduleManager.activateSchedulesIfReady`, which awaits `prepareMacScheduleWebsiteFilter` then `enableFilterAndWait`. Mode start is a timer: `startTimer` / `startLocalTimer` → `activate(for:)` already enables. The leftover in the prior entry ("schedule start still uses `updateBlockedDomains` only") was stale.

A real hole remained: `handleWebsitesChanged` restaged hosts and only enabled when a timer receipt existed. A live schedule that later received sites (sync or identity compile) could flag hosts with nothing dropping them.

Shipped:
- `MacWebsiteLiveFilterPlanner.hostChangeMustEnableSystemFilter` — live schedule host change must enable; a session receipt already will; idle only stages.
- `enableMacLiveWebsiteFilterIfNeeded` is the one Mac enable helper. `prepareMacScheduleWebsiteFilter` and website sync reuse it. Same `BlockerIdentity` / `WebsiteEnforcementUnion` / `MacWebsiteLiveFilter` types. Not a second list.

Verified (code inspection + planner tests written, not executed):
- Schedule entries: `checkActiveScheduleAndWait` (clock + overlapping windows), `startManualSchedule` (Start now + proof test) → `activateSchedulesIfReady` → `prepareMacScheduleWebsiteFilter`.
- Mode/session: `handleTimerActivated` → `activate(for:)` → `enableFilterAndWait`.
- Identity-only hosts at schedule start already compile into `compiledWebsiteDomains` before enable.
- `MacWebsiteLiveFilterPlannerTests` extended with host-change / session-receipt / idle cases. No Swift toolchain on this Linux box; tests were not run. No device build. No xcodebuild.

Not proven:
- Signed Network Extension accepted by macOS. Chrome drop. Accessibility terminate.
- Hardware Screen Time Label scrape.
- Live two-device Instagram during a schedule.

Deferred:
- Regret / family / Focus Filter / accountability Mac starts still `writeWebsiteUnionForClaim` / `updateBlockedDomains` only. If those go live with sites and the filter was never enabled, same class of hole.
- `activateSchedule` itself is still write-only; safe only because production callers go through `activateSchedulesIfReady`.

Next highest-leverage leftover:
- Cross-device law: hardware Label scrape. Unread / localized titles still attach nothing. Cannot do that here.
- Unblocked next: Cancel leak — token probe can persist global hosts before Save; Cancel may leave those rows.

## 2026-08-21 — Token-only Instagram can make a Mac schedule live

Hypothesis: **confirmed.** Token sync wrote global sites. Mac `scheduleHasWebsiteTargets` only reads `FocusSchedule.websiteDomains`, so a token-only iPhone schedule stayed `.noProtectionTargets`.

Shipped:
- `BlockerIdentityRoutineSitePlanner` attaches catalog hosts onto the existing routine `websiteDomains` field. Same `BlockerIdentity` catalog. Not a second list. User-typed siblings stay.
- Mode, Quick Block, and schedule Save merge readable token labels (`"Instagram"` → `instagram.com` / `instagr.am`).
- Global `WebsiteSyncManager.addWebsite` from the planner is unchanged.

Verified:
- `BlockerIdentityTokenSyncPlannerTests` 17/17, including routine attach / no-duplicate / Notes attaches nothing.
- `VerifyBlockerIdentityCrossDeviceContract`
- iOS + Mac BUILD SUCCEEDED (`Tools/Release/build-xcode-from-temp-copy.sh --ios --macos`).

Not proven:
- Hardware Label scrape. Unread titles still attach nothing to the routine.
- Live Mac schedule apply, signed Network Extension, or Accessibility terminate.
- Schedule start still uses `updateBlockedDomains` only. It does not call `enableFilterAndWait` the way a timer does. If the system filter was never enabled, hosts can be flagged live with nothing dropping them.

Honest leftover:
- Unknown apps stay device-local. `"Notes"` still persists nothing.
- Idle-vs-live remains a live gate, not a law break.
- Probe can persist global hosts before Save. Cancel may leave those rows.

## 2026-08-21 — Mode and schedule token saves run the identity planner

Hypothesis: **confirmed.** Mode and schedule Screen Time saves stored opaque tokens only. They did not run `BlockerIdentityTokenSyncPlanner`.

Shipped:
- `FocusModeEditorView`, `QuickBlockEditorView`, and `ScheduleEditorView` host the existing `ScreenTimeTokenLabelProbe` and call `applyTokenIdentityProbe`.
- Save also calls `syncKnownIdentitiesFromScreenTimeSelection`. Adds still go through `WebsiteSyncManager.addWebsite`. Token-linked removes still use `expandIdentity: false`.
- `contextIsComplete`: a blank mode or schedule is an incomplete token view. It can add Instagram sites. It must not unlink Apps Instagram.

Verified:
- `BlockerIdentityTokenSyncPlannerTests` 14/14, including incomplete empty keep and incomplete Instagram add-only.
- `VerifyBlockerIdentityCrossDeviceContract`
- `VerifyAppSelectionEditingContract`
- iOS + Mac BUILD SUCCEEDED (`Tools/Release/build-xcode-from-temp-copy.sh --ios --macos`).

Not proven (do not claim):
- A real `ApplicationToken` title scrape on hardware.
- Live two-device Instagram during a schedule or mode.

Honest next gap:
- Idle-vs-live apply is correct. Hosts stage until a live session or schedule.
- Unknown apps stay device-local. `"Notes"` still persists nothing.
- Token-only Instagram on an iPhone schedule still does not make Mac activate that schedule. Sites land on the global website list, not `FocusSchedule.websiteDomains`. Mac `scheduleHasWebsiteTargets` stays false → `.noProtectionTargets`. Next: attach the same catalog hosts onto the existing routine `websiteDomains` field (not a second list).

## 2026-08-21 — First-run drops wizard chrome

Hypothesis: **confirmed.** After the blockers row, first-run was the leftover start-path surface. It still opened as a 7-step wizard: wordmark, 1 of 7, eyebrow + SF Symbol, glass cards, and a checklist that narrated later steps.

Shipped:
- iPhone and Mac first-run sit on `DesignSystem.Colors.background` only. No brand wash, no `ReFocusBrandIcon`, no step count.
- `page` is title + honesty + action. Eyebrow icons and `promiseRow` checklists are gone. Promise uses `OnboardingProofStartPlanner.promiseFocusDetail`.
- Blocker identity chips, typed site add, Screen Time / Mac app marks, and the seven typed steps stay.
- Permission, proof, Premium, and setup keep the useful rows. Glass, the shared-list Premium object, and the duplicate proof card title are gone.
- `ProofFocusResultView` is one receipt: detail, app/site counts, setup note. No second title, no glass, no capsule pills.
- `DESIGN.md` locks this. Opal for restraint; Linear/OpenAI for title + one verb. Screens were not copied. Mobbin MCP still needs Cursor desktop auth.

Verified:
- Onboarding current guard, proof-start, no-trap, action honesty, start clarity, website quick-add, sparse Premium.
- `VerifyOpalCalmPrimaryNavigationNamingContract` retargeted to live titles and the ledgers that still record that pass.
- Onboarding planner tests 17/17. `BlockerIdentity` expansion + token-sync 26/26. `FocusStartCurrentGuard`.
- iOS + Mac BUILD SUCCEEDED (`Tools/Release/build-xcode-from-temp-copy.sh --ios --macos`).

Not verified:
- Physical Device Activity, Safari extension, signed Mac filter, live two-device block. First-run does not claim those.
- Time-to-protected on a clean device. Device first-run look not recaptured.

Deferred:
- Empty-protection and quick-block sheets still use mesh.
- Idle Schedule footer (Paper deleted it; leftover contract still pins it).
- Seven typed steps stay. Do not collapse them in this pass.

## 2026-08-21 — iPhone Screen Time titles can become synced sites

Hypothesis: **confirmed.** iOS `FamilyActivitySelection` tokens stay in `UserDefaults`. They never become Mac apps or sites by themselves.

Shipped:
- Known apps already mapped to domains and Mac bundle IDs (`BlockerIdentity`). Instagram → `instagram.com` / `instagr.am` / `com.burbn.instagram`.
- New: `BlockerIdentityTokenSyncPlanner` turns exact Screen Time `Label` titles into website-sync add/remove. Unread titles do not delete. Catalog-picked sites stay if the picker never added them.
- `updateAppSelection` and an in-window `ScreenTimeTokenLabelProbe` on Apps + first-run feed that planner. Adds go through existing `WebsiteSyncManager.addWebsite` (sibling expand + Supabase when Premium).
- Apps probe seeds from the saved selection and ignores an unsynced empty read, so opening Apps cannot wipe linked sites.
- Token-linked removes do not expand siblings, so a user-typed `instagram.com` is not deleted when only `instagr.am` was linked.
- Mac still has no Safari content blocker. Synced hosts go to Network Extension. Identity bundle IDs join `applyMacAppUnion` only while a live context should block.

Verified:
- 370/370 twice.
- `VerifyBlockerIdentityCrossDeviceContract` + `VerifyAppSelectionEditingContract`.
- iOS + Mac BUILD SUCCEEDED (`Tools/Release/build-xcode-from-temp-copy.sh --ios --macos`).
- Planner proof: `"Instagram"` → `{instagram.com, instagr.am}` → `{com.burbn.instagram}`. `"Social Networking"` matches nothing.

Not proven (do not claim):
- A real `ApplicationToken` title scrape on hardware. Apple does not expose bundle IDs. If `Label` is empty or localized away from the catalog, iPhone app is blocked and Mac is not.
- Live two-device Instagram: Premium sync, signed Mac filter, Accessibility terminate.
- iPhone Instagram.app from a Mac-only pick. Screen Time still needs a local token. Safari on iPhone can block `instagram.com` once the site syncs.

Deferred:
- Mode/schedule token saves still do not run this planner.
- Unknown apps stay device-local.
- `VerifyEnforcementStoreArchitectureContract` still fails on a pre-existing `ScheduleNextPlanner.progress` miss in FocusSessionView. Not this path.

## 2026-08-21 — Mac apply-path for synced website unions

Shipped:
- Website sync always writes the compiled union through `applyWebsiteUnionNow`, including during Focus. The idle branch still only stages.
- Mac `applyWebsiteUnionNow` updates Network Extension hosts and reapplies identity-matched apps (`instagram.com` → `com.burbn.instagram`). No Mac Safari content blocker.
- Session start (`activate(for:)`) now goes through that writer, then `enableFilterAndWait` when compiled hosts are non-empty.

Verified:
- `WebsiteEnforcementUnionPlannerTests` 8/8, including synced-only `instagram.com` compile + `shouldBlock` gate.
- `MacAppEnforcementUnionPlannerTests` 11/11, including `instagram.com` → `com.burbn.instagram` terminate gate.
- `BlockerIdentityExpansionPlannerTests` 12/12.
- `VerifyMacWebsiteSessionGatedFilterContract`, `VerifyMacNetworkFilterFocusActivationContract`, `VerifyWebsiteEnforcementContract`.
- Mac temp-copy `BUILD SUCCEEDED`.

Honest / not proven:
- Those planner tests lock union and identity policy. They do not write App Group defaults, post Darwin notify, enable the system filter, or terminate a process.
- Idle sync still stages (`blockingIsActive` false). Instagram is not terminated until a live session, schedule, or other non-timer context.
- `startEnforcement()` is still unused. Live start is `activate(for:)`.
- Chrome drop and Instagram quit still need a signed Network Filter and Accessibility on device.
- `VerifyMacWebsiteEnforcementTruthContract` and `VerifyMacWebsiteRuntimeBlockingGateContract` still fail on older accountability / schedule / Mac Focus strings. Not this apply-path.

## 2026-08-21 — App↔site identity compiles into the website union

Shipped:
- `BlockerIdentity` / `AppWebsiteIdentity` is the catalog (Instagram, Facebook, TikTok, YouTube, X/Twitter, Reddit, Snapchat, Discord, plus Netflix, Twitch, LinkedIn, Pinterest).
- `WebsiteEnforcementUnionPlanner.compiled` expands identity siblings into the same website union Safari and the Mac filter already write. Not a second block list.
- `compiledWebsiteDomains` passes portable identity hosts (Mac bundle IDs, iOS token-linked domains) into that union.
- Mapped domains still persist through `WebsiteSyncManager.addWebsite` so the other device can enforce. iOS tokens stay on-device.
- Mac `applyMacAppUnion` still terminates catalog apps whose sites are in the compiled union.

Verified:
- Identity/union planners: 42/42.
- `ScheduleWebsiteBackgroundPlannerTests` sibling hosts (instagram.com → instagr.am, youtube.com → youtu.be).
- Schedule enforcement + Mac website session-gated filter contracts.

Deferred:
- Physical iPhone Screen Time label read, Safari, and signed Mac Network Extension. This change does not claim those.

## 2026-08-21 — Blockers row is identity plus receipt

Shipped:
- `FocusBlockersRowPlanner` owns idle and active copy on iPhone and Mac. Identity is the count (`5 sites`, `3 apps, 5 sites`). A receipt (`Setup`, `Waiting`, `Check`) appears only when a pipe is off or a live session is unconfirmed.
- Premium plus sign-in no longer writes “on Mac and iPhone” on the instrument. That flag is not a device receipt.
- Mac active uses the same planner and `ProtectionTruth`. It no longer reuses idle count copy during a live session.
- Start is a verb. No `play.fill`. Empty blockers no longer invent a ReFocus hand mark.
- `DESIGN.md` locks one start surface and this row. Opal for restraint; Linear/OpenAI for one row / one verb. Screens were not copied.

Verified:
- `FocusBlockersRowPlannerTests` 8/8, including active Setup, Check, and local-only remaining neutral.
- `FocusStartCurrentGuard` now pins `ProtectionTruth` on both instruments. It no longer requires Premium + sign-in as a device metric.
- Empty-block-list, blockers-row instrument (receipt tokens), blocking-target icons, object-icon no-extra-chrome.

Not verified:
- Physical Screen Time, Safari Content Blocker, signed Mac filter, live two-device block. If Instagram still opens on the other device, that is enforcement, not this row.
- `swift test` 365: 2 failures in `ScheduleWebsiteBackgroundPlannerTests` (sibling hosts). Enforcement-owned. Not this surface.
- `VerifyStartActionTimerIconContract` still wants a Schedule-list timer cue that `ScheduleListView` no longer has. Pre-existing.

Deferred:
- Idle Schedule footer (Paper deleted it; `VerifyFocusScheduleEmptyHeroContract` still pins it). Do not remove until Schedule has another iPhone door.
- Leftover dashboard strings (`Saved for Mac and iPhone.`, `focusScrollingCanvas`, Mac hero subtitle). Unmounted on the instrument. Do not delete without retargeting leftover `contains()` contracts.

## 2026-08-21 — iPad QA leaves the Open in ReFocus sheet

Shipped:
- The leftover was iOS' system `Open in "ReFocus"?` confirmation, shown when Simulator opens a custom-scheme URL. It is not an in-app sheet we can delete.
- iPad QA / snapshot launch now has to use queued internal navigation (`--refocus-qa-screen` / pending route defaults / NotificationCenter). `Tools/Release/launch-queued-ios-qa.sh` launches via `simctl launch` and rejects URL-shaped values.
- `VerifyQALaunchRoutingContract` again pins that path and forbids Tools launchers from opening custom-scheme URLs. iPad rails stay on the existing navigation bus.
- `IPadFocusWorkspace` stays a layout adapter. The wide-rail start actions live in `IPadFocusSessionContext` so the leftover contract can forbid custom-scheme opens without the workspace owning managers.

Verified:
- `swift Tools/Release/VerifyQALaunchRoutingContract.swift`
- `swift Tools/Release/VerifyQARoutesNotInReleaseContract.swift`
- `swift Tools/Release/VerifyIPadAdaptiveExperienceContract.swift`
- Source scan: no Tools script uses `openurl` or constructs a custom-scheme URL. iPad workspaces do not open `refocus://`.

Deferred:
- iPad simulator screenshot of first-run result was not recaptured this pass, so the sheet's absence on device is not verified.
- Widgets, Live Activities, and any external `refocus://` tap can still show the same system confirmation. That is iOS, not an in-app leftover.
- Physical Device Activity / Safari / signed NE.

## 2026-08-21 — First-run identity chips; no sync catalog on blockers

Shipped:
- iPhone and Mac blockers mount a quiet featured `BlockerIdentity` chip row. Tap writes through `websiteSyncManager.addWebsite`. No `WebsitePresetPack.starterPacks`, no `addPreset`.
- First-run chips are flat (no glass). A second identity tap is not blocked by the typed-add busy flag.
- First-run no longer mounts `BlockerIdentityCatalogSection` (“Across devices” / sites-sync copy). That section stays on Apps.
- Mac blockers Continue still passes `hasAppTargets: false`. Leftover Mac apps stay display-only. iPhone Screen Time picks still unlock Continue.
- Promise stays one tap. Premium stays Not now. The seven typed steps are unchanged.

Verified:
- Onboarding current guard, proof-start, and no-trap.
- `OnboardingSiteAddPlannerTests` 4/4 including featured identity helpers.

Not verified:
- Physical Device Activity, Safari extension, or signed Mac network filter.
- Time-to-protected on a clean device.

## 2026-08-21 — Blocks / Apps / Sites first viewports drop leftover chrome

Shipped:
- Blocks pick lanes are plain rows. No rounded card shell.
- Apps setup is a flat Choose/Change row. No glass fill or shadow.
- Sites header is title + honesty only. Count chip unmounted. Mac add field matches iOS (no extra glass).
- Across-devices catalog stays. Soft/Locked stays on idle. Starter packs stay unmounted.
- Retargeted `VerifyWebsiteCommandHeaderCardContract` and `VerifyAppPermissionSetupFirstViewportContract` to the live surfaces.
- `VerifyBlockingObjectIconPriorityContract` now pins `focusProtectionIconStack` instead of the deleted setup row, and no longer requires leftover screenshot/ledger theater.

Verified:
- Source + contract retargets. Device first-viewport look not verified.

Deferred:
- Unmounted Sites count-badge / protection-badge helpers still sit in the files.
- Blocks sync card still uses glass when repair is needed.

## 2026-08-21 — Start / active drop mesh atmosphere

Shipped:
- iPhone and Mac idle/active sit on `DesignSystem.Colors.background` only.
- Deleted `focusBackdrop` / `macFocusBackdrop` (mesh + extra washes) from the live instrument path.
- Soft/Locked, huge time, blockers row, Start, Extend, and Leave early stay.

Verified:
- Source change only. Device atmosphere not verified.

Deferred:
- Unmounted Focus dashboard wordmark / glass helpers still sit in the files.
- Empty-protection and quick-block sheets still use mesh.

## 2026-08-21 — Cross-device identity: app and site are one decision

Shipped:
- `BlockerIdentity` catalog + `BlockerIdentityExpansionPlanner`. Adding instagram.com persists instagr.am. A Mac Instagram pick persists the sites. Live Mac terminate includes catalog bundle IDs whenever those sites are actually being enforced.
- Website add/remove expands or clears the same identity. Unknown hosts stay themselves. `com` does not match the catalog.
- Across-devices rows stay on Apps. First-run uses quiet identity chips that write sites, without a sync claim.
- Schedule and Focus Mode site adds use the same expansion.
- Mac first-run Continue ignores leftover display-only apps. User must add a site. Proof-start contract pins `hasAppTargets: false`.

Verified:
- `BlockerIdentityExpansionPlannerTests` 9/9.
- `MacAppEnforcementUnionPlannerTests` 10/10 including identity stack.
- `OnboardingProofStartPlannerTests` 4/4.
- Onboarding current guard, proof-start, and Sites first-viewport contracts.
- Mac Apps plain list + Apps first-viewport contracts.
- iOS + Mac BUILD SUCCEEDED via temp-copy.

Deferred:
- iOS Screen Time tokens remain device-local. Catalog + synced domains is the portable path. This is not a fake token sync.
- Two-device Instagram / instagram.com enforcement on hardware. Not verified.
- Physical Screen Time / Safari / signed Mac filter.
- Cross-device still needs Premium website sync. No account means local only.
- Mobbin MCP needs Cursor desktop auth.

## 2026-08-18 — First-run finish stays on Focus

Shipped:
- iPhone onComplete already opened Focus. Guard now pins that pair and forbids a Blocks finish.

Verified:
- Onboarding current guard + no-trap.

## 2026-08-18 — Setup-needed result repairs first

Shipped:
- Paper `RF · Start · Local result · Setup`: Fix setup primary, Keep using secondary.
- `OnboardingResultActionPlanner`: setupNeeded/degraded → Fix setup; verified/no evidence → See Premium.
- iPhone, iPad, and Mac result pages mount the planner. Keep using still finishes first-run.
- Setup-needed card says Fix setup to try again, not after onboarding.

Verified:
- Planner proofs twice (9/9).
- Onboarding current guard + no-trap.
- iOS + Mac BUILD SUCCEEDED.
- iPhone setup-needed: Finish setup for protection / Fix setup / Keep using. No See Premium.
- iPhone verified: Protection verified / See Premium / Keep using.
- iPad and Mac setup-needed: Fix setup primary.

Deferred:
- iPad QA still shows a leftover Open in ReFocus sheet.
- Physical Device Activity / Safari / signed NE.


## 2026-08-18 — First-run result does not claim active here

Shipped:
- Paper `RF · Start · Local result`: verified title is a receipt, not a block claim.
- `OnboardingProofHonestyPlanner` titles: Protection verified / Some protection needs attention / Finish setup for protection / Nothing was verified.
- Preparing never verifies. Failed Safari is setup needed.
- iPhone and Mac result pages use the planner title plus `verifiedBoundary`.

Verified:
- Planner proofs twice against shipped sources.
- Onboarding current guard.
- iOS + Mac BUILD SUCCEEDED.
- iPhone `onboarding-result-verified`: LOCAL RESULT / Protection verified / This result reports only what this device returned. It does not assume blocking worked. / QA preview — not a live protection receipt. No “Protection is active here”.

Deferred:
- Setup-needed result still sells Premium first.
- Physical Device Activity / Safari / signed NE.

## 2026-08-18 — First-run adds sites, not packs

Shipped:
- Paper `RF · Start · Choose blockers`: apps row + Sites add field. No starter packs.
- iPhone and Mac onboarding blockers write one typed domain through `websiteSyncManager.addWebsite`.
- `OnboardingSiteAddPlanner` reuses Sites honesty. Saved is not blocked.

Verified:
- Onboarding contracts (current guard, quick-add, preset packs retargeted).
- Planner proofs twice against shipped sources.
- iOS + Mac BUILD SUCCEEDED.
- iPhone `onboarding-blockers`: Blockers, Choose what pulls you away, Start small. Change later., iPhone apps / Choose, Sites / Add sites for Focus. / website.com / Add, Continue. No Social/Video packs.

Deferred:
- Dead Sites starter-pack helpers still sit unmounted in WebsiteListView / MacWebsitesView.
- Physical Device Activity / Safari / signed NE.

## 2026-08-18 — Schedule rows say Locked

Shipped:
- A locked saved schedule shows `HowStrictPlanner.lockedTitle` (`Locked`), not Strict.
- Idle Soft/Locked and the editor Lock row already used that language.

Verified:
- 315/315 twice.
- iOS + Mac BUILD SUCCEEDED.

Deferred:
- Onboarding still offers site starter packs.
- Physical Device Activity apply of a newly saved schedule.

## 2026-08-18 — Unused schedule templates deleted

Shipped:
- `ScheduleStarterTemplate` and `starterTemplates` removed from `FocusSchedule`.
- New schedule is the only add path. Contracts no longer require unused template theater.

Verified:
- 315/315 twice.
- iOS + Mac BUILD SUCCEEDED.

Deferred:
- Onboarding still offers site starter packs.
- Schedule rows still say Strict instead of Locked.
- Physical Device Activity apply of a newly saved schedule.

## 2026-08-18 — Suggested times is gone

Shipped:
- `SmartSchedulingView` and `SmartSchedulingManager` deleted.
- Schedule list no longer sheets Suggested times. A `smart-scheduling` deep link opens the pick list.
- When is still New schedule → editor.

Verified:
- 315/315 twice.
- iOS + Mac BUILD SUCCEEDED.
- iPhone `smart-scheduling`: Schedule, When Focus will block., New schedule / Add. No Suggested times.

Deferred:
- Unused `ScheduleStarterTemplate` model still sits in FocusSchedule.
- Onboarding still offers site starter packs.
- Physical Device Activity apply of a newly saved schedule.

## 2026-08-18 — Dead schedule helpers gone

Shipped:
- Unmounted Suggested/template/handoff/overview helpers are gone from `ScheduleListView`.
- Live refusal card, proof-test gate, sync failure, and Device Activity register-or-disable stay.
- Contracts that pinned the deleted handoff (`Run 60s Test`, all-ledger setup-gate AND, stale `activateScheduleIfReady(foundActiveSchedule)`) now pin the live union + row test.

Verified:
- 315/315 twice.
- iOS + Mac BUILD SUCCEEDED.
- iPhone schedules: Schedule, When Focus will block., New schedule / Days, time, and blocks. / Add. No Suggested.

Deferred:
- Smart Scheduling Suggested times still opens from a deep link.
- Physical Device Activity apply of a newly saved schedule.

## 2026-08-18 — Schedule list matches Paper

Shipped:
- Paper `RF · iOS 12 — Schedule · Pick`: Schedule, When Focus will block., one New schedule Add row.
- Suggested templates, template handoff, and the overview glass card no longer mount.
- New schedule is always the add path. Saved rows still persist through `ScheduleManager` / the editor.

Verified:
- 315/315 twice.
- iOS + Mac BUILD SUCCEEDED.
- iPhone schedules launch: Schedule, When Focus will block., New schedule / Days, time, and blocks. / Add. No Suggested.

Deferred:
- Dead template helpers still sit unmounted in ScheduleListView.
- Mac QA snapshot of `schedules` still lands on idle (sheet is not in the snapshot route).
- Physical Device Activity apply of a newly saved schedule.

## 2026-08-18 — Emergency exit is not a second lock

Shipped:
- Paper `RF · iOS 16 — Emergency exit`: title, when line, Focus lock, Fixed $1.99. No toggle.
- `HardModeSettingsView` dropped mesh, Strict Mode toggle, and confirmation sheet. Commitment + $1.99 receipt always apply to locked Focus.
- `HowStrictPlanner.resolvedChoice` no longer seeds from mode or global Strict. Idle persist is the only session seed.

Verified:
- 315/315 twice.
- iOS + Mac BUILD SUCCEEDED.
- iPhone `hard-mode`: Emergency exit, Used when a Focus is locked., Focus lock tiers, Fixed $1.99. No Soft/Strict toggle.

Deferred:
- Suggested schedule templates under the list Add row.
- Mac QA snapshot of hard-mode still lands on Settings (sheet not in snapshot route).

## 2026-08-18 — How-strict has one owner

Shipped:
- Settings no longer has a Session Lock / Soft sessions toggle. That row is Emergency exit (opens HardMode settings). Soft/Locked lives on idle.
- Focus mode editor no longer mounts a Soft/Locked toggle.
- Idle persist + schedule Lock row remain the how-strict decisions.

Verified:
- 315/315.
- iOS BUILD SUCCEEDED.
- Settings first viewport has no Session Lock toggle.

Deferred:
- HardMode settings still has its own Strict Mode enable toggle inside Emergency exit.
- Suggested schedule templates under the list Add row.

## 2026-08-18 — Sites first viewport has no starter lists

Shipped:
- Paper `RF · iOS 14 — Blocks · Sites` is Sites + honesty + add. Empty first viewport matches that.
- iOS `WebsiteListView` and Mac `MacWebsitesView` no longer mount starter lists, empty starter stacks, or pack handoff cards.
- Add still goes through `websiteSyncManager.addWebsite`.
- Empty copy stays `WebsiteInteriorHonestyPlanner` (`Add sites for Focus.`). Never claims blocked.

Verified:
- 315/315 twice.
- iOS + Mac BUILD SUCCEEDED.
- iPhone empty Sites: Sites, Add sites for Focus., add field. No Starter lists.
- Mac empty Sites: same.

Deferred:
- Settings / Focus Modes still have a second lock toggle.
- Dead starter-pack helpers may still sit unmounted in the Sites files.

## 2026-08-18 — How-strict on start and schedule

Shipped:
- Paper idle: Soft | Locked under duration. Paper editor: Lock row after Blocks.
- `HowStrictPlanner`: persist last session choice; seed from mode/global only when unset; Locked requires Plan; start uses the idle choice.
- Idle instrument shows Soft / Locked. Start no longer opens a confirmation sheet.
- Schedule editor first viewport is Time / Days / Blocks / Lock / Save. Lock is no longer buried in Blocks.
- Lock means cannot leave early / cannot turn the schedule off early. It does not claim apps or sites are blocked.

Verified:
- 315/315 twice.
- iOS + Mac BUILD SUCCEEDED.
- iPhone idle: Soft selected, Locked available (`launch-how-strict-idle-iphone-4.png`).
- iPhone editor: Lock / Can turn off early (`launch-how-strict-schedule-iphone.png`).
- Mac idle: Soft | Locked on the instrument (`launch-how-strict-idle-mac.png`).

Deferred:
- Settings / Focus Modes still have a second lock toggle and mesh confirmation.
- Physical Screen Time / Safari / signed Mac filter.
- Empty Sites still shows starter lists.

## 2026-08-18 — Blocks interiors (what to block)

Shipped:
- Paper `RF · iOS 14 — Blocks · Sites` and `RF · iOS 15 — Blocks · Apps`.
- `WebsiteInteriorHonestyPlanner`: Sites title; Saved vs Blocked now only with a session receipt; simulator never claims blocked.
- Website list first viewport: Sites, honest subtitle, add, rows. Test-row and empty paywall prompt no longer mount first.
- App picker: dropped mesh gradient and glass header. Mac Apps header is title + Choose/Edit.
- Add still persists through `websiteSyncManager.addWebsite`. App selection still persists through `blockEnforcementManager.updateAppSelection`. Mac apps still use the picker.

Verified:
- 308/308 twice.
- iOS + Mac BUILD SUCCEEDED.
- iPhone Sites: Sites, Chrome-still-opens honesty, Saved rows (not Blocked now).
- iPhone Apps: Apps, Choose, Screen Time honesty.

Deferred:
- Physical Safari / Screen Time / signed Mac filter apply of a newly added target.
- Starter lists still sit under empty Sites.

## 2026-08-18 — Active session stays on the instrument

Shipped:
- Paper `RF · iOS 06 — Focus · Active · Instrument`: huge remaining time, Extend, blockers, Leave early.
- `FocusActiveView` matches idle: no glass card, no progress bar, no “This iPhone needs setup” paragraph.
- iPhone active uses that instrument. Mac live session uses the same `FocusActiveView` instead of the scrolling dashboard.
- Protection row stays identity + count. Setup is a status, not a clipped title.

Verified:
- 303/303 twice.
- iOS + Mac BUILD SUCCEEDED.
- iPhone `active-session` launch: 58:00, Extend, 5 saved sites, Leave early. No old Focus dashboard.
- Mac QA snapshot is the idle instrument (session start is delayed 0.45s after snapshot). Mac live window capture is blocked here (`screencapture -l` cannot grab the window).

Deferred:
- Physical Screen Time / Safari enforcement of a live session.
- Mac live-window screenshot.

## 2026-08-18 — When to block (Schedule editor)

Shipped:
- Paper `RF · iOS 13 — Schedule · Edit`: New schedule, Time, Days, Blocks, Save.
- Editor first viewport is those three rows. Time/Days/Blocks open sheets. Save still calls `ScheduleManager.addSchedule` / `updateSchedule`.
- Empty name becomes `Weekdays · 9:00 AM – 5:00 PM` via `ScheduleEditorCopyPlanner`.
- Deleted mesh, style picker, name field, summary card.
- `VerifyPremiumLanguageConsistencyContract` pins the live emergency-exit Premium copy.

Verified:
- 303/303 twice.
- iOS + Mac BUILD SUCCEEDED.
- iPhone launch: editor matches Paper (`implementer/launch-schedule-editor-iphone-final.png`).

Deferred:
- Physical Device Activity apply of a newly saved schedule.
- Suggested templates still under the list Add row.

## 2026-08-18 — When to block (Schedule list)

Shipped:
- Idle Schedule and `refocus://open?screen=schedules` open `ScheduleListView`. They no longer flip Focus into schedule mode or remount the old dashboard (wordmark, Saved sites, Now/Schedule, glass hero).
- Paper `RF · iOS 12 — Schedule · Pick`: title, when line, one Add row.
- List header matches Blocks: `Schedule` / `When Focus will block.` Empty row is `New schedule`.
- Deleted Focus `scheduleSetupHeroCard`. iPad Schedule is a route, not a Now/Schedule mode toggle.
- Suggested row subtitles no longer clip (`5 si…` gone).
- Schedule deep links replay after Focus mounts.

Verified:
- 298/298 twice.
- iOS + Mac BUILD SUCCEEDED.
- iPhone launch: Schedule list, not Focus schedule mode. Screenshot `implementer/launch-schedule-list-iphone-final.png`.

Deferred:
- Schedule editor (still name + mesh + style/gradient + blocking form).
- Suggested templates still sit under the Add row.
- Physical Device Activity apply, signed Mac filter, live two-device schedule sync.

## 2026-08-18 — Pick what to block

Shipped:
- Blocks pick list (Paper `FDW-0`): title, Sites, Apps. No ProtectionTruth claim on the pick screen.
- `BlocksLaneHonestyPlanner` for Choose / Allow Screen Time / Add / Turn on Safari / Set up Mac / Turn on Mac / Saved.
- Deleted unused `BlockCard`. iPad rail copy is pick, not “target setup”.
- Activity/idle icon stacks no longer clip “Saved sites and apps” into “aved…”. Reserved 72pt and clipped.

Verified:
- 297/297 twice (`implementer/unit-tests.log`, `unit-tests-2.log`).
- iOS + Mac BUILD SUCCEEDED.
- iPhone launch: Blocks shows Sites **Saved** / iPhone apps **Choose**. Activity shows **5 sites** without clipped title.

Deferred:
- Physical Screen Time picker, signed Mac filter, live two-device site match.
- Website list and app picker interiors (existing persist/apply paths).

## 2026-08-18 — Schedule first viewport

Shipped:
- Schedule list empty is title + add, no decorative gradient or hero object.

Verified:
- `VerifyScheduleFirstViewportSimplicityContract` passed.
- Incremental iOS BUILD SUCCEEDED.

Deferred:
- Schedule editor apply path on hardware; leftover setup/sync/proof cards still mount when they have content.

## 2026-08-18 — Instrument start (prior)

Focus idle is time + one duration + blockers + Start. Mac idle dropped header/toggle/glass. Paper atlases deleted except idle + repair pipes.
