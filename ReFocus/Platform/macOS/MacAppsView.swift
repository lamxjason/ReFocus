import SwiftUI

#if os(macOS)
import AppKit

struct MacAppsView: View {
    @StateObject private var appBlocker = MacAppBlocker.shared
    @StateObject private var websiteSyncManager = WebsiteSyncManager.shared
    @State private var showingAppPicker = false
    @State private var searchText = ""
    @State private var recentlyAdded: String?

    var filteredApps: [BlockedMacApp] {
        if searchText.isEmpty {
            return appBlocker.blockedApps
        }
        return appBlocker.blockedApps.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.bundleId.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
                    macAppsHeader
                    appBlockingNotice
                    BlockerIdentityCatalogSection(
                        savedDomains: websiteSyncManager.domains
                    ) { identity, selected in
                        Task {
                            await BlockerIdentityCatalogActions.apply(
                                identity,
                                selected: selected,
                                websites: websiteSyncManager
                            )
                        }
                    }
                }
                .padding(.horizontal, DesignSystem.Spacing.xl)
                .padding(.top, DesignSystem.Spacing.xl)
                .padding(.bottom, DesignSystem.Spacing.xl + 24)
                .frame(maxWidth: 980, alignment: .topLeading)
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .navigationTitle("Apps")
        .sheet(isPresented: $showingAppPicker) {
            MacAppPickerSheet { app in
                addApp(app)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .refocusNavigationRequest)) { notification in
            handleNavigationRequest(notification)
        }
    }

    // MARK: - Header

    private var macAppsHeader: some View {
        // Calm/Opal list header: more breath, paper Edit when ready.
        HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
                Text("Apps")
                    .font(DesignSystem.Typography.timerSmall)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(BlockerIdentityHonestyPlanner.macAppsHeaderDetail(
                    bundleIds: appBlocker.blockedApps.map(\.bundleId)
                ))
                    .font(DesignSystem.Typography.callout)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)

            Spacer(minLength: DesignSystem.Spacing.md)

            Button {
                showingAppPicker = true
            } label: {
                Text(appBlocker.blockedApps.isEmpty ? "Choose" : "Edit")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
        }
        .padding(.top, DesignSystem.Spacing.sm)
        .accessibilityElement(children: .combine)
    }

    // MARK: - App List Card

    private var appBlockingNotice: some View {
        let hasApps = !appBlocker.blockedApps.isEmpty
        let appCount = appBlocker.blockedApps.count
        let selectionLine = hasApps ? "\(appCount) \(appCount == 1 ? "app" : "apps") selected." : "Choose apps on Mac."
        let hasPermission = appBlocker.hasAccessibilityPermission

        return VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Apps on Mac")
                    .font(DesignSystem.Typography.headline)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(selectionLine)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !hasPermission {
                macSetupRow(
                    title: "Accessibility required",
                    detail: "Allow once so ReFocus can close selected apps.",
                    icon: "hand.raised.fill",
                    tint: DesignSystem.Colors.textSecondary,
                    actionTitle: "Open",
                    action: {
                        appBlocker.requestAccessibilityPermission()
                        appBlocker.openAccessibilityPreferences()
                    }
                )
            }

            if hasApps {
                appList
            } else {
                emptyAppListRow
            }
        }
        .padding(DesignSystem.Spacing.lg)
    }

    private var emptyAppListRow: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            ReFocusTargetMark(kind: .apps, size: 40, tint: DesignSystem.Colors.textSecondary)

            VStack(spacing: 4) {
                Text("No apps picked")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Choose a few apps to quiet during Focus.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                showingAppPicker = true
            } label: {
                Text("Choose Apps")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, DesignSystem.Spacing.md)
                    .padding(.vertical, 8)
                    .background {
                        Capsule(style: .continuous)
                            .fill(DesignSystem.Colors.brand)
                    }
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DesignSystem.Spacing.xl)
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .accessibilityLabel("No apps picked. Choose a few apps to quiet during Focus.")
    }

    private func macSetupRow(
        title: String,
        detail: String,
        status: String? = nil,
        icon: String,
        tint: Color,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) -> some View {
        HStack(alignment: .center, spacing: DesignSystem.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 28, height: 28)
                .background {
                    Circle()
                        .fill(DesignSystem.Colors.backgroundSubtle)
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(detail)
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            if let status {
                Text(status)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .lineLimit(1)
            }

            if let actionTitle, let action {
                Button(actionTitle) {
                    action()
                }
                .font(DesignSystem.Typography.captionMedium)
                .foregroundStyle(DesignSystem.Colors.background)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background {
                    Capsule(style: .continuous)
                        .fill(DesignSystem.Colors.brand)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md, style: .continuous)
                .fill(DesignSystem.Colors.backgroundSubtle.opacity(0.9))
        }
    }

    // MARK: - App List

    private var appList: some View {
        LazyVStack(spacing: DesignSystem.Spacing.md) {
            ForEach(filteredApps) { app in
                MacAppRowView(
                    app: app,
                    isNew: recentlyAdded == app.bundleId
                ) {
                    withAnimation(.easeOut(duration: 0.25)) {
                        appBlocker.removeBlockedApp(app)
                    }
                }
                .transition(.asymmetric(
                    insertion: .scale(scale: 0.8).combined(with: .opacity),
                    removal: .scale(scale: 0.8).combined(with: .opacity)
                ))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: appBlocker.blockedApps.count)
    }

    private func handleNavigationRequest(_ notification: Notification) {
        let screen = (notification.userInfo?[ReFocusDeepLinkKey.screen] as? String)?.lowercased()
        let modal = (notification.userInfo?[ReFocusDeepLinkKey.modal] as? String)?.lowercased()

        switch modal ?? screen {
        case "app-picker", "apps-picker", "mac-app-picker":
            showingAppPicker = true
        default:
            break
        }
    }

    // MARK: - Actions

    private func addApp(_ app: BlockedMacApp) {
        // Check for duplicates
        guard !appBlocker.blockedApps.contains(where: { $0.bundleId == app.bundleId }) else {
            return
        }

        appBlocker.addBlockedApp(app)
        let hosts = BlockerIdentityHonestyPlanner.hostsToPersist(macBundleId: app.bundleId)
        if !hosts.isEmpty {
            Task {
                for domain in hosts {
                    _ = try? await websiteSyncManager.addWebsite(domain)
                }
            }
        }

        // Trigger animation for newly added item
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            recentlyAdded = app.bundleId
        }

        // Clear the "new" highlight after a moment
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation {
                recentlyAdded = nil
            }
        }
    }
}

