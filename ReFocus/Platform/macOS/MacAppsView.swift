import SwiftUI

#if os(macOS)
import AppKit

struct MacAppsView: View {
    @StateObject private var appBlocker = MacAppBlocker.shared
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
        HStack(alignment: .center, spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Apps")
                    .font(.system(size: 30, weight: .semibold, design: .default))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Apps are picked on Mac. Sites can appear on Mac and iPhone.")
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.md)

            Button {
                showingAppPicker = true
            } label: {
                Label(appBlocker.blockedApps.isEmpty ? "Choose Apps" : "Edit", systemImage: appBlocker.blockedApps.isEmpty ? "plus" : "slider.horizontal.3")
                    .font(DesignSystem.Typography.buttonSmall)
                    .foregroundStyle(DesignSystem.Colors.background)
                    .padding(.horizontal, DesignSystem.Spacing.md)
                    .frame(height: 40)
                    .background {
                        Capsule()
                            .fill(DesignSystem.Colors.accent)
                    }
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - App List Card

    private var appBlockingNotice: some View {
        let hasApps = !appBlocker.blockedApps.isEmpty
        let appCount = appBlocker.blockedApps.count
        let selectionLine = hasApps ? "\(appCount) \(appCount == 1 ? "app" : "apps") selected." : "Choose apps on Mac."
        let hasPermission = appBlocker.hasAccessibilityPermission

        return VStack(alignment: .leading, spacing: DesignSystem.Spacing.md) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Apps on Mac")
                    .font(DesignSystem.Typography.headline)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(selectionLine)
                    .font(DesignSystem.Typography.captionMedium)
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
    }

    private var emptyAppListRow: some View {
        HStack(spacing: DesignSystem.Spacing.md) {
            ReFocusTargetMark(kind: .apps, size: 34, tint: DesignSystem.Colors.textSecondary)

            VStack(alignment: .leading, spacing: 3) {
                Text("No apps picked")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("Choose a few apps to quiet during Focus.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
            }

            Spacer(minLength: DesignSystem.Spacing.md)

            Button("Choose") {
                showingAppPicker = true
            }
            .font(DesignSystem.Typography.captionMedium)
            .foregroundStyle(DesignSystem.Colors.accent)
            .buttonStyle(.plain)
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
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

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(DesignSystem.Typography.captionMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .lineLimit(1)

                Text(detail)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: DesignSystem.Spacing.sm)

            if let status {
                Text(status)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(tint)
                    .lineLimit(1)
            }

            if let actionTitle, let action {
                Button(actionTitle) {
                    action()
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint)
                .buttonStyle(.plain)
            }
        }
        .padding(DesignSystem.Spacing.sm)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    // MARK: - App List

    private var appList: some View {
        LazyVStack(spacing: DesignSystem.Spacing.sm) {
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

            // App info
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: DesignSystem.Spacing.xs) {
                    Text(app.name)
                        .font(DesignSystem.Typography.bodyMedium)
                        .foregroundStyle(DesignSystem.Colors.textPrimary)
                        .lineLimit(1)

                    if isNew {
                        Text("NEW")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(DesignSystem.Colors.accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background {
                                Capsule()
                                    .fill(DesignSystem.Colors.accent.opacity(0.12))
                            }
                    }
                }

                Text(isNew ? "Added to Focus" : "Selected on Mac")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
                    .lineLimit(1)
            }

            Spacer()

            // Delete button
            Button {
                showingDeleteConfirm = true
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(isHovered ? DesignSystem.Colors.destructive : DesignSystem.Colors.textMuted)
            }
            .buttonStyle(.plain)
            .opacity(isHovered ? 1 : 0.6)
        }
        .padding(DesignSystem.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                .fill(isNew ? DesignSystem.Colors.accent.opacity(0.08) : DesignSystem.Colors.backgroundCard)
        }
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
            }

            Spacer()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .frame(width: 30, height: 30)
                    .background {
                        Circle()
                            .fill(DesignSystem.Colors.backgroundCard)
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
        VStack(spacing: DesignSystem.Spacing.md) {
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
            .background(DesignSystem.Colors.backgroundCard)
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.md))
            .overlay {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
            }

            HStack(spacing: DesignSystem.Spacing.sm) {
                statusPill(icon: "folder", text: "\(installedApps.count) found")
                statusPill(icon: "checkmark.circle", text: "\(appBlocker.blockedBundleIds.count) selected")
                statusPill(icon: "line.3.horizontal.decrease.circle", text: "\(filteredApps.count) shown")

                Spacer()
            }
        }
        .padding(.horizontal, DesignSystem.Spacing.lg)
        .padding(.top, DesignSystem.Spacing.lg)
        .padding(.bottom, DesignSystem.Spacing.md)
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
            ProgressView()
                .controlSize(.large)

            VStack(spacing: 4) {
                Text("Scanning Applications")
                    .font(DesignSystem.Typography.bodyMedium)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text("ReFocus is reading installed apps from Mac.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)
            }
            Spacer()
        }
    }

