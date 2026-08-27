import Foundation
import Combine
#if os(iOS)
import FamilyControls
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Coordinates platform-specific blocking enforcement
/// Listens to TimerSyncManager and WebsiteSyncManager for state changes
/// Supports accountability partner mode with cross-device sync
@MainActor
final class BlockEnforcementManager: ObservableObject {
    static let shared = BlockEnforcementManager()

    // MARK: - Published State

    @Published private(set) var isEnforcing: Bool = false
    @Published private(set) var enforcementError: Error?

    // MARK: - Platform-Specific Enforcers

    #if os(iOS)
    @Published var localAppSelection: LocalAppSelection = .empty
    @Published private(set) var isScreenTimeAuthorized: Bool = false
    @Published private(set) var screenTimeAuthorizationState: ScreenTimeAuthorizationState = .notDetermined
    private let screenTimeEnforcer = iOSBlockEnforcer()
    #elseif os(macOS)
    var screenTimeAuthorizationState: ScreenTimeAuthorizationState { .notDetermined }
    private let macAppBlocker = MacAppBlocker.shared
    private let networkExtensionManager = NetworkExtensionManager.shared
    #endif

    // MARK: - Private

    private var timerSyncManager: TimerSyncManager { .shared }
    private var websiteSyncManager: WebsiteSyncManager { .shared }
    private var accountabilityManager: AccountabilityManager { .shared }
    private var familyManager: FamilyManager { .shared }
    private var notifications: NotificationManager { .shared }
    private var receiptManager: EnforcementReceiptManager { .shared }
    private var receiptLifecycleTask: Task<Void, Never>?
    private var receiptHeartbeatTask: Task<Void, Never>?
    private var activeReceiptSessionState: SharedTimerState?
    private var cancellables = Set<AnyCancellable>()
    private static let receiptHeartbeatInterval: TimeInterval = 60

    private init() {
        setupObservers()
        loadLocalState()
    }

    // MARK: - Setup