// MARK: - App Row View

struct MacAppRowView: View {
    let app: BlockedMacApp
    var isNew: Bool = false
    let onDelete: () -> Void

    @State private var showingDeleteConfirm = false
    @State private var isHovered = false

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            MacAppIcon(
                app: app,
                size: 40,
                cornerRadius: 8,
                fallbackTint: DesignSystem.Colors.textSecondary
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(app.name)
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(isNew ? "Just added" : "Selected on Mac")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                showingDeleteConfirm = true
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(isHovered ? DesignSystem.Colors.destructive : DesignSystem.Colors.textMuted)
            }
            .buttonStyle(.plain)
            .opacity(isHovered ? 1 : 0.55)
            .help("Remove \(app.name)")
        }
        .padding(.vertical, DesignSystem.Spacing.md)
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .focusGlassCard(
            cornerRadius: DesignSystem.Radius.lg,
            selected: isNew
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
        .confirmationDialog("Remove \(app.name)?", isPresented: $showingDeleteConfirm, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                onDelete()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

// MARK: - App Picker Sheet

struct MacAppPickerSheet: View {
    let onSelect: (BlockedMacApp) -> Void
    @Environment(\.dismiss) var dismiss
    @ObservedObject private var appBlocker = MacAppBlocker.shared

    @State private var installedApps: [AppInfo] = []
    @State private var searchText = ""
    @State private var isLoading = true

    struct AppInfo: Identifiable {
        let id = UUID()
        let name: String
        let bundleId: String
        let icon: NSImage?
        let path: URL
    }

    var filteredApps: [AppInfo] {
        if searchText.isEmpty {
            return installedApps
        }
        return installedApps.filter { app in
            app.name.localizedCaseInsensitiveContains(searchText) ||
            app.bundleId.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ZStack {
            DesignSystem.Colors.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                pickerHeader

                Divider()
                    .background(DesignSystem.Colors.border)

                searchAndStatus

                if isLoading {
                    loadingState
                } else if filteredApps.isEmpty {
                    emptySearchState
                } else {
                    pickerList
                }
            }
        }
        .frame(width: 680, height: 620)
        .task {
            await loadInstalledApps()
        }
    }

    private var pickerHeader: some View {
        HStack(alignment: .top, spacing: DesignSystem.Spacing.md) {
            pickerHeaderIcon

            VStack(alignment: .leading, spacing: 4) {
                Text("Choose Mac apps")
                    .font(DesignSystem.Typography.headline)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("App blocking is local to Mac. Websites stay in the synced policy.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.md)

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .frame(width: 30, height: 30)
                    .background {
                        Circle()
                            .fill(DesignSystem.Colors.backgroundSubtle)
                    }
            }
            .buttonStyle(.plain)
            .help("Close picker")
        }
        .padding(DesignSystem.Spacing.lg)
    }

    @ViewBuilder
    private var pickerHeaderIcon: some View {
        if !appBlocker.blockedApps.isEmpty {
            ReFocusTargetSummaryMark(
                kind: .apps,
                count: appBlocker.blockedApps.count,
                size: 38,
                tint: DesignSystem.Colors.accent
            )
            .frame(width: 44, height: 44, alignment: .center)
        } else {
            ReFocusTargetMark(
                kind: .apps,
                size: 38,
                tint: DesignSystem.Colors.accent
            )
            .frame(width: 44, height: 44, alignment: .center)
        }
    }

    private var searchAndStatus: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            HStack(spacing: DesignSystem.Spacing.sm) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(DesignSystem.Colors.textMuted)

                TextField("Search apps", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(DesignSystem.Typography.body)

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(DesignSystem.Colors.textMuted)
                    }
                    .buttonStyle(.plain)
                    .help("Clear search")
                }
            }
            .padding(DesignSystem.Spacing.md)
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.md,
                elevated: appBlocker.blockedApps.isEmpty,
                shadowRadius: appBlocker.blockedApps.isEmpty ? 12 : 0
            )

            HStack(spacing: DesignSystem.Spacing.sm) {
                statusPill(
                    icon: "checkmark.circle",
                    text: "\(appBlocker.blockedBundleIds.count) selected"
                )

                if !searchText.isEmpty {
                    statusPill(
                        icon: "line.3.horizontal.decrease.circle",
                        text: "\(filteredApps.count) shown"
                    )
                } else if !isLoading {
                    statusPill(
                        icon: "folder",
                        text: "\(installedApps.count) on Mac"
                    )
                }

                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .padding(.top, DesignSystem.Spacing.md)
        .padding(.bottom, DesignSystem.Spacing.sm)
    }

    private var pickerList: some View {
        ScrollView {
            LazyVStack(spacing: DesignSystem.Spacing.xs) {
                ForEach(filteredApps) { app in
                    let isBlocked = appBlocker.blockedBundleIds.contains(app.bundleId)
                    AppPickerRowView(app: app, isBlocked: isBlocked) {
                        toggleApp(app, isBlocked: isBlocked)
                    }
                }
            }
            .padding(.horizontal, DesignSystem.Spacing.lg)
            .padding(.bottom, DesignSystem.Spacing.lg)
        }
    }

    private var loadingState: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Spacer()

            VStack(spacing: DesignSystem.Spacing.md) {
                ProgressView()
                    .controlSize(.regular)
                    .tint(DesignSystem.Colors.textSecondary)

                VStack(spacing: 4) {
                    Text("Looking for apps")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text("Reading what is installed on this Mac.")
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                }
            }
            .padding(DesignSystem.Spacing.xl)
            .frame(maxWidth: 320)
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.lg,
                elevated: appBlocker.blockedApps.isEmpty,
                shadowRadius: appBlocker.blockedApps.isEmpty ? 14 : 0
            )

            Spacer()
        }
    }

    private var emptySearchState: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Spacer()

            VStack(spacing: DesignSystem.Spacing.md) {
                Image(systemName: searchText.isEmpty ? "square.stack.3d.up.slash" : "magnifyingglass")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textMuted)

                VStack(spacing: 4) {
                    Text(searchText.isEmpty ? "No apps found" : "No matches")
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)

                    Text(
                        searchText.isEmpty
                            ? "Nothing showed up on this Mac."
                            : "Try another app name."
                    )
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                }

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Text("Clear search")
                            .font(DesignSystem.Typography.captionMedium)
                            .foregroundStyle(DesignSystem.Colors.background)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background {
                                Capsule(style: .continuous)
                                    .fill(DesignSystem.Colors.brand)
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(DesignSystem.Spacing.xl)
            .frame(maxWidth: 320)
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.lg,
                elevated: appBlocker.blockedApps.isEmpty,
                shadowRadius: appBlocker.blockedApps.isEmpty ? 14 : 0
            )

            Spacer()
        }
    }

    private func statusPill(icon: String, text: String) -> some View {
        HStack(spacing: DesignSystem.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
            Text(text)
                .font(DesignSystem.Typography.captionMedium)
        }
        .foregroundStyle(DesignSystem.Colors.textSecondary)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background {
            Capsule(style: .continuous)
                .fill(DesignSystem.Colors.backgroundSubtle)
        }
    }

    private func loadInstalledApps() async {
        let apps = await Task.detached {
            Self.scanInstalledApps()
        }.value

        await MainActor.run {
            installedApps = apps
            isLoading = false
        }
    }

    nonisolated private static func scanInstalledApps() -> [AppInfo] {
        let fileManager = FileManager.default
        let roots = MacAppCatalogPlanner.searchRoots(
            homeDirectory: FileManager.default.homeDirectoryForCurrentUser.path
        )
        var collected: [AppInfo] = []

        for rootPath in roots {
            let root = URL(fileURLWithPath: rootPath)
            guard let contents = try? fileManager.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: [.isApplicationKey, .isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else {
                continue
            }

            for url in contents {
                if MacAppCatalogPlanner.shouldCollectApp(pathExtension: url.pathExtension),
                   let app = appInfo(at: url) {
                    collected.append(app)
                    continue
                }

                var isDirectory: ObjCBool = false
                guard fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory),
                      MacAppCatalogPlanner.shouldDescendOneLevel(
                        name: url.lastPathComponent,
                        pathExtension: url.pathExtension,
                        isDirectory: isDirectory.boolValue
                      ),
                      let nested = try? fileManager.contentsOfDirectory(
                        at: url,
                        includingPropertiesForKeys: [.isApplicationKey],
                        options: [.skipsHiddenFiles]
                      ) else {
                    continue
                }

                for nestedURL in nested where MacAppCatalogPlanner.shouldCollectApp(pathExtension: nestedURL.pathExtension) {
                    if let app = appInfo(at: nestedURL) {
                        collected.append(app)
                    }
                }
            }
        }

        let uniqueIds = MacAppCatalogPlanner.uniqueBundleIdsKeepingFirst(collected.map(\.bundleId))
        let unique = uniqueIds.compactMap { id in collected.first { $0.bundleId == id } }
        return unique.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    nonisolated private static func appInfo(at url: URL) -> AppInfo? {
        guard let bundle = Bundle(url: url),
              let bundleId = bundle.bundleIdentifier else {
            return nil
        }
        let name = (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String)
            ?? url.deletingPathExtension().lastPathComponent
        return AppInfo(
            name: name,
            bundleId: bundleId,
            icon: NSWorkspace.shared.icon(forFile: url.path),
            path: url
        )
    }

    private func selectApp(_ app: AppInfo) {
        var iconData: Data?
        if let icon = app.icon {
            iconData = icon.tiffRepresentation
        }

        let blockedApp = BlockedMacApp(
            bundleId: app.bundleId,
            name: app.name,
            iconData: iconData
        )
        onSelect(blockedApp)
    }

    private func toggleApp(_ app: AppInfo, isBlocked: Bool) {
        if isBlocked {
            appBlocker.removeBlockedApp(bundleId: app.bundleId)
        } else {
            selectApp(app)
        }
    }
}

