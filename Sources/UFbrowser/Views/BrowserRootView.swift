import SwiftUI

struct BrowserRootView: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var data: BrowserData
    @ObservedObject private var updater = UpdateChecker.shared
    @Environment(\.colorScheme) private var systemScheme

    var body: some View {
        Group {
            if data.settings.layout.tabLayout == .sidebar {
                sidebarLayout
            } else {
                topLayout
            }
        }
        .background(theme.background)
        .background(WindowConfigurator())
        .frame(minWidth: 760, minHeight: 500)
        .environment(\.browserTheme, theme)
        .tint(theme.accent)
        .preferredColorScheme(preferredScheme)
        .overlay(alignment: notificationAlignment) {
            VStack(alignment: notificationHorizontalAlignment, spacing: 8) {
                updateNotification
                restoreNotification
            }
            .padding(notificationPadding)
        }
        .task(id: updateAutoHideKey) {
            guard notifications.enabled,
                  notifications.showUpdateBanner,
                  notifications.autoHideUpdateBanner,
                  updater.isBannerVisible,
                  updater.availableRelease != nil
            else {
                return
            }
            let delay = max(1, notifications.updateAutoHideDelay)
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled else { return }
            updater.hideBanner()
        }
        .task(id: restoreAutoHideKey) {
            guard notifications.enabled,
                  notifications.showRestorePrompt,
                  notifications.autoHideRestorePrompt,
                  app.isRestoreBannerVisible,
                  app.pendingRestore != nil
            else {
                return
            }
            let delay = max(1, notifications.restoreAutoHideDelay)
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled else { return }
            app.hideRestoreBanner()
        }
        .onChange(of: data.settings.notifications.enabled) { _, _ in
            app.presentRestoreBannerIfNeeded()
        }
        .onChange(of: data.settings.notifications.showRestorePrompt) { _, _ in
            app.presentRestoreBannerIfNeeded()
        }
    }

    @ViewBuilder
    private var updateNotification: some View {
        if notifications.enabled,
           notifications.showUpdateBanner,
           updater.isBannerVisible,
           let release = updater.availableRelease {
            NotificationCard(
                icon: "arrow.down.circle.fill",
                title: L10n.tr("Update Available"),
                subtitle: L10n.format("Version %@", release.version),
                actionTitle: L10n.tr("Install"),
                theme: theme,
                isActionEnabled: !updater.isInstalling,
                isLoading: updater.isInstalling,
                action: { updater.install(release) },
                onDismiss: { updater.dismissUpdate() }
            )
        }
    }

    @ViewBuilder
    private var restoreNotification: some View {
        if notifications.enabled,
           notifications.showRestorePrompt,
           app.isRestoreBannerVisible,
           let snapshot = app.pendingRestore {
            NotificationCard(
                icon: "clock.arrow.circlepath",
                title: L10n.tr("Previous Session"),
                subtitle: L10n.format("%d tabs", Int32(snapshot.tabs.count)),
                actionTitle: L10n.tr("Restore"),
                theme: theme,
                action: { app.restorePreviousSession() },
                onDismiss: { app.dismissRestorePrompt() }
            )
        }
    }

    private var resolvedScheme: ColorScheme {
        switch data.settings.theme.appearance {
        case .system: return systemScheme
        case .light: return .light
        case .dark: return .dark
        }
    }

    private var preferredScheme: ColorScheme? {
        data.settings.theme.appearance == .system ? nil : resolvedScheme
    }

    private var theme: BrowserTheme {
        BrowserTheme.resolve(data.settings.theme, scheme: resolvedScheme)
    }

    private var notifications: NotificationConfig {
        data.settings.notifications
    }

    private var notificationAlignment: Alignment {
        switch notifications.position {
        case .topTrailing: return .topTrailing
        case .topLeading: return .topLeading
        case .bottomTrailing: return .bottomTrailing
        case .bottomLeading: return .bottomLeading
        }
    }

    private var notificationHorizontalAlignment: HorizontalAlignment {
        switch notifications.position {
        case .topTrailing, .bottomTrailing: return .trailing
        case .topLeading, .bottomLeading: return .leading
        }
    }

    private var notificationPadding: EdgeInsets {
        switch notifications.position {
        case .topTrailing:
            return EdgeInsets(top: 48, leading: 0, bottom: 0, trailing: 16)
        case .topLeading:
            return EdgeInsets(top: 48, leading: 16, bottom: 0, trailing: 0)
        case .bottomTrailing:
            return EdgeInsets(top: 0, leading: 0, bottom: 16, trailing: 16)
        case .bottomLeading:
            return EdgeInsets(top: 0, leading: 16, bottom: 16, trailing: 0)
        }
    }

    private var updateAutoHideKey: String {
        "\(notifications.enabled)-\(notifications.showUpdateBanner)-\(notifications.autoHideUpdateBanner)-\(notifications.updateAutoHideDelay)-\(updater.availableRelease?.id ?? "none")-\(updater.isBannerVisible)"
    }

    private var restoreAutoHideKey: String {
        let savedAt = app.pendingRestore?.savedAt.timeIntervalSince1970 ?? 0
        return "\(notifications.enabled)-\(notifications.showRestorePrompt)-\(notifications.autoHideRestorePrompt)-\(notifications.restoreAutoHideDelay)-\(savedAt)-\(app.isRestoreBannerVisible)"
    }

    private var topLayout: some View {
        VStack(spacing: 0) {
            TabStripView()
            ToolbarView()
            Divider().opacity(0.5)
            HStack(spacing: 0) {
                if app.showSidebar {
                    SidebarView(data: data, downloads: app.downloads)
                        .frame(width: 280)
                    Divider()
                }
                content
            }
        }
    }

    private var sidebarLayout: some View {
        HStack(spacing: 0) {
            LeftPanelView(data: data, downloads: app.downloads)
                .frame(width: data.settings.layout.panelWidth)
            Divider()
            VStack(spacing: 0) {
                ToolbarView()
                Divider().opacity(0.5)
                content
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let tab = app.selectedTab {
            if tab.kind == .settings {
                SettingsTabView(data: data)
                    .id(tab.id)
            } else if tab.url != nil || tab.webView != nil {
                WebViewContainer(tab: tab, factory: app.factory)
                    .id(tab.id)
            } else {
                StartPageView(tab: tab, data: data)
                    .id(tab.id)
            }
        } else {
            Color.clear
        }
    }
}