    private func setupObservers() {
        // Listen to timer state changes
        timerSyncManager.onTimerActivated = { [weak self] state in
            await self?.handleTimerActivated(state)
        }

        timerSyncManager.onTimerDeactivated = { [weak self] in
            await self?.handleTimerDeactivated()
        }

        timerSyncManager.onTimerUpdated = { [weak self] state in
            await self?.handleTimerUpdated(state)
        }

        // Listen to website changes
        websiteSyncManager.onWebsitesChanged = { [weak self] domains in
            Task { @MainActor in
                await self?.handleWebsitesChanged(domains)
            }
        }

        // Listen to accountability state changes
        accountabilityManager.onAccountabilityActivated = { [weak self] in
            Task { @MainActor in
                await self?.activateAccountability()
            }
        }

        accountabilityManager.onAccountabilityDeactivated = { [weak self] in
            Task { @MainActor in
                self?.deactivateAccountability()
            }
        }

        // Listen to family plan lock changes
        familyManager.onFamilyLockActivated = { [weak self] lock in
            Task { @MainActor in
                await self?.handleFamilyLockActivated(lock)
            }
        }

        familyManager.onFamilyLockDeactivated = { [weak self] in
            Task { @MainActor in
                self?.handleFamilyLockDeactivated()
            }
        }

        #if os(iOS)
        NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.checkScreenTimeAuthorization()
                    await self?.refreshActiveEnforcementReceipt()
                }
            }
            .store(in: &cancellables)
        #elseif os(macOS)
        NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in
                Task { @MainActor in
                    await self?.refreshActiveEnforcementReceipt()
                }
            }
            .store(in: &cancellables)
        #endif
    }

    private func loadLocalState() {
        #if os(iOS)
        localAppSelection = LocalAppSelection.load()
        screenTimeEnforcer.checkAuthorizationStatus()
        publishScreenTimeAuthorization()
        if UserDefaults.standard.bool(forKey: "focusFilterBlockingRequested") {
            Task { await activateFocusFilterBlocking() }
        }
        #endif
    }

    // MARK: - iOS Screen Time Authorization

    #if os(iOS)
    func requestScreenTimeAuthorization() async throws {
        try await screenTimeEnforcer.requestAuthorization()
        publishScreenTimeAuthorization()
        await refreshActiveEnforcementReceipt()
    }

    func checkScreenTimeAuthorization() {
        screenTimeEnforcer.checkAuthorizationStatus()
        publishScreenTimeAuthorization()
    }

    private func publishScreenTimeAuthorization() {
        isScreenTimeAuthorized = screenTimeEnforcer.isAuthorized
        switch screenTimeEnforcer.authorizationStatus {
        case .approved:
            screenTimeAuthorizationState = .approved
        case .denied:
            screenTimeAuthorizationState = .denied
        default:
            screenTimeAuthorizationState = .notDetermined
        }
    }
    #endif

    // MARK: - Timer Event Handlers

    private func handleTimerActivated(_ state: SharedTimerState) async {
        applyTimerStatePolicy(state)
        activeReceiptSessionState = state

        await enqueueReceiptLifecycleOperation { [weak self] in
            guard let self else { return }
            let preparing = self.preparingSnapshot(for: state)
            await self.receiptManager.publishPreparing(preparing, for: state)
            let snapshot = await self.activate(for: state)
            guard self.activeReceiptSessionState?.sessionId == state.sessionId,
                  self.timerSyncManager.timerState?.isActive == true else {
                return
            }
            await self.receiptManager.publish(snapshot, for: state)
            self.startReceiptHeartbeat()
        }
    }

    private func handleTimerDeactivated() async -> LocalEnforcementSnapshot? {
        stopReceiptHeartbeat()
        let endedState = activeReceiptSessionState
        clearTimerPolicy()

        guard let endedState else {
            stopEnforcementIfNoActiveBlockingContext()
            if isEnforcing {
                refreshSyncedWebsiteBlockingRules()
            }
            return nil
        }

        var verifiedSnapshot: LocalEnforcementSnapshot?
        await enqueueReceiptLifecycleOperation { [weak self] in
            guard let self else { return }
            let snapshot = await self.deactivate(sessionId: endedState.sessionId)
            verifiedSnapshot = snapshot
            await self.receiptManager.publishDeactivation(snapshot, for: endedState)
            if self.activeReceiptSessionState?.sessionId == endedState.sessionId {
                self.activeReceiptSessionState = nil
            }
        }
        return verifiedSnapshot
    }

    private func handleTimerUpdated(_ state: SharedTimerState) async {
        applyTimerStatePolicy(state)
        activeReceiptSessionState = state
        await refreshActiveEnforcementReceipt()
    }

    private func handleWebsitesChanged(_ domains: Set<String>) async {
        // Sync must write the compiled union even during Focus. Idle only
        // stages. A live session receipt refresh enables the filter. A live
        // schedule must enable too — writing App Group hosts is not a drop.
        refreshSyncedWebsiteBlockingRules()
        if activeReceiptSessionState != nil {
            await refreshActiveEnforcementReceipt()
            return
        }
        #if os(macOS)
        if MacWebsiteLiveFilterPlanner.hostChangeMustEnableSystemFilter(
            compiledHosts: compiledWebsiteDomains,
            shouldBlock: websitePolicyShouldBlock,
            sessionReceiptWillEnable: false
        ) {
            await enableMacLiveWebsiteFilterIfNeeded()
        }
        #endif
    }

    private func enqueueReceiptLifecycleOperation(
        _ operation: @escaping @MainActor () async -> Void
    ) async {
        let precedingTask = receiptLifecycleTask
        let task = Task { @MainActor in
            await precedingTask?.value
            await operation()
        }
        receiptLifecycleTask = task
        await task.value
    }

    private func startReceiptHeartbeat() {
        receiptHeartbeatTask?.cancel()
        receiptHeartbeatTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(
                    nanoseconds: UInt64(Self.receiptHeartbeatInterval * 1_000_000_000)
                )
                guard !Task.isCancelled, let self else { return }
                await self.refreshActiveEnforcementReceipt()
            }
        }
    }

    private func stopReceiptHeartbeat() {
        receiptHeartbeatTask?.cancel()
        receiptHeartbeatTask = nil
    }

    // MARK: - Enforcement Control

    /// Relaunch reconciliation: a force-quit mid-session leaves Screen Time
    /// shields applied while isEnforcing resets to false, so stopEnforcement's
    /// guard would never clear them — the user's apps stayed blocked forever.
    /// Called at launch when no persisted local session is still running; only
    /// touches the timer store, so active schedules and guard windows keep
    /// their own enforcement.
    func clearStaleEnforcementAfterRelaunch() {
        guard !isEnforcing else { return }

        refreshSyncedWebsiteBlockingRules()

        #if os(iOS)
        screenTimeEnforcer.removeAllBlocks()
        #elseif os(macOS)
        applyMacAppUnion()
        if hasNonTimerBlockingContext {
            refreshSyncedWebsiteBlockingRules()
        } else {
            macAppBlocker.stopBlocking()
            networkExtensionManager.disableFilter()
        }
        #endif
        #if os(iOS)
        publishSessionReason(active: false)
        #endif
    }

    func stopEnforcement() {
        guard isEnforcing else { return }

        isEnforcing = false
        refreshSyncedWebsiteBlockingRules()

        #if os(iOS)
        screenTimeEnforcer.removeAllBlocks()
        #elseif os(macOS)
        macAppBlocker.stopBlocking()
        networkExtensionManager.disableFilter()
        #endif
        publishShieldReasons([])
    }

    private func stopEnforcementIfNoActiveBlockingContext() {
        guard !hasActiveBlockingContext else { return }
        stopEnforcement()
    }

    func refreshSyncedWebsiteBlockingRules() {
        _ = applyWebsiteUnionNow()
    }

    /// Writes the compiled union immediately. Safari reload stays best-effort.
    /// Mac writes Network Extension hosts and reapplies identity-matched apps.
    @discardableResult
    func applyWebsiteUnionNow() -> Bool {
        persistWebsiteUnionInputs()
        let compiled = compiledWebsiteDomains
        let shouldBlock = websitePolicyShouldBlock
        #if os(iOS)
        return writeSafariBlockerList(shouldBlock ? compiled : [])
        #elseif os(macOS)
        applyMacAppUnion()
        return networkExtensionManager.updateBlockedDomains(
            compiled,
            blockingIsActive: shouldBlock
        )
        #else
        return false
        #endif
    }

    private func writeWebsiteUnionForClaim(needsWebsite: Bool) -> Bool {
        let compiled = compiledWebsiteDomains
        let shouldBlock = websitePolicyShouldBlock
        let writeOK = applyWebsiteUnionNow()
        let writeMayCount = WebsiteEnforcementUnionPlanner.websiteWriteMayCount(
            needsWebsite: needsWebsite,
            shouldBlock: shouldBlock,
            wroteCompiledHosts: shouldBlock && !compiled.isEmpty && writeOK,
            writeSucceeded: writeOK
        )
        #if os(iOS)
        let blockerEnabled = SafariContentBlockerManager.shared.isEnabled
        #elseif os(macOS)
        let blockerEnabled = networkExtensionManager.isEnabled
        #else
        let blockerEnabled = false
        #endif
        return WebsiteEnforcementUnionPlanner.websitePipeReady(
            writeMayCount: writeMayCount,
            needsWebsite: needsWebsite,
            blockerEnabled: blockerEnabled
        )
    }

    #if os(iOS)
    private func writeSafariBlockerList(_ domains: Set<String>) -> Bool {
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: ShieldSubtitlePlanner.suiteName
        ) else {
            return false
        }
        do {
            let data = try ScheduleWebsiteBackgroundPlanner.blockerListJSON(domains: domains)
            try data.write(
                to: container.appendingPathComponent(
                    ScheduleWebsiteBackgroundPlanner.blockerListFilename
                ),
                options: Data.WritingOptions.atomic
            )
            Task {
                _ = await SafariContentBlockerManager.shared.updateBlockedDomains(domains)
            }
            return true
        } catch {
            return false
        }
    }

    private func namedStoreHasTokens(_ selection: FamilyActivitySelection) -> Bool {
        ContextApplyHonestyPlanner.needsNamedStore(
            applicationCount: selection.applicationTokens.count,
            categoryCount: selection.categoryTokens.count,
            webDomainCount: selection.webDomainTokens.count
        )
    }
    #endif

    private func persistWebsiteUnionInputs() {
        guard let defaults = UserDefaults(suiteName: ShieldSubtitlePlanner.suiteName) else { return }
        ScheduleWebsiteBackgroundPlanner.persistUnionInputs(
            defaults: defaults,
            global: websiteSyncManager.domains.union(portableIdentityWebsiteDomains),
            session: activeTimerWebsiteDomains,
            sessionActive: timerSyncManager.timerState?.isActive == true,
            nonTimerActive: hasNonTimerBlockingContext
        )
        #if os(iOS)
        let blockerEnabled = SafariContentBlockerManager.shared.isEnabled
        #elseif os(macOS)
        let blockerEnabled = networkExtensionManager.isEnabled
        #else
        let blockerEnabled = false
        #endif
        ScheduleWebsiteBackgroundPlanner.persistBlockerEnabled(
            defaults: defaults,
            enabled: blockerEnabled
        )
    }

    /// Global ∪ session ∪ live schedule ∪ identity-mapped hosts.
    /// Identity is not a second list — it compiles into this union.
    var compiledWebsiteDomains: Set<String> {
        WebsiteEnforcementUnionPlanner.compiled(
            global: websiteSyncManager.domains,
            session: activeTimerWebsiteDomains,
            schedule: activeScheduleWebsiteDomains,
            identity: portableIdentityWebsiteDomains
        )
    }

    /// Portable hosts implied by a local app pick. Tokens stay on-device.
    private var portableIdentityWebsiteDomains: Set<String> {
        #if os(macOS)
        BlockerIdentityExpansionPlanner.domains(
            matchingMacBundleIds: Set(macAppBlocker.blockedBundleIds).union(activeScheduleMacBundleIds)
        )
        #elseif os(iOS)
        BlockerIdentityTokenSyncPlanner.loadLinkedDomains()
        #else
        []
        #endif
    }

    /// Filter may drop hosts only when a live context actually needs sites.
    #if os(macOS)
    func applyMacAppUnion() {
        let sessionActive = timerSyncManager.timerState?.isActive == true
        let nonTimerActive = isRegretPreventionActive
            || isFamilyLockActive
            || isFocusFilterActive
            || isAccountabilityActive
        let saved = Set(macAppBlocker.blockedBundleIds)
        let identity = websitePolicyShouldBlock
            ? BlockerIdentityExpansionPlanner.macBundleIds(matchingDomains: compiledWebsiteDomains)
            : []
        let compiled = MacAppEnforcementUnionPlanner.compiled(
            session: MacAppEnforcementUnionPlanner.sessionTargets(
                saved: saved,
                sessionActive: sessionActive
            ),
            schedule: activeScheduleMacBundleIds,
            nonTimer: MacAppEnforcementUnionPlanner.nonTimerTargets(
                saved: saved,
                nonTimerActive: nonTimerActive
            ),
            identity: identity
        )
        if MacAppEnforcementUnionPlanner.shouldTerminate(
            compiled: compiled,
            sessionActive: sessionActive,
            scheduleActive: isScheduleContextActive,
            nonTimerActive: nonTimerActive
        ) {
            macAppBlocker.startBlocking(enforcing: compiled)
        } else {
            macAppBlocker.stopBlocking()
        }
    }

    func reapplyMacUnionAfterSavedAppsCleared() {
        applyMacAppUnion()
        ScheduleManager.shared.checkActiveSchedule()
        refreshMacNonTimerHonestyAfterSavedAppsCleared()
    }

    func refreshMacNonTimerHonestyAfterSavedAppsCleared() {
        let saved = Set(macAppBlocker.blockedBundleIds)
        let ownsSaved = ContextApplyHonestyPlanner.macNonTimerMayListReasons(
            contextActive: true,
            savedApps: saved,
            terminatorEnabled: macAppBlocker.isEnabled,
            enforcingApps: macAppBlocker.enforcingBundleIds
        )
        if isRegretPreventionActive && !ownsSaved {
            deactivateRegretPrevention()
        }
        if !ownsSaved {
            RegretPreventionManager.shared.invalidateActiveProtection()
        }
        if isFamilyLockActive && !ownsSaved {
            isFamilyLockActive = false
            applyMacAppUnion()
            stopEnforcementIfNoActiveBlockingContext()
        }
        if isAccountabilityActive && !ownsSaved {
            deactivateAccountability()
        }
        if isFocusFilterActive && !ownsSaved {
            deactivateFocusFilterBlocking()
        }
    }
    #endif

    var websitePolicyShouldBlock: Bool {
        WebsiteEnforcementUnionPlanner.shouldBlock(
            compiled: compiledWebsiteDomains,
            sessionActive: timerSyncManager.timerState?.isActive == true,
            nonTimerContextActive: hasNonTimerBlockingContext
        )
    }

    /// Re-verifies the active platform APIs after foregrounding, permission
    /// changes, realtime reconnects, and policy edits.
    func refreshActiveEnforcementReceipt() async {
        guard let session = activeReceiptSessionState,
              timerSyncManager.timerState?.isActive == true else {
            return
        }

        await enqueueReceiptLifecycleOperation { [weak self] in
            guard let self,
                  self.activeReceiptSessionState?.sessionId == session.sessionId,
                  self.timerSyncManager.timerState?.isActive == true else {
                return
            }
            let snapshot = await self.refresh(for: session)
            guard self.activeReceiptSessionState?.sessionId == session.sessionId,
                  self.timerSyncManager.timerState?.isActive == true else {
                return
            }
            await self.receiptManager.publish(snapshot, for: session)
        }
    }

    // MARK: - iOS App Selection

    #if os(iOS)
    func updateAppSelection(_ selection: LocalAppSelection) {
        localAppSelection = selection
        selection.save()
        // Token persist is device-local. Catalog hosts commit from
        // applyTokenIdentityProbe / editor Save after the picker is
        // committed. Live picker onChange must not write instagram.com.

        // If currently enforcing, update the blocks
        if isEnforcing {
            if timerSyncManager.timerState?.isActive == true {
                do {
                    try screenTimeEnforcer.applyBlocks(
                        apps: activeTimerAppSelection ?? selection.selection,
                        websites: compiledWebsiteDomains
                    )
                } catch {
                    enforcementError = error
                }
            }
            reassertNonTimerContexts()
            #if os(iOS)
            RegretPreventionManager.shared.syncGuardWindowsWithDeviceActivity()
            #endif

            Task { @MainActor in
                await refreshActiveEnforcementReceipt()
            }
        }
    }

    func syncKnownIdentitiesFromScreenTimeSelection(
        _ selection: FamilyActivitySelection,
        exceptModeID: UUID? = nil,
        exceptScheduleID: UUID? = nil,
        exceptApps: Bool = false
    ) {
        let expected = selection.applicationTokens.count + selection.webDomainTokens.count
        let labels = ScreenTimeTokenDisplayNameReader.labels(in: selection)
        let empty = !LocalAppSelection(selection: selection, lastModified: Date()).hasSelections
        Task { @MainActor in
            await syncKnownIdentitiesFromTokenLabels(
                labels,
                expectedTokenCount: expected,
                selectionIsEmpty: empty,
                contextIsComplete: !otherPersistedScreenTimeContextsHaveTokens(
                    exceptModeID: exceptModeID,
                    exceptScheduleID: exceptScheduleID,
                    exceptApps: exceptApps
                )
            )
        }
    }

    func discardUncommittedTokenIdentityHosts(
        stagedHosts: Set<String>,
        savedHostsBeforeEdit: Set<String>
    ) {
        let toDrop = TokenIdentityProbePersistPlanner.hostsToDiscardAfterCancel(
            stagedHosts: stagedHosts,
            savedHostsBeforeEdit: savedHostsBeforeEdit
        )
        guard !toDrop.isEmpty else { return }
        Task { @MainActor in
            for domain in toDrop.sorted() {
                let normalized = BlockedWebsite.normalizeDomain(domain)
                guard let website = websiteSyncManager.blockedWebsites.first(where: {
                    $0.domain == normalized
                }) else {
                    continue
                }
                try? await websiteSyncManager.removeWebsite(website, expandIdentity: false)
            }
            var linked = BlockerIdentityTokenSyncPlanner.loadLinkedDomains()
            linked.subtract(Set(toDrop.map(WebsiteDomainMatcher.normalize)))
            BlockerIdentityTokenSyncPlanner.saveLinkedDomains(
                linked.intersection(websiteSyncManager.domains)
            )
        }
    }

    func commitStagedTokenIdentityProbe(
        stagedLabels: [String],
        stagedExpectedTokenCount: Int,
        stagedSelectionIsEmpty: Bool,
        currentExpectedTokenCount: Int,
        currentSelectionIsEmpty: Bool,
        persistedThisContextEmpty: Bool,
        exceptModeID: UUID? = nil,
        exceptScheduleID: UUID? = nil,
        exceptApps: Bool = false
    ) {
        let commit = TokenIdentityProbePersistPlanner.commit(
            stagedLabels: stagedLabels,
            stagedExpectedTokenCount: stagedExpectedTokenCount,
            stagedSelectionIsEmpty: stagedSelectionIsEmpty,
            currentExpectedTokenCount: currentExpectedTokenCount,
            currentSelectionIsEmpty: currentSelectionIsEmpty
        )
        applyTokenIdentityProbe(
            labels: commit.labels,
            expectedTokenCount: commit.expectedTokenCount,
            selectionIsEmpty: commit.selectionIsEmpty,
            persistedThisContextEmpty: persistedThisContextEmpty,
            exceptModeID: exceptModeID,
            exceptScheduleID: exceptScheduleID,
            exceptApps: exceptApps,
            contextAlreadyCommitted: true
        )
    }

    func applyTokenIdentityProbe(
        labels: [String],
        expectedTokenCount: Int,
        selectionIsEmpty: Bool,
        persistedThisContextEmpty: Bool,
        exceptModeID: UUID? = nil,
        exceptScheduleID: UUID? = nil,
        exceptApps: Bool = false,
        contextAlreadyCommitted: Bool
    ) {
        guard TokenIdentityProbePersistPlanner.mayPersistGlobalIdentities(
            contextAlreadyCommitted: contextAlreadyCommitted
        ) else { return }
        guard !selectionIsEmpty || persistedThisContextEmpty else { return }
        Task {
            await syncKnownIdentitiesFromTokenLabels(
                labels,
                expectedTokenCount: expectedTokenCount,
                selectionIsEmpty: selectionIsEmpty && persistedThisContextEmpty,
                contextIsComplete: !otherPersistedScreenTimeContextsHaveTokens(
                    exceptModeID: exceptModeID,
                    exceptScheduleID: exceptScheduleID,
                    exceptApps: exceptApps
                )
            )
        }
    }

    func otherPersistedScreenTimeContextsHaveTokens(
        exceptModeID: UUID? = nil,
        exceptScheduleID: UUID? = nil,
        exceptApps: Bool = false
    ) -> Bool {
        if !exceptApps, localAppSelection.hasSelections {
            return true
        }
        if FocusModeManager.shared.modes.contains(where: { mode in
            mode.id != exceptModeID && screenTimeSelectionHasTokens(mode.appSelection)
        }) {
            return true
        }
        if ScheduleManager.shared.schedules.contains(where: { schedule in
            schedule.id != exceptScheduleID && screenTimeSelectionHasTokens(schedule.appSelection)
        }) {
            return true
        }
        return false
    }

    func syncKnownIdentitiesFromTokenLabels(
        _ labels: [String],
        expectedTokenCount: Int,
        selectionIsEmpty: Bool,
        contextIsComplete: Bool = true
    ) async {
        let plan = BlockerIdentityTokenSyncPlanner.plan(
            tokenLabels: labels,
            readableTokenCount: labels.count,
            expectedTokenCount: expectedTokenCount,
            selectionIsEmpty: selectionIsEmpty,
            existingDomains: websiteSyncManager.domains,
            linkedDomains: BlockerIdentityTokenSyncPlanner.loadLinkedDomains(),
            contextIsComplete: contextIsComplete
        )
        for domain in plan.domainsToAdd {
            _ = try? await websiteSyncManager.addWebsite(domain)
        }
        for domain in plan.domainsToRemove {
            let normalized = BlockedWebsite.normalizeDomain(domain)
            guard let website = websiteSyncManager.blockedWebsites.first(where: { $0.domain == normalized }) else {
                continue
            }
            try? await websiteSyncManager.removeWebsite(website, expandIdentity: false)
        }
        let remaining = websiteSyncManager.domains
        let failedRemoves = Set(plan.domainsToRemove.map(BlockedWebsite.normalizeDomain))
            .intersection(remaining)
        BlockerIdentityTokenSyncPlanner.saveLinkedDomains(
            plan.nextLinkedDomains.intersection(remaining).union(failedRemoves)
        )
    }

    private func screenTimeSelectionHasTokens(_ selection: FamilyActivitySelection?) -> Bool {
        guard let selection else { return false }
        return !selection.applicationTokens.isEmpty
            || !selection.categoryTokens.isEmpty
            || !selection.webDomainTokens.isEmpty
    }
    #endif

    // MARK: - Regret Prevention Integration

    @Published private(set) var isRegretPreventionActive: Bool = false

    @discardableResult
    func activateRegretPrevention() async -> Bool {
        #if os(iOS)
        let selection = localAppSelection.selection
        let hadTokens = namedStoreHasTokens(selection)
        var storeOK = false
        do {
            try screenTimeEnforcer.applyRegretPreventionBlocks(apps: selection)
            storeOK = ContextApplyHonestyPlanner.namedStoreApplySucceeded(
                applyDidNotThrow: true,
                storeIsActive: screenTimeEnforcer.isStoreActive(.regretPrevention)
            )
            enforcementError = nil
        } catch {
            enforcementError = error
        }
        isRegretPreventionActive = true
        let needsWebsite = !websiteSyncManager.domains.isEmpty
        let websiteOK = writeWebsiteUnionForClaim(needsWebsite: needsWebsite)
        let mayClaim = ContextApplyHonestyPlanner.mayClaimActive(
            storeApplySucceeded: storeOK,
            websiteWriteSucceeded: websiteOK,
            needsStore: hadTokens,
            needsWebsite: needsWebsite
        )
        isRegretPreventionActive = mayClaim
        if mayClaim {
            isEnforcing = true
        } else {
            _ = applyWebsiteUnionNow()
            stopEnforcementIfNoActiveBlockingContext()
        }
        if ContextApplyHonestyPlanner.shouldPublishName(mayClaimActive: mayClaim) {
            publishRegretReason(RegretPreventionManager.shared.activeProtection?.window.name)
        } else {
            publishRegretReason(nil)
        }
        return mayClaim
        #elseif os(macOS)
        let saved = Set(macAppBlocker.blockedBundleIds)
        let hadApps = !saved.isEmpty
        isRegretPreventionActive = true
        applyMacAppUnion()
        let needsWebsite = !websiteSyncManager.domains.isEmpty
        let websiteOK = await enableThenWriteWebsiteUnionForClaim(needsWebsite: needsWebsite)
        let storeOK = ContextApplyHonestyPlanner.macNonTimerStoreSucceeded(
            hadApps: hadApps,
            terminatorEnabled: macAppBlocker.isEnabled,
            savedApps: saved,
            enforcingApps: macAppBlocker.enforcingBundleIds
        )
        let mayClaim = ContextApplyHonestyPlanner.mayClaimActive(
            storeApplySucceeded: storeOK,
            websiteWriteSucceeded: websiteOK,
            needsStore: hadApps,
            needsWebsite: needsWebsite
        )
        isRegretPreventionActive = mayClaim
        if !mayClaim {
            applyMacAppUnion()
            _ = applyWebsiteUnionNow()
            stopEnforcementIfNoActiveBlockingContext()
        }
        return mayClaim
        #else
        return false
        #endif
    }

    func deactivateRegretPrevention() {
        guard isRegretPreventionActive else { return }
        isRegretPreventionActive = false

        #if os(iOS)
        screenTimeEnforcer.removeRegretPreventionBlocks()
        #elseif os(macOS)
        applyMacAppUnion()
        #endif

        stopEnforcementIfNoActiveBlockingContext()
        if isEnforcing {
            refreshSyncedWebsiteBlockingRules()
        }
        #if os(iOS)
        publishRegretReason(nil)
        #endif
    }

    // MARK: - Accountability Partner Integration

    @Published private(set) var isAccountabilityActive: Bool = false
    @Published private(set) var isFamilyLockActive: Bool = false
    @Published private(set) var isFocusFilterActive: Bool = false
    @Published private(set) var isScheduleContextActive: Bool = false
    @Published private(set) var activeFamilyLock: AccountabilityLock?
    private var activeTimerWebsiteDomains: Set<String> = []
    private var activeScheduleWebsiteDomains: Set<String> = []
    private var activeScheduleMacBundleIds: Set<String> = []
    #if os(iOS)
    private var activeTimerAppSelection: FamilyActivitySelection?
    private var lastScheduleAppSelection: FamilyActivitySelection?
    #endif

    // MARK: - Timer Mode Policy

    func prepareTimerPolicy(mode: FocusMode?) {
        activeTimerWebsiteDomains = normalizedDomains(from: mode?.websiteDomains ?? [])
        #if os(iOS)
        activeTimerAppSelection = mode?.appSelection
        #endif
    }

    private func applyTimerStatePolicy(_ state: SharedTimerState) {
        activeTimerWebsiteDomains = normalizedDomains(from: state.activeWebsiteDomains)
        #if os(iOS)
        if state.lastModifiedBy != DeviceInfo.currentDeviceId {
            activeTimerAppSelection = nil
        }
        #endif
    }

    private func clearTimerPolicy() {
        activeTimerWebsiteDomains = []
        #if os(iOS)
        activeTimerAppSelection = nil
        #endif
    }

    private func normalizedDomains(from domains: [String]) -> Set<String> {
        Set(domains.map(BlockedWebsite.normalizeDomain).filter { !$0.isEmpty })
    }

    private func sessionWebsiteDomains(for state: SharedTimerState) -> Set<String> {
        websiteSyncManager.domains.union(normalizedDomains(from: state.activeWebsiteDomains))
    }

    private var hasNonTimerBlockingContext: Bool {
        isRegretPreventionActive ||
            isAccountabilityActive ||
            isFamilyLockActive ||
            isFocusFilterActive ||
            isScheduleContextActive
    }

    private var nonTimerWebsiteDomains: Set<String> {
        guard hasNonTimerBlockingContext else { return [] }
        return websiteSyncManager.domains.union(activeScheduleWebsiteDomains)
    }

    private func preparingSnapshot(for state: SharedTimerState) -> LocalEnforcementSnapshot {
        let domains = sessionWebsiteDomains(for: state)
        let appTargetCount: Int

        #if os(iOS)
        let selection = activeTimerAppSelection ?? localAppSelection.selection
        appTargetCount = selection.applicationTokens.count + selection.categoryTokens.count
        #elseif os(macOS)
        appTargetCount = macAppBlocker.blockedBundleIds.count
        #else
        appTargetCount = 0
        #endif

        let appOutcome = LocalEnforcementLayerOutcome(
            targetCount: appTargetCount,
            state: appTargetCount > 0 ? .preparing : .inactive,
            reasonCode: .none
        )
        let websiteOutcome = LocalEnforcementLayerOutcome(
            targetCount: domains.count,
            state: domains.isEmpty ? .inactive : .preparing,
            reasonCode: .none
        )
        return LocalEnforcementSnapshot(
            sessionId: state.sessionId,
            activeWebsiteDomains: domains,
            appOutcome: appOutcome,
            websiteOutcome: websiteOutcome
        )
    }

    private func applyReceiptFailure(_ snapshot: LocalEnforcementSnapshot) {
        if snapshot.reasonCode == .none {
            enforcementError = nil
        } else {
            enforcementError = EnforcementReportingError.failed(snapshot.reasonCode)
        }
    }

    /// Activate accountability blocking (syncs across devices)
    func activateAccountability() async {
        guard !isAccountabilityActive else { return }

        #if os(iOS)
        let selection = localAppSelection.selection
        let hadTokens = namedStoreHasTokens(selection)
        var storeOK = false
        do {
            try screenTimeEnforcer.applyAccountabilityBlocks(apps: selection)
            storeOK = ContextApplyHonestyPlanner.namedStoreApplySucceeded(
                applyDidNotThrow: true,
                storeIsActive: screenTimeEnforcer.isStoreActive(.accountability)
            )
            enforcementError = nil
        } catch {
            enforcementError = error
        }
        isAccountabilityActive = true
        let needsWebsite = !websiteSyncManager.domains.isEmpty
        let websiteOK = writeWebsiteUnionForClaim(needsWebsite: needsWebsite)
        let mayClaim = ContextApplyHonestyPlanner.mayClaimActive(
            storeApplySucceeded: storeOK,
            websiteWriteSucceeded: websiteOK,
            needsStore: hadTokens,
            needsWebsite: needsWebsite
        )
        isAccountabilityActive = mayClaim
        if !mayClaim {
            _ = applyWebsiteUnionNow()
        }
        if mayClaim {
            isEnforcing = true
        }
        publishNamedReason(
            id: "accountability",
            title: "Accountability",
            detail: "Partner lock",
            active: ContextApplyHonestyPlanner.shouldPublishName(mayClaimActive: mayClaim)
        )
        #elseif os(macOS)
        let saved = Set(macAppBlocker.blockedBundleIds)
        let hadApps = !saved.isEmpty
        isAccountabilityActive = true
        applyMacAppUnion()
        let websiteOK = await enableThenWriteWebsiteUnionForClaim(
            needsWebsite: !websiteSyncManager.domains.isEmpty
        )
        let mayClaim = ContextApplyHonestyPlanner.macPartnerLockMayClaim(
            hadApps: hadApps,
            terminatorEnabled: macAppBlocker.isEnabled,
            websiteWriteSucceeded: websiteOK,
            hasWebsiteTargets: !websiteSyncManager.domains.isEmpty,
            savedApps: saved,
            enforcingApps: macAppBlocker.enforcingBundleIds
        )
        isAccountabilityActive = mayClaim
        if !mayClaim {
            applyMacAppUnion()
            _ = applyWebsiteUnionNow()
            stopEnforcementIfNoActiveBlockingContext()
        }
        if mayClaim {
            isEnforcing = true
        }
        #endif
    }

    /// Deactivate accountability blocking (after partner approval)
    func deactivateAccountability() {
        guard isAccountabilityActive else { return }
        isAccountabilityActive = false

        #if os(iOS)
        screenTimeEnforcer.removeAccountabilityBlocks()
        #elseif os(macOS)
        applyMacAppUnion()
        #endif

        stopEnforcementIfNoActiveBlockingContext()
        #if os(iOS)
        publishNamedReason(
            id: "accountability",
            title: "Accountability",
            detail: "Partner lock",
            active: false
        )
        #endif
    }

    // MARK: - Schedule Integration

    @discardableResult
    func activateSchedules(_ schedules: [FocusSchedule]) async -> Bool {
        guard !schedules.isEmpty else {
            deactivateSchedule()
            return false
        }

        activeScheduleWebsiteDomains = Set(
            schedules.flatMap { normalizedDomains(from: $0.compiledWebsiteDomains) }
        )
        #if os(macOS)
        activeScheduleMacBundleIds = Set(
            MacAppEnforcementUnionPlanner.normalized(
                schedules.flatMap(\.resolvedMacBundleIds)
            )
        )
        #endif

        #if os(iOS)
        var union = FamilyActivitySelection()
        for schedule in schedules {
            guard let selection = schedule.appSelection else { continue }
            union.applicationTokens.formUnion(selection.applicationTokens)
            union.categoryTokens.formUnion(selection.categoryTokens)
            union.webDomainTokens.formUnion(selection.webDomainTokens)
        }
        let hadTokens = namedStoreHasTokens(union)
        var storeOK = false
        if hadTokens {
            do {
                try screenTimeEnforcer.applyScheduleBlocks(apps: union)
                storeOK = ContextApplyHonestyPlanner.namedStoreApplySucceeded(
                    applyDidNotThrow: true,
                    storeIsActive: screenTimeEnforcer.isStoreActive(.schedule)
                )
                lastScheduleAppSelection = union
                enforcementError = nil
            } catch {
                enforcementError = error
            }
        } else {
            lastScheduleAppSelection = nil
            screenTimeEnforcer.removeScheduleBlocks()
        }

        isScheduleContextActive = true
        let websiteOK = writeWebsiteUnionForClaim(
            needsWebsite: !activeScheduleWebsiteDomains.isEmpty
        )
        let mayClaim = ContextApplyHonestyPlanner.mayClaimActive(
            storeApplySucceeded: storeOK,
            websiteWriteSucceeded: websiteOK,
            needsStore: hadTokens,
            needsWebsite: !activeScheduleWebsiteDomains.isEmpty
        )
        guard mayClaim else {
            isScheduleContextActive = false
            activeScheduleWebsiteDomains = []
            lastScheduleAppSelection = nil
            publishScheduleReasons([])
            return false
        }

        isEnforcing = true
        if ContextApplyHonestyPlanner.shouldPublishName(mayClaimActive: true) {
            publishScheduleReasons(schedules.map(\.name))
        } else {
            publishScheduleReasons([])
        }
        return true
        #elseif os(macOS)
        isScheduleContextActive = true
        applyMacAppUnion()
        let websiteOK = await enableThenWriteWebsiteUnionForClaim(
            needsWebsite: !activeScheduleWebsiteDomains.isEmpty
        )
        let storeOK = ContextApplyHonestyPlanner.macNonTimerStoreSucceeded(
            hadApps: !activeScheduleMacBundleIds.isEmpty,
            terminatorEnabled: macAppBlocker.isEnabled,
            savedApps: activeScheduleMacBundleIds,
            enforcingApps: macAppBlocker.enforcingBundleIds
        )
        let mayClaim = ContextApplyHonestyPlanner.mayClaimActive(
            storeApplySucceeded: storeOK,
            websiteWriteSucceeded: websiteOK,
            needsStore: !activeScheduleMacBundleIds.isEmpty,
            needsWebsite: !activeScheduleWebsiteDomains.isEmpty
        )
        guard mayClaim else {
            isScheduleContextActive = false
            activeScheduleWebsiteDomains = []
            activeScheduleMacBundleIds = []
            applyMacAppUnion()
            refreshSyncedWebsiteBlockingRules()
            return false
        }

        isEnforcing = true
        return true
        #else
        return false
        #endif
    }

    /// Stage schedule hosts, then enable the system filter the way Focus start does.
    /// Writing App Group domains is not enough if macOS never accepted the provider.
    #if os(macOS)
    func prepareMacScheduleWebsiteFilter(schedules: [FocusSchedule]) async {
        activeScheduleWebsiteDomains = Set(
            schedules.flatMap { normalizedDomains(from: $0.compiledWebsiteDomains) }
        )
        activeScheduleMacBundleIds = Set(
            MacAppEnforcementUnionPlanner.normalized(
                schedules.flatMap(\.resolvedMacBundleIds)
            )
        )
        isScheduleContextActive = true
        applyMacAppUnion()

        await enableMacLiveWebsiteFilterIfNeeded()
    }

    /// Same enable path a timer/session uses. Staging hosts is not enforcement.
    private func enableMacLiveWebsiteFilterIfNeeded() async {
        let compiled = compiledWebsiteDomains
        let shouldBlock = websitePolicyShouldBlock
        guard MacWebsiteLiveFilterPlanner.mustEnableSystemFilter(
            compiledHosts: compiled,
            shouldBlock: shouldBlock
        ) else {
            _ = applyWebsiteUnionNow()
            return
        }
        guard MacWebsiteLiveFilterPlanner.mayAttemptEnable(
            hasRequiredEntitlements: networkExtensionManager.hasRequiredBlockingEntitlements,
            needsSignedBuild: networkExtensionManager.activationFailureNeedsSignedBuild
        ) else {
            return
        }

        _ = await networkExtensionManager.enableFilterAndWait(
            domains: compiled,
            blockingIsActive: true
        )
    }

    /// Non-timer Mac starts (regret, partner, family, Focus Filter) must
    /// attempt the same enable a timer uses. Writing hosts is not a drop.
    private func enableThenWriteWebsiteUnionForClaim(needsWebsite: Bool) async -> Bool {
        await enableMacLiveWebsiteFilterIfNeeded()
        return writeWebsiteUnionForClaim(needsWebsite: needsWebsite)
    }
    #endif

    func deactivateSchedule() {
        guard isScheduleContextActive else { return }

        isScheduleContextActive = false
        activeScheduleWebsiteDomains = []
        activeScheduleMacBundleIds = []
        #if os(iOS)
        lastScheduleAppSelection = nil
        #endif

        #if os(iOS)
        screenTimeEnforcer.removeScheduleBlocks()
        #elseif os(macOS)
        applyMacAppUnion()
        #endif

        stopEnforcementIfNoActiveBlockingContext()
        if isEnforcing {
            refreshSyncedWebsiteBlockingRules()
        }
        #if os(iOS)
        publishScheduleReasons([])
        #endif
    }

    /// Merge one context into the App Group payload. Never rewrite the whole
    /// list from in-process flags — the monitor owns schedule/guard while the
    /// app is backgrounded.
    func publishShieldReasons(_ reasons: [BlockingReason]? = nil) {
        #if os(iOS)
        guard let defaults = UserDefaults(suiteName: ShieldSubtitlePlanner.suiteName) else {
            return
        }
        if let reasons {
            ShieldSubtitlePlanner.persist(
                reasons.map {
                    ShieldSubtitlePlanner.Reason(id: $0.id, title: $0.title, detail: $0.detail)
                },
                defaults: defaults
            )
            return
        }
        #endif
    }

    #if os(iOS)
    private func mutateShieldReasons(
        _ transform: ([ShieldSubtitlePlanner.Reason]) -> [ShieldSubtitlePlanner.Reason]
    ) {
        guard let defaults = UserDefaults(suiteName: ShieldSubtitlePlanner.suiteName) else {
            return
        }
        ShieldSubtitlePlanner.persist(
            transform(ShieldSubtitlePlanner.load(from: defaults)),
            defaults: defaults
        )
    }

    private func publishSessionReason(active: Bool, name: String? = nil) {
        mutateShieldReasons { existing in
            ShieldSubtitlePlanner.replacingSession(
                in: existing,
                title: name ?? timerSyncManager.timerState?.modeName,
                locked: timerSyncManager.isCurrentSessionStrict,
                active: active
            )
        }
    }

    private func publishScheduleReasons(_ names: [String]) {
        mutateShieldReasons { ShieldSubtitlePlanner.replacingSchedules(in: $0, names: names) }
    }

    private func publishRegretReason(_ name: String?) {
        mutateShieldReasons { ShieldSubtitlePlanner.replacingRegret(in: $0, name: name) }
    }

    private func publishNamedReason(
        id: String,
        title: String,
        detail: String,
        active: Bool
    ) {
        mutateShieldReasons {
            ShieldSubtitlePlanner.replacingNamed(
                id: id,
                title: title,
                detail: detail,
                in: $0,
                active: active
            )
        }
    }
    #endif

    /// Check if any blocking context requires enforcement
    var hasActiveBlockingContext: Bool {
        (timerSyncManager.timerState?.isActive ?? false) ||
        isRegretPreventionActive ||
        isAccountabilityActive ||
        isFamilyLockActive ||
        isFocusFilterActive ||
        isScheduleContextActive
    }

    // MARK: - Family Plan Lock Integration

    /// Handle family lock activation
    private func handleFamilyLockActivated(_ lock: AccountabilityLock) async {
        guard !isFamilyLockActive else { return }
        activeFamilyLock = lock

        #if os(iOS)
        let selection = localAppSelection.selection
        let hadTokens = namedStoreHasTokens(selection)
        var storeOK = false
        do {
            try screenTimeEnforcer.applyFamilyLockBlocks(apps: selection)
            storeOK = ContextApplyHonestyPlanner.namedStoreApplySucceeded(
                applyDidNotThrow: true,
                storeIsActive: screenTimeEnforcer.isStoreActive(.familyLock)
            )
            enforcementError = nil
        } catch {
            enforcementError = error
        }
        isFamilyLockActive = true
        let needsWebsite = !websiteSyncManager.domains.isEmpty
        let websiteOK = writeWebsiteUnionForClaim(needsWebsite: needsWebsite)
        let mayClaim = ContextApplyHonestyPlanner.mayClaimActive(
            storeApplySucceeded: storeOK,
            websiteWriteSucceeded: websiteOK,
            needsStore: hadTokens,
            needsWebsite: needsWebsite
        )
        isFamilyLockActive = mayClaim
        if !mayClaim {
            _ = applyWebsiteUnionNow()
        }
        if mayClaim {
            isEnforcing = true
        }
        publishNamedReason(
            id: "family",
            title: "Family lock",
            detail: "Trusted lock",
            active: ContextApplyHonestyPlanner.shouldPublishName(mayClaimActive: mayClaim)
        )
        #elseif os(macOS)
        let saved = Set(macAppBlocker.blockedBundleIds)
        let hadApps = !saved.isEmpty
        isFamilyLockActive = true
        applyMacAppUnion()
        let needsWebsite = !websiteSyncManager.domains.isEmpty
        let websiteOK = await enableThenWriteWebsiteUnionForClaim(needsWebsite: needsWebsite)
        let storeOK = ContextApplyHonestyPlanner.macNonTimerStoreSucceeded(
            hadApps: hadApps,
            terminatorEnabled: macAppBlocker.isEnabled,
            savedApps: saved,
            enforcingApps: macAppBlocker.enforcingBundleIds
        )
        let mayClaim = ContextApplyHonestyPlanner.mayClaimActive(
            storeApplySucceeded: storeOK,
            websiteWriteSucceeded: websiteOK,
            needsStore: hadApps,
            needsWebsite: needsWebsite
        )
        isFamilyLockActive = mayClaim
        if !mayClaim {
            applyMacAppUnion()
            _ = applyWebsiteUnionNow()
            stopEnforcementIfNoActiveBlockingContext()
        }
        #endif

        // Schedule expiration check
        if let expiresAt = lock.expiresAt {
            scheduleFamilyLockExpiration(at: expiresAt)
        }
    }

    /// Handle family lock deactivation
    private func handleFamilyLockDeactivated() {
        isFamilyLockActive = false
        activeFamilyLock = nil

        #if os(iOS)
        screenTimeEnforcer.removeFamilyLockBlocks()
        #elseif os(macOS)
        applyMacAppUnion()
        #endif

        // Notify user the lock has ended
        Task {
            await notifications.notifyLockExpired()
        }

        stopEnforcementIfNoActiveBlockingContext()
        #if os(iOS)
        publishNamedReason(
            id: "family",
            title: "Family lock",
            detail: "Trusted lock",
            active: false
        )
        #endif
    }

    func activateFocusFilterBlocking() async {
        UserDefaults.standard.set(true, forKey: "focusFilterBlockingRequested")

        #if os(iOS)
        let selection = localAppSelection.selection
        let hadTokens = namedStoreHasTokens(selection)
        var storeOK = false
        do {
            try screenTimeEnforcer.applyFocusFilterBlocks(apps: selection)
            storeOK = ContextApplyHonestyPlanner.namedStoreApplySucceeded(
                applyDidNotThrow: true,
                storeIsActive: screenTimeEnforcer.isStoreActive(.focusFilter)
            )
            enforcementError = nil
        } catch {
            enforcementError = error
        }
        isFocusFilterActive = true
        let needsWebsite = !websiteSyncManager.domains.isEmpty
        let websiteOK = writeWebsiteUnionForClaim(needsWebsite: needsWebsite)
        let mayClaim = ContextApplyHonestyPlanner.mayClaimActive(
            storeApplySucceeded: storeOK,
            websiteWriteSucceeded: websiteOK,
            needsStore: hadTokens,
            needsWebsite: needsWebsite
        )
        isFocusFilterActive = mayClaim
        if !mayClaim {
            _ = applyWebsiteUnionNow()
        }
        if mayClaim {
            isEnforcing = true
        }
        publishNamedReason(
            id: "focus-filter",
            title: "Focus Filter",
            detail: "Blocking only",
            active: ContextApplyHonestyPlanner.shouldPublishName(mayClaimActive: mayClaim)
        )
        #elseif os(macOS)
        let saved = Set(macAppBlocker.blockedBundleIds)
        let hadApps = !saved.isEmpty
        isFocusFilterActive = true
        applyMacAppUnion()
        let needsWebsite = !websiteSyncManager.domains.isEmpty
        let websiteOK = await enableThenWriteWebsiteUnionForClaim(needsWebsite: needsWebsite)
        let storeOK = ContextApplyHonestyPlanner.macNonTimerStoreSucceeded(
            hadApps: hadApps,
            terminatorEnabled: macAppBlocker.isEnabled,
            savedApps: saved,
            enforcingApps: macAppBlocker.enforcingBundleIds
        )
        let mayClaim = ContextApplyHonestyPlanner.mayClaimActive(
            storeApplySucceeded: storeOK,
            websiteWriteSucceeded: websiteOK,
            needsStore: hadApps,
            needsWebsite: needsWebsite
        )
        isFocusFilterActive = mayClaim
        if !mayClaim {
            applyMacAppUnion()
            _ = applyWebsiteUnionNow()
            stopEnforcementIfNoActiveBlockingContext()
        }
        #endif
    }

    func deactivateFocusFilterBlocking() {
        UserDefaults.standard.set(false, forKey: "focusFilterBlockingRequested")
        isFocusFilterActive = false

        #if os(iOS)
        screenTimeEnforcer.removeFocusFilterBlocks()
        #elseif os(macOS)
        applyMacAppUnion()
        #endif

        stopEnforcementIfNoActiveBlockingContext()
        if isEnforcing {
            refreshSyncedWebsiteBlockingRules()
        }
        #if os(iOS)
        publishNamedReason(
            id: "focus-filter",
            title: "Focus Filter",
            detail: "Blocking only",
            active: false
        )
        #endif
    }

    /// After the timer store is cleared, re-apply any context that should still
    /// be shielding so a finished session cannot lift a guard or lock.
    func reassertNonTimerContexts() {
        #if os(iOS)
        if isRegretPreventionActive {
            try? screenTimeEnforcer.applyRegretPreventionBlocks(apps: localAppSelection.selection)
        }
        if isFamilyLockActive {
            try? screenTimeEnforcer.applyFamilyLockBlocks(apps: localAppSelection.selection)
        }
        if isFocusFilterActive {
            try? screenTimeEnforcer.applyFocusFilterBlocks(apps: localAppSelection.selection)
        }
        if isAccountabilityActive {
            try? screenTimeEnforcer.applyAccountabilityBlocks(apps: localAppSelection.selection)
        }
        if isScheduleContextActive, let selection = lastScheduleAppSelection {
            try? screenTimeEnforcer.applyScheduleBlocks(apps: selection)
        }
        #endif
        if isEnforcing {
            refreshSyncedWebsiteBlockingRules()
        }
    }

    /// Schedule automatic deactivation when family lock expires
    private func scheduleFamilyLockExpiration(at date: Date) {
        let delay = max(0, date.timeIntervalSinceNow)
        Task {
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            if isFamilyLockActive, let lock = activeFamilyLock, lock.expiresAt ?? Date() <= Date() {
                handleFamilyLockDeactivated()
            }
        }
    }
}

