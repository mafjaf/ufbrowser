import SwiftUI

struct TabStripView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.browserTheme) private var theme

    var body: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: 72, height: 1)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(app.tabs) { tab in
                        TabChip(tab: tab, selected: tab.id == app.selectedTabID)
                    }
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 6)
            }
            Button {
                app.newTab()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 26, height: 26)
                    .background(RoundedRectangle(cornerRadius: theme.smallCornerRadius).fill(theme.tabHover.opacity(0.01)))
            }
            .buttonStyle(.plain)
            .help(L10n.tr("New Tab"))
            .padding(.trailing, 10)
        }
        .frame(height: 40)
        .background(
            ZStack {
                VisualEffectView(material: theme.glassMaterial, blendingMode: .behindWindow)
                theme.glassOverlay
            }
        )
    }
}

private struct TabChip: View {
    @EnvironmentObject var app: AppState
    @Environment(\.browserTheme) private var theme
    @ObservedObject var tab: BrowserTab
    let selected: Bool
    @State private var hovering = false

    private var iconName: String {
        if tab.kind == .settings { return "gearshape" }
        return tab.isPrivate ? "eye.slash" : "globe"
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: iconName)
                .font(.system(size: 10))
                .foregroundStyle(selected ? theme.accent : Color.secondary)

            Text(tab.displayTitle)
                .lineLimit(1)
                .font(.system(size: 12, weight: selected ? .semibold : .regular))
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
        .padding(.horizontal, 10)
        .frame(height: 26)
        .frame(minWidth: 120, maxWidth: 210)
        .background(
            RoundedRectangle(cornerRadius: theme.smallCornerRadius)
                .fill(selected ? theme.tabSelected : (hovering ? theme.tabHover : Color.clear))
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.smallCornerRadius)
                .stroke(selected ? theme.accent.opacity(0.45) : Color.clear, lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture { app.select(tab) }
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: selected)
        .help(tab.url?.absoluteString ?? L10n.tr("New Tab"))
    }
}
