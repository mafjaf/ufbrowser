import SwiftUI
import AppKit

struct SettingsPreview: View {
    @Environment(\.browserTheme) private var theme
    @ObservedObject var data: BrowserData
    @State private var wallpaper: NSImage?

    private var config: StartPageConfig { data.settings.startPage }

    private var isWallpaperActive: Bool {
        config.background == .wallpaper && wallpaper != nil
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(theme.surface)

            VStack(spacing: 0) {
                if data.settings.layout.tabLayout == .top {
                    miniTabStrip
                }
                miniToolbar
                Rectangle()
                    .fill(theme.stroke.opacity(0.6))
                    .frame(height: 1)
                HStack(spacing: 0) {
                    if data.settings.layout.tabLayout == .sidebar {
                        miniSidebar
                        Rectangle()
                            .fill(theme.stroke.opacity(0.6))
                            .frame(width: 1)
                    }
                    miniStartPage
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(theme.stroke, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.14), radius: 8, y: 3)
        .frame(maxWidth: 520)
        .frame(height: 200)
        .onAppear { loadWallpaper() }
        .onChange(of: config.wallpaperPath) { _, _ in loadWallpaper() }
        .onChange(of: config.background) { _, _ in loadWallpaper() }
    }

    private var miniTabStrip: some View {
        HStack(spacing: 4) {
            miniTab(selected: true)
            miniTab(selected: false)
            Spacer(minLength: 0)
            Image(systemName: "plus")
                .font(.system(size: 6, weight: .bold))
                .foregroundStyle(theme.textSecondary)
        }
        .padding(.horizontal, 6)
        .frame(height: 18)
        .background(theme.background.opacity(0.5))
    }

    private func miniTab(selected: Bool) -> some View {
        HStack(spacing: 3) {
            Circle()
                .fill(selected ? theme.accent : theme.textSecondary)
                .frame(width: 4, height: 4)
            RoundedRectangle(cornerRadius: 1.5)
                .fill(selected ? theme.textPrimary.opacity(0.8) : theme.textSecondary.opacity(0.6))
                .frame(width: 28, height: 3)
        }
        .padding(.horizontal, 5)
        .frame(width: 58, height: 12)
        .background(
            RoundedRectangle(cornerRadius: 4)
                .fill(selected ? theme.tabSelected : theme.tabHover.opacity(0.5))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 4)
                .stroke(selected ? theme.accent.opacity(0.5) : Color.clear, lineWidth: 1)
        )
    }

    private var miniToolbar: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { _ in
                Circle()
                    .fill(theme.textSecondary.opacity(0.5))
                    .frame(width: 5, height: 5)
            }
            RoundedRectangle(cornerRadius: 5)
                .fill(theme.omnibox)
                .frame(height: 12)
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(theme.stroke, lineWidth: 1)
                )
            Circle()
                .fill(theme.textSecondary.opacity(0.5))
                .frame(width: 5, height: 5)
        }
        .padding(.horizontal, 8)
        .frame(height: 24)
        .background(theme.background.opacity(0.35))
    }

    private var miniSidebar: some View {
        VStack(spacing: 3) {
            ForEach(0..<4, id: \.self) { index in
                HStack(spacing: 3) {
                    Circle()
                        .fill(index == 0 ? theme.accent : theme.textSecondary.opacity(0.55))
                        .frame(width: 4, height: 4)
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(index == 0 ? theme.textPrimary.opacity(0.8) : theme.textSecondary.opacity(0.45))
                        .frame(height: 3)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 5)
                .frame(height: 14)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(index == 0 ? theme.tabSelected : Color.clear)
                )
            }
            Spacer(minLength: 0)
        }
        .padding(5)
        .frame(width: 54)
        .background(theme.sidebar)
    }

    private var miniStartPage: some View {
        ZStack {
            startPageBackground
            VStack(spacing: 5) {
                if config.showClock {
                    Text(Date(), format: previewClockStyle)
                        .font(.system(size: 20, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(previewTextColor)
                        .shadow(color: previewShadow, radius: 4)
                    if config.showDate {
                        Text(Date(), format: .dateTime.weekday(.abbreviated).month(.abbreviated).day())
                            .font(.system(size: 7))
                            .foregroundStyle(previewTextColor.opacity(0.85))
                            .shadow(color: previewShadow, radius: 3)
                    }
                }
                if config.showSearchField {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(previewFill)
                        .frame(width: 130, height: 14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(previewStroke, lineWidth: 1)
                        )
                }
                if config.showQuickLinks {
                    HStack(spacing: 6) {
                        ForEach(0..<3, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 4)
                                .fill(previewFill)
                                .frame(width: 22, height: 22)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }

    private var previewUsesLightText: Bool {
        guard isWallpaperActive else { return true }
        switch config.wallpaperTextColor {
        case .black:
            return false
        case .white, .auto:
            return true
        }
    }

    private var previewTextColor: Color {
        previewUsesLightText ? .white : .black
    }

    private var previewFill: Color {
        previewUsesLightText ? Color.white.opacity(0.14) : Color.black.opacity(0.10)
    }

    private var previewStroke: Color {
        previewUsesLightText ? Color.white.opacity(0.22) : Color.black.opacity(0.18)
    }

    private var previewShadow: Color {
        previewUsesLightText ? Color.black.opacity(0.4) : Color.clear
    }

    private var previewClockStyle: Date.FormatStyle {
        if config.clockFormat == .system {
            return Date.FormatStyle(date: .omitted, time: config.showSeconds ? .standard : .shortened)
        }

        var style: Date.FormatStyle
        if config.clockFormat == .twentyFourHour {
            style = Date.FormatStyle(date: .omitted, time: .omitted)
                .hour(.twoDigits(amPM: .omitted))
                .minute(.twoDigits)
        } else {
            style = Date.FormatStyle(date: .omitted, time: .omitted)
                .hour(.defaultDigits(amPM: .abbreviated))
                .minute(.twoDigits)
        }
        if config.showSeconds {
            style = style.second()
        }
        return style
    }

    @ViewBuilder
    private var startPageBackground: some View {
        Group {
            if isWallpaperActive, let wallpaper {
                ZStack {
                    theme.background
                    switch config.wallpaperFit {
                    case .fill:
                        Image(nsImage: wallpaper)
                            .resizable()
                            .scaledToFill()
                    case .fit:
                        Image(nsImage: wallpaper)
                            .resizable()
                            .scaledToFit()
                    case .stretch:
                        Image(nsImage: wallpaper)
                            .resizable()
                    }
                }
                .overlay(Color.black.opacity(config.wallpaperDim * 0.7))
            } else {
                LinearGradient(
                    colors: config.gradient.colors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        }
        .allowsHitTesting(false)
    }

    private func loadWallpaper() {
        guard config.background == .wallpaper, !config.wallpaperPath.isEmpty else {
            wallpaper = nil
            return
        }
        wallpaper = WallpaperStore.image(at: config.wallpaperPath)
    }
}