    private var emptySearchState: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Spacer()

            Image(systemName: "magnifyingglass")
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(DesignSystem.Colors.textMuted)

            Text(searchText.isEmpty ? "No Applications Found" : "No Matches")
                .font(DesignSystem.Typography.bodyMedium)
                .foregroundStyle(DesignSystem.Colors.textPrimary)

                Text(searchText.isEmpty ? "No apps were found in /Applications." : "Try another app name.")
                    .font(DesignSystem.Typography.caption)
                    .foregroundStyle(DesignSystem.Colors.textMuted)

            if !searchText.isEmpty {
                Button("Clear Search") {
                    searchText = ""
                }
                .buttonStyle(.plain)
                .foregroundStyle(DesignSystem.Colors.accent)
            }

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
            Capsule()
                .fill(DesignSystem.Colors.backgroundCard)
        }
        .overlay {
            Capsule()
                .strokeBorder(DesignSystem.Colors.border, lineWidth: 1)
        }
    }

    private func loadInstalledApps() async {
        let apps = await Task.detached {
            let applicationsURL = URL(fileURLWithPath: "/Applications")
            let fileManager = FileManager.default

            guard let contents = try? fileManager.contentsOfDirectory(
                at: applicationsURL,
                includingPropertiesForKeys: [.isApplicationKey],
                options: [.skipsHiddenFiles]
            ) else {
                return [AppInfo]()
            }

            var apps: [AppInfo] = []

            for url in contents where url.pathExtension == "app" {
                guard let bundle = Bundle(url: url),
                      let bundleId = bundle.bundleIdentifier else {
                    continue
                }

                let name = (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                    ?? (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String)
                    ?? url.deletingPathExtension().lastPathComponent

                let icon = NSWorkspace.shared.icon(forFile: url.path)

                apps.append(AppInfo(
                    name: name,
                    bundleId: bundleId,
                    icon: icon,
                    path: url
                ))
            }

            return apps.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }.value

        await MainActor.run {
            installedApps = apps
            isLoading = false
        }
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
                        .foregroundStyle(isBlocked ? DesignSystem.Colors.textMuted : DesignSystem.Colors.textPrimary)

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
                        .frame(width: 34, height: 34)
                    .foregroundStyle(DesignSystem.Colors.accent)
                    .opacity(isHovered ? 1 : 0.72)
                }
            }
            .padding(.vertical, DesignSystem.Spacing.sm)
            .padding(.horizontal, DesignSystem.Spacing.md)
            .background {
                RoundedRectangle(cornerRadius: DesignSystem.Radius.md)
                    .fill(isHovered ? DesignSystem.Colors.backgroundCardHover : DesignSystem.Colors.backgroundCard)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isBlocked ? "Remove \(app.name) from blocked apps" : "Add \(app.name) to blocked apps")
        .help(isBlocked ? "Remove from blocked apps" : "Add to blocked apps")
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
