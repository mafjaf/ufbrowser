import SwiftUI

struct OmniboxView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.browserTheme) private var theme
    @ObservedObject var tab: BrowserTab
    @FocusState private var focused: Bool
    @State private var editing = false

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: lockIcon)
                .font(.system(size: 10))
                .foregroundStyle(iconColor)

            TextField(
                L10n.format("Search %@ or enter address", app.data.settings.searchEngine.displayName),
                text: $app.addressText,
                onEditingChanged: { began in
                    editing = began
                    app.isEditingAddress = began
                    if began { focused = true }
                },
                onCommit: {
                    app.isEditingAddress = false
                    editing = false
                    focused = false
                    app.navigate(app.addressText)
                }
            )
            .textFieldStyle(.plain)
            .font(.system(size: 12))
            .focused($focused)

            if editing && !app.addressText.isEmpty {
                Button {
                    app.addressText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 30)
        .background(RoundedRectangle(cornerRadius: theme.cornerRadius + 5).fill(theme.omnibox))
        .overlay(
            RoundedRectangle(cornerRadius: theme.cornerRadius + 5)
                .stroke(focused ? theme.accent.opacity(0.65) : theme.stroke, lineWidth: 1)
        )
        .onChange(of: app.focusOmniboxToken) { _, _ in
            focused = true
        }
        .onChange(of: tab.url) { _, newURL in
            if !editing {
                app.addressText = newURL?.absoluteString ?? ""
            }
        }
    }

    private var lockIcon: String {
        guard let scheme = tab.url?.scheme?.lowercased() else { return "magnifyingglass" }
        return scheme == "https" ? "lock.fill" : "exclamationmark.triangle"
    }

    private var iconColor: Color {
        guard let scheme = tab.url?.scheme?.lowercased() else { return .secondary }
        return scheme == "https" ? .secondary : .orange
    }
}
