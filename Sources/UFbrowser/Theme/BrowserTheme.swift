import SwiftUI
import AppKit

struct BrowserTheme: Sendable {
    var background: Color
    var surface: Color
    var sidebar: Color
    var omnibox: Color
    var tabSelected: Color
    var tabHover: Color
    var stroke: Color
    var accent: Color
    var card: Color
    var textPrimary: Color
    var textSecondary: Color
    var cornerRadius: CGFloat
    var smallCornerRadius: CGFloat
    var glassMaterial: NSVisualEffectView.Material
    var glassOverlay: Color

    static func resolve(_ config: ThemeConfig, scheme: ColorScheme) -> BrowserTheme {
        let palette = Palette(preset: config.preset, scheme: scheme)
        let accent = Color(hex: config.accentHex) ?? palette.accent
        let radius = CGFloat(config.cornerRadius)
        let overlayOpacity = 0.08 + 0.28 * config.glassIntensity
        return BrowserTheme(
            background: palette.background,
            surface: palette.surface,
            sidebar: palette.sidebar,
            omnibox: palette.omnibox,
            tabSelected: palette.tabSelected,
            tabHover: palette.tabHover,
            stroke: palette.stroke,
            accent: accent,
            card: palette.card,
            textPrimary: palette.textPrimary,
            textSecondary: palette.textSecondary,
            cornerRadius: radius,
            smallCornerRadius: max(4, radius - 4),
            glassMaterial: .headerView,
            glassOverlay: palette.background.opacity(overlayOpacity)
        )
    }
}

private struct Palette {
    let background: Color
    let surface: Color
    let sidebar: Color
    let omnibox: Color
    let tabSelected: Color
    let tabHover: Color
    let stroke: Color
    let accent: Color
    let card: Color
    let textPrimary: Color
    let textSecondary: Color

