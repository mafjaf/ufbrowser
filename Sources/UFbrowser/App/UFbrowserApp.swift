import SwiftUI

@main
struct UFbrowserApp: App {
    @StateObject private var app = AppState()

    var body: some Scene {
        Window("UFbrowser", id: "main") {
            BrowserRootView(data: app.data)
                .environmentObject(app)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1200, height: 800)
        .commands {
            AppCommands(app: app)
        }
    }
}

struct AppCommands: Commands {
    @ObservedObject var app: AppState

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            Button(L10n.tr("Check for Updates…")) { app.checkForUpdates() }
        }

        CommandGroup(replacing: .newItem) {
            Button(L10n.tr("New Tab")) { app.newTab() }
                .keyboardShortcut("t", modifiers: .command)
            Button(L10n.tr("New Private Tab")) { app.newPrivateTab() }
                .keyboardShortcut("n", modifiers: [.command, .shift])
            Divider()
            Button(L10n.tr("Close Tab")) { app.closeSelectedTab() }
                .keyboardShortcut("w", modifiers: .command)
        }

        CommandMenu(L10n.tr("Navigate")) {
            Button(L10n.tr("Back")) { app.goBack() }
                .keyboardShortcut("[", modifiers: .command)
            Button(L10n.tr("Forward")) { app.goForward() }
                .keyboardShortcut("]", modifiers: .command)
            Button(L10n.tr("Reload")) { app.reload() }
                .keyboardShortcut("r", modifiers: .command)
            Divider()
            Button(L10n.tr("Focus Address Bar")) { app.focusOmnibox() }
                .keyboardShortcut("l", modifiers: .command)
            Button(L10n.tr("Bookmark This Page")) { app.toggleBookmark() }
                .keyboardShortcut("d", modifiers: .command)
        }

        CommandMenu(L10n.tr("Tabs")) {
            Button(L10n.tr("Reopen Closed Tab")) { app.reopenClosedTab() }
                .keyboardShortcut("t", modifiers: [.command, .shift])
            Button(L10n.tr("Restore Previous Session")) { app.restorePreviousSession() }
                .disabled(app.pendingRestore == nil)
            Divider()
            Button(L10n.tr("Next Tab")) { app.nextTab() }
                .keyboardShortcut("]", modifiers: [.command, .shift])
            Button(L10n.tr("Previous Tab")) { app.previousTab() }
                .keyboardShortcut("[", modifiers: [.command, .shift])
            Divider()
            ForEach(1...9, id: \.self) { number in
                Button(L10n.format("Tab %d", Int32(number))) { app.selectTab(at: number - 1) }
                    .keyboardShortcut(KeyEquivalent(Character("\(number)")), modifiers: .command)
            }
        }

        CommandGroup(after: .sidebar) {
            Button(L10n.tr("Toggle Sidebar")) { app.showSidebar.toggle() }
                .keyboardShortcut("s", modifiers: [.command, .shift])
        }

        CommandGroup(replacing: .appSettings) {
            Button(L10n.tr("Settings…")) { app.openSettingsTab() }
                .keyboardShortcut(",", modifiers: .command)
        }
    }
}