// MARK: - Outcome-Based Timer Enforcement

extension BlockEnforcementManager: PlatformEnforcementReporting {
    func activate(for session: SharedTimerState) async -> LocalEnforcementSnapshot {
        applyTimerStatePolicy(session)
        let domains = compiledWebsiteDomains
        let appOutcome: LocalEnforcementLayerOutcome
        let websiteOutcome: LocalEnforcementLayerOutcome

        #if os(iOS)
        let selection = activeTimerAppSelection ?? localAppSelection.selection

        do {
            try screenTimeEnforcer.applyBlocks(
                apps: selection,
                websites: domains
            )
        } catch {
            enforcementError = error
        }

        _ = await SafariContentBlockerManager.shared.updateBlockedDomains(domains)
        appOutcome = screenTimeEnforcer.timerEnforcementOutcome(for: selection)
        websiteOutcome = await SafariContentBlockerManager.shared.enforcementOutcome(
            for: domains
        )
        isScreenTimeAuthorized = screenTimeEnforcer.isAuthorized
        #elseif os(macOS)
        _ = applyWebsiteUnionNow()
        applyMacAppUnion()
        appOutcome = macAppBlocker.enforcementOutcome()

        if domains.isEmpty {
            if !hasNonTimerBlockingContext {
                _ = await networkExtensionManager.disableFilterAndWait()
            }
        } else {
            _ = await networkExtensionManager.enableFilterAndWait(
                domains: domains,
                blockingIsActive: true
            )
        }
        websiteOutcome = await networkExtensionManager.enforcementOutcome(
            for: domains,
            blockingIsActive: !domains.isEmpty
        )
        #else
        appOutcome = .inactive()
        websiteOutcome = .inactive()
        #endif

        let snapshot = LocalEnforcementSnapshot(
            sessionId: session.sessionId,
            activeWebsiteDomains: domains,
            appOutcome: appOutcome,
            websiteOutcome: websiteOutcome
        )
        isEnforcing = [appOutcome.state, websiteOutcome.state].contains {
            $0 == .active || $0 == .degraded
        }
        applyReceiptFailure(snapshot)
        #if os(iOS)
        let sessionEnforced = FocusHeroHonestyPlanner.sessionMayListOnNow(
            timerActive: true,
            snapshotSessionId: snapshot.sessionId,
            liveSessionId: session.sessionId,
            appCount: snapshot.localAppCount,
            websiteCount: snapshot.websiteCount,
            appState: snapshot.appEnforcementState,
            websiteState: snapshot.websiteEnforcementState
        )
        publishSessionReason(active: sessionEnforced, name: session.modeName)
        #endif
        return snapshot
    }

