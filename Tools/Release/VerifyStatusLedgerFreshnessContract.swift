import Foundation

enum StatusLedgerFreshnessError: Error, CustomStringConvertible {
    case missingFile(String)
    case staleLedger(String)

    var description: String {
        switch self {
        case .missingFile(let path):
            return "Missing file: \(path)"
        case .staleLedger(let message):
            return message
        }
    }
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

func source(_ path: String) throws -> String {
    let url = root.appendingPathComponent(path)
    guard FileManager.default.fileExists(atPath: url.path) else {
        throw StatusLedgerFreshnessError.missingFile(path)
    }
    return try String(contentsOf: url, encoding: .utf8)
}

func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else {
        throw StatusLedgerFreshnessError.staleLedger(message)
    }
}

let developmentStatus = try source("DEVELOPMENT_STATUS.md")
let physicalQA = try source("PHYSICAL_DEVICE_QA.md")
let designQA = try source("DESIGN_QA.md")
let mobbinReferences = try source("MOBBIN_REFERENCES.md")

let staleNotStartedClaims = [
    "DeviceActivityMonitor extension (background schedule blocking)",
    "Push notifications (streak warnings, achievements)",
    "Focus Friend-style companion character",
    "Social features (leaderboards, challenges)",
    "Smart scheduling (ML-based suggestions)",
    "ReFocusActivityReport extension",
    "Widget for home screen"
]

for claim in staleNotStartedClaims {
    try require(
        !developmentStatus.contains("- [ ] \(claim)"),
        "DEVELOPMENT_STATUS.md still lists implemented work as not started: \(claim)"
    )
}

try require(
    developmentStatus.contains("### Implemented / Needs Runtime Proof") &&
        developmentStatus.contains("DeviceActivityMonitor extension for background schedule blocking is source/build/embedding verified") &&
        developmentStatus.contains("Local notification flows exist") &&
        developmentStatus.contains("FocusHero avatar/equipment/evolution source is retired") &&
        developmentStatus.contains("Social/accountability surfaces exist") &&
        developmentStatus.contains("Smart scheduling exists as history-based suggestions") &&
        developmentStatus.contains("ReFocusActivityReport extension exists and builds") &&
        developmentStatus.contains("Home/Lock Screen widgets and Control Center controls exist"),
    "DEVELOPMENT_STATUS.md must separate implemented-but-runtime-gated work from not-started work."
)

try require(
    developmentStatus.contains("Remote push notification delivery pipeline through APNs") &&
        developmentStatus.contains("True ML-based scheduling model") &&
        developmentStatus.contains("Apple Watch companion"),
    "DEVELOPMENT_STATUS.md must keep genuinely future work explicit."
)

try require(
    developmentStatus.contains("Settings Policy Sync Readiness Fix") &&
        developmentStatus.contains("deviceSyncIsReady"),
    "DEVELOPMENT_STATUS.md must record the Settings policy-sync readiness regression fix."
)

try require(
    developmentStatus.contains("Realtime Subscription Lifecycle Fix") &&
        developmentStatus.contains("subscriptionID") &&
        developmentStatus.contains("VerifyRealtimeSubscriptionLifecycleContract.swift"),
    "DEVELOPMENT_STATUS.md must record the retry-safe realtime subscription lifecycle fix."
)

