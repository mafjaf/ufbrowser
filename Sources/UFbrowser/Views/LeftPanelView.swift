import SwiftUI
import AppKit

struct LeftPanelView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.browserTheme) private var theme
    @ObservedObject var data: BrowserData
    @ObservedObject var downloads: DownloadManager

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: 28)
            sectionSwitcher
            Divider()
            content
        }
        .background(
            ZStack {
                VisualEffectView(material: .sidebar, blendingMode: .behindWindow)
                theme.sidebar.opacity(0.30)
            }
        )
    }

    private var sectionSwitcher: some View {
        HStack(spacing: 4) {
            sectionButton(.tabs, icon: "square.on.square", title: L10n.tr("Tabs"))
            sectionButton(.library(.bookmarks), icon: "book", title: L10n.tr("Bookmarks"))
            sectionButton(.library(.history), icon: "clock", title: L10n.tr("History"))
            sectionButton(.library(.downloads), icon: "arrow.down.circle", title: L10n.tr("Downloads"))

            Spacer(minLength: 0)

            Button {
                app.newTab()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .semibold))
                    .frame(width: 26, height: 22)
                    .background(RoundedRectangle(cornerRadius: theme.smallCornerRadius).fill(theme.tabHover))
            }
            .buttonStyle(.plain)
            .help(L10n.tr("New Tab"))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    private func sectionButton(_ section: PanelSection, icon: String, title: String) -> some View {
        let selected = app.panelSection == section
        return Button {
            app.selectPanelSection(section)
        } label: {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .medium))
                .frame(width: 26, height: 22)
                .background(
                    RoundedRectangle(cornerRadius: theme.smallCornerRadius)
                        .fill(selected ? theme.accent.opacity(0.18) : Color.clear)
                )
                .foregroundStyle(selected ? theme.accent : Color.secondary)
        }
        .buttonStyle(.plain)
        .help(title)
    }

    @ViewBuilder
    private var content: some View {
        switch app.panelSection {
        case .tabs:
            VerticalTabRail()
        case .library(let section):
            LibraryContentView(section: section, data: data, downloads: downloads)
        }
    }
}

struct VerticalTabRail: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 2) {
                ForEach(app.tabs) { tab in
                    VerticalTabRow(tab: tab, selected: tab.id == app.selectedTabID)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
        }
    }
}

private struct VerticalTabRow: View {
    @EnvironmentObject var app: AppState
    @Environment(\.browserTheme) private var theme
    @ObservedObject var tab: BrowserTab
    let selected: Bool
    @State private var hovering = false

    private var rowHeight: CGFloat {
        switch app.data.settings.layout.density {
        case .compact: return 26
        case .regular: return 32
        case .comfy: return 38
        }
    }

    private var iconName: String {
        if tab.kind == .settings { return "gearshape" }
        return tab.isPrivate ? "eye.slash" : "globe"
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: iconName)
                .font(.system(size: 11))
                .foregroundStyle(selected ? theme.accent : Color.secondary)
                .frame(width: 14)

            Text(tab.displayTitle)
                .font(.system(size: 12, weight: selected ? .semibold : .regular))
                .lineLimit(1)
                .foregroundStyle(selected ? Color.primary : Color.secondary)

            Spacer(minLength: 2)

            if hovering || selected {
                Button {
                    app.closeTab(tab)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Color.secondary)
                        .frame(width: 16, height: 16)
                        .background(Circle().fill(theme.tabHover))
                }
                .buttonStyle(.plain)
                .help(L10n.tr("Close Tab"))
            }
        }
        .padding(.horizontal, 8)
        .frame(height: rowHeight)
        .background(
            RoundedRectangle(cornerRadius: theme.smallCornerRadius)
                .fill(selected ? theme.tabSelected : (hovering ? theme.tabHover : Color.clear))
        )
        .overlay(alignment: .leading) {
            if selected {
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(theme.accent)
                    .frame(width: 3)
                    .padding(.vertical, 5)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { app.select(tab) }
        .onHover { hovering = $0 }
        .contextMenu {
            Button(L10n.tr("Close Tab")) { app.closeTab(tab) }
        }
        .help(tab.url?.absoluteString ?? L10n.tr("New Tab"))
    }
}
