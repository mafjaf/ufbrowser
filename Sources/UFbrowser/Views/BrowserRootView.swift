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
        .overlay(alignment: .topTrailing) {
            updateBanner
        }
    }

    @ViewBuilder
    private var updateBanner: some View {
        if let release = updater.availableRelease {
            HStack(spacing: 10) {
                Image(systemName: "arrow.down.circle.fill")
                    .foregroundStyle(theme.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.tr("Update Available"))
                        .font(.system(size: 12, weight: .semibold))
                    Text(L10n.format("Version %@", release.version))
                        .font(.system(size: 11))
                        .foregroundStyle(theme.textSecondary)
                }
                if updater.isInstalling {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Button(L10n.tr("Install")) {
                        updater.install(release)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                }
                Button {
                    updater.dismissUpdate()
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.plain)
                .foregroundStyle(theme.textSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(theme.stroke, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.2), radius: 12, y: 4)
            .padding(.top, 48)
            .padding(.trailing, 16)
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