try require(
    developmentStatus.contains("Mobbin-Referenced Sync Proof Header") &&
        developmentStatus.contains("latestSuccessfulSyncAt") &&
        developmentStatus.contains("WebsiteSyncManager.lastSyncedAt"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced sync proof header work."
)

try require(
    developmentStatus.contains("Mobbin-Referenced Annual Paywall Setup Preview") &&
        developmentStatus.contains("paidSetupPreviewSection") &&
        developmentStatus.contains("VerifyPremiumSetupCompletionContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced annual paywall setup preview."
)

try require(
    developmentStatus.contains("Premium Annual Value Paywall") &&
        developmentStatus.contains("annualValueProofSection") &&
        developmentStatus.contains("VerifyPremiumAnnualValuePaywallContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced premium annual value paywall work."
)

try require(
    developmentStatus.contains("Premium Subscription Control") &&
        developmentStatus.contains("Manage Subscription") &&
        developmentStatus.contains("VerifyPremiumSubscriptionControlContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced premium subscription control work."
)

try require(
    developmentStatus.contains("Website Focus Safari Mac Setup Test Copy") &&
        developmentStatus.contains("Safari setup") &&
        developmentStatus.contains("Turn on Safari before Focus can block saved sites.") &&
        developmentStatus.contains("VerifyWebsiteBlockingTestRowSimpleCopyContract.swift") &&
        developmentStatus.contains("SUMMARY total=96 fail=0"),
    "DEVELOPMENT_STATUS.md must record the current Website setup/test copy work."
)

try require(
    developmentStatus.contains("Sync Sign-In Save On Mac iPhone") &&
        developmentStatus.contains("Save on Mac") &&
        developmentStatus.contains("Save on iPhone") &&
        developmentStatus.contains("Add sites after setup.") &&
        developmentStatus.contains("VerifySyncSignInNextStepContract.swift"),
    "DEVELOPMENT_STATUS.md must record the current paid sync sign-in save-device work."
)

try require(
    developmentStatus.contains("App Selection Icon Clarity") &&
        developmentStatus.contains("Selected Screen Time targets now group selected apps, categories, and `Websites`") &&
        developmentStatus.contains("Apps are picked on Mac. Sites can appear on Mac and iPhone.") &&
        developmentStatus.contains("VerifyAppSelectionEditingContract.swift") &&
        developmentStatus.contains("VerifyBlockingRowsUseTargetIconsContract.swift") &&
        developmentStatus.contains("VerifyNativeDeviceIconResetContract.swift"),
    "DEVELOPMENT_STATUS.md must record the current app-selection icon clarity work."
)

try require(
    developmentStatus.contains("Premium Paywall No-Echo Buyer Copy") &&
        developmentStatus.contains("Saved sites on Mac and iPhone.") &&
        developmentStatus.contains("Add sites once. They appear on Mac and iPhone.") &&
        developmentStatus.contains("SUMMARY total=65 fail=0") &&
        designQA.contains("Premium Paywall No-Echo Buyer Copy") &&
        mobbinReferences.contains("Premium Paywall No-Echo Buyer Copy") &&
        physicalQA.contains("Premium Paywall No-Echo Buyer Copy"),
    "Ledgers must record the current Premium paywall no-echo buyer-copy work."
)

try require(
    developmentStatus.contains("Buyer Path No List Jargon") &&
        developmentStatus.contains("Saved sites on Mac and iPhone") &&
        developmentStatus.contains("$99/year. Mac and iPhone.") &&
        developmentStatus.contains("VerifyOpalCalmNoOneListBuyerPathContract.swift") &&
        designQA.contains("Buyer Path No List Jargon") &&
        mobbinReferences.contains("Buyer Path No List Jargon") &&
        physicalQA.contains("Buyer Path No List Jargon"),
    "Ledgers must record the current Opal/Calm no-list buyer-path pass."
)

try require(
    developmentStatus.contains("Opal Calm No Generic Upgrade Copy") &&
        developmentStatus.contains("Yearly plan for saved sites on Mac and iPhone.") &&
        developmentStatus.contains("$99/year. Mac and iPhone.") &&
        developmentStatus.contains("VerifyOpalCalmNoGenericUpgradeCopyContract.swift") &&
        designQA.contains("Opal Calm No Generic Upgrade Copy") &&
        designQA.contains("VerifyOpalCalmNoGenericUpgradeCopyContract.swift") &&
        mobbinReferences.contains("Opal Calm No Generic Upgrade Copy") &&
        mobbinReferences.contains("https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810") &&
        mobbinReferences.contains("https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27") &&
        mobbinReferences.contains("https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c") &&
        physicalQA.contains("Opal Calm No Generic Upgrade Copy") &&
        physicalQA.contains("signed physical iPhone Screen Time/Safari blocking"),
    "Ledgers must record the current Opal/Calm no generic upgrade-copy pass."
)

try require(
    developmentStatus.contains("Connected Devices Opal Calm Plan Row") &&
        developmentStatus.contains("one first-viewport `Saved sites` account row") &&
        developmentStatus.contains("then check again") &&
        developmentStatus.contains("VerifyConnectedDeviceFirstViewportDeviceRowsContract.swift") &&
        designQA.contains("Connected Devices Opal Calm Plan Row") &&
        designQA.contains("VerifyConnectedDevicePlainLanguageContract.swift") &&
        mobbinReferences.contains("Connected Devices Opal Calm Plan Row") &&
        mobbinReferences.contains("https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810") &&
        mobbinReferences.contains("https://mobbin.com/screens/4c9d15dc-9785-4a9b-8c1f-64a17d5c1e27") &&
        physicalQA.contains("Connected Devices Opal Calm Plan Row") &&
        physicalQA.contains("physical blocking and live sync proof still blocked"),
    "Ledgers must record the current Opal/Calm connected-device plan-row pass."
)

try require(
    developmentStatus.contains("Opal Calm Starter Sites No Tiny Upgrade Copy") &&
        developmentStatus.contains("Starter sites saved here. See plan for Mac and iPhone.") &&
        developmentStatus.contains("Starter sites saved here. See plan for iPhone.") &&
        developmentStatus.contains("VerifyOpalCalmStarterSitesNoTinyUpgradeCopyContract.swift") &&
        designQA.contains("Opal Calm Starter Sites No Tiny Upgrade Copy") &&
        designQA.contains("VerifyOpalCalmStarterSitesNoTinyUpgradeCopyContract.swift") &&
        mobbinReferences.contains("Opal Calm Starter Sites No Tiny Upgrade Copy") &&
        mobbinReferences.contains("https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f") &&
        mobbinReferences.contains("https://mobbin.com/screens/1c506fb0-0146-49c2-9cf6-fd8466c9d705") &&
        mobbinReferences.contains("https://mobbin.com/screens/2ce68d6b-40fb-43bb-9868-e0f39df1129c") &&
        physicalQA.contains("Opal Calm Starter Sites No Tiny Upgrade Copy") &&
        physicalQA.contains("does **not** prove StoreKit sandbox purchase"),
    "Ledgers must record the current Opal/Calm starter-sites no tiny upgrade-copy pass."
)

try require(
    developmentStatus.contains("Settings Opal Calm Sentence Case Sections") &&
        developmentStatus.contains("Billing summary") &&
        developmentStatus.contains("Data & privacy") &&
        developmentStatus.contains("VerifySettingsOpalCalmSentenceCaseSectionsContract.swift"),
    "DEVELOPMENT_STATUS.md must record the current Settings Opal/Calm sentence-case sections work."
)

try require(
    developmentStatus.contains("Settings Premium Opal Calm Support Language") &&
        developmentStatus.contains("Help & Support") &&
        developmentStatus.contains("Blocking check") &&
        developmentStatus.contains("Check again") &&
        developmentStatus.contains("VerifySettingsPremiumOpalCalmSupportLanguageContract.swift"),
    "DEVELOPMENT_STATUS.md must record the current Settings/Premium Opal/Calm support language work."
)

try require(
    developmentStatus.contains("Focus Settings Opal Calm Help Language") &&
        developmentStatus.contains("ReFocus Blocking Summary") &&
        developmentStatus.contains("VerifyFocusSettingsOpalCalmHelpLanguageContract.swift"),
    "DEVELOPMENT_STATUS.md must record the current Focus/Settings Opal/Calm help language work."
)

try require(
    developmentStatus.contains("Premium Opal Calm Billing Summary Language") &&
        developmentStatus.contains("ReFocus Billing Summary") &&
        developmentStatus.contains("VerifyBillingAccessReportContract.swift"),
    "DEVELOPMENT_STATUS.md must record the current premium billing summary work."
)

try require(
    developmentStatus.contains("Premium Purchase Trust State") &&
        developmentStatus.contains("Confirming") &&
        developmentStatus.contains("VerifyPremiumPurchaseTrustStateContract.swift"),
    "DEVELOPMENT_STATUS.md must record the premium purchase trust-state work."
)

try require(
    developmentStatus.contains("Runtime Proof Checklist") &&
        developmentStatus.contains("Settings Plain Blocking Check") &&
        developmentStatus.contains("Copy steps") &&
        developmentStatus.contains("VerifyRuntimeProofChecklistContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Settings Plain Blocking Check checklist work."
)

try require(
    developmentStatus.contains("Runtime Proof Test Focus") &&
        developmentStatus.contains("Run Test Focus") &&
        developmentStatus.contains("VerifyRuntimeProofTestFocusContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Runtime Proof Test Focus work."
)

try require(
    developmentStatus.contains("Runtime Proof 60-Second Test Session") &&
        developmentStatus.contains("runtime-proof-test") &&
        developmentStatus.contains("VerifyRuntimeProofTestSessionContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced 60-second runtime proof test-session work."
)

try require(
    developmentStatus.contains("Routed Start Session Preflight") &&
        developmentStatus.contains("startRoutedFocusSession") &&
        developmentStatus.contains("VerifyRoutedStartSessionPreflightContract.swift"),
    "DEVELOPMENT_STATUS.md must record the routed start-session preflight hardening."
)

try require(
    developmentStatus.contains("Settings Data Privacy Export") &&
        developmentStatus.contains("Copy data export") &&
        developmentStatus.contains("VerifySettingsDataPrivacyExportContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Settings Data Privacy Export work."
)

try require(
    developmentStatus.contains("Settings Local Protection Reset") &&
        developmentStatus.contains("Reset app picks") &&
        developmentStatus.contains("VerifySettingsLocalProtectionResetContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Settings Local Protection Reset work."
)

try require(
    developmentStatus.contains("Premium Protection Handoff") &&
        developmentStatus.contains("Setup details") &&
        developmentStatus.contains("VerifyPremiumProtectionHandoffContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced premium protection handoff work."
)

try require(
    developmentStatus.contains("Persistent Premium Protection Setup") &&
        developmentStatus.contains("premiumProtectionSetupPanel") &&
        developmentStatus.contains("VerifyPremiumPersistentSetupGuideContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced persistent premium protection setup work."
)

try require(
    developmentStatus.contains("Premium Setup Honest Policy Copy") &&
        developmentStatus.contains("prepared for active-session proof") &&
        developmentStatus.contains("VerifyPremiumSetupHonestPolicyCopyContract.swift") &&
        designQA.contains("Premium Setup Honest Policy Copy") &&
        designQA.contains("VerifyPremiumSetupHonestPolicyCopyContract.swift") &&
        mobbinReferences.contains("Premium Setup Honest Policy Copy") &&
        mobbinReferences.contains("Ready belongs to verified entitlement, active enforcement, or matched proof states"),
    "Status/design/Mobbin ledgers must record the Premium setup honest-policy-copy pass."
)

try require(
    developmentStatus.contains("Premium Sync Prepared Proof Copy") &&
        developmentStatus.contains("prepared paid sync proof path") &&
        developmentStatus.contains("VerifyPremiumSyncPreparedProofCopyContract.swift") &&
        designQA.contains("Premium Sync Prepared Proof Copy") &&
        designQA.contains("VerifyPremiumSyncPreparedProofCopyContract.swift") &&
        mobbinReferences.contains("Premium Sync Prepared Proof Copy") &&
        mobbinReferences.contains("Paid sync should sell the proof path, not call setup ready before proof.") &&
        physicalQA.contains("Premium sync prepared proof copy") &&
        physicalQA.contains("VerifyPremiumSyncPreparedProofCopyContract.swift"),
    "Status/design/Mobbin/physical ledgers must record the Premium sync prepared-proof-copy pass."
)

try require(
    developmentStatus.contains("Mac Signed App First Action Consistency") &&
        developmentStatus.contains("VerifyMacSignedAppFirstActionConsistencyContract.swift") &&
        designQA.contains("Mac Signed App First Action Consistency") &&
        designQA.contains("VerifyMacSignedAppFirstActionConsistencyContract.swift") &&
        mobbinReferences.contains("Mac Signed App First Action Consistency") &&
        mobbinReferences.contains("https://mobbin.com/screens/67d54a31-7d72-4715-9f8c-46fc3907be61") &&
        mobbinReferences.contains("https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2") &&
        physicalQA.contains("Mac Signed App First Action Consistency") &&
        physicalQA.contains("VerifyMacSignedAppFirstActionConsistencyContract.swift"),
    "Status/design/Mobbin/physical ledgers must record the Mac signed-app first-action consistency pass."
)

try require(
    developmentStatus.contains("Settings Sync State Clarity") &&
        developmentStatus.contains("Sign in to sync") &&
        developmentStatus.contains("VerifySettingsSyncStateClarityContract.swift") &&
        designQA.contains("Settings Sync State Clarity") &&
        designQA.contains("VerifySettingsSyncStateClarityContract.swift") &&
        mobbinReferences.contains("Settings Sync State Clarity") &&
        mobbinReferences.contains("https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2") &&
        mobbinReferences.contains("https://mobbin.com/screens/0bdcfae4-a70b-4fc3-9a05-a07858d2232d") &&
        physicalQA.contains("Settings Sync State Clarity") &&
        physicalQA.contains("Physical runtime remains blocked"),
    "Status/design/Mobbin/physical ledgers must record the Settings sync-state clarity pass."
)

try require(
    developmentStatus.contains("Premium Paywall Purchase Language") &&
        developmentStatus.contains("VerifyPremiumPaywallPurchaseLanguageContract.swift") &&
        developmentStatus.contains("Continue") &&
        designQA.contains("Premium Paywall Purchase Language") &&
        designQA.contains("VerifyPremiumPaywallPurchaseLanguageContract.swift") &&
        mobbinReferences.contains("Premium Paywall Purchase Language") &&
        mobbinReferences.contains("https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810") &&
        mobbinReferences.contains("https://mobbin.com/screens/29eb56e2-5a4e-41bb-bedd-d8a413c4c012") &&
        physicalQA.contains("Premium Paywall Purchase Language") &&
        physicalQA.contains("does **not** prove StoreKit sandbox purchase"),
    "Status/design/Mobbin/physical ledgers must record the Premium Paywall Purchase Language pass."
)

try require(
    developmentStatus.contains("Mac Website Status Plain Label") &&
        developmentStatus.contains("VerifyMacSignedAppPlainCopyContract.swift") &&
        designQA.contains("Mac Website Status Plain Label") &&
        designQA.contains("VerifyMacSignedAppPlainCopyContract.swift") &&
        mobbinReferences.contains("Mac Website Status Plain Label") &&
        mobbinReferences.contains("https://mobbin.com/screens/8a47cf42-3298-45bd-ba48-cf17a8c46fbc") &&
        mobbinReferences.contains("https://mobbin.com/screens/f5e08a54-3ed0-41f4-8177-a4131995717f") &&
        physicalQA.contains("Mac Website Status Plain Label") &&
        physicalQA.contains("Chrome not blocked") &&
        physicalQA.contains("Needs Signed App"),
    "Status/design/Mobbin/physical ledgers must record the Mac website status plain-label pass."
)

try require(
    developmentStatus.contains("Mac Chrome Not Blocked Plain State") &&
        developmentStatus.contains("VerifyMacWebsiteBlockingImpossibleStateContract.swift") &&
        designQA.contains("Mac Chrome Not Blocked Plain State") &&
        designQA.contains("Chrome still opens.") &&
        mobbinReferences.contains("Mac Chrome Not Blocked Plain State") &&
        mobbinReferences.contains("https://mobbin.com/screens/3903210f-504e-4859-bd42-a7aed3fc7862") &&
        mobbinReferences.contains("https://mobbin.com/screens/e63f8388-78d9-4611-82fa-479436bdaeb2") &&
        physicalQA.contains("Mac Chrome Not Blocked Plain State") &&
        physicalQA.contains("Chrome not blocked") &&
        physicalQA.contains("Chrome still opens."),
    "Status/design/Mobbin/physical ledgers must record the Mac Chrome-not-blocked plain-state pass."
)

try require(
    developmentStatus.contains("Schedule Mac Fix Action Trim") &&
        developmentStatus.contains("VerifyScheduleAutomaticPlatformReadinessContract.swift") &&
        designQA.contains("Schedule Mac Fix Action Trim") &&
        designQA.contains("VerifyScheduleAutomaticPlatformReadinessContract.swift") &&
        mobbinReferences.contains("Schedule Mac Fix Action Trim") &&
        mobbinReferences.contains("https://mobbin.com/screens/68bdef62-bf71-41a7-8f7b-5948e1c0653f") &&
        mobbinReferences.contains("https://mobbin.com/screens/8b78333e-ce77-41dc-8c42-24d31d9ae993") &&
        physicalQA.contains("Schedule Mac Fix Action Trim") &&
        physicalQA.contains("scheduled Chrome blocking"),
    "Status/design/Mobbin/physical ledgers must record the schedule Mac fix action trim pass."
)

try require(
    developmentStatus.contains("Sync Sign-In Saved Sites Context") &&
        developmentStatus.contains("VerifySyncSignInSavedSitesContextContract.swift") &&
        designQA.contains("Sync Sign-In Saved Sites Context") &&
        designQA.contains("VerifySyncSignInSavedSitesContextContract.swift") &&
        mobbinReferences.contains("Sync Sign-In Saved Sites Context") &&
        mobbinReferences.contains("https://mobbin.com/screens/454ae3c3-a5e4-45aa-8156-ae85fb026810") &&
        mobbinReferences.contains("https://mobbin.com/screens/a20e0bb1-4df0-4275-83b6-7b2ec095cdf9") &&
        mobbinReferences.contains("https://mobbin.com/screens/5cb0f441-d4e6-4861-adfc-e1832a598fa1") &&
        physicalQA.contains("Sync Sign-In Saved Sites Context") &&
        physicalQA.contains("VerifySyncSignInSavedSitesContextContract.swift"),
    "Status/design/Mobbin/physical ledgers must record the saved-sites sync sign-in context pass."
)

try require(
    developmentStatus.contains("Onboarding Sync Honest Policy Copy") &&
        developmentStatus.contains("VerifyOnboardingSyncHonestPolicyCopyContract.swift") &&
        designQA.contains("Onboarding Sync Honest Policy Copy") &&
        designQA.contains("VerifyOnboardingSyncHonestPolicyCopyContract.swift") &&
        mobbinReferences.contains("Onboarding Sync Honest Policy Copy") &&
        mobbinReferences.contains("Paid onboarding should say prepared before proof"),
    "Status/design/Mobbin ledgers must record the onboarding sync honest-policy-copy pass."
)

try require(
    developmentStatus.contains("Safari Onboarding Honest Enforcement Copy") &&
        developmentStatus.contains("VerifySafariOnboardingHonestEnforcementCopyContract.swift") &&
        designQA.contains("Safari Onboarding Honest Enforcement Copy") &&
        designQA.contains("VerifySafariOnboardingHonestEnforcementCopyContract.swift") &&
        mobbinReferences.contains("Safari Onboarding Honest Enforcement Copy") &&
        mobbinReferences.contains("Enabled extension is not the same as proven blocking"),
    "Status/design/Mobbin ledgers must record the Safari onboarding honest-enforcement-copy pass."
)

try require(
    developmentStatus.contains("Sync sign-in activation cockpit") &&
        developmentStatus.contains("SYNC ACTIVATION") &&
        developmentStatus.contains("VerifySyncSignInActivationCockpitContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced sync sign-in activation cockpit work."
)

try require(
    developmentStatus.contains("Settings Next Step First Viewport") &&
        developmentStatus.contains("compact `Next` card") &&
        developmentStatus.contains("VerifySettingsNextStepFirstViewportContract.swift") &&
        designQA.contains("Settings Next Step First Viewport") &&
        designQA.contains("VerifySettingsNextStepFirstViewportContract.swift") &&
        mobbinReferences.contains("Settings Next Step First Viewport"),
    "Status/design/Mobbin ledgers must record the Settings next-step first-viewport pass."
)

try require(
    developmentStatus.contains("Settings Sync Health Control Room") &&
        developmentStatus.contains("opens as `Next`") &&
        developmentStatus.contains("VerifySettingsSyncHealthControlRoomContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Settings Sync Health Control Room work."
)

try require(
    developmentStatus.contains("Settings Sync History Panel") &&
        developmentStatus.contains("Recent activity") &&
        developmentStatus.contains("VerifySettingsSyncHistoryPanelContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Settings Sync History Panel work."
)

try require(
    developmentStatus.contains("Protection Support Report") &&
        developmentStatus.contains("SUPPORT REPORT") &&
        developmentStatus.contains("VerifyProtectionSupportReportContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Protection Support Report work."
)

try require(
    developmentStatus.contains("Protection Support Privacy Export") &&
        developmentStatus.contains("Copy ID") &&
        developmentStatus.contains("VerifyProtectionSupportPrivacyExportContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Protection Support Privacy Export work."
)

try require(
    developmentStatus.contains("Protection Support Share") &&
        developmentStatus.contains("Share summary") &&
        developmentStatus.contains("VerifyProtectionSupportShareContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Protection Support Share work."
)

try require(
    developmentStatus.contains("Protection Contact Support") &&
        developmentStatus.contains("Contact support") &&
        developmentStatus.contains("VerifyProtectionContactSupportContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Protection Contact Support work."
)

try require(
    developmentStatus.contains("Protection Support Categories") &&
        developmentStatus.contains("Issue category") &&
        developmentStatus.contains("VerifyProtectionSupportCategoryContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Protection Support Categories work."
)

try require(
    developmentStatus.contains("Protection Support Environment") &&
        developmentStatus.contains("Device") &&
        developmentStatus.contains("VerifyProtectionSupportEnvironmentContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Protection Support Environment work."
)

try require(
    developmentStatus.contains("Post-session value proof") &&
        developmentStatus.contains("PROTECTION VALUE") &&
        developmentStatus.contains("VerifyPostSessionValueProofContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced post-session value proof work."
)

try require(
    developmentStatus.contains("Weekly protection report") &&
        developmentStatus.contains("THIS WEEK") &&
        developmentStatus.contains("VerifyWeeklyProtectionReportContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced weekly protection report work."
)

try require(
    developmentStatus.contains("Weekly protection report actions") &&
        developmentStatus.contains("copy/share weekly value summary") &&
        developmentStatus.contains("VerifyWeeklyProtectionReportActionsContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced weekly protection report action work."
)

try require(
    developmentStatus.contains("Activity Opal Calm Weekly Summary Language") &&
        developmentStatus.contains("ReFocus Weekly Summary") &&
        developmentStatus.contains("VerifyActivityOpalCalmWeeklySummaryLanguageContract.swift"),
    "DEVELOPMENT_STATUS.md must record the current Opal/Calm weekly summary language work."
)

try require(
    developmentStatus.contains("Activity next best action") &&
        developmentStatus.contains("Insight -> Evidence -> One CTA") &&
        developmentStatus.contains("VerifyActivityNextBestActionContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Activity next-best-action work."
)

try require(
    developmentStatus.contains("Mac protection empty states") &&
        developmentStatus.contains("Choose Apps") &&
        developmentStatus.contains("named website preset packs") &&
        developmentStatus.contains("VerifyMacProtectionEmptyStateContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Mac protection empty-state work."
)

try require(
    developmentStatus.contains("Mac App Setup Prepared Copy") &&
        developmentStatus.contains("VerifyMacAppSetupPreparedCopyContract.swift") &&
        developmentStatus.contains("Apps on this Mac") &&
        designQA.contains("Mac App Setup Prepared Copy") &&
        mobbinReferences.contains("Mac App Setup Prepared Copy") &&
        mobbinReferences.contains("Mac Apps stays local-list-first"),
    "Status/design/Mobbin ledgers must record the Mac app setup prepared-copy pass."
)

try require(
    developmentStatus.contains("Website Preset Packs") &&
        developmentStatus.contains("Deep work") &&
        developmentStatus.contains("News and shopping") &&
        developmentStatus.contains("VerifyWebsitePresetPacksContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Website Preset Packs work."
)

try require(
    developmentStatus.contains("Website Preset Applied Handoff") &&
        developmentStatus.contains("Pack saved") &&
        developmentStatus.contains("Test Blocking") &&
        developmentStatus.contains("VerifyWebsitePresetAppliedHandoffContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Website Preset Applied Handoff work."
)

try require(
    developmentStatus.contains("Website Preset Honest Policy Handoff") &&
        developmentStatus.contains("Safari rules prepared") &&
        developmentStatus.contains("Network Filter policy prepared") &&
        developmentStatus.contains("VerifyWebsitePresetHonestPolicyHandoffContract.swift") &&
        designQA.contains("Website Preset Honest Policy Handoff") &&
        mobbinReferences.contains("Website Preset Honest Policy Handoff") &&
        mobbinReferences.contains("A starter pack being added means policy exists; it does not prove active blocking."),
    "Status, design QA, and Mobbin ledgers must record the honest website-preset handoff pass."
)

try require(
    developmentStatus.contains("Website Setup Prepared Copy") &&
        developmentStatus.contains("VerifyWebsiteSetupPreparedCopyContract.swift") &&
        developmentStatus.contains("Safari policy prepared") &&
        developmentStatus.contains("Network Filter policy prepared") &&
        designQA.contains("Website Setup Prepared Copy") &&
        mobbinReferences.contains("Website Setup Prepared Copy") &&
        mobbinReferences.contains("Ready` belongs to verified permission, active enforcement, or matched proof states"),
    "Status, design QA, and Mobbin ledgers must record the website setup prepared-copy pass."
)

try require(
    developmentStatus.contains("Website Platform Prepared Status Copy") &&
        developmentStatus.contains("VerifyWebsitePlatformPreparedStatusContract.swift") &&
        developmentStatus.contains("Safari prepared") &&
        developmentStatus.contains("Filter prepared") &&
        designQA.contains("Website Platform Prepared Status Copy") &&
        mobbinReferences.contains("Website Platform Prepared Status Copy") &&
        mobbinReferences.contains("Platform enabled means prepared, not proven ready"),
    "Status, design QA, and Mobbin ledgers must record the website platform prepared-status-copy pass."
)

try require(
    developmentStatus.contains("Onboarding Proof Prepared Copy") &&
        developmentStatus.contains("VerifyOnboardingProofPreparedCopyContract.swift") &&
        developmentStatus.contains("Proof path prepared") &&
        developmentStatus.contains("Start a one-minute test.") &&
        designQA.contains("Onboarding Proof Prepared Copy") &&
        designQA.contains("VerifyOnboardingProofPreparedCopyContract.swift") &&
        mobbinReferences.contains("Onboarding Proof Prepared Copy") &&
        mobbinReferences.contains("First-run readiness is prepared evidence, not proven protection."),
    "Status, design QA, and Mobbin ledgers must record the onboarding proof-prepared-copy pass."
)

try require(
    developmentStatus.contains("Onboarding Website Preset Packs") &&
        developmentStatus.contains("Quick add") &&
        developmentStatus.contains("VerifyOnboardingWebsitePresetPacksContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Onboarding Website Preset Packs work."
)

try require(
    developmentStatus.contains("First Session Next-Best Action") &&
        developmentStatus.contains("local app targets") &&
        developmentStatus.contains("Run 60s Proof") &&
        developmentStatus.contains("VerifyFirstSessionNextActionContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced first-session next-best-action work."
)

try require(
    developmentStatus.contains("Focus Mode Starter Kits") &&
        developmentStatus.contains("Starter routines") &&
        developmentStatus.contains("VerifyFocusModeStarterKitsContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Focus Mode Starter Kits work."
)

try require(
    developmentStatus.contains("Schedule Starter Templates") &&
        developmentStatus.contains("Suggested") &&
        developmentStatus.contains("VerifyScheduleStarterTemplatesContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Schedule Starter Templates work."
)

try require(
    developmentStatus.contains("Schedule Activation Checklist") &&
        developmentStatus.contains("Ready check") &&
        developmentStatus.contains("VerifyScheduleActivationChecklistContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Schedule Activation Checklist work."
)

try require(
    developmentStatus.contains("Schedule 60-Second Test Run") &&
        developmentStatus.contains("Run 60s Test") &&
        developmentStatus.contains("VerifyScheduleProofTestRunContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Schedule 60-Second Test Run work."
)

try require(
    developmentStatus.contains("Schedule Test Receipt") &&
        developmentStatus.contains("Schedule Plain Test Record") &&
        developmentStatus.contains("Latest schedule test") &&
        developmentStatus.contains("VerifyScheduleProofReceiptContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Schedule Plain Test Record work."
)

try require(
    developmentStatus.contains("Website Policy Reconcile") &&
        developmentStatus.contains("Reconcile Policy") &&
        developmentStatus.contains("VerifyWebsitePolicyReconcileContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Website Policy Reconcile work."
)

try require(
    developmentStatus.contains("Website Policy Conflict Resolution") &&
        developmentStatus.contains("Pick saved sites") &&
        developmentStatus.contains("Keep iPhone Sites") &&
        developmentStatus.contains("Keep Mac Sites") &&
        developmentStatus.contains("Needs sync") &&
        developmentStatus.contains("Check Account") &&
        developmentStatus.contains("Keep Account Sites") &&
        developmentStatus.contains("VerifyWebsitePolicyConflictResolutionContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced friendly Website Policy Conflict Resolution work."
)

try require(
    developmentStatus.contains("Website Support Actions Tucked Away") &&
        developmentStatus.contains("Mac and iPhone") &&
        developmentStatus.contains("Saved sites") &&
        developmentStatus.contains("Try blocking") &&
        developmentStatus.contains("VerifyWebsiteSupportActionsTuckedAwayContract.swift") &&
        developmentStatus.contains("VerifyWebsiteManualSyncReceiptContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Website support-action simplification work."
)

try require(
    developmentStatus.contains("Website Plain-Language First Viewport") &&
        developmentStatus.contains("Websites") &&
        developmentStatus.contains("Block Together") &&
        developmentStatus.contains("support receipt below the add/list workflow") &&
        developmentStatus.contains("VerifyWebsitePlainLanguageFirstViewportContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Website plain-language first viewport work."
)

try require(
    developmentStatus.contains("Website List Check Plain Language") &&
        developmentStatus.contains("privacy-preserving list fingerprint") &&
        developmentStatus.contains("VerifyWebsitePolicyProofReportContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Website List Check Plain Language work."
)

try require(
    developmentStatus.contains("Runtime Proof Attempt Receipt") &&
        developmentStatus.contains("Settings Plain Blocking Check") &&
        developmentStatus.contains("Blocking check") &&
        developmentStatus.contains("Check again") &&
        developmentStatus.contains("Copy summary") &&
        developmentStatus.contains("VerifyRuntimeProofAttemptReceiptContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Settings Plain Blocking Check work."
)

try require(
        developmentStatus.contains("Minimal Mode Hero Isolation") &&
        developmentStatus.contains("companion lifecycle source removed") &&
        developmentStatus.contains("VerifyMinimalModeHeroIsolationContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Minimal Mode Hero Isolation work."
)

try require(
    developmentStatus.contains("Variable Reward Removal") &&
        developmentStatus.contains("RewardManager.swift` and `RewardPopupView.swift` are deleted") &&
        developmentStatus.contains("VerifyVariableRewardRemovalContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Variable Reward Removal work."
)

try require(
    developmentStatus.contains("Quiet Progress Completion") &&
        developmentStatus.contains("AchievementPopupView.swift` and `LevelUpCelebrationView.swift` are deleted") &&
        developmentStatus.contains("VerifyQuietProgressCompletionContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Quiet Progress Completion work."
)

try require(
    developmentStatus.contains("SwiftPM Test Surface Hygiene") &&
        developmentStatus.contains("model-only SwiftPM test target") &&
        developmentStatus.contains("VerifyPackageManifestTestSurfaceContract.swift"),
    "DEVELOPMENT_STATUS.md must record the SwiftPM package manifest warning cleanup."
)

    try require(
        developmentStatus.contains("App Selection Change Remove Simplicity") &&
        developmentStatus.contains("selected-token rail says `Selected`") &&
        developmentStatus.contains("inline `Deselect all`") &&
        developmentStatus.contains("compact xmark remove action") &&
        developmentStatus.contains("Routine App Editor Plain Language") &&
        developmentStatus.contains("Change apps"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced iOS app-selection deselection affordance."
    )

    try require(
    developmentStatus.contains("App Selection Change Remove Simplicity") &&
        developmentStatus.contains("VerifyAppSelectionDeselectAffordanceContract.swift") &&
        designQA.contains("App Selection Change Remove Simplicity") &&
        designQA.contains("Selected") &&
        designQA.contains("Deselect all") &&
        mobbinReferences.contains("App Selection Change Remove Simplicity") &&
        mobbinReferences.contains("Selected rows should be the object being edited, not hidden picker memory."),
    "Status, design QA, and Mobbin ledgers must record the app-selection selected-state deselect affordance."
)

try require(
    developmentStatus.contains("App Icon Summary De-Cluttering Follow-Up") &&
        developmentStatus.contains("scratch/qa/app-icon-cleanup-20260623/iphone17-focus-clean-icons.png") &&
        designQA.contains("App Icon Summary De-Cluttering Follow-Up") &&
        designQA.contains("Real app artwork now appears once") &&
        mobbinReferences.contains("App Icon Summary De-Cluttering Follow-Up") &&
        physicalQA.contains("App Icon Summary De-Cluttering Follow-Up"),
    "Ledgers must record the latest app-icon de-cluttering pass with screenshot evidence and physical QA boundary."
)

try require(
    developmentStatus.contains("iOS Apps List Editor") &&
        developmentStatus.contains("iPhone") &&
        developmentStatus.contains("Apps on this Mac") &&
        developmentStatus.contains("inline `Deselect all`") &&
        developmentStatus.contains("apps-list-editor") &&
        designQA.contains("iOS Apps List Editor Simplification") &&
        mobbinReferences.contains("iOS Apps List Editor Simplification") &&
        mobbinReferences.contains("selected rows, Deselect all or Remove, then Save"),
    "Status, design QA, and Mobbin ledgers must record the current simplified iOS/macOS app-list editor pass."
)

try require(
        developmentStatus.contains("FocusHero Deprecation") &&
        developmentStatus.contains("companion lifecycle source removed") &&
        developmentStatus.contains("VerifyFocusHeroDeprecationContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced FocusHero deprecation work."
)

try require(
    developmentStatus.contains("FocusHero Source Retirement") &&
        developmentStatus.contains("avatar/equipment/class/evolution source files removed") &&
        developmentStatus.contains("VerifyFocusHeroSourceRetirementContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced FocusHero source retirement work."
)

try require(
    developmentStatus.contains("Calm Default Experience") &&
        developmentStatus.contains("variable rewards removed from the focus-completion path") &&
        developmentStatus.contains("VerifyCalmDefaultExperienceContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Calm Default Experience work."
)

try require(
    developmentStatus.contains("One-Tap Focus Start") &&
        developmentStatus.contains("preferred duration and focus mode") &&
        developmentStatus.contains("VerifyOneTapFocusStartContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced One-Tap Focus Start work."
)

try require(
    developmentStatus.contains("Focus Start Sync Readiness") &&
        developmentStatus.contains("VerifyFocusStartSyncReadinessContract.swift") &&
        developmentStatus.contains("Protection diagnostics"),
    "DEVELOPMENT_STATUS.md must record the Focus start sync-readiness trust fix."
)

try require(
    developmentStatus.contains("Start Session Protection Preflight") &&
        developmentStatus.contains("Protection preflight") &&
        developmentStatus.contains("full active website policy") &&
        developmentStatus.contains("retry website policy sync"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Start session protection preflight work."
)

try require(
    developmentStatus.contains("Mac Focus Start Protection Preflight") &&
        developmentStatus.contains("Mac protection preflight") &&
        developmentStatus.contains("VerifyMacFocusStartReadinessContract.swift") &&
        developmentStatus.contains("Network Filter website enforcement"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Mac Focus start protection preflight work."
)

try require(
    developmentStatus.contains("Start Preflight Prepared Copy") &&
        developmentStatus.contains("VerifyStartPreflightPreparedCopyContract.swift") &&
        developmentStatus.contains("All set. Start Focus.") &&
        designQA.contains("Start Preflight Prepared Copy") &&
        mobbinReferences.contains("Start Preflight Prepared Copy") &&
        mobbinReferences.contains("Prepared start state is not the same as proven blocking"),
    "Status/design/Mobbin ledgers must record the Start preflight prepared-copy pass."
)

try require(
    developmentStatus.contains("Mac and iPhone Blocking Simplification") &&
        developmentStatus.contains("Block Together") &&
        designQA.contains("Mac and iPhone Blocking Simplification") &&
        mobbinReferences.contains("Mac and iPhone Blocking Simplification") &&
        mobbinReferences.contains("https://mobbin.com/flows/68f4feef-9d10-4a55-bee2-e907a859ca4e"),
    "Status/design/Mobbin ledgers must record the June 15 Mac and iPhone blocking simplification pass."
)

try require(
    developmentStatus.contains("Runtime Proof Receipt") &&
        developmentStatus.contains("Activity Plain Value Record") &&
        developmentStatus.contains("BLOCKING CHECK") &&
        developmentStatus.contains("VerifyRuntimeProofReceiptContract.swift") &&
        developmentStatus.contains("Mac and iPhone test"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Blocking Check work."
)

try require(
    developmentStatus.contains("Runtime Proof Receipt Actions") &&
        developmentStatus.contains("Activity Plain Value Record") &&
        developmentStatus.contains("Copy summary") &&
        developmentStatus.contains("Share summary") &&
        developmentStatus.contains("VerifyRuntimeProofReceiptActionsContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Blocking Check Actions work."
)

try require(
    developmentStatus.contains("Runtime Proof Receipt History") &&
        developmentStatus.contains("Activity Plain Value Record") &&
        developmentStatus.contains("From Activity") &&
        developmentStatus.contains("Activity source: History") &&
        developmentStatus.contains("VerifyRuntimeProofReceiptHistoryContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Mobbin-referenced Blocking Check History work."
)

try require(
    developmentStatus.contains("No Implicit Demo State") &&
        developmentStatus.contains("no longer injects hidden test schedules") &&
        developmentStatus.contains("ScheduleManager.preview") &&
        developmentStatus.contains("VerifyNoImplicitDemoStateContract.swift"),
    "DEVELOPMENT_STATUS.md must record the no-implicit-demo-state trust fix."
)

try require(
    developmentStatus.contains("Actionable Realtime Recovery Copy") &&
        developmentStatus.contains("Tap Sync Now") &&
        developmentStatus.contains("upload the local blocklist/domains") &&
        developmentStatus.contains("VerifyActionableRealtimeRecoveryCopyContract.swift"),
    "DEVELOPMENT_STATUS.md must record the actionable realtime recovery copy fix."
)

try require(
    developmentStatus.contains("Policy Proof Pending Action") &&
        developmentStatus.contains("keep the inline `Sync Now` action visible") &&
        developmentStatus.contains("refreshes this device's website-policy proof fingerprint") &&
        developmentStatus.contains("VerifyPolicyProofPendingActionContract.swift"),
    "DEVELOPMENT_STATUS.md must record the policy-proof-pending action fix."
)

try require(
    developmentStatus.contains("Protection Overview Sync Receipt") &&
        developmentStatus.contains("Websites checked") &&
        developmentStatus.contains("plain checked state") &&
        developmentStatus.contains("VerifyProtectionOverviewSyncReceiptContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Protection overview sync receipt work."
)

try require(
    developmentStatus.contains("Protection Overview Honest Readiness") &&
    developmentStatus.contains("The Protection overview header no longer says `Protection is ready`") &&
        developmentStatus.contains("`Choose your blocks`") &&
    developmentStatus.contains("VerifyProtectionOverviewHonestReadinessContract.swift"),
    "DEVELOPMENT_STATUS.md must record the honest Protection overview readiness work."
)

try require(
    developmentStatus.contains("Protection Overview Local Target Count") &&
        developmentStatus.contains("counts all local Screen Time targets") &&
        developmentStatus.contains("plain `Apps`") &&
    developmentStatus.contains("VerifyProtectionOverviewLocalTargetCountContract.swift"),
    "DEVELOPMENT_STATUS.md must record the Protection overview local-target count work."
)

try require(
    developmentStatus.contains("Protection Settings Prepared Copy") &&
        developmentStatus.contains("permission, selected targets, Safari, and solo sync are prepared/proof inputs") &&
        developmentStatus.contains("VerifyProtectionSettingsPreparedCopyContract.swift") &&
        designQA.contains("Protection Settings Prepared Copy") &&
        designQA.contains("VerifyProtectionSettingsPreparedCopyContract.swift") &&
        mobbinReferences.contains("Protection Settings Prepared Copy") &&
        mobbinReferences.contains("Permission and policy setup are prepared evidence, not blocking proof.") &&
        physicalQA.contains("Protection settings prepared copy") &&
        physicalQA.contains("VerifyProtectionSettingsPreparedCopyContract.swift"),
    "Status, design QA, Mobbin, and physical QA ledgers must record the Protection settings prepared-copy pass."
)

try require(
    developmentStatus.contains("Residual Proof Language Cleanup") &&
        developmentStatus.contains("Remaining high-risk Websites, Activity, Settings, Schedule, and Family copy") &&
        developmentStatus.contains("VerifyResidualProofLanguageCleanupContract.swift") &&
        designQA.contains("Residual Proof Language Cleanup") &&
        designQA.contains("VerifyResidualProofLanguageCleanupContract.swift") &&
        mobbinReferences.contains("Residual Proof Language Cleanup") &&
        mobbinReferences.contains("Last-mile trust copy should choose synced, prepared, or proven instead of generic ready/blocked promises.") &&
        physicalQA.contains("Residual proof language cleanup") &&
        physicalQA.contains("VerifyResidualProofLanguageCleanupContract.swift"),
    "Status, design QA, Mobbin, and physical QA ledgers must record the residual proof-language cleanup pass."
)

try require(
    developmentStatus.contains("Iconography Polish") &&
        developmentStatus.contains("ReFocusIconography") &&
        developmentStatus.contains("custom ReFocus tab rail") &&
        developmentStatus.contains("VerifyIconographyPolishContract.swift") &&
        designQA.contains("Iconography Polish") &&
        designQA.contains("custom ReFocus rail") &&
        designQA.contains("VerifyIconographyPolishContract.swift") &&
        mobbinReferences.contains("Iconography Polish") &&
        mobbinReferences.contains("custom ReFocus rail") &&
        mobbinReferences.contains("https://mobbin.com/screens/658bc582-2421-4474-9dda-3dd05b6cadb1") &&
        mobbinReferences.contains("https://mobbin.com/screens/ee5df959-c7b8-42ee-b418-942251f3c2bc") &&
        mobbinReferences.contains("https://mobbin.com/screens/caad9f7b-a360-4eaa-9c30-12136d6e0f89") &&
        physicalQA.contains("Iconography polish") &&
        physicalQA.contains("custom ReFocus tab rail") &&
        physicalQA.contains("VerifyIconographyPolishContract.swift"),
    "Status, design QA, Mobbin, and physical QA ledgers must record the iconography polish pass."
)

try require(
    developmentStatus.contains("Website Action Iconography Parity") &&
        developmentStatus.contains("ReFocusIconography.Website") &&
        developmentStatus.contains("VerifyWebsiteActionIconographyParityContract.swift") &&
        designQA.contains("Website Action Iconography Parity") &&
        designQA.contains("VerifyWebsiteActionIconographyParityContract.swift") &&
        mobbinReferences.contains("Website Action Iconography Parity") &&
        mobbinReferences.contains("https://mobbin.com/screens/cf02d110-81af-407b-8b73-8e121e5e3cdd") &&
        mobbinReferences.contains("https://mobbin.com/screens/ebdde736-974d-4160-8da5-1bfa15a4a7a8") &&
        physicalQA.contains("Website action iconography parity") &&
        physicalQA.contains("VerifyWebsiteActionIconographyParityContract.swift"),
    "Status, design QA, Mobbin, and physical QA ledgers must record the website action iconography parity pass."
)

try require(
    physicalQA.contains("20260121000000_device_registry_realtime_publication.sql") &&
        physicalQA.contains("devices` INSERT/UPDATE") &&
        physicalQA.contains("cross-user device-event isolation"),
    "PHYSICAL_DEVICE_QA.md must include the hosted device-registry realtime publication proof."
)

try require(
        developmentStatus.contains("Physical iOS Blocking") &&
        developmentStatus.contains("Xcode 26.5 and iOS SDK support are installed") &&
        developmentStatus.contains("DEVELOPMENT_TEAM is configured: `28B2GM7V22`") &&
        developmentStatus.contains("Jason's iPhone is visible but unavailable for deploy") &&
        developmentStatus.contains("Developer Mode is disabled, the device tunnel is unavailable, and DDI services are unavailable") &&
        physicalQA.contains("Current result: **blocked**.") &&
        physicalQA.contains("Xcode iOS platform support: **passed**") &&
        physicalQA.contains("Xcode development team: **passed** (`28B2GM7V22`)") &&
        physicalQA.contains("0 valid identities found") &&
        physicalQA.contains("visible but not available for deploy") &&
        physicalQA.contains("as `iPhone 15 Pro Max (iPhone16,2)` on iOS 26.5") &&
        physicalQA.contains("CoreDevice tunnel is unavailable") &&
        physicalQA.contains("Developer Mode is disabled") &&
        physicalQA.contains("DDI services are unavailable"),
    "Device physical-readiness status must stay explicit in status ledgers."
)

print("Status ledger freshness verified: implemented work is not listed as not-started, future work remains explicit, and device realtime proof is recorded.")