    func refresh(for session: SharedTimerState) async -> LocalEnforcementSnapshot {
        await activate(for: session)
    }

    func deactivate(sessionId: UUID) async -> LocalEnforcementSnapshot {
        let priorSnapshot = receiptManager.localSnapshot
        let endedState = activeReceiptSessionState
        let priorDomains = endedState.map(sessionWebsiteDomains(for:)) ?? []
        let priorAppCount = priorSnapshot?.sessionId == sessionId
            ? priorSnapshot?.localAppCount ?? 0
            : 0
        let priorWebsiteCount = priorSnapshot?.sessionId == sessionId
            ? priorSnapshot?.websiteCount ?? priorDomains.count
            : priorDomains.count
        let appOutcome: LocalEnforcementLayerOutcome
        let websiteOutcome: LocalEnforcementLayerOutcome

        #if os(iOS)
        screenTimeEnforcer.removeAllBlocks()
        reassertNonTimerContexts()
        appOutcome = screenTimeEnforcer.timerClearOutcome(
            previousTargetCount: priorAppCount
        )

        let remainingDomains = nonTimerWebsiteDomains
        let didUpdateRemainingPolicy = await SafariContentBlockerManager.shared
            .updateBlockedDomains(remainingDomains)
        websiteOutcome = didUpdateRemainingPolicy
            ? .inactive(previousTargetCount: priorWebsiteCount)
            : LocalEnforcementLayerOutcome(
                targetCount: priorWebsiteCount,
                state: .failed,
                reasonCode: .internalError
            )
        isScreenTimeAuthorized = screenTimeEnforcer.isAuthorized
        isEnforcing = screenTimeEnforcer.isAnyStoreActive ||
            (didUpdateRemainingPolicy && !remainingDomains.isEmpty)
        #elseif os(macOS)
        let remainingDomains = nonTimerWebsiteDomains
        let didClearAppPolicy: Bool
        let didClearWebsitePolicy: Bool
        let previousSession = MacAppEnforcementUnionPlanner.sessionTargets(
            saved: macAppBlocker.blockedBundleIds,
            sessionActive: true
        )

        applyMacAppUnion()
        didClearAppPolicy = MacAppEnforcementUnionPlanner.sessionContributionRemoved(
            previousSession: previousSession,
            schedule: activeScheduleMacBundleIds,
            remaining: macAppBlocker.enforcingBundleIds,
            nonTimer: MacAppEnforcementUnionPlanner.nonTimerTargets(
                saved: Set(macAppBlocker.blockedBundleIds),
                nonTimerActive: hasNonTimerBlockingContext
            )
        )

        if hasNonTimerBlockingContext {
            if remainingDomains.isEmpty {
                didClearWebsitePolicy = await networkExtensionManager.disableFilterAndWait()
            } else {
                didClearWebsitePolicy = await networkExtensionManager.enableFilterAndWait(
                    domains: remainingDomains,
                    blockingIsActive: true
                )
            }
        } else {
            if !didClearAppPolicy {
                macAppBlocker.stopBlocking()
            }
            didClearWebsitePolicy = await networkExtensionManager.disableFilterAndWait()
        }

        appOutcome = didClearAppPolicy
            ? .inactive(previousTargetCount: priorAppCount)
            : LocalEnforcementLayerOutcome(
                targetCount: priorAppCount,
                state: .failed,
                reasonCode: .internalError
            )
        websiteOutcome = didClearWebsitePolicy
            ? .inactive(previousTargetCount: priorWebsiteCount)
            : LocalEnforcementLayerOutcome(
                targetCount: priorWebsiteCount,
                state: .failed,
                reasonCode: .networkFilterUnavailable
            )
        isEnforcing = hasNonTimerBlockingContext &&
            (macAppBlocker.isEnabled || (!remainingDomains.isEmpty && didClearWebsitePolicy))
        #else
        appOutcome = .inactive(previousTargetCount: priorAppCount)
        websiteOutcome = .inactive(previousTargetCount: priorWebsiteCount)
        isEnforcing = false
        #endif

        let snapshot = LocalEnforcementSnapshot(
            sessionId: sessionId,
            activeWebsiteDomains: priorDomains,
            appOutcome: appOutcome,
            websiteOutcome: websiteOutcome
        )
        applyReceiptFailure(snapshot)
        #if os(iOS)
        publishSessionReason(active: false)
        #endif
        return snapshot
    }
}
