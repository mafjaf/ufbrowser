import SwiftUI

private struct BrowserThemeKey: EnvironmentKey {
    static let defaultValue = BrowserTheme.resolve(ThemeConfig(), scheme: .dark)
}

extension EnvironmentValues {
    var browserTheme: BrowserTheme {
        get { self[BrowserThemeKey.self] }
        set { self[BrowserThemeKey.self] = newValue }
    }
}
