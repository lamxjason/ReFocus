# DESIGN.md

Leftover unused `startScheduleNow` stays deleted. Live `startScheduleProofTest` / `startManualSchedule` stay.

Leftover unused `focusTimeByDevice` / `sessionsByDevice` stay deleted. Live `completionRate` stays.

Leftover unused `pearSignal` / `tideSignal` / `inkLine` stay deleted. Live `sunSignal` / `roseSignal` stay.

Leftover unused `hasAuthenticatedSession` stays deleted. Live Watch `authenticatedUserId` stays.

Leftover unused `displayHero` stays deleted. Live DesignSystem `enum Typography` / `displayTitle` / `displayHeadline` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `macMinWidth` / `macMinHeight` stays deleted. Live DesignSystem `buttonHeight` / `primaryActionWidth` / `instrumentMaxWidth` / `iOSReadableMaxWidth` / `iOSFocusedMaxWidth` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `sidebarWidth` stays deleted. Live DesignSystem `buttonHeight` / `primaryActionWidth` / `instrumentMaxWidth` / `iOSReadableMaxWidth` / `iOSFocusedMaxWidth` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `isAccountabilityEnabled` stays deleted. Live Accountability `setEnabled` / `fetchConfig` / `fetchPartnerships` / `subscribe` / `partnerships` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `borderFocused` stays deleted. Live DesignSystem `textMuted` / `textTertiary` / `background` / elevated / card stay. Leftover unused `accentGradient` stays deleted. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `deviceAdd` stays deleted. Live `Website.addDomain` / Premium `devicePair` / `deviceSync` / `helpDisclosure` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `staleOtherDevices` stays deleted. Live `recentOtherDevices` / `hasRecentlySeenOtherDevice` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `crossDeviceReadiness` stays deleted. Live Activity ready targets stay `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `timerMedium` stays deleted. Live `timerLarge` / `timerSmall` stay. Live DesignSystem.Typography stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `readyApplicationTokens` / `readyCategoryTokens` / `readyWebDomainTokens` stays deleted. Live Activity ready targets stay `readyWebsiteDomains` / `readyLocalAppTargetCount` / `activityReadyTargetsIconStack`. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `otherDeviceShortTitle` stays deleted. Live `currentDeviceShortTitle` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Live Blocks / Settings pair copy names both devices only after a catalog identity resolved. Connected-devices saved-sites account detail and mismatch detail go through `livePairDetail`. Unknown apps and example.com stay device-local.

Leftover unused `whatHappenedNote` / `feedbackCollectedAt` stay deleted. Live OverrideRecord `regretRating` / `focusedTimeFormatted` stay.

Leftover unused `websiteSyncTechnicalErrorDetail` stays deleted. Live `websiteSyncIssueSummary` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `websiteSyncUserFacingErrorDetail` stays deleted. Live `websiteSyncIssueSummary` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `connectedDevicesCurrentDeviceSentenceLabel` stays deleted. Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `connectedDevicesOtherDeviceFirstViewportStatus` stays deleted. Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `connectedDevicesCurrentDeviceFirstViewportStatus` stays deleted. Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `connectedDevicesShouldShowListChoicePreview` / `connectedDevicesListChoicePreview` stays deleted. Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `connectedDeviceWebsitePolicyProofStatus` stays deleted. Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `connectedDeviceSavingStatus` stays deleted. Live `connectedDevicesSavedSitesAccountStatus` stays. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `syncHealthPrimaryActionIcon` stays deleted. Live `syncHealthPrimaryActionTitle` / `runSyncHealthPrimaryAction` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `dataPrivacyExportCopiedText` stays deleted. Live Data & Privacy Copy/Copied / `dataPrivacyExportCopiedAt` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `localProtectionResetNonSyncedDataCopy` stays deleted. Live local protection reset confirmation copy / `localProtectionResetDetailText` / `localProtectionResetStatusText` stay. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `runtimeProofUnprovenCopy` stays deleted. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay.

Leftover unused `diagnosticsLastCheckedText` stays deleted. Live Settings eyebrow / See plan / launchReadiness / Notifications sheet stay. Live `isMinimalModeEnabled` stays.

Leftover unused `shouldShowRewardPopups` stays deleted. Live `isMinimalModeEnabled` stays.

ReFocus start, blockers, and active session.

A reference changes this file once. Do not restyle one screen from a screenshot.

## Bar

Opal or better on how little it asks, not feature count. Easy. Beautiful. Native. Dark by default.

## References

Steal hierarchy and restraint. Do not copy screens.

| Source | What we take | What we leave |
| --- | --- | --- |
| Opal | One object. Time is the only hero. Blockers are identity, not a dashboard. | Session theater, packs, readiness copy |
| Linear | One row. No badge chrome. Verbs, not status pills | Desktop density on iPhone |
| OpenAI | One primary action. No decorative glyph in the CTA | Chat chrome |
| Calm | Account, plan, settings, quiet support only | Focus start language |
| Linear | First-run is title, one line, one verb. No checklist of later steps | Workspace setup, issue chrome |

Inspected Opal start/active: [setup](https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f), [session](https://mobbin.com/screens/c355b42f-3141-4e99-baf4-4e0c1f04ed75), [remaining](https://mobbin.com/screens/ff6f576c-2e5d-4fbd-ad98-599b618879ce). First-run restraint from Linear (title + Continue) and OpenAI [welcome](https://mobbin.com/explore/screens/f0f5c405-c0b1-4642-8737-d2006812a442). Mobbin MCP was not authenticated in this pass; those URLs were read, not copied as screens.

## One start surface

Time. Duration. Soft or Locked. Blockers. Start.

No wordmark. No Now/Schedule toggle. No glass card. No play icon on Start. No session-window line. Schedule is its own surface.

Leftover unused `PulsingModifier` stays deleted. Live Schedule banner and idle Schedule footer stay.

Leftover unused hero objects stay deleted. Time is the only hero.

Start uses the primary action size token. The instrument uses the instrument max width token.

Idle and active share one token-owned press style. Leftover duplicate idle/active press styles stay deleted.

Leftover unused `focusPress` static convenience stays deleted. Live Focus stays `FocusPressButtonStyle()`.

Leftover unused modes picker mount stays deleted. Deep links do not remount `showingModesPicker` / `FocusModesView` sheet. How-strict stays Soft or Locked. Mode save stays.

Leftover unused end-schedule delay sheet stays deleted. Live leave-early stays `showingEndDelay`. Live Schedule stays the list sheet from Start.

Leftover unused `endScheduleEarly()` stays deleted. Live `mayEndOrDelete` and live leave-early stay.

Leftover unused `ScheduleEndedView` / `resumeSchedule` / skip helpers / break helpers stay deleted. Nothing sets `endedSchedule`. Live `mayEndOrDelete` and live leave-early stay.

Leftover unused `hasLocalScheduleTargets` stays deleted. Live `scheduleHasScreenTimeTargets` stays.

Leftover unused `hasActiveStrictSchedule` stays deleted. Live `isCurrentlyActive` / `mayEndOrDelete` stay.

Leftover unused `scheduleHeroTitle` / `scheduleIdleSubtitle` / `schedulePickerSelection` / leftover schedule copy constants stay deleted. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay.

Leftover unused `scheduleMayUseNextFallback` stays deleted. Live `scheduleMayShowActiveNow` / `scheduleRowMayShowActive` stay.

Leftover unused `defaultFocusDuration` stays deleted. Leftover unused `matchingIdlePreset` stays deleted. Live preferred duration stays `PreferredFocusDurationPlanner` / `loadPreferredFocusDuration`. Live FocusIdleView / FocusActiveView / duration picker stay.

Routines reuse a duration and a block list. They do not own Soft or Locked. No starter packs. Sites have no starter packs. The editor is name, duration, blocks, Save.

Start is the route title: Start Focus, or the repair verb (Allow Screen Time, Turn on Safari, Set up Mac, Turn on Mac). Start does not run until that pipe is on.

## Blockers row

Identity plus receipt. Sites header has no blocked-now badge. Start is the receipt.

- Identity: real app/site marks and a count (`5 sites`, `3 apps, 5 sites`).
- Leftover unused `appTokenRail` stays deleted. Leftover unused overflow badge stays deleted. Live blockers stay `focusProtectionIconStack`.
- Receipt: only when a pipe is off or a live session is unconfirmed (`Setup`, `Waiting`, `Check` plus the honest line).
- Idle never says blocked.
- Active never says blocked without a device receipt.
- Never say Mac and iPhone from Premium or sign-in alone. That is not enforcement.

Sites list never claims Mac and iPhone from a match or Premium. A mismatch says the lists differ. There is no leftover together row, leftover together copy, leftover together setup card, leftover blocking-test row, leftover Safari/Mac filter notice, leftover linked-device strip, leftover handoff, receipt, proof, or history card, leftover syncNotice, leftover devicePairing chrome, or leftover shared-row helpers. Start is the receipt. Leftover unused list subtitle stays deleted. Leftover unused Mac Sites row added-date stays deleted. The live list has no leftover sign-in, Premium, or other-device line. Leftover unused Mac setup titles, leftover unused search, leftover unused `websiteProtectionTruth`, leftover unused iOS row-action help, leftover mismatch idle support-summary line, leftover unused Sites-local `syncRetryError`, leftover unused Sites receipt recording, and leftover unused `leftoverReceiptReadyTitle` stay deleted. Blocks still shows its own copy. WebsiteSyncManager persist stays.

`FocusBlockersRowPlanner` owns this copy on iPhone and Mac.

## First run

Title. One honesty line. One action. First-run is blockers, then permission only if a chosen pipe is off, then Focus.

Permission can continue to Focus without the pipe. That continue is not a receipt. Start is the repair verb.

No tour. No account. No wordmark. No step count. No eyebrow icon. No glass. No journey checklist. Blocker identity chips stay. The first Start on Focus is the real session.

Premium stays in Settings. Leftover promise, proof, result, Premium, and leftover ready extra first-run steps stay deleted. When the chosen pipe comes on, first-run finishes. No "You're ready to start." Leftover tour and account QA aliases stay deleted. Empty Sites is the add field. It does not sell Mac and iPhone.

## Active session

The same instrument. Remaining time. Extend. The same blockers row. Leave early or the lock/emergency line.

No progress bar. No protection paragraph. Invisible while working.

Leftover unused dashboard progress, protection-level, and remainingTimeText fields stay off the live instrument.

The lock line is text only. No lock glyph.

Leftover unused `ActiveBlockingReasonsView`, `CircularProgress`, and `FocusDurationChip` stay deleted.

Leftover unused `liveBlockingReasons` / `liveBlockingReasonsWithoutPublish` stay deleted. Live shield publish stays.

Leftover unused `expectedSafariRuleCount` stays deleted. Live `safariRulesMaySayActive` stay.

Leftover unused `macScheduleMayListReasons` stays deleted. Live Mac schedule stays `macNonTimerStoreSucceeded` / `mayClaimActive`. Live `macNonTimerMayListReasons` and live shield publish stay.

## Atmosphere

Every live surface sits on `DesignSystem.Colors.background`. Mesh and extra washes are not atmosphere. Calm is copy restraint on account, plan, and settings — not a second backdrop.

Unused leftover `MeshGradientView` stays deleted. Live sheets sit on the background token.

Leftover unused `PremiumButtonStyle` / `PremiumPalette` stay deleted. Live Premium is not restyled from that leftover file.

Leftover unused `AccentCard` / `AccentButton` / `PressableScaleButtonStyle` / `ModeAccent` stay deleted.

Leftover unused `liquidGlassCard` / `glassButton` / `PillButtonStyle` / `cardPadding` / `darkBackground` stay deleted. Live surfaces keep `focusGlassCard`.

Leftover unused `FeatureRow` stays deleted. Live Premium is not restyled.

Leftover unused `PaywallSyncValueStrip` stays deleted. Live Premium mounts `PaywallValueStepList`. Live Premium is not restyled.

Leftover unused `RichGradients` stays deleted. Live surfaces keep DesignSystem tokens. Live Premium is not restyled.

Leftover unused `subtleGradient` / `focusSurfaceGradient` / `linkedDeviceGradient` stay deleted. Leftover unused `accentGradient` stays deleted. Live surfaces keep DesignSystem tokens. Live `accentSoft` stays.

Leftover unused `ReadableContrastPlanner` stays deleted. Live DesignSystem `textMuted` / `textTertiary` stay.

Leftover unused `DynamicTypeTypographyMap` stays deleted. Live ScaledSystemFont / DesignSystem.Typography stay.

Leftover unused `ReFocusSharedListGlyph` stays deleted. Live list glyphs stay `ReFocusLinkMark` / `ReFocusSharedListObject`.

Leftover unused `StreakFreezeIndicator` / `StreakWarningBanner` stay deleted. Leftover unused `showStreakWarnings` stays deleted. Live `isMinimalModeEnabled` stays.

Leftover unused `settingsCard` / `DesignSystem.Effects` stay deleted.

Leftover unused `FocusModeEntity` / `FocusModeQuery` stay deleted. Live Focus Filter stays `ReFocusFocusFilter` / `FocusModeOptionsProvider`. Live shortcuts stay.

Leftover unused `FocusModeManager.createMode` stays deleted. Live mode create stays `addMode`.

Leftover unused `PremiumSessionAccessPolicy` stays deleted. Live strict start stays `HowStrictPlanner` / `grantsPremiumAccess`. Live session stop is not entitlement-gated.

Leftover unused `BypassResult` / `requestBypass` stays deleted. Leftover unused `cancelPostSessionProtection` / `stopPeriodicCheck` / `addCustomWindow` / `toggleWindow` / manager `removeWindow` stay deleted. Leftover unused config `removeWindow` stays deleted. Leftover unused `TimeComponents.noon` stays deleted. Leftover unused `TimeComponents.midnight` stays deleted. Live Guard stays `isProtectionActive` / `startPostSessionProtection` / `checkProtection`. Live window edit stays `config.addWindow` / `updateWindow`. Live TimeComponents hour/minute stay. Live schedule time pickers stay.

Leftover unused `ThemeGradient.tertiaryHex` stays deleted. Live ThemeGradient `primaryHex` / `secondaryHex` stay.

Leftover unused `SocialMetric`, leftover Stats computed helpers, leftover `Log.*.debug`, leftover `Animation.smooth` / `Spacing.section`, leftover AppSelection tokens, leftover `Kind.devices`, leftover AppTheme aliases, leftover `ReFocusBrandIcon.Style`, leftover unlock/accountability DTOs, leftover Hard Mode aliases, leftover review helpers, leftover `QALaunchRouteReleasePolicy`, leftover Stats freeze/goal methods, leftover user-stats XP accessors, leftover `AppTheme.error`, leftover Hard Mode compatibility aliases and unused helpers, leftover Premium override product IDs, leftover `lastSavedReview`, leftover `Colors.error`, and leftover partnership `isActive`/`isPending`/`requestTimeout`, leftover `shouldAutoBlock`, leftover Live Activity helpers, leftover `pendingNotifications`, leftover receipt `activeSessionId`/`lastReceiptError`, leftover `updateWidgetData`, leftover Hard Mode typealiases, leftover `AppWebsiteIdentity`, leftover `pendingInvites`/`isInviteExpired`/`reloadWidget(kind:)`, leftover unlock/accountability DTOs, leftover freeze/goal methods, leftover review helpers, leftover `QALaunchRouteReleasePolicy`, leftover override products, leftover `lastSavedReview`, leftover `Colors.error`, leftover `AppTheme.error`, leftover BrandIcon Style, leftover StatPill/SocialMetric/Log.debug, leftover XP engine/accessors, leftover quotes, leftover glass/XP helpers, leftover Auto-block with Focus Settings section stay deleted. Live brand icon is the timer mark. Settings does not claim system Focus starts blocking.

Leftover unused `FocusSessionCompletionReason` alias stays deleted. Leftover unused `FocusSessionEndReason.naturalExpiry` spelling stays deleted. Live session end reason stays `FocusSessionEndReason`. Live `.expired` stays.

Leftover unused `FocusSession.isCompleted` / `successRate` / `formattedDate` stay deleted. Live `wasCompleted` / `duration` / `formattedDuration` stay. Live Activity / session review stay.

Leftover unused `activityMacAppIcon` stays deleted. Live Activity session rows stay.

Leftover unused main-app `StartFocusControl` / `FocusTimerControl` / `StreakDisplayControl` stay deleted. Live Control Center is the widget bundle. Live Control Center start/stop intents stay.

Leftover unused `StatPill`, Friends `SocialEmptyStateView` / `refocusSocialPanel`, `DestructiveButtonStyle`, `modeAccent`, `Log.Hero` / `Log.Reward`, mode/schedule gradient wrappers, Settings `experienceSection` / `settingsSetupBoundaryRow`, leftover `AccessibilityHelpers` APIs, and the local XP/achievement engine stay deleted. Leftover unused `AccessibilityHelpers` stays deleted. Live social/accountability stays Friends / Family / Mac social. Leave-early has no quote bank. Mac menu bar and Routines sit on the background token; leftover extra washes stay off.

## Honesty

Saved is not blocked. A timer is not a shield. If the other device can still open the app or site, the product failed — fix enforcement, do not restyle the claim.

Adding a catalog site persists its siblings. Removing one row removes that identity. Compile-at-use still expands leftovers, so a single-host delete must not leave a sibling that turns the block back on.

Unknown apps stay on this device. Notes and unread Screen Time titles persist no hosts. A Mac-and-iPhone claim is refused until a catalog identity resolves. Do not invent hosts.

Leftover unused Sites receipt recording, leftover unused leftoverReceiptReadyTitle, and leftover unused Sites-local syncRetryError stay deleted. WebsiteSyncManager persist stays. Live Blocks still records and shows retry error. Live Settings still reads history. Persist honesty leftoverReceiptStatusTitle / leftoverReceiptStatusDetail stays.

Leftover unused `addWebsiteLocal` / `persistAddedWebsiteLocal` stays deleted. Live Sites add stays `WebsiteSyncManager.addWebsite`. Live `persistAddedWebsite` stays.

Leftover unused `restoreWebsitePolicySnapshot` stays deleted. Live addWebsite / persistAddedWebsite / reconcileWebsitePolicyMismatch stay.

Leftover unused Website `policyHistory` / `policyPending` / `policyFingerprint` / `pairedPolicyMatched` / `pairedPolicyPending` / `refreshPolicy` / `safariPrepared` / `setupWarning` and leftover unused Premium `startSetup` stay deleted. Live Website `policy` / `openDomain` / `focusStart` / `devicePair` / `proofRun` and live Premium `setupHandoff` / `safariPrepared` stay.

iPad Settings connected-devices detail does not name Mac and iPhone without a catalog identity.

Leftover mismatch share names both devices only after a catalog identity resolved.

Live Blocks / Settings pair copy names both devices only after a catalog identity resolved. Unknown apps and example.com stay device-local. Do not restyle live settings.

Settings first viewport has one plan action. Billing help lives in About. Leftover unused `premiumSection` wrapper stays deleted.

Leftover unused `connectedDeviceRealtimeProofDetail` stays deleted. Live yearly-plan / paywall / sign-in a11y sell copy stays.

Leftover unused `premiumSetupNextStepTitle` / `premiumPaidWebsiteListText` stay deleted. Live paywall setup titles, PaywallValueStepList, See plan, sign-in panel, and menu-bar sign-in stay.

Leftover unused `primarySyncActionTitle` stays deleted. Leftover unused Settings pairing helpers `connectedDevicesPanelSubtitle` / `websiteSyncPairingDetail` stay deleted. Live See plan / PaywallValueStepList / sign-in panel / Notifications sheet / live launchReadiness stay.

Leftover unused Settings helpers `settingsStatusChip` / `syncProofStrip` / `syncHealthOverallIcon` stay deleted. Exclusive leftover proof-strip helpers stay deleted. Leftover unused `syncHealthOverallColor` stays deleted. Live `latestSuccessfulSyncAt` / See plan / launchReadiness / Notifications sheet / pairing titles / eyebrow stay.

Leftover unused `connectedDevicesFirstViewportDeviceRow` helper stays deleted. Live `connectedDevicesFirstViewportDeviceRows` / `connectedDevicesSavedSitesAccountRow` stay.

Leftover unused Blocks helpers `protectionHeaderNeedsAttention` / `syncIcon` / `syncColor` stay deleted. Live Blocks list, live syncCard, and live receipt display stay.

Leftover unused `macAppsSetupIsReady` stays deleted. Live Mac apps list, live Accessibility, and live picker stay.

Leftover unused `fromRunningApplication` stays deleted. Live Mac terminate / picker / Accessibility stay. Live `BlockedMacApp` init stays.

Leftover unused `isMacAppBlockingEnabled` stays deleted. Live Mac terminate / picker / Accessibility stay. Live `macAppBlocker.isEnabled` / `startBlocking` / `stopBlocking` stay.

Leftover unused `focusEndedScheduleStaysTitle` / `focusEndedScheduleStaysDetail` stays deleted. Live session-end Mac union stays `leftoverSessionApps` / `sessionContributionRemoved`. Live `compiled` / `shouldTerminate` stay.

Leftover unused `containsMatch` stays deleted. Live `BlockedWebsite.matches` / `WebsiteDomainMatcher` stay.

Leftover unused `clearBlockedDomains` stays deleted. Live `updateBlockedDomains` / `disableFilter` / `disableFilterAndWait` stay.

Leftover unused `unregisterAllSchedules` / `loadAllPayloads` stays deleted. Live schedule register / check / enable stay. Live `registerAllSchedules` / `unregisterSchedule` / `updateSchedule` / `loadAllScheduleData` / `savePayloads` stay.

Leftover unused `FamilyGroup.isFull` stays deleted. Live Family uses `memberCount` / `maxMembers`. Live join stays `memberCount >= maxMembers`.

Leftover unused `FamilyManager.removeMember` stays deleted. Live Family `memberCount` / `join` stay.

Leftover unused `setRequiredApprovals` / `revokePartnership` / `createUnlockRequest` / `cancelRequest` / `approveRequest` stay deleted. Live Accountability `setEnabled` / fetch stay.

Leftover unused `UnlockApproval` stays deleted. Live `UnlockRequest` stays.

Leftover unused `UnlockRequest.create` stays deleted. Live `UnlockRequest` stays. Live Accountability `setEnabled` / fetch stay.

Leftover unused AccountabilityConfig `requiredApprovals` / `requestTimeoutMinutes` / `cooldownMinutes` / `allowProximityUnlock` stay deleted. Live `isEnabled` stays.

Leftover unused AccountabilityPartnership `inviteCode` / `inviteExpiresAt` / `acceptedAt` / `revokedAt` stay deleted. Live partnership `status` / `activePartners` stay.

Leftover unused Accountability `lastRequestTime` / `lastRequestKey` stay deleted. Live Accountability `setEnabled` / fetch stay.

Leftover unused `setStrictModeEnabled` / `setMinimumCommitmentMinutes` / `recordExit` / `setWeeklyGoalHours` stay deleted. Live settings properties / `pushSettings` stay.

Leftover unused `appsSurviveQuit` / `mayClaimStayBlockedUntilEnd` / `scheduleActiveDetail` stay deleted. Leftover unused `appsNeedProcessCopy` / `sitesSurviveCopy` / `sitesNeedFilterCopy` / `mixedSurviveCopy` stay deleted. Live Mac background-when stays `websitesSurviveQuit` / `shouldRegisterLoginRelaunch` / login relaunch copy / `guardNeedsProcessCopy`.

Leftover unused `weekdayLogSuffix` stays deleted. Live Device Monitor schedule apply stays.

Leftover unused `compactDurationLabel` / `activityWeekday` stay deleted. Live ScheduleWindowPlanner `contains` / `durationMinutes` stay.

Leftover unused `startSyncedOrLocal` stays deleted. Live `startSyncedOrLocalResult` stays.

Leftover unused `startEnforcement` stays deleted. Live session start stays `activate(for:)`. Live `stopEnforcement` stays.

Leftover unused `activateSchedule` stays deleted. Live schedule start stays `activateSchedules`. Live `deactivateSchedule` stays.

Leftover unused `signalBlue` / `signalCoral` / `signalAqua` / `signalLilac` stay deleted. Live `pearSignal` / `tideSignal` / `sunSignal` stay.

Leftover unused `signalBlue` / `signalCoral` / `signalAqua` / `signalLilac` stay deleted. Live `pearSignal` / `tideSignal` / `sunSignal` stay.

Leftover unused `fitsAppleLimit` / `shouldPersistEnabled` / `shouldApplyIntervalFallback` stay deleted. Leftover unused `appleActivityLimit` stays deleted. Live `activityNames` / `payloadKey` / `guardWindowRegistrationSucceeded` stay.

Leftover unused `commandTargetsCurrentSession` / `shouldAdoptAuthoritativeState` stay deleted. Live `expectedSessionId` stays.

Leftover unused `fetchPrecedesRetry` stays deleted. Live `foregroundSteps` stays.

Leftover unused `transportRetry` stays deleted. Live mutation ID / version stay.

Mac menu bar presence copy names both devices only after a catalog identity resolved.

Activity weekly share and session-row site labels name both devices or say blocked only after identity or an enforcement receipt. Selected is not protected.

Routines and Schedule pending-save copy name both devices only after a catalog identity resolved.

iPad Activity context does not name Mac and iPhone as a history fact.

Live notification copy may say blocked only after the platform enforced. Names Mac and iPhone only after a catalog identity resolved. Unknown apps and example.com stay device-local.

Leftover unused family lock approved / member-joined / session-reminder notification copy stays deleted. Leftover unused `cancelAllNotifications` / `cancelNotification` stay deleted. Leftover unused Settings Reminders toggle / `showDailyReminders` stay deleted. Leftover unused `showStreakWarnings` stays deleted. Live family lock request, family lock ended, streak milestone, and Mac terminate notification stay. Live `isMinimalModeEnabled` stays.