    init(preset: ThemePreset, scheme: ColorScheme) {
        let dark = scheme == .dark
        switch preset {
        case .darkGlass:
            if dark {
                background = Palette.c("#0B0F16")
                surface = Palette.c("#131A24")
                sidebar = Palette.c("#0E141C")
                omnibox = Palette.c("#1A2230")
                tabSelected = Palette.c("#1E2836")
                tabHover = Palette.c("#18202B")
                stroke = Palette.c("#2A3544")
                accent = Palette.c("#6C8CFF")
                card = Palette.c("#161F2B")
                textPrimary = Palette.c("#E8EDF5")
                textSecondary = Palette.c("#9AA7B8")
            } else {
                background = Palette.c("#F3F5F9")
                surface = Palette.c("#FFFFFF")
                sidebar = Palette.c("#E9EDF4")
                omnibox = Palette.c("#FFFFFF")
                tabSelected = Palette.c("#FFFFFF")
                tabHover = Palette.c("#E1E6EF")
                stroke = Palette.c("#C9D1DE")
                accent = Palette.c("#3B6FE0")
                card = Palette.c("#FFFFFF")
                textPrimary = Palette.c("#10151D")
                textSecondary = Palette.c("#5C6878")
            }

        case .midnight:
            if dark {
                background = Palette.c("#070B1A")
                surface = Palette.c("#0D1430")
                sidebar = Palette.c("#0A1028")
                omnibox = Palette.c("#121B3A")
                tabSelected = Palette.c("#1A2650")
                tabHover = Palette.c("#111A38")
                stroke = Palette.c("#26335C")
                accent = Palette.c("#4DD0E1")
                card = Palette.c("#101A38")
                textPrimary = Palette.c("#E6F7FF")
                textSecondary = Palette.c("#8FA6C8")
            } else {
                background = Palette.c("#EEF3FF")
                surface = Palette.c("#FFFFFF")
                sidebar = Palette.c("#E3EBFF")
                omnibox = Palette.c("#FFFFFF")
                tabSelected = Palette.c("#FFFFFF")
                tabHover = Palette.c("#DCE6FF")
                stroke = Palette.c("#C3D2F0")
                accent = Palette.c("#0891B2")
                card = Palette.c("#FFFFFF")
                textPrimary = Palette.c("#0B1730")
                textSecondary = Palette.c("#55688C")
            }

        case .nord:
            if dark {
                background = Palette.c("#2E3440")
                surface = Palette.c("#3B4252")
                sidebar = Palette.c("#2A303B")
                omnibox = Palette.c("#434C5E")
                tabSelected = Palette.c("#4C566A")
                tabHover = Palette.c("#3B4252")
                stroke = Palette.c("#4C566A")
                accent = Palette.c("#88C0D0")
                card = Palette.c("#3B4252")
                textPrimary = Palette.c("#ECEFF4")
                textSecondary = Palette.c("#A3B1C6")
            } else {
                background = Palette.c("#F4F6FA")
                surface = Palette.c("#FFFFFF")
                sidebar = Palette.c("#E5E9F0")
                omnibox = Palette.c("#FFFFFF")
                tabSelected = Palette.c("#FFFFFF")
                tabHover = Palette.c("#D8DEE9")
                stroke = Palette.c("#C3CBD9")
                accent = Palette.c("#5E81AC")
                card = Palette.c("#FFFFFF")
                textPrimary = Palette.c("#2E3440")
                textSecondary = Palette.c("#5B6678")
            }

        case .solarized:
            if dark {
                background = Palette.c("#002B36")
                surface = Palette.c("#073642")
                sidebar = Palette.c("#00252E")
                omnibox = Palette.c("#0A3A46")
                tabSelected = Palette.c("#0F4A57")
                tabHover = Palette.c("#073642")
                stroke = Palette.c("#1C5A66")
                accent = Palette.c("#2AA198")
                card = Palette.c("#073642")
                textPrimary = Palette.c("#EEE8D5")
                textSecondary = Palette.c("#93A1A1")
            } else {
                background = Palette.c("#FDF6E3")
                surface = Palette.c("#FFFBF0")
                sidebar = Palette.c("#F5EFDC")
                omnibox = Palette.c("#FFFFFF")
                tabSelected = Palette.c("#FFFFFF")
                tabHover = Palette.c("#EEE8D5")
                stroke = Palette.c("#D8CFB8")
                accent = Palette.c("#268BD2")
                card = Palette.c("#FFFBF0")
                textPrimary = Palette.c("#073642")
                textSecondary = Palette.c("#657B83")
            }

        case .paper:
            if dark {
                background = Palette.c("#1E1B17")
                surface = Palette.c("#2A2620")
                sidebar = Palette.c("#191612")
                omnibox = Palette.c("#332E27")
                tabSelected = Palette.c("#3A342C")
                tabHover = Palette.c("#2A2620")
                stroke = Palette.c("#4A4338")
                accent = Palette.c("#D08C5A")
                card = Palette.c("#2A2620")
                textPrimary = Palette.c("#F2EADF")
                textSecondary = Palette.c("#B3A695")
            } else {
                background = Palette.c("#F7F3EA")
                surface = Palette.c("#FFFDF7")
                sidebar = Palette.c("#EFE9DC")
                omnibox = Palette.c("#FFFFFF")
                tabSelected = Palette.c("#FFFFFF")
                tabHover = Palette.c("#EAE3D4")
                stroke = Palette.c("#D8CFBE")
                accent = Palette.c("#B06A3B")
                card = Palette.c("#FFFDF7")
                textPrimary = Palette.c("#2B2620")
                textSecondary = Palette.c("#7A7064")
            }

        case .neon:
            if dark {
                background = Palette.c("#05030A")
                surface = Palette.c("#0C0716")
                sidebar = Palette.c("#080510")
                omnibox = Palette.c("#140B24")
                tabSelected = Palette.c("#1D1033")
                tabHover = Palette.c("#120A22")
                stroke = Palette.c("#2C1A4A")
                accent = Palette.c("#FF4FD8")
                card = Palette.c("#0F091C")
                textPrimary = Palette.c("#F4E9FF")
                textSecondary = Palette.c("#A98BC9")
            } else {
                background = Palette.c("#FBF7FF")
                surface = Palette.c("#FFFFFF")
                sidebar = Palette.c("#F1E9FF")
                omnibox = Palette.c("#FFFFFF")
                tabSelected = Palette.c("#FFFFFF")
                tabHover = Palette.c("#EADFFF")
                stroke = Palette.c("#D6C4F5")
                accent = Palette.c("#C026D3")
                card = Palette.c("#FFFFFF")
                textPrimary = Palette.c("#1B0B2A")
                textSecondary = Palette.c("#6B5A80")
            }
        }
    }

    private static func c(_ hex: String) -> Color {
        Color(hex: hex) ?? .clear
    }
}