// MARK: - App Picker Row

struct AppPickerRowView: View {
    let app: MacAppPickerSheet.AppInfo
    let isBlocked: Bool
    let onToggle: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: DesignSystem.Spacing.md) {
                appIdentityIcon

                VStack(alignment: .leading, spacing: 2) {
                    Text(app.name)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(isBlocked ? DesignSystem.Colors.textSecondary : DesignSystem.Colors.textPrimary)

                    Text(pickerRowDetail)
                        .font(DesignSystem.Typography.caption)
                        .foregroundStyle(DesignSystem.Colors.textMuted)
                        .lineLimit(1)
                }

                Spacer()

                if isBlocked {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.brand)
                        .frame(width: 34, height: 34)
                } else {
                    Image(systemName: "plus")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(DesignSystem.Colors.textSecondary)
                        .frame(width: 34, height: 34)
                        .opacity(isHovered ? 1 : 0.7)
                }
            }
            .padding(.vertical, DesignSystem.Spacing.sm)
            .padding(.horizontal, DesignSystem.Spacing.md)
            .focusGlassCard(
                cornerRadius: DesignSystem.Radius.md,
                selected: isBlocked
            )
            .opacity(isHovered || isBlocked ? 1 : 0.92)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isBlocked ? "Remove \(app.name) from Focus apps" : "Add \(app.name) to Focus apps")
        .help(isBlocked ? "Remove from Focus apps" : "Add to Focus apps")
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.15)) {
                isHovered = hovering
            }
        }
    }

    private var appIdentityIcon: some View {
        appIdentityArtwork
        .frame(width: 42, height: 42)
        .accessibilityHidden(true)
    }

    private var pickerRowDetail: String {
        isBlocked ? "Selected on Mac" : "Choose for Focus"
    }

    @ViewBuilder
    private var appIdentityArtwork: some View {
        if let icon = app.icon {
            Image(nsImage: icon)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 38, height: 38)
        } else {
            MacAppInitialTile(
                name: app.name,
                size: 38,
                tint: DesignSystem.Colors.textMuted
            )
        }
    }
}

#Preview {
    MacAppsView()
        .frame(width: 600, height: 500)
}
#endif
