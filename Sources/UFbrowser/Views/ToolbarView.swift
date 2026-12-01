import SwiftUI

struct ToolbarView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.browserTheme) private var theme

    private var height: CGFloat {
        app.data.settings.layout.compactToolbar ? 36 : 44
    }

    var body: some View {
        Group {
            if let tab = app.selectedTab {
                ToolbarContent(tab: tab)
            } else {
                Color.clear
            }
        }
        .frame(height: height)
        .background(
            ZStack {
                VisualEffectView(material: theme.glassMaterial, blendingMode: .behindWindow)
                theme.glassOverlay
            }
        )
    }
}

private struct ToolbarContent: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var tab: BrowserTab

    var body: some View {
        HStack(spacing: 8) {
            navButton("chevron.left", enabled: tab.kind == .web && tab.canGoBack) { app.goBack() }
            navButton("chevron.right", enabled: tab.kind == .web && tab.canGoForward) { app.goForward() }
            navButton(tab.isLoading ? "xmark" : "arrow.clockwise", enabled: tab.kind == .web) {
                if tab.isLoading {
                    app.stopLoading()
                } else {
                    app.reload()
                }
            }

            OmniboxView(tab: tab)
                .frame(maxWidth: .infinity)

            navButton(app.isCurrentBookmarked() ? "star.fill" : "star", enabled: tab.kind == .web) {
                app.toggleBookmark()
            }
            navButton("sidebar.left", enabled: true) {
                app.togglePanelSection()
            }
            navButton("gearshape", enabled: true) {
                app.openSettingsTab()
            }
        }
        .padding(.horizontal, 10)
    }

    private func navButton(_ systemName: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .medium))
                .frame(width: 26, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(enabled ? Color.primary : Color.secondary.opacity(0.4))
        .disabled(!enabled)
    }
}
